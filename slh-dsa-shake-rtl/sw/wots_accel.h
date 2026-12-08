/* Register map of wots_accel_core (hardware version 1). Mirrors
 * rtl/include/wots_defs.vh; keep them in sync. All registers 32-bit. */
#ifndef WOTS_ACCEL_H
#define WOTS_ACCEL_H
#include <stdint.h>

#define WOTS_REG_ID          0x00u  /* RO  0x574F5453 "WOTS"                 */
#define WOTS_REG_VERSION     0x04u  /* RO  [7:0] ver, [15:8] lanes, [23:16] mode mask */
#define WOTS_REG_CTRL        0x08u  /* WO  bit0 START, bit1 SOFT_RESET        */
#define WOTS_REG_STATUS      0x0Cu  /* RW  see below; write 1 to clear DONE/ERR */
#define WOTS_REG_JOB_COUNT   0x10u  /* RW  jobs in this batch (1..65535)       */
#define WOTS_REG_MODE        0x14u  /* RW  0 PKGEN, 1 SIGN, 2 PK_FROM_SIG      */
#define WOTS_REG_IRQ_EN      0x18u  /* RW  bit0 DONE, bit1 ERROR               */
#define WOTS_REG_ERROR_CODE  0x1Cu  /* RO  sticky error bits                   */
#define WOTS_REG_CYC_TOTAL   0x20u  /* RO  cycles START .. last output word    */
#define WOTS_REG_CYC_ENGINE  0x24u  /* RO  cycles the engine was busy          */
#define WOTS_REG_HASH_COUNT  0x28u  /* RO  SHAKE requests issued (F + T_len)   */
#define WOTS_REG_SVC_BUSY    0x2Cu  /* RO  sum over lanes of service-busy cycles */
#define WOTS_REG_WAIT_SLOT   0x30u  /* RO  engine idle waiting for input data  */
#define WOTS_REG_RX_STALL    0x34u  /* RO  input stream back-pressured (slots full) */
#define WOTS_REG_TX_STALL    0x38u  /* RO  output stream waiting for DMA       */
#define WOTS_REG_JOBS_DONE   0x3Cu  /* RO  jobs fully output in this batch     */

#define WOTS_CTRL_START      (1u << 0)
#define WOTS_CTRL_SOFT_RESET (1u << 1)
#define WOTS_STATUS_RUNNING  (1u << 0)
#define WOTS_STATUS_DONE     (1u << 1)
#define WOTS_STATUS_ERROR    (1u << 2)
#define WOTS_STATUS_ENG_BUSY (1u << 3)
#define WOTS_STATUS_RX_ACTIVE (1u << 4)

#define WOTS_ERR_BAD_MODE      (1u << 0)
#define WOTS_ERR_ZERO_JOBS     (1u << 1)
#define WOTS_ERR_RX_EARLY_LAST (1u << 2)
#define WOTS_ERR_RX_NO_LAST    (1u << 3)
#define WOTS_ERR_ENGINE        (1u << 4)

#define WOTS_MODE_PKGEN       0u
#define WOTS_MODE_SIGN        1u
#define WOTS_MODE_PK_FROM_SIG 2u

/* DMA frames. Bytes are sent in memory order (byte 0 first). ADRS integer
 * fields are big-endian per FIPS 205; supply a WOTS_HASH base address
 * (type 0, chain 0, hash 0) with layer / tree / keypair filled in.
 * All jobs of one batch use the mode in WOTS_REG_MODE.
 *
 *   mode         MM2S bytes/job          S2MM bytes/job
 *   PKGEN        80  (wots_key_job_t)    16  (wots_pk_t)
 *   SIGN         80  (wots_key_job_t)    560 (wots_sig_t)
 *   PK_FROM_SIG  624 (wots_pfs_job_t)    16  (wots_pk_t)                   */
typedef struct {
    uint8_t pk_seed[16];
    uint8_t adrs[32];
    uint8_t msg[16];               /* ignored by PKGEN (send zeros)        */
    uint8_t sk_seed[16];           /* secret: clear the buffer after use   */
} wots_key_job_t;

typedef struct {
    uint8_t pk_seed[16];
    uint8_t adrs[32];
    uint8_t msg[16];
    uint8_t sig[35][16];
} wots_pfs_job_t;

typedef struct { uint8_t pk[16]; } wots_pk_t;
typedef struct { uint8_t sig[35][16]; } wots_sig_t;

_Static_assert(sizeof(wots_key_job_t) == 80, "PKGEN/SIGN frame size");
_Static_assert(sizeof(wots_pfs_job_t) == 624, "PK_FROM_SIG frame size");
_Static_assert(sizeof(wots_sig_t) == 560, "signature size");

#endif
