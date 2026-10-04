# SLotH interface study

This is a learning note derived from the pinned author source in SOURCE.md, not a formal specification written by the authors. The snapshot is incomplete and is not a buildable replacement for the repository.

Read drv/sloth_map.h → drv/sloth_shake.c → rtl/keccak_sloth.v → rtl/sloth_top.v.

The driver header defines Keccak base address 0x15000000. Entries are 32-bit word indices, so the byte offset is index × 4.

| Header symbol | Word index | Byte offset | Purpose |
|---|---:|---:|---|
| KECC_MEMA | 0 | 0x000 | Keccak state window |
| KECC_ADRS | 50 | 0x0C8 | Address input |
| KECC_SEED | 58 | 0x0E8 | Public seed |
| KECC_SKSD | 66 | 0x108 | Secret seed |
| KECC_CTRL / STAT / TRIG | 120 | 0x1E0 | Control/status interface |
| KECC_STOP | 121 | 0x1E4 | Round stop configuration |
| KECC_SECN | 122 | 0x1E8 | Security-size configuration |
| KECC_CHNS | 123 | 0x1EC | Chaining configuration |

Audit caution: the RTL introductory comment swaps the seed/address labels relative to the header. The implemented localparams define ADRS=50 and SEED=58; adrs_w reads KECC_ADRS, seed_m reads KECC_SEED, and the driver initializes the seed through KECC_SEED and binds ctx->adrs through KECC_ADRS. Actual RTL and driver therefore agree with the header. The introductory comment is the inconsistent part; comments alone are insufficient evidence.

For WOTS, trace the chain driver and repeated F operations. For FORS, trace shake_fors_hash_16 and its combined PRF/F operation. Full tree scheduling remains firmware work in this architecture.

Reusable lessons: explicitly define register units, seed lifetime, address encoding, trigger/busy protocol and operation modes. Your DMA descriptor format, external DRAM access, multiple lanes, arbitration, interrupts and error handling require a new specification; this source does not verify those requirements.
