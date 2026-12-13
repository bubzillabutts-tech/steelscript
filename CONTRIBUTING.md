# Contributing to SteelScript

Thanks for your interest in contributing to **SteelScript**! Whether you want to expand the standard library, improve the C transpiler, or help maintain the package registry, pull requests and ideas are always welcome.

## Project Structure

Here is a quick map of where everything lives so you can jump right in:

* `main.sh` — Main CLI entry point (`steel` command routing).
* `transpile.sh` — Handles translating `.st` syntax into C code and compiling with `gcc`.
* `runtime/` — C runtime headers and `raylib` bindings (2D/3D graphics, audio, physics, input).
* `packages.sh` & `rentry_reg.py` — Handles `steel publish`, `steel get`, and the decentralized Rentry package registry.
* `PKGBUILD` & `.SRCINFO` — Arch Linux packaging files.

## Local Development Setup

1. **Fork & Clone** the repository locally.
2. **Install Dependencies** (Arch Linux):
   ```bash
   sudo pacman -S gcc python raylib curl git base-devel
   ```
3. **Test Your Changes:**
   * You can test CLI scripts directly via `./main.sh` before doing a full system install.
   * Run `steel doctor` to verify your toolchain and runtime headers are linked properly.
   * Test compiling and running a sample project with `steel new test_proj && cd test_proj && steel run`.

## Areas Where Help Is Needed

* **Standard Library & Bindings:** Expanding the 520+ built-in commands and `raylib` wrappers in `runtime/`.
* **Compiler & Diagnostics:** Improving `.st` -> C transpilation edge cases and error reporting in `transpile.sh`.
* **Cross-Distro Support:** Adding clean install scripts for Debian/Ubuntu and Fedora alongside `PKGBUILD`.
* **Registry & Tooling:** Hardening `rentry_reg.py` and adding new CLI quality-of-life commands.

## Submitting a Pull Request

1. Create a new branch for your feature or fix (`git checkout -b feat/your-feature`).
2. Keep changes focused and test them against an example `.st` file.
3. Open a Pull Request describing what you changed and why!
