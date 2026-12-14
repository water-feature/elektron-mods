// SPDX-License-Identifier: GPL-2.0-or-later
// Elekloader resolves an absent optional record to core_zero.
#define SLIDE_MACHINES
#define SLIDE_OPTIONAL_SCENES
#include <stdint.h>
#include "mod/bridge.h"
const struct scene_api taktone_scenes_v1 = {0};
#define main standalone
#include "test_slide.c"
#undef main
int main(void)
{
    assert(!HAS_SCENES);
    (void)apply_scene;
    return standalone();
}

const char cm_ui_v3[]="3", cm_ui_v31[]="31", cm_ui_v32[]="32", cm_ui_v33[]="33";
const struct cm_machine *const core_machines[]={NULL};
const struct elek_machine *const sdk_alpha_machines[]={NULL};
