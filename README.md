> **Note:** Development is currently paused, so this project may not receive updates for a while.

# SteelScript (`.st`) — v5.2.0

**A simpler, Rust-inspired compiled programming language for Arch Linux** featuring **custom `struct` types**, **dynamic lists (`[int]`, `[float]`, `[text]`, `[bool]`)**, **`match` pattern matching**, **520+ built-in commands** (2D/3D `raylib` graphics, audio, input, and 2D rigid-body physics), **persistent error logging**, and a **zero-account decentralized package & project registry**.

---

## What's New in v5.2.0
* **Custom `struct` Data Types:** Define structured types (`struct Player { x: float, y: float, hp: int }`) with clean field access (`p.x = p.x + 5.0`).
* **Dynamic Lists & `for ... in` Loops:** First-class `[int]`, `[float]`, `[text]`, and `[bool]` lists with `list_push()`, `list_len()`, `list_get()`, `list_set()`, `list_pop()`, `list_clear()`, and `for item in list`.
* **`match` Pattern Matching:** Clean Rust-style `match` blocks with wildcard `_ =>` arms.
* **One-Command Global Project & Package Sharing:**
  * `steel publish <name>` — Publish any project or package globally with zero accounts or API keys.
  * `steel get <name>` — Clone and compile a published project into `./<name>/` in under 2 seconds.
  * `steel package get <name>` — Install any published library into your global registry by name.
  * `steel help <package>` — View a package's `files/help` manual page directly in the terminal.
* **Diagnostics & Versioning:** Built-in environment checker (`steel doctor`), persistent error log at `~/.local/share/steel/errors.log` (`steel logs` / `steel logs clear`), and `steel version`.

---

## Installation (Arch Linux)
```bash
git clone https://github.com/bubzillabutts-tech/steelscript.git
cd steelscript
makepkg -si
```

---

## Quick Start

### 1. Create & Run a Project
```bash
steel new hello
cd hello
steel run
```

### 2. Example: `struct`, Dynamic Lists & `match` (`files/main.st`)
```rust
struct Enemy {
    name: text,
    hp: int
}

func main() = {
    var e: Enemy = Enemy { name: "Slime", hp: 30 }
    var scores: [int] = [10, 25, 50]
    list_push(scores, 100)

    for s in scores {
        say("Score: {s}")
    }

    match e.hp {
        0 => say("{e.name} defeated!"),
        _ => say("{e.name} has {e.hp} HP remaining.")
    }
}
```

### 3. Packages & Global Registry (Zero Accounts Required)
```bash
steel newpackage math          # Scaffolds math-package/ with files/main.st & files/help
steel publish math             # Publishes globally with zero accounts
steel package get math         # Installs 'math' from anywhere on Earth
steel help math                # Reads math's files/help manual page
steel get steel_term           # Clones & builds a published project in 1 command
```

---

## CLI Reference
* `steel new <name>` — Create a new Steel project (`type=Steel+Project`)
* `steel newpackage <name>` — Create a new Steel package (`<name>-package`, `type=Steel+Package`)
* `steel build [dir]` — Compile `files/main.st` + `[PACKAGES]` into a native binary (`gcc -O2`)
* `steel run [dir]` — Build and immediately execute the compiled binary
* `steel publish <file.st|dir> [name]` — Publish a project or package online (no account required)
* `steel get <name>` — Clone and build a published project in seconds
* `steel package get <name|url> [name]` — Download & install a library from the global registry or any URL
* `steel delete <name> [--yes]` — Safely remove a Steel project or package (`.footprint` verified)
* `steel doctor` — Check toolchain dependencies, runtime headers, and installation paths
* `steel logs [clear]` — View or clear the persistent Steel error log
* `steel update` — Pull and install the latest release from GitHub
* `steel version` — Show the installed SteelScript version
* `steel help [package]` — Show CLI reference, or show docs for a specific package
* `steel helpcode` — View the full `.st` language & 520+ function standard library reference
## Versioning & Releases

SteelScript uses `vMAJOR.MINOR.PATCH`:
* **Major (`v5.x.x` -> `v6.0.0`):** Huge new features and language milestones.
* **Minor (`v5.1.x` -> `v5.2.0`):** Major bug fixes and stability improvements.
* **Patch (`v5.2.0` -> `v5.2.1`):** Quality-of-life tweaks and small fixes.

## Community & Transparency

* **Got ideas, games, or questions?** Jump into the [GitHub Discussions](https://github.com/bubzillabutts-tech/steelscript/discussions/1) tab!
* **How it's built:** I designed the syntax, architecture, CLI workflow, and package system, using AI as a coding assistant to help write and iterate on the implementation.


## Prerequisites

SteelScript requires the following system tools and libraries:

| Dependency | Purpose |
| :--- | :--- |
| `gcc` | Compiles transpiled C code into native binaries |
| `python3` | Runs transpiler and build tooling |
| `raylib` | Graphics and windowing headers/libraries |
| `curl` & `git` | Fetches templates, updates, and repositories |
| `makepkg` | Builds Arch Linux packages *(Arch only)* |

### Quick Install
* **Arch Linux:** `sudo pacman -S gcc python raylib curl git base-devel`
* **Ubuntu / Debian:** `sudo apt install gcc python3 libraylib-dev curl git`
* **Fedora:** `sudo dnf install gcc python3 raylib-devel curl git`
