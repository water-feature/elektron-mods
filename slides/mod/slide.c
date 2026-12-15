// SPDX-License-Identifier: GPL-2.0-or-later
#include "digitakt-mk1/core3.h"
#include "mode.h"
#include "digitakt-mk1/seq.h"

#include "params.h"
#ifndef SLIDE_HOST
#define PATTERN (*(uint8_t *volatile *)GL_PATTERN_PP)
#define ENGINE ((volatile int16_t *)0x80001502)
#define SMOOTH ((volatile int16_t *)0x80002772)
#define ACCUM ((volatile uint32_t *)0x80002b50)
#if defined(SLIDE_OS153) || defined(SLIDE_EXTENDED)
#define POOL ((const uint8_t *)0x41976466)
#define SPEED ((const uint32_t *)0x4018ea20)
#define PLAYING (*(volatile uint32_t *)0x4199dc2c == 1)
#else
#define POOL ((const uint8_t *)0x41977466)
#define SPEED ((const uint32_t *)0x4018ed20)
#define PLAYING (*(volatile uint32_t *)0x4199ec2c == 1)
#endif
#endif
#ifdef SLIDE_MACHINES
#include "machines.h"
#include "events.h"
#endif
#define TAG 0x5300
#define ONE 32768
#ifdef SLIDE_OPTIONAL_SCENES
#include "bridge.h"
#define HAS_SCENES (taktone_scenes_v1.held != 0)
#define SCENE_SEGMENTS
#elif defined(SLIDE_EXTENDED)
#define HAS_SCENES 1
#define SCENE_SEGMENTS
#else
#define HAS_SCENES 0
#endif
#ifdef SCENE_SEGMENTS
#include "../extended/scene.h"
#endif
struct change {
#ifdef SCENE_SEGMENTS
    struct segment seg;
    uint8_t loop_position;
#endif
    int16_t from, to, saved;
    uint16_t index;
};
struct ramp {
    uint32_t start, duration;
    const uint8_t *pattern;
    int32_t note, target, phase;
    struct change changes[COUNT];
    uint16_t landing[COUNT];
    uint8_t count, landed, pitch, enabled;
};
static struct ramp ramps[8];

#ifndef SLIDE_MACHINES
// Carry the actual source step through the stock queue, including Play's
// separately prepared first event. Slot 50 is unused on stock audio tracks.
int32_t slide_locks(int32_t t, int32_t step, struct sq_lock *out, int32_t room)
{
    if ((unsigned)t >= 8 || (unsigned)step >= 64 || !room || !fw_kit ||
        FW_SOUND(fw_kit,t)[FW_SOUND_MACHINE] == 6)
        return 0;
    out->slot = 50;
    out->value = TAG | step;
    return 1;
}

#endif

// Mirror the two signed fixed-point shifts in the 1.54 step builder.
static int offset(const uint8_t *tr, int step, int ticks, int quant, int swing)
{
    int scale = ((127 - quant) * 66053) >> 16;
    int micro = (int8_t)tr[256 + step];
    int shifted = (ticks * 25 * micro * scale) >> 7;
    if (tr[2*step+1] & 16)
        shifted += ticks * 12 * swing;
    return shifted * 1500;
}

