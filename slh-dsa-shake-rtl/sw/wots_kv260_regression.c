/* KV260 bare-metal WOTS regression on Cortex-A53, using AXI DMA simple mode. */
#include <stdint.h>
#include <string.h>
#include "xparameters.h"
#include "xil_cache.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "wots_accel.h"
#include "wots_kv260_regression_vectors.h"

#define WOTS_BASE XPAR_WOTS_ACCEL_AXI_0_BASEADDR
#define DMA_BASE  XPAR_AXI_DMA_0_BA2SEADDR
#define POLL_LIMIT 10000000u

enum {
    MM2S = 0x00, S2MM = 0x30,
    DMA_CTRL = 0x00, DMA_STATUS = 0x04, DMA_ADDR = 0x18, DMA_LENGTH = 0x28,
    DMA_RUN = 1u, DMA_RESET = 4u, DMA_HALTED = 1u, DMA_IDLE = 2u,
    DMA_SG = 8u, DMA_IOC = 0x1000u, DMA_IRQ_W1C = 0x7000u,
    DMA_ERRORS = 0x4070u
};

/* Each buffer occupies whole Cortex-A53 cache lines in PS DDR. */
static uint32_t tx_buffer[160] __attribute__((aligned(64)));
static uint32_t rx_buffer[160] __attribute__((aligned(64)));

typedef struct {
    const char *name;
    unsigned mode;
    const void *inputs;
    const void *expected;
    unsigned input_bytes;
    unsigned output_bytes;
} regression_case;

static const regression_case cases[] = {
    {"PKGEN", WOTS_MODE_PKGEN, pkgen_in, pkgen_exp,
     sizeof(pkgen_in[0]), sizeof(pkgen_exp[0])},
    {"SIGN", WOTS_MODE_SIGN, sign_in, sign_exp,
     sizeof(sign_in[0]), sizeof(sign_exp[0])},
    {"PK_FROM_SIG", WOTS_MODE_PK_FROM_SIG, pfs_in, pfs_exp,
     sizeof(pfs_in[0]), sizeof(pfs_exp[0])}
};

static uint32_t wots_read(unsigned offset)
{
    return Xil_In32((UINTPTR)WOTS_BASE + offset);
}

static void wots_write(unsigned offset, uint32_t value)
{
    Xil_Out32((UINTPTR)WOTS_BASE + offset, value);
}

static uint32_t dma_read(unsigned channel, unsigned offset)
{
    return Xil_In32((UINTPTR)DMA_BASE + channel + offset);
}

static void dma_write(unsigned channel, unsigned offset, uint32_t value)
{
    Xil_Out32((UINTPTR)DMA_BASE + channel + offset, value);
}

static int dma_reset(void)
{
    dma_write(MM2S, DMA_CTRL, DMA_RESET);
    for (unsigned poll = 0; poll < POLL_LIMIT; ++poll) {
        if (!(dma_read(MM2S, DMA_CTRL) & DMA_RESET))
            return 0;
    }
    return -1;
}

static int dma_start(unsigned channel, const void *buffer, unsigned bytes)
{
    dma_write(channel, DMA_STATUS, DMA_IRQ_W1C);
    dma_write(channel, DMA_CTRL, DMA_RUN);

    for (unsigned poll = 0; poll < POLL_LIMIT; ++poll) {
        uint32_t status = dma_read(channel, DMA_STATUS);
        if (status & DMA_ERRORS)
            return -1;
        if (!(status & DMA_HALTED)) {
            dma_write(channel, DMA_ADDR, (uint32_t)(UINTPTR)buffer);
            dma_write(channel, DMA_LENGTH, bytes);
            return 0;
        }
    }
    return -1;
}

