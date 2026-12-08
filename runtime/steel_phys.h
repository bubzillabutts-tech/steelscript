#ifndef STEEL_PHYS_H
#define STEEL_PHYS_H
#include <stdbool.h>
#include <math.h>

#define STEEL_MAX_BODIES 2048
typedef struct {
    bool active, is_static, is_circle;
    double x, y, w, h, r, vx, vy, fx, fy, mass, inv_mass, bounce, friction;
    long tag;
} SteelBody;

static SteelBody __phys_bodies[STEEL_MAX_BODIES];
static double __phys_gx = 0.0, __phys_gy = 980.0;

void phys_init(double gx, double gy) { __phys_gx = gx; __phys_gy = gy; for (int i = 0; i < STEEL_MAX_BODIES; i++) __phys_bodies[i].active = false; }
void phys_set_gravity(double gx, double gy) { __phys_gx = gx; __phys_gy = gy; }
double phys_gx(void) { return __phys_gx; }
double phys_gy(void) { return __phys_gy; }
void phys_clear(void) { for (int i = 0; i < STEEL_MAX_BODIES; i++) __phys_bodies[i].active = false; }
long phys_count(void) { long c = 0; for (int i = 0; i < STEEL_MAX_BODIES; i++) if (__phys_bodies[i].active) c++; return c; }

static long __phys_alloc(void) { for (int i = 0; i < STEEL_MAX_BODIES; i++) if (!__phys_bodies[i].active) return i; return -1; }
long phys_box(double x, double y, double w, double h, double mass, double bounce) {
    long id = __phys_alloc(); if (id < 0) return -1;
    __phys_bodies[id] = (SteelBody){true, mass <= 0, false, x, y, w, h, 0, 0, 0, 0, 0, mass, mass > 0 ? 1.0/mass : 0.0, bounce, 0.99, 0};
    return id;
}
long phys_circle(double x, double y, double r, double mass, double bounce) {
    long id = __phys_alloc(); if (id < 0) return -1;
    __phys_bodies[id] = (SteelBody){true, mass <= 0, true, x, y, r*2, r*2, r, 0, 0, 0, 0, mass, mass > 0 ? 1.0/mass : 0.0, bounce, 0.99, 0};
    return id;
}
long phys_static_box(double x, double y, double w, double h) { return phys_box(x, y, w, h, 0.0, 0.5); }
long phys_static_circle(double x, double y, double r) { return phys_circle(x, y, r, 0.0, 0.5); }
void phys_destroy(long id) { if (id >= 0 && id < STEEL_MAX_BODIES) __phys_bodies[id].active = false; }
bool phys_exists(long id) { return id >= 0 && id < STEEL_MAX_BODIES && __phys_bodies[id].active; }
double phys_x(long id) { return phys_exists(id) ? __phys_bodies[id].x : 0.0; }
double phys_y(long id) { return phys_exists(id) ? __phys_bodies[id].y : 0.0; }
double phys_w(long id) { return phys_exists(id) ? __phys_bodies[id].w : 0.0; }
double phys_h(long id) { return phys_exists(id) ? __phys_bodies[id].h : 0.0; }
double phys_r(long id) { return phys_exists(id) ? __phys_bodies[id].r : 0.0; }
double phys_vx(long id) { return phys_exists(id) ? __phys_bodies[id].vx : 0.0; }
double phys_vy(long id) { return phys_exists(id) ? __phys_bodies[id].vy : 0.0; }
void phys_set_pos(long id, double x, double y) { if (phys_exists(id)) { __phys_bodies[id].x = x; __phys_bodies[id].y = y; } }
void phys_set_vel(long id, double vx, double vy) { if (phys_exists(id)) { __phys_bodies[id].vx = vx; __phys_bodies[id].vy = vy; } }
void phys_force(long id, double fx, double fy) { if (phys_exists(id)) { __phys_bodies[id].fx += fx; __phys_bodies[id].fy += fy; } }
void phys_impulse(long id, double ix, double iy) { if (phys_exists(id) && !__phys_bodies[id].is_static) { __phys_bodies[id].vx += ix * __phys_bodies[id].inv_mass; __phys_bodies[id].vy += iy * __phys_bodies[id].inv_mass; } }
void phys_set_bounce(long id, double b) { if (phys_exists(id)) __phys_bodies[id].bounce = b; }
void phys_set_friction(long id, double f) { if (phys_exists(id)) __phys_bodies[id].friction = f; }
void phys_set_tag(long id, long t) { if (phys_exists(id)) __phys_bodies[id].tag = t; }
long phys_tag(long id) { return phys_exists(id) ? __phys_bodies[id].tag : 0; }

