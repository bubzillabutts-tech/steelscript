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
    msg = (
        f"\n============================================================\n"
        f"[STEEL {stage}] {now}\n"
        f"  WHAT : {what}\n"
        f"  FILE : {loc}\n"
        f"  THING: {thing.strip() if thing else '(none)'}\n"
        f"  HOW  : {how}\n"
        f"============================================================\n"
    )
    sys.stderr.write(msg)
    sys.exit(1)

try:
    with open(src_path, "r") as f:
        lines = f.readlines()
except Exception as e:
    report_error(f"Could not open source file ({e})", 0, src_path, "Check that the file exists and is readable.", "FILE ERROR")

brace_stack = []
for idx, raw in enumerate(lines, 1):
    stripped = raw.strip()
    if not stripped or stripped.startswith("//"):
        continue
    clean_no_esc = re.sub(r'\\.', '', stripped)
    if clean_no_esc.count('"') % 2 != 0:
        report_error("Unterminated string literal", idx, stripped, "Opened a string with '\"' but forgot the closing '\"'.")
    if stripped.count('(') != stripped.count(')'):
        report_error("Mismatched parentheses '(' and ')'", idx, stripped, f"Found {stripped.count('(')} '(' and {stripped.count(')')} ')' on this line.")
    for ch in clean_no_esc:
        if ch == '{':
            brace_stack.append((idx, stripped))
        elif ch == '}':
            if not brace_stack:
                report_error("Unexpected closing brace '}'", idx, stripped, "Found a '}' with no matching opening '{'.")
            brace_stack.pop()

if brace_stack:
    open_line, open_code = brace_stack[-1]
    report_error("Unclosed block ('{' without matching '}')", open_line, open_code, f"Opened '{{' on line {open_line} without a closing '}}'.")

RUNTIME = r"""
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>
#include <string.h>
#include <ctype.h>
#include <math.h>
#include <time.h>
#include <unistd.h>
#include <signal.h>

typedef char* text;
static const char* __steel_current_file = "unknown";
static const char* __steel_current_func = "global";

static void __steel_runtime_error(const char* what, const char* thing, const char* how) {
    time_t now = time(NULL);
    struct tm* t = localtime(&now);
    char ts[64];
    strftime(ts, sizeof(ts), "%Y-%m-%d %H:%M:%S", t);
    fprintf(stderr,
        "\n============================================================\n"
        "[STEEL RUNTIME ERROR] %s\n"
        "  WHAT : %s\n"
        "  FILE : %s (inside func '%s')\n"
        "  THING: %s\n"
        "  HOW  : %s\n"
        "============================================================\n",
        ts, what, __steel_current_file, __steel_current_func, thing, how
    );
    exit(1);
}

static void __steel_sig_handler(int sig) {
    if (sig == SIGFPE) __steel_runtime_error("Division or modulo by zero", "arithmetic expression", "Check your divisor before dividing.");
    else if (sig == SIGSEGV) __steel_runtime_error("Invalid memory access (Segmentation Fault)", "pointer/text operation", "Attempted to read or write invalid memory.");
    else __steel_runtime_error("Unexpected crash signal", "process signal", "Terminated due to a system signal.");
}

static void __steel_init(const char* src_file) {
    __steel_current_file = src_file;
    srand((unsigned int)time(NULL) ^ (unsigned int)getpid());
    signal(SIGFPE, __steel_sig_handler);
    signal(SIGSEGV, __steel_sig_handler);
}

void panic(const char* msg) { __steel_runtime_error(msg, "panic(...)", "The program explicitly called panic()."); }
text ask(const char* prompt) {
    if (prompt && *prompt) { printf("%s", prompt); fflush(stdout); }
    char buf[4096];
    if (!fgets(buf, sizeof(buf), stdin)) return strdup("");
    buf[strcspn(buf, "\r\n")] = 0;
    return strdup(buf);
}
void save(const char* path, const char* content) {
    FILE* f = fopen(path, "w");
    if (!f) __steel_runtime_error("Failed to write file", path, "Check directory existence and write permissions.");
    fputs(content, f); fclose(f);
}
text load(const char* path) {
    FILE* f = fopen(path, "rb");
    if (!f) __steel_runtime_error("Failed to load file (not found)", path, "Verify the file path exists before calling load().");
    fseek(f, 0, SEEK_END); long sz = ftell(f); rewind(f);
    char* out = malloc(sz + 1); fread(out, 1, sz, f); out[sz] = 0; fclose(f);
    return out;
}
bool exists(const char* path) { return access(path, F_OK) == 0; }
text shell(const char* cmd) {
    FILE* p = popen(cmd, "r");
    if (!p) __steel_runtime_error("Failed to run shell command", cmd, "Check that the command is valid.");
    size_t cap = 4096, len = 0; char* out = malloc(cap); int c;
    while ((c = fgetc(p)) != EOF) { if (len + 1 >= cap) { cap *= 2; out = realloc(out, cap); } out[len++] = (char)c; }
    out[len] = 0; pclose(p);
    while (len > 0 && (out[len-1] == '\n' || out[len-1] == '\r')) out[--len] = 0;
    return out;
}
text env(const char* key) { const char* v = getenv(key); return strdup(v ? v : ""); }
long len(const char* s) { return (long)strlen(s); }
bool contains(const char* s, const char* sub) { return strstr(s, sub) != NULL; }
bool eq(const char* a, const char* b) { return strcmp(a, b) == 0; }
text upper(const char* s) { char* r = strdup(s); for (size_t i = 0; r[i]; i++) r[i] = toupper((unsigned char)r[i]); return r; }
text lower(const char* s) { char* r = strdup(s); for (size_t i = 0; r[i]; i++) r[i] = tolower((unsigned char)r[i]); return r; }
text join_str(const char* a, const char* b) { size_t la = strlen(a), lb = strlen(b); char* r = malloc(la + lb + 1); memcpy(r, a, la); memcpy(r + la, b, lb + 1); return r; }
long to_int(const char* s) { return atol(s); }
double to_float(const char* s) { return atof(s); }
text to_text(long v) { char b[64]; snprintf(b, sizeof(b), "%ld", v); return strdup(b); }
long steel_rand(long lo, long hi) { if (hi < lo) __steel_runtime_error("Invalid rand(min, max) range", "rand()", "max cannot be smaller than min."); return lo + rand() % (hi - lo + 1); }
void sleep_ms(long ms) { usleep((useconds_t)(ms * 1000)); }
void clear_screen(void) { printf("\033[2J\033[H"); fflush(stdout); }
long clamp_int(long v, long lo, long hi) { return v < lo ? lo : (v > hi ? hi : v); }
"""

