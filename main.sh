#!/bin/bash
HijackEaster=1
APP_DIR="/usr/share/steel"
HELPERS="$APP_DIR/.helpers"
PKG_REGISTRY="$HOME/.local/share/steel/packages"

CMD="$1"
SUBCMD="$2"
ARG3="$3"
ARG4="$4"

steel_fail() {
    mkdir -p "$HOME/.local/share/steel"
    printf "[%s] [v4.0.7] [%s] WHAT: %s | FILE: %s | THING: %s | HOW: %s\n" "$(date "+%Y-%m-%d %H:%M:%S")" "$1" "$2" "$3" "$4" "$5" >> "$HOME/.local/share/steel/errors.log" 
    local stage="$1" what="$2" file="$3" thing="$4" how="$5"
    local now="$(date '+%Y-%m-%d %H:%M:%S')"
    printf '\n============================================================\n[STEEL %s] %s\n  WHAT : %s\n  FILE : %s\n  THING: %s\n  HOW  : %s\n============================================================\n' "$stage" "$now" "$what" "$file" "$thing" "$how" >&2
    exit 1
}

show_help() {
    printf '======================================================================\n'
    printf '  STEEL TOOLCHAIN v4.0.7 — A simpler, Rust-inspired language (.st)\n'
    printf '======================================================================\n\n'
    printf 'PROJECT & PACKAGE COMMANDS:\n'
    printf '  steel new <name>                       Create a new Steel project (type=Steel+Project)\n'
    printf '  steel newpackage <name>                Create a new Steel package (<name>-package, type=Steel+Package)\n'
    printf '  steel build [dir]                      Compile files/main.st + [PACKAGES] into a native binary\n'
    printf '  steel run [dir]                        Build and immediately execute the compiled project binary\n'
    printf '  steel get <name>                       Clone & build a published project in seconds
  steel doctor                           Check compiler, raylib, and runtime health
  steel logs [clear]                     View or clear the persistent Steel error log
  steel publish <file.st|dir> [name]     Publish a Steel package or project online (no account)\n'
    printf '  steel delete <name> [--yes]            Safely delete a Steel project or package (.footprint check)\n'
    printf '  steel update                           Fetch and install the latest SteelScript release from GitHub\n\n'
    printf 'PACKAGE MANAGER COMMANDS:\n'
    printf '  steel package make <file.st> <name>    Publish a .st file as a reusable global Steel package\n'
    printf '  steel package install <name>           Add a package from your registry to the current project'\''s .conf\n'
    printf '  steel package delete <name>            Remove a package from the current project'\''s .conf\n'
    printf '  steel package delete <name> --global   Delete a package permanently from your global registry\n'
    printf '  steel package list                     Show packages installed in the current project & global registry\n'
    printf '  steel package online                   List all Steel libraries in the official online registry\n'
    printf '  steel package get <name|url> [name]    Download a library from the registry or any URL into your project\n'
    printf '  steel package publish <file.st> [name] Upload a .st library anonymously (no account needed)\n\n'
    printf 'INFO & HELP COMMANDS:\n'
    printf '  steel version | --version | -v         Show the installed SteelScript version
  steel help [package]                   Show CLI reference, or show docs for a specific Steel package\n'
    printf '  steel helpcode                         Show all Steel (.st) language syntax & built-in functions\n'
    printf '  steel --version | -v                   Display the installed Steel version\n'
    printf '======================================================================\n'
}


show_package_help() {
    local pkg="${1%-package}"
    mkdir -p "$PKG_REGISTRY"
    local help_file=""
    if [[ -f "$PKG_REGISTRY/${pkg}.help" ]]; then
        help_file="$PKG_REGISTRY/${pkg}.help"
    elif [[ -f "$PWD/${pkg}-package/files/help" ]]; then
        help_file="$PWD/${pkg}-package/files/help"
    elif [[ -f "$PWD/${pkg}/files/help" ]]; then
        help_file="$PWD/${pkg}/files/help"
    elif [[ -f "$PWD/files/help" ]]; then
        help_file="$PWD/files/help"
    else
        local reg_raw="https://" "https://githubusercontent.com"
        if curl -fsSL --max-time 6 "$reg_raw/${pkg}.help" -o "$PKG_REGISTRY/${pkg}.help" 2>/dev/null && [[ -s "$PKG_REGISTRY/${pkg}.help" ]]; then
            help_file="$PKG_REGISTRY/${pkg}.help"
        else
            rm -f "$PKG_REGISTRY/${pkg}.help"
        fi
    fi

    if [[ -n "$help_file" ]]; then
        cat "$help_file"
    elif [[ -f "$PKG_REGISTRY/${pkg}.st" ]]; then
        printf "======================================================================\n  PACKAGE: %s (no files/help provided)\n======================================================================\n" "$pkg"
        grep -E "^(//|func )" "$PKG_REGISTRY/${pkg}.st"
    else
        steel_fail "PACKAGE ERROR" "No help found for package '$pkg'" "$PKG_REGISTRY" "$pkg" "Install the package first or add a 'files/help' file inside ${pkg}-package/."
    fi
}


