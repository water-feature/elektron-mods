// SPDX-License-Identifier: GPL-2.0-or-later
#include <assert.h>
#include <string.h>
#include "dn1/slide.c"
static uint8_t pattern[0x1611d],kit[1600];
uint8_t *volatile fw_pattern=pattern,*volatile fw_kit=kit;
uint8_t fw_pool_sounds[128*326]={0};
const char fw_str_empty[]="";
volatile int16_t fw_voice_params[9+79*8];
volatile int32_t fw_voice_track[8];
volatile uint32_t fw_voice_pitch[8],fw_timeline,fw_transport=1;
static int on=1,selection=BOTH,source=0,target=8;
int32_t core_lane_value(int32_t id,int32_t t,int32_t s) {
    assert(t==3 && s==target);
    return id==ENABLE ? on : selection;
}
int32_t core_note_step(void *ev) { (void)ev; return source; }
int32_t sq_track_info(int32_t t,struct sq_track *out,uint32_t size) {
    assert(t==3 && size==sizeof *out); out->len=16; return 0;
}
int main(void) {
    uint32_t ev[18]={0}; ev[3]=1;
    int16_t words[8*79]={0};
    uint8_t *tr=FW_TRACK(pattern,3), *locks=pattern+0x1e80+3*10319;
    memset(locks,255,64*160);
    memset(tr+384,255,64);
    pattern[0x16112]=2;
    tr[1]=tr[17]=1; tr[448]=60; tr[512]=72;
    fw_voice_track[7]=3; fw_voice_pitch[7]=64u<<16;
    FW_VOICE_PARAM(7,55)=20*256;
    locks[8*160+110]=100; locks[8*160+111]=0;
    words[7*79+54]=256;
    fw_timeline=0xfff00000u;
    slide_render_params(words); assert(!words[7*79+55]);
    slide_voice_ready(7,3,ev);
    assert(voices[7].span==43200000);
    for (int i=1;i<=4;i++) {
        fw_timeline+=10800000;
        slide_render_params(words);
        assert(words[7*79+55]==(20+20*i)*256);
        assert(fw_voice_pitch[7]==(64u+3*i)<<16);
        assert(words[7*79+54]==256 && FW_VOICE_PARAM(7,55)==20*256);
    }
    slide_voice_steal(7,3); assert(!voices[7].span);
    selection=PARAM; locks[8*160+110]=locks[8*160+111]=255;
    kit[44+326*3+110]=80;
    slide_voice_ready(7,3,ev); fw_timeline+=21600000; slide_render_params(words);
    assert(words[7*79+55]==50*256 && fw_voice_pitch[7]==76u<<16);
    tr[392]=2; fw_pool_sounds[2*326+20+110]=40;
    slide_voice_ready(7,3,ev); fw_timeline+=21600000; slide_render_params(words);
    assert(words[7*79+55]==30*256);
    on=0; slide_voice_ready(7,3,ev); assert(!voices[7].span);
    on=1; selection=PITCH; source=8; target=0;
    tr[256]=1; tr[1]|=16; pattern[0x16110]=10;
    slide_voice_ready(7,3,ev);
    assert(voices[7].span==43200000+150*1500+720*1500);
    assert(voices[7].delta==-12 && !voices[7].count);
    slide_voice_free(7); assert(!voices[7].span);
    slide_voice_ready(7,3,ev); slide_transport(0,0); assert(!voices[7].span);
    slide_voice_ready(7,4,ev); assert(!voices[7].span);
    ev[3]=2; slide_voice_ready(7,3,ev); assert(!voices[7].span);
    char buf[10]; mode(512,buf); assert(!strcmp(buf,"BOTH"));
}