/* Return 0 for a match, 1 for a mismatch, or -1 for a transfer failure. */
static int run_case(const regression_case *test, unsigned job)
{
    const uint8_t *input = (const uint8_t *)test->inputs + job * test->input_bytes;
    const uint32_t *expected = (const uint32_t *)(
        (const uint8_t *)test->expected + job * test->output_bytes);

    memcpy(tx_buffer, input, test->input_bytes);
    memset(rx_buffer, 0, sizeof(rx_buffer));
    Xil_DCacheFlushRange((UINTPTR)tx_buffer, sizeof(tx_buffer));
    Xil_DCacheFlushRange((UINTPTR)rx_buffer, sizeof(rx_buffer));

    wots_write(WOTS_REG_STATUS, WOTS_STATUS_DONE | WOTS_STATUS_ERROR);
    wots_write(WOTS_REG_MODE, test->mode);
    wots_write(WOTS_REG_JOB_COUNT, 1);

    if (dma_start(S2MM, rx_buffer, sizeof(rx_buffer)))
        return -1;

    wots_write(WOTS_REG_CTRL, WOTS_CTRL_START);
    if (dma_start(MM2S, tx_buffer, test->input_bytes))
        return -1;

    const uint32_t complete = DMA_IDLE | DMA_IOC;
    unsigned poll;
    for (poll = 0; poll < POLL_LIMIT; ++poll) {
        uint32_t status = wots_read(WOTS_REG_STATUS);
        uint32_t tx = dma_read(MM2S, DMA_STATUS);
        uint32_t rx = dma_read(S2MM, DMA_STATUS);

        if ((status & WOTS_STATUS_ERROR) || ((tx | rx) & DMA_ERRORS))
            return -1;
        if ((status & WOTS_STATUS_DONE) && (tx & rx & complete) == complete)
            break;
    }
    if (poll == POLL_LIMIT)
        return -1;

    if (dma_read(S2MM, DMA_LENGTH) != test->output_bytes
        || wots_read(WOTS_REG_JOBS_DONE) != 1u)
        return -1;

    Xil_DCacheInvalidateRange((UINTPTR)rx_buffer, sizeof(rx_buffer));
    for (unsigned word = 0; word < test->output_bytes / sizeof(rx_buffer[0]); ++word) {
        if (rx_buffer[word] != expected[word]) {
            xil_printf("%s case %u FAIL at word %u: got %08x expected %08x\r\n",
                       test->name, job + 1, word, rx_buffer[word], expected[word]);
            return 1;
        }
    }
    return 0;
}

int main(void)
{
    unsigned total = 0;
    unsigned passed = 0;

    if (wots_read(WOTS_REG_ID) != 0x574f5453u) {
        xil_printf("FAIL: Invalid WOTS ID\r\n");
        return 1;
    }

    /* The board design has a 32-bit AXI DMA address port. */
    if ((uint64_t)(UINTPTR)tx_buffer + sizeof(tx_buffer) > (UINT64_C(1) << 32)
        || (uint64_t)(UINTPTR)rx_buffer + sizeof(rx_buffer) > (UINT64_C(1) << 32)) {
        xil_printf("FAIL: DMA buffers must be in PS DDR below 4 GiB\r\n");
        return 1;
    }
    if (((dma_read(MM2S, DMA_STATUS)
          | dma_read(S2MM, DMA_STATUS)) & DMA_SG)
        || dma_reset()) {
        xil_printf("FAIL: AXI DMA simple mode required or DMA reset timed out\r\n");
        return 1;
    }

    wots_write(WOTS_REG_CTRL, WOTS_CTRL_SOFT_RESET);
    wots_write(WOTS_REG_IRQ_EN, 0);
    uint32_t version = wots_read(WOTS_REG_VERSION);
    xil_printf("KV260 WOTS regression: VERSION=0x%08x, lanes=%u\r\n",
               version, (version >> 8) & 0xffu);

    for (unsigned mode = 0; mode < sizeof(cases) / sizeof(cases[0]); ++mode) {
        const regression_case *test = &cases[mode];
        unsigned mode_passed = 0;

        for (unsigned job = 0; job < CASES_PER_MODE; ++job) {
            int result = run_case(test, job);
            if (result < 0) {
                xil_printf("%s case %u FAIL: WOTS=%08x ERR=%08x MM2S=%08x S2MM=%08x "
                           "RX_LEN=%u/%u JOBS_DONE=%u\r\n",
                           test->name, job + 1, wots_read(WOTS_REG_STATUS),
                           wots_read(WOTS_REG_ERROR_CODE),
                           dma_read(MM2S, DMA_STATUS),
                           dma_read(S2MM, DMA_STATUS),
                           dma_read(S2MM, DMA_LENGTH),
                           test->output_bytes, wots_read(WOTS_REG_JOBS_DONE));
                if (dma_reset())
                    xil_printf("DMA reset timed out\r\n");
                wots_write(WOTS_REG_CTRL, WOTS_CTRL_SOFT_RESET);
                return 1;
            }
            if (result == 0)
                ++mode_passed;
        }
        xil_printf("%s %s: %u/%u\r\n", test->name,
                   mode_passed == CASES_PER_MODE ? "PASS" : "FAIL",
                   mode_passed, CASES_PER_MODE);
        total += CASES_PER_MODE;
        passed += mode_passed;
    }

    xil_printf("%s: %u/%u jobs\r\n", passed == total ? "PASS" : "FAIL", passed, total);
    return passed != total;
}
