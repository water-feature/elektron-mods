// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once

// OS 1.54 descriptors at 0x401aa09c, groups 15/16, 0..3, 6 and 4.
// Keep the list sparse. The render loop visits only changed words.
static const uint8_t continuous[] = {
    1,3,6,8, 9,11,14,16,              // LFO speed, fade, phase, depth
#ifdef SLIDE_MACHINES
    17,18,19,20,21,22,23,24,
#else
    17,19,21,22,23,24,                 // SRC, subject to machine checks
#endif
    26,27,28,29,30,31,32,33,34,35,36, // FLTR including BASE, WIDTH, delay, SRR
    38,39,40,41,42,43,44,45,          // AMP including FX sends
#ifdef SLIDE_MACHINES
    46,47,48,49,50,51,52,              // machine-pages extras
#endif
};
#define COUNT (sizeof continuous / sizeof continuous[0])

static int src_continuous(unsigned machine, unsigned slot)
{
#ifdef SLIDE_EXTENDED
    // Sophie: omit model and unassigned D.
    if (machine == 7) return slot == 17 || slot == 19 || (slot >= 21 && slot <= 24);
#endif
    if (machine > 3) return 0;
    if (slot == 21 || slot == 22) return machine == 0 || machine == 2;
    if (slot == 23) return machine == 0;
    return slot == 17 || slot == 19 || slot == 24;
}

static int word(const uint8_t *p)
{
    return p[0] * 256 + p[1];
}

// The builder at 0x4006f678 reads signed sound locks at +576.
// 0x4006f7d2 selects a 162-byte pool entry in place of the kit sound.
static const uint8_t *step_sound(const uint8_t *track, int step,
                                 const uint8_t *sound, const uint8_t *pool)
{
    int index = (int8_t)track[576+step];
    return index < 0 ? sound : pool + 162*index;
}

static int value(const uint8_t *locks, const uint8_t *sound, int step, int slot)
{
    int v = word(locks + 108*step + 2*slot);
    return v == 65535 ? word(sound + 20 + 2*slot) : v;
}
