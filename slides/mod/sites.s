| SPDX-License-Identifier: GPL-2.0-or-later
| Adapted from Robbie's GLIDE b572e90, Digitakt 1.54.
        .section .run, "ax"
        .globl slide_rsite
slide_rsite:
        move.l -96(%a6), -(%sp)
        move.l %d5, -(%sp)
        jsr slide_block
        addq.l #8, %sp
        movea.l (%sp), %a1
        move.l #GL_VEL, (%sp)
        jmp (%a1)

| Stage the previous phase before the smoother call. Leave 0x40077e9a
| available for the scene wrapper. Reproduce the original pea.
        .globl slide_prepare
slide_prepare:
        jsr prepare_params
        movea.l (%sp), %a1
        move.l #0x800014f0, (%sp)
        jmp (%a1)

| At smoother exit the scene input (if any) is still installed.
        .globl slide_finish
slide_finish:
        jsr finish_params
        move.l #0x80002760, %d0
        rts

| The scene wrapper has now restored our temporary values. Restore
| native inputs and tail-call the stock LFO stage with its original args.
        .globl slide_restore
slide_restore:
        jsr restore_params
        jmp GL_LFO_STAGE

| ---- the TRIG view's knob turn: its size (0x40032bc8) ----------------------
| was: move.l d0,d5 ; beq.w 0x40032c92 (no change: done). a2 the view, d2 the
| parameter id. d0, d1, a0, a1 are free here.
        .balign 2
        .globl  slide_dsite
slide_dsite:
        move.l  %d0, -(%sp)             | the delta
        move.l  %d2, -(%sp)             | the id
        move.l  %a2, -(%sp)             | the view
        jsr     slide_delta
        lea     12(%sp), %sp
        move.l  %d0, %d5
        bne.s   1f
        move.l  #GL_TURN_DONE, (%sp)    | the beq.w's way
1:      rts

| ---- the TRIG view's pop-up after a turn (0x40032d4a) ----------------------
| was: jsr popup(obj, "%s=%s", name, value). d2 the id, a2 the view.
        .balign 2
        .globl  slide_psite
slide_psite:
        move.l  %a2, -(%sp)
        move.l  %d2, -(%sp)
        move.l  24(%sp), -(%sp)         | value
        move.l  24(%sp), -(%sp)         | name
        move.l  24(%sp), -(%sp)         | fmt
        move.l  24(%sp), -(%sp)         | obj
        jsr     slide_popup
        lea     24(%sp), %sp
        rts

| ---- the TRIG view's draw (its vtable's slot, was GL_TRIG_DRAW) -------------
| f(view, bmp): the stock page, then Slide Trigs' G and H over it.
        .balign 2
        .globl  slide_draw_s
slide_draw_s:
        move.l  8(%sp), -(%sp)
        move.l  8(%sp), -(%sp)
        jsr     GL_TRIG_DRAW
        addq.l  #8, %sp
        move.l  8(%sp), -(%sp)
        move.l  8(%sp), -(%sp)
        jsr     slide_draw
        addq.l  #8, %sp
        rts
