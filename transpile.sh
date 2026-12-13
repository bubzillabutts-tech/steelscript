#!/bin/bash
SRC_FILE="$1"
OUT_C="$2"
DISPLAY_FILE="${3:-$SRC_FILE}"

python3 - "$SRC_FILE" "$OUT_C" "$DISPLAY_FILE" <<'PY'
import sys, os, re, datetime

src_path, out_path, display_file = sys.argv[1], sys.argv[2], sys.argv[3]

def log_error(stage, what, loc, thing, how):
    try:
        log_dir = os.path.expanduser("~/.local/share/steel")
        os.makedirs(log_dir, exist_ok=True)
        now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        with open(os.path.join(log_dir, "errors.log"), "a", encoding="utf-8") as lf:
            lf.write(f"[{now}] [v4.0.0] [{stage}] WHAT: {what} | FILE: {loc} | THING: {thing} | HOW: {how}\n")
    except Exception:
        pass

def report_error(what, line_num, thing, how, stage="COMPILE ERROR"):
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    loc = f"{display_file} (line {line_num})" if line_num else display_file
    t_str = thing.strip() if thing else "(none)"
    log_error(stage, what, loc, t_str, how)
    sys.stderr.write(
        f"\n======================================================================\n"
        f"[STEEL {stage}] {now}\n"
        f"  WHAT  : {what}\n"
        f"  FILE  : {loc}\n"
        f"  THING : {t_str}\n"
        f"  HOW   : {how}\n"
        f"======================================================================\n"
    )
    sys.exit(1)

with open(src_path, "r", encoding="utf-8") as f:
    lines = f.readlines()

c_lines = ['#include "/usr/share/steel/runtime/steel_all.h"\n']
var_types = {}
struct_fields = {}
repeat_id = 0
has_main = False

TYPE_MAP = {
    "int": "long", "long": "long", "float": "double", "double": "double",
    "bool": "bool", "text": "text", "str": "text", "void": "void",
    "[int]": "SteelListInt", "[float]": "SteelListFloat",
    "[text]": "SteelListText", "[bool]": "SteelListBool"
}
LIST_ELEM_TYPE = {
    "SteelListInt": "long", "SteelListFloat": "double",
    "SteelListText": "text", "SteelListBool": "bool"
}
FLOAT_FUNCS = {"to_float","sqrt","pow","sin","cos","tan","asin","acos","atan","atan2","deg2rad","rad2deg","lerp","inv_lerp","remap","smoothstep","ease_in_quad","ease_out_quad","ease_in_out_quad","ease_in_cubic","ease_out_cubic","ease_out_bounce","dist_2d","dist_3d","angle_2d","dot_2d","cross_2d","vec2_len","vec3_len","wrap_f","sign_f","clamp_f","abs_f","min_f","max_f","rand_float","phys_gx","phys_gy","phys_x","phys_y","phys_w","phys_h","phys_r","phys_vx","phys_vy","win_delta","win_time","mouse_dx","mouse_dy","mouse_wheel","gamepad_axis"}
TEXT_FUNCS = {"ask","load","shell","env","upper","lower","trim","join_str","substr","char_at","repeat_str","replace_str","to_text","float_to_text","list_dir","TextFormat"}
BOOL_FUNCS = {"exists","delete_file","is_dir","make_dir","contains","starts_with","ends_with","eq","phys_exists","phys_colliding","hit_rects","hit_circles","hit_point_rect","hit_point_circle","win_should_close","win_ready","win_fullscreen","cursor_hidden","key_down","key_pressed","key_released","key_up","mouse_down","mouse_pressed","mouse_released","gamepad_avail","gamepad_down"}

def map_type(t):
    t = t.strip()
    if t in TYPE_MAP: return TYPE_MAP[t]
    if t in struct_fields: return t
    return "long"

def infer_type(expr):
    expr = expr.strip()
    if expr.startswith('"') and expr.endswith('"'): return "text"
    if expr in ("true", "false"): return "bool"
    if re.match(r'^-?\d+\.\d+$', expr): return "double"
    if re.match(r'^-?\d+$', expr): return "long"
    m_st = re.match(r'^([a-zA-Z_]\w*)\s*\{', expr)
    if m_st and m_st.group(1) in struct_fields: return m_st.group(1)
    m_fld = re.match(r'^([a-zA-Z_]\w*)\.([a-zA-Z_]\w*)$', expr)
    if m_fld:
        vt = var_types.get(m_fld.group(1), "")
        if vt in struct_fields and m_fld.group(2) in struct_fields[vt]:
            return struct_fields[vt][m_fld.group(2)]
    m_lg = re.match(r'^list_get\(\s*([a-zA-Z_]\w*)\s*,', expr)
    if m_lg:
        return LIST_ELEM_TYPE.get(var_types.get(m_lg.group(1), ""), "long")
    m = re.match(r'^([a-zA-Z_]\w*)\s*\(', expr)
    if m:
        fn = m.group(1)
        if fn in TEXT_FUNCS: return "text"
        if fn in BOOL_FUNCS: return "bool"
        if fn in FLOAT_FUNCS: return "double"
        return var_types.get(fn, "long")
    return var_types.get(expr, "long")

