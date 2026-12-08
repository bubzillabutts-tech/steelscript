#!/bin/bash
SRC_FILE="$1"
OUT_C="$2"
DISPLAY_FILE="${3:-$SRC_FILE}"

python3 - "$SRC_FILE" "$OUT_C" "$DISPLAY_FILE" <<'PY'
import sys, re, datetime

src_path, out_path, display_file = sys.argv[1], sys.argv[2], sys.argv[3]

def report_error(what, line_num, thing, how, stage="COMPILE ERROR"):
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    loc = f"{display_file} (Line {line_num})" if line_num else display_file
    sys.stderr.write(f"\n============================================================\n[STEEL {stage}] {now}\n  WHAT : {what}\n  FILE : {loc}\n  THING: {thing.strip() if thing else '(none)'}\n  HOW  : {how}\n============================================================\n")
    sys.exit(1)

with open(src_path, "r") as f:
    lines = f.readlines()

c_lines = ['#include "/usr/share/steel/runtime/steel_all.h"\n']
var_types = {}
repeat_id = 0
has_main = False

TYPE_MAP = {"int": "long", "long": "long", "float": "double", "double": "double", "bool": "bool", "text": "text", "str": "text", "void": "void"}
FLOAT_FUNCS = {"to_float","sqrt","pow","sin","cos","tan","asin","acos","atan","atan2","deg2rad","rad2deg","lerp","inv_lerp","remap","smoothstep","ease_in_quad","ease_out_quad","ease_in_out_quad","ease_in_cubic","ease_out_cubic","ease_out_bounce","dist_2d","dist_3d","angle_2d","dot_2d","cross_2d","vec2_len","vec3_len","wrap_f","sign_f","clamp_f","abs_f","min_f","max_f","rand_float","phys_gx","phys_gy","phys_x","phys_y","phys_w","phys_h","phys_r","phys_vx","phys_vy","win_delta","win_time","mouse_dx","mouse_dy","mouse_wheel","gamepad_axis"}
TEXT_FUNCS = {"ask","load","shell","env","upper","lower","trim","join_str","substr","char_at","repeat_str","replace_str","to_text","float_to_text","list_dir"}
BOOL_FUNCS = {"exists","delete_file","is_dir","make_dir","contains","starts_with","ends_with","eq","phys_exists","phys_colliding","hit_rects","hit_circles","hit_point_rect","hit_point_circle","win_should_close","win_ready","win_fullscreen","cursor_hidden","key_down","key_pressed","key_released","key_up","mouse_down","mouse_pressed","mouse_released","gamepad_avail","gamepad_down"}

def infer_type(expr):
    expr = expr.strip()
    if expr.startswith('"') and expr.endswith('"'): return "text"
    if expr in ("true", "false"): return "bool"
    if re.match(r'^-?\d+\.\d+$', expr): return "double"
    if re.match(r'^-?\d+$', expr): return "long"
    m = re.match(r'^([a-zA-Z_]\w*)\s*\(', expr)
    if m:
        fn = m.group(1)
        if fn in TEXT_FUNCS: return "text"
        if fn in BOOL_FUNCS: return "bool"
        if fn in FLOAT_FUNCS: return "double"
    return var_types.get(expr, "long")

def fmt_spec(expr):
    t = infer_type(expr)
    return "%s" if t == "text" else ("%g" if t == "double" else "%ld")

def rewrite_builtins(s):
    s = resolve_pkg_calls(s)
    s = re.sub(r'\brand\s*\(', 'steel_rand(', s)
    s = re.sub(r'\bsleep\s*\(', 'sleep_ms(', s)
    s = re.sub(r'\bclear\s*\(\s*\)', 'clear_screen()', s)
    s = re.sub(r'\bclamp\s*\(', 'clamp_int(', s)
    return s

def render_print(inner, newline):
    nl = "\\n" if newline else ""
    m_str = re.match(r'^"((?:\\.|[^"\\])*)"(?:\s*,\s*(.+))?$', inner)
    if m_str:
        fmt_str, args_str = m_str.groups()
        interp = re.findall(r'\{([a-zA-Z_]\w*)\}', fmt_str)
        if interp:
            for v in interp: fmt_str = fmt_str.replace("{" + v + "}", fmt_spec(v), 1)
            return f'    printf("{fmt_str}{nl}", {", ".join(interp)});'
        if args_str:
            args = [rewrite_builtins(a.strip()) for a in args_str.split(",")]
            for a in args: fmt_str = fmt_str.replace("{}", fmt_spec(a), 1)
            return f'    printf("{fmt_str}{nl}", {", ".join(args)});'
        return f'    printf("{fmt_str}{nl}");'
    return f'    printf("{fmt_spec(inner)}{nl}", {rewrite_builtins(inner)});'

current_pkg = None
pkg_funcs = {}

def resolve_pkg_calls(code):
    def repl(m):
        pkg, fn = m.group(1), m.group(2)
        if (pkg, fn) in pkg_funcs:
            return f"{pkg_funcs[(pkg, fn)]}("
        if (pkg, f"{pkg}_{fn}") in pkg_funcs:
            return f"{pkg_funcs[(pkg, f"{pkg}_{fn}")]}("
        return m.group(0)
    return re.sub(r"\b([a-zA-Z_]\w*)\.([a-zA-Z_]\w*)\s*\(", repl, code)

