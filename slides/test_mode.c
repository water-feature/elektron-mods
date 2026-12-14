// SPDX-License-Identifier: GPL-2.0-or-later
#include <assert.h>
#include <stdint.h>
#include "mod/mode.h"

int main(void)
{
    uint8_t track[911] = {0};
    int order[] = { PITCH, PARAM, ALL };
    for (int i = 0; i < 3; ++i) {
        track[0x387] = order[i];
        assert(turn_mode(order[i], 256) == order[i == 2 ? 2 : i+1]);
        assert(turn_mode(order[i], -256) == order[i == 0 ? 0 : i-1]);
        for (int step = 0; step < 64; ++step) {
            for (int j = 0; j < 3; ++j) {
                track[0x340+step] = order[j];
                assert(destination_mode(track, step) == order[j]);
            }
            track[0x340+step] = 255;
            assert(destination_mode(track, step) == order[i]);
        }
    }
    assert(slide_mode_of(64) == PITCH && slide_mode_of(65) == ALL);
}