static void begin(struct ramp *r, int t, int src, uint32_t now)
{
    const uint8_t *p = PATTERN, *kit = fw_kit;
    if (!p || !kit || FW_SOUND(kit,t)[FW_SOUND_MACHINE] == 6) return;
    const uint8_t *tr = p + 911*t, *ps = p + 0x1ec40;
    int per = ps[25] == 1;
    int len = word(per ? tr+904 : ps+20);
    int speed = per ? tr[907] : ps[26];
    if (len > 64 || src >= len || speed > 6) return;
    int dst = src, gap;
    for (gap = 1; gap < len; ++gap) {
        if (++dst == len) dst = 0;
        int flags = word(tr+2*dst);
        if ((flags & 1) && ((flags & 0x800 ? flags : word(tr+898)) & 128))
            break;
    }
    // A lone trig is its own next destination on the following loop.
    if (gap == len) {
        if (!HAS_SCENES) return;
        dst = src;
    }
    int lock = tr[0x300+dst];
    r->enabled = (lock == 255 ? tr[0x386] : lock) == 65;
    if (!r->enabled && !HAS_SCENES) return;
    int ticks = SPEED[speed];
    int q = tr[906] > ps[27] ? tr[906] : ps[27];
    int swing = (int8_t)ps[24];
    // At 1/8 speed a long gap can exceed INT32_MAX timeline units.
    uint32_t nominal = gap * ticks * 900000u;
    int delta = offset(tr,dst,ticks,q,swing) - offset(tr,src,ticks,q,swing);
    if (delta < 0 && (uint32_t)-delta >= nominal) return;
    uint32_t duration = nominal + delta;
    r->start = now;
    r->duration = duration;
    r->note = fw_voice_note[t];
    int note = tr[0x280+dst];
    r->target = (note == 255 ? tr[0x384] : note) << 16;
    r->pattern = p;
    int mode = destination_mode(tr, dst);
    r->pitch = r->enabled && mode != PARAM;
    if (mode == PITCH) return;
    const uint8_t *locks = p + 0x38f0 + 6965*t;
    const uint8_t *a = step_sound(tr,src,FW_SOUND(kit,t),POOL);
    const uint8_t *b = step_sound(tr,dst,FW_SOUND(kit,t),POOL);
#ifdef SLIDE_MACHINES
    unsigned mask=slide_src_mask(a[FW_SOUND_MACHINE],b[FW_SOUND_MACHINE]);
#endif
    for (unsigned i=0; i<COUNT; ++i) {
        int slot = continuous[i];
#ifdef SLIDE_MACHINES
        if (slot>=17 && slot<=24 && !(mask & (1u<<(slot-17)))) continue;
        if (slot>=46 && !(mask & (1u<<(slot-46+8)))) continue;
#else
        if (slot >= 17 && slot <= 24 &&
            (!src_continuous(a[FW_SOUND_MACHINE],slot) ||
             !src_continuous(b[FW_SOUND_MACHINE],slot))) continue;
#endif
#ifdef SLIDE_EXTENDED
        if (slot >= 17 && slot <= 24 &&
            (a[FW_SOUND_MACHINE] == 7) != (b[FW_SOUND_MACHINE] == 7)) continue;
#endif
        int from = value(locks,a,src,slot), to = value(locks,b,dst,slot);
        if (from == to && !HAS_SCENES) continue;
        if (from > 32767 || to > 32767) continue;
        // The two extra loop-position codes are switches, not positions.
        if (slot == 23 && a[FW_SOUND_MACHINE] == 0 && (from > 0x7800 || to > 0x7800)) continue;
        struct change *c = &r->changes[r->count++];
        c->index = 53*t + slot;
        c->from = from;
        c->to = to;
#ifdef SCENE_SEGMENTS
        c->loop_position = slot == 23 && a[FW_SOUND_MACHINE] == 0;
        c->seg = (struct segment){from,r->enabled ? to : from,0,0,r->enabled && from!=to};
#endif
    }
}

// D5 installs pitch one block before the corresponding audio. Parameter
// processing occurs earlier in the ISR and consumes this phase next block.
void slide_block(uint32_t starts, uint32_t now)
{
    for (int t=0; t<8; ++t) {
        struct ramp *r = ramps+t;
        if (starts & (1u<<t)) {
#ifndef SLIDE_MACHINES
            int tag = ENGINE[53*t+50];
#endif
            // On the landing block use the actual new voice's parameter
            // values. A simultaneous outgoing ramp may reuse these slots.
            r->landed = 0;
            for (int i=0; i<r->count; ++i) {
#ifdef SCENE_SEGMENTS
                if (!r->changes[i].seg.active) continue;
#endif
                r->landing[r->landed++] = r->changes[i].index;
            }
            r->duration = r->count = 0;
#ifdef SLIDE_MACHINES
            unsigned step=started[t];
            started[t]=0;
            if (step && PLAYING) begin(r,t,step-1,now);
#else
            if ((tag & 0xffc0) == TAG) {
                ENGINE[53*t+50] = 0;
                if (PLAYING) begin(r,t,tag & 63,now);
            }
#endif
        }
        if (!r->duration) continue;
        uint32_t elapsed = now - r->start;
        if (elapsed > r->duration + 100000 || !PLAYING || r->pattern != PATTERN) {
            r->duration = r->count = 0;
            continue;
        }
        uint32_t span = r->duration;
        while (span > 131071) { span >>= 1; elapsed >>= 1; }
        int f = elapsed >= span ? ONE-1 : (elapsed << 15)/span;
        r->phase = f;
        if (r->pitch)
            fw_voice_note[t] = r->note + ((r->target-r->note)>>8)*f/128;
    }
}

