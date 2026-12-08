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

/* First job from sim/vectors/sys_sign_in.memh. */
static const alt_u32 input[] = {
    0xdaf6355bu, 0x9faa9e24u, 0x78439026u, 0x07ad9767u,
    0x08000000u, 0x00000000u, 0x5c000000u, 0xa38d17f9u,
    0x00000000u, 0x06000000u, 0x00000000u, 0x00000000u,
    0x00000000u, 0x00000000u, 0x00000000u, 0x00000000u,
    0xd533634fu, 0x706ff419u, 0x5ba469d6u, 0x019f3357u
};

/* First job from sim/vectors/sys_sign_exp.memh. */
static const alt_u32 expected[] = {
    0x2b5dd492u, 0xdf2774efu, 0xb62fbcf8u, 0x43d83451u,
    0xc09f0edeu, 0x06518434u, 0xb501985du, 0xded6fe69u,
    0x185e051bu, 0x71390a3du, 0x08432e19u, 0x3e0983ddu,
    0xe61c1653u, 0xc547cd30u, 0xcc976831u, 0x57be6ec8u,
    0x9f02cf05u, 0xfb817709u, 0xec650ab2u, 0xf10b031du,
    0xea2db2b4u, 0xc23d5019u, 0x335a828du, 0x5921808cu,
    0xf0e7b751u, 0xa5d9391au, 0x694ef084u, 0x201387cdu,
    0xd75a352cu, 0x7febc90au, 0x7047145bu, 0x72b0351du,
    0x9b042c10u, 0x0a2a8dd9u, 0xcf0e17c7u, 0xf0128734u,
    0x7fb58cdeu, 0xf653eaabu, 0xbc8a8fb3u, 0xdc9aca2au,
    0x31a3cbcfu, 0x7afa070au, 0xeff4ef57u, 0xbdf76de3u,
    0xe1f04415u, 0xea258bebu, 0x692c12ceu, 0x7b5b72f4u,
    0x18b3efc0u, 0xfa39a23bu, 0xe9899867u, 0x7d9802b0u,
    0x18e863a5u, 0x694b40abu, 0xd80dcf92u, 0x38362447u,
    0x966fdba3u, 0xf6edafadu, 0x0b34adbeu, 0x5c0d4167u,
    0x1d409bbau, 0xddc3469eu, 0xb8008cb1u, 0x26cef806u,
    0xd66d6ab1u, 0x564c928du, 0x736b8f06u, 0x02f689ebu,
    0xe586c15cu, 0xa483505au, 0x2865365fu, 0xcaded458u,
    0x0fef5cefu, 0xb03f99d9u, 0xc500b4b0u, 0xf3348acdu,
    0x3e929ea0u, 0x4c04879au, 0x65288233u, 0x62a511c5u,
    0xf1d45b7bu, 0xff6b10aeu, 0x5cfdcf1cu, 0xcabef293u,
    0x6da28b64u, 0xe1fd2728u, 0x946b8c49u, 0x38c544edu,
    0x15c0d42du, 0x992b1760u, 0x010bef58u, 0xbf1c8094u,
    0xe1bc28deu, 0xe8015a62u, 0xc417151cu, 0x2b1236fcu,
    0xd57fcd7eu, 0x0e83b8fdu, 0xc5cb687du, 0x3f3bf786u,
    0x4e456016u, 0x1b130fa9u, 0xd3b321f5u, 0x88da5dfdu,
    0x20ddb565u, 0xc1e38578u, 0x30eb9888u, 0xe6a9063fu,
    0x75eabac6u, 0xf5347b71u, 0x3c4018b2u, 0x29742c6au,
    0xa3cee535u, 0xe849f487u, 0x703bf2a1u, 0xf3734699u,
    0x8c034460u, 0x6e49c94au, 0xa99ff4bdu, 0x4a4cbabbu,
    0x8532b5cbu, 0x0792a8a8u, 0x4c7e9b87u, 0x721cac79u,
    0x970b1542u, 0x2d9bfc25u, 0xde33d3cau, 0x8f2dabe4u,
    0x8a5ea4cbu, 0x41cc81fbu, 0x49b7e627u, 0x5759cb21u,
    0x6384713fu, 0x0ea99096u, 0x37262f9au, 0x8b0c0be4u,
    0xf290c628u, 0x45629bbdu, 0xc3c01be7u, 0x08683a26u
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
    IOWR(WOTS_0_BASE, WOTS_MODE, 1);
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
            alt_printf("FAIL: SIGN word %x got %x expected %x\n", i, word, expected[i]);
            return 1;
        }
    }

    alt_printf("SIGN PASS: cycle = 0x%x jobs_done = 0x%x\n", IORD(WOTS_0_BASE, WOTS_CYC_TOTAL), IORD(WOTS_0_BASE, WOTS_JOBS_DONE));

    return 0;
}