c_lines = [RUNTIME]
var_types = {}
repeat_id = 0
has_main = False

TYPE_MAP = {"int": "long", "long": "long", "float": "double", "bool": "bool", "text": "text", "str": "text", "void": "void"}
BUILTIN_RET = {
    "ask": "text", "load": "text", "shell": "text", "env": "text", "upper": "text", "lower": "text",
    "join_str": "text", "to_text": "text", "exists": "bool", "contains": "bool", "eq": "bool",
    "len": "long", "to_int": "long", "rand": "long", "clamp": "long", "to_float": "double", "sqrt": "double", "pow": "double"
}

def map_type(t, line_num=0, raw_line=""):
    t = t.strip()
    if t not in TYPE_MAP:
        report_error(f"Unknown type '{t}'", line_num, raw_line, "Valid Steel types: int, float, text, bool, void.")
    return TYPE_MAP[t]

def infer_type(expr):
    expr = expr.strip()
    if expr.startswith('"') and expr.endswith('"'): return "text"
    if expr in ("true", "false"): return "bool"
    if re.match(r'^-?\d+\.\d+$', expr): return "double"
    if re.match(r'^-?\d+$', expr): return "long"
    m_call = re.match(r'^([a-zA-Z_]\w*)\s*\(', expr)
    if m_call and m_call.group(1) in BUILTIN_RET: return BUILTIN_RET[m_call.group(1)]
    return var_types.get(expr, "long")

def fmt_spec(expr):
    t = infer_type(expr)
    return "%s" if t == "text" else ("%g" if t == "double" else "%ld")

def rewrite_builtins(s):
    s = re.sub(r'\brand\s*\(', 'steel_rand(', s)
    s = re.sub(r'\bsleep\s*\(', 'sleep_ms(', s)
    s = re.sub(r'\bclear\s*\(\s*\)', 'clear_screen()', s)
    s = re.sub(r'\bclamp\s*\(', 'clamp_int(', s)
    return s

def render_print(inner, newline, line_num, raw_line):
    nl = "\\n" if newline else ""
    m_str = re.match(r'^"((?:\\.|[^"\\])*)"(?:\s*,\s*(.+))?$', inner)
    if m_str:
        fmt_str, args_str = m_str.groups()
        interp_vars = re.findall(r'\{([a-zA-Z_]\w*)\}', fmt_str)
        if interp_vars:
            for v in interp_vars:
                if v not in var_types:
                    report_error(f"Undefined variable '{{{v}}}' in string", line_num, raw_line, f"Declare 'var {v} = ...' before using {{{v}}}.")
                fmt_str = fmt_str.replace("{" + v + "}", fmt_spec(v), 1)
            return f'    printf("{fmt_str}{nl}", {", ".join(interp_vars)});'
        if args_str:
            args = [rewrite_builtins(a.strip()) for a in args_str.split(",")]
            for a in args: fmt_str = fmt_str.replace("{}", fmt_spec(a), 1)
            return f'    printf("{fmt_str}{nl}", {", ".join(args)});'
        return f'    printf("{fmt_str}{nl}");'
    return f'    printf("{fmt_spec(inner)}{nl}", {rewrite_builtins(inner)});'

