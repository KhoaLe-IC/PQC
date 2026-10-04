# AXIOS interface learning notes

These notes describe the pinned source snapshot; they are not an author-issued formal specification. Read SOURCE.md for provenance.

Read host/host.cpp → mm2s/mm2s.cpp → s2mm/s2mm.cpp → aie_plio/src/project.h, under XMSS/keygen.

- The host allocates XRT buffer objects, launches memory-to-stream and stream-to-memory kernels, runs the AIE graph, waits for completion and synchronizes the output buffer back to the host.
- The memory movers declare an AXI memory master, AXI Stream data port and AXI-Lite control interface in HLS pragmas.
- Their size argument counts 32-bit words, not bytes. Both loops request initiation interval 1; this pragma alone does not prove achieved DDR bandwidth or stall-free operation.
- The supplied s2mm loop consumes exactly size words and copies data to memory. It does not terminate on TLAST. A missing stream word can therefore leave completion waiting; your specification must define transfer lengths and error/timeout behavior explicitly.
- AIE tiles and graph scheduling are Versal-specific. Artix-7 requires an RTL compute engine in place of the AIE graph. Reuse the separation of compute and data movement as an architectural lesson, not as proof that the design ports directly.

No implementation or synthesis was performed. No FORS graph was identified in this artifact.
