// Native Maschine+ panel input.
#include <pthread.h>
#include <cstdio>
#include <cstring>
#include <chrono>
#include <hidapi/hidapi.h>
#include "events.h"
#include "hardware/io.h"

namespace {
struct State { hid_device *dev; bool started; int stop; };
int config(matron_io_t *io, lua_State *) {
    auto *s = static_cast<State *>(io->data);
    s->dev = nullptr; s->started = false; s->stop = 0;
    return 0;
}
// NI panel protocol: report 0x80 holds LEDs 0..61, 0x81 holds 62..102.
void leds(hid_device *dev, const bool *held, bool pulse, bool clear = false) {
    unsigned char report[63] = {0x80};
    const int indices[] = {12, 14, 15};
    if (!clear) {
        for (int i = 0; i < 3; ++i)
            report[1 + indices[i]] = (31 << 2) | ((held[i] && pulse) ? 2 : 0);
    }
    if (hid_write(dev, report, sizeof(report)) < 0)
        fprintf(stderr, "Maschine+ LED write failed\n");
}
void clear_leds(hid_device *dev) {
    leds(dev, nullptr, false, true);
    unsigned char report[42] = {0x81};
    hid_write(dev, report, sizeof(report));
}
void *poll(void *arg) {
    auto *input = static_cast<matron_input_t *>(arg);
    auto *s = static_cast<State *>(input->io.data);
    unsigned char report[256], previous[42] = {};
    bool initialized = false;
    const int offsets[] = {12, 16, 18}; // includes report ID
    const int bits[] = {64, 66, 67};
    int remainder[3] = {};
    bool held[3] = {}, sent_held[3] = {};
    bool last_pulse = false;
    clear_leds(s->dev);
    leds(s->dev, held, false);
    while (!__atomic_load_n(&s->stop, __ATOMIC_ACQUIRE)) {
        int n = hid_read_timeout(s->dev, report, sizeof(report), 4);
        if (n < 0) { fprintf(stderr, "Maschine+ HID read failed\n"); break; }
        if (n == 42 && report[0] == 1) {
            for (int i = 0; i < 3; ++i)
                held[i] = !!(report[1 + bits[i] / 8] & (1 << (bits[i] % 8)));
        }
        // 25% bright duty cycle while pressed, otherwise steady dim.
        auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
            std::chrono::steady_clock::now().time_since_epoch()).count();
        bool pulse = (held[0] || held[1] || held[2]) && (ms % 16 < 4);
        if (pulse != last_pulse || memcmp(held, sent_held, sizeof(held))) {
            leds(s->dev, held, pulse);
            memcpy(sent_held, held, sizeof(held));
            last_pulse = pulse;
        }
        if (n != 42 || report[0] != 1) continue;
        if (initialized) {
            for (int i = 0; i < 3; ++i) {
                int byte = 1 + bits[i] / 8, mask = 1 << (bits[i] % 8);
                if ((report[byte] ^ previous[byte]) & mask) {
                    auto *ev = event_data_new(EVENT_KEY);
                    ev->key.n = i + 1;
                    ev->key.val = !!(report[byte] & mask);
                    event_post(ev);
                }
                int o = offsets[i];
                int now = report[o] | (report[o+1] << 8);
                int old = previous[o] | (previous[o+1] << 8);
                if (now >= 1000 || old >= 1000) continue;
                int delta = now - old;
                if (delta > 500) delta -= 1000;
                if (delta < -500) delta += 1000;
                remainder[i] += delta;
                int steps = remainder[i] / 20;
                remainder[i] %= 20;
                if (steps) {
                    auto *ev = event_data_new(EVENT_ENC);
                    ev->enc.n = i + 1;
                    ev->enc.delta = steps;
                    event_post(ev);
                }
            }
        }
        for (int i = 0; i < 42; ++i) previous[i] = report[i];
        initialized = true;
    }
    clear_leds(s->dev);
    return nullptr;
}
int setup(matron_io_t *io) {
    auto *s = static_cast<State *>(io->data);
    if (hid_init()) return -1;
    auto *list = hid_enumerate(0x17cc, 0x1820);
    for (auto *d = list; d; d = d->next) {
        if (d->interface_number == 5) { s->dev = hid_open_path(d->path); break; }
    }
    hid_free_enumeration(list);
    if (!s->dev) { fprintf(stderr, "Cannot claim Maschine+ panel; stop NI demo first\n"); hid_exit(); return -1; }
    auto *input = reinterpret_cast<matron_input_t *>(io);
    int err = pthread_create(&input->poll_thread, nullptr, poll, input);
    if (err) { hid_close(s->dev); s->dev = nullptr; hid_exit(); return err; }
    s->started = true;
    return 0;
}
void destroy(matron_io_t *io) {
    auto *s = static_cast<State *>(io->data);
    if (s->started) {
        __atomic_store_n(&s->stop, 1, __ATOMIC_RELEASE);
        pthread_join(reinterpret_cast<matron_input_t *>(io)->poll_thread, nullptr);
        s->started = false;
    }
    if (s->dev) { hid_close(s->dev); s->dev = nullptr; hid_exit(); }
}
}
input_ops_t input_maschine_plus_ops = {
    {"input:maschine_plus", IO_INPUT, sizeof(State), config, setup, destroy},
    poll
};
