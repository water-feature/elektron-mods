// SPDX-License-Identifier: GPL-2.0-or-later
#define SLIDE_MACHINES
#define SLIDE_OPTIONAL_SCENES
#include <stdint.h>
#include "mod/bridge.h"
const struct scene_api taktone_scenes_v1={0};
#define main unused_baseline
#include "test_slide.c"
#undef main
const char cm_ui_v3[]="3", cm_ui_v31[]="31", cm_ui_v32[]="32", cm_ui_v33[]="33";
const char sdk_alpha_abi_v1[]="sdk alpha 1";
const char fw_bitmap_vt[]="";
const uint32_t fw_pitch_tab[14849]={0};
volatile int16_t fw_voice_params[8*53];
volatile uint8_t fw_render_machine[8];
volatile uint32_t fw_voice_start;
#include "examples/sine-machine/sine.c"
#define sine sdk_sine
#include "examples/sdk-sine/sine.c"
#undef sine
static struct elek_knob full[15];
static struct elek_machine synth={.id=91,.knobs=full,.knob_count=15};
static struct cm_ui32 legacy={.base={.abi=cm_ui_v33,.page_from=3}};
static const struct cm_machine second={.id=83,.tag=CM_UI_TAG,.ui=&legacy.base};
const struct cm_machine *const core_machines[]={&sine_machine,&second,NULL};
const struct elek_machine *const sdk_alpha_machines[]={&machine,&synth,NULL};

int main(void)
{
    (void)apply_scene;
    for(int i=0;i<15;i++) {
        full[i]=(struct elek_knob){.label="GAIN",.max=127};
        synth.pages[i/8].encoder[i%8]=&full[i];
    }
    legacy.extra[4]=(struct cm_knob){.name="DEP",.flags=CM_RANGE,.max=32512};
    legacy.extra[5]=(struct cm_knob){.name="MODE",.flags=CM_RANGE,.max=32512};
    legacy.extra[6]=(struct cm_knob){.name="MIX",.flags=CM_RANGE|CM_DRAW,.max=32512};
    slide_scan(NULL); slide_scan(NULL);
    assert(slide_src_mask(120,120)==0x85);
    assert(slide_src_mask(123,123)==1);
    assert(slide_src_mask(91,91)==0x7fff);
    assert(slide_src_mask(83,83)==(0xbd|(3u<<12)));
    struct cm_ui range={.abi=cm_ui_v31,.knob={
        {.flags=CM_RANGE,.max=31*256,.name="TUNE"},
        {.flags=CM_RANGE,.max=32*256,.name="GRIT"},
        {.flags=CM_RANGE|CM_HIDDEN,.max=127*256},
        {.flags=CM_RANGE|CM_DRAW,.max=127*256},
        {.flags=CM_RANGE,.min=8*256,.max=40*256},
        {.flags=CM_RANGE,.max=32*256-1},
        {.flags=CM_RANGE,.max=30*256},
        {.flags=CM_RANGE,.max=127*256,.name="MODE"}}};
    assert(native_mask(&range)==0x92);
    assert(!slide_src_mask(91,83) && !slide_src_mask(99,99));
    full[0].label="WAVE"; full[1].label="ALGO"; full[2].max=1;
    full[3].label="SYNC"; full[4].label="???"; full[5].label="MODE";
    assert(sdk_mask(&synth)==0x7ffb);
    full[0].min=-16; full[0].max=15;
    full[1].min=-16; full[1].max=16;
    full[2].min=10; full[2].max=40;
    assert(sdk_mask(&synth)==0x7ffa);
    fixture(ALL);
    FW_SOUND(kit,0)[FW_SOUND_MACHINE]=pool[127*162+FW_SOUND_MACHINE]=91;
    for(int k=46;k<=52;k++) {
        put(FW_SOUND(kit,0)+20+2*k,20<<8);
        put(pool+127*162+20+2*k,100<<8);
    }
    put(data+0x38f0+14*108+2*50,10<<8);
    put(data+0x38f0+2*50,90<<8);
    uint32_t ev[18]={[3]=1,[6]=67,[17]=42}, future[18]={[3]=1,[17]=45}, copy[18];
    memcpy(copy,ev,sizeof ev);
    slide_built(ev,14); slide_built(future,0); slide_start(copy);
    slide_block(1,0); slide_block(0,5400000);
    prepare_params(); finish_params(); restore_params();
    assert(ramps[0].count==42);
    assert(engine[50]==(TAG|14) && abs(smooth[50]-50*256)<=1);
    for(int k=46;k<=52;k++) if(k!=50) assert(abs(smooth[k]-60*256)<=1);
    slide_start(future); slide_block(1,10800000);
    assert(!ramps[0].duration);
    slide_start(ev); assert(!started[0]);
    slide_built(ev,14); ev[3]=2; slide_start(ev); assert(!started[0]);
    return 0;
}