void prepare_params(void)
{
    for (int t=0; t<8; ++t) {
        struct ramp *r = ramps+t;
        if (!PLAYING || r->pattern != PATTERN) {
            r->count = r->landed = r->duration = 0;
            continue;
        }
        for (int i=0; i<r->count; ++i) {
            struct change *c = &r->changes[i];
            c->saved = ENGINE[c->index];
            if (!HAS_SCENES)
                ENGINE[c->index] = c->from + (c->to-c->from)*r->phase/ONE;
        }
    }
}

#ifdef SCENE_SEGMENTS
// The native wrapper owns the scene list, including its pattern checks.
// Read the list even when a held value equals the original sequencer word.
static inline void publish(unsigned index);
static void apply_scene(const uint16_t *entries, unsigned count, int glide)
{
    for (int t=0; t<8; ++t) {
        struct ramp *r = ramps+t;
        for (int i=0; i<r->count; ++i) {
            struct change *c = &r->changes[i];
            unsigned offset = 18 + 2*c->index;
            while (count && entries[0] < offset) { entries += 2; --count; }
            int held = count && entries[0] == offset;
            if (!held && !c->seg.active) continue;
            int target = held ? entries[1] : c->to;
            if (target > 32767 || (c->loop_position && target > 0x7800)) {
                c->seg.active = 0;
                c->seg.held = 0;
                continue;
            }
            if (!held && !r->enabled) {
                // Release to the live pre-overlay input, including intervening edits.
                c->seg = (struct segment){c->saved,c->saved,0,0,0};
                publish(c->index);
            } else if (held && !glide) {
                c->seg = (struct segment){target,target,0,1,1};
            } else {
                if (!c->seg.active) c->seg.origin = c->seg.target = c->saved;
                ENGINE[c->index] = redirect(&c->seg,r->phase,target,held);
            }
        }
    }
}

#ifndef SLIDE_HOST
#include "../extended/lock.h"
void redirect_params(const uint16_t *entries, unsigned count)
{
    // TT2D places the owning scene pointer immediately before the pairs.
    const uint32_t *scene = count ? ((const uint32_t *const *)entries)[-1] : 0;
    apply_scene(entries,count,scene_setting(scene)==1);
}

#ifdef SLIDE_EXTENDED
void tag_step(int track, int step, uint8_t *list)
{
    struct sq_lock tag;
    if (!list || !slide_locks(track,step,&tag,1)) return;
    uint32_t *size = (uint32_t *)(list+8);
    if (*size >= 53) return;
    uint16_t *pair = (uint16_t *)(list+20+8*(*size));
    pair[0] = tag.slot;
    pair[1] = tag.value;
    ++*size;
}
#endif
#endif
#endif

// Use the effective input while any scene override is still present.
// Synchronize both the output and the stock Q16 accumulator to prevent
// smoothing lag or a rebound after landing. Native LFOs run afterwards.
static inline void publish(unsigned index)
{
    uint16_t v = ENGINE[index];
    SMOOTH[index] = v;
    ACCUM[index] = (uint32_t)v << 16;
}

void finish_params(void)
{
    for (int t=0; t<8; ++t) {
        struct ramp *r = ramps+t;
        for (int i=0; i<r->landed; ++i) publish(r->landing[i]);
        r->landed = 0;
        for (int i=0; i<r->count; ++i) {
#ifdef SCENE_SEGMENTS
            if (!r->changes[i].seg.active) continue;
#endif
            publish(r->changes[i].index);
        }
    }
}

void restore_params(void)
{
    for (int t=0; t<8; ++t) {
        struct ramp *r = ramps+t;
        for (int i=0; i<r->count; ++i) {
            struct change *c = &r->changes[i];
            ENGINE[c->index] = c->saved;
        }
    }
}
