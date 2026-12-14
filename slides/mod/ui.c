// SPDX-License-Identifier: GPL-2.0-or-later
// Adapted from Robbie's GLIDE b572e90.
#include "digitakt-mk1/core3.h"
#include "indicators.h"
#if defined(SLIDE_EXTENDED) || defined(SLIDE_OPTIONAL_SCENES)
#include "../extended/lock.h"
#ifdef SLIDE_OPTIONAL_SCENES
#include "bridge.h"
#define scene_edit taktone_scenes_v1.edit
static volatile uint32_t *held_scene(void)
{
    if (!taktone_scenes_v1.held) return 0;
    return (volatile uint32_t *)taktone_scenes_v1.held();
}
#else
extern void scene_edit(volatile uint32_t *, uint32_t);
static volatile uint32_t *held_scene(void)
{
    // TT2D macro_pointer returns the validated record address in D0.
    return (volatile uint32_t *)((uint32_t (*)(void))0x431b0000)();
}
#endif
#endif
#define ID_SLIDE 0x1b
#define ID_MODE 0x1c
#define MACHINE_POLY 6
/* ---- the UI: the audio TRIG page's G and H ------------------------------------------------- */
#define LAYOUT_AUDIO_TRIG ((volatile uint32_t *)GL_LAYOUT1)   /* page kind 1's layout: ids at [2..9] */
#define VIEW_KINDS(v)   (*(int32_t **)((uint8_t *)(v) + 124))
#define VIEW_KIND_I(v)  (*(int32_t *)((uint8_t *)(v) + 144))

static int32_t audio_track(void)
{
    uint32_t t = fw_active_track;
    uint8_t *kit = fw_kit;
    if (t >= 8)
        return -1;
    if (kit && FW_SOUND(kit, t)[FW_SOUND_MACHINE] == MACHINE_POLY)
        return -1;
    return (int32_t)t;
}

static int32_t ours(int32_t id)
{
    return (id == ID_SLIDE || id == ID_MODE) && audio_track() >= 0;
}

/* each UI tick: G and H on the audio TRIG page's layout (its RAM copy, built at boot) */
void slide_tick(void *ctrl)
{
    (void)ctrl;
    if (LAYOUT_AUDIO_TRIG[8] == 0 && LAYOUT_AUDIO_TRIG[9] == 0 && LAYOUT_AUDIO_TRIG[2] == 0x12) {
        LAYOUT_AUDIO_TRIG[8] = ID_SLIDE;
        LAYOUT_AUDIO_TRIG[9] = ID_MODE;
    }
}

typedef int32_t (*shown_fn)(void *view, int32_t id, uint8_t *locked);

/* 8.8: the value the page shows, the held step's lock when it has one (the firmware's own) */
static int32_t view_value(void *view, int32_t id)
{
    uint8_t locked = 0;
    return ((shown_fn)GL_SHOWN)(view, id, &locked);
}


int32_t slide_delta(void *view, int32_t id, int32_t delta)
{
    if (!ours(id) || !delta)
        return delta;
#if defined(SLIDE_EXTENDED) || defined(SLIDE_OPTIONAL_SCENES)
    volatile uint32_t *scene = held_scene();
    if (scene) {
        if (id == ID_SLIDE) scene_edit(scene, delta > 0 ? SCENE_ON : SCENE_OFF);
        return 0; // Keep the native track and step fields untouched.
    }
#endif
    int current = view_value(view, id);
    if (id == ID_MODE)
        return (turn_mode(current >> 8, delta) << 8) - current;
    return (delta > 0 ? 0x4100 : 0x4000) - current;
}

static const char *const long_name[2] = { "Slide", "Slide mode" };

static void fmt_value(char *buf, int32_t id, int32_t v8)
{
    int mode = slide_mode_of(v8 >> 8);
    const char *s = id == ID_MODE
        ? mode_name(mode)
        : ((v8 >> 8) == 65 ? "ON" : "OFF");
    while ((*buf++ = *s++)) {}
}

/* The pop-up site: the knob's popup(obj, "%s=%s", name, value) */
void slide_popup(void *obj, const char *fmt, const char *name, const char *value, int32_t id, void *view)
{
    static char text[8];
    if (ours(id)) {
        fmt_value(text, id, view_value(view, id));
        name = long_name[id == ID_MODE];
        value = text;
    }
    ((void (*)(void *, const char *, ...))GL_POPUP)(obj, fmt, name, value);
}

static int32_t len_of(const char *s)
{
    int32_t n = 0;
    while (s[n])
        n++;
    return n;
}

/* Draw G and H after the stock TRIG page. Keep the native label baseline. */
void slide_draw(void *view, void *bmp)
{
    int32_t k, kind, x, lx;
    uint8_t locked;
    const char *label;
    int32_t *kinds = VIEW_KINDS(view);
    if (!bmp || !kinds || audio_track() < 0)
        return;
    kind = kinds[VIEW_KIND_I(view)];
    if (kind != 1)
        return;
    for (k = 0; k < 2; k++) {
        int32_t id = k ? ID_MODE : ID_SLIDE;
        int32_t v8;
        locked = 0;
        v8 = ((shown_fn)GL_SHOWN)(view, id, &locked);
#if defined(SLIDE_EXTENDED) || defined(SLIDE_OPTIONAL_SCENES)
        volatile uint32_t *scene = held_scene();
        if (!k && scene) {
            int setting = scene_setting(scene);
            locked = setting >= 0;
            v8 = setting == 1 ? 0x4100 : 0x4000;
        }
#endif
        x = 0x4c + 26 * k;
        if (k)
            slide_selector(bmp, slide_mode_of(v8 >> 8), locked);
        else
            slide_switch(bmp, (v8 >> 8) == 65, locked);
        label = k ? "MODE" : "SLIDE";
        fw_fillrect(bmp, x - 3, 0, x + 22, 5, 0);
        lx = x + 9 - (4 * len_of(label) - 1) / 2;
        fw_textf(bmp, fw_font5, lx, 0, -1, "%s", label);
    }
}
