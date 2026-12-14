| Original Digitone, Taktone Core 1.54. Called during native BSS clear,
| after both startup copies and before caches or panel traffic start.
 .section .run,"ax"
 .globl scene_init
 .equ STATE,0x431b8000
 .equ PANEL,0x47be0000
 .equ LUT,PANEL+420
 .equ NEW_LUT,STATE+512
scene_init:
 lea STATE,%a0
 move.l #128,%d0
1:
 clr.l (%a0)+
 subq.l #1,%d0
 bne.s 1b
 moveq #-1,%d0
 move.l %d0,STATE+8
 move.l %d0,STATE+12
 move.l %d0,STATE+32
 move.l %d0,STATE+112
 move.l %d0,STATE+256
 moveq #1,%d0
 move.l %d0,STATE+96
 move.l #0xb02e00b1,%d0
 move.l %d0,STATE+260
 move.l #0x2e00b22e,%d0
 move.l %d0,STATE+264
 move.l #0x00b32e00,%d0
 move.l %d0,STATE+268
 jsr macro_startup_clear
| Extend the reverse map in place. Move its neighbouring LED LUT first.
| Leave keys unmapped if the converter's RAM layout has changed.
 move.l #LUT,%d0
 cmp.l PANEL+0x378,%d0
 bne.w panel_done
 cmp.l PANEL+0x3b6,%d0
 bne.w panel_done
 lea LUT,%a0
 lea NEW_LUT,%a1
 moveq #11,%d0
2:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d0
 bne.s 2b
 move.l #NEW_LUT,%d0
 move.l %d0,PANEL+0x378
 move.l %d0,PANEL+0x3b6
 .macro map_key wire,key
 moveq #\wire,%d0
 move.l %d0,PANEL+224+4*\key
 moveq #\key,%d0
 move.l %d0,PANEL+4*\wire
 .endm
 map_key 38,49
 map_key 39,50
 map_key 54,51
 map_key 55,52
panel_done:
 rts

 .balign 4
 .globl taktone_scenes_v1
taktone_scenes_v1:
 .long macro_pointer,scene_edit
