// SPDX-License-Identifier: GPL-2.0-or-later
#include <assert.h>
#include <stdint.h>
#include <string.h>
#include <stdlib.h>

static unsigned char pixels[64][128];
static const char *caption;
static const char fw_font5[] = "";
static void fw_fillrect(void *bmp,int x0,int y0,int x1,int y1,int ink)
{
    assert(bmp == pixels && x0>=74 && x1<=122 && y0>=6 && y1<=24);
    for(int y=y0;y<=y1;y++) for(int x=x0;x<=x1;x++) {
        unsigned char *p=&pixels[63-y][x];
        *p=ink<0 ? !*p : ink;
    }
}
static void fw_textf(void *bmp,const char *font,int x,int y,int n,
                     const char *fmt,const char *text)
{
    assert(bmp==pixels && font==fw_font5 && y==7 && n==-1);
    assert(!strcmp(fmt,"%s") && x+2*(int)strlen(text)==112);
    caption=text;
}
#include "mod/indicators.h"

int main(void)
{
    // Top half and centre row of the native 17x9 switches.
    const char *pill[2][5]={
        {"..#############..",".#.............#.","#..###..........#",
         "#.#####.........#","#.#####.........#"},
        {"..#############..",".#.............#.","#..#######.###..#",
         "#.#######.#####.#","#.#######.#####.#"}
    };
    const int modes[]={PITCH,PARAM,ALL};
    const char *names[]={"PITCH","PARAM","BOTH"};
    for(int locked=1;locked>=0;locked--) {
        for(int on=1;on>=0;on--) {
            slide_switch(pixels,on,locked);
            for(int y=39;y<=57;y++) for(int x=74;x<=96;x++) {
                int row=4-abs(y-48);
                int lit=row>=0 && x>=77 && x<=93 && pill[on][row][x-77]=='#';
                assert(pixels[y][x]==(lit^locked));
            }
        }
        for(int i=0;i<3;i++) {
            slide_selector(pixels,modes[i],locked);
            assert(!strcmp(caption,names[i]));
            for(int y=39;y<=57;y++) for(int x=100;x<=122;x++) {
                int lit=(y==48 && (x==105 || x==111 || x==117)) ||
                        abs(x-(105+6*i))+abs(y-48)<=1;
                assert(pixels[y][x]==(lit^locked));
            }
        }
    }
    return 0;
}
