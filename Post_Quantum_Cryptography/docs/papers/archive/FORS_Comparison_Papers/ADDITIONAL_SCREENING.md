# Additional primary-source screening

These checks narrow the remaining search. None of the following has been silently promoted to a qualified SoC WOTS/FORS baseline.

| Reference | Evidence inspected | Decision |
|---|---|---|
| López–Cumplido, TRETS 2024 | Publisher Tables 5–7, CPU integration description | Resources and full-system speedup verified; see publisher evidence card. Standalone WOTS/FORS latency missing. |
| Ghanem et al., ERTS 2026 | Author PDF, Table 2, Traveo II CYT2B7 / Cortex-M4F / Cortex-M0+ architecture | Genuine MCU hash offload, useful reading; FPGA hardware area metrics absent. |
| Román–Baturone, DOI 10.1007/978-3-030-94285-4_8 | Institutional accepted manuscript, evaluation section | ESP32 software secure boot; discussion of another Cyclone-V accelerator is related work, not this paper's hardware implementation. No new hardware baseline. |
| GMU Round-2 benchmark report, 2020 | Sections 4.2–4.4, Figures 1–2, SPHINCS+ table row | DMA integration methodology retained for learning. SPHINCS+ HLS figures belong to a cited external implementation; report's DMA platform does not verify a new SPHINCS+ SoC. |
| Automotive FOTA, DOI 10.1016/j.compeleceng.2024.109327 | Institutional abstract | Acceleration targets Dilithium/Falcon, not a verified WOTS/FORS implementation. |
| Huang et al., DOI 10.1109/ICAACE69793.2026.11509228 | Bibliographic discovery only | Merkle-tree hardware candidate; primary full text and CPU integration not verified. Secondary abstract numbers are not accepted as primary measurement evidence. |
| PESA / OSA | Publisher metadata, institutional publication/thesis catalogues | Full resource/performance tables still needed. |
| RVSLH | CityU institutional record and author laboratory publication page | CPU architecture identified, full primary measurement tables still unavailable. |

## Sources

- [López publisher](https://doi.org/10.1145/3653459)
- [Ghanem author PDF](https://bcolombier.fr/assets/PDFs/ACCB_Implementing_26.pdf)
- [Román institutional manuscript](https://idus.us.es/server/api/core/bitstreams/9b6e91c4-3fd0-454e-b993-69fb400a947b/content)
- [GMU benchmark report](https://cryptography.gmu.edu/athena/PQC/report/GMU_PQC_2020_SW_HW_v1.pdf)
- [GMU hardware interface specification](https://cryptography.gmu.edu/athena/PQC/PQC_HW_API.pdf)
- [Automotive FOTA institutional record](https://arpi.unipi.it/handle/11568/1244807)
- [RVSLH author laboratory page](https://cityuhk-calas.github.io/publication/dblp-journalstvlsi-ye-lwch-25/)

The objective remains open: ten qualifying SoC papers for each operation category, with resource/performance evidence and an implementation specification per category, have not been demonstrated. Additional PDFs and generic interface specifications do not satisfy that count on their own.

## Public access follow-up

User confirmed no institutional IEEE/Springer access. DOI-based OpenAlex checks for PESA, OSA, RVSLH, Huang TCSI 2025 and Huang ISCAS 2024 each returned a closed publisher location without a PDF URL. Targeted author/preprint searches did not produce a new verified full text in this pass. This is an access limitation, not proof of absent implementation metrics. All five remain pending; counts are unchanged.
