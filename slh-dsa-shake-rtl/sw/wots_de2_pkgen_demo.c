#include "system.h"
#include "io.h"
#include "altera_avalon_sgdma.h"
#include "altera_avalon_sgdma_regs.h"
#include <sys/alt_cache.h>
#include <sys/alt_stdio.h>

#define INPUT_ADDR (SRAM_0_BASE + 0x1000u)
#define OUTPUT_ADDR (SRAM_0_BASE + 0x2000u)
#define POLL_LIMIT 1000000u

enum {
    WOTS_ID = 0, WOTS_CTRL = 2, WOTS_STATUS = 3, WOTS_JOB_COUNT = 4,
    WOTS_MODE = 5, WOTS_ERROR_CODE = 7, WOTS_CYC_TOTAL = 8, WOTS_JOBS_DONE = 15
};

static const alt_u32 input[] = {
    0xd06a536e, 0x2bc057c3, 0xbf95f406, 0xcb58c4f7,
    0x06000000, 0x00000000, 0x1b000000, 0xc281a5d8,
    0x00000000, 0x07000000, 0x00000000, 0x00000000,
    0x00000000, 0x00000000, 0x00000000, 0x00000000,
    0x9a7677be, 0x516c605c, 0x9b2c5ccb, 0x9096945e
};

static const alt_u32 expected[] = {
    0xf581e8ba, 0x58fe3f23, 0x4ffaf27f, 0xdd655608
};

static alt_sgdma_descriptor rx_desc[2] __attribute__((aligned(32)));
static alt_sgdma_descriptor tx_desc[2] __attribute__((aligned(32)));

int main(void) {
    alt_sgdma_dev *rx;
    alt_sgdma_dev *tx;
    alt_u32 rx_status, tx_status, wots_status, word;
    unsigned int i;

    if ((alt_u32)IORD(WOTS_0_BASE, WOTS_ID) != 0x574f5453) {
        alt_putstr("FAIL: WOTS ID\n");
        return 1;
    }

    for (i = 0; i < sizeof(input) / sizeof(input[0]); ++i) {
        IOWR(INPUT_ADDR, i, input[i]);
        if ((alt_u32)IORD(INPUT_ADDR, i) != input[i]) {
            alt_printf("FAIL: SRAM input word %x\n", i);
            return 1;
        }
    }

    tx = alt_avalon_sgdma_open(DMA_FROM_WOTS_NAME);
    rx = alt_avalon_sgdma_open(DMA_TO_WOTS_NAME);
    if (!rx || !tx) {
        alt_putstr("FAIL: SGDMA open!\n");
        return 1;
    }

    alt_avalon_sgdma_construct_mem_to_stream_desc(&rx_desc[0], &rx_desc[1], (alt_u32 *)INPUT_ADDR, sizeof(input), 0, 1, 1, 0);
    alt_avalon_sgdma_construct_stream_to_mem_desc(&tx_desc[0], &tx_desc[1], (alt_u32 *)OUTPUT_ADDR, sizeof(expected), 0);
    alt_dcache_flush_all();

    IOWR(WOTS_0_BASE, WOTS_STATUS, 6);
    IOWR(WOTS_0_BASE, WOTS_MODE, 0);
    IOWR(WOTS_0_BASE, WOTS_JOB_COUNT, 1);

    if (alt_avalon_sgdma_do_async_transfer(tx, tx_desc) != 0) {
        alt_putstr("FAIL: Starting receiving DMA\n");
        return 1;
    }

    IOWR(WOTS_0_BASE, WOTS_CTRL, 1);

    if (alt_avalon_sgdma_do_async_transfer(rx, rx_desc) != 0) {
        alt_putstr("FAIL: Starting sending DMA\n");
        return 1;
    }

    for (i = 0; i < POLL_LIMIT; ++i) {
        rx_status = IORD_ALTERA_AVALON_SGDMA_STATUS(rx->base);
        tx_status = IORD_ALTERA_AVALON_SGDMA_STATUS(tx->base);
        wots_status = IORD(WOTS_0_BASE, WOTS_STATUS);

        if (((rx_status | tx_status) & ALTERA_AVALON_SGDMA_STATUS_ERROR_MSK) || (wots_status & 4u)) {
            alt_printf("FAIL: RX=%x TX=%x WOTS=%x error=%x\n", rx_status, tx_status, wots_status, IORD(WOTS_0_BASE, WOTS_ERROR_CODE));
            return 1;
        }

        if ((wots_status & 2u)
            && !((rx_status | tx_status) &  ALTERA_AVALON_SGDMA_STATUS_BUSY_MSK)
            && ((rx_status & tx_status) & ALTERA_AVALON_SGDMA_STATUS_DESC_COMPLETED_MSK)) {
            break;
        }
    }

    if (i == POLL_LIMIT) {
        alt_printf("FAIL: poll limit RX=%x TX=%x WOTS=%x\n", rx_status, tx_status, wots_status);
        return 1;
    }

    word = IORD_16DIRECT(&tx_desc[0].actual_bytes_transferred, 0);
    if (word != sizeof(expected)) {
        alt_printf("FAIL: Received byte count 0x%x\n", word);
        return 1;
    }

    for (i = 0; i < sizeof(expected) / sizeof(expected[0]); ++i) {
        word = IORD(OUTPUT_ADDR, i);
        if (word != expected[i]) {
            alt_printf("FAIL: PK Word %x got %x expected %x", i, word, expected[i]);
            return 1;
        }
    }

    alt_printf("PKGEN PASS: cycle = 0x%x jobs_done = 0x%x", IORD(WOTS_0_BASE, WOTS_CYC_TOTAL), IORD(WOTS_0_BASE, WOTS_JOBS_DONE));

    return 0;
}