for line_num, raw in enumerate(lines, 1):
    line = raw.strip()
    if not line or line.startswith("//"):
        c_lines.append(raw.rstrip())
        continue

    if line.startswith("func "):
        m_fn = re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_]\w*))?\s*=?\s*\{$', line)
        m_arrow = None if line.endswith("{") else re.match(r'^func\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)\s*(?:->\s*([a-zA-Z_]\w*))?\s*=\s*(.+)$', line)
        if not m_arrow and not m_fn:
            report_error("Invalid function declaration", line_num, line, "Use: func name(arg: type) -> type = { ... }")
        if m_fn:
            fname, params, ret = m_fn.groups()
            if fname == "main": has_main = True
            c_ret = "int" if fname == "main" and not ret else map_type(ret or "void", line_num, line)
            c_params = []
            if params.strip():
                for p in params.split(","):
                    if ":" not in p: report_error("Missing parameter type", line_num, line, f"Add a type to '{p.strip()}', e.g., '{p.strip()}: int'.")
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = map_type(ptype, line_num, line); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f"{c_ret} {fname}({', '.join(c_params)}) {{")
            if fname == "main":
                safe_disp = display_file.replace('"', '\\"')
                c_lines.append(f'    __steel_init("{safe_disp}");')
            c_lines.append(f'    __steel_current_func = "{fname}";')
            continue
        if m_arrow:
            fname, params, ret, expr = m_arrow.groups()
            c_ret = map_type(ret or "long", line_num, line)
            c_params = []
            if params.strip():
                for p in params.split(","):
                    if ":" not in p: report_error("Missing parameter type", line_num, line, f"Add a type to '{p.strip()}', e.g., '{p.strip()}: int'.")
                    pname, ptype = [x.strip() for x in p.split(":", 1)]
                    ct = map_type(ptype, line_num, line); var_types[pname] = ct; c_params.append(f"{ct} {pname}")
            c_lines.append(f'{c_ret} {fname}({", ".join(c_params)}) {{ __steel_current_func = "{fname}"; return {rewrite_builtins(expr)}; }}')
            continue

    if re.match(r'^(var|const)\b', line):
        m_var = re.match(r'^(var|const)\s+([a-zA-Z_]\w*)(?:\s*:\s*([a-zA-Z_]\w*))?\s*=\s*(.+?);?$', line)
        if not m_var: report_error("Invalid variable declaration", line_num, line, "Use: var name = value  or  const NAME: type = value")
        kind, vname, vtype, val = m_var.groups()
        ct = map_type(vtype, line_num, line) if vtype else infer_type(val)
        var_types[vname] = ct
        c_lines.append(f"    {'const ' if kind == 'const' else ''}{ct} {vname} = {rewrite_builtins(val)};")
        continue

    m_say = re.match(r'^(say|println)\((.+)\);?$', line)
    if m_say: c_lines.append(render_print(m_say.group(2).strip(), True, line_num, line)); continue
    m_pr = re.match(r'^print\((.+)\);?$', line)
    if m_pr: c_lines.append(render_print(m_pr.group(1).strip(), False, line_num, line)); continue

    m_rep = re.match(r'^repeat\s+(.+?)\s*\{$', line)
    if m_rep:
        repeat_id += 1
        c_lines.append(f"    for (long __rep_{repeat_id} = 0; __rep_{repeat_id} < ({rewrite_builtins(m_rep.group(1))}); __rep_{repeat_id}++) {{")
        continue

    m_for = re.match(r'^for\s+([a-zA-Z_]\w*)\s+in\s+(\S+)\.\.(=?)(\S+)\s*\{$', line)
    if m_for:
        var, start, eq_sign, end = m_for.groups()
        var_types[var] = "long"
        c_lines.append(f"    for (long {var} = {start}; {var} {'<=' if eq_sign == '=' else '<'} {end}; {var}++) {{")
        continue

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
    report_error("Missing entry point 'func main() = { ... }'", len(lines), display_file, "Add a 'func main() = { ... }' block so Steel knows where to start.")

with open(out_path, "w") as f:
    f.write("\n".join(c_lines) + "\n")
PY
