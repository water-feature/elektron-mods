// SPDX-License-Identifier: GPL-2.0-or-later
#ifndef SLIDE_OPTIONAL_SCENES
#define SLIDE_EXTENDED
#endif
#define main core_tests_unused
#include "test_slide.c"
#undef main
#include "extended/lock.h"
static int scene_glide = 1;

// Reproduce the TT2D wrapper around the actual redirect and publish code.
static void render(const uint16_t *list, unsigned count)
{
    int16_t originals[8*53];
    prepare_params();
    for (unsigned i=0;i<count;i++) {
        unsigned k=(list[2*i]-18)/2;
        originals[i]=engine[k];
        engine[k]=list[2*i+1];
    }
    apply_scene(list,count,scene_glide);
    finish_params();
    for (unsigned i=0;i<count;i++) engine[(list[2*i]-18)/2]=originals[i];
    restore_params();
}

static void combinations(void)
{
    const uint16_t list[]={18+2*26,120*256};
    const uint32_t start=0xfff00000u;
    uint32_t scene[256]={0}, copy[256];
    scene[0]=0x01000000;
    assert(scene_setting(scene)==-1);
    scene[1]=SCENE_MAGIC;
    for (int setting=-1; setting<=1; ++setting) {
        scene[SCENE_SLIDE_WORD]=setting<0 ? 0 : setting ? SCENE_ON : SCENE_OFF;
        memcpy(copy,scene,sizeof copy);
        assert(scene_setting(copy)==setting && copy[0]==0x01000000);
        scene_glide=scene_setting(copy)==1;
        for (int on=0;on<=1;++on) for (int inherit=0;inherit<=1;++inherit) {
            fixture(ALL);
            data[0x386]=64+(inherit ? on : !on);
            data[0x300]=inherit ? 255 : 64+on;
            put(data+0x38f0+14*108+52,20*256);
            put(data+0x38f0+52,100*256);
            // Step 15 to 1, swing 16 and destination microtiming +12.
            data[1]|=16;
            data[0x1ec58]=16;
            data[256]=12;
            slide_block(1,start); render(NULL,0);
            uint32_t span=ramps[0].duration;
            assert(span==10800000+2700000+6*12*16*1500);
            slide_block(0,start+span/4); render(list,1);
            int press=(on ? 40 : 20)*256;
            assert(abs(smooth[26]-(scene_glide ? press : 120*256))<5);
            engine[26]=37*256;
            slide_block(0,start+span*3/4); render(list,1);
            int release=scene_glide ? press+(120*256-press)*2/3 : 120*256;
            assert(abs(smooth[26]-release)<6);
            render(NULL,0);
            assert(abs(smooth[26]-(on ? release : 37*256))<6);
            assert(engine[26]==37*256 && accum[26]==(uint32_t)smooth[26]<<16);
            if (!on) assert(fw_voice_note[0]==67*65536);
            slide_block(0,start+span*7/8); render(NULL,0);
            if (on) assert(abs(smooth[26]-(release+100*256)/2)<8);
            else assert(smooth[26]==37*256);
            int current=smooth[26];
            render(list,1); render(list,1);
            assert(smooth[26]==(scene_glide ? current : 120*256));
            play_step(0,0); engine[26]=100*256;
            data[0x340+14]=PARAM;
            slide_block(1,start+span); render(list,1);
            assert(smooth[26]==120*256 && engine[26]==100*256);
            render(NULL,0);
            assert(smooth[26]==100*256);
        }
    }
    memset(copy,0,sizeof copy);
    assert(scene_setting(copy)==-1);
}

int main(void)
{
    const uint32_t start=0xfff00000u;
    combinations();
    const uint16_t a[]={18+2*26,120*256};
    const uint16_t b[]={18+2*26,10*256,18+2*(53+26),110*256};
    fixture(ALL);
    put(data+0x38f0+14*108+52,20*256);
    put(data+0x38f0+52,100*256);
    // Equal endpoints must still accept a new target.
    put(data+0x38f0+2*45,20*256);
    slide_block(3,start);
    render(NULL,0);
    assert(smooth[26]==20*256);
    // Steps 3, 5, 7 and 8 of a normalized 1..9 ramp.
    slide_block(0,start+2700000);
    render(a,1);
    assert(abs(smooth[26]-40*256)<=2);
    slide_block(0,start+5400000);
    render(a,1);
    assert(abs(smooth[26]-17067)<=3);
    assert(abs(smooth[53+26]-55*256)<=2);
    slide_block(0,start+8100000);
    render(NULL,0);
    assert(abs(smooth[26]-23893)<=3);
    slide_block(0,start+9450000);
    render(NULL,0);
    assert(abs(smooth[26]-24747)<=3);
    // A press/edit/release at the same phase must not change the output.
    int previous=smooth[26];
    render(b,2); render(a,1); render(NULL,0);
    assert(smooth[26]==previous);
    assert(engine[26]==20*256);
    engine[26]=100*256; play_step(0,0);
    slide_block(1,start+10800000);
    render(NULL,0);
    assert(smooth[26]==100*256);

    fixture(PARAM); slide_block(3,start); render(a,1);
    assert(smooth[26]==120*256);
    slide_block(0,start+5400000); render(NULL,0);
    assert(smooth[26]==120*256);
    slide_block(0,start+8100000); render(b,2);
    assert(abs(smooth[26]-100*256)<4);
    assert(abs(smooth[53+26]-17280)<4);
    slide_block(0,start+9450000); render(b,2);
    assert(abs(smooth[26]-55*256)<6);
    assert(fw_voice_note[0]==67*65536);
    play_step(0,0); engine[26]=80*256;
    slide_block(1,start+10800000); render(b,2);
    assert(smooth[26]==10*256 && engine[26]==80*256);

    fixture(ALL); put(data+0x38f0+2*45,20*256);
    slide_block(1,start); render(NULL,0);
    const uint16_t flat[]={18+2*45,80*256};
    slide_block(0,start+5400000); render(flat,1);
    assert(smooth[45]==20*256);
    slide_block(0,start+8100000); render(flat,1);
    assert(abs(smooth[45]-50*256)<4);
    fixture(PARAM);
    put(data,0);
    put(data+0x38f0+14*108+52,20*256);
    data[0x340+14]=PARAM;
    slide_block(1,start); render(NULL,0);
    assert(ramps[0].duration==16*5400000);
    slide_block(0,start+8*5400000); render(a,1);
    assert(smooth[26]==20*256);
    slide_block(0,start+12*5400000); render(a,1);
    assert(abs(smooth[26]-70*256)<5);
    fixture(PITCH); slide_block(1,start);
    assert(!ramps[0].count);
    return 0;
}
