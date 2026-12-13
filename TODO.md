# TODO

Active tasks and upcoming CLI features for **SteelScript**:

## CLI & Reporting
- [ ] **`steel report "<message>"`** — Add a built-in CLI command to report bugs or security issues directly from the terminal:
  - Attach installed version (`steel version`), toolchain diagnostics (`steel doctor`), and recent `steel logs`.
  - Include a directory/file tree snapshot of the SteelScript installation and active project (`tree` / `find`).
  - Include version comparison and diffs (`git diff` / changelog diff) between the user's currently installed version and the latest GitHub release.

## Next Steps
- [ ] Update `README.md` to remove the paused development notice and document new CLI commands.
- [ ] Expand `raylib` bindings and diagnostics in `transpile.sh`.
