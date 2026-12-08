/* Vitis standalone on Cortex-A53, AXI DMA Direct Register mode (PG021). */
#include <stdint.h>
#include <string.h>
#include "xparameters.h"
#include "xil_cache.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "wots_accel.h"
#include "wots_kv260_vectors.h"

/* Use the KV260 BSP addresses unless the build supplies an override. */
#ifndef WOTS_BASE
#define WOTS_BASE XPAR_WOTS_ACCEL_AXI_0_BASEADDR
#endif

#ifndef DMA_BASE
#define DMA_BASE XPAR_AXI_DMA_0_BASEADDR
#endif

/* Leave WOTS_DEMO_MODE undefined to run all three tests. */
#if defined(WOTS_DEMO_MODE) && (WOTS_DEMO_MODE < 0 || WOTS_DEMO_MODE > 2)
#error "WOTS_DEMO_MODE must be 0 (PKGEN), 1 (SIGN), or 2 (PK_FROM_SIG)"
#endif

enum {
    MM2S = 0x00, S2MM = 0x30,
    DMA_CTRL = 0x00, DMA_STATUS = 0x04, DMA_ADDR = 0x18, DMA_LENGTH = 0x28,
    DMA_RUN = 1u, DMA_RESET = 4u, DMA_HALTED = 1u, DMA_IDLE = 2u,
    DMA_SG = 8u, DMA_IOC = 0x1000u, DMA_IRQ_W1C = 0x7000u,
    DMA_ERRORS = 0x4070u
};
#define POLL_LIMIT 10000000u

/* Place .bss in PL-accessible PS DDR below 4 GiB in the Vitis linker script.
 * Each buffer occupies whole cache lines, including the padding. */
static uint32_t tx_buffer[160] __attribute__((aligned(64)));
static uint32_t rx_buffer[160] __attribute__((aligned(64)));

typedef struct {
    const char *name;
    unsigned hardware_mode;
    const uint32_t *input;
    const uint32_t *expected;
    unsigned input_bytes;
    unsigned output_bytes;
} demo_case;

static const demo_case cases[] = {
    {"PKGEN", WOTS_MODE_PKGEN, pkgen_input, pkgen_expected,
     sizeof(pkgen_input), sizeof(pkgen_expected)},
    {"SIGN", WOTS_MODE_SIGN, sign_input, sign_expected,
     sizeof(sign_input), sizeof(sign_expected)},
    {"PK_FROM_SIG", WOTS_MODE_PK_FROM_SIG, verify_input, verify_expected,
     sizeof(verify_input), sizeof(verify_expected)}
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
    for (unsigned i = 0; i < POLL_LIMIT; ++i)
        if (!(dma_read(MM2S, DMA_CTRL) & DMA_RESET))
            return 0;
    return -1;
}

static int dma_start(unsigned channel, const void *buffer, unsigned bytes)
{
    dma_write(channel, DMA_STATUS, DMA_IRQ_W1C);
    dma_write(channel, DMA_CTRL, DMA_RUN);
    for (unsigned i = 0; i < POLL_LIMIT; ++i) {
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

static int run_case(const demo_case *test)
{
    memcpy(tx_buffer, test->input, test->input_bytes);
    memset(rx_buffer, 0, sizeof(rx_buffer));
    Xil_DCacheFlushRange((UINTPTR)tx_buffer, sizeof(tx_buffer));
    Xil_DCacheFlushRange((UINTPTR)rx_buffer, sizeof(rx_buffer));

    wots_write(WOTS_REG_STATUS, WOTS_STATUS_DONE | WOTS_STATUS_ERROR);
    wots_write(WOTS_REG_MODE, test->hardware_mode);
    wots_write(WOTS_REG_JOB_COUNT, 1);

    if (dma_start(S2MM, rx_buffer, sizeof(rx_buffer)))
        goto failure;
    wots_write(WOTS_REG_CTRL, WOTS_CTRL_START);
    if (dma_start(MM2S, tx_buffer, test->input_bytes))
        goto failure;

    for (unsigned i = 0; i < POLL_LIMIT; ++i) {
        uint32_t status = wots_read(WOTS_REG_STATUS);
        uint32_t tx = dma_read(MM2S, DMA_STATUS);
        uint32_t rx = dma_read(S2MM, DMA_STATUS);
        const uint32_t complete = DMA_IDLE | DMA_IOC;
        if ((status & WOTS_STATUS_ERROR) || ((tx | rx) & DMA_ERRORS))
            goto failure;
        if ((status & WOTS_STATUS_DONE) && (tx & rx & complete) == complete) {
            if (dma_read(S2MM, DMA_LENGTH) != test->output_bytes ||
                wots_read(WOTS_REG_JOBS_DONE) != 1u)
                goto failure;

            Xil_DCacheInvalidateRange((UINTPTR)rx_buffer, sizeof(rx_buffer));
            for (unsigned word = 0; word < test->output_bytes / 4u; ++word) {
                if (rx_buffer[word] != test->expected[word]) {
                    xil_printf("%s word %u: got %08x expected %08x\r\n",
                               test->name, word, rx_buffer[word], test->expected[word]);
                    goto failure;
                }
            }
            xil_printf("%s PASS: bytes=%u cycles=%u jobs=1\r\n",
                       test->name, test->output_bytes, wots_read(WOTS_REG_CYC_TOTAL));
            return 0;
        }
    }

failure:
    xil_printf("%s FAIL: WOTS=%08x ERR=%08x MM2S=%08x S2MM=%08x RX_LEN=%u\r\n",
               test->name, wots_read(WOTS_REG_STATUS), wots_read(WOTS_REG_ERROR_CODE),
               dma_read(MM2S, DMA_STATUS), dma_read(S2MM, DMA_STATUS),
               dma_read(S2MM, DMA_LENGTH));
    if (dma_reset())
        xil_printf("DMA reset timed out; reset the hardware before retrying\r\n");
    wots_write(WOTS_REG_CTRL, WOTS_CTRL_SOFT_RESET);
    return -1;
}

int main(void)
{
    if (wots_read(WOTS_REG_ID) != 0x574F5453u) {
        xil_printf("Invalid WOTS ID at configured base address\r\n");
        return 1;
    }
    if ((uint64_t)(UINTPTR)tx_buffer + sizeof(tx_buffer) > (UINT64_C(1) << 32) ||
        (uint64_t)(UINTPTR)rx_buffer + sizeof(rx_buffer) > (UINT64_C(1) << 32)) {
        xil_printf("Place DMA buffers below 4 GiB in PS DDR\r\n");
        return 1;
    }
    if (((dma_read(MM2S, DMA_STATUS) | dma_read(S2MM, DMA_STATUS)) & DMA_SG) ||
        dma_reset()) {
        xil_printf("AXI DMA must support simple mode and respond to reset\r\n");
        return 1;
    }

    wots_write(WOTS_REG_CTRL, WOTS_CTRL_SOFT_RESET);
    wots_write(WOTS_REG_IRQ_EN, 0);
    for (unsigned i = 0; i < sizeof(cases) / sizeof(cases[0]); ++i) {
#ifdef WOTS_DEMO_MODE
        if (cases[i].hardware_mode != WOTS_DEMO_MODE)
            continue;
#endif
        if (run_case(&cases[i]))
            return 1;
    }for (unsigned i = 0; i < sizeof(cases) / sizeof(cases[0]); ++i) {
#ifdef WOTS_DEMO_MODE
        if (cases[i].hardware_mode != WOTS_DEMO_MODE)
            continue;
#endif
        if (run_case(&cases[i]))
            return 1;
    }
    return 0;
}