easter_cmd() {
    local is_easter
    is_easter="$(python3 -c '
import datetime
y = datetime.date.today().year
a = y % 19
b, c = divmod(y, 100)
d, e = divmod(b, 4)
f = (b + 8) // 25
g = (b - f + 1) // 3
h = (19 * a + b - d - g + 15) % 30
i, k = divmod(c, 4)
l = (32 + 2 * e + 2 * i - h - k) % 7
m = (a + 11 * h + 22 * l) // 451
month, day = divmod(h + l - 7 * m + 114, 31)
easter = datetime.date(y, month, day + 1)
print(1 if datetime.date.today() == easter else 0)
' 2>/dev/null)"
    if [[ "$HijackEaster" != "0" && -n "$HijackEaster" ]] || [[ "$is_easter" == "1" ]]; then
        echo "Happy Easter!"
    else
        steel_fail "CLI ERROR" "Unknown command 'easter'" "$PWD" "steel easter" "Run 'steel help' to see valid commands."
    fi
}


logs_cmd() {
    local log_file="$HOME/.local/share/steel/errors.log"
    if [[ "$SUBCMD" == "clear" ]]; then
        rm -f "$log_file"
        echo "Cleared Steel error log ($log_file)."
        return 0
    fi
    if [[ ! -f "$log_file" || ! -s "$log_file" ]]; then
        echo "No errors logged yet! ($log_file is empty)"
        return 0
    fi
    echo "======================================================================"
    echo "  STEEL ERROR LOG ($log_file)"
    echo "======================================================================"
    tail -n 30 "$log_file"
}

get_project_cmd() {
    local name="$SUBCMD"
    [[ -z "$name" ]] && steel_fail "CLI ERROR" "Missing project name" "$PWD" "steel get" "Usage: steel get <project_name>"
    name="${name%-package}"
    [[ -e "$PWD/$name" ]] && steel_fail "FILE ERROR" "Folder '$name' already exists" "$PWD/$name" "$name" "Remove it first or run in another directory."
    local tmp_st="$(mktemp /tmp/steel_get_XXXXXX.st)"
    echo "Fetching '$name' from global registry..."
    if ! python3 "$APP_DIR/rentry_reg.py" get "$name" > "$tmp_st" 2>/dev/null || [[ ! -s "$tmp_st" ]]; then
        rm -f "$tmp_st"
        steel_fail "NETWORK ERROR" "Project '$name' not found in global registry" "rentry.co" "$name" "Verify the published project name."
    fi
    new_project "$name"
    mv "$tmp_st" "$PWD/$name/files/main.st"
    echo "Cloned '$name' into ./$name/! Building now..."
    build_project "$PWD/$name"
}


doctor_cmd() {
    echo "======================================================================"
    echo "  STEEL DOCTOR — $(steel version) Environment Diagnostics"
    echo "======================================================================"
    local ok=1
    for tool in gcc python3 curl git makepkg; do
        if command -v "$tool" >/dev/null 2>&1; then
            printf "  [OK]   %-10s (%s)\n" "$tool" "$(command -v "$tool")"
        else
            printf "  [MISS] %-10s -> Install via: sudo pacman -S %s\n" "$tool" "$tool"
            ok=0
        fi
    done
    if [[ -f /usr/include/raylib.h ]] || pkg-config --exists raylib 2>/dev/null; then
        printf "  [OK]   %-10s (headers & library found)\n" "raylib"
    else
        printf "  [MISS] %-10s -> Install via: sudo pacman -S raylib\n" "raylib"
        ok=0
    fi
    if [[ -f "$APP_DIR/runtime/steel_all.h" ]]; then
        printf "  [OK]   %-10s (%s)\n" "runtime" "$APP_DIR/runtime/steel_all.h"
    else
        printf "  [MISS] %-10s -> Reinstall package via: makepkg -si\n" "runtime"
        ok=0
    fi
    local log_file="$HOME/.local/share/steel/errors.log"
    if [[ -s "$log_file" ]]; then
        printf "  [INFO] %-10s %s logged error(s) (run 'steel logs' to inspect)\n" "errors.log" "$(wc -l < "$log_file")"
    else
        printf "  [OK]   %-10s (no errors logged)\n" "errors.log"
    fi
    echo "======================================================================"
    [[ $ok -eq 1 ]] && echo "All systems ready!" || echo "Fix the [MISS] items above and re-run 'steel doctor'."
}

