/* Nios II regression for WOTS over Avalon-MM and Avalon-ST on DE2. */
#include "system.h"
#include "io.h"
#include "altera_avalon_sgdma.h"
#include "altera_avalon_sgdma_regs.h"
#include <sys/alt_cache.h>
#include <sys/alt_stdio.h>

#include "vectors.h"

/* The linker reserves the last 2 KiB of external SRAM for DMA buffers. */
#define INPUT_ADDR  (SRAM_0_BASE + SRAM_0_SPAN - 0x800u)
#define OUTPUT_ADDR (SRAM_0_BASE + SRAM_0_SPAN - 0x400u)
#define POLL_LIMIT  1000000u

/* IORD/IOWR take word offsets on Avalon-MM. */
enum {
    WOTS_ID = 0, WOTS_VERSION = 1, WOTS_CTRL = 2, WOTS_STATUS = 3,
    WOTS_JOB_COUNT = 4, WOTS_MODE = 5, WOTS_ERROR_CODE = 7, WOTS_JOBS_DONE = 15,
    WOTS_START = 1u, WOTS_DONE = 2u, WOTS_ERROR = 4u
};

typedef struct {
    const char *name;
    unsigned mode;
    const void *inputs;
    const void *expected;
    unsigned input_bytes;
    unsigned output_bytes;
} regression_case;

static const regression_case cases[] = {
    {"PKGEN", 0, pkgen_in, pkgen_exp, sizeof(pkgen_in[0]), sizeof(pkgen_exp[0])},
    {"SIGN", 1, sign_in, sign_exp, sizeof(sign_in[0]), sizeof(sign_exp[0])},
    {"PK_FROM_SIG", 2, pfs_in, pfs_exp, sizeof(pfs_in[0]), sizeof(pfs_exp[0])}
};

static alt_sgdma_descriptor tx_desc[2] __attribute__((aligned(32)));
static alt_sgdma_descriptor rx_desc[2] __attribute__((aligned(32)));

