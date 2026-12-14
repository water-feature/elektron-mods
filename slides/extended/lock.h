// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
// TT2D's unused ninth provider, slot 50/51. Never set its bitmap bits.
#define SCENE_SLIDE_WORD (1016/4)
#define SCENE_MAGIC 0x53434e33u
#define SCENE_ON 0x534c4401u
#define SCENE_OFF 0x534c4400u
static inline int scene_setting(const volatile uint32_t *scene)
{
    if (!scene || scene[1] != SCENE_MAGIC) return -1;
    uint32_t word = scene[SCENE_SLIDE_WORD];
    return word == SCENE_ON ? 1 : word == SCENE_OFF ? 0 : -1;
}