show_helpcode() {
    printf '======================================================================\n'
    printf '  STEEL v4.0.7 (.st) LANGUAGE & STANDARD LIBRARY REFERENCE\n'
    printf '======================================================================\n\n'
    printf '1. FUNCTIONS, VARIABLES & CONTROL FLOW:\n'
    printf '  func main() = { ... }                    Entry point of every Steel program\n'
    printf '  func add(a: int, b: int) -> int = { ... } / func sq(x: int) -> int = x * x\n'
    printf '  var x = 10   |   var name: text = "Steel"   |   const PI: float = 3.14159\n'
    printf '  Types: int, float, text, bool, void\n'
    printf '  if ... { } elif ... { } else { }   |   unless cond { }   |   until done { }\n'
    printf '  repeat 5 { }   |   for i in 0..10 { }   |   for i in 0..=10 { }   |   while cond { }\n\n'
    printf '2. PRINTING, INPUT & TERMINAL:\n'
    printf '  say("Hello, {name}!") / say("Val: {}", x) / print("No newline")\n'
    printf '  ask("Prompt: ")   |   clear()   |   sleep(ms)   |   panic("msg")   |   exit_code(0)\n\n'
    printf '3. STRINGS, FILES & SYSTEM:\n'
    printf '  len(s), upper(s), lower(s), trim(s), contains(s, sub), starts_with(s, p), ends_with(s, suf)\n'
    printf '  eq(a, b), index_of(s, sub), join_str(a, b), substr(s, st, ln), char_at(s, i)\n'
    printf '  repeat_str(s, n), replace_str(s, old, new), to_int(s), to_float(s), to_text(n), float_to_text(f)\n'
    printf '  save(p, txt), append_file(p, txt), load(p), exists(p), delete_file(p), file_size(p)\n'
    printf '  is_dir(p), make_dir(p), list_dir(p), shell(cmd), env(k), set_env(k, v)\n'
    printf '  time_sec(), time_ms(), cpu_count()\n\n'
    printf '4. MATH, VECTORS & EASING:\n'
    printf '  rand(min, max), rand_float(lo, hi), clamp(v, lo, hi), clamp_f(v, lo, hi)\n'
    printf '  abs_i(x), abs_f(x), min_i(a, b), max_i(a, b), min_f(a, b), max_f(a, b), sign_i(x), sign_f(x)\n'
    printf '  sqrt(x), pow(b, e), sin(x), cos(x), tan(x), asin(x), acos(x), atan(x), atan2(y, x)\n'
    printf '  floor(x), ceil(x), round(x), fmod(a, b), log(x), exp(x), hypot(x, y), deg2rad(d), rad2deg(r)\n'
    printf '  lerp(a, b, t), inv_lerp(a, b, v), remap(v, i1, i2, o1, o2), smoothstep(e0, e1, x), wrap_f(v, lo, hi)\n'
    printf '  ease_in_quad(t), ease_out_quad(t), ease_in_out_quad(t), ease_in_cubic(t), ease_out_cubic(t), ease_out_bounce(t)\n'
    printf '  dist_2d(x1,y1,x2,y2), dist_3d(x1,y1,z1,x2,y2,z2), angle_2d(x1,y1,x2,y2), dot_2d(...), cross_2d(...), vec2_len(x,y), vec3_len(x,y,z)\n\n'
    printf '5. WINDOW & DISPLAY:\n'
    printf '  win_open(w, h, title), win_close(), win_should_close(), win_ready(), win_fps(60), get_fps()\n'
    printf '  win_delta(), win_time(), win_width(), win_height(), monitor_w(), monitor_h()\n'
    printf '  win_fullscreen(), win_toggle_fullscreen(), win_maximize(), win_minimize(), win_restore()\n'
    printf '  win_set_title(t), win_set_pos(x, y), win_set_size(w, h), screenshot("out.png")\n'
    printf '  cursor_show(), cursor_hide(), cursor_hidden()\n\n'
    printf '6. 2D & 3D GRAPHICS, TEXTURES & FONTS:\n'
    printf '  draw_begin(), draw_end(), clear_bg(r, g, b), draw_fps(x, y)\n'
    printf '  draw_pixel(x, y, r, g, b), draw_line(x1, y1, x2, y2, r, g, b), draw_line_thick(x1, y1, x2, y2, thick, r, g, b)\n'
    printf '  draw_rect(x, y, w, h, r, g, b), draw_rect_alpha(x, y, w, h, r, g, b, a), draw_rect_lines(...), draw_rect_round(...)\n'
    printf '  draw_circle(x, y, rad, r, g, b), draw_circle_alpha(...), draw_circle_lines(...), draw_ellipse(...)\n'
    printf '  draw_triangle(x1, y1, x2, y2, x3, y3, r, g, b), draw_poly(x, y, sides, rad, rot, r, g, b)\n'
    printf '  cam2d_set(ox, oy, tx, ty, rot, zoom), begin_2d(), end_2d()\n'
    printf '  cam3d_set(px, py, pz, tx, ty, tz, fov), cam3d_update(mode), begin_3d(), end_3d()\n'
    printf '  draw_cube(x,y,z,w,h,l,r,g,b), draw_cube_wires(...), draw_sphere(x,y,z,rad,r,g,b), draw_sphere_wires(...)\n'
    printf '  draw_cylinder(x,y,z,rt,rb,h,r,g,b), draw_plane(x,y,z,w,l,r,g,b), draw_grid_3d(slices, spacing)\n'
    printf '  draw_text(txt, x, y, size, r, g, b), measure_text(txt, size)\n'
    printf '  load_tex(path), unload_tex(id), draw_tex(id, x, y), draw_tex_ex(id, x, y, rot, scale), tex_w(id), tex_h(id)\n\n'
    printf '7. INPUT (KEYBOARD, MOUSE & GAMEPAD) & AUDIO:\n'
    printf '  key_down(k), key_pressed(k), key_released(k), key_up(k), last_key(), last_char()\n'
    printf '  mouse_x(), mouse_y(), mouse_dx(), mouse_dy(), mouse_down(b), mouse_pressed(b), mouse_released(b), mouse_wheel(), set_mouse_pos(x, y)\n'
    printf '  gamepad_avail(pad), gamepad_down(pad, btn), gamepad_axis(pad, axis)\n'
    printf '  audio_open(), audio_close(), set_master_vol(v), load_sound(path), play_sound(id), stop_sound(id), set_sound_vol(id, v)\n\n'
    printf '8. 2D RIGID-BODY PHYSICS ENGINE:\n'
    printf '  phys_init(gx, gy), phys_step(dt), phys_clear(), phys_count(), phys_set_gravity(gx, gy), phys_gx(), phys_gy()\n'
    printf '  phys_box(x, y, w, h, mass, bounce), phys_circle(x, y, rad, mass, bounce)\n'
    printf '  phys_static_box(x, y, w, h), phys_static_circle(x, y, rad), phys_destroy(id), phys_exists(id)\n'
    printf '  phys_x(id), phys_y(id), phys_w(id), phys_h(id), phys_r(id), phys_vx(id), phys_vy(id)\n'
    printf '  phys_set_pos(id, x, y), phys_set_vel(id, vx, vy), phys_force(id, fx, fy), phys_impulse(id, ix, iy)\n'
    printf '  phys_set_bounce(id, b), phys_set_friction(id, f), phys_set_tag(id, tag), phys_tag(id)\n'
    printf '  phys_colliding(a, b), hit_rects(...), hit_circles(...), hit_point_rect(...), hit_point_circle(...)\n'
    printf '======================================================================\n'
}

