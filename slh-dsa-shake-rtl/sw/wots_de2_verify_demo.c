/* WOTS PK_FROM_SIG demo: reconstruct and compare the public key.
 * This is not a complete SLH-DSA signature verification. */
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

/* First job from sim/vectors/sys_pfs_in.memh. */
static const alt_u32 input[] = {
    0xb597bb62u, 0xa4822bd9u, 0xb06ff16eu, 0x82fd40a6u,
    0x00000000u, 0x00000000u, 0x0e000000u, 0xffaad175u,
    0x00000000u, 0x04000000u, 0x00000000u, 0x00000000u,
    0x00000000u, 0x00000000u, 0x00000000u, 0x00000000u,
    0x27014983u, 0xef807194u, 0xa1dfc3a8u, 0x036a378bu,
    0x677eae93u, 0x370b9afeu, 0x1de658a9u, 0xad9afc5du,
    0x3b506330u, 0x29a9b46bu, 0x8c9b837cu, 0x5de3e2bbu,
    0xad2ed07eu, 0x6eff0ccau, 0x5e6dae0fu, 0x417d14abu,
    0x04f56cb4u, 0x10e3ae7bu, 0x731404ddu, 0xb3e7478au,
    0x3e5a10b4u, 0x9971bd2eu, 0x7934edd8u, 0xa57b64deu,
    0xd1a0ecbbu, 0x290e1038u, 0xb2d7bb68u, 0x956eb3aeu,
    0x348ee10du, 0x62e1c17cu, 0x724206edu, 0xcd71c18du,
    0x2fceb15au, 0x239a086eu, 0xa42eb39bu, 0xd3ec8e3du,
    0x50fd7bedu, 0x0adbe259u, 0x17e96f37u, 0x63a98f46u,
    0xae751014u, 0x27fa8c6fu, 0x2cda9f29u, 0xfbd8eaa5u,
    0x1a38fe5cu, 0x931a5963u, 0xfe491f9fu, 0x694c236bu,
    0x44a2064eu, 0xb5e75a55u, 0xd17f02bfu, 0x76b46b8au,
    0xdee603fau, 0x0cda7f4au, 0x391b2035u, 0xb1994abeu,
    0x7851ab20u, 0x83173472u, 0xc1166b26u, 0x721609afu,
    0xd0fc2352u, 0x6abd247au, 0x0dab978du, 0x831d7f28u,
    0xe2a9ebadu, 0x00fcfe74u, 0xd923d4cbu, 0x37b2a82fu,
    0x191285c6u, 0x12972fffu, 0x9991a46cu, 0x877bb1a7u,
    0x04a334e4u, 0xae780b06u, 0x1def9636u, 0x8d8d1b71u,
    0x7e15331du, 0xcfa483a8u, 0xb17ec488u, 0x49733307u,
    0x12afe740u, 0x287f9e16u, 0x2cce39c4u, 0xd1a0dbaeu,
    0x2ae5377du, 0x757ceab4u, 0x23e0ac25u, 0x73a71c0cu,
    0xe94169d1u, 0x4716bccfu, 0xec3cbb26u, 0xb152e72bu,
    0xcd2fe22du, 0x3277ae24u, 0x6980e25du, 0xb345573fu,
    0xe5838d17u, 0x1b25360du, 0x6a3dff50u, 0x96f3b863u,
    0x205a68cfu, 0x387b14c6u, 0xda11befcu, 0xbe41906bu,
    0x5c0cfecbu, 0x9f37febdu, 0x9ed7927fu, 0xbba77ca9u,
    0xefddcd30u, 0x80aa4a28u, 0x4e3318ceu, 0xf6eee7e1u,
    0x0898bd54u, 0x5425c63bu, 0x8992a7f9u, 0xde83861cu,
    0xde5abbf6u, 0x2e1eccc0u, 0x11574a0du, 0xefb21a78u,
    0x8400ac0au, 0xa133b304u, 0xf5efa275u, 0xa9836418u,
    0x4cf72239u, 0xb47d374au, 0x33034030u, 0x8b1296d2u,
    0x70ba5559u, 0x6eb9c8bau, 0x67c62dd4u, 0xd745a83fu,
    0xa1e2e4a1u, 0x21e1add0u, 0xe3335f29u, 0x68133987u,
    0x2b614f53u, 0xbc9af79fu, 0x27beb9d9u, 0x5b224ba1u
};

/* First job from sim/vectors/sys_pfs_exp.memh. */
static const alt_u32 expected[] = {
    0x7c539917u, 0x3befa3e1u, 0xe85caa05u, 0xa52a6a1au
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
    IOWR(WOTS_0_BASE, WOTS_MODE, 2);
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
            alt_printf("FAIL: PK_FROM_SIG word %x got %x expected %x\n", i, word, expected[i]);
            return 1;
        }
    }

    alt_printf("PK_FROM_SIG PASS: cycle = 0x%x jobs_done = 0x%x\n", IORD(WOTS_0_BASE, WOTS_CYC_TOTAL), IORD(WOTS_0_BASE, WOTS_JOBS_DONE));

    return 0;
}
