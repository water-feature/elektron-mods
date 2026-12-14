| Adapted from Taktone Extended macros_runtime, storage, pattern and partial.
 .section .run,"ax"
 .globl scene_init
 .equ FUNC, 0x431b8000
 .equ DOWN, 0x431b8004
 .equ HELD, 0x431b8008
 .equ PATTERN, 0x431b800c
 .equ UI_DEPTH, 0x431b8010
 .equ ENC_DEPTH, 0x431b8014
 .equ TRACK, 0x431b8018
 .equ HOLD_PATTERN_TOKEN, 0x431b801c
 .equ PROJECT_ID, 0x431b8020
 .equ PENDING_OWNER, 0x431b8024
 .equ INITIALIZED, 0x431b802c
 .equ DIRTY, 0x431b8030
 .equ BOOT_RESTORED, 0x431b8034
 .equ ERROR, 0x431b8038
 .equ CTRL, 0x431b803c
 .equ UI_DIRTY, 0x431b8040
 .equ SAVE_RESULT, 0x431b8044
 .equ PENDING_SLOT, 0x431b8048
 .equ PLAY_CONSUMED, 0x431b804c
 .equ CLEAR_DEPTH, 0x431b8050
 .equ ACTIVE_WIDGET, 0x431b8054
 .equ QUERY_LOCK, 0x431b8058
 .equ AUDIO_PTR, 0x431b805c
 .equ AUDIO_DIRTY, 0x431b8060
 .equ LOAD_STATUS, 0x431b8064
 .equ DIAG_SEQ, 0x431b8068
 .equ EDIT_SEQ, 0x431b806c
 .equ PREVIOUS_ID, 0x431b8070
 .equ LOAD_REASON, 0x431b8074
 .equ RAM_READY, 0x431b8078
 .equ SCENE_CLIP_VALID, 0x431b807c
 .equ SCENE_TRANSPORT_MASK, 0x431b8080
 .equ TABLE, 0x431c0000
 .equ SCENE_MAGIC, 0x53434e33
 .equ PROJECT_GLOBAL, 0x421fab90
 .equ PATTERN_GLOBAL, 0x4199ec38
 .equ LED_INIT, 0x47be01e2
 .equ LED_CACHE, 0x431b8100
 .equ LED_PACKET, 0x431b8104
 .equ LED_SELECTOR_PACKET, 0x431b8110
 .equ SELECTOR_STATE, 0x47be01d0
 .equ ROW_DIRTY_MAP, 0x431b8140
 .equ SCENE_CLIP, 0x43254000
 .equ AUDIO_A, 0x431b8400
 .equ AUDIO_B, 0x431b8c00
 .equ HEADER, 0x43240000
 .equ NATIVE_HEADER, 0x431bc000
 .equ CLIP_META, 0x431b8120
 .equ CLIP_NEXT, 0x431b8130
 .equ CLIP_TABLE, 0x43250000
 .equ PACK, 0x432c0000
 .equ SAVED_TABLE, 0x433c0000
 .equ STAGING, 0x43440000
 .equ AUDIO_RESTORE, 0x431bd000
 .equ DIAG_RING, 0x431be000
 .equ SHUT_HEADER, 0x434c0000
 .equ SHUT_PACK, 0x43500000
 .equ RESERVE_START, 0x4319e6b0
 .equ RESERVE_END, 0x4399e6b0
 .equ GUARD_LOW, 0x4319e6b0
 .equ GUARD_HIGH, 0x4399e6ac
 .equ GUARD_MAGIC, 0x58445443
 .equ OLD_FRAME, 0x4000268e
 .globl macro_bss_clear
 .globl macro_display
 .globl macro_draw
 .globl macro_encoder
 .globl macro_frame
 .globl macro_get_sound
 .globl macro_grid
 .globl macro_grid_key
 .globl macro_key
 .globl macro_kit_save
 .globl macro_pattern_clear
 .globl macro_pattern_memcpy
 .globl macro_pattern_reload
 .globl macro_pattern_save
 .globl macro_project_load
 .globl macro_project_save
 .globl macro_render
 .globl macro_set
 .globl macro_shutdown
 .globl macro_source_key
 .globl macro_startup_clear
 .globl macro_tick
| Four pattern-local macro engine. ColdFire ISA_C, no FPU/EMAC operations.
| AssembleBatch uses Ghidra syntax; @names are resolved by ghidra_assemble.py.

 .globl macro_pointer,scene_edit
macro_pointer:
 move.l RAM_READY,%d0
 cmpi.l #1,%d0
 bne.w pointer_none
 move.l HELD,%d0
 bmi.w pointer_none
 cmpi.l #3,%d0
 bhi.w pointer_none
 move.l PATTERN,%d1
 bmi.w pointer_none
 cmpi.l #127,%d1
 bhi.w pointer_none
 lsl.l #8,%d0
 lsl.l #2,%d0
 lsl.l #8,%d1
 lsl.l #4,%d1
 add.l %d1,%d0
 addi.l #TABLE,%d0
 rts
pointer_none:
 moveq #0,%d0
 rts

| A0=scene. A record without an explicit edit marker owns no locks. Clear
| its unused bytes before learning/toggling; retain only a valid empty enable.
macro_prepare_scene:
 move.l 4(%a0),%d0
 cmpi.l #SCENE_MAGIC,%d0
 beq.w prepare_done
 move.l (%a0),%d1
 cmpi.l #0x01000000,%d1
 beq.w prepare_empty
 moveq #0,%d1
prepare_empty:
 addq.l #1,EDIT_SEQ
 movea.l %a0,%a1
 move.l #256,%d0
prepare_word:
 clr.l (%a1)+
 subq.l #1,%d0
 bne.w prepare_word
 move.l %d1,(%a0)
 addq.l #1,EDIT_SEQ
prepare_done:
 rts

sync_context:
 lea -12(%sp),%sp
 movem.l %d2/%d3/%a2,(%sp)
 movea.l PROJECT_GLOBAL,%a2
 tst.l %a2
 beq.w sync_done
 tst.l PATTERN_GLOBAL
 beq.w sync_done
 jsr 0x4006f40c
 cmpi.l #127,%d0
 bhi.w sync_done
 cmp.l PATTERN,%d0
 beq.w sync_track
 move.l %d0,PATTERN
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #1,%d0
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
sync_track:
 pea 0x30(%a2)
 jsr 0x4001d24e
 addq.l #4,%sp
 move.l %d0,TRACK
sync_done:
 movem.l (%sp),%d2/%d3/%a2
 lea 12(%sp),%sp
 rts

macro_tick:
 move.l 4(%sp),%d0
 move.l %d0,CTRL
 jsr macro_storage_tick
 jsr sync_context
 jsr macro_rebuild_overlay
 tst.l UI_DIRTY
 beq.w tick_stock
 movea.l CTRL,%a0
 moveq #1,%d0
 move.b %d0,0x20(%a0)
 moveq #0,%d0
 move.l %d0,UI_DIRTY
tick_stock:
 rts

