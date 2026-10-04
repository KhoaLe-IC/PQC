# Basu 2019 — reading reference, not a qualified SoC baseline

[Primary preprint](https://eprint.iacr.org/2019/047)

HLS FPGA/ASIC study with SPHINCS+ resource and latency tables. SPHINCS+ signature generation and verification are synthesized as separate designs. No CPU integration or SoC-level WOTS/FORS interface has been verified. Keep resource/latency rows tied to the corresponding operation; combining signing area with verification latency would be invalid. No dedicated WOTS/FORS measurements were verified.

This PDF is retained for implementation methodology and HLS comparisons only, outside the qualified comparison count.