delete_project() {
    local target="$1" force="$2"
    [[ -z "$target" ]] && steel_fail "CLI ERROR" "Missing project or package name" "$PWD" "steel delete" "Usage: steel delete <name> [--yes]"
    local proj_dir="$(realpath -m "$target")"
    [[ ! -d "$proj_dir" ]] && steel_fail "FILE ERROR" "Directory does not exist" "$proj_dir" "$target" "Check the folder name and path."
    local footprint="$proj_dir/.footprint"
    [[ ! -f "$footprint" ]] && steel_fail "SAFETY ERROR" "Refusing to delete: missing .footprint file" "$proj_dir" "$target" "Only folders with '.footprint' can be removed."
    local fp_type="$(awk '/^\[TYPE\]$/{in_t=1;next} /^\[/{in_t=0} in_t && /^type=/{sub(/^type=/,"");print;exit}' "$footprint" | tr -d '\r[:space:]')"
    if [[ "$fp_type" != "Steel+Project" && "$fp_type" != "Steel+Package" && "$fp_type" != "Steel" ]]; then
        steel_fail "SAFETY ERROR" "Invalid .footprint type ('$fp_type')" "$footprint" "type=$fp_type" "Expected 'type=Steel+Project' or 'type=Steel+Package'."
    fi
    if [[ "$force" != "--yes" && "$force" != "-y" ]]; then
        printf "Are you sure you want to permanently delete '%s'? [y/N]: " "$proj_dir"
        read -r confirm
        [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo "Deletion cancelled."; exit 0; }
    fi
    rm -rf "$proj_dir"
    echo "Deleted '$target'!"
}

