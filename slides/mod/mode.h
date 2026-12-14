// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once

// Keep SLD1's NOT4 values for PITCH and ALL. Encoder order differs from storage.
enum slide_mode { PITCH = 64, PARAM = 66, ALL = 65 };

static inline int slide_mode_of(int value)
{
    return value == PARAM || value == ALL ? value : PITCH;
}

static inline int destination_mode(const uint8_t *track, int step)
{
    int lock = track[0x340 + step];
    return slide_mode_of(lock == 255 ? track[0x387] : lock);
}

static inline int turn_mode(int current, int delta)
{
    int mode = slide_mode_of(current);
    if (delta > 0) return mode == PITCH ? PARAM : ALL;
    if (delta < 0) return mode == ALL ? PARAM : PITCH;
    return mode;
}
