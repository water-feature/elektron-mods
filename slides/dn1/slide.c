// SPDX-License-Identifier: GPL-2.0-or-later
#include <stdint.h>
#include "digitone-mk1/core3.h"
#include "digitone-mk1/seq.h"

enum { ENABLE = 190, MODE, PITCH = 0, PARAM, BOTH };
static void label(char *out, const char *s) { while ((*out++ = *s++)) {} }
static void enabled(int32_t v, char *out) { label(out, v >= 256 ? "ON" : "OFF"); }
static void mode(int32_t v, char *out) {
    label(out, v >= 512 ? "BOTH" : v >= 256 ? "PARAM" : "PITCH");
}
const struct core_param slide_params0 = {
    ENABLE,16,CORE_SLOT_LANE,0,256,0,0,-1,-1,-1,0,
    "Slide","Trig","SLIDE",enabled,fw_str_empty,0,0
};
const struct core_param slide_params1 = {
    MODE,16,CORE_SLOT_LANE,0,512,0,0,-1,-1,-1,0,
    "Slide Mode","Trig","MODE",mode,fw_str_empty,0,0
};
const struct core_knob slide_knobs0 = {CORE_PAGE_TRIG2,6,ENABLE};
const struct core_knob slide_knobs1 = {CORE_PAGE_TRIG2,7,MODE};

// OS 1.43 synth descriptors. Exclude algorithm, ratios, switches and LFO routing.
static const uint8_t slots[] = {
    21,22,23,24,27,28,29,30,31,32,33,34,35,38,50,51,52,53,
    55,56,57,58,59,60,61,62,63,64,66,67,68,69,70,71,72,73,74,75
};
struct change { int16_t a,b; uint8_t slot; };
struct ramp {
    uint8_t *pattern;
    uint32_t start, span, pitch;
    int track, delta, count, landed;
    struct change changes[sizeof slots];
};
static struct ramp voices[8];

static int word(const uint8_t *p) { return (int16_t)((p[0]<<8)|p[1]); }
static int lock(const uint8_t *pat,int t,int s,int k) {
    return word(pat+0x1e80+10319*t+160*s+2*k);
}
// 1.43 BUILD_SYN (0x400946c8), including signed high word and swing flag.
static int offset(const uint8_t *pat,const uint8_t *tr,int s,int scale) {
    int q=(int8_t)pat[0x16113], track=(int8_t)tr[0x3c9];
    if (track>q) q=track;
    int amount=((127-q)*66053)>>16;
    uint32_t product=(uint32_t)(25*scale*(int8_t)tr[256+s])*(amount<<9);
    int ticks=(int16_t)(product>>16);
    if (word(tr+2*s)&16) ticks+=12*scale*(int8_t)pat[0x16110];
    return ticks*1500;
}
void slide_voice_free(int v) { if ((unsigned)v<8) voices[v].span=0; }
void slide_voice_steal(int v,int old) { (void)old; slide_voice_free(v); }
int slide_transport(int what,int arg) {
    (void)what; (void)arg;
    for (int v=0;v<8;v++) slide_voice_free(v);
    return 0;
}
void slide_voice_ready(int v,int t,void *ev) {
    if ((unsigned)v>=8) return;
    struct ramp *r=&voices[v];
    r->span=0;
    uint8_t *pat=fw_pattern,*kit=fw_kit;
    if ((unsigned)t>=4 || !pat || !kit || fw_transport!=1 || FW_EVENT_MODE(ev)!=1) return;
    int s=core_note_step(ev);
    struct sq_track info;
    if ((unsigned)s>=64 || sq_track_info(t,&info,sizeof info)<0 || s>=info.len) return;
    uint8_t *tr=FW_TRACK(pat,t);
    int dest=s, distance;
    for (distance=1;distance<info.len;distance++) {
        if (++dest==info.len) dest=0;
        if (word(tr+2*dest)&FW_STEP_TRIG) break;
    }
    if (distance==info.len || core_lane_value(ENABLE,t,dest)!=1) return;
    int m=core_lane_value(MODE,t,dest);
    if ((unsigned)m>BOTH) return;
    static const uint8_t scales[]={3,4,6,8,12,24,48};
    unsigned index=pat[0x16111]==1 ? tr[967] : pat[0x16112];
    if (index>=sizeof scales) return;
    int scale=scales[index];
    uint32_t span=900000u*scale*distance;
    int adjust=offset(pat,tr,dest,scale)-offset(pat,tr,s,scale);
    if (adjust<0 && (unsigned)-adjust>=span) return;
    span+=adjust;
    r->pattern=pat; r->start=fw_timeline; r->track=t;
    r->pitch=fw_voice_pitch[v]; r->delta=0; r->count=0; r->landed=0;
    // Keep source voicing, transposing each voice by the root interval.
    int interval=tr[448+8*dest]-tr[448+8*s];
    if (m!=PARAM && (unsigned)((int)(r->pitch>>16)+interval)<128)
        r->delta=interval;
    if (m!=PITCH) {
        int pool=(int8_t)tr[384+dest];
        const uint8_t *sound=pool<0 ? kit+0x2c+326*t : fw_pool_sounds+326*pool+0x14;
        for (unsigned i=0;i<sizeof slots;i++) {
            int k=slots[i], a=FW_VOICE_PARAM(v,k), b=lock(pat,t,dest,k);
            if (b<0) b=word(sound+2*k);
            if (a<0 || b<0 || a==b) continue;
            struct change *c=&r->changes[r->count++];
            c->a=a; c->b=b; c->slot=k;
        }
    }
    if (r->delta || r->count) r->span=span;
}
void slide_render_params(int16_t *words) {
    for (int v=0;v<8;v++) {
        struct ramp *r=&voices[v];
        uint32_t span=r->span;
        if (!span) continue;
        if (fw_transport!=1 || fw_pattern!=r->pattern || fw_voice_track[v]!=r->track) {
            r->span=0;
            continue;
        }
        uint32_t dt=fw_timeline-r->start;
        // A sustained voice can outlive a full 32-bit timeline cycle.
        if (dt>=span) r->landed=1;
        if (r->landed) dt=span;
        while (span>131071) { span>>=1; dt>>=1; }
        int phase=((dt<<15)+(span>>1))/span;
        if (r->delta) fw_voice_pitch[v]=r->pitch+r->delta*2*phase;
        for (int i=0;i<r->count;i++) {
            const struct change *c=&r->changes[i];
            words[79*v+c->slot]=c->a+(((c->b-c->a)*phase)>>15);
        }
    }
}