/* Return 0 for a match, 1 for a mismatch, or -1 for a transfer failure. */
static int run_case(alt_sgdma_dev *tx, alt_sgdma_dev *rx,
                    const regression_case *test, unsigned job)
{
    const alt_u32 *input = (const alt_u32 *)(
        (const char *)test->inputs + job * test->input_bytes);
    const alt_u32 *expected = (const alt_u32 *)(
        (const char *)test->expected + job * test->output_bytes);
    alt_u32 tx_status = 0;
    alt_u32 rx_status = 0;
    alt_u32 wots_status = 0;
    unsigned int i;
    unsigned int sent, received, jobs_done;

    for (i = 0; i < test->input_bytes / sizeof(input[0]); ++i)
        IOWR(INPUT_ADDR, i, input[i]);

    for (i = 0; i < test->output_bytes / sizeof(expected[0]); ++i)
        IOWR(OUTPUT_ADDR, i, 0);

    alt_avalon_sgdma_construct_mem_to_stream_desc(
        &tx_desc[0], &tx_desc[1], (alt_u32 *)INPUT_ADDR, test->input_bytes,
        0, 1, 1, 0);
    alt_avalon_sgdma_construct_stream_to_mem_desc(
        &rx_desc[0], &rx_desc[1], (alt_u32 *)OUTPUT_ADDR, test->output_bytes, 0);
    alt_dcache_flush_all();

    IOWR(WOTS_0_BASE, WOTS_STATUS, WOTS_DONE | WOTS_ERROR);
    IOWR(WOTS_0_BASE, WOTS_MODE, test->mode);
    IOWR(WOTS_0_BASE, WOTS_JOB_COUNT, 1);

    /* Arm the output DMA before starting WOTS and sending the input frame. */
    if (alt_avalon_sgdma_do_async_transfer(rx, rx_desc) != 0) {
        alt_putstr("FAIL: starting receive DMA\n");
        return -1;
    }

    IOWR(WOTS_0_BASE, WOTS_CTRL, WOTS_START);

    if (alt_avalon_sgdma_do_async_transfer(tx, tx_desc) != 0) {
        alt_putstr("FAIL: starting transmit DMA\n");
        return -1;
    }

    for (i = 0; i < POLL_LIMIT; ++i) {
        tx_status = IORD_ALTERA_AVALON_SGDMA_STATUS(tx->base);
        rx_status = IORD_ALTERA_AVALON_SGDMA_STATUS(rx->base);
        wots_status = IORD(WOTS_0_BASE, WOTS_STATUS);

        if (((tx_status | rx_status) & ALTERA_AVALON_SGDMA_STATUS_ERROR_MSK)
            || (wots_status & WOTS_ERROR)) {
            alt_printf("FAIL: TX=0x%x RX=0x%x WOTS=0x%x error=0x%x\n",
                       tx_status, rx_status, wots_status,
                       IORD(WOTS_0_BASE, WOTS_ERROR_CODE));
            return -1;
        }

        if ((wots_status & WOTS_DONE)
            && !((tx_status | rx_status) & ALTERA_AVALON_SGDMA_STATUS_BUSY_MSK)
            && ((tx_status & rx_status) & ALTERA_AVALON_SGDMA_STATUS_DESC_COMPLETED_MSK))
            break;
    }

    if (i == POLL_LIMIT) {
        alt_printf("FAIL: polling limit TX=0x%x RX=0x%x WOTS=0x%x\n",
                   tx_status, rx_status, wots_status);
        return -1;
    }

    sent = IORD_16DIRECT(&tx_desc[0].actual_bytes_transferred, 0);
    received = IORD_16DIRECT(&rx_desc[0].actual_bytes_transferred, 0);
    jobs_done = IORD(WOTS_0_BASE, WOTS_JOBS_DONE);
    if (sent != test->input_bytes || received != test->output_bytes || jobs_done != 1u) {
        alt_printf("FAIL: input=0x%x/%x output=0x%x/%x jobs=0x%x\n",
                   sent, test->input_bytes, received, test->output_bytes, jobs_done);
        return -1;
    }

    for (i = 0; i < test->output_bytes / sizeof(expected[0]); ++i) {
        alt_u32 word = IORD(OUTPUT_ADDR, i);
        if (word != expected[i]) {
            alt_printf("Word 0x%x: got 0x%x expected 0x%x\n", i, word, expected[i]);
            return 1;
        }
    }
    return 0;
}

int main(void)
{
    alt_sgdma_dev *tx;
    alt_sgdma_dev *rx;
    alt_u32 version;
    unsigned passed = 0;
    unsigned tested = 0;

    if ((alt_u32)IORD(WOTS_0_BASE, WOTS_ID) != 0x574f5453u) {
        alt_putstr("FAIL: WOTS ID\n");
        return 1;
    }

    tx = alt_avalon_sgdma_open(DMA_TO_WOTS_NAME);
    rx = alt_avalon_sgdma_open(DMA_FROM_WOTS_NAME);
    if (!tx || !rx) {
        alt_putstr("FAIL: SGDMA open\n");
        return 1;
    }

    version = IORD(WOTS_0_BASE, WOTS_VERSION);
    alt_printf("DE2 WOTS regression: VERSION=0x%x, lanes=0x%x\n",
               version, (version >> 8) & 0xffu);

    for (unsigned mode = 0; mode < sizeof(cases) / sizeof(cases[0]); ++mode) {
        const regression_case *test = &cases[mode];
        unsigned mode_passed = 0;

        for (unsigned job = 0; job < CASES_PER_MODE; ++job) {
            int result = run_case(tx, rx, test, job);
            if (result != 0)
                alt_printf("%s FAIL: case index 0x%x\n", test->name, job);
            if (result < 0)
                return 1;
            if (result == 0)
                ++mode_passed;
            ++tested;
        }

        if (mode_passed == CASES_PER_MODE) {
            alt_printf("%s PASS: 100/100\n", test->name);
        } else {
            alt_printf("%s FAIL: 0x%x/0x%x passed\n",
                       test->name, mode_passed, CASES_PER_MODE);
        }
        passed += mode_passed;
    }

    if (passed != tested) {
        alt_printf("FAIL: 0x%x/0x%x jobs passed\n", passed, tested);
        return 1;
    }

    alt_putstr("PASS: 300/300 jobs\n");
    return 0;
}
