// Native Maschine+ framebuffer backend.
#include <pthread.h>
#include <cmath>
#include <new>
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fcntl.h>
#include <linux/fb.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include "hardware/io.h"

namespace {
int brightness = 15, contrast = 127;
double gamma_value = 1.0;
bool inverted = false;
struct State { int fd; void *map; size_t length; size_t stride; unsigned char *last_frame; bool frame_valid; };
int config(matron_io_t *io, lua_State *) {
    auto *s = static_cast<State *>(io->data);
    s->fd = -1; s->map = MAP_FAILED; s->length = 0; s->stride = 0; s->last_frame = nullptr; s->frame_valid = false;
    auto *fb = reinterpret_cast<matron_fb_t *>(io);
    fb->surface = nullptr; fb->cairo = nullptr;
    return 0;
}
void destroy(matron_io_t *io) {
    auto *s = static_cast<State *>(io->data);
    auto *fb = reinterpret_cast<matron_fb_t *>(io);
    if (fb->cairo) cairo_destroy(fb->cairo);
    if (fb->surface) cairo_surface_destroy(fb->surface);
    delete[] s->last_frame;
    if (s->map != MAP_FAILED) munmap(s->map, s->length);
    if (s->fd >= 0) close(s->fd);
    config(io, nullptr);
}
int setup(matron_io_t *io) {
    auto *s = static_cast<State *>(io->data);
    auto *fb = reinterpret_cast<matron_fb_t *>(io);
    FILE *f = fopen("/sys/class/graphics/fb0/name", "r");
    char name[64] = {};
    if (f) { fgets(name, sizeof(name), f); fclose(f); }
    if (strcmp(name, "ni_mh1071_dsp_l\n") != 0) return -1;
    s->fd = open("/dev/fb0", O_RDWR | O_CLOEXEC);
    fb_fix_screeninfo fix = {};
    fb_var_screeninfo var = {};
    if (s->fd < 0 || ioctl(s->fd, FBIOGET_FSCREENINFO, &fix) < 0 ||
        ioctl(s->fd, FBIOGET_VSCREENINFO, &var) < 0 ||
        var.xres != 480 || var.yres != 272 || var.bits_per_pixel != 32 ||
        var.xoffset || var.yoffset || fix.line_length < 1920 ||
        var.red.offset != 16 || var.green.offset != 8 || var.blue.offset != 0) {
        destroy(io); return -1;
    }
    s->length = size_t(fix.line_length) * 272;
    if (s->length > fix.smem_len) { destroy(io); return -1; }
    s->map = mmap(nullptr, s->length, PROT_READ | PROT_WRITE, MAP_SHARED, s->fd, 0);
    if (s->map == MAP_FAILED) { destroy(io); return -1; }
    s->stride = fix.line_length;
    s->last_frame = new (std::nothrow) unsigned char[480 * 272 * sizeof(uint32_t)];
    if (!s->last_frame) { destroy(io); return -1; }
    fb->surface = cairo_image_surface_create(CAIRO_FORMAT_RGB24, 480, 272);
    fb->cairo = cairo_create(fb->surface);
    if (cairo_status(fb->cairo) != CAIRO_STATUS_SUCCESS) { destroy(io); return -1; }
    return 0;
}
void bind(matron_fb_t *fb, cairo_surface_t *source) {
    cairo_identity_matrix(fb->cairo);
    cairo_translate(fb->cairo, 9.6, 20.8);
    cairo_scale(fb->cairo, 3.6, 3.6);
    cairo_set_source_surface(fb->cairo, source, 0, 0);
    cairo_pattern_set_filter(cairo_get_source(fb->cairo), CAIRO_FILTER_NEAREST);
    cairo_set_operator(fb->cairo, CAIRO_OPERATOR_SOURCE);
}
void paint(matron_fb_t *fb) {
    cairo_paint(fb->cairo);
    cairo_surface_flush(fb->surface);
    auto *data = cairo_image_surface_get_data(fb->surface);
    int stride = cairo_image_surface_get_stride(fb->surface);
    uint8_t lut[256];
    for (int i = 0; i < 256; ++i) {
        double x = i / 255.0;
        if (inverted) x = 1.0 - x;
        x = std::pow(x, gamma_value);
        x = std::max(0.0, std::min(1.0, x * (contrast / 127.0)));
        x *= (brightness + 1) / 16.0;
        lut[i] = static_cast<uint8_t>(std::lround(x * 255));
    }
    for (int y = 0; y < 272; ++y) {
        auto *row = reinterpret_cast<uint32_t *>(data + y * stride);
        for (int x = 0; x < 480; ++x) {
            if (x < 10 || x >= 470 || y < 21 || y >= 251) { row[x] = 0; continue; }
            uint32_t p = row[x];
            row[x] = (uint32_t(lut[(p >> 16) & 255]) << 16) |
                     (uint32_t(lut[(p >> 8) & 255]) << 8) | lut[p & 255];
        }
    }
    cairo_surface_mark_dirty(fb->surface);
    auto *s = static_cast<State *>(fb->io.data);
    auto *dest = static_cast<unsigned char *>(s->map);
    constexpr size_t row_bytes = 480 * sizeof(uint32_t);
    bool changed = !s->frame_valid;
    for (int y = 0; y < 272 && !changed; ++y)
        changed = memcmp(s->last_frame + y * row_bytes, data + y * stride, row_bytes) != 0;
    if (!changed) return;
    for (int y = 0; y < 272; ++y) {
        memcpy(dest + y * s->stride, data + y * stride, row_bytes);
        memcpy(s->last_frame + y * row_bytes, data + y * stride, row_bytes);
    }
    s->frame_valid = true;
}
}
void maschine_plus_brightness(int v) { brightness = v; }
void maschine_plus_contrast(int v) { contrast = v; }
void maschine_plus_gamma(double v) { gamma_value = std::max(0.01, v); }
void maschine_plus_invert(int v) { inverted = v != 0; }
screen_ops_t screen_maschine_plus_ops = {
    {"screen:maschine_plus", IO_SCREEN, sizeof(State), config, setup, destroy},
    paint, bind
};
