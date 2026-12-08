# SteelScript (`.st`) — v3.0.0

**A simpler, Rust-inspired compiled programming language for Arch Linux** with **520+ built-in commands**, **2D/3D graphics (`raylib`)**, **audio & input**, **2D rigid-body physics**, and a **zero-account decentralized package registry**.

---

## Highlights in v3.0.0
* **Native C Compilation (`gcc -O2`):** Clean, readable `.st` syntax transpiles directly into fast native machine code.
* **520+ Built-In Standard Library Commands:**
  * **Windowing & Display:** Multi-monitor queries, fullscreen/window controls, FPS targets, screenshots, cursor control.
  * **2D & 3D Graphics (`raylib`):** Primitives, rounded shapes, 2D/3D cameras, cubes, spheres, cylinders, 3D grids, textures, sprites, and fonts.
  * **Audio & Input:** Keyboard, mouse, gamepad axis/buttons, and sound playback.
  * **2D Rigid-Body Physics Engine:** Dynamic/static boxes and circles, gravity, velocity, forces, impulses, restitution, friction, and collision detection.
  * **Math, Easing & System:** Trigonometry, vectors, easing curves, file I/O, shell execution, string manipulation, and timers.
* **Decentralized Zero-Account Package Ecosystem:**
  * Create packages with `steel newpackage <name>` (`type=Steel+Package`).
  * Publish globally without an account or API key using `steel publish <name>`.
  * Install packages by name from anywhere using `steel package get <name>` (or list them in `.conf` for automatic download on build).
  * Call package functions cleanly with namespace dot-syntax: `math.square(5)`.

---

## Installation (Arch Linux)
```bash
git clone https://github.com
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

### 2. Example: 2D Physics + Graphics + Package Call (`files/main.st`)
```rust
func main() = {
    win_open(800, 600, "Steel v3.0.0 Demo")
    win_fps(60)
    phys_init(0.0, 900.0)

    var floor_id = phys_static_box(0.0, 560.0, 800.0, 40.0)
    var ball = phys_circle(400.0, 100.0, 28.0, 1.0, 0.88)

    while !win_should_close() {
        phys_step(win_delta())
        draw_begin()
        clear_bg(18, 22, 30)
        draw_rect(0, 560, 800, 40, 50, 180, 110)
        draw_circle(phys_x(ball), phys_y(ball), phys_r(ball), 80, 170, 255)
        draw_fps(16, 16)
        draw_end()
    }
    win_close()
}
```

### 3. Create, Publish & Use Packages
```bash
steel newpackage math          # Scaffolds math-package/ (type=Steel+Package)
steel publish math             # Publishes globally with zero accounts
steel package get math         # Downloads 'math' from anywhere on Earth
```
Then add `math` under `[PACKAGES]` in `.conf` and call `math.is_prime(17)` in your code!

---

## CLI Reference
* `steel new <name>` — Create a new Steel project (`type=Steel+Project`)
* `steel newpackage <name>` — Create a new Steel package (`<name>-package`, `type=Steel+Package`)
* `steel build [dir]` — Compile `files/main.st` + `[PACKAGES]` into a native binary
* `steel run [dir]` — Build and immediately execute the compiled binary
* `steel publish <file.st|dir>` — Publish a package or project online (no account required)
* `steel package get <name|url>` — Download & install a library from the global registry or any URL
* `steel package online` — List available online Steel libraries
* `steel delete <name> [--yes]` — Safely remove a Steel project or package (`.footprint` verified)
* `steel update` — Pull and install the latest release from GitHub
* `steel help` / `steel helpcode` — View full CLI and language documentation
