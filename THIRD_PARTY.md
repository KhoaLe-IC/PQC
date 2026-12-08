# Third-party material

## SHAKE256 RTL

The WOTS implementation uses an Apache-2.0 subset of the Keccak RTL from `quannguyen247/keccak-mlkem` at revision `ba2f2e0748f144f6d86954d92253bfa5ebea4f02`. The [implementation snapshot](slh-dsa-shake-rtl/rtl/third_party/keccak-mlkem/) includes local formatting and comment edits, the [upstream license](slh-dsa-shake-rtl/rtl/third_party/keccak-mlkem/LICENSE), and [file provenance](slh-dsa-shake-rtl/rtl/third_party/keccak-mlkem/UPSTREAM.json).

The [earlier hardware snapshot](hardware/legacy/third_party/keccak-mlkem/) retains its own license and provenance.

## SPHINCS+ reference software

The [reference checkout](software/sphincsplus-dev/) is a Git submodule with origin https://github.com/quannguyen247/sphincsplus-dev. Its source and license are maintained upstream.

## Original work and local references

A license for original project code has yet to be selected. The upstream Apache-2.0 license applies to the attributed Keccak files.

Downloaded papers, research reports and archived reference graphics belong in `PQC-local/`. Documents tracked in previous revisions can still appear in Git history.
