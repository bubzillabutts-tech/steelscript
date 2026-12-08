#ifndef STEEL_CORE_H
#define STEEL_CORE_H
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>
#include <string.h>
#include <ctype.h>
#include <math.h>
#include <time.h>
#include <unistd.h>
#include <signal.h>
#include <sys/stat.h>
#include <dirent.h>

typedef char* text;
static const char* __steel_current_file = "unknown";
static const char* __steel_current_func = "global";

static void __steel_runtime_error(const char* what, const char* thing, const char* how) {
    time_t now = time(NULL);
    struct tm* t = localtime(&now);
    char ts[64];
    strftime(ts, sizeof(ts), "%Y-%m-%d %H:%M:%S", t);
    fprintf(stderr, "\n============================================================\n[STEEL RUNTIME ERROR] %s\n  WHAT : %s\n  FILE : %s (inside func '%s')\n  THING: %s\n  HOW  : %s\n============================================================\n", ts, what, __steel_current_file, __steel_current_func, thing, how);
    exit(1);
}
static void __steel_sig_handler(int sig) {
    if (sig == SIGFPE) __steel_runtime_error("Division or modulo by zero", "arithmetic expression", "Check divisor.");
    else if (sig == SIGSEGV) __steel_runtime_error("Invalid memory access", "memory op", "Check pointer/index bounds.");
    else __steel_runtime_error("Crash signal", "signal", "Terminated by system signal.");
}
static void __steel_init(const char* src_file) {
    __steel_current_file = src_file;
    srand((unsigned int)time(NULL) ^ (unsigned int)getpid());
    signal(SIGFPE, __steel_sig_handler);
    signal(SIGSEGV, __steel_sig_handler);
}

