// SPDX-License-Identifier: GPL-2.0-or-later
// Retarget in absolute Q15 pattern phase. Each segment keeps the same deadline.
struct segment {
    int16_t origin, target;
    uint16_t anchor;
    uint8_t held, active;
};

static inline int position(const struct segment *s, int phase)
{
    int fraction = s->anchor ? (phase-s->anchor)*ONE/(ONE-s->anchor) : phase;
    return s->origin + (s->target-s->origin)*fraction/ONE;
}

static inline int redirect(struct segment *s, int phase, int target, int held)
{
    int current = position(s,phase);
    if (held != s->held || target != s->target) {
        // A scene already held on the source trig owns its starting value.
        if (!phase && held) current = target;
        s->origin = current;
        s->anchor = phase;
        s->target = target;
        s->held = held;
        s->active = 1;
    }
    return current;
}
