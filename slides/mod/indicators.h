// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include "mode.h"

// Inclusive firmware coordinates, y increases upwards. The native FLT.T
// and LFO.T switches span screen rows 44..52, centred on row 48.
// Clearing and inverting must cover exactly the same 23 x 19 pixels.
// Otherwise the cleared margins cut black stripes into a native p-lock.
static void slide_cell(void *bmp, int left, int ink)
{
    fw_fillrect(bmp,left,6,left+22,24,ink);
}

static void slide_switch(void *bmp, int on, int locked)
{
    slide_cell(bmp,74,0);
    for (int side=-1; side<=1; side+=2) {
        int x=85+8*side, y=15+4*side;
        fw_fillrect(bmp,79,y,91,y,1);
        fw_fillrect(bmp,x,13,x,17,1);
        x-=side;
        fw_fillrect(bmp,x,12,x,12,1);
        fw_fillrect(bmp,x,18,x,18,1);
    }
    int thumb=on ? 89 : 81;
    fw_fillrect(bmp,thumb-2,14,thumb+2,16,1);
    fw_fillrect(bmp,thumb-1,13,thumb+1,17,1);
    if (on) {
        fw_fillrect(bmp,79,14,85,16,1);
        fw_fillrect(bmp,80,13,86,13,1);
        fw_fillrect(bmp,80,17,86,17,1);
    }
    if (locked) slide_cell(bmp,74,-1);
}

static const char *mode_name(int mode)
{
    return mode == PARAM ? "PARAM" : mode == ALL ? "BOTH" : "PITCH";
}

static void slide_selector(void *bmp, int mode, int locked)
{
    int selected=mode == PARAM ? 111 : mode == ALL ? 117 : 105;
    slide_cell(bmp,100,0);
    for (int x=105; x<=117; x+=6) {
        if (x == selected) {
            fw_fillrect(bmp,x-1,15,x+1,15,1);
            fw_fillrect(bmp,x,14,x,16,1);
        } else {
            fw_fillrect(bmp,x,15,x,15,1);
        }
    }
    fw_textf(bmp,fw_font5,mode == ALL ? 104 : 102,7,-1,"%s",mode_name(mode));
    if (locked) slide_cell(bmp,100,-1);
}