bool hit_rects(double x1, double y1, double w1, double h1, double x2, double y2, double w2, double h2) { return x1 < x2 + w2 && x1 + w1 > x2 && y1 < y2 + h2 && y1 + h1 > y2; }
bool hit_circles(double x1, double y1, double r1, double x2, double y2, double r2) { return hypot(x2 - x1, y2 - y1) <= (r1 + r2); }
bool hit_point_rect(double px, double py, double x, double y, double w, double h) { return px >= x && px <= x + w && py >= y && py <= y + h; }
bool hit_point_circle(double px, double py, double cx, double cy, double r) { return hypot(px - cx, py - cy) <= r; }
bool phys_colliding(long a, long b) {
    if (!phys_exists(a) || !phys_exists(b) || a == b) return false;
    SteelBody *A = &__phys_bodies[a], *B = &__phys_bodies[b];
    if (A->is_circle && B->is_circle) return hit_circles(A->x, A->y, A->r, B->x, B->y, B->r);
    double ax = A->is_circle ? A->x - A->r : A->x, ay = A->is_circle ? A->y - A->r : A->y;
    double bx = B->is_circle ? B->x - B->r : B->x, by = B->is_circle ? B->y - B->r : B->y;
    return hit_rects(ax, ay, A->w, A->h, bx, by, B->w, B->h);
}

void phys_step(double dt) {
    for (int i = 0; i < STEEL_MAX_BODIES; i++) {
        SteelBody* b = &__phys_bodies[i];
        if (!b->active || b->is_static) continue;
        b->vx += (__phys_gx + b->fx * b->inv_mass) * dt;
        b->vy += (__phys_gy + b->fy * b->inv_mass) * dt;
        b->vx *= b->friction; b->vy *= b->friction;
        b->x += b->vx * dt; b->y += b->vy * dt;
        b->fx = 0; b->fy = 0;
    }
    for (int i = 0; i < STEEL_MAX_BODIES; i++) {
        if (!__phys_bodies[i].active) continue;
        for (int j = i + 1; j < STEEL_MAX_BODIES; j++) {
            if (!__phys_bodies[j].active || !phys_colliding(i, j)) continue;
            SteelBody *A = &__phys_bodies[i], *B = &__phys_bodies[j];
            if (A->is_static && B->is_static) continue;
            double ax = A->is_circle ? A->x - A->r : A->x, ay = A->is_circle ? A->y - A->r : A->y;
            double bx = B->is_circle ? B->x - B->r : B->x, by = B->is_circle ? B->y - B->r : B->y;
            double ox = fmin(ax + A->w, bx + B->w) - fmax(ax, bx);
            double oy = fmin(ay + A->h, by + B->h) - fmax(ay, by);
            double e = fmin(A->bounce, B->bounce);
            if (ox < oy) {
                double dir = (ax < bx) ? -1.0 : 1.0;
                if (!A->is_static && !B->is_static) { A->x += dir * ox * 0.5; B->x -= dir * ox * 0.5; double rvx = B->vx - A->vx; A->vx += rvx * (1+e)*0.5; B->vx -= rvx * (1+e)*0.5; }
                else if (!A->is_static) { A->x += dir * ox; A->vx = -A->vx * e; }
                else { B->x -= dir * ox; B->vx = -B->vx * e; }
            } else {
                double dir = (ay < by) ? -1.0 : 1.0;
                if (!A->is_static && !B->is_static) { A->y += dir * oy * 0.5; B->y -= dir * oy * 0.5; double rvy = B->vy - A->vy; A->vy += rvy * (1+e)*0.5; B->vy -= rvy * (1+e)*0.5; }
                else if (!A->is_static) { A->y += dir * oy; A->vy = -A->vy * e; }
                else { B->y -= dir * oy; B->vy = -B->vy * e; }
            }
        }
    }
}
#endif
