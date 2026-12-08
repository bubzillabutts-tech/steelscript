#!/bin/bash
APP_DIR="/usr/share/steel"
HELPERS="$APP_DIR/.helpers"
PKG_REGISTRY="$HOME/.local/share/steel/packages"

CMD="$1"
SUBCMD="$2"
ARG3="$3"
ARG4="$4"

steel_fail() {
    local stage="$1" what="$2" file="$3" thing="$4" how="$5"
    local now="$(date '+%Y-%m-%d %H:%M:%S')"
    printf '\n============================================================\n[STEEL %s] %s\n  WHAT : %s\n  FILE : %s\n  THING: %s\n  HOW  : %s\n============================================================\n' "$stage" "$now" "$what" "$file" "$thing" "$how" >&2
    exit 1
}

show_help() {
    printf '======================================================================\n'
    printf '  STEEL TOOLCHAIN v%s — A simpler, Rust-inspired language (.st)\n' "$("$HELPERS/version")"
    printf '======================================================================\n\n'
    printf 'PROJECT COMMANDS:\n'
    printf '  steel new <name>                       Create a new Steel project (.conf, .footprint, files/)\n'
    printf '  steel build [dir]                      Compile files/main.st + [PACKAGES] into a native binary\n'
    printf '  steel run [dir]                        Build and immediately execute the compiled project binary\n'
    printf '  steel delete <name> [--yes]            Safely delete a Steel project (verifies .footprint first)
  steel update                           Fetch and install the latest SteelScript release from GitHub\n\n'
    printf 'PACKAGE MANAGER COMMANDS:\n'
    printf '  steel package make <file.st> <name>    Publish a .st file as a reusable global Steel package\n'
    printf '  steel package install <name>           Add a package from your registry to the current project'\''s .conf\n'
    printf '  steel package delete <name>            Remove a package from the current project'\''s .conf\n'
    printf '  steel package delete <name> --global   Delete a package permanently from your global registry\n'
    printf '  steel package list                     Show packages installed in the current project & global registry\n\n'
    printf 'INFO & HELP COMMANDS:\n'
    printf '  steel help | --help | -h               Show this CLI command reference\n'
    printf '  steel helpcode                         Show all Steel (.st) language syntax & built-in functions\n'
    printf '  steel --version | -v                   Display the installed Steel version\n'
    printf '======================================================================\n'
}

show_helpcode() {
    printf '======================================================================\n'
    printf '  STEEL (.st) LANGUAGE & STANDARD LIBRARY REFERENCE\n'
    printf '======================================================================\n\n'
    printf '1. FUNCTIONS:\n'
    printf '  func main() = { ... }                    Entry point of every Steel program\n'
    printf '  func add(a: int, b: int) -> int = {      Standard block function with return type\n'
    printf '      return a + b\n'
    printf '  }\n'
    printf '  func double(x: int) -> int = x * 2       Single-line arrow function\n\n'
    printf '2. VARIABLES & TYPES:\n'
    printf '  var x = 10                               Mutable variable (type inferred automatically)\n'
    printf '  var name: text = "Steel"                 Explicit type annotation\n'
    printf '  const PI: float = 3.14159                Immutable constant\n'
    printf '  Types: int, float, text, bool, void\n\n'
    printf '3. PRINTING & STRING INTERPOLATION:\n'
    printf '  say("Hello, {name}!")                    Print with newline + {var} interpolation\n'
    printf '  say("Count: {}", count)                  Print with positional {} placeholder\n'
    printf '  print("Loading... ")                     Print without newline\n\n'
    printf '4. USER INPUT & TERMINAL:\n'
    printf '  var user = ask("Enter your name: ")      Prompt user and read line as text\n'
    printf '  clear()                                  Clear the terminal screen\n'
    printf '  sleep(500)                               Pause execution for N milliseconds\n\n'
    printf '5. FILES & SYSTEM / SHELL:\n'
    printf '  save("notes.txt", "Hello!")              Write text to a file\n'
    printf '  var data = load("notes.txt")             Read entire file contents as text\n'
    printf '  if exists("notes.txt") { ... }           Check if a file exists (returns bool)\n'
    printf '  var out = shell("ls -la")                Run a Bash/Linux command and capture output\n'
    printf '  var home = env("HOME")                   Read an environment variable\n\n'
    printf '6. STRING & CONVERSION HELPERS:\n'
    printf '  len(str)                                 Length of text (returns int)\n'
    printf '  upper(str) / lower(str)                  Convert text to UPPERCASE or lowercase\n'
    printf '  contains(str, "sub")                     Check if text contains substring (bool)\n'
    printf '  eq(str1, str2)                           Compare two text strings for equality (bool)\n'
    printf '  join_str(a, b)                           Concatenate two text strings\n'
    printf '  to_int("42") / to_float("3.14")          Convert text to int or float\n'
    printf '  to_text(42)                              Convert int to text\n\n'
    printf '7. MATH & RANDOM:\n'
    printf '  rand(1, 100)                             Random integer between min and max (inclusive)\n'
    printf '  clamp(val, 0, 10)                        Clamp an integer between lo and hi\n'
    printf '  abs(x), min(a, b), max(a, b)             Standard integer math\n'
    printf '  sqrt(x), pow(base, exp)                  Floating-point math\n\n'
    printf '8. CONTROL FLOW & LOOPS:\n'
    printf '  if x > 10 { ... } elif x == 10 { ... } else { ... }\n'
    printf '  unless is_ready { ... }                  Runs block if condition is FALSE\n'
    printf '  repeat 5 { ... }                         Repeat block N times\n'
    printf '  for i in 0..10 { ... }                   Loop 0 to 9 (exclusive)\n'
    printf '  for i in 0..=10 { ... }                  Loop 0 to 10 (inclusive)\n'
    printf '  while running { ... }                    Loop while condition is TRUE\n'
    printf '  until done { ... }                       Loop until condition becomes TRUE\n\n'
    printf '9. ERROR HANDLING:\n'
    printf '  panic("Something went wrong!")           Abort immediately with a formatted Steel error report\n'
    printf '======================================================================\n'
}

