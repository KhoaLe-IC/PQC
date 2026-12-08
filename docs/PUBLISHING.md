# Publishing the public PQC project

Run Git commands from `PQC-git/`. Its sibling `PQC-local/` holds active work and research material. Import selected milestones into the public project.

1. Stage the intended source, tests and documentation. Review `git diff --cached --stat` and `git diff --cached --check`.
2. Preserve original third-party licenses, upstream revision records and modification notices. Record the license status of first-party work.
3. Run `python3 scripts/check_repository.py` and the regression commands in the [RTL project README](../slh-dsa-shake-rtl/README.md).
4. Verify the staged source from a fresh checkout or archive and verify the remote ref after pushing.

Previously tracked documents may still appear in older commits. Review repository history separately before making any decision about its retention. The separate WOTS checkout and the SPHINCS+ submodule each have their own Git history.
