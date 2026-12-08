#ifndef STEEL_LIST_H
#define STEEL_LIST_H

#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

typedef struct { long *data; long len; long cap; } SteelListInt;
typedef struct { double *data; long len; long cap; } SteelListFloat;
typedef struct { const char **data; long len; long cap; } SteelListText;
typedef struct { bool *data; long len; long cap; } SteelListBool;

static inline SteelListInt _slist_int_new(void) { SteelListInt l = {NULL, 0, 0}; return l; }
static inline SteelListFloat _slist_float_new(void) { SteelListFloat l = {NULL, 0, 0}; return l; }
static inline SteelListText _slist_text_new(void) { SteelListText l = {NULL, 0, 0}; return l; }
static inline SteelListBool _slist_bool_new(void) { SteelListBool l = {NULL, 0, 0}; return l; }

static inline void _slist_int_push(SteelListInt *l, long v) {
    if (l->len >= l->cap) { l->cap = l->cap ? l->cap * 2 : 8; l->data = (long*)realloc(l->data, sizeof(long) * l->cap); }
    l->data[l->len++] = v;
}
static inline void _slist_float_push(SteelListFloat *l, double v) {
    if (l->len >= l->cap) { l->cap = l->cap ? l->cap * 2 : 8; l->data = (double*)realloc(l->data, sizeof(double) * l->cap); }
    l->data[l->len++] = v;
}
static inline void _slist_text_push(SteelListText *l, const char *v) {
    if (l->len >= l->cap) { l->cap = l->cap ? l->cap * 2 : 8; l->data = (const char**)realloc(l->data, sizeof(const char*) * l->cap); }
    l->data[l->len++] = strdup(v ? v : "");
}
static inline void _slist_bool_push(SteelListBool *l, bool v) {
    if (l->len >= l->cap) { l->cap = l->cap ? l->cap * 2 : 8; l->data = (bool*)realloc(l->data, sizeof(bool) * l->cap); }
    l->data[l->len++] = v;
}

#endif