void panic(const char* msg) { __steel_runtime_error(msg, "panic(...)", "Explicit panic() call."); }
void exit_code(long c) { exit((int)c); }
text ask(const char* p) { if (p && *p) { printf("%s", p); fflush(stdout); } char b[4096]; if (!fgets(b, sizeof(b), stdin)) return strdup(""); b[strcspn(b, "\r\n")] = 0; return strdup(b); }
void save(const char* p, const char* c) { FILE* f = fopen(p, "w"); if (!f) __steel_runtime_error("Write failed", p, "Check path."); fputs(c, f); fclose(f); }
void append_file(const char* p, const char* c) { FILE* f = fopen(p, "a"); if (!f) __steel_runtime_error("Append failed", p, "Check path."); fputs(c, f); fclose(f); }
text load(const char* p) { FILE* f = fopen(p, "rb"); if (!f) __steel_runtime_error("Load failed", p, "Check path."); fseek(f, 0, SEEK_END); long s = ftell(f); rewind(f); char* o = malloc(s + 1); fread(o, 1, s, f); o[s] = 0; fclose(f); return o; }
bool exists(const char* p) { return access(p, F_OK) == 0; }
bool delete_file(const char* p) { return remove(p) == 0; }
long file_size(const char* p) { struct stat st; return stat(p, &st) == 0 ? (long)st.st_size : -1; }
bool is_dir(const char* p) { struct stat st; return stat(p, &st) == 0 && S_ISDIR(st.st_mode); }
bool make_dir(const char* p) { return mkdir(p, 0755) == 0; }
text list_dir(const char* p) {
    DIR* d = opendir(p); if (!d) return strdup("");
    size_t cap = 4096, len = 0; char* out = malloc(cap); out[0] = 0;
    struct dirent* e;
    while ((e = readdir(d))) {
        if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
        size_t n = strlen(e->d_name);
        if (len + n + 2 >= cap) { cap *= 2; out = realloc(out, cap); }
        memcpy(out + len, e->d_name, n); len += n; out[len++] = '\n'; out[len] = 0;
    }
    closedir(d); return out;
}
text shell(const char* cmd) {
    FILE* p = popen(cmd, "r"); if (!p) return strdup("");
    size_t cap = 4096, len = 0; char* out = malloc(cap); int c;
    while ((c = fgetc(p)) != EOF) { if (len + 1 >= cap) { cap *= 2; out = realloc(out, cap); } out[len++] = (char)c; }
    out[len] = 0; pclose(p);
    while (len > 0 && (out[len-1] == '\n' || out[len-1] == '\r')) out[--len] = 0;
    return out;
}
text env(const char* k) { const char* v = getenv(k); return strdup(v ? v : ""); }
void set_env(const char* k, const char* v) { setenv(k, v, 1); }
long len(const char* s) { return (long)strlen(s); }
bool contains(const char* s, const char* sub) { return strstr(s, sub) != NULL; }
bool starts_with(const char* s, const char* pre) { return strncmp(s, pre, strlen(pre)) == 0; }
bool ends_with(const char* s, const char* suf) { size_t ls = strlen(s), lf = strlen(suf); return ls >= lf && strcmp(s + ls - lf, suf) == 0; }
bool eq(const char* a, const char* b) { return strcmp(a, b) == 0; }
long index_of(const char* s, const char* sub) { const char* p = strstr(s, sub); return p ? (long)(p - s) : -1; }
text upper(const char* s) { char* r = strdup(s); for (size_t i = 0; r[i]; i++) r[i] = toupper((unsigned char)r[i]); return r; }
text lower(const char* s) { char* r = strdup(s); for (size_t i = 0; r[i]; i++) r[i] = tolower((unsigned char)r[i]); return r; }
text trim(const char* s) { while (isspace((unsigned char)*s)) s++; char* r = strdup(s); size_t n = strlen(r); while (n > 0 && isspace((unsigned char)r[n-1])) r[--n] = 0; return r; }
text join_str(const char* a, const char* b) { size_t la = strlen(a), lb = strlen(b); char* r = malloc(la + lb + 1); memcpy(r, a, la); memcpy(r + la, b, lb + 1); return r; }
text substr(const char* s, long st, long ln) { long n = (long)strlen(s); if (st < 0) st = 0; if (st >= n || ln <= 0) return strdup(""); if (st + ln > n) ln = n - st; char* r = malloc(ln + 1); memcpy(r, s + st, ln); r[ln] = 0; return r; }
text char_at(const char* s, long i) { return substr(s, i, 1); }
text repeat_str(const char* s, long n) { if (n <= 0) return strdup(""); size_t l = strlen(s); char* r = malloc(l * n + 1); for (long i = 0; i < n; i++) memcpy(r + i * l, s, l); r[l * n] = 0; return r; }
text replace_str(const char* s, const char* o, const char* nw) {
    if (!*o) return strdup(s);
    size_t lo = strlen(o), ln = strlen(nw), cap = strlen(s) * 2 + 64, len = 0;
    char* r = malloc(cap); const char* p = s;
    while (*p) {
        if (!strncmp(p, o, lo)) { if (len + ln + 1 >= cap) { cap = (cap + ln) * 2; r = realloc(r, cap); } memcpy(r + len, nw, ln); len += ln; p += lo; }
        else { if (len + 2 >= cap) { cap *= 2; r = realloc(r, cap); } r[len++] = *p++; }
    }
    r[len] = 0; return r;
}
long to_int(const char* s) { return atol(s); }
double to_float(const char* s) { return atof(s); }
text to_text(long v) { char b[64]; snprintf(b, sizeof(b), "%ld", v); return strdup(b); }
text float_to_text(double v) { char b[64]; snprintf(b, sizeof(b), "%g", v); return strdup(b); }
long steel_rand(long lo, long hi) { return hi <= lo ? lo : lo + rand() % (hi - lo + 1); }
double rand_float(double lo, double hi) { return lo + ((double)rand() / RAND_MAX) * (hi - lo); }
void sleep_ms(long ms) { usleep((useconds_t)(ms * 1000)); }
void clear_screen(void) { printf("\033[2J\033[H"); fflush(stdout); }
long time_sec(void) { return (long)time(NULL); }
long time_ms(void) { struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts); return ts.tv_sec * 1000L + ts.tv_nsec / 1000000L; }
long cpu_count(void) { return sysconf(_SC_NPROCESSORS_ONLN); }
#endif