delete_project() {
    local target="$1" force="$2"
    [[ -z "$target" ]] && steel_fail "CLI ERROR" "Missing project name" "$PWD" "steel delete" "Specify which Steel project to delete: steel delete <project_name>"
    local proj_dir="$(realpath -m "$target")"
    [[ ! -d "$proj_dir" ]] && steel_fail "FILE ERROR" "Project directory does not exist" "$proj_dir" "$target" "Check the folder name and path."
    local footprint="$proj_dir/.footprint"
    [[ ! -f "$footprint" ]] && steel_fail "SAFETY ERROR" "Refusing to delete: missing .footprint file" "$proj_dir" "$target" "Only folders with '.footprint' can be removed."
    local fp_type="$(awk '/^\[TYPE\]$/{in_type=1;next} /^\[/{in_type=0} in_type && /^type=/{sub(/^type=/,"");print;exit}' "$footprint" | tr -d '\r[:space:]')"
    [[ "$fp_type" != "Steel" ]] && steel_fail "SAFETY ERROR" "Invalid .footprint project type ('$fp_type')" "$footprint" "type=$fp_type" "Expected 'type=Steel'."
    if [[ "$force" != "--yes" && "$force" != "-y" ]]; then
        printf "Are you sure you want to permanently delete Steel project '%s'? [y/N]: " "$proj_dir"
        read -r confirm
        [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo "Deletion cancelled."; exit 0; }
    fi
    rm -rf "$proj_dir"
    echo "Deleted Steel project '$target'!"
}