publish_target() {
    local target="$1" custom_name="$2"
    [[ -z "$target" ]] && steel_fail "CLI ERROR" "Missing project or package path" "$PWD" "steel publish" "Usage: steel publish <file.st|dir> [name]"
    [[ ! -e "$target" && -d "${target}-package" ]] && target="${target}-package"
    [[ ! -e "$target" ]] && steel_fail "FILE ERROR" "Target not found" "$(realpath -m "$target")" "$target" "Verify the file or directory exists."

    local upload_file="" pub_name="" is_pack=0
    if [[ -d "$target" ]]; then
        local dir_path="$(realpath -m "$target")"
        [[ ! -f "$dir_path/.conf" ]] && steel_fail "PROJECT ERROR" "Missing .conf in directory" "$dir_path/.conf" "steel publish" "Include a .conf file."
        pub_name="${custom_name:-$(CONF_FILE="$dir_path/.conf" "$HELPERS/name")}"
        pub_name="${pub_name%-package}"
        local dir_fp=""
        [[ -f "$dir_path/.footprint" ]] && dir_fp="$(awk '/^\[TYPE\]$/{in_t=1;next} /^\[/{in_t=0} in_t && /^type=/{sub(/^type=/,"");print;exit}' "$dir_path/.footprint" | tr -d '\r[:space:]')"
        [[ "$dir_fp" == "Steel+Package" || "$(basename "$dir_path")" == *-package ]] && is_pack=1
        upload_file="$dir_path/files/main.st"
        [[ ! -f "$upload_file" ]] && steel_fail "FILE ERROR" "Missing files/main.st" "$upload_file" "$target" "Ensure files/main.st exists."
    else
        upload_file="$target"
        pub_name="${custom_name:-$(basename "$target" .st)}"
        pub_name="${pub_name%-package}"
        if [[ -f "$(dirname "$target")/.footprint" ]]; then
            local file_fp="$(awk '/^\[TYPE\]$/{in_t=1;next} /^\[/{in_t=0} in_t && /^type=/{sub(/^type=/,"");print;exit}' "$(dirname "$target")/.footprint" | tr -d '\r[:space:]')"
            [[ "$file_fp" == "Steel+Package" ]] && is_pack=1
        fi
        [[ "$target" == *-package.st ]] && is_pack=1
    fi

    [[ ! "$pub_name" =~ ^[a-zA-Z0-9_-]+$ ]] && steel_fail "PACKAGE ERROR" "Invalid name '$pub_name'" "$target" "$pub_name" "Use only letters, numbers, - or _."
    local kind_label="Project"
    [[ $is_pack -eq 1 ]] && kind_label="Package"

    echo "Publishing Steel $kind_label '$pub_name' online (no account required)..."
    if [[ -f "$APP_DIR/rentry_reg.py" ]]; then
        local reg_cmd="publish"
        [[ $is_pack -eq 0 ]] && reg_cmd="publish-proj"
        local reg_out slug edit_code reg_url
        if reg_out="$(python3 "$APP_DIR/rentry_reg.py" "$reg_cmd" "$pub_name" "$upload_file" 2>/dev/null)" && [[ -n "$reg_out" ]]; then
            read -r slug edit_code reg_url <<< "$reg_out"
            echo ""
            echo "Published $kind_label '$pub_name' to global rentry.co registry!"
            echo "Direct URL : $reg_url"
            [[ -n "$edit_code" ]] && echo "Edit Code  : $edit_code (save this to edit/delete later)"
            if [[ $is_pack -eq 1 ]]; then
                echo "Install cmd: steel package get $pub_name"
            else
                echo "Source cmd : curl -fsSL --max-time 6 $reg_url"
            fi
            return 0
        fi
    fi

    local share_url="" del_code=""
    local np_url="https://nullpaste.org/api/v1/pastes"
    local dp_api="$(python3 -c 'print("https:"+chr(47)*2+"dpaste.org"+chr(47)+"api"+chr(47))')"
    local np_json
    np_json="$(curl -fsSL --max-time 6 --data-binary @"$upload_file" -H "Content-Type: text/plain" -H "NP-Expiry: never" "$np_url" 2>/dev/null)"
    if [[ -n "$np_json" ]]; then
        read -r share_url del_code < <(printf "%s" "$np_json" | python3 -c "import sys,json; d=json.load(sys.stdin); u=d.get('rawUrl') or d.get('raw_url') or (('https://nullpaste.org(d['id'])) if 'id' in d else ''); c=d.get('deleteCode') or d.get('delete_code') or ''; print(u, c)" 2>/dev/null)
    fi
    if [[ ! "$share_url" =~ ^https?:// ]]; then
        local dp_url
        dp_url="$(curl -fsSL --max-time 8 -F "reqtype=fileupload" -F "fileToUpload=@$upload_file" "https://catbox.moe/user/api.php" 2>/dev/null | tr -d '\r\n')"
        [[ "$dp_url" =~ ^https?:// ]] && share_url="$dp_url" && dp_url=""
        [[ "$dp_url" =~ ^https?:// ]] && share_url="${dp_url%/}/raw"
    fi
    if [[ ! "$share_url" =~ ^https?:// ]]; then
        local prs_url
        prs_url="$(curl -fsSL --max-time 8 -F "content=<-" -F "expiry_days=365" "https://dpaste.com/api/v2/" < "$upload_file" 2>/dev/null | tr -d '\r\n')"
        [[ "$prs_url" =~ ^https?:// ]] && prs_url="${prs_url%/}.txt"
        [[ "$prs_url" =~ ^https?:// ]] && share_url="$prs_url"
    fi
    [[ ! "$share_url" =~ ^https?:// ]] && steel_fail "NETWORK ERROR" "Anonymous upload failed on all hosts" "rentry.co / dpaste.org" "steel publish" "Check your internet connection."

    echo ""
    echo "Published $kind_label '$pub_name'!"
    echo "Direct URL : $share_url"
    [[ -n "$del_code" ]] && echo "Delete Code: $del_code (save this to delete later)"
    echo "Install cmd: steel package get $pub_name"
    echo "Direct get : steel package get $share_url $pub_name"
}

manage_packages() {
    mkdir -p "$PKG_REGISTRY"
    case "$SUBCMD" in
        make)
            [[ -z "$ARG3" || -z "$ARG4" ]] && steel_fail "CLI ERROR" "Missing arguments" "$PWD" "steel package make" "Usage: steel package make <file.st> <name>"
            [[ ! -f "$ARG3" ]] && steel_fail "FILE ERROR" "Source .st file not found" "$(realpath -m "$ARG3")" "$ARG3" "Verify the file exists."
            [[ ! "$ARG4" =~ ^[a-zA-Z0-9_-]+$ ]] && steel_fail "PACKAGE ERROR" "Invalid package name" "$ARG3" "$ARG4" "Use only letters, numbers, '-' or '_'."
            cp "$ARG3" "$PKG_REGISTRY/${ARG4}.st"
            if [[ -f "$(dirname "$ARG3")/help" ]]; then
                cp "$(dirname "$ARG3")/help" "$PKG_REGISTRY/${ARG4}.help"
            fi
            echo "Published package '$ARG4' from $ARG3!"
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
        online)
            local reg_raw="https://https://githubusercontent.combubzillabutts-tech/steelscript/main/packages"
            echo "Fetching online Steel package registry..."
            local idx
            if ! idx="$(curl -fsSL --max-time 6 "$reg_raw/index.txt" 2>/dev/null)"; then
                steel_fail "NETWORK ERROR" "Failed to reach online package registry" "$reg_raw/index.txt" "steel package online" "Check your internet connection."
            fi
            echo "Available official online packages:"
            echo "$idx" | sed 's/^/  * /'
            ;;
        get|fetch)
            [[ -z "$ARG3" ]] && steel_fail "CLI ERROR" "Missing package name or URL" "$PWD" "steel package get" "Usage: steel package get <name|url> [name]"
            local pkg_url="" pkg_name=""
            if [[ "$ARG3" =~ ^https?:// ]]; then
                pkg_url="$ARG3"
                pkg_name="${ARG4:-$(basename "${ARG3%%\?*}" .st)}"
            else
                pkg_name="$ARG3"
                pkg_url="https://githubusercontent.com{pkg_name}.st"
            fi
            pkg_name="${pkg_name%-package}"
            [[ ! "$pkg_name" =~ ^[a-zA-Z0-9_-]+$ ]] && steel_fail "PACKAGE ERROR" "Invalid package name '$pkg_name'" "$PWD" "$pkg_name" "Specify a valid name: steel package get <url> <name>"
            local dest="$PKG_REGISTRY/${pkg_name}.st"
            echo "Downloading package '$pkg_name'..."
            if ! curl -fsSL --max-time 6 "$pkg_url" -o "$dest" 2>/dev/null || [[ ! -s "$dest" ]]; then
                rm -f "$dest"
                if [[ ! "$ARG3" =~ ^https?:// ]] && [[ -f "$APP_DIR/rentry_reg.py" ]]; then
                    echo "Searching global rentry.co registry for '$pkg_name'..."
                    if ! python3 "$APP_DIR/rentry_reg.py" get "$pkg_name" > "$dest" 2>/dev/null || [[ ! -s "$dest" ]]; then
                        rm -f "$dest"
                        steel_fail "PACKAGE ERROR" "Package '$pkg_name' not found in official or global rentry.co registry" "$pkg_url" "$pkg_name" "Verify the package name or URL is valid."
                    fi
                else
                    steel_fail "PACKAGE ERROR" "Failed to download package '$pkg_name'" "$pkg_url" "$pkg_name" "Verify the package name or URL is valid."
                fi
            fi
            if [[ ! "$ARG3" =~ ^https?:// ]]; then
                local help_url="https://""https://githubusercontent.com{pkg_name}.help"
                curl -fsSL --max-time 6 "$help_url" -o "$PKG_REGISTRY/${pkg_name}.help" 2>/dev/null || rm -f "$PKG_REGISTRY/${pkg_name}.help"
            fi
            echo "Saved '$pkg_name' to global registry ($dest)!"
            if [[ -f "$PWD/.conf" ]]; then
                if ! CONF_FILE="$PWD/.conf" "$HELPERS/packages" | grep -Fxq "$pkg_name"; then
                    awk -v pkg="$pkg_name" '/^\[PACKAGES\]$/ { print; print pkg; next } { print }' "$PWD/.conf" > "$PWD/.conf.tmp" && mv "$PWD/.conf.tmp" "$PWD/.conf"
                    echo "Installed '$pkg_name' into current project .conf!"
                fi
            fi
            ;;
        publish) publish_target "$ARG3" "$ARG4" ;;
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
        *) steel_fail "CLI ERROR" "Unknown package subcommand '$SUBCMD'" "$PWD" "steel package $SUBCMD" "Use: install, delete, make, list, online, get, publish." ;;
    esac
}

update_steel() {
    local repo_url="https://github.com/bubzillabutts-tech/steelscript.git"
    local local_ver
    local_ver="$(steel version 2>/dev/null | sed -E 's/.*v//; s/[[:space:]]//g')"
    local remote_ver
    remote_ver="$(git ls-remote --tags "$repo_url" 2>/dev/null | sed -E 's/.*refs\/tags\/v?//; s/\^\{\}//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1)"
    if [[ -n "$remote_ver" && "$remote_ver" == "$local_ver" ]]; then
        echo "SteelScript is already up to date (v$local_ver)!"
        return 0
    fi
    [[ -n "$remote_ver" ]] && echo "New version available: v$remote_ver (installed: v$local_ver)..." 
    if ! command -v makepkg >/dev/null 2>&1; then
        steel_fail "UPDATE ERROR" "makepkg not found" "$PWD" "steel update" "Automatic updates require Arch Linux with makepkg installed."
    fi
    local tmp_dir="$(mktemp -d /tmp/steel_update_XXXXXX)"
    echo "Checking for SteelScript updates..."
    if ! git clone --depth 1 "$repo_url" "$tmp_dir"; then
        rm -rf "$tmp_dir"
        steel_fail "UPDATE ERROR" "Failed to fetch latest release from GitHub" "$repo_url" "steel update" "Check your internet connection."
    fi
    (cd "$tmp_dir" && makepkg -si)
    local status=$?
    rm -rf "$tmp_dir"
    if [[ $status -eq 0 ]]; then
        echo "SteelScript updated successfully!"
    else
        steel_fail "UPDATE ERROR" "Build or installation failed during update" "$tmp_dir" "makepkg -si" "Run makepkg -si manually inside a cloned repo."
    fi
}

build_project() {
    local project_dir="$(realpath -m "${1:-$PWD}")"
    [[ ! -f "$project_dir/.conf" ]] && steel_fail "PROJECT ERROR" "Missing .conf file" "$project_dir/.conf" "steel build" "Run inside a Steel project."
    local proj_name="$(CONF_FILE="$project_dir/.conf" "$HELPERS/name")"
    local proj_ver="$(CONF_FILE="$project_dir/.conf" "$HELPERS/version")"
    local fp_type=""
    [[ -f "$project_dir/.footprint" ]] && fp_type="$(awk '/^\[TYPE\]$/{in_t=1;next} /^\[/{in_t=0} in_t && /^type=/{sub(/^type=/,"");print;exit}' "$project_dir/.footprint" | tr -d '\r[:space:]')"
    if [[ "$fp_type" == "Steel+Package" || "$(basename "$project_dir")" == *-package ]]; then
        steel_fail "PACKAGE ERROR" "Cannot compile a Steel package directly" "$project_dir/.footprint" "$proj_name" "Packages contain reusable .st code rather than a standalone binary. Use 'steel publish' instead."
    fi
    local src_file="$project_dir/files/main.st"
    local out_bin="$project_dir/$proj_name"
    local tmp_st="$(mktemp /tmp/steel_bundle_XXXXXX.st)"
    local tmp_c="$(mktemp /tmp/steel_XXXXXX.c)"
    [[ ! -f "$src_file" ]] && { rm -f "$tmp_st" "$tmp_c"; steel_fail "FILE ERROR" "Missing main.st" "$src_file" "files/main.st" "Create 'files/main.st'."; }
    : > "$tmp_st"
    mkdir -p "$PKG_REGISTRY"
    local reg_raw="https://https://githubusercontent.combubzillabutts-tech/steelscript/main/packages"
    while IFS= read -r pkg; do
        [[ -z "$pkg" ]] && continue
        local pkg_url="" pkg_name="$pkg"
        if [[ "$pkg" =~ ^https?:// ]]; then
            pkg_url="$pkg"
            pkg_name="$(basename "${pkg%%\?*}" .st)"
            pkg_name="${pkg_name%-package}"
        else
            pkg_name="${pkg%-package}"
            pkg_url="$reg_raw/${pkg_name}.st"
        fi
        local pkg_file="$PKG_REGISTRY/${pkg_name}.st"
        if [[ ! -f "$pkg_file" ]]; then
            echo "Package '$pkg_name' not installed locally — auto-downloading..."
            if ! curl -fsSL --max-time 6 "$pkg_url" -o "$pkg_file" 2>/dev/null || [[ ! -s "$pkg_file" ]]; then
                rm -f "$pkg_file" "$tmp_st" "$tmp_c"
                steel_fail "PACKAGE ERROR" "Package '$pkg_name' not found locally or online" "$project_dir/.conf" "$pkg" "Check the package name or install it with 'steel package get <url> $pkg_name'."
            fi
            echo "Downloaded '$pkg_name'!"
        fi
        printf "// __STEEL_PKG_BEGIN__ %s\n" "$pkg_name" >> "$tmp_st"
        cat "$pkg_file" >> "$tmp_st"
        printf "\n// __STEEL_PKG_END__ %s\n" "$pkg_name" >> "$tmp_st"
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

case "$CMD" in
    new)
        [[ -z "$SUBCMD" ]] && steel_fail "CLI ERROR" "Missing project name" "$PWD" "steel new" "Usage: steel new <project_name>"
        mkdir -p "$SUBCMD/files"
        printf '[PACKAGES]\n\n[END]\n[NAME]\n"%s"\n[END]\n[VERSION]\n1.0.0\n[END]\n' "$SUBCMD" > "$SUBCMD/.conf"
        printf '[TYPE]\ntype=Steel+Project\n[END]\n' > "$SUBCMD/.footprint"
        printf 'func main() = {\n    var name = "%s"\n    say("Hello from {name}!")\n}\n' "$SUBCMD" > "$SUBCMD/files/main.st"
        printf '#!/bin/bash\nSCRIPT_PATH="$(realpath "${BASH_SOURCE[0]}")"\nDIR="$(dirname "$SCRIPT_PATH")"\nPDIR="$(dirname "$DIR")"\nsteel build "$PDIR"\n' > "$SUBCMD/files/build.sh"
        chmod +x "$SUBCMD/files/build.sh"
        echo "Created Steel project '$SUBCMD' (type=Steel+Project)!"
        ;;
    newpackage|newpkg)
        [[ -z "$SUBCMD" ]] && steel_fail "CLI ERROR" "Missing package name" "$PWD" "steel newpackage" "Usage: steel newpackage <package_name>"
        pkg_dir="$SUBCMD"
        [[ "$pkg_dir" != *-package ]] && pkg_dir="${pkg_dir}-package"
        base_name="${pkg_dir%-package}"
        [[ ! "$base_name" =~ ^[a-zA-Z0-9_-]+$ ]] && steel_fail "PACKAGE ERROR" "Invalid package name" "$PWD" "$SUBCMD" "Use only letters, numbers, '-' or '_'."
        mkdir -p "$pkg_dir/files"
        printf '[PACKAGES]\n\n[END]\n[NAME]\n"%s"\n[END]\n[VERSION]\n1.0.0\n[END]\n' "$pkg_dir" > "$pkg_dir/.conf"
        printf '[TYPE]\ntype=Steel+Package\n[END]\n' > "$pkg_dir/.footprint"
        printf '// Steel Package: %s\n// Publish online anytime with: steel publish %s\n\nfunc %s_hello() = {\n    say("Hello from package %s!")\n}\n' "$pkg_dir" "$pkg_dir" "$base_name" "$base_name" > "$pkg_dir/files/main.st"
        cat <<HLP > "$pkg_dir/files/help"
======================================================================
  STEEL PACKAGE: $base_name ($pkg_dir)
======================================================================
DESCRIPTION:
  Reusable Steel library package.

INSTALL:
  steel package get $base_name

FUNCTIONS:
  $base_name.${base_name}_hello()    Prints a greeting from $base_name
======================================================================

--- v4.0.7 DATA STRUCTURES & PATTERN MATCHING ---
  struct Player { x: float, y: float, hp: int }
  var p: Player = Player { x: 100.0, y: 200.0, hp: 100 }
  p.x = p.x + 5.0

  var nums: [int] = [10, 20, 30]     (Also supports [float], [text], [bool])
  list_push(nums, 40)                Append item to dynamic list
  list_len(nums)                     Get current element count
  list_get(nums, 0)                  Read element at index
  list_set(nums, 1, 99)              Update element at index
  list_pop(nums) / list_clear(nums)  Remove last item / clear all items
  for n in nums { println(n) }       Iterate over list elements

  match code {
      200 => println("OK"),
      404 => println("Not Found"),
      _ => println("Other")
  }
HLP
        echo "Created Steel package '$pkg_dir' (type=Steel+Package)!"
        echo "Edit $pkg_dir/files/main.st and run: steel publish $pkg_dir"
        ;;
    build) build_project "$SUBCMD" ;;
    run)
        PROJECT_DIR="$(realpath -m "${SUBCMD:-$PWD}")"
        build_project "$PROJECT_DIR"
        PROJ_NAME="$(CONF_FILE="$PROJECT_DIR/.conf" "$HELPERS/name")"
        echo "--- Running $PROJ_NAME ---"
        "$PROJECT_DIR/$PROJ_NAME"
        ;;
    publish) publish_target "$SUBCMD" "$ARG3" ;;
    delete|del) delete_project "$SUBCMD" "$ARG3" ;;
    package|pkg) manage_packages ;;
    get) get_project_cmd ;;
    doctor) doctor_cmd ;;
    logs) logs_cmd ;;
    version|--version|-v) echo "SteelScript v4.0.7" ;;
    update) update_steel ;;
    easter) easter_cmd ;;
    helpcode) show_helpcode ;;
    help|--help|-h|"") [[ -n "$SUBCMD" ]] && show_package_help "$SUBCMD" || show_help ;;
    --version|-v) echo "steel 4.0.7" ;;
    *) steel_fail "CLI ERROR" "Unknown command '$CMD'" "$PWD" "steel $CMD" "Run 'steel help' to see valid commands." ;;
esac
