// Shared constants for the WOTS+ (SLH-DSA-SHAKE-128f) accelerator.
// Byte strings are stored with byte 0 in bits [7:0] everywhere (bus words,
// 64-bit SHAKE beats, 128-bit chain values and the 256-bit ADRS).
`ifndef WOTS_DEFS_VH
`define WOTS_DEFS_VH

// Algorithm parameters (SLH-DSA-SHAKE-128f, FIPS 205)
`define WOTS_N_BYTES        16
`define WOTS_LEN            35
`define WOTS_LEN1           32
`define WOTS_W_MAX_STEP     15

// Hash message lengths in bytes (before SHAKE padding)
`define WOTS_F_IN_BYTES     16'd64     // PK.seed || ADRS || X
`define WOTS_TLEN_IN_BYTES  16'd608    // PK.seed || ADRS || 35 x 16 B
`define WOTS_HASH_OUT_BYTES 8'd16

// ADRS type codes (byte 19 of the 32-byte ADRS)
`define WOTS_ADRS_WOTS_HASH 8'd0
`define WOTS_ADRS_WOTS_PK   8'd1
`define WOTS_ADRS_WOTS_PRF  8'd5

// Job slot layout: one entry = 16 bytes = 128 bits
`define WOTS_ENT_SEED       6'd0       // PK.seed
`define WOTS_ENT_ADRS_LO    6'd1       // ADRS bytes 0..15  (layer, tree)
`define WOTS_ENT_ADRS_HI    6'd2       // ADRS bytes 16..31 (type, keypair, chain, hash)
`define WOTS_ENT_MSG        6'd3       // 16-byte message digest input to base_w
`define WOTS_ENT_SKSEED     6'd4       // SK.seed (PKGEN / SIGN frames only)
`define WOTS_ENT_SIG0       6'd4       // sig[i] at entry 4 + i (PK_FROM_SIG only)
`define WOTS_SLOT_ENTRIES   39
`define WOTS_FRAME_WORDS_PFS  8'd156   // PK_FROM_SIG: 624 bytes / 4
`define WOTS_FRAME_WORDS_KEY  8'd20    // PKGEN / SIGN: 80 bytes / 4

// Operation modes (CSR MODE register; same codes as WOTS_Engine wots_regs.h)
`define WOTS_MODE_PKGEN       2'd0     // in: seed,ADRS,msg(ignored),SK.seed  out: 16 B PK
`define WOTS_MODE_SIGN        2'd1     // in: seed,ADRS,msg,SK.seed           out: 560 B sig
`define WOTS_MODE_PK_FROM_SIG 2'd2     // in: seed,ADRS,msg,sig[35]           out: 16 B PK
`define WOTS_MODES_SUPPORTED  8'h07

// CSR byte offsets
`define WOTS_CSR_ID          8'h00
`define WOTS_CSR_VERSION     8'h04
`define WOTS_CSR_CTRL        8'h08
`define WOTS_CSR_STATUS      8'h0C
`define WOTS_CSR_JOB_COUNT   8'h10
`define WOTS_CSR_MODE        8'h14
`define WOTS_CSR_IRQ_EN      8'h18
`define WOTS_CSR_ERROR_CODE  8'h1C
`define WOTS_CSR_CYC_TOTAL   8'h20
`define WOTS_CSR_CYC_ENGINE  8'h24
`define WOTS_CSR_HASH_COUNT  8'h28
`define WOTS_CSR_SVC_BUSY    8'h2C
`define WOTS_CSR_WAIT_SLOT   8'h30
`define WOTS_CSR_RX_STALL    8'h34
`define WOTS_CSR_TX_STALL    8'h38
`define WOTS_CSR_JOBS_DONE   8'h3C

`define WOTS_ID_VALUE        32'h574F5453  // "WOTS"
`define WOTS_HW_VERSION      8'd1

// ERROR_CODE bits (sticky, cleared by START or soft reset)
`define WOTS_ERR_BAD_MODE    0
`define WOTS_ERR_ZERO_JOBS   1
`define WOTS_ERR_RX_EARLY_LAST 2
`define WOTS_ERR_RX_NO_LAST  3
`define WOTS_ERR_ENGINE      4

`endif