def fmt_spec(expr):
    t = infer_type(expr)
    if t == "text": return "%s"
    if t == "double": return "%g"
    if t == "bool": return "%d"
    return "%ld"

def expand_interp(s):
    if "{" not in s: return s
    out, i = [], 0
    while i < len(s):
        if s[i] == '"':
            j, buf, has_var = i + 1, [], False
            while j < len(s):
                if s[j] == '\\' and j + 1 < len(s):
                    buf.append(s[j:j+2]); j += 2; continue
                if s[j] == '"': break
                buf.append(s[j]); j += 1
            raw_str = "".join(buf)
            if re.search(r'\{[a-zA-Z_][\w.]*\}', raw_str):
                args = []
                def repl(m):
                    nonlocal has_var
                    v = m.group(1)
                    if v in var_types or "." in v:
                        has_var = True; args.append(v); return fmt_spec(v)
                    return m.group(0)
                fmt_s = re.sub(r'\{([a-zA-Z_][\w.]*)\}', repl, raw_str)
                if has_var:
                    out.append(f'TextFormat("{fmt_s}", {", ".join(args)})')
                    i = j + 1; continue
            out.append(s[i:j+1]); i = j + 1
        else:
            out.append(s[i]); i += 1
    return "".join(out)

def rewrite_builtins(stmt):
    stmt = expand_interp(stmt)
    stmt = re.sub(r'\b([a-zA-Z_]\w*)\.([a-zA-Z_]\w*)\s*\(', lambda m: f"_pkg_{m.group(1)}_{m.group(2)}(" if m.group(1) not in var_types else m.group(0), stmt)
    stmt = re.sub(r'\blist_push\(\s*([a-zA-Z_]\w*)\s*,\s*(.+?)\s*\)', lambda m: {
        "SteelListInt": f"_slist_int_push(&{m.group(1)}, {m.group(2)})",
        "SteelListFloat": f"_slist_float_push(&{m.group(1)}, {m.group(2)})",
        "SteelListText": f"_slist_text_push(&{m.group(1)}, {m.group(2)})",
        "SteelListBool": f"_slist_bool_push(&{m.group(1)}, {m.group(2)})",
    }.get(var_types.get(m.group(1), ""), m.group(0)), stmt)
    stmt = re.sub(r'\blist_len\(\s*([a-zA-Z_]\w*)\s*\)', r'(\1.len)', stmt)
    stmt = re.sub(r'\blist_get\(\s*([a-zA-Z_]\w*)\s*,\s*(.+?)\s*\)', r'(\1.data[\2])', stmt)
    stmt = re.sub(r'\blist_set\(\s*([a-zA-Z_]\w*)\s*,\s*(.+?)\s*,\s*(.+?)\s*\)', r'(\1.data[\2] = \3)', stmt)
    stmt = re.sub(r'\blist_pop\(\s*([a-zA-Z_]\w*)\s*\)', r'((\1.len > 0) ? --\1.len : 0)', stmt)
    stmt = re.sub(r'\blist_clear\(\s*([a-zA-Z_]\w*)\s*\)', r'(\1.len = 0)', stmt)
    return stmt

def render_print(expr, newline):
    expr = rewrite_builtins(expr)
    t = infer_type(expr)
    nl = "\\n" if newline else ""
    if t == "text": return f'    printf("%s{nl}", {expr});'
    if t == "double": return f'    printf("%g{nl}", (double)({expr}));'
    if t == "bool": return f'    printf("%s{nl}", ({expr}) ? "true" : "false");'
    return f'    printf("%ld{nl}", (long)({expr}));'

current_pkg, in_struct, match_stack = "", "", []

