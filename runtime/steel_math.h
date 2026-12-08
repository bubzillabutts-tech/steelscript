#ifndef STEEL_MATH_H
#define STEEL_MATH_H
#include <math.h>

long clamp_int(long v, long lo, long hi) { return v < lo ? lo : (v > hi ? hi : v); }
double clamp_f(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
long abs_i(long x) { return x < 0 ? -x : x; }
double abs_f(double x) { return fabs(x); }
long min_i(long a, long b) { return a < b ? a : b; }
long max_i(long a, long b) { return a > b ? a : b; }
double min_f(double a, double b) { return a < b ? a : b; }
double max_f(double a, double b) { return a > b ? a : b; }
double deg2rad(double d) { return d * 0.017453292519943295; }
double rad2deg(double r) { return r * 57.29577951308232; }
double lerp(double a, double b, double t) { return a + (b - a) * t; }
double inv_lerp(double a, double b, double v) { return (b - a) == 0 ? 0 : (v - a) / (b - a); }
double remap(double v, double i1, double i2, double o1, double o2) { return lerp(o1, o2, inv_lerp(i1, i2, v)); }
double smoothstep(double e0, double e1, double x) { double t = clamp_f((x - e0) / (e1 - e0), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
double ease_in_quad(double t) { return t * t; }
double ease_out_quad(double t) { return t * (2.0 - t); }
double ease_in_out_quad(double t) { return t < 0.5 ? 2*t*t : -1+(4-2*t)*t; }
double ease_in_cubic(double t) { return t * t * t; }
double ease_out_cubic(double t) { double f = t - 1.0; return f * f * f + 1.0; }
double ease_out_bounce(double t) {
    if (t < 1/2.75) return 7.5625*t*t;
    if (t < 2/2.75) { t -= 1.5/2.75; return 7.5625*t*t + 0.75; }
    if (t < 2.5/2.75) { t -= 2.25/2.75; return 7.5625*t*t + 0.9375; }
    t -= 2.625/2.75; return 7.5625*t*t + 0.984375;
}
double dist_2d(double x1, double y1, double x2, double y2) { return hypot(x2 - x1, y2 - y1); }
double dist_3d(double x1, double y1, double z1, double x2, double y2, double z2) { return sqrt((x2-x1)*(x2-x1)+(y2-y1)*(y2-y1)+(z2-z1)*(z2-z1)); }
double angle_2d(double x1, double y1, double x2, double y2) { return atan2(y2 - y1, x2 - x1); }
double dot_2d(double x1, double y1, double x2, double y2) { return x1*x2 + y1*y2; }
double cross_2d(double x1, double y1, double x2, double y2) { return x1*y2 - y1*x2; }
double vec2_len(double x, double y) { return hypot(x, y); }
double vec3_len(double x, double y, double z) { return sqrt(x*x + y*y + z*z); }
double wrap_f(double v, double lo, double hi) { double r = hi - lo; return r <= 0 ? lo : v - r * floor((v - lo) / r); }
long sign_i(long x) { return (x > 0) - (x < 0); }
double sign_f(double x) { return (x > 0.0) - (x < 0.0); }
#endif
