// SPDX-License-Identifier: GPL-2.0-or-later
#include <stdio.h>
#define SLIDE_MACHINES
#define SLIDE_OPTIONAL_SCENES
#include <stdint.h>
#include "mod/bridge.h"
const struct scene_api taktone_scenes_v1 = {0};
#define main old_tests
#include "test_slide.c"
#undef main
const char cm_ui_v3[]="3", cm_ui_v31[]="31", cm_ui_v32[]="32", cm_ui_v33[]="33";
static struct cm_ui32 page;
static unsigned machine;
const struct cm_machine *const core_machines[]={NULL};
const struct elek_machine *const sdk_alpha_machines[]={NULL};
static const struct {const char *label,*longname; int flags,min,max;} desc[]={
#include "knobs.inc"
};
int main(void)
{
    (void)apply_scene;
    const unsigned expected[]={0x4d,1,0x33,0xeb,0xf7,0xbf,0xf8,0xdd,0xd5,0xdd,0xc3,0xfa};
    for(machine=15;machine<=26;machine++) {
        fixture(ALL);
        page.base.abi=cm_ui_v32;
        for(int i=0;i<15;i++) {
            int j=(machine-15)*15+i;
            struct cm_knob *k=i<8 ? &page.base.knob[i] : &page.extra[i-8];
            k->name=desc[j].label; k->lname=desc[j].longname; k->flags=desc[j].flags;
            k->min=desc[j].min; k->max=desc[j].max;
        }
        FW_SOUND(kit,0)[FW_SOUND_MACHINE]=pool[127*162+FW_SOUND_MACHINE]=machine;
        machine_masks[machine]=native_mask(&page.base);
        uint32_t ev[18]={[3]=1,[17]=42};
        slide_built(ev,14); slide_start(ev);
        slide_block(1,0); slide_block(0,5400000);
        prepare_params(); finish_params(); restore_params();
        assert(abs(fw_voice_note[0]-((63<<16)+32768))<=16);
        assert(abs(smooth[26]-55*256)<=1);
        printf("%u:",machine);
        for(int i=0;i<8;i++) {
            int active=expected[machine-15]&(1<<i);
            assert(abs(smooth[17+i]-(active?60*256:0))<=1);
            assert(engine[17+i]==20*256);
            if(active) printf(" %s",page.base.knob[i].name);
        }
        puts("");
        assert(!slide_src_mask(machine,0));
        slide_block(1,0);
        assert(engine[50]==(TAG|14) && !ramps[0].duration);
    }
}