for idx, raw in enumerate(lines, 1):
    line = raw.strip()
    if line.startswith("// PACKAGE_BEGIN: "):
        current_pkg = line.split(": ", 1)[1].strip(); continue
    if line.startswith("// PACKAGE_END"):
        current_pkg = ""; continue
    if not line or line.startswith("//"):
        c_lines.append(raw.rstrip()); continue

    m_st = re.match(r'^struct\s+([a-zA-Z_]\w*)\s*\{$', line)
    if m_st:
        in_struct = m_st.group(1); struct_fields[in_struct] = {}
        c_lines.append("typedef struct {"); continue
    if in_struct:
        if line == "}":
            c_lines.append(f"}} {in_struct};"); in_struct = ""; continue
        fld = line.rstrip(",")
        if ":" in fld:
            fn, ft = [x.strip() for x in fld.split(":", 1)]
            ct = map_type(ft); struct_fields[in_struct][fn] = ct
            c_lines.append(f"    {ct} {fn};")
        continue

    m_match = re.match(r'^match\s+(.+?)\s*\{$', line)
    if m_match:
        mexpr = rewrite_builtins(m_match.group(1))
        mtype = infer_type(mexpr)
        mvar = f"__steel_match_{idx}"
        ct = mtype if mtype in ("long", "double", "text", "bool") else "long"
        c_lines.append(f"    {{ {ct} {mvar} = {mexpr};")
        match_stack.append([mvar, ct, True]); continue
    if match_stack:
        if line == "}":
            match_stack.pop(); c_lines.append("    }"); continue
        if "=>" in line:
            pat, body = [x.strip() for x in line.split("=>", 1)]
            body = body.rstrip(",")
            mvar, ct, is_first = match_stack[-1]
            if pat == "_":
                hdr = "    else {" if not is_first else "    {"
            else:
                pat_c = rewrite_builtins(pat)
                cond = f"strcmp({mvar}, {pat_c}) == 0" if ct == "text" else f"({mvar} == ({pat_c}))"
                hdr = f"    if ({cond}) {{" if is_first else f"    else if ({cond}) {{"
            match_stack[-1][2] = False
            if body.startswith("say ") or body.startswith("println "):
                inner = render_print(body.split(None, 1)[1], True)
            elif body.startswith("print "):
                inner = render_print(body.split(None, 1)[1], False)
            else:
                b_c = rewrite_builtins(body)
                if not b_c.endswith(";"): b_c += ";"
                inner = f"        {b_c}"
            c_lines.append(f"{hdr}\n{inner}\n    }}"); continue

    if line.startswith("func "):
        m_fn = re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_\[\]]+))?\s*=\s*\{$', line)
        m_inline = None if line.endswith("{") else re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_\[\]]+))?\s*=\s*\{([^{}]*)\}\s*$', line)
        m_ar = None if (line.endswith("{") or m_inline) else re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_\[\]]+))?\s*=>\s*(.+)$', line)
        if m_fn:
            fname, params, ret = m_fn.groups()
            if current_pkg: fname = f"_pkg_{current_pkg}_{fname}"
            if fname == "main": has_main = True
            c_ret = "int" if fname == "main" and not ret else map_type(ret or "void")
            c_params = []
            if params.strip():
                for p in params.split(","):
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = map_type(ptype); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f"{c_ret} {fname}({', '.join(c_params)}) {{")
            if fname == "main": c_lines.append(f'    __steel_init("{display_file}");')
            c_lines.append(f'    __steel_current_func = "{fname}";'); continue
        if m_inline:
            fname, params, ret, body = m_inline.groups()
            if current_pkg: fname = f"_pkg_{current_pkg}_{fname}"
            if fname == "main": has_main = True
            c_ret = "int" if fname == "main" and not ret else map_type(ret or "void")
            c_params = []
            if params.strip():
                for p in params.split(","):
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = map_type(ptype); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f"{c_ret} {fname}({', '.join(c_params)}) {{")
            if fname == "main": c_lines.append(f'    __steel_init("{display_file}");')
            c_lines.append(f'    __steel_current_func = "{fname}";')
            body_s = body.strip()
            if body_s:
                parts = [p.strip() for p in re.split(r';(?=(?:[^"]*"[^"]*")*[^"]*$)', body_s) if p.strip()]
                for part in parts:
                    m_say_b = re.match(r'^(say|println)\((.+)\)$', part)
                    m_pr_b = re.match(r'^print\((.+)\)$', part)
                    m_var_b = re.match(r'^(var|const)\s+([a-zA-Z_]\w*)(?:\s*:\s*([a-zA-Z_\[\]]+))?\s*=\s*(.+)$', part)
                    m_ret_b = re.match(r'^return(?:\s+(.+))?$', part)
                    if m_say_b:
                        c_lines.append(render_print(m_say_b.group(2).strip(), True)); continue
                    if m_pr_b:
                        c_lines.append(render_print(m_pr_b.group(1).strip(), False)); continue
                    if m_var_b:
                        kind, vname, vtype, val = m_var_b.groups()
                        ct = map_type(vtype) if vtype else infer_type(val)
                        var_types[vname] = ct
                        c_lines.append(f"    {'const ' if kind == 'const' else ''}{ct} {vname} = {rewrite_builtins(val)};"); continue
                    if m_ret_b:
                        rv = m_ret_b.group(1)
                        if rv is None:
                            c_lines.append("    return;")
                        else:
                            c_lines.append(f"    return {rewrite_builtins(rv.strip())};")
                        continue
                    stmt_b = rewrite_builtins(part)
                    if not stmt_b.endswith(";"): stmt_b += ";"
                    c_lines.append(f"    {stmt_b}")
            c_lines.append("}"); continue
        if m_ar:
            fname, params, ret, expr = m_ar.groups()
            if current_pkg: fname = f"_pkg_{current_pkg}_{fname}"
            c_ret = map_type(ret or "long")
            c_params = []
            if params.strip():
                for p in params.split(","):
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = map_type(ptype); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f"{c_ret} {fname}({', '.join(c_params)}) {{ __steel_current_func = \"{fname}\"; return {rewrite_builtins(expr)}; }}"); continue

    if re.match(r'^(var|const)\b', line):
        m_var = re.match(r'^(var|const)\s+([a-zA-Z_]\w*)(?:\s*:\s*([a-zA-Z_\[\]]+))?\s*=\s*(.+?);?$', line)
        if m_var:
            kind, vname, vtype, val = m_var.groups()
            ct = map_type(vtype) if vtype else infer_type(val)
            var_types[vname] = ct
            val_s = val.strip()
            if ct.startswith("SteelList") and val_s.startswith("[") and val_s.endswith("]"):
                new_fn = {"SteelListInt":"_slist_int_new()","SteelListFloat":"_slist_float_new()","SteelListText":"_slist_text_new()","SteelListBool":"_slist_bool_new()"}[ct]
                c_lines.append(f"    {ct} {vname} = {new_fn};")
                inner = val_s[1:-1].strip()
                if inner:
                    for item in inner.split(","):
                        c_lines.append(f"    {rewrite_builtins(f'list_push({vname}, {item.strip()})')};")
                continue
            if ct in struct_fields and re.match(rf'^{ct}\s*\{{', val_s):
                body = val_s[val_s.index("{")+1 : val_s.rindex("}")].strip()
                inits = []
                if body:
                    for pair in body.split(","):
                        k, v = [x.strip() for x in pair.split(":", 1)]
                        inits.append(f".{k} = {rewrite_builtins(v)}")
                c_lines.append(f"    {ct} {vname} = {{ {', '.join(inits)} }};"); continue
            c_lines.append(f"    {'const ' if kind == 'const' else ''}{ct} {vname} = {rewrite_builtins(val)};"); continue

    m_say = re.match(r'^(say|println)\((.+)\);?$', line)
    if m_say: c_lines.append(render_print(m_say.group(2).strip(), True)); continue
    m_pr = re.match(r'^print\((.+)\);?$', line)
    if m_pr: c_lines.append(render_print(m_pr.group(1).strip(), False)); continue

    m_rep = re.match(r'^repeat\s+(.+?)\s*\{$', line)
    if m_rep:
        repeat_id += 1
        c_lines.append(f"    for (long _rep_{repeat_id} = 0; _rep_{repeat_id} < ({rewrite_builtins(m_rep.group(1))}); _rep_{repeat_id}++) {{"); continue

    m_for_in = re.match(r'^for\s+([a-zA-Z_]\w*)\s+in\s+([a-zA-Z_]\w*)\s*\{$', line)
    if m_for_in:
        ivar, lvar = m_for_in.groups()
        et = LIST_ELEM_TYPE.get(var_types.get(lvar, "SteelListInt"), "long")
        var_types[ivar] = et; repeat_id += 1
        c_lines.append(f"    for (long _idx_{repeat_id} = 0; _idx_{repeat_id} < {lvar}.len; _idx_{repeat_id}++) {{ {et} {ivar} = {lvar}.data[_idx_{repeat_id}];"); continue

    m_for = re.match(r'^for\s+([a-zA-Z_]\w*)\s+in\s+(.+?)\.\.(=?)\s*(.+?)\s*\{$', line)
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
    if line == "}": c_lines.append("    }"); continue

    stmt = rewrite_builtins(line)
    if not stmt.endswith(";"): stmt += ";"
    c_lines.append(f"    {stmt}")

if not has_main:
    top_level = []
    for raw in lines:
        st = raw.strip()
        if not st or st.startswith("//") or st.startswith("// PACKAGE_BEGIN:") or st.startswith("// PACKAGE_END"):
            continue
        top_level.append(raw.rstrip())
    if top_level and not any(re.match(r'^(func|struct)\s+', l.strip()) for l in top_level):
        body = c_lines[1:]
        c_lines = [c_lines[0], "int main() {", f'    __steel_init("{display_file}");', '    __steel_current_func = "main";'] + body + ["    return 0;", "}"]
        has_main = True
    else:
        report_error("Missing entry point 'func main() = { ... }'", len(lines), display_file, "Add a 'func main() = { ... }' block.")

with open(out_path, "w", encoding="utf-8") as f:
    f.write("\n".join(c_lines) + "\n")
PY
