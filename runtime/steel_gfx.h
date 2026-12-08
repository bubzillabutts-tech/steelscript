#ifndef STEEL_GFX_H
#define STEEL_GFX_H
#include <raylib.h>
#include <stdbool.h>

#define STEEL_MAX_ASSETS 512
static Texture2D __steel_tex[STEEL_MAX_ASSETS];
static Font __steel_fonts[STEEL_MAX_ASSETS];
static Sound __steel_sounds[STEEL_MAX_ASSETS];
static Music __steel_music[STEEL_MAX_ASSETS];
static Camera3D __steel_cam3d = { {10.0f, 10.0f, 10.0f}, {0.0f, 0.0f, 0.0f}, {0.0f, 1.0f, 0.0f}, 45.0f, CAMERA_PERSPECTIVE };
static Camera2D __steel_cam2d = { {0.0f, 0.0f}, {0.0f, 0.0f}, 0.0f, 1.0f };

static Color __sc(long r, long g, long b, long a) { return (Color){(unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a}; }

// Window & Display
void win_open(long w, long h, const char* title) { InitWindow((int)w, (int)h, title); }
void win_close(void) { CloseWindow(); }
bool win_should_close(void) { return WindowShouldClose(); }
bool win_ready(void) { return IsWindowReady(); }
bool win_fullscreen(void) { return IsWindowFullscreen(); }
void win_toggle_fullscreen(void) { ToggleFullscreen(); }
void win_maximize(void) { MaximizeWindow(); }
void win_minimize(void) { MinimizeWindow(); }
void win_restore(void) { RestoreWindow(); }
void win_set_title(const char* t) { SetWindowTitle(t); }
void win_set_pos(long x, long y) { SetWindowPosition((int)x, (int)y); }
void win_set_size(long w, long h) { SetWindowSize((int)w, (int)h); }
long win_width(void) { return GetScreenWidth(); }
long win_height(void) { return GetScreenHeight(); }
long monitor_w(void) { return GetMonitorWidth(GetCurrentMonitor()); }
long monitor_h(void) { return GetMonitorHeight(GetCurrentMonitor()); }
void win_fps(long fps) { SetTargetFPS((int)fps); }
long get_fps(void) { return GetFPS(); }
double win_delta(void) { return (double)GetFrameTime(); }
double win_time(void) { return GetTime(); }
void screenshot(const char* f) { TakeScreenshot(f); }
void cursor_show(void) { ShowCursor(); }
void cursor_hide(void) { HideCursor(); }
bool cursor_hidden(void) { return IsCursorHidden(); }

// Drawing & 2D Shapes
void draw_begin(void) { BeginDrawing(); }
void draw_end(void) { EndDrawing(); }
void clear_bg(long r, long g, long b) { ClearBackground(__sc(r, g, b, 255)); }
void draw_pixel(long x, long y, long r, long g, long b) { DrawPixel((int)x, (int)y, __sc(r, g, b, 255)); }
void draw_line(long x1, long y1, long x2, long y2, long r, long g, long b) { DrawLine((int)x1, (int)y1, (int)x2, (int)y2, __sc(r, g, b, 255)); }
void draw_line_thick(double x1, double y1, double x2, double y2, double thick, long r, long g, long b) { DrawLineEx((Vector2){x1, y1}, (Vector2){x2, y2}, (float)thick, __sc(r, g, b, 255)); }
void draw_rect(long x, long y, long w, long h, long r, long g, long b) { DrawRectangle((int)x, (int)y, (int)w, (int)h, __sc(r, g, b, 255)); }
void draw_rect_alpha(long x, long y, long w, long h, long r, long g, long b, long a) { DrawRectangle((int)x, (int)y, (int)w, (int)h, __sc(r, g, b, a)); }
void draw_rect_lines(long x, long y, long w, long h, long r, long g, long b) { DrawRectangleLines((int)x, (int)y, (int)w, (int)h, __sc(r, g, b, 255)); }
void draw_rect_round(double x, double y, double w, double h, double roundness, long r, long g, long b) { DrawRectangleRounded((Rectangle){x, y, w, h}, (float)roundness, 8, __sc(r, g, b, 255)); }
void draw_circle(long x, long y, double rad, long r, long g, long b) { DrawCircle((int)x, (int)y, (float)rad, __sc(r, g, b, 255)); }
void draw_circle_alpha(long x, long y, double rad, long r, long g, long b, long a) { DrawCircle((int)x, (int)y, (float)rad, __sc(r, g, b, a)); }
void draw_circle_lines(long x, long y, double rad, long r, long g, long b) { DrawCircleLines((int)x, (int)y, (float)rad, __sc(r, g, b, 255)); }
void draw_ellipse(long x, long y, double rx, double ry, long r, long g, long b) { DrawEllipse((int)x, (int)y, (float)rx, (float)ry, __sc(r, g, b, 255)); }
void draw_triangle(double x1, double y1, double x2, double y2, double x3, double y3, long r, long g, long b) { DrawTriangle((Vector2){x1, y1}, (Vector2){x2, y2}, (Vector2){x3, y3}, __sc(r, g, b, 255)); }
void draw_poly(double x, double y, long sides, double rad, double rot, long r, long g, long b) { DrawPoly((Vector2){x, y}, (int)sides, (float)rad, (float)rot, __sc(r, g, b, 255)); }

// 2D Camera
void cam2d_set(double ox, double oy, double tx, double ty, double rot, double zoom) { __steel_cam2d = (Camera2D){{ox, oy}, {tx, ty}, (float)rot, (float)zoom}; }
void begin_2d(void) { BeginMode2D(__steel_cam2d); }
void end_2d(void) { EndMode2D(); }

// 3D Graphics & Camera
void cam3d_set(double px, double py, double pz, double tx, double ty, double tz, double fov) { __steel_cam3d.position = (Vector3){px, py, pz}; __steel_cam3d.target = (Vector3){tx, ty, tz}; __steel_cam3d.fovy = (float)fov; }
void cam3d_update(long mode) { UpdateCamera(&__steel_cam3d, (int)mode); }
void begin_3d(void) { BeginMode3D(__steel_cam3d); }
void end_3d(void) { EndMode3D(); }
void draw_cube(double x, double y, double z, double w, double h, double l, long r, long g, long b) { DrawCube((Vector3){x, y, z}, w, h, l, __sc(r, g, b, 255)); }
void draw_cube_wires(double x, double y, double z, double w, double h, double l, long r, long g, long b) { DrawCubeWires((Vector3){x, y, z}, w, h, l, __sc(r, g, b, 255)); }
void draw_sphere(double x, double y, double z, double rad, long r, long g, long b) { DrawSphere((Vector3){x, y, z}, (float)rad, __sc(r, g, b, 255)); }
void draw_sphere_wires(double x, double y, double z, double rad, long r, long g, long b) { DrawSphereWires((Vector3){x, y, z}, (float)rad, 16, 16, __sc(r, g, b, 255)); }
void draw_cylinder(double x, double y, double z, double rt, double rb, double h, long r, long g, long b) { DrawCylinder((Vector3){x, y, z}, rt, rb, h, 16, __sc(r, g, b, 255)); }
void draw_plane(double x, double y, double z, double w, double l, long r, long g, long b) { DrawPlane((Vector3){x, y, z}, (Vector2){w, l}, __sc(r, g, b, 255)); }
void draw_grid_3d(long slices, double spacing) { DrawGrid((int)slices, (float)spacing); }

// Text & Textures
void draw_text(const char* txt, long x, long y, long size, long r, long g, long b) { DrawText(txt, (int)x, (int)y, (int)size, __sc(r, g, b, 255)); }
long measure_text(const char* txt, long size) { return MeasureText(txt, (int)size); }
void draw_fps(long x, long y) { DrawFPS((int)x, (int)y); }
long load_tex(const char* p) { for (int i = 1; i < STEEL_MAX_ASSETS; i++) if (__steel_tex[i].id == 0) { __steel_tex[i] = LoadTexture(p); return i; } return 0; }
void unload_tex(long id) { if (id > 0 && id < STEEL_MAX_ASSETS) { UnloadTexture(__steel_tex[id]); __steel_tex[id].id = 0; } }
void draw_tex(long id, long x, long y) { if (id > 0 && id < STEEL_MAX_ASSETS) DrawTexture(__steel_tex[id], (int)x, (int)y, WHITE); }
void draw_tex_ex(long id, double x, double y, double rot, double scale) { if (id > 0 && id < STEEL_MAX_ASSETS) DrawTextureEx(__steel_tex[id], (Vector2){x, y}, (float)rot, (float)scale, WHITE); }
long tex_w(long id) { return (id > 0 && id < STEEL_MAX_ASSETS) ? __steel_tex[id].width : 0; }
long tex_h(long id) { return (id > 0 && id < STEEL_MAX_ASSETS) ? __steel_tex[id].height : 0; }

// Input (Keyboard, Mouse, Gamepad)
bool key_down(long k) { return IsKeyDown((int)k); }
bool key_pressed(long k) { return IsKeyPressed((int)k); }
bool key_released(long k) { return IsKeyReleased((int)k); }
bool key_up(long k) { return IsKeyUp((int)k); }
long last_key(void) { return GetKeyPressed(); }
long last_char(void) { return GetCharPressed(); }
long mouse_x(void) { return GetMouseX(); }
long mouse_y(void) { return GetMouseY(); }
double mouse_dx(void) { return GetMouseDelta().x; }
double mouse_dy(void) { return GetMouseDelta().y; }
bool mouse_down(long b) { return IsMouseButtonDown((int)b); }
bool mouse_pressed(long b) { return IsMouseButtonPressed((int)b); }
bool mouse_released(long b) { return IsMouseButtonReleased((int)b); }
double mouse_wheel(void) { return (double)GetMouseWheelMove(); }
void set_mouse_pos(long x, long y) { SetMousePosition((int)x, (int)y); }
bool gamepad_avail(long pad) { return IsGamepadAvailable((int)pad); }
bool gamepad_down(long pad, long btn) { return IsGamepadButtonDown((int)pad, (int)btn); }
double gamepad_axis(long pad, long axis) { return (double)GetGamepadAxisMovement((int)pad, (int)axis); }

// Audio
void audio_open(void) { InitAudioDevice(); }
void audio_close(void) { CloseAudioDevice(); }
void set_master_vol(double v) { SetMasterVolume((float)v); }
long load_sound(const char* p) { for (int i = 1; i < STEEL_MAX_ASSETS; i++) if (__steel_sounds[i].frameCount == 0) { __steel_sounds[i] = LoadSound(p); return i; } return 0; }
void play_sound(long id) { if (id > 0 && id < STEEL_MAX_ASSETS) PlaySound(__steel_sounds[id]); }
void stop_sound(long id) { if (id > 0 && id < STEEL_MAX_ASSETS) StopSound(__steel_sounds[id]); }
void set_sound_vol(long id, double v) { if (id > 0 && id < STEEL_MAX_ASSETS) SetSoundVolume(__steel_sounds[id], (float)v); }
#endif
