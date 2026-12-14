| SPDX-License-Identifier: GPL-2.0-or-later
| OS 1.54. Observe the completed note and the actual synth start without
| borrowing a p-lock. Both sites are candidates for shared core events.
        .section .run,"ax"
        .globl slide_built_site
slide_built_site:
        move.l %a5,68(%a2)
        move.l %d4,-(%sp)
        move.l %a2,-(%sp)
        jsr slide_built
        addq.l #8,%sp
        move.l %a2,%d0
        rts

        .globl slide_start_site
slide_start_site:
        lea -16(%sp),%sp
        movem.l %d0-%d1/%a0-%a1,(%sp)
        move.l %a2,-(%sp)
        jsr slide_start
        addq.l #4,%sp
        movem.l (%sp),%d0-%d1/%a0-%a1
        lea 16(%sp),%sp
        moveq #1,%d0
        lsl.l %d2,%d0
        or.l %d0,%d5
        rts
