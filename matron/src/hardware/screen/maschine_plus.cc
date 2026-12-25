// Native Maschine+ framebuffer backend.
#include <pthread.h>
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
struct State { int fd; void *map; size_t length; };
int config(matron_io_t *io, lua_State *) {
    auto *s = static_cast<State *>(io->data);
    s->fd = -1; s->map = MAP_FAILED; s->length = 0;
    auto *fb = reinterpret_cast<matron_fb_t *>(io);
    fb->surface = nullptr; fb->cairo = nullptr;
    return 0;
}
void destroy(matron_io_t *io) {
    auto *s = static_cast<State *>(io->data);
    auto *fb = reinterpret_cast<matron_fb_t *>(io);
    if (fb->cairo) cairo_destroy(fb->cairo);
    if (fb->surface) cairo_surface_destroy(fb->surface);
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
    fb->surface = cairo_image_surface_create_for_data(static_cast<unsigned char *>(s->map),
        CAIRO_FORMAT_RGB24, 480, 272, fix.line_length);
    fb->cairo = cairo_create(fb->surface);
    if (cairo_status(fb->cairo) != CAIRO_STATUS_SUCCESS) { destroy(io); return -1; }
    return 0;
}
void bind(matron_fb_t *fb, cairo_surface_t *source) {
    cairo_identity_matrix(fb->cairo);
    cairo_translate(fb->cairo, 0, 16);
    cairo_scale(fb->cairo, 3.75, 3.75);
    cairo_set_source_surface(fb->cairo, source, 0, 0);
    cairo_pattern_set_filter(cairo_get_source(fb->cairo), CAIRO_FILTER_NEAREST);
    cairo_set_operator(fb->cairo, CAIRO_OPERATOR_SOURCE);
}
void paint(matron_fb_t *fb) {
    cairo_paint(fb->cairo);
    cairo_surface_flush(fb->surface);
}
}
screen_ops_t screen_maschine_plus_ops = {
    {"screen:maschine_plus", IO_SCREEN, sizeof(State), config, setup, destroy},
    paint, bind
};