manage_packages() {
    mkdir -p "$PKG_REGISTRY"
    case "$SUBCMD" in
        make)
            [[ -z "$ARG3" || -z "$ARG4" ]] && steel_fail "CLI ERROR" "Missing arguments" "$PWD" "steel package make" "Usage: steel package make <file.st> <name>"
            [[ ! -f "$ARG3" ]] && steel_fail "FILE ERROR" "Source .st file not found" "$(realpath -m "$ARG3")" "$ARG3" "Verify the file exists."
            [[ ! "$ARG4" =~ ^[a-zA-Z0-9_-]+$ ]] && steel_fail "PACKAGE ERROR" "Invalid package name" "$ARG3" "$ARG4" "Use only letters, numbers, '-' or '_'."
            cp "$ARG3" "$PKG_REGISTRY/${ARG4}.st" && echo "Published package '$ARG4' from $ARG3!"
            ;;
        install)
            [[ -z "$ARG3" ]] && steel_fail "CLI ERROR" "Missing package name" "$PWD" "steel package install" "Usage: steel package install <name>"
            [[ ! -f "$PKG_REGISTRY/${ARG3}.st" ]] && steel_fail "PACKAGE ERROR" "Package '$ARG3' not in registry" "$PKG_REGISTRY" "$ARG3" "Publish it first."
            [[ ! -f "$PWD/.conf" ]] && steel_fail "PROJECT ERROR" "No .conf in current directory" "$PWD/.conf" "steel package install $ARG3" "Run inside a Steel project folder."
            CONF_FILE="$PWD/.conf" "$HELPERS/packages" | grep -Fxq "$ARG3" && { echo "Already installed."; exit 0; }
            awk -v pkg="$ARG3" '/^\[PACKAGES\]$/ { print; print pkg; next } { print }' "$PWD/.conf" > "$PWD/.conf.tmp" && mv "$PWD/.conf.tmp" "$PWD/.conf"
            echo "Installed package '$ARG3' into .conf!"
            ;;
        delete|remove)
            [[ -z "$ARG3" ]] && steel_fail "CLI ERROR" "Missing package name" "$PWD" "steel package delete" "Usage: steel package delete <name> [--global]"
            if [[ "$ARG4" == "--global" ]]; then
                [[ -f "$PKG_REGISTRY/${ARG3}.st" ]] || steel_fail "PACKAGE ERROR" "Package '$ARG3' not in registry" "$PKG_REGISTRY" "$ARG3" "Run 'steel package list'."
                rm -f "$PKG_REGISTRY/${ARG3}.st" && echo "Deleted '$ARG3' from registry." && exit 0
            fi
            [[ ! -f "$PWD/.conf" ]] && steel_fail "PROJECT ERROR" "No .conf in current directory" "$PWD/.conf" "steel package delete $ARG3" "Run inside a Steel project folder."
            awk -v pkg="$ARG3" '/^\[PACKAGES\]$/{p=1;print;next} /^\[END\]$/{p=0;print;next} p&&$0==pkg{next} {print}' "$PWD/.conf" > "$PWD/.conf.tmp" && mv "$PWD/.conf.tmp" "$PWD/.conf"
            echo "Removed package '$ARG3' from .conf!"
            ;;
        list)
            if [[ -f "$PWD/.conf" ]]; then
                echo "Installed in project ($PWD/.conf):"
                local pp="$(CONF_FILE="$PWD/.conf" "$HELPERS/packages")"
                [[ -n "$pp" ]] && echo "$pp" | sed 's/^/  * /' || echo "  (none)"
                echo ""
            fi
            echo "Available in registry ($PKG_REGISTRY):"
            compgen -G "$PKG_REGISTRY/*.st" > /dev/null && for f in "$PKG_REGISTRY"/*.st; do echo "  - $(basename "$f" .st)"; done || echo "  (none)"
            ;;
        *) steel_fail "CLI ERROR" "Unknown package subcommand '$SUBCMD'" "$PWD" "steel package $SUBCMD" "Use: install, delete, make, list." ;;
    esac
}

build_project() {
    local project_dir="$(realpath -m "${1:-$PWD}")"
    [[ ! -f "$project_dir/.conf" ]] && steel_fail "PROJECT ERROR" "Missing .conf file" "$project_dir/.conf" "steel build" "Run inside a Steel project."
    local proj_name="$(CONF_FILE="$project_dir/.conf" "$HELPERS/name")"
    local proj_ver="$(CONF_FILE="$project_dir/.conf" "$HELPERS/version")"
    local src_file="$project_dir/files/main.st"
    local out_bin="$project_dir/$proj_name"
    local tmp_st="$(mktemp /tmp/steel_bundle_XXXXXX.st)"
    local tmp_c="$(mktemp /tmp/steel_XXXXXX.c)"
    [[ ! -f "$src_file" ]] && { rm -f "$tmp_st" "$tmp_c"; steel_fail "FILE ERROR" "Missing main.st" "$src_file" "files/main.st" "Create 'files/main.st'."; }
    : > "$tmp_st"
    while IFS= read -r pkg; do
        [[ -z "$pkg" ]] && continue
        local pkg_file="$PKG_REGISTRY/${pkg}.st"
        [[ ! -f "$pkg_file" ]] && { rm -f "$tmp_st" "$tmp_c"; steel_fail "PACKAGE ERROR" "Package '$pkg' not found" "$project_dir/.conf" "$pkg" "Create or remove it."; }
        cat "$pkg_file" >> "$tmp_st"
        printf "\n" >> "$tmp_st"
    done < <(CONF_FILE="$project_dir/.conf" "$HELPERS/packages")
    cat "$src_file" >> "$tmp_st"

    python3 -c 'import sys, re; lines = open(sys.argv[1]).readlines(); out, d, st, i = [], 0, [], 0
while i < len(lines):
    l = lines[i]; s = l.strip(); ind = l[:len(l)-len(l.lstrip())]
    if re.match(r"^if\s+.+\s*\{$", s): st.append([d, 0]); out.append(l); d += 1; i += 1; continue
    if s == "}":
        d -= 1; out.append(l)
        if st and st[-1][0] == d:
            ns = lines[i+1].strip() if i+1 < len(lines) else ""
            if not (ns.startswith("elif ") or ns.startswith("else")):
                _, ex = st.pop()
                out.extend([f"{ind}}}\n"]*ex)
        i += 1; continue
    m = re.match(r"^elif\s+(.+)\s*\{$", s)
    if m and st and st[-1][0] == d: st[-1][1] += 1; out.extend([f"{ind}else {{\n", f"{ind}    if {m.group(1)} {{\n"]); d += 1; i += 1; continue
    if re.match(r"^else\s*\{$", s) and st and st[-1][0] == d: out.append(l); d += 1; i += 1; continue
    d += s.count("{") - s.count("}"); out.append(l); i += 1
open(sys.argv[1], "w").writelines(out)' "$tmp_st"

    echo "Compiling $proj_name v$proj_ver..."
    if ! "$HELPERS/transpile" "$tmp_st" "$tmp_c" "$src_file"; then rm -f "$tmp_st" "$tmp_c"; exit 1; fi
    local gcc_err
    if ! gcc_err="$(gcc -O2 "$tmp_c" -lraylib -lm -lpthread -ldl -lrt -lX11 -o "$out_bin" 2>&1)"; then
        rm -f "$tmp_st" "$tmp_c"
        local first_err="$(echo "$gcc_err" | grep -m1 'error:' || echo "$gcc_err" | head -n 1)"
        steel_fail "COMPILER ERROR" "Backend type or symbol mismatch" "$src_file" "$first_err" "Check that all functions and variables exist and match their types."
    fi
    rm -f "$tmp_st" "$tmp_c"
    chmod +x "$out_bin"
    echo "Finished building: $out_bin"
}

update_steel() {
    if ! command -v makepkg >/dev/null 2>&1; then
        steel_fail "UPDATE ERROR" "makepkg not found" "$PWD" "steel update" "Automatic updates require Arch Linux with makepkg installed."
    fi
    local repo_user="bubzillabutts-tech"
    local repo_name="steelscript"
    local tmp_dir
    tmp_dir="$(mktemp -d /tmp/steel_update_XXXXXX)"
    echo "Checking for SteelScript updates..."
    if ! git clone --depth 1 "https://github.com/bubzillabutts-tech/steelscript" "$tmp_dir"; then
        rm -rf "$tmp_dir"
        steel_fail "UPDATE ERROR" "Failed to fetch latest release from GitHub" "$tmp_dir" "steel update" "Check your internet connection and git installation."
    fi
    (cd "$tmp_dir" && makepkg -si)
    local status=$?
    rm -rf "$tmp_dir"
    if [[ $status -eq 0 ]]; then
        echo "SteelScript updated successfully!"
    else
        steel_fail "UPDATE ERROR" "Build or installation failed during update" "$tmp_dir" "makepkg -si" "Run makepkg -si manually inside a cloned repo to inspect errors."
    fi
}

case "$CMD" in
    new)
        [[ -z "$SUBCMD" ]] && steel_fail "CLI ERROR" "Missing project name" "$PWD" "steel new" "Usage: steel new <project_name>"
        mkdir -p "$SUBCMD/files"
        printf '[PACKAGES]\n\n[END]\n[NAME]\n"%s"\n[END]\n[VERSION]\n1.0.0\n[END]\n' "$SUBCMD" > "$SUBCMD/.conf"
        printf '[TYPE]\ntype=Steel\n[END]\n' > "$SUBCMD/.footprint"
        printf 'func main() = {\n    var name = "%s"\n    say("Hello from {name}!")\n}\n' "$SUBCMD" > "$SUBCMD/files/main.st"
        printf '#!/bin/bash\nSCRIPT_PATH="$(realpath "${BASH_SOURCE[0]}")"\nDIR="$(dirname "$SCRIPT_PATH")"\nPDIR="$(dirname "$DIR")"\nsteel build "$PDIR"\n' > "$SUBCMD/files/build.sh"
        chmod +x "$SUBCMD/files/build.sh"
        echo "Created Steel project '$SUBCMD'!"
        ;;
    build) build_project "$SUBCMD" ;;
    run)
        PROJECT_DIR="$(realpath -m "${SUBCMD:-$PWD}")"
        build_project "$PROJECT_DIR"
        PROJ_NAME="$(CONF_FILE="$PROJECT_DIR/.conf" "$HELPERS/name")"
        echo "--- Running $PROJ_NAME ---"
        "$PROJECT_DIR/$PROJ_NAME"
        ;;
    delete|del) delete_project "$SUBCMD" "$ARG3" ;;
    update) update_steel ;;
    package|pkg) manage_packages ;;
    helpcode) show_helpcode ;;
    help|--help|-h|"") show_help ;;
    --version|-v) echo "steel $("$HELPERS/version")" ;;
    *) steel_fail "CLI ERROR" "Unknown command '$CMD'" "$PWD" "steel $CMD" "Run 'steel help' to see valid commands." ;;
esac
