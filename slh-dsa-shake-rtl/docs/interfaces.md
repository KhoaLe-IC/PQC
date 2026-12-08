# WOTS+ accelerator interfaces

The AXI wrapper exposes AXI4-Lite control registers and 32-bit AXI4-Stream input and output. The Avalon wrapper exposes Avalon-MM control registers and 32-bit Avalon-ST streams. Inside the core, byte 0 of each word is in bits `[7:0]`. The Avalon wrapper reverses the bytes of each input and output word when `BYTE_SWAP=1` (the default). On input the final word of each batch needs the last marker. Intermediate job boundaries may also carry it. On output the wrapper marks the final word of the batch.

| MODE | Operation | Input fields in order | Input | Output |
| --- | --- | --- | ---: | --- |
| 0 | `PKGEN` | `PK.seed`, `ADRS`, reserved message field, `SK.seed` | 80 B | 16 B public key |
| 1 | `SIGN` | `PK.seed`, `ADRS`, 16-byte message input, `SK.seed` | 80 B | 560 B signature |
| 2 | `PK_FROM_SIG` | `PK.seed`, `ADRS`, 16-byte message input, 35 signature elements | 624 B | 16 B recovered public key |

The seeds and signature elements are 16 bytes each. `ADRS` is 32 bytes. The complete [register definitions](../rtl/include/wots_defs.vh) and [batch control logic](../rtl/soc/wots_accel_core.v) describe the CSR map. Set `JOB_COUNT` at offset `0x10` and `MODE` at `0x14`, then write the `START` bit to `CTRL` at `0x08`. `STATUS` at `0x0C` exposes `RUNNING`, `DONE` and `ERROR`. Offset `0x3C` reports the number of jobs transmitted.

## SHAKE256 service

The [service](../rtl/shake/shake256_service.v) has three ready/valid channels. Transfer occurs at the rising clock edge when both signals are asserted.

1. The request carries the input length, requested output length and tag.
2. The client sends input bytes packed into 64-bit beats. The input length determines how many bytes are accepted in the final beat.
3. The service returns output in 64-bit beats with the request tag and a last-beat marker.

In [`wots_engine`](../rtl/wots/wots_engine.v), each chain lane has its own service for PRF and F calls. The controller borrows service 0 to compress the chain endpoints into the WOTS+ public key for `PKGEN` and `PK_FROM_SIG`.
