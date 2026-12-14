// SPDX-License-Identifier: GPL-2.0-or-later
// Run the scene suite using Core 1.54 machine rules and the optional import.
#define SLIDE_MACHINES
#define SLIDE_OPTIONAL_SCENES
#include <stdint.h>
#include "mod/bridge.h"
static uint32_t held(void) { return 0; }
const struct scene_api taktone_scenes_v1 = {held, 0};
#include "test_scene.c"

const char cm_ui_v3[]="3", cm_ui_v31[]="31", cm_ui_v32[]="32", cm_ui_v33[]="33";
const struct cm_machine *const core_machines[]={NULL};
const struct elek_machine *const sdk_alpha_machines[]={NULL};
