// SPDX-License-Identifier: GPL-2.0-or-later
// Host tests use ordinary arrays instead of device registers.
#include <assert.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#define SLIDE_HOST
static uint8_t data[0x20000], kit[2048], pool[128*162];
static uint8_t *pattern = data;
static int16_t engine[8*53], smooth[8*53];
static uint32_t accum[8*53], speed_table[] = {3,4,6,8,12,24,48};
static int playing = 1;
#define PATTERN pattern
#define ENGINE engine
#define SMOOTH smooth
#define ACCUM accum
#define POOL pool
#define SPEED speed_table
#define PLAYING playing
#include "mod/slide.c"
uint8_t *volatile fw_kit = kit;
volatile int32_t fw_voice_note[8];

static void put(uint8_t *p, int v) { p[0]=v>>8; p[1]=v; }

static void play_step(int t,int s)
{
#ifdef SLIDE_MACHINES
    uint32_t ev[18]={[2]=t,[3]=1,[17]=77};
    slide_built(ev,s);
    slide_start(ev);
#else
    engine[t*53+50]=TAG|s;
#endif
}

static void fixture(int mode)
{
    memset(ramps,0,sizeof ramps);
    memset(data,0,sizeof data);
    memset(engine,0,sizeof engine);
    memset(smooth,0,sizeof smooth);
    put(data+0x1ec54,16);
    data[0x1ec5a]=2;
    for (int t=0;t<8;t++) {
        uint8_t *tr=data+911*t, *locks=data+0x38f0+6965*t;
        memset(locks,255,64*108);
        put(tr,0x881); put(tr+28,0x881);
        tr[576+14]=255; tr[576]=127;
        tr[0x280]=60; tr[0x300]=65; tr[0x340]=mode;
        for (int i=1;i<=45;i++) {
            put(FW_SOUND(kit,t)+20+2*i,20<<8);
            put(pool+127*162+20+2*i,100<<8);
            engine[t*53+i]=20<<8;
        }
        put(locks+14*108+52,30<<8);
        put(locks+52,80<<8);
        play_step(t,14);
#ifdef SLIDE_MACHINES
        engine[t*53+50]=TAG|14; // Real data must survive even if it resembles an old tag.
#endif
        fw_voice_note[t]=67<<16;
    }
}

int main(void)
{
    const uint32_t now=0xfff00000u;
    fixture(ALL);
    slide_block(255,now);
    for(int t=0;t<8;t++) assert(ramps[t].count==33);
    prepare_params(); finish_params(); restore_params();
    assert(smooth[26]==30*256);
    slide_block(0,now+5400000);
    prepare_params();
    for(int t=0;t<8;t++) {
        int n=t*53;
        assert(abs(fw_voice_note[t]-((63<<16)+32768)) <= 16);
        for(unsigned i=0;i<COUNT;i++)
            if(continuous[i]<=45 && continuous[i]!=18 && continuous[i]!=20) assert(abs(engine[n+continuous[i]]-(continuous[i]==26?55:60)*256) <= 1);
        assert(engine[n+18]==20*256 && engine[n+25]==20*256);
    }
    // Mirror the held scene wrapper's save, override and restore order.
    int saved=engine[26];
    engine[26]=99*256;
    finish_params();
    engine[26]=saved;
    restore_params();
    assert(smooth[26]==99*256 && engine[26]==20*256);
    slide_block(0,now+8100000);
    prepare_params(); finish_params(); restore_params();
    assert(abs(smooth[26]-(67*256+128)) <= 1 && abs(smooth[45]-80*256) <= 1);
    engine[26]=80*256;
    play_step(0,0);
    slide_block(1,now+10800000);
    prepare_params(); finish_params(); restore_params();
    assert(smooth[26]==80*256 && accum[26]==(80u<<24));
    assert(!ramps[0].count);
    fixture(PARAM);
    slide_block(1,now); slide_block(0,now+5400000);
    assert(fw_voice_note[0]==67<<16 && ramps[0].count==33);
    playing=0; prepare_params(); assert(!ramps[0].duration);
    playing=1;
    fixture(PITCH);
    slide_block(1,now); assert(!ramps[0].count && ramps[0].pitch);
    fixture(ALL);
    data[0x386]=65; data[0x300]=64;
    slide_block(1,now); assert(!ramps[0].duration);
    for(int m=0;m<4;m++) {
        fixture(ALL);
        pool[127*162+FW_SOUND_MACHINE]=m;
        slide_block(1,now);
        assert(ramps[0].count==(m==0?33:m==2?32:30));
    }
    return 0;
}