for line_num, raw in enumerate(lines, 1):
    line = raw.strip()
    if line.startswith("// __STEEL_PKG_BEGIN__ "):
        current_pkg = line.split(" ", 2)[2].strip()
        continue
    if line.startswith("// __STEEL_PKG_END__ "):
        current_pkg = None
        continue
    if not line or line.startswith("//"):
        c_lines.append(raw.rstrip()); continue
    if line.startswith("func "):
        m_fn = re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_]\w*))?\s*=?\s*\{$', line)
        m_ar = None if line.endswith("{") else re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_]\w*))?\s*=\s*(.+)$', line)
        if m_fn:
            fname, params, ret = m_fn.groups()
            if current_pkg:
                c_fname = f"__pkg_{current_pkg}__{fname}"
                pkg_funcs[(current_pkg, fname)] = c_fname
                fname = c_fname
            if fname == "main": has_main = True
            c_ret = "int" if fname == "main" and not ret else TYPE_MAP.get(ret or "void", "void")
            c_params = []
            if params.strip():
                for p in params.split(","):
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = TYPE_MAP.get(ptype, "long"); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f"{c_ret} {fname}({', '.join(c_params)}) {{")
            if fname == "main": c_lines.append(f'    __steel_init("{display_file}");')
            c_lines.append(f'    __steel_current_func = "{fname}";')
            continue
        if m_ar:
            fname, params, ret, expr = m_ar.groups()
            if current_pkg:
                c_fname = f"__pkg_{current_pkg}__{fname}"
                pkg_funcs[(current_pkg, fname)] = c_fname
                fname = c_fname
            c_ret = TYPE_MAP.get(ret or "long", "long")
            c_params = []
            if params.strip():
                for p in params.split(","):
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = TYPE_MAP.get(ptype, "long"); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f'{c_ret} {fname}({", ".join(c_params)}) {{ __steel_current_func = "{fname}"; return {rewrite_builtins(expr)}; }}')
            continue
    if re.match(r'^(var|const)\b', line):
        m_var = re.match(r'^(var|const)\s+([a-zA-Z_]\w*)(?:\s*:\s*([a-zA-Z_]\w*))?\s*=\s*(.+?);?$', line)
        if m_var:
            kind, vname, vtype, val = m_var.groups()
            ct = TYPE_MAP.get(vtype, "long") if vtype else infer_type(val)
            var_types[vname] = ct
            c_lines.append(f"    {'const ' if kind == 'const' else ''}{ct} {vname} = {rewrite_builtins(val)};")
            continue
    m_say = re.match(r'^(say|println)\((.+)\);?$', line)
    if m_say: c_lines.append(render_print(m_say.group(2).strip(), True)); continue
    m_pr = re.match(r'^print\((.+)\);?$', line)
    if m_pr: c_lines.append(render_print(m_pr.group(1).strip(), False)); continue
    m_rep = re.match(r'^repeat\s+(.+?)\s*\{$', line)
    if m_rep:
        repeat_id += 1
        c_lines.append(f"    for (long __rep_{repeat_id} = 0; __rep_{repeat_id} < ({rewrite_builtins(m_rep.group(1))}); __rep_{repeat_id}++) {{"); continue
    m_for = re.match(r'^for\s+([a-zA-Z_]\w*)\s+in\s+(\S+)\.\.(=?)(\S+)\s*\{$', line)
    if m_for:
        var, start, eq_sign, end = m_for.groups(); var_types[var] = "long"
        c_lines.append(f"    for (long {var} = {start}; {var} {'<=' if eq_sign == '=' else '<'} {end}; {var}++) {{"); continue
    m_unl = re.match(r'^unless\s+(.+?)\s*\{$', line)
    if m_unl: c_lines.append(f"    if (!({rewrite_builtins(m_unl.group(1))})) {{"); continue
    m_unt = re.match(r'^until\s+(.+?)\s*\{$', line)
    if m_unt: c_lines.append(f"    while (!({rewrite_builtins(m_unt.group(1))})) {{"); continue
    m_elif = re.match(r'^\}\s*elif\s+(.+?)\s*\{$', line)
    if m_elif: c_lines.append(f"    }} else if ({rewrite_builtins(m_elif.group(1))}) {{"); continue
    m_ctrl = re.match(r'^(if|while)\s+(.+?)\s*\{$', line)
    if m_ctrl: c_lines.append(f"    {m_ctrl.group(1)} ({rewrite_builtins(m_ctrl.group(2))}) {{"); continue
    if re.match(r'^\}\s*else\s*\{$', line): c_lines.append("    } else {"); continue
    if line == "}": c_lines.append("}"); continue
    stmt = rewrite_builtins(line)
    if not stmt.endswith(";"): stmt += ";"
    c_lines.append(f"    {stmt}")

if not has_main:
    report_error("Missing entry point 'func main() = { ... }'", len(lines), display_file, "Add a 'func main() = { ... }' block.")

with open(out_path, "w") as f:
    f.write("\n".join(c_lines) + "\n")
PY