macro_key:
 lea -40(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5,(%sp)
 movea.l 48(%sp),%a2
 move.l 12(%a2),%d2
 move.l 16(%a2),%d3
 cmpi.l #1,%d2
 beq.w key_log
 cmpi.l #49,%d2
 blt.w key_log_done
 cmpi.l #52,%d2
 bgt.w key_log_done
key_log:
 move.l %d2,%d1
 swap %d1
 or.l %d3,%d1
 moveq #1,%d0
 jsr macro_diag
key_log_done:
 cmpi.l #1,%d2
 bne.w key_macro_range
 moveq #0,%d0
 btst.l #0,%d3
 beq.w key_func_store
 moveq #1,%d0
key_func_store:
 move.l %d0,FUNC
 bra.w key_stock
key_macro_range:
 cmpi.l #9,%d2
 beq.w key_clip_copy
 cmpi.l #11,%d2
 beq.w key_clip_paste
 bra.w key_play_range
key_clip_copy:
 moveq #0,%d4
 bra.w key_clip_event
key_clip_paste:
 moveq #1,%d4
key_clip_event:
 move.l SCENE_TRANSPORT_MASK,%d0
 btst.l %d4,%d0
 bne.w key_clip_owned
 tst.l HELD
 bmi.w key_stock
key_clip_owned:
 btst.l #0,%d3
 beq.w key_clip_release
 move.l SCENE_TRANSPORT_MASK,%d0
 btst.l %d4,%d0
 bne.w key_taken
 bset.l %d4,%d0
 move.l %d0,SCENE_TRANSPORT_MASK
 jsr macro_pointer
 tst.l %d0
 beq.w key_taken
 movea.l %d0,%a3
 tst.l %d4
 bne.w key_clip_apply
 movea.l %a3,%a0
 lea SCENE_CLIP,%a1
 move.l #256,%d1
key_clip_copy_word:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w key_clip_copy_word
 moveq #1,%d0
 move.l %d0,SCENE_CLIP_VALID
 bra.w key_taken
key_clip_apply:
 tst.l SCENE_CLIP_VALID
 beq.w key_taken
 lea SCENE_CLIP,%a0
 movea.l %a3,%a1
 move.l #256,%d1
 addq.l #1,EDIT_SEQ
key_clip_paste_word:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w key_clip_paste_word
 move.l %a3,%d0
 jsr macro_row_dirty
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,DIRTY
 bra.w key_dirty
key_clip_release:
 move.l SCENE_TRANSPORT_MASK,%d0
 bclr.l %d4,%d0
 move.l %d0,SCENE_TRANSPORT_MASK
 bra.w key_taken
key_play_range:
 cmpi.l #10,%d2
 bne.w key_encoder_range
 tst.l PLAY_CONSUMED
 bne.w key_clear_play
 tst.l HELD
 bmi.w key_stock
key_clear_play:
 btst.l #0,%d3
 beq.w key_clear_play_release
 tst.l PLAY_CONSUMED
 bne.w key_taken
 moveq #1,%d0
 move.l %d0,PLAY_CONSUMED
 jsr macro_pointer
 tst.l %d0
 beq.w key_taken
 movea.l %d0,%a0
 move.l #256,%d1
 moveq #0,%d0
 addq.l #1,EDIT_SEQ
key_clear_scene_word:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w key_clear_scene_word
 move.l #SCENE_MAGIC,%d0
 move.l %d0,-1020(%a0)
 addq.l #1,EDIT_SEQ
 jsr macro_pointer
 jsr macro_row_dirty
 moveq #1,%d0
 move.l %d0,DIRTY
 bra.w key_dirty
key_clear_play_release:
 moveq #0,%d0
 move.l %d0,PLAY_CONSUMED
 bra.w key_taken
key_encoder_range:
 | Encoder pushes must reach the native page dispatch. The grid wrapper
 | below receives the actual focused widget instead of a cached redraw.
 cmpi.l #40,%d2
 blt.w key_scene_range
 cmpi.l #47,%d2
 bgt.w key_scene_range
 bra.w key_stock
key_scene_range:
 cmpi.l #49,%d2
 blt.w key_stock
 cmpi.l #52,%d2
 bgt.w key_stock
 move.l RAM_READY,%d0
 cmpi.l #1,%d0
 bne.w key_taken
 move.l %d2,%d4
 subi.l #49,%d4
 moveq #1,%d5
 lsl.l %d4,%d5
 btst.l #0,%d3
 beq.w key_release
 move.l DOWN,%d0
 and.l %d5,%d0
 bne.w key_taken
 or.l %d5,DOWN
 jsr sync_context
 pea 1:w
 jsr 0x400d399c
 addq.l #4,%sp
 tst.l %d0
 bne.w key_toggle
 tst.l HELD
 bpl.w key_taken
 move.l %d4,HELD
 move.l PATTERN_GLOBAL,%d0
 move.l %d0,HOLD_PATTERN_TOKEN
 jsr macro_pointer
 tst.l %d0
 beq.w key_dirty
 movea.l %d0,%a0
 jsr macro_prepare_scene
 bra.w key_dirty
key_toggle:
 move.l PATTERN,%d0
 bmi.w key_taken
 cmpi.l #127,%d0
 bhi.w key_taken
 lsl.l #8,%d0
 lsl.l #4,%d0
 move.l %d4,%d1
 lsl.l #8,%d1
 lsl.l #2,%d1
 add.l %d1,%d0
 addi.l #TABLE,%d0
 movea.l %d0,%a0
 jsr macro_prepare_scene
 moveq #0,%d0
 move.b (%a0),%d0
 eori.l #1,%d0
 addq.l #1,EDIT_SEQ
 move.b %d0,(%a0)
 move.l #SCENE_MAGIC,%d0
 move.l %d0,4(%a0)
 move.l %a0,%d0
 jsr macro_row_dirty
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,DIRTY
 bra.w key_dirty
key_release:
 not.l %d5
 and.l %d5,DOWN
 cmp.l HELD,%d4
 bne.w key_taken
 moveq #-1,%d0
 move.l %d0,HELD
key_dirty:
 moveq #1,%d0
 move.l %d0,AUDIO_DIRTY
 jsr macro_rebuild_overlay
 moveq #1,%d0
 move.l %d0,UI_DIRTY
key_taken:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5
 lea 40(%sp),%sp
 moveq #1,%d0
 rts
key_stock:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5
 lea 40(%sp),%sp
 moveq #0,%d0
 rts

| Native parameter-page key entry, reached through its normal UI dispatch.
macro_grid_key:
 pea grid_key_original
 bra.w grid_key_common
macro_source_key:
 pea source_key_original
grid_key_common:
 lea -40(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5,(%sp)
 movea.l 48(%sp),%a3
 movea.l 52(%sp),%a2
 move.l 12(%a2),%d2
 move.l 16(%a2),%d3
 tst.l HELD
 bmi.w grid_key_stock
 cmpi.l #40,%d2
 blt.w grid_key_stock
 cmpi.l #47,%d2
 bgt.w grid_key_stock
 btst.l #0,%d3
 beq.w grid_key_taken
 btst.l #3,%d3
 bne.w grid_key_taken
 move.l %d2,%d0
 subi.l #40,%d0
 move.l %d0,-(%sp)
 move.l %a3,-(%sp)
 movea.l (%a3),%a0
 movea.l 0x9c(%a0),%a0
 jsr (%a0)
 addq.l #8,%sp
 tst.l %d0
 beq.w grid_key_taken
 move.l %d0,%d4
 | Resolve the grid's actual provider, not its display/value getter. Some
 | native getter paths return values without entering our scene wrapper.
 pea -1:w
 move.l %d4,-(%sp)
 move.l %a3,-(%sp)
 movea.l (%a3),%a0
 movea.l 0xa4(%a0),%a0
 jsr (%a0)
 lea 12(%sp),%sp
 tst.l %d0
 beq.w grid_key_taken
 movea.l %d0,%a0
 move.l (%a0),%d0
 cmpi.l #0x4017ee58,%d0
 bne.w grid_key_taken
 move.l %d4,-(%sp)
 jsr 0x40078d80
 addq.l #4,%sp
 tst.l %d0
 bmi.w grid_key_taken
 cmpi.l #52,%d0
 bhi.w grid_key_taken
 move.l %d0,%d4
 move.l TRACK,%d0
 cmpi.l #7,%d0
 bhi.w grid_key_taken
 moveq #53,%d1
 muls.l %d1,%d0
 add.l %d0,%d4
 jsr macro_pointer
 tst.l %d0
 beq.w grid_key_taken
 movea.l %d0,%a3
 move.l 4(%a3),%d0
 cmpi.l #SCENE_MAGIC,%d0
 bne.w grid_key_taken
 move.l %d4,%d0
 lsr.l #3,%d0
 lea 8(%a3),%a0
 adda.l %d0,%a0
 moveq #7,%d1
 and.l %d4,%d1
 addq.l #1,EDIT_SEQ
 bclr.b %d1,(%a0)
 lea 68(%a3),%a0
 moveq #0,%d0
 move.w %d0,(0,%a0,%d4*2)
 move.l %a3,%d0
 jsr macro_row_dirty
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,DIRTY
 jsr macro_rebuild_overlay
 moveq #1,%d0
 move.l %d0,UI_DIRTY
grid_key_taken:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5
 lea 44(%sp),%sp
 moveq #1,%d0
 rts
grid_key_stock:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5
 lea 40(%sp),%sp
 rts

grid_key_original:
 | Displaced LINK A6,-80 and MOVEM D2-D7/A2-A5.
 lea -4(%sp),%sp
 move.l %a6,(%sp)
 movea.l %sp,%a6
 lea -80(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5,(%sp)
 jmp 0x4003307e
source_key_original:
 | Displaced LINK A6,-52 and MOVEM D2-D7/A2-A4.
 lea -4(%sp),%sp
 move.l %a6,(%sp)
 movea.l %sp,%a6
 lea -52(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4,(%sp)
 jmp 0x4003b27a

macro_encoder:
 tst.l HELD
 bpl.w encoder_held
 moveq #0,%d0
 rts
encoder_held:
 lea -8(%sp),%sp
 movem.l %d2/%a2,(%sp)
 jsr sync_context
 movea.l 16(%sp),%a2
 tst.l HELD
 bmi.w encoder_call
 move.l 12(%a2),%d0
 cmpi.l #9,%d0
 beq.w encoder_done
encoder_call:
 addq.l #1,ENC_DEPTH
 addq.l #1,UI_DEPTH
 move.l %a2,-(%sp)
 move.l 16(%sp),-(%sp)
 jsr 0x40008550
 addq.l #8,%sp
 subq.l #1,UI_DEPTH
 subq.l #1,ENC_DEPTH
encoder_done:
 jsr macro_rebuild_overlay
 movem.l (%sp),%d2/%a2
 lea 8(%sp),%sp
 moveq #1,%d0
 rts

macro_draw:
 | Native drawing skips clean frames. Keep the last drawn parameter grid
 | until a real redraw replaces the page; otherwise push clearing loses it.
 movea.l 4(%sp),%a0
 tst.b 0x20(%a0)
 beq.w draw_keep_widget
 moveq #0,%d0
 move.l %d0,ACTIVE_WIDGET
draw_keep_widget:
 addq.l #1,UI_DEPTH
 move.l 8(%sp),-(%sp)
 move.l 8(%sp),-(%sp)
 jsr scene_draw_original
 addq.l #8,%sp
 subq.l #1,UI_DEPTH
 rts

| The parameter grid owns the encoder -> parameter mapping. Retain only the
| grid drawn by the current UI frame; menus without a grid leave this zero.
macro_grid:
 move.l 4(%sp),%d0
 move.l %d0,ACTIVE_WIDGET
 lea -0x48(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5/%a6,(%sp)
 jmp 0x4003180a

| Reuse the native parameter box renderer's inversion output. A held scene
| owns lock display, even when disabled. All other widgets use stock behavior.
macro_display:
 lea -16(%sp),%sp
 movem.l %d2/%d3/%a2/%a3,(%sp)
 tst.l HELD
 bmi.w display_stock
 movea.l 20(%sp),%a2
 movea.l 28(%sp),%a3
 moveq #-1,%d0
 move.l %d0,QUERY_LOCK
 pea -1:w
 move.l 28(%sp),-(%sp)
 move.l %a2,-(%sp)
 movea.l (%a2),%a0
 movea.l 0x54(%a0),%a0
 jsr (%a0)
 lea 12(%sp),%sp
 move.l %d0,%d2
 move.l QUERY_LOCK,%d0
 bmi.w display_stock
 tst.l %a3
 beq.w display_done
 move.b %d0,(%a3)
display_done:
 move.l %d2,%d0
 movem.l (%sp),%d2/%d3/%a2/%a3
 lea 16(%sp),%sp
 rts
display_stock:
 movem.l (%sp),%d2/%d3/%a2/%a3
 lea 16(%sp),%sp
 jmp display_original
display_original:
 lea -0x28(%sp),%sp
 movem.l %d2/%a2/%a3,(%sp)
 jmp 0x40031724

| Setter wrapper owns an edit before any stored sound or outgoing MIDI
| notification changes. Validity/range checks use the original firmware.
macro_set:
 lea -40(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5,(%sp)
 tst.l ENC_DEPTH
 beq.w set_stock
 jsr macro_pointer
 tst.l %d0
 beq.w set_stock
 movea.l %d0,%a3
 movea.l 44(%sp),%a2
 move.l 48(%sp),%d2
 move.l (%a2),%d0
 cmpi.l #0x4017ee58,%d0
 bne.w set_invalid
set_domain:
 move.l 56(%sp),%d4
set_audio_domain:
 cmpi.l #7,%d4
 bhi.w set_invalid
set_map:
 move.l 48(%sp),%d2
 move.l 52(%sp),%d3
 move.l %d2,-(%sp)
 jsr 0x40078d80
 addq.l #4,%sp
 move.l %d0,%d5
 bmi.w set_invalid
 cmpi.l #52,%d5
 bhi.w set_invalid
 lea -8(%sp),%sp
 lea (%sp),%a0
 move.l %d2,-(%sp)
 jsr 0x40078f0c
 addq.l #4,%sp
 cmp.l (%sp),%d3
 bge.w set_min_ok
 move.l (%sp),%d3
set_min_ok:
 cmp.l 4(%sp),%d3
 ble.w set_max_ok
 move.l 4(%sp),%d3
set_max_ok:
 addq.l #8,%sp
 movea.l (%a2),%a0
 movea.l 0x24(%a0),%a0
 move.l %d3,-(%sp)
 move.l %d2,-(%sp)
 move.l %a2,-(%sp)
 jsr (%a0)
 lea 12(%sp),%sp
 tst.b %d0
 beq.w set_invalid
 moveq #53,%d0
 muls.l %d0,%d4
 add.l %d5,%d4
 movea.l %a3,%a0
 jsr macro_prepare_scene
 addq.l #1,EDIT_SEQ
 lea 68(%a3),%a0
 move.w %d3,(0,%a0,%d4*2)
 move.l #SCENE_MAGIC,%d0
 move.l %d0,4(%a3)
 move.l %d4,%d0
 lsr.l #3,%d0
 lea 8(%a3),%a0
 adda.l %d0,%a0
 moveq #7,%d1
 and.l %d4,%d1
 bset.b %d1,(%a0)
 move.l %a3,%d0
 jsr macro_row_dirty
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,DIRTY
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
 move.l %d3,%d0
 ext.l %d0
 bra.w set_done
set_invalid:
 movea.l (%a2),%a0
 movea.l 0x28(%a0),%a0
 move.l %d2,-(%sp)
 move.l %a2,-(%sp)
 jsr (%a0)
 addq.l #8,%sp
set_done:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5
 lea 40(%sp),%sp
 rts
set_stock:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3/%a4/%a5
 lea 40(%sp),%sp
 jmp set_original

| UI compiles an immutable sparse overlay only when a scene changes. The
| audio IRQ reads a published buffer and touches only actually locked fields.
| Two 2 KiB buffers fit below the native-header scratch; publish is one long.
macro_rebuild_overlay:
 tst.l AUDIO_DIRTY
 beq.w overlay_clean
 lea -40(%sp),%sp
 movem.l %d0/%d1/%d2/%d3/%d4/%d5/%a0/%a1/%a2/%a3,(%sp)
 moveq #0,%d0
 move.l %d0,AUDIO_DIRTY
 jsr macro_pointer
 tst.l %d0
 beq.w overlay_off
 movea.l %d0,%a3
 move.l 4(%a3),%d0
 cmpi.l #SCENE_MAGIC,%d0
 bne.w overlay_off
 moveq #0,%d0
 move.b (%a3),%d0
 andi.l #1,%d0
 beq.w overlay_off
 lea AUDIO_A,%a2
 move.l AUDIO_PTR,%d0
 cmpi.l #AUDIO_A,%d0
 bne.w overlay_buffer
 lea AUDIO_B,%a2
overlay_buffer:
 move.l PATTERN_GLOBAL,%d0
 move.l %d0,4(%a2)
 move.l PATTERN,%d0
 move.l %d0,8(%a2)
 move.l %a3,12(%a2)
 lea 8(%a3),%a0
 lea 68(%a3),%a1
 lea 16(%a2),%a3
 moveq #0,%d2
 moveq #18,%d4
 moveq #60,%d5
overlay_byte:
 moveq #0,%d3
 move.b (%a0)+,%d3
 beq.w overlay_skip
 moveq #8,%d1
 cmpi.l #1,%d5
 bne.w overlay_bit
 moveq #5,%d1
overlay_bit:
 btst.l #0,%d3
 beq.w overlay_next_bit
 move.w %d4,(%a3)+
 move.w (%a1),(%a3)+
 addq.l #1,%d2
overlay_next_bit:
 addq.l #2,%a1
 addq.l #2,%d4
 lsr.l #1,%d3
 subq.l #1,%d1
 bne.w overlay_bit
 bra.w overlay_next_byte
overlay_skip:
 lea 16(%a1),%a1
 addi.l #16,%d4
overlay_next_byte:
 subq.l #1,%d5
 bne.w overlay_byte
 tst.l %d2
 beq.w overlay_off
 jsr macro_pointer
 cmp.l 12(%a2),%d0
 bne.w overlay_off
 move.l %d2,(%a2)
 move.l %a2,AUDIO_PTR
 bra.w overlay_done
overlay_off:
 moveq #0,%d0
 move.l %d0,AUDIO_PTR
overlay_done:
 movem.l (%sp),%d0/%d1/%d2/%d3/%d4/%d5/%a0/%a1/%a2/%a3
 lea 40(%sp),%sp
overlay_clean:
 rts

 | Scene targets enter the native smoother's INPUT. Restore the original
| source after the call, leaving its native sequencer/base values intact.
| Only the audio IRQ owns AUDIO_RESTORE and the smoothing state.
macro_render:
 lea -24(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a3/%a4,(%sp)
 movea.l 28(%sp),%a3
 suba.l %a2,%a2
 moveq #0,%d3
 tst.l HELD
 bmi.w render_native
 move.l AUDIO_PTR,%d0
 beq.w render_native
 movea.l %d0,%a2
 move.l PATTERN_GLOBAL,%d0
 cmp.l 4(%a2),%d0
 bne.w render_no_overlay
 movea.l %d0,%a0
 adda.l #0x1ec64,%a0
 move.l (%a0),%d0
 cmp.l 8(%a2),%d0
 bne.w render_no_overlay
 move.l (%a2),%d3
 move.l %d3,%d4
 lea 16(%a2),%a2
 lea AUDIO_RESTORE,%a4
 movea.l %a2,%a0
render_input:
 move.l (%a0)+,%d0
 move.l %d0,%d1
 swap %d0
 andi.l #0xffff,%d0
 move.w (0,%a3,%d0*1),(%a4)+
 move.w %d1,(0,%a3,%d0*1)
 subq.l #1,%d4
 bne.w render_input
 bra.w render_native
render_no_overlay:
 moveq #0,%d3
render_native:
 | Optional Slide Trigs callback after overlay, including release (count zero).
 | Missing weak records point at Elekloader's zero-filled core_zero.
 move.l slide_overlay_v1,%d0
 beq.s render_smooth
 movea.l %d0,%a0
 move.l %d3,-(%sp)
 move.l %a2,-(%sp)
 jsr (%a0)
 addq.l #8,%sp
render_smooth:
 move.l %a3,-(%sp)
 jsr 0x40074b9e
 addq.l #4,%sp
 move.l %d0,%d2
 tst.l %d3
 beq.w render_done
 lea AUDIO_RESTORE,%a4
render_restore:
 move.l (%a2)+,%d0
 swap %d0
 andi.l #0xffff,%d0
 move.w (%a4)+,(0,%a3,%d0*1)
 subq.l #1,%d3
 bne.w render_restore
render_done:
 move.l %d2,%d0
 movem.l (%sp),%d2/%d3/%d4/%a2/%a3/%a4
 lea 24(%sp),%sp
 rts

macro_frame:
 lea -24(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a3/%a4,(%sp)
 tst.b LED_INIT
 beq.w frame_done
 move.l PATTERN,%d0
 bmi.w frame_done
 cmpi.l #127,%d0
 bhi.w frame_done
 lsl.l #8,%d0
 lsl.l #4,%d0
 addi.l #TABLE,%d0
 movea.l %d0,%a2
 moveq #0,%d2
 lea LED_CACHE,%a3
 lea LED_PACKET,%a4
frame_macro:
 moveq #0,%d3
 moveq #0,%d0
 move.b (%a2),%d0
 andi.l #1,%d0
 beq.w frame_colour
 moveq #9,%d3
frame_colour:
 cmp.b (0,%a3,%d2*1),%d3
 beq.w frame_next
 move.b %d3,(0,%a3,%d2*1)
 move.l %d2,%d0
 addi.l #46,%d0
 move.b %d0,1(%a4)
 move.b %d0,4(%a4)
 move.b %d0,7(%a4)
 move.b %d0,10(%a4)
 move.b %d3,2(%a4)
 move.b %d3,5(%a4)
 move.b %d3,8(%a4)
 move.b %d3,11(%a4)
 move.l %a4,-(%sp)
 pea 12:w
 jsr 0x400024c0
 addq.l #8,%sp
 | Explicitly select slot zero, preserving the neighbouring physical LEDs.
 | In particular, the stock DT never emits the DN T3/T4 selector group.
 move.l %d2,%d0
 addi.l #46,%d0
 move.l %d0,%d1
 andi.l #3,%d1
 lsl.l #1,%d1
 moveq #3,%d4
 lsl.l %d1,%d4
 not.l %d4
 lsr.l #2,%d0
 lea SELECTOR_STATE,%a0
 moveq #0,%d1
 move.b (0,%a0,%d0*1),%d1
 and.l %d4,%d1
 move.b %d1,(0,%a0,%d0*1)
 lea LED_SELECTOR_PACKET,%a1
 addi.l #0x20,%d0
 move.b %d0,(%a1)
 move.b %d1,1(%a1)
 move.l %a1,-(%sp)
 pea 2:w
 jsr 0x400024c0
 addq.l #8,%sp
frame_next:
 lea 1024(%a2),%a2
 addq.l #1,%d2
 cmpi.l #4,%d2
 bne.w frame_macro
frame_done:
 movem.l (%sp),%d2/%d3/%d4/%a2/%a3/%a4
 lea 24(%sp),%sp
 jmp OLD_FRAME

| This source is extended with generated UI getters and verified displaced
| stock instructions by macro_runtime.py.

| Keep zero-filled macro RAM out of the packed OS stream. Expanding that data
| in-place at startup would otherwise overtake the unread firmware stream.
macro_startup_clear:
 lea -16(%sp),%sp
 movem.l %d0/%d1/%a0/%a1,(%sp)
 lea TABLE,%a0
 move.l #0xcc000,%d1
 moveq #0,%d0
startup_clear_word:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w startup_clear_word
 lea AUDIO_A,%a0
 move.l #0x1f00,%d1
startup_clear_aux:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w startup_clear_aux
 lea TABLE,%a0
 move.l #512,%d1
 jsr macro_enable_empty_scenes
 move.l #GUARD_MAGIC,%d0
 move.l %d0,GUARD_LOW
 move.l %d0,GUARD_HIGH
 moveq #1,%d0
 move.l %d0,RAM_READY
 movem.l (%sp),%d0/%d1/%a0/%a1
 lea 16(%sp),%sp
 rts

| Stock startup zeros static RAM on both sides of the reserved buddy extent.
| Retain the stock clobber contract (A0/D1); preserve D4-D7 and the stack.
macro_bss_clear:
 jsr scene_init
 lea -16(%sp),%sp
 movem.l %d4/%d5/%d6/%d7,(%sp)
 moveq #0,%d4
 moveq #0,%d5
 moveq #0,%d6
 moveq #0,%d7
 lea 0x40253000,%a0
bss_low:
 movem.l %d4/%d5/%d6/%d7,(%a0)
 lea 16(%a0),%a0
 cmpa.l #RESERVE_START,%a0
 bne.w bss_low
 lea RESERVE_END,%a0
bss_high:
 movem.l %d4/%d5/%d6/%d7,(%a0)
 lea 16(%a0),%a0
 cmpa.l #0x439d1000,%a0
 bne.w bss_high
 moveq #0,%d1
 movem.l (%sp),%d4/%d5/%d6/%d7
 lea 16(%sp),%sp
 rts

| Bounded diagnostic ring: sequence, kind, value, project identity. Preserve
| all inputs. Mask IRQs only for the four stores and cursor publication.
macro_diag:
 lea -24(%sp),%sp
 movem.l %d0/%d1/%d2/%d3/%a0/%a1,(%sp)
 move.w %sr,%d3
 move.w #0x2700,%sr
 move.l DIAG_SEQ,%d2
 move.l %d2,%d0
 andi.l #255,%d0
 lsl.l #4,%d0
 lea DIAG_RING,%a0
 adda.l %d0,%a0
 move.l %d2,(%a0)+
 move.l (%sp),(%a0)+
 move.l %d1,(%a0)+
 move.l PROJECT_ID,(%a0)
 addq.l #1,%d2
 move.l %d2,DIAG_SEQ
 move.w %d3,%sr
 movem.l (%sp),%d0/%d1/%d2/%d3/%a0/%a1
 lea 24(%sp),%sp
 rts

| D0=live scene/row address. Record edits per pattern so an explicit successful
| checkpoint read can fill unknown rows without replacing locally edited rows.
| Preserve every input, including D0 and the working address registers.
macro_row_dirty:
 lea -12(%sp),%sp
 movem.l %d0/%d1/%a0,(%sp)
 subi.l #TABLE,%d0
 cmpi.l #0x80000,%d0
 bcc.w row_dirty_done
 lsr.l #8,%d0
 lsr.l #4,%d0
 move.l %d0,%d1
 lsr.l #3,%d0
 lea ROW_DIRTY_MAP,%a0
 adda.l %d0,%a0
 andi.l #7,%d1
 bset.b %d1,(%a0)
row_dirty_done:
 movem.l (%sp),%d0/%d1/%a0
 lea 12(%sp),%sp
 rts

macro_get_sound:
 tst.l UI_DEPTH
 beq.w macro_get_sound_stock
 lea -16(%sp),%sp
 movem.l %d2/%d3/%a2/%a3,(%sp)
 jsr macro_pointer
 tst.l %d0
 beq.w macro_get_sound_fallback
 movea.l %d0,%a3
 move.l 24(%sp),-(%sp)
 jsr 0x40078d80
 addq.l #4,%sp
 tst.l %d0
 bmi.w macro_get_sound_fallback
 cmpi.l #52,%d0
 bhi.w macro_get_sound_fallback
 move.l %d0,%d2
 move.l TRACK,%d0
 cmpi.l #7,%d0
 bhi.w macro_get_sound_fallback
 cmpi.l #8,%d0
 bhi.w macro_get_sound_fallback
 moveq #53,%d1
 muls.l %d1,%d0
 add.l %d0,%d2
 moveq #0,%d0
 move.l %d0,QUERY_LOCK
 tst.l CLEAR_DEPTH
 bne.w macro_get_sound_clear
 move.l 4(%a3),%d0
 cmpi.l #SCENE_MAGIC,%d0
 bne.w macro_get_sound_fallback
 move.l %d2,%d0
 lsr.l #3,%d0
 lea 8(%a3),%a0
 adda.l %d0,%a0
 moveq #7,%d1
 and.l %d2,%d1
 moveq #0,%d0
 move.b (%a0),%d0
 btst.l %d1,%d0
 beq.w macro_get_sound_fallback
 moveq #1,%d0
 move.l %d0,QUERY_LOCK
 lea 68(%a3),%a0
 move.w (0,%a0,%d2*2),%d0
 ext.l %d0
 movem.l (%sp),%d2/%d3/%a2/%a3
 lea 16(%sp),%sp
 rts
macro_get_sound_clear:
 move.l %d2,%d0
 lsr.l #3,%d0
 lea 8(%a3),%a0
 adda.l %d0,%a0
 moveq #7,%d1
 and.l %d2,%d1
 addq.l #1,EDIT_SEQ
 bclr.b %d1,(%a0)
 lea 68(%a3),%a0
 moveq #0,%d0
 move.w %d0,(0,%a0,%d2*2)
 move.l %a3,%d0
 jsr macro_row_dirty
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,DIRTY
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
 bra.w macro_get_sound_fallback
macro_get_sound_fallback:
 movem.l (%sp),%d2/%d3/%a2/%a3
 lea 16(%sp),%sp
macro_get_sound_stock:
 jmp 0x4000fa80

set_original:
 lea -0x2c(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3,(%sp)
 jmp 0x4000fefe

| Fixed project-slot extension. Native payload occupies chunks 0..110.
| Chunk 111: versioned commit header. Chunks 112..127: 512 KiB macros.
| Native COKI header binds this extension to the exact native save image.

macro_checksum:
 lea TABLE,%a0
 bra.w checksum_start
macro_checksum_buffer:
 movea.l %a4,%a0
checksum_start:
 move.l #0x20000,%d1
 move.l #0x811c9dc5,%d0
checksum_word:
 move.l (%a0)+,%d2
 eor.l %d2,%d0
 move.l #0x01000193,%d2
 mulu.l %d2,%d0
 subq.l #1,%d1
 bne.w checksum_word
 rts

macro_clear_table:
 movea.l %a4,%a0
 move.l #0x20000,%d1
 moveq #0,%d0
clear_table_word:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w clear_table_word
 rts

macro_default_table:
 jsr macro_clear_table
 movea.l %a4,%a0
 move.l #512,%d1
 bra.w macro_enable_empty_scenes

| A0=cleared scene array, D1=scene count. No locks or edit marker are added.
| Clobbers D0/D1/A0; saved scene states are restored by the load path.
macro_enable_empty_scenes:
 move.l #0x01000000,%d0
enable_empty_scene:
 move.l %d0,(%a0)
 lea 1024(%a0),%a0
 subq.l #1,%d1
 bne.w enable_empty_scene
 rts

| A4=validated table. Marker-free records contain no targets; make them
| enabled by default, including empty rows omitted by sparse storage.
| Preserve the checksum/header pointers and all caller registers.
macro_default_unedited_scenes:
 lea -12(%sp),%sp
 movem.l %d0/%d1/%a0,(%sp)
 movea.l %a4,%a0
 move.l #512,%d1
default_unedited_scene:
 move.l 4(%a0),%d0
 bne.w default_unedited_next
 moveq #1,%d0
 move.b %d0,(%a0)
default_unedited_next:
 lea 1024(%a0),%a0
 subq.l #1,%d1
 bne.w default_unedited_scene
 movem.l (%sp),%d0/%d1/%a0
 lea 12(%sp),%sp
 rts

macro_project_slot:
 cmpi.l #128,%d0
 bhi.w project_slot_bad
 beq.w project_slot_temporary
 lsl.l #8,%d0
 lsl.l #5,%d0
 addi.l #0x80000,%d0
 rts
project_slot_temporary:
 move.l #0x7e000,%d0
 rts
project_slot_bad:
 moveq #0,%d0
 rts

| D0=physical slot base, D1=1 for polling shutdown writer, else RTOS writer.
macro_store:
 lea -36(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3/%a4,(%sp)
 lea TABLE,%a4
 bra.w store_common
macro_store_buffer:
 lea -36(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3/%a4,(%sp)
 movea.l %d2,%a4
store_common:
 move.l %d0,%d3
 move.l %d1,%d4
 tst.l %d4
 bne.w store_guard_ready
 lea 28(%sp),%a0
 jsr macro_io_lock
store_guard_ready:
 | Snapshot live edits before performing normal I/O. An odd/changing edit
 | sequence rejects the store before any chunk is written. No long IRQ mask.
 tst.l %d4
 bne.w store_snapshot_ready
 move.l %a4,%d0
 cmpi.l #TABLE,%d0
 bne.w store_snapshot_ready
 move.l EDIT_SEQ,%d5
 btst.l #0,%d5
 bne.w store_error
 movea.l %a4,%a0
 lea STAGING,%a1
 move.l #0x20000,%d1
store_snapshot_word:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w store_snapshot_word
 cmp.l EDIT_SEQ,%d5
 bne.w store_error
 lea STAGING,%a4
store_snapshot_ready:
 lea HEADER,%a2
 tst.l %d4
 beq.w store_header_selected
 lea SHUT_HEADER,%a2
store_header_selected:
 movea.l %a2,%a0
 move.l #8192,%d1
 moveq #0,%d0
store_clear_header:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w store_clear_header
 tst.l %d4
 bne.w store_poll_header
 pea NATIVE_HEADER
 pea 512:w
 move.l %d3,-(%sp)
 jsr 0x400e2c14
 lea 12(%sp),%sp
 move.l %d0,%d1
 moveq #6,%d0
 jsr macro_diag
 move.l %d1,%d0
 tst.l %d0
 bne.w store_error
 lea NATIVE_HEADER,%a0
 bra.w store_copy_header
store_poll_header:
 lea 0x406490e8,%a0
store_copy_header:
 lea 0x100(%a2),%a1
 moveq #68,%d1
store_copy_word:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w store_copy_word
 moveq #0,%d0
 move.l %d0,24(%a2)
 move.l %d0,28(%a2)
 jsr macro_checksum_buffer
 move.l %d0,12(%a2)
 not.l %d0
 move.l %d0,16(%a2)
 move.l #0x584d4143,%d0
 move.l %d0,(%a2)
 moveq #4,%d0
 move.l %d0,4(%a2)
 move.l #0x80000,%d0
 move.l %d0,8(%a2)
 move.l PROJECT_ID,%d0
 move.l %d0,20(%a2)
 lea PACK,%a3
 tst.l %d4
 beq.w store_pack_selected
 lea SHUT_PACK,%a3
store_pack_selected:
 jsr macro_pack
 move.l %d3,%d5
 addi.l #0x1c00,%d5
 move.l 52(%a2),%d2
 beq.w store_commit
store_chunk:
 move.l %a3,-(%sp)
 tst.l %d4
 bne.w store_poll_chunk
 pea 0x8000
 move.l %d5,-(%sp)
 jsr 0x400e2dfa
 lea 12(%sp),%sp
 move.l %d0,%d1
 moveq #7,%d0
 jsr macro_diag
 move.l %d1,%d0
 tst.l %d0
 bne.w store_error
 bra.w store_chunk_next
store_poll_chunk:
 move.l %d5,-(%sp)
 jsr 0x4008d5a0
 addq.l #8,%sp
store_chunk_next:
 adda.l #0x8000,%a3
 addi.l #64,%d5
 subq.l #1,%d2
 bne.w store_chunk
store_commit:
 | Commit the header only after the complete table has reached storage.
 move.l %a2,-(%sp)
 addi.l #0x1bc0,%d3
 tst.l %d4
 bne.w store_poll_commit
 pea 0x8000
 move.l %d3,-(%sp)
 jsr 0x400e2dfa
 lea 12(%sp),%sp
 move.l %d0,%d1
 moveq #7,%d0
 jsr macro_diag
 move.l %d1,%d0
 tst.l %d0
 bne.w store_error
 bra.w store_success
store_poll_commit:
 move.l %d3,-(%sp)
 jsr 0x4008d5a0
 addq.l #8,%sp
store_success:
 moveq #0,%d0
 move.l %d0,ERROR
 bra.w store_done
store_error:
 moveq #1,%d0
 move.l %d0,ERROR
store_done:
 move.l %d0,%d1
 moveq #5,%d0
 jsr macro_diag
 move.l %d1,%d0
 move.l %d0,%d2
 tst.l %d4
 bne.w store_guard_released
 pea 28(%sp)
 jsr 0x4013880e
 addq.l #4,%sp
store_guard_released:
 move.l %d2,%d0
 movem.l (%sp),%d2/%d3/%d4/%d5/%a2/%a3/%a4
 lea 36(%sp),%sp
 rts

 | All reads validate in STAGING. Publish only a complete valid image.
| LOAD_STATUS: 1 valid/published, 2 absent/foreign, 3 read/corruption failure.
macro_load:
 lea -36(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3/%a4,(%sp)
 move.l #TABLE,%d5
 bra.w load_setup
macro_load_buffer:
 lea -36(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3/%a4,(%sp)
 move.l %d2,%d5
load_setup:
 move.l %d0,%d3
 move.l 36(%sp),%d1
 moveq #3,%d0
 jsr macro_diag
 lea STAGING,%a4
load_common:
 lea 28(%sp),%a0
 jsr macro_io_lock
 moveq #3,%d0
 move.l %d0,LOAD_STATUS
 moveq #1,%d0
 move.l %d0,LOAD_REASON
 jsr macro_clear_table
 pea HEADER
 pea 0x8000
 move.l %d3,%d0
 addi.l #0x1bc0,%d0
 move.l %d0,-(%sp)
 jsr 0x400e2c14
 lea 12(%sp),%sp
 move.l %d0,%d1
 moveq #6,%d0
 jsr macro_diag
 move.l %d1,%d0
 tst.l %d0
 bne.w load_error
 lea HEADER,%a2
 move.l (%a2),%d0
 cmpi.l #0x584d4143,%d0
 bne.w load_magic_absent
 move.l 4(%a2),%d0
 cmpi.l #4,%d0
 beq.w load_schema_ok
 cmpi.l #3,%d0
 bne.w load_schema_absent
load_schema_ok:
 moveq #6,%d0
 move.l %d0,LOAD_REASON
 move.l 8(%a2),%d0
 cmpi.l #0x80000,%d0
 bne.w load_empty
 move.l 12(%a2),%d0
 not.l %d0
 cmp.l 16(%a2),%d0
 bne.w load_error
 move.l 20(%a2),%d0
 cmp.l PROJECT_ID,%d0
 beq.w load_native_bound
 | A known Save As UUID edge may leave the temporary checkpoint under its
 | predecessor. Only partial operations on that same temporary slot accept it.
 cmpi.l #SAVED_TABLE,%d5
 bne.w load_owner_absent
 cmpi.l #0x7e000,%d3
 bne.w load_owner_absent
 cmp.l PREVIOUS_ID,%d0
 bne.w load_owner_absent
load_native_bound:
 moveq #6,%d0
 move.l %d0,LOAD_REASON
 addi.l #0x1c00,%d3
 lea PACK,%a3
 move.l 52(%a2),%d4
 cmpi.l #16,%d4
 bhi.w load_error
 tst.l %d4
 beq.w load_unpack
load_chunk:
 move.l %a3,-(%sp)
 pea 0x8000
 move.l %d3,-(%sp)
 jsr 0x400e2c14
 lea 12(%sp),%sp
 move.l %d0,%d1
 moveq #6,%d0
 jsr macro_diag
 move.l %d1,%d0
 tst.l %d0
 bne.w load_error
 adda.l #0x8000,%a3
 addi.l #64,%d3
 subq.l #1,%d4
 bne.w load_chunk
load_unpack:
 jsr macro_unpack_rows
 tst.l %d0
 bne.w load_error
 jsr macro_validate_table
 tst.l %d0
 bne.w load_error
 moveq #7,%d0
 move.l %d0,LOAD_REASON
 jsr macro_checksum_buffer
 cmp.l 12(%a2),%d0
 bne.w load_error
 | Validate the stored bytes and checksum first, then apply defaults to
 | untouched empty records. Explicit toggles/clears carry SCENE_MAGIC.
 jsr macro_default_unedited_scenes
 | Publication is explicit here, after all structural/checksum checks.
 cmpi.l #TABLE,%d5
 bne.w load_publish_ready
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #0,%d0
 move.l %d0,AUDIO_PTR
load_publish_ready:
 addq.l #1,EDIT_SEQ
 movea.l %a4,%a0
 movea.l %d5,%a1
 move.l #0x20000,%d1
load_publish:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w load_publish
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,LOAD_STATUS
 cmpi.l #TABLE,%d5
 bne.w load_success
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #0,%d0
 move.l %d0,DIRTY
 lea ROW_DIRTY_MAP,%a0
 move.l %d0,(%a0)+
 move.l %d0,(%a0)+
 move.l %d0,(%a0)+
 move.l %d0,(%a0)
 moveq #1,%d0
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
load_success:
 moveq #0,%d0
 move.l %d0,LOAD_REASON
 move.l %d0,ERROR
 bra.w load_done
load_magic_absent:
 moveq #3,%d0
 bra.w load_absent_reason
load_schema_absent:
 moveq #4,%d0
 bra.w load_absent_reason
load_owner_absent:
 moveq #5,%d0
load_absent_reason:
 move.l %d0,LOAD_REASON
load_empty:
 moveq #2,%d0
 move.l %d0,LOAD_STATUS
 moveq #0,%d0
 move.l %d0,ERROR
 bra.w load_done
load_error:
 moveq #1,%d0
 move.l %d0,ERROR
load_done:
 moveq #9,%d0
 move.l LOAD_REASON,%d1
 jsr macro_diag
 moveq #2,%d0
 move.l LOAD_STATUS,%d1
 jsr macro_diag
 pea 28(%sp)
 jsr 0x4013880e
 addq.l #4,%sp
 movem.l (%sp),%d2/%d3/%d4/%d5/%a2/%a3/%a4
 lea 36(%sp),%sp
 rts

| A saved bitmap is meaningful only in a record explicitly created by an
| encoder edit. Reject semantically invalid images even with a matching CRC.
| A4 is the destination table; D0=0 valid, 1 invalid.
macro_validate_table:
 lea -16(%sp),%sp
 movem.l %d2/%d3/%a2/%a3,(%sp)
 movea.l %a4,%a2
 move.l #512,%d3
validate_scene:
 move.l (%a2),%d0
 beq.w validate_marker
 cmpi.l #0x01000000,%d0
 bne.w validate_bad
validate_marker:
 move.l 4(%a2),%d0
 beq.w validate_empty
 cmpi.l #SCENE_MAGIC,%d0
 bne.w validate_bad
 moveq #0,%d0
 move.b 67(%a2),%d0
 andi.l #0xe0,%d0
 bne.w validate_bad
 tst.w 1022(%a2)
 bne.w validate_bad
 bra.w validate_next
validate_empty:
 lea 8(%a2),%a0
 move.l #254,%d1
 moveq #0,%d0
validate_empty_word:
 or.l (%a0)+,%d0
 subq.l #1,%d1
 bne.w validate_empty_word
 tst.l %d0
 bne.w validate_bad
validate_next:
 lea 1024(%a2),%a2
 subq.l #1,%d3
 bne.w validate_scene
 moveq #0,%d0
 bra.w validate_done
validate_bad:
 moveq #1,%d0
validate_done:
 movem.l (%sp),%d2/%d3/%a2/%a3
 lea 16(%sp),%sp
 rts

| Called from UI tick, outside the OLED/UART mutex and outside audio IRQs.
macro_storage_tick:
 lea -20(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a4,(%sp)
 move.l GUARD_LOW,%d0
 cmpi.l #GUARD_MAGIC,%d0
 bne.w storage_guard_failed
 move.l GUARD_HIGH,%d0
 cmpi.l #GUARD_MAGIC,%d0
 bne.w storage_guard_failed
 movea.l PROJECT_GLOBAL,%a2
 tst.l %a2
 beq.w storage_tick_done
 movea.l 16(%a2),%a2
 tst.l %a2
 beq.w storage_tick_done
 move.l 8(%a2),%d2
 tst.l INITIALIZED
 beq.w storage_tick_load
 move.l %a2,%d0
 cmp.l PENDING_OWNER,%d0
 beq.w storage_tick_load
 cmp.l PROJECT_ID,%d2
 beq.w storage_tick_done
 | A native Save As can regenerate the project UUID without loading a
 | different project. Keep its macros; real loads carry PENDING_OWNER.
 move.l PROJECT_ID,%d0
 move.l %d0,PREVIOUS_ID
 move.l %d2,PROJECT_ID
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #1,%d0
 move.l %d0,UI_DIRTY
 bra.w storage_tick_done
storage_tick_load:
 move.l #128,%d3
 move.l %a2,%d0
 cmp.l PENDING_OWNER,%d0
 bne.w storage_tick_choose_slot
 move.l PENDING_SLOT,%d3
storage_tick_choose_slot:
 moveq #-1,%d0
 move.l %d0,PREVIOUS_ID
 move.l %d2,PROJECT_ID
 moveq #0,%d0
 move.l %d0,PENDING_OWNER
 move.l %d3,%d0
 cmpi.l #128,%d0
 bls.w storage_tick_slot
 move.l #128,%d0
storage_tick_slot:
 jsr macro_project_slot
 tst.l INITIALIZED
 bne.w storage_tick_normal
 move.l 0x402027f8,%d1
 cmpi.l #1,%d1
 bhi.w storage_tick_normal
 lsl.l #8,%d1
 lsl.l #5,%d1
 move.l #0x7a000,%d0
 add.l %d1,%d0
storage_tick_normal:
 move.l BOOT_RESTORED,%d4
 moveq #0,%d1
 move.l %d1,INITIALIZED
 jsr macro_load
 move.l LOAD_STATUS,%d0
 cmpi.l #3,%d0
 beq.w storage_tick_failed
 cmpi.l #2,%d0
 bne.w storage_tick_ready
 lea TABLE,%a4
 jsr macro_default_table
 moveq #0,%d0
 move.l %d0,DIRTY
 moveq #1,%d0
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
storage_tick_ready:
 moveq #1,%d0
 move.l %d0,INITIALIZED
 move.l %d0,RAM_READY
 move.l %d0,BOOT_RESTORED
 bra.w storage_tick_done
storage_tick_failed:
 | First boot starts with a known empty RAM table. Storage failure does not
 | revoke its availability. Never retry/re-publish over subsequent RAM edits.
 | A failed different-project replacement still quarantines old-owner bytes.
 moveq #-1,%d0
 move.l %d0,HELD
 move.l %d0,INITIALIZED
 moveq #0,%d0
 move.l %d0,AUDIO_PTR
 tst.l %d4
 bne.w storage_failed_owner
 moveq #1,%d0
 move.l %d0,RAM_READY
 move.l %d0,BOOT_RESTORED
 bra.w storage_tick_done
storage_failed_owner:
 move.l %d0,RAM_READY
 moveq #3,%d0
 move.l %d0,ERROR
 bra.w storage_tick_done
storage_guard_failed:
 moveq #2,%d0
 move.l %d0,ERROR
 moveq #-1,%d0
 move.l %d0,INITIALIZED
 move.l %d0,HELD
 moveq #0,%d0
 move.l %d0,AUDIO_PTR
 move.l %d0,RAM_READY
storage_tick_done:
 movem.l (%sp),%d2/%d3/%d4/%a2/%a4
 lea 20(%sp),%sp
 rts

macro_project_load:
 lea -16(%sp),%sp
 movem.l %d2/%d3/%d4/%a2,(%sp)
 move.l 24(%sp),%d3
 move.l 28(%sp),%d4
 move.l 32(%sp),-(%sp)
 move.l %d4,-(%sp)
 move.l %d3,-(%sp)
 move.l 32(%sp),-(%sp)
 jsr project_load_original
 lea 16(%sp),%sp
 move.l %d0,%d2
 move.l %d3,%d1
 moveq #8,%d0
 jsr macro_diag
 move.l %d2,%d0
 tst.b %d0
 beq.w project_load_done
 cmpi.l #128,%d3
 bhi.w project_load_done
 | Same-project temporary cache refreshes must not replace unsaved scenes
 | with an older checkpoint. FUNC+NO is handled by the partial reload hook.
 tst.l RAM_READY
 beq.w project_load_pending
 movea.l %d4,%a0
 move.l 8(%a0),%d0
 cmp.l PROJECT_ID,%d0
 beq.w project_load_done
project_load_pending:
 move.l %d4,PENDING_OWNER
 move.l %d3,PENDING_SLOT
 moveq #-1,%d0
 move.l %d0,HELD
project_load_done:
 move.l %d2,%d0
 movem.l (%sp),%d2/%d3/%d4/%a2
 lea 16(%sp),%sp
 rts
project_load_original:
 lea -0x20(%sp),%sp
 movem.l %d2/%d3/%a2,(%sp)
 jmp 0x400924cc

macro_project_save:
 lea -20(%sp),%sp
 movem.l %d2/%d3/%a2,(%sp)
 move.l 24(%sp),%d2
 move.l 28(%sp),%d3
 lea 12(%sp),%a0
 jsr macro_io_lock
 | Native boot/load workers can save the temporary project before the
 | next UI tick. Synchronize macro ownership before that checkpoint.
 cmp.l PROJECT_GLOBAL,%d2
 bne.w project_save_initialized
 jsr macro_storage_tick
project_save_initialized:
 move.l 32(%sp),-(%sp)
 move.l %d3,-(%sp)
 move.l %d2,-(%sp)
 jsr project_save_original
 lea 12(%sp),%sp
 move.l %d0,SAVE_RESULT
 move.l %d0,%d1
 moveq #4,%d0
 jsr macro_diag
 move.l SAVE_RESULT,%d0
 tst.b %d0
 beq.w project_save_done
 cmp.l PROJECT_GLOBAL,%d2
 bne.w project_save_done
 move.l %d3,%d0
 jsr macro_project_slot
 tst.l %d0
 beq.w project_save_done
 move.l INITIALIZED,%d1
 cmpi.l #1,%d1
 bne.w project_save_done
 movea.l %d2,%a0
 movea.l 16(%a0),%a0
 move.l 8(%a0),%d1
 move.l %d1,PROJECT_ID
 moveq #0,%d1
 jsr macro_store

project_save_done:
 move.l SAVE_RESULT,%d2
 pea 12(%sp)
 jsr 0x4013880e
 addq.l #4,%sp
 move.l %d2,%d0
 movem.l (%sp),%d2/%d3/%a2
 lea 20(%sp),%sp
 rts
project_save_original:
 lea -0x34(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a3/%a4/%a5/%a6,(%sp)
 jmp 0x40016932

| Preserve native register context. D3 already points at native slot +111*64.
| Return to old-slot invalidation only after macro table/header commit.
macro_shutdown:
 lea -56(%sp),%sp
 movem.l %d0/%d1/%d2/%d3/%d4/%d5/%d6/%d7/%a0/%a1/%a2/%a3/%a4/%a5,(%sp)
 move.l INITIALIZED,%d0
 cmpi.l #1,%d0
 bne.w shutdown_unready
 move.l %d3,%d0
 subi.l #0x1bc0,%d0
 moveq #1,%d1
 jsr macro_store
shutdown_unready:
 movem.l (%sp),%d0/%d1/%d2/%d3/%d4/%d5/%d6/%d7/%a0/%a1/%a2/%a3/%a4/%a5
 lea 56(%sp),%sp
 moveq #1,%d1
 move.l 0x402027f8,%d0
 jmp 0x4008da2a

| Sparse on disk, dense in RAM: each occupied pattern keeps its 4096-byte row.
| At most 16 data chunks; ordinary small projects need one data chunk.
macro_pack:
 lea -28(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3/%a4,(%sp)
 movea.l %a2,%a0
 movea.l %a4,%a2
 movea.l %a0,%a4
 moveq #0,%d2
 moveq #0,%d3
pack_pattern:
 movea.l %a2,%a0
 move.l #1024,%d1
 moveq #0,%d0
pack_scan:
 or.l (%a0)+,%d0
 subq.l #1,%d1
 bne.w pack_scan
 tst.l %d0
 beq.w pack_next
 move.l %d2,%d0
 lsr.l #3,%d0
 lea 36(%a4),%a0
 adda.l %d0,%a0
 move.l %d2,%d1
 andi.l #7,%d1
 bset.b %d1,(%a0)
 movea.l %a2,%a0
 move.l #1024,%d1
pack_copy:
 move.l (%a0)+,(%a3)+
 subq.l #1,%d1
 bne.w pack_copy
 addq.l #1,%d3
pack_next:
 adda.l #4096,%a2
 addq.l #1,%d2
 cmpi.l #128,%d2
 bne.w pack_pattern
 move.l %d3,32(%a4)
 | Only the final chunk's padding needs clearing; emitted rows overwrite
 | every other packed byte. A full-table clear would waste shutdown time.
 move.l %d3,%d0
 andi.l #7,%d0
 beq.w pack_no_padding
 moveq #8,%d1
 sub.l %d0,%d1
 lsl.l #8,%d1
 lsl.l #2,%d1
 movea.l %a3,%a0
 moveq #0,%d0
pack_pad_word:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w pack_pad_word
pack_no_padding:
 addq.l #7,%d3
 lsr.l #3,%d3
 move.l %d3,52(%a4)
 movem.l (%sp),%d2/%d3/%d4/%d5/%a2/%a3/%a4
 lea 28(%sp),%sp
 rts

macro_unpack_rows:
 lea -28(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3/%a4,(%sp)
 movea.l %a4,%a2
 lea HEADER,%a4
 move.l 32(%a4),%d0
 cmpi.l #128,%d0
 bhi.w unpack_rows_error
 addq.l #7,%d0
 lsr.l #3,%d0
 cmp.l 52(%a4),%d0
 bne.w unpack_rows_error
 lea PACK,%a3
 moveq #0,%d2
 moveq #0,%d3
unpack_rows_pattern:
 move.l %d2,%d0
 lsr.l #3,%d0
 lea 36(%a4),%a0
 adda.l %d0,%a0
 move.l %d2,%d1
 andi.l #7,%d1
 moveq #0,%d0
 move.b (%a0),%d0
 btst.l %d1,%d0
 beq.w unpack_rows_next
 addq.l #1,%d3
 cmp.l 32(%a4),%d3
 bhi.w unpack_rows_error
 movea.l %a2,%a0
 move.l #1024,%d1
unpack_rows_copy:
 move.l (%a3)+,(%a0)+
 subq.l #1,%d1
 bne.w unpack_rows_copy
unpack_rows_next:
 adda.l #4096,%a2
 addq.l #1,%d2
 cmpi.l #128,%d2
 bne.w unpack_rows_pattern
 cmp.l 32(%a4),%d3
 bne.w unpack_rows_error
 moveq #0,%d0
 bra.w unpack_rows_done
unpack_rows_error:
 moveq #1,%d0
unpack_rows_done:
 movem.l (%sp),%d2/%d3/%d4/%d5/%a2/%a3/%a4
 lea 28(%sp),%sp
 rts

| Use the existing recursive MMC-manager mutex around complete extension
| transactions. Individual driver locks are insufficient for shared scratch.
| Polling shutdown bypasses this helper and never depends on RTOS state.
| A0=8-byte ScopedLock storage, D0/D1/A0/A1 scratch.
macro_io_lock:
 move.l %a2,-(%sp)
 movea.l %a0,%a2
 jsr 0x40137a4a
 addi.l #0x14f74,%d0
 move.l %d0,-(%sp)
 move.l %a2,-(%sp)
 jsr 0x401387e8
 addq.l #8,%sp
 movea.l (%sp)+,%a2
 rts

| D0=raw pattern pointer -> D0=macro pattern pointer, or zero.
macro_pattern_pointer:
 move.l RAM_READY,%d1
 cmpi.l #1,%d1
 bne.w pattern_pointer_none
 movea.l PROJECT_GLOBAL,%a0
 tst.l %a0
 beq.w pattern_pointer_none
 movea.l 16(%a0),%a0
 tst.l %a0
 beq.w pattern_pointer_none
 lea 28(%a0),%a0
 moveq #0,%d1
pattern_pointer_scan:
 cmp.l %a0,%d0
 beq.w pattern_pointer_found
 adda.l #0x1ec68,%a0
 addq.l #1,%d1
 cmpi.l #128,%d1
 bne.w pattern_pointer_scan
pattern_pointer_none:
 moveq #0,%d0
 rts
pattern_pointer_found:
 move.l %d1,%d0
 lsl.l #8,%d0
 lsl.l #4,%d0
 addi.l #TABLE,%d0
 rts

| D0=raw clipboard data address; return corresponding macro clipboard or 0.
macro_clip_find:
 lea CLIP_META,%a0
 moveq #0,%d1
clip_scan:
 cmp.l (%a0)+,%d0
 beq.w clip_found
 addq.l #1,%d1
 cmpi.l #4,%d1
 bne.w clip_scan
 moveq #0,%d0
 rts
clip_found:
 move.l %d1,%d0
 lsl.l #8,%d0
 lsl.l #4,%d0
 addi.l #CLIP_TABLE,%d0
 rts

macro_pattern_memcpy:
 lea -24(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3,(%sp)
 move.l 28(%sp),%d2
 move.l 32(%sp),%d3
 move.l 36(%sp),%d4
 move.l %d4,-(%sp)
 move.l %d3,-(%sp)
 move.l %d2,-(%sp)
 jsr 0x400e8ae8
 lea 12(%sp),%sp
 move.l %d0,%d5
 cmpi.l #0xfc154c,%d4
 bne.w pattern_memcpy_short
 movea.l PROJECT_GLOBAL,%a0
 tst.l %a0
 beq.w pattern_memcpy_done
 cmp.l 16(%a0),%d2
 bne.w pattern_memcpy_done
 cmp.l PENDING_OWNER,%d3
 bne.w pattern_memcpy_done
 move.l %d2,PENDING_OWNER
 bra.w pattern_memcpy_done
pattern_memcpy_short:
 cmpi.l #0x1ec68,%d4
 bne.w pattern_memcpy_done
 move.l %d3,%d0
 jsr macro_pattern_pointer
 movea.l %d0,%a2
 tst.l %d0
 bne.w pattern_memcpy_source
 move.l %d3,%d0
 jsr macro_clip_find
 movea.l %d0,%a2
pattern_memcpy_source:
 | Unrecognised raw sources are native cache/refresh copies, not a request
 | to erase scene data. Explicit reload/clear hooks own those operations.
 tst.l %a2
 beq.w pattern_memcpy_done
 move.l %d2,%d0
 jsr macro_pattern_pointer
 movea.l %d0,%a3
 tst.l %d0
 bne.w pattern_memcpy_destination
 | Copies out of a live pattern populate an independent clipboard slot.
 tst.l %a2
 beq.w pattern_memcpy_done
 move.l %d2,%d0
 jsr macro_clip_find
 tst.l %d0
 bne.w pattern_memcpy_clip_known
 move.l CLIP_NEXT,%d1
 andi.l #3,%d1
 lea CLIP_META,%a0
 move.l %d2,(0,%a0,%d1*4)
 move.l %d1,%d0
 addq.l #1,%d1
 move.l %d1,CLIP_NEXT
 lsl.l #8,%d0
 lsl.l #4,%d0
 addi.l #CLIP_TABLE,%d0
pattern_memcpy_clip_known:
 movea.l %d0,%a3
 bra.w pattern_memcpy_copy
pattern_memcpy_destination:
 move.l %a3,%d0
 jsr macro_row_dirty
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #1,%d0
 move.l %d0,DIRTY
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
pattern_memcpy_copy:
 addq.l #1,EDIT_SEQ
 move.l #1024,%d1
 tst.l %a2
 beq.w pattern_memcpy_zero
pattern_memcpy_word:
 move.l (%a2)+,(%a3)+
 subq.l #1,%d1
 bne.w pattern_memcpy_word
 addq.l #1,EDIT_SEQ
 bra.w pattern_memcpy_done
pattern_memcpy_zero:
 moveq #0,%d0
pattern_memcpy_zero_word:
 move.l %d0,(%a3)+
 subq.l #1,%d1
 bne.w pattern_memcpy_zero_word
 lea -4096(%a3),%a0
 moveq #4,%d1
 jsr macro_enable_empty_scenes
 addq.l #1,EDIT_SEQ
pattern_memcpy_done:
 move.l %d5,%d0
 movem.l (%sp),%d2/%d3/%d4/%d5/%a2/%a3
 lea 24(%sp),%sp
 rts

macro_pattern_clear:
 lea -12(%sp),%sp
 movem.l %d2/%d3/%a2,(%sp)
 move.l 16(%sp),%d2
 move.l 20(%sp),-(%sp)
 move.l %d2,-(%sp)
 jsr pattern_clear_original
 addq.l #8,%sp
 move.l %d0,%d3
 move.l %d2,%d0
 jsr macro_pattern_pointer
 tst.l %d0
 beq.w pattern_clear_done
 jsr macro_row_dirty
 movea.l %d0,%a0
 moveq #0,%d0
 move.l #1024,%d1
 addq.l #1,EDIT_SEQ
pattern_clear_word:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w pattern_clear_word
 lea -4096(%a0),%a0
 moveq #4,%d1
 jsr macro_enable_empty_scenes
 addq.l #1,EDIT_SEQ
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #1,%d0
 move.l %d0,DIRTY
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
pattern_clear_done:
 move.l %d3,%d0
 movem.l (%sp),%d2/%d3/%a2
 lea 12(%sp),%sp
 rts
pattern_clear_original:
 lea -0x1c(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%a2/%a3,(%sp)
 jmp 0x400849a8

| Native partial saves must update the extension's native-data binding while
| saving only the corresponding pattern's macros. Keep live TABLE unchanged:
| a power-loss interrupt at any point must still see all unsaved edits.
macro_pattern_save:
 moveq #1,%d1
 bra.w partial_save
macro_kit_save:
 moveq #0,%d1
 bra.w partial_save
macro_pattern_reload:
 moveq #2,%d1
partial_save:
 lea -40(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3,(%sp)
 move.l %d1,%d7
 movea.l 44(%sp),%a3
 move.l 48(%sp),%d3
 move.l 52(%sp),%d4
 moveq #0,%d6
 move.l RAM_READY,%d0
 cmpi.l #1,%d0
 bne.w partial_passthrough
 move.l %a3,%d0
 cmp.l PROJECT_GLOBAL,%d0
 bne.w partial_passthrough
 cmpi.l #127,%d4
 bhi.w partial_passthrough
 tst.b %d3
 bne.w partial_temporary
 move.l %a3,-(%sp)
 jsr 0x400154be
 addq.l #4,%sp
 tst.l %d0
 bmi.w partial_passthrough
 bra.w partial_slot
partial_temporary:
 move.l #128,%d0
partial_slot:
 jsr macro_project_slot
 tst.l %d0
 beq.w partial_passthrough
 move.l %d0,%d5
 lea 32(%sp),%a0
 jsr macro_io_lock
 move.l %d5,%d0
 move.l #SAVED_TABLE,%d2
 jsr macro_load_buffer
 move.l LOAD_STATUS,%d0
 cmpi.l #3,%d0
 beq.w partial_native
 cmpi.l #2,%d0
 bne.w partial_extension_ready
 lea SAVED_TABLE,%a0
 move.l #0x20000,%d1
 moveq #0,%d0
partial_empty_word:
 move.l %d0,(%a0)+
 subq.l #1,%d1
 bne.w partial_empty_word
partial_extension_ready:
partial_native:
 move.l %d4,-(%sp)
 move.l %d3,-(%sp)
 move.l %a3,-(%sp)
 cmpi.l #2,%d7
 beq.w partial_native_reload
 tst.l %d7
 beq.w partial_native_kit
 jsr pattern_save_original
 bra.w partial_native_done
partial_native_kit:
 jsr kit_save_original
 bra.w partial_native_done
partial_native_reload:
 jsr pattern_reload_original
partial_native_done:
 lea 12(%sp),%sp
 move.l %d0,%d6
 move.l %d0,%d1
 moveq #4,%d0
 jsr macro_diag
 move.l %d6,%d0
 tst.b %d0
 beq.w partial_release
 move.l LOAD_STATUS,%d0
 cmpi.l #3,%d0
 beq.w partial_release
 jsr macro_recover_checkpoint
 cmpi.l #2,%d7
 beq.w partial_restore_row
 move.l %d4,%d0
 lsl.l #8,%d0
 lsl.l #4,%d0
 lea TABLE,%a0
 adda.l %d0,%a0
 lea SAVED_TABLE,%a1
 adda.l %d0,%a1
 move.l #1024,%d1
partial_copy_row:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w partial_copy_row
 move.l %d5,%d0
 moveq #0,%d1
 move.l #SAVED_TABLE,%d2
 jsr macro_store_buffer
 bra.w partial_release
partial_restore_row:
 move.l LOAD_STATUS,%d0
 cmpi.l #1,%d0
 bne.w partial_release
 moveq #0,%d0
 move.l %d0,AUDIO_PTR
 move.l %d4,%d0
 lsl.l #8,%d0
 lsl.l #4,%d0
 lea SAVED_TABLE,%a0
 adda.l %d0,%a0
 lea TABLE,%a1
 adda.l %d0,%a1
 move.l #1024,%d1
 move.l %a1,%d0
 jsr macro_row_dirty
 addq.l #1,EDIT_SEQ
partial_restore_word:
 move.l (%a0)+,(%a1)+
 subq.l #1,%d1
 bne.w partial_restore_word
 addq.l #1,EDIT_SEQ
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #1,%d0
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
partial_release:
 pea 32(%sp)
 jsr 0x4013880e
 addq.l #4,%sp
 move.l %d6,%d0
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3
 lea 40(%sp),%sp
 rts
partial_passthrough:
 cmpi.l #2,%d7
 beq.w partial_passthrough_reload
 tst.l %d7
 beq.w partial_passthrough_kit
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3
 lea 40(%sp),%sp
 jmp pattern_save_original
partial_passthrough_kit:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3
 lea 40(%sp),%sp
 jmp kit_save_original
pattern_save_original:
 lea -0x14(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a3,(%sp)
 jmp 0x400165b4
kit_save_original:
 lea -0x18(%sp),%sp
 movem.l %d2/%d3/%d4/%d5/%a2/%a3,(%sp)
 jmp 0x400166a2

partial_passthrough_reload:
 movem.l (%sp),%d2/%d3/%d4/%d5/%d6/%d7/%a2/%a3
 lea 40(%sp),%sp
 jmp pattern_reload_original
pattern_reload_original:
 lea -0x18(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a3,(%sp)
 jmp 0x400162a8

| Only an explicit partial operation may recover a failed FIRST-BOOT read.
| SAVED_TABLE is validated (status 1), or absent (status 2). Keep every locally
| edited pattern, including an intentional all-zero scene clear. Other rows
| gain their saved baseline before whole-project persistence is re-enabled.
macro_recover_checkpoint:
 lea -24(%sp),%sp
 movem.l %d2/%d3/%d4/%a2/%a3/%a4,(%sp)
 move.l INITIALIZED,%d0
 cmpi.l #1,%d0
 beq.w recover_done
 move.l RAM_READY,%d0
 cmpi.l #1,%d0
 bne.w recover_done
 move.l LOAD_STATUS,%d0
 cmpi.l #3,%d0
 beq.w recover_done
 moveq #-1,%d0
 move.l %d0,HELD
 moveq #0,%d0
 move.l %d0,AUDIO_PTR
 addq.l #1,EDIT_SEQ
 lea TABLE,%a2
 lea SAVED_TABLE,%a3
 lea ROW_DIRTY_MAP,%a4
 moveq #0,%d2
recover_row:
 move.l %d2,%d0
 lsr.l #3,%d0
 moveq #0,%d3
 move.b (0,%a4,%d0*1),%d3
 move.l %d2,%d0
 andi.l #7,%d0
 btst.l %d0,%d3
 bne.w recover_next
 movea.l %a2,%a0
 movea.l %a3,%a1
 move.l #1024,%d1
recover_word:
 move.l (%a1)+,(%a0)+
 subq.l #1,%d1
 bne.w recover_word
recover_next:
 lea 4096(%a2),%a2
 lea 4096(%a3),%a3
 addq.l #1,%d2
 cmpi.l #128,%d2
 bne.w recover_row
 addq.l #1,EDIT_SEQ
 moveq #1,%d0
 move.l %d0,INITIALIZED
 move.l %d0,UI_DIRTY
 move.l %d0,AUDIO_DIRTY
recover_done:
 movem.l (%sp),%d2/%d3/%d4/%a2/%a3/%a4
 lea 24(%sp),%sp
 rts
scene_draw_original:
 lea -36(%sp),%sp
 movem.l %d2-%d4/%a2-%a5,(%sp)
 jmp 0x400ca5b2

| Called with a validated held record and the tagged SLIDE setting.
scene_edit:
        movea.l 4(%sp),%a0
        jsr macro_prepare_scene
        addq.l #1,EDIT_SEQ
        movea.l 4(%sp),%a0
        move.l #SCENE_MAGIC,%d0
        move.l %d0,4(%a0)
        move.l 8(%sp),1016(%a0)
        move.l %a0,%d0
        jsr macro_row_dirty
        addq.l #1,EDIT_SEQ
        moveq #1,%d0
        move.l %d0,DIRTY
        move.l %d0,UI_DIRTY
        move.l %d0,AUDIO_DIRTY
        rts
