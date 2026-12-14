| SPDX-License-Identifier: GPL-2.0-or-later
 .section .run,"ax"
 .balign 4
 .globl slide_overlay_v1
slide_overlay_v1:
 .long redirect_params
