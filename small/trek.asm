; trek.asm
; Small-model code segment for TREK28. The game data is data.asm.
;
; From this directory:
;
;   BCC -c -ms -1- -N- -r- -p- -u -O- -G- -f- palette.c ship.c side.c planet.c rng.c distance.c platform.c print.c script.c
;   TASM /m2 /w2 trek.asm
;   TASM /m2 /w2 data.asm
;   TLINK /x trek data palette ship side planet rng distance platform print script
;
; palette.c is the body of FUN_1000_0baf. ship.c is the body
; behind gate_1000_1cc3 and gate_1000_1ccd. FUN_1000_239b is
; _add_pending_charge in that file. FUN_1000_2a0c is
; _ship_ptr_from_al in that file. FUN_1000_1d64 is
; _fill_mine_slot in that file. FUN_1000_4459 is
; _spawn_ship in that file. FUN_1000_1ee6 is
; _update_all_ships in that file. FUN_1000_2343 is
; _tick_mine_lifetimes in that file. FUN_1000_382a is
; _step_position in that file. FUN_1000_37ac is
; _move_ships_and_shots in that file. FUN_1000_2b74 is
; _clear_frame_scratch in that file. FUN_1000_1759 is
; _drain_key_ring in that file. FUN_1000_197b is
; _tick_message_countdown in that file. FUN_1000_1884 is
; _lookup_key in that file. FUN_1000_1837 is
; _dispatch_ship_keys in that file. FUN_1000_17c1 is
; _poll_key in that file. FUN_1000_178f is
; _fill_key_ring in that file. FUN_1000_16e9 is
; _end_two_player_sides in that file. FUN_1000_1696 is
; _add_energy_score in that file. FUN_1000_2c1e is
; _approach_bases in that file. FUN_1000_2ef3 is
; _cancel_shots_between_sides in that file. FUN_1000_2e02 is
; _walk_shots in that file. FUN_1000_2f65 is
; _meet_ships_between_sides in that file. FUN_1000_3f57 is
; _planet_team_flag in that file. FUN_1000_32e5 is
; _mark_planet_contact in that file. FUN_1000_30ec is
; _sweep_ship_mines in that file. FUN_1000_2ba7 is
; _walk_base_shots in that file. FUN_1000_2a26 is
; _range_heading in that file. FUN_1000_36b5 is
; _tend_extra_records in that file. FUN_1000_3e2a is
; _discount_seek_distance in that file. FUN_1000_3e85 is
; _steer_shot in that file. FUN_1000_3fc1 is
; _store_desired_heading in that file. FUN_1000_3f6a is
; _paced_seek in that file. FUN_1000_39bf is
; _dispatch_seek in that file. FUN_1000_3991 is
; _steer_side_ships in that file. FUN_1000_3974 is
; _steer_every_side in that file. platform.c holds platform_key
; and FUN_1000_5450, _clear_offscreen. FUN_1000_5464 is
; _paint_frame in platform.c. blit_screen is
; _blit_screen in that file. FUN_1000_54ed is
; _paint_bitmap in that file. FUN_1000_5669 is
; _move_cursor in that file. FUN_1000_5678 is
; _draw_speaker_mark in that file.
; FUN_1000_22a2 is
; _walk_planets in planet.c. FUN_1000_3228 is
; _planet_array_for_level in planet.c. FUN_1000_4217 is
; _reject_near_base in that file. FUN_1000_4312 is
; _fill_extra_record in that file. FUN_1000_437a is
; _next_random in rng.c. FUN_1000_2470 is
; _distance_sqrt_index in distance.c. FUN_1000_23c4 is
; _distance_or_far in that file. side.c is the body of
; FUN_1000_1ec1. FUN_1000_1a97 is _store_if_local in that
; file. FUN_1000_23b3 is _read_handicap in that file.
; FUN_1000_16fe is _update_pause in that file.
; FUN_1000_1b78 is _set_base_view in that file.
; BCC -c does not link the C startup.
; Turbo C's TCC takes the same arguments. Link trek first so the
; entry stays start and the data image stays first in DGROUP.
; The C files add no initialized near bytes. script.c holds
; the print_inline scripts as far arrays, outside DGROUP.
;
; DOS enters at start with DS and ES equal to the PSP. start saves
; that segment in psp_seg and stores 0 in exit_vector. Those two
; words are the far pointer JMP DWORD PTR CS:[exit_vector] uses, so
; quitting jumps to the INT 20h at PSP:0000.
;
; DS is then DGROUP. The bytes in data.asm are the COM data image,
; so every DS offset in this file still addresses the same cell.
; Code addresses are OFFSET values in this segment. The addresses
; in the comments are the original COM locations.
;
; SS is DS+0A6Bh and SP is 200h, which is the stack at DS:A6B0.
; .STACK is only the stack named in the EXE header. start replaces
; SS:SP before the first call. Both checksums are gone.
; FUN_1000_0c7c still reloads port 21h from DS:[pic_mask], and
; FUN_1000_ac37 returns. print_inline scripts are plaintext.
; print_inline scripts are far arrays in script.c.
; print_encoded and the title strings still use decode_script_byte.

.MODEL SMALL
.STACK 200h
.8086
.DATA
EXTRN data_end:BYTE
EXTRN dos_version_msg:BYTE, memory_msg:BYTE, score_filename:BYTE
.CODE
ASSUME CS:_TEXT, DS:DGROUP, SS:NOTHING, ES:NOTHING
EXTRN _set_palette:NEAR
EXTRN _arm_invisible:NEAR
EXTRN _warp_ship:NEAR
EXTRN _add_pending_charge:NEAR
EXTRN _ship_ptr_from_al:NEAR
EXTRN _fill_mine_slot:NEAR
EXTRN _spawn_ship:NEAR
EXTRN _update_all_ships:NEAR
EXTRN _tick_mine_lifetimes:NEAR
EXTRN _step_position:NEAR
EXTRN _move_ships_and_shots:NEAR
EXTRN _clear_frame_scratch:NEAR
EXTRN _drain_key_ring:NEAR
EXTRN _tick_message_countdown:NEAR
EXTRN _lookup_key:NEAR
EXTRN _dispatch_ship_keys:NEAR
EXTRN _poll_key:NEAR
EXTRN _fill_key_ring:NEAR
EXTRN _end_two_player_sides:NEAR
EXTRN _add_energy_score:NEAR
EXTRN _approach_bases:NEAR
EXTRN _cancel_shots_between_sides:NEAR
EXTRN _walk_shots:NEAR
EXTRN _meet_ships_between_sides:NEAR
EXTRN _planet_team_flag:NEAR
EXTRN _mark_planet_contact:NEAR
EXTRN _sweep_ship_mines:NEAR
EXTRN _walk_base_shots:NEAR
EXTRN _range_heading:NEAR
EXTRN _tend_extra_records:NEAR
EXTRN _discount_seek_distance:NEAR
EXTRN _steer_shot:NEAR
EXTRN _store_desired_heading:NEAR
EXTRN _paced_seek:NEAR
EXTRN _dispatch_seek:NEAR
EXTRN _steer_side_ships:NEAR
EXTRN _steer_every_side:NEAR
EXTRN _clear_offscreen:NEAR
EXTRN _paint_frame:NEAR
EXTRN _blit_screen:NEAR
EXTRN _paint_bitmap:NEAR
EXTRN _move_cursor:NEAR
EXTRN _draw_speaker_mark:NEAR
EXTRN _walk_planets:NEAR
EXTRN _planet_array_for_level:NEAR
EXTRN _reject_near_base:NEAR
EXTRN _fill_extra_record:NEAR
EXTRN _next_random:NEAR
EXTRN _distance_sqrt_index:NEAR
EXTRN _distance_or_far:NEAR
EXTRN _side_flag_ptr:NEAR
EXTRN _store_if_local:NEAR
EXTRN _read_handicap:NEAR
EXTRN _update_pause:NEAR
EXTRN _set_base_view:NEAR
EXTRN _show_intro:NEAR

; script.c entries for the other print_inline scripts.
EXTRN _script_0185:NEAR
EXTRN _script_01b9:NEAR
EXTRN _script_01d2:NEAR
EXTRN _script_01fa:NEAR
EXTRN _script_021a:NEAR
EXTRN _script_023c:NEAR
EXTRN _script_0244:NEAR
EXTRN _script_0263:NEAR
EXTRN _script_0283:NEAR
EXTRN _script_029a:NEAR
EXTRN _script_02ad:NEAR
EXTRN _script_02be:NEAR
EXTRN _script_02dd:NEAR
EXTRN _script_02eb:NEAR
EXTRN _script_02f6:NEAR
EXTRN _script_03fd:NEAR
EXTRN _script_042b:NEAR
EXTRN _script_04d4:NEAR
EXTRN _script_04f5:NEAR
EXTRN _script_05e4:NEAR
EXTRN _script_060f:NEAR
EXTRN _script_0647:NEAR
EXTRN _script_066c:NEAR
EXTRN _script_0693:NEAR
EXTRN _script_06b7:NEAR
EXTRN _script_06e7:NEAR
EXTRN _script_07f6:NEAR
EXTRN _script_0806:NEAR
EXTRN _script_0818:NEAR
EXTRN _script_0824:NEAR
EXTRN _script_083a:NEAR
EXTRN _script_0849:NEAR
EXTRN _script_085e:NEAR
EXTRN _script_0872:NEAR
EXTRN _script_0889:NEAR
EXTRN _script_089b:NEAR
EXTRN _script_08ad:NEAR
EXTRN _script_08bb:NEAR
EXTRN _script_08cb:NEAR
EXTRN _script_0900:NEAR
EXTRN _script_090a:NEAR
EXTRN _script_092c:NEAR
EXTRN _script_0948:NEAR
EXTRN _script_096c:NEAR
EXTRN _script_0982:NEAR
EXTRN _script_09a5:NEAR
EXTRN _script_09bf:NEAR
EXTRN _script_09d1:NEAR
EXTRN _script_0a0b:NEAR
EXTRN _script_0bc1:NEAR
EXTRN _script_0bf2:NEAR
EXTRN _script_0c1f:NEAR
EXTRN _script_0c31:NEAR
EXTRN _script_0c40:NEAR
EXTRN _script_0d73:NEAR
EXTRN _script_1269:NEAR
EXTRN _script_1291:NEAR
EXTRN _script_12be:NEAR
EXTRN _script_12e5:NEAR
EXTRN _script_1311:NEAR
EXTRN _script_1320:NEAR
EXTRN _script_133a:NEAR
EXTRN _script_134d:NEAR
EXTRN _script_135b:NEAR
EXTRN _script_136a:NEAR
EXTRN _script_1388:NEAR
EXTRN _script_139f:NEAR
EXTRN _script_1415:NEAR
EXTRN _script_1424:NEAR
EXTRN _script_1433:NEAR
EXTRN _script_1440:NEAR
EXTRN _script_1489:NEAR
EXTRN _script_14ca:NEAR
EXTRN _script_1659:NEAR
EXTRN _script_5108:NEAR
EXTRN _script_5130:NEAR
EXTRN _script_514b:NEAR
EXTRN _script_5175:NEAR
EXTRN _script_518b:NEAR
EXTRN _script_59a3:NEAR
EXTRN _script_5a09:NEAR
EXTRN _script_5bbb:NEAR
EXTRN _script_5c47:NEAR
EXTRN _script_5c77:NEAR
EXTRN _script_5ca0:NEAR
EXTRN _script_5d3f:NEAR
EXTRN _script_6a1e:NEAR
EXTRN _script_6a2f:NEAR
EXTRN _script_6a4d:NEAR
EXTRN _script_6a62:NEAR
EXTRN _script_6bc8:NEAR
EXTRN _script_6bf3:NEAR
EXTRN _script_6c08:NEAR
EXTRN _script_6c15:NEAR
EXTRN _script_6c21:NEAR
EXTRN _script_6ccd:NEAR
EXTRN _script_6cf8:NEAR
EXTRN _script_6f26:NEAR
EXTRN _script_6fc1:NEAR
EXTRN _script_6fca:NEAR
EXTRN _script_707c:NEAR
EXTRN _script_7390:NEAR
EXTRN _script_75af:NEAR
EXTRN _script_7746:NEAR
EXTRN _script_79c6:NEAR
EXTRN _script_7b85:NEAR
EXTRN _script_7ba0:NEAR
EXTRN _script_7bbb:NEAR
EXTRN _script_7bd2:NEAR
EXTRN _script_7be9:NEAR
EXTRN _script_7dde:NEAR
EXTRN _script_7ff0:NEAR
EXTRN _script_8299:NEAR
EXTRN _script_85a0:NEAR
EXTRN _script_85d7:NEAR
EXTRN _script_860e:NEAR
EXTRN _script_8645:NEAR
EXTRN _script_867c:NEAR
EXTRN _script_86b3:NEAR
EXTRN _script_86ea:NEAR
EXTRN _script_871d:NEAR
EXTRN _script_8750:NEAR
EXTRN _script_89af:NEAR
EXTRN _script_8b05:NEAR
EXTRN _script_8c4e:NEAR
EXTRN _script_8e79:NEAR
EXTRN _script_90ed:NEAR
EXTRN _script_9325:NEAR
EXTRN _script_9517:NEAR
EXTRN _script_96cd:NEAR
EXTRN _script_993a:NEAR
EXTRN _script_99cf:NEAR
EXTRN _script_9a2b:NEAR
EXTRN _script_9a85:NEAR
EXTRN _script_9ab1:NEAR
EXTRN _script_9adf:NEAR
EXTRN _script_9b73:NEAR
EXTRN _script_9bb3:NEAR
EXTRN _script_9bf3:NEAR
EXTRN _script_9c68:NEAR
EXTRN _script_9cb8:NEAR
EXTRN _script_9d35:NEAR
EXTRN _script_9d80:NEAR
EXTRN _script_9dbf:NEAR
EXTRN _script_9e05:NEAR
EXTRN _script_9e3f:NEAR
EXTRN _script_9eb9:NEAR
EXTRN _script_9f0f:NEAR
EXTRN _script_9f3d:NEAR
EXTRN _script_9fcf:NEAR
EXTRN _script_9ff5:NEAR
EXTRN _script_a03a:NEAR
EXTRN _script_a090:NEAR
EXTRN _script_a12a:NEAR
EXTRN _script_a153:NEAR
EXTRN _script_a201:NEAR
EXTRN _script_a263:NEAR
EXTRN _script_a2f6:NEAR
EXTRN _script_a325:NEAR
EXTRN _script_a373:NEAR
EXTRN _script_a404:NEAR
EXTRN _script_a40d:NEAR
EXTRN _script_a46f:NEAR
EXTRN _script_a4cd:NEAR
EXTRN _script_a541:NEAR
EXTRN _script_a54f:NEAR

; cdecl near call. arg is the first C parameter and is pushed last.
; arg2 is the second C parameter and is pushed first. Leave either
; blank. retreg receives AX; leave it blank when the function is
; void. Each pushed argument is popped into CX, so the register
; that was pushed still holds the caller's value.
cdecl_gate MACRO fn, arg, retreg, arg2
        IFNB <arg2>
            PUSH arg2
        ENDIF
        IFNB <arg>
            PUSH arg
        ENDIF
        CALL fn
        IFNB <arg>
            POP CX
        ENDIF
        IFNB <arg2>
            POP CX
        ENDIF
        IFNB <retreg>
            MOV retreg, AX
        ENDIF
        RET
ENDM

; A far script in script.c. ES comes back, as it did from print_inline.
call_script MACRO fn
        PUSH ES
        CALL fn
        POP ES
ENDM

; ------------------------------------------------------------
; Names. Each EQU is a number, and each structure field is the
; offset of that member. The assembler folds both before it
; picks an encoding, so the object has no relocation for them.
; .ERRE requires the offsets below. MASM mode publishes field
; names for the whole assembly, so each record prefixes its
; members. game.h repeats this list as the fields of GAME.

; Distance from DS to the paragraph where the stack lives.
stack_paragraphs      EQU 0A6Bh   ; SS = DS + this. SS:0 is DS:A6B0.

; DS cells. Bracketed numbers in the instructions are these
; offsets. 1000:0024 reads PSP:0002 while DS is still the PSP,
; so that one operand stays numeric.
objects_per_level     EQU 0       ; DS byte 0. Objects placed on a level.
extra_record_count    EQU 1       ; DS byte 1. Extra 3Bh records to build.
galaxy_levels         EQU 2       ; DS byte 2 once DS is the game segment.
serial_dirty          EQU 3       ; DS byte 3. Baud or COM port changed.
initials              EQU 7       ; DS bytes 7..9. Three player initials.
player_count          EQU 0Ah     ; DS byte 0Ah. 1 or 2.
baud_index            EQU 0Bh     ; DS byte 0Bh. 0..7 into the baud table.
com_index             EQU 0Ch     ; DS byte 0Ch. 0..3, COM1..COM4.
playing_speed         EQU 0Dh     ; DS byte 0Dh. 0 slow .. 3 maximum.
link_type             EQU 0Eh     ; DS byte 0Eh. 0 acoustic, nonzero smart.
computer_speed        EQU 0Fh     ; DS byte 0Fh. Same scale as playing speed.
player_handicap       EQU 10h     ; DS byte 10h. 1 expert .. 4 beginner.
computer_handicap     EQU 11h     ; DS byte 11h. Same scale.
mode_bits             EQU 12h     ; DS byte 12h. Timed, multi-plane, computers.
computer_bases        EQU 13h     ; DS byte 13h. Stored 0..2, shown as 1..3.
speaker               EQU 14h     ; DS byte 14h. Speaker bits for port 61h.
palette               EQU 15h     ; DS byte 15h. CGA palette bit 0.
font_pointer          EQU 16h     ; DS word 16h. DS offset of the glyph table.
jump_target           EQU 0A5h    ; DS word 0A5h. Esc jump offset.
uart_base             EQU 0A7h    ; DS word 0A7h. UART I/O base.
clear_length          EQU 0D1h    ; DS word 0D1h. Bytes cleared at rng_seed.
key_read              EQU 0E1h    ; DS word 0E1h. Read pointer into the key ring.
key_write             EQU 0E3h    ; DS word 0E3h. Write pointer into the key ring.
rng_seed              EQU 89D0h   ; DS word 89D0h. Universe id and RNG seed.
frame_count           EQU 89D2h   ; DS word 89D2h. Frame counter during play.
side_flags            EQU 89D4h   ; DS byte 89D4h. One flag byte per side.
pic_mask              EQU 0A200h  ; DS byte 0A200h. Saved port 21h mask.
clock_enable          EQU 0A203h  ; DS byte 0A203h. 1 while the clock runs.
clock_ticks           EQU 0A204h  ; DS byte 0A204h. Counts 18 timer ticks.
clock_fifths          EQU 0A205h  ; DS byte 0A205h. Counts five of those.
clock_seconds         EQU 0A206h  ; DS byte 0A206h.
clock_minutes         EQU 0A207h  ; DS byte 0A207h. Timed game starts at 1Eh.
clock_hours           EQU 0A208h  ; DS byte 0A208h.
link_resume           EQU 0A209h  ; DS word 0A209h. Modem-pump resume offset.
wait_byte             EQU 0A254h  ; DS byte 0A254h. INT 3 decrements it.
wait_word             EQU 0A255h  ; DS word 0A255h. INT 3 decrements it.
frame_delay           EQU 0A257h  ; DS word 0A257h. Frame pacing counter.
sound_beep            EQU 0A25Ah  ; DS word 0A25Ah. Beep countdown.
sound_mid             EQU 0A25Ch  ; DS word 0A25Ch. Mid-tone countdown.
sound_long            EQU 0A25Eh  ; DS word 0A25Eh. Long-tone countdown.
sound_list            EQU 0A262h  ; DS word 0A262h. Pointer to divisor words.
menu_index            EQU 0A267h  ; DS byte 0A267h. Primary menu row, 0..7.
pause_mask            EQU 0A26Ch  ; DS byte 0A26Ch. Per-ship bits, bit 7 pauses.
pause_delay           EQU 0A26Dh  ; DS byte 0A26Dh. Pause arming delay.
local_side            EQU 0A26Fh  ; DS byte 0A26Fh. Local player, 0 or 1.
scanner               EQU 0A270h  ; DS byte 0A270h. Short, med, long, or map.
demo_flag             EQU 0A271h  ; DS byte 0A271h.
instructions_seen     EQU 0A272h  ; DS byte 0A272h. Esc sets this.
current_side          EQU 0A274h  ; DS byte 0A274h. Side being updated, 0..3.
saved_int1c_offset    EQU 0A27Ah  ; DS word 0A27Ah. Previous INT 1Ch offset.
saved_int1c_segment   EQU 0A27Ch  ; DS word 0A27Ch. Previous INT 1Ch segment.
team_tag              EQU 0A282h  ; DS byte 0A282h. Copied into bases and ships.
setup_cursor          EQU 0A33Eh  ; DS byte 0A33Eh. Setup menu row.
menu_handler          EQU 0A341h  ; DS word 0A341h. Menu handler offset.
saved_sp              EQU 0A343h  ; DS word 0A343h. SP saved across the menus.
ships                 EQU 8C64h   ; DS offset of side 0, ship 0. Stride 0ECh.

; Ship record, 3Bh bytes. ships points at side 0, ship 0.
SHIP STRUC
        ship_flags              DB ?
        ship_x                  DW ?
        ship_y                  DW ?
        ship_plane              DB ?
        ship_mines              DB ?
        ship_torpedoes          DB ?
        ship_energy             DW ?
        ship_heading            DB ?
        ship_impulse            DB ?
        ship_pending_charge     DW ?
        ship_damage             DB ?
        ship_invisibility       DB ?
        ship_impulse_wait       DB ?
        ship_seek               DB ?
        ship_seek_distance      DW ?
        ship_warp               DB ?
        ship_weapons_cooldown   DB ?
        ship_byte_16            DB ?
        ship_own_side           DB ?
        ship_team               DB ?
        ship_shot               DB ?
        ship_shot_x             DW ?
        ship_shot_y             DW ?
        ship_shot_level         DB ?
        ship_shot_heading       DW ?
        ship_pad_21             DB ?
        ship_get_mine           DB ?
        ship_byte_23            DB ?
        ship_word_24            DW ?
        ship_word_26            DW ?
        ship_byte_28            DB ?
        ship_byte_29            DB ?
        ship_byte_2a            DB ?
        ship_fire_control       DB ?
        ship_pad_2c             DB ?
        ship_homing_x           DW ?
        ship_homing_y           DW ?
        ship_homing_level       DB ?
        ship_formation          DW ?
        ship_byte_34            DB ?
        ship_pad_35             DB 6 DUP (?)
SHIP ENDS

; Base, 0Eh bytes, at DS:9014h for side 0.
BASE STRUC
        base_hud                DB ?
        base_x                  DW ?
        base_y                  DW ?
        base_level              DB ?
        base_mines              DB ?
        base_torpedoes          DB ?
        base_energy             DW ?
        base_ships              DB ?
        base_side               DB ?
        base_team               DB ?
        base_alive              DB ?
BASE ENDS

; Mine slot, 8 bytes. Twenty slots per side from DS:904Ch.
MINE STRUC
        mine_lifetime           DB ?
        mine_x                  DW ?
        mine_y                  DW ?
        mine_level              DB ?
        mine_side               DB ?
        mine_team               DB ?
MINE ENDS

; Wreck, 7 bytes. Forty-eight of them at DS:A08Ch.
WRECK STRUC
        wreck_lifetime          DB ?
        wreck_x                 DW ?
        wreck_y                 DW ?
        wreck_level             DB ?
        wreck_team              DB ?
WRECK ENDS

; Planet, 0Bh bytes. Level arrays begin at DS:92CCh.
PLANET STRUC
        planet_type             DB ?
        planet_x                DW ?
        planet_y                DW ?
        planet_level            DB ?
        planet_lifetime         DB ?
        planet_phase            DB ?
        planet_orbit            DB ?
        planet_byte_09          DB ?
        planet_byte_0a          DB ?
PLANET ENDS

.ERRE ship_flags EQ 0
.ERRE ship_x EQ 1
.ERRE ship_y EQ 3
.ERRE ship_plane EQ 5
.ERRE ship_mines EQ 6
.ERRE ship_torpedoes EQ 7
.ERRE ship_energy EQ 8
.ERRE ship_heading EQ 0Ah
.ERRE ship_impulse EQ 0Bh
.ERRE ship_pending_charge EQ 0Ch
.ERRE ship_damage EQ 0Eh
.ERRE ship_invisibility EQ 0Fh
.ERRE ship_impulse_wait EQ 10h
.ERRE ship_seek EQ 11h
.ERRE ship_seek_distance EQ 12h
.ERRE ship_warp EQ 14h
.ERRE ship_weapons_cooldown EQ 15h
.ERRE ship_byte_16 EQ 16h
.ERRE ship_own_side EQ 17h
.ERRE ship_team EQ 18h
.ERRE ship_shot EQ 19h
.ERRE ship_shot_x EQ 1Ah
.ERRE ship_shot_y EQ 1Ch
.ERRE ship_shot_level EQ 1Eh
.ERRE ship_shot_heading EQ 1Fh
.ERRE ship_pad_21 EQ 21h
.ERRE ship_get_mine EQ 22h
.ERRE ship_byte_23 EQ 23h
.ERRE ship_word_24 EQ 24h
.ERRE ship_word_26 EQ 26h
.ERRE ship_byte_28 EQ 28h
.ERRE ship_byte_29 EQ 29h
.ERRE ship_byte_2a EQ 2Ah
.ERRE ship_fire_control EQ 2Bh
.ERRE ship_pad_2c EQ 2Ch
.ERRE ship_homing_x EQ 2Dh
.ERRE ship_homing_y EQ 2Fh
.ERRE ship_homing_level EQ 31h
.ERRE ship_formation EQ 32h
.ERRE ship_byte_34 EQ 34h
.ERRE ship_pad_35 EQ 35h
.ERRE base_hud EQ 0
.ERRE base_x EQ 1
.ERRE base_y EQ 3
.ERRE base_level EQ 5
.ERRE base_mines EQ 6
.ERRE base_torpedoes EQ 7
.ERRE base_energy EQ 8
.ERRE base_ships EQ 0Ah
.ERRE base_side EQ 0Bh
.ERRE base_team EQ 0Ch
.ERRE base_alive EQ 0Dh
.ERRE mine_lifetime EQ 0
.ERRE mine_x EQ 1
.ERRE mine_y EQ 3
.ERRE mine_level EQ 5
.ERRE mine_side EQ 6
.ERRE mine_team EQ 7
.ERRE wreck_lifetime EQ 0
.ERRE wreck_x EQ 1
.ERRE wreck_y EQ 3
.ERRE wreck_level EQ 5
.ERRE wreck_team EQ 6
.ERRE planet_type EQ 0
.ERRE planet_x EQ 1
.ERRE planet_y EQ 3
.ERRE planet_level EQ 5
.ERRE planet_lifetime EQ 6
.ERRE planet_phase EQ 7
.ERRE planet_orbit EQ 8
.ERRE planet_byte_09 EQ 9
.ERRE planet_byte_0a EQ 0Ah
.ERRE SIZE SHIP EQ 3Bh
.ERRE SIZE BASE EQ 0Eh
.ERRE SIZE MINE EQ 8
.ERRE SIZE WRECK EQ 7
.ERRE SIZE PLANET EQ 0Bh

; exit_vector and psp_seg are one far pointer. psp_seg must follow exit_vector.
relocated_ds DW 0
exit_vector DW 0
psp_seg DW 0

start:
        MOV WORD PTR CS:[psp_seg], DS
        MOV WORD PTR CS:[exit_vector], 0
; DS is still the PSP here. Offset 2 is the top of memory.
        MOV BP, WORD PTR DS:[2h]
        MOV AX, @data
        MOV CS:[relocated_ds], AX
        MOV DS, AX
        ADD AX, stack_paragraphs
        MOV SS, AX
        MOV SP, 200h
        CALL FUN_1000_0113
        MOV AX, DS
        MOV ES, AX
        MOV DI, OFFSET data_end
        MOV BX, DS
        MOV AX, SS
        SUB AX, BX
        MOV CL, 4h
        SHL AX, CL
        SUB AX, DI
        MOV CX, AX
        XOR AL, AL
        REP STOSB
        CLI
        MOV CX, SP
        REP STOSB
        IN AL, 21h                                      ; 1000:0063
        MOV WORD PTR DS:[saved_sp], SP                  ; 1000:0065
        MOV DS:[pic_mask], AL                           ; 1000:0069
        MOV AX, 0                                       ; 1000:006c
        MOV ES, AX                                      ; 1000:006f
        MOV AX, OFFSET int1c_timer                            ; 1000:0071
        XCHG WORD PTR ES:[70h], AX                      ; 1000:0074
        MOV DS:[saved_int1c_offset], AX                 ; 1000:0079
        MOV AX, CS                                      ; 1000:007c
        XCHG WORD PTR ES:[72h], AX                      ; 1000:007e
        MOV DS:[saved_int1c_segment], AX                ; 1000:0083
        MOV AX, OFFSET int01_trap                               ; 1000:0086
        MOV ES:[4h], AX                                 ; 1000:0089
        MOV WORD PTR ES:[6h], CS                        ; 1000:008d
        MOV AX, OFFSET int03_break                              ; 1000:0092
        MOV ES:[0Ch], AX                                ; 1000:0095
        MOV WORD PTR ES:[0Eh], CS                       ; 1000:0099
        STI                                             ; 1000:009e
        MOV ES, WORD PTR CS:[relocated_ds]              ; 1000:009f
        MOV AX, 4h                                      ; 1000:00a4
        INT 10h                                         ; 1000:00a7
        CALL FUN_1000_0baf                              ; 1000:00a9
        MOV WORD PTR DS:[jump_target], OFFSET resume_title             ; 1000:00ac
        CALL FUN_1000_a800                              ; 1000:00b2
resume_title:
        MOV SP, WORD PTR DS:[saved_sp]                  ; 1000:00b5
        MOV AX, DS                                      ; 1000:00b9
        MOV ES, AX                                      ; 1000:00bb
        MOV DI, 89D0h                                   ; 1000:00bd
        MOV CX, WORD PTR DS:[clear_length]              ; 1000:00c0
        XOR AL, AL                                      ; 1000:00c4
        REP STOSB                                       ; 1000:00c6
        MOV WORD PTR DS:[jump_target], OFFSET resume_banner             ; 1000:00c8
        CALL FUN_1000_a93e                              ; 1000:00ce
resume_banner:
        MOV SP, WORD PTR DS:[saved_sp]                  ; 1000:00d1
        MOV DI, 89D0h                                   ; 1000:00d5
        MOV CX, WORD PTR DS:[clear_length]              ; 1000:00d8
        XOR AL, AL                                      ; 1000:00dc
        REP STOSB                                       ; 1000:00de
        MOV AH, 0                                       ; 1000:00e0
        INT 1Ah                                         ; 1000:00e2
; XCHG DL, DH  (ModRM byte of XCHG reg, reg)
        DB  86h, 0D6h                                   ; 1000:00e4
        MOV WORD PTR DS:[rng_seed], DX                  ; 1000:00e6
        MOV BYTE PTR DS:[scanner], 7h                   ; 1000:00ea
        CALL FUN_1000_0585                              ; 1000:00ef
        MOV BYTE PTR DS:[menu_index], 0                 ; 1000:00f2
        MOV WORD PTR DS:[jump_target], OFFSET FUN_1000_0166             ; 1000:00f7
        MOV CX, 7D0h                                    ; 1000:00fd
; 1000:0100
LAB_1000_0100:
        PUSH CX                                         ; 1000:0100
        MOV CX, 1996h                                   ; 1000:0101
; 1000:0104
LAB_1000_0104:
        LOOP LAB_1000_0104                              ; 1000:0104
        INC WORD PTR DS:[rng_seed]                      ; 1000:0106
        CALL FUN_1000_0b45                              ; 1000:010a
        POP CX                                          ; 1000:010d
        LOOP LAB_1000_0100                              ; 1000:010e
        JMP SHORT FUN_1000_0166                         ; 1000:0110
; 1000:0112
        DB  90h                                         ; 1000:0112  .


; ------------------------------------------------------------
; 1000:0113
FUN_1000_0113:
        MOV AX, SS                                      ; 1000:0113
; ADD AX, WORD PTR 32h  (opcode 05, which TASM SMART encodes as 83)
        DB  05h, 32h, 00h                               ; 1000:0115
        CMP AX, BP                                      ; 1000:0118
        JC SHORT LAB_1000_0122                          ; 1000:011a
        MOV SI, OFFSET memory_msg                       ; 1000:011c
        JMP SHORT LAB_1000_014b                         ; 1000:011f
; 1000:0121
        DB  90h                                         ; 1000:0121  .

; 1000:0122
LAB_1000_0122:
        MOV AH, 30h                                     ; 1000:0122
        INT 21h                                         ; 1000:0124
; XCHG AL, AH  (ModRM byte of XCHG reg, reg)
        DB  86h, 0C4h                                   ; 1000:0126
        CMP AX, WORD PTR 200h                           ; 1000:0128
        JNC SHORT LAB_1000_0133                         ; 1000:012b
        MOV SI, OFFSET dos_version_msg                   ; 1000:012d
        JMP SHORT LAB_1000_014b                         ; 1000:0130
; 1000:0132
        DB  90h                                         ; 1000:0132  .

; 1000:0133
LAB_1000_0133:
        MOV AH, 0                                       ; 1000:0133
        INT 11h                                         ; 1000:0135
; AND AX, WORD PTR 30h  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 30h, 00h                               ; 1000:0137
; CMP AX, WORD PTR 30h  (opcode 3D, which TASM SMART encodes as 83)
        DB  3Dh, 30h, 00h                               ; 1000:013a
        JNZ SHORT LAB_1000_014a                         ; 1000:013d
        MOV AX, 40h                                     ; 1000:013f
        MOV ES, AX                                      ; 1000:0142
        AND BYTE PTR ES:[10h], 0EFh                     ; 1000:0144
; 1000:014a
LAB_1000_014a:
        RET                                             ; 1000:014a
; 1000:014b
LAB_1000_014b:
        CALL FUN_1000_0158                              ; 1000:014b
        MOV DS, WORD PTR CS:[psp_seg]                   ; 1000:014e
        JMP DWORD PTR CS:[exit_vector]                  ; 1000:0153

; ------------------------------------------------------------
; 1000:0158
FUN_1000_0158:
        LODSB                                           ; 1000:0158
        CMP AL, 0                                       ; 1000:0159
        JZ SHORT LAB_1000_0165                          ; 1000:015b
        MOV AH, 2h                                      ; 1000:015d
        MOV DL, AL                                      ; 1000:015f
        INT 21h                                         ; 1000:0161
        JMP SHORT FUN_1000_0158                         ; 1000:0163
; 1000:0165
LAB_1000_0165:
        RET                                             ; 1000:0165

; ------------------------------------------------------------
; 1000:0166
FUN_1000_0166:
        MOV WORD PTR DS:[link_resume], 0                ; 1000:0166
        MOV SP, WORD PTR DS:[saved_sp]                  ; 1000:016c
        MOV AL, 0FFh                                    ; 1000:0170
        OUT 21h, AL                                     ; 1000:0172
        CALL FUN_1000_0c7c                              ; 1000:0174
        CALL FUN_1000_6980                              ; 1000:0177
        MOV BYTE PTR DS:[demo_flag], 0                  ; 1000:017a
        CALL FUN_1000_0393                              ; 1000:017f
        call_script _script_0185                        ; 1000:0182

; 1000:01af
LAB_1000_01af:
        CMP BYTE PTR DS:[instructions_seen], 1h         ; 1000:01af
        JZ SHORT LAB_1000_01cf                          ; 1000:01b4
        call_script _script_01b9                        ; 1000:01b6

; 1000:01cf
LAB_1000_01cf:
        call_script _script_01d2                        ; 1000:01cf

; 1000:01f0
LAB_1000_01f0:
        CMP BYTE PTR DS:[initials], 20h                 ; 1000:01f0
        JNZ SHORT LAB_1000_0217                         ; 1000:01f5
        call_script _script_01fa                        ; 1000:01f7

; 1000:0214
LAB_1000_0214:
        JMP SHORT LAB_1000_0241                         ; 1000:0214
; 1000:0216
        DB  90h                                         ; 1000:0216  .

; 1000:0217
LAB_1000_0217:
        call_script _script_021a                        ; 1000:0217

; 1000:0236
LAB_1000_0236:
        CALL FUN_1000_0562                              ; 1000:0236
        call_script _script_023c                        ; 1000:0239

; 1000:0241
LAB_1000_0241:
        call_script _script_0244                        ; 1000:0241

; 1000:0259
LAB_1000_0259:
        CMP BYTE PTR DS:[player_count], 1h              ; 1000:0259
        JNZ SHORT LAB_1000_02aa                         ; 1000:025e
        call_script _script_0263                        ; 1000:0260

; 1000:026e
LAB_1000_026e:
        MOV AL, DS:[computer_speed]                     ; 1000:026e
        CALL FUN_1000_07ef                              ; 1000:0271
        MOV AL, 2Ch                                     ; 1000:0274
        CALL FUN_1000_5577                              ; 1000:0276
        MOV AL, DS:[computer_bases]                     ; 1000:0279
        AND AL, AL                                      ; 1000:027c
        JNZ SHORT LAB_1000_0292                         ; 1000:027e
        call_script _script_0283                        ; 1000:0280

; 1000:028f
LAB_1000_028f:
        JMP SHORT LAB_1000_02f3                         ; 1000:028f
; 1000:0291
        DB  90h                                         ; 1000:0291  .

; 1000:0292
LAB_1000_0292:
        ADD AL, 31h                                     ; 1000:0292
        CALL FUN_1000_5577                              ; 1000:0294
        call_script _script_029a                        ; 1000:0297

; 1000:02a7
LAB_1000_02a7:
        JMP SHORT LAB_1000_02f3                         ; 1000:02a7
; 1000:02a9
        DB  90h                                         ; 1000:02a9  .

; 1000:02aa
LAB_1000_02aa:
        call_script _script_02ad                        ; 1000:02aa

; 1000:02b8
LAB_1000_02b8:
        CALL FUN_1000_0c6a                              ; 1000:02b8
        call_script _script_02be                        ; 1000:02bb

; 1000:02cb
LAB_1000_02cb:
        MOV AL, DS:[com_index]                          ; 1000:02cb
        ADD AL, 31h                                     ; 1000:02ce
        CALL FUN_1000_5577                              ; 1000:02d0
        MOV AL, DS:[link_type]                          ; 1000:02d3
        AND AL, AL                                      ; 1000:02d6
        JNZ SHORT LAB_1000_02e8                         ; 1000:02d8
        call_script _script_02dd                        ; 1000:02da

; 1000:02e5
LAB_1000_02e5:
        JMP SHORT LAB_1000_02f3                         ; 1000:02e5
; 1000:02e7
        DB  90h                                         ; 1000:02e7  .

; 1000:02e8
LAB_1000_02e8:
        call_script _script_02eb                        ; 1000:02e8

; 1000:02f3
LAB_1000_02f3:
        call_script _script_02f6                        ; 1000:02f3

; 1000:0346
LAB_1000_0346:
        MOV BX, 8Eh                                     ; 1000:0346
        CALL FUN_1000_580c                              ; 1000:0349
        XOR AL, AL                                      ; 1000:034c
        CALL FUN_1000_0bee                              ; 1000:034e
; 1000:0351
LAB_1000_0351:
        INC WORD PTR DS:[rng_seed]                      ; 1000:0351
        CALL FUN_1000_0b45                              ; 1000:0355
        JZ SHORT LAB_1000_0351                          ; 1000:0358
        CMP AL, 6h                                      ; 1000:035a
        JZ SHORT LAB_1000_0390                          ; 1000:035c
        CALL FUN_1000_0b07                              ; 1000:035e
        JNZ SHORT LAB_1000_036a                         ; 1000:0361
        INC BYTE PTR DS:[menu_index]                    ; 1000:0363
        JMP NEAR PTR FUN_1000_0166                      ; 1000:0367
; 1000:036a
LAB_1000_036a:
        CALL FUN_1000_0b0e                              ; 1000:036a
        JNZ SHORT LAB_1000_0373                         ; 1000:036d
        DEC BYTE PTR DS:[menu_index]                    ; 1000:036f
; 1000:0373
LAB_1000_0373:
        CMP AL, 0Dh                                     ; 1000:0373
        JNZ SHORT LAB_1000_0390                         ; 1000:0375
        CMP BYTE PTR DS:[instructions_seen], 1h         ; 1000:0377
        JZ SHORT LAB_1000_038c                          ; 1000:037c
        CMP WORD PTR DS:[menu_handler], OFFSET FUN_1000_0496   ; 1000:037e
        JZ SHORT LAB_1000_038c                          ; 1000:0384
        MOV WORD PTR DS:[menu_handler], OFFSET instructions_entry           ; 1000:0386
; 1000:038c
LAB_1000_038c:
        JMP WORD PTR DS:[menu_handler]                  ; 1000:038c
; 1000:0390
LAB_1000_0390:
        JMP NEAR PTR FUN_1000_0166                      ; 1000:0390

; ------------------------------------------------------------
; 1000:0393
FUN_1000_0393:
        CMP BYTE PTR DS:[menu_index], 8h                ; 1000:0393
        JC SHORT LAB_1000_03a9                          ; 1000:0398
        JNZ SHORT LAB_1000_03a4                         ; 1000:039a
        MOV BYTE PTR DS:[menu_index], 0                 ; 1000:039c
        JMP SHORT LAB_1000_03a9                         ; 1000:03a1
; 1000:03a3
        DB  90h                                         ; 1000:03a3  .

; 1000:03a4
LAB_1000_03a4:
        MOV BYTE PTR DS:[menu_index], 7h                ; 1000:03a4
; 1000:03a9
LAB_1000_03a9:
        MOV AL, DS:[menu_index]                         ; 1000:03a9
        MOV AH, 6h                                      ; 1000:03ac
        MUL AH                                          ; 1000:03ae
        MOV SI, OFFSET menu_records                                    ; 1000:03b0
        ADD SI, AX                                      ; 1000:03b3
        MOV AX, WORD PTR CS:[SI]                        ; 1000:03b5
        MOV DS:[91h], AX                                ; 1000:03b8
        MOV AX, WORD PTR CS:[SI + 2h]                   ; 1000:03bb
        MOV DS:[93h], AX                                ; 1000:03bf
        MOV AX, WORD PTR CS:[SI + 4h]                   ; 1000:03c2
        MOV DS:[menu_handler], AX                       ; 1000:03c6
        RET                                             ; 1000:03c9
; 1000:03ca
menu_records:
        DB  00h, 00h, 1Dh, 00h                                    ; 1000:03ca
        DW  OFFSET instructions_entry
        DB  00h, 00h, 2Fh, 00h                                    ; 1000:03d0
        DW  OFFSET FUN_1000_6bc5
        DB  00h, 00h, 41h, 00h                                    ; 1000:03d6
        DW  OFFSET FUN_1000_04cd
        DB  00h, 00h, 53h, 00h                                    ; 1000:03dc
        DW  OFFSET LAB_1000_05c0
        DB  00h, 00h, 65h, 00h                                    ; 1000:03e2
        DW  OFFSET LAB_1000_0d70
        DB  00h, 00h, 77h, 00h                                    ; 1000:03e8
        DW  OFFSET LAB_1000_0575
        DB  00h, 00h, 89h, 00h                                    ; 1000:03ee
        DW  OFFSET LAB_1000_03fa
        DB  00h, 00h, 9Bh, 00h                                    ; 1000:03f4
        DW  OFFSET LAB_1000_0428

LAB_1000_03fa:
        call_script _script_03fd                        ; 1000:03fa

; 1000:0425
LAB_1000_0425:
        JMP NEAR PTR FUN_1000_6c8c                      ; 1000:0425
LAB_1000_0428:
        call_script _script_042b                        ; 1000:0428

; 1000:0489
LAB_1000_0489:
        CALL FUN_1000_0b45                              ; 1000:0489
        JZ SHORT LAB_1000_0489                          ; 1000:048c
        MOV BYTE PTR DS:[0A26Eh], 1h                    ; 1000:048e
        JMP SHORT LAB_1000_04a0                         ; 1000:0493
; 1000:0495
        DB  90h                                         ; 1000:0495  .


; ------------------------------------------------------------
; 1000:0496
FUN_1000_0496:
        MOV DS, WORD PTR CS:[relocated_ds]              ; 1000:0496
        MOV BYTE PTR DS:[0A26Eh], 0                     ; 1000:049b
; 1000:04a0
LAB_1000_04a0:
        CALL FUN_1000_5e7f                              ; 1000:04a0
        MOV AX, 0                                       ; 1000:04a3
        MOV ES, AX                                      ; 1000:04a6
        MOV AX, DS:[saved_int1c_offset]                 ; 1000:04a8
        MOV ES:[70h], AX                                ; 1000:04ab
        MOV AX, DS:[saved_int1c_segment]                ; 1000:04af
        MOV ES:[72h], AX                                ; 1000:04b2
        MOV AX, CS:[relocated_ds]                       ; 1000:04b6
        MOV DS, AX                                      ; 1000:04ba
        MOV ES, AX                                      ; 1000:04bc
        MOV AX, 3h                                      ; 1000:04be
        INT 10h                                         ; 1000:04c1
        MOV DS, WORD PTR CS:[psp_seg]                   ; 1000:04c3
        JMP DWORD PTR CS:[exit_vector]                  ; 1000:04c8

; ------------------------------------------------------------
; 1000:04cd
FUN_1000_04cd:
        MOV SI, 7h                                      ; 1000:04cd
; 1000:04d0
LAB_1000_04d0:
        PUSH SI                                         ; 1000:04d0
        call_script _script_04d4                        ; 1000:04d1

; 1000:04ef
LAB_1000_04ef:
        CALL FUN_1000_0562                              ; 1000:04ef
        call_script _script_04f5                        ; 1000:04f2

; 1000:051d
LAB_1000_051d:
        POP SI                                          ; 1000:051d
; 1000:051e
LAB_1000_051e:
        INC WORD PTR DS:[rng_seed]                      ; 1000:051e
        CALL FUN_1000_0b45                              ; 1000:0522
        JZ SHORT LAB_1000_051e                          ; 1000:0525
        CMP AL, 6h                                      ; 1000:0527
        JZ SHORT LAB_1000_04d0                          ; 1000:0529
        CMP AL, 0Dh                                     ; 1000:052b
        JZ SHORT LAB_1000_055f                          ; 1000:052d
        CMP AL, 8h                                      ; 1000:052f
        JNZ SHORT LAB_1000_053c                         ; 1000:0531
; CMP SI, WORD PTR 7h  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0FEh, 07h, 00h                         ; 1000:0533
        JZ SHORT LAB_1000_051e                          ; 1000:0537
        DEC SI                                          ; 1000:0539
        JMP SHORT LAB_1000_051e                         ; 1000:053a
; 1000:053c
LAB_1000_053c:
; CMP SI, WORD PTR 7h  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0FEh, 07h, 00h                         ; 1000:053c
        JZ SHORT LAB_1000_0546                          ; 1000:0540
        CMP AL, 20h                                     ; 1000:0542
        JZ SHORT LAB_1000_0550                          ; 1000:0544
; 1000:0546
LAB_1000_0546:
        AND AL, 0DFh                                    ; 1000:0546
        CMP AL, 41h                                     ; 1000:0548
        JC SHORT LAB_1000_051e                          ; 1000:054a
        CMP AL, 5Ah                                     ; 1000:054c
        JA SHORT LAB_1000_051e                          ; 1000:054e
; 1000:0550
LAB_1000_0550:
        MOV BYTE PTR [SI], AL                           ; 1000:0550
        INC SI                                          ; 1000:0552
; CMP SI, WORD PTR 0Ah  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0FEh, 0Ah, 00h                         ; 1000:0553
        JC SHORT LAB_1000_055c                          ; 1000:0557
        JMP NEAR PTR FUN_1000_04cd                      ; 1000:0559
; 1000:055c
LAB_1000_055c:
        JMP NEAR PTR LAB_1000_04d0                      ; 1000:055c
; 1000:055f
LAB_1000_055f:
        JMP NEAR PTR FUN_1000_0166                      ; 1000:055f

; ------------------------------------------------------------
; 1000:0562
FUN_1000_0562:
        MOV AL, DS:[initials]                           ; 1000:0562
        CALL FUN_1000_5577                              ; 1000:0565
        MOV AL, DS:[8h]                                 ; 1000:0568
        CALL FUN_1000_5577                              ; 1000:056b
        MOV AL, DS:[9h]                                 ; 1000:056e
        CALL FUN_1000_5577                              ; 1000:0571
        RET                                             ; 1000:0574
LAB_1000_0575:
        CMP BYTE PTR DS:[initials], 20h                 ; 1000:0575
        JNZ SHORT LAB_1000_057f                         ; 1000:057a
        JMP NEAR PTR FUN_1000_04cd                      ; 1000:057c
; 1000:057f
LAB_1000_057f:
        CALL FUN_1000_0d60                              ; 1000:057f
        JMP NEAR PTR FUN_1000_1473                      ; 1000:0582

; ------------------------------------------------------------
; 1000:0585
FUN_1000_0585:
        PUSH ES                                         ; 1000:0585
        XOR AX, AX                                      ; 1000:0586
        MOV ES, AX                                      ; 1000:0588
        MOV CX, 4h                                      ; 1000:058a
; 1000:058d
LAB_1000_058d:
        AND BYTE PTR DS:[com_index], 3h                 ; 1000:058d
        MOV BL, BYTE PTR DS:[com_index]                 ; 1000:0592
        XOR BH, BH                                      ; 1000:0596
        SHL BX, 1h                                      ; 1000:0598
        MOV AX, WORD PTR ES:[BX + 400h]                 ; 1000:059a
; CMP AX, WORD PTR 0  (opcode 3D, which TASM SMART encodes as 83)
        DB  3Dh, 00h, 00h                               ; 1000:059f
        JNZ SHORT LAB_1000_05b6                         ; 1000:05a2
        INC BYTE PTR DS:[com_index]                     ; 1000:05a4
        AND BYTE PTR DS:[com_index], 3h                 ; 1000:05a8
        LOOP LAB_1000_058d                              ; 1000:05ad
        POP ES                                          ; 1000:05af
        MOV BYTE PTR DS:[player_count], 1h              ; 1000:05b0
        RET                                             ; 1000:05b5
; 1000:05b6
LAB_1000_05b6:
        POP ES                                          ; 1000:05b6
        MOV DS:[uart_base], AX                          ; 1000:05b7
        MOV BYTE PTR DS:[serial_dirty], 1h              ; 1000:05ba
        RET                                             ; 1000:05bf
LAB_1000_05c0:
        MOV BYTE PTR DS:[setup_cursor], 0               ; 1000:05c0
; 1000:05c5
LAB_1000_05c5:
        CALL FUN_1000_0585                              ; 1000:05c5
        MOV AL, DS:[setup_cursor]                       ; 1000:05c8
        MOV AH, 6h                                      ; 1000:05cb
        MUL AH                                          ; 1000:05cd
        MOV SI, OFFSET menu_records                                    ; 1000:05cf
        ADD SI, AX                                      ; 1000:05d2
        MOV AX, WORD PTR CS:[SI]                        ; 1000:05d4
        MOV DS:[91h], AX                                ; 1000:05d7
        MOV AX, WORD PTR CS:[SI + 2h]                   ; 1000:05da
        MOV DS:[93h], AX                                ; 1000:05de
        call_script _script_05e4                        ; 1000:05e1

; 1000:0602
LAB_1000_0602:
        CMP BYTE PTR DS:[player_count], 1h              ; 1000:0602
        JZ SHORT LAB_1000_060c                          ; 1000:0607
        JMP NEAR PTR FUN_1000_08c8                      ; 1000:0609
; 1000:060c
LAB_1000_060c:
        call_script _script_060f                        ; 1000:060c

; 1000:0641
LAB_1000_0641:
        CALL FUN_1000_0830                              ; 1000:0641
        call_script _script_0647                        ; 1000:0644

; 1000:0663
LAB_1000_0663:
        MOV AL, DS:[player_handicap]                    ; 1000:0663
        CALL FUN_1000_0882                              ; 1000:0666
        call_script _script_066c                        ; 1000:0669

; 1000:068a
LAB_1000_068a:
        MOV AL, DS:[computer_handicap]                  ; 1000:068a
        CALL FUN_1000_0882                              ; 1000:068d
        call_script _script_0693                        ; 1000:0690

; 1000:06ae
LAB_1000_06ae:
        MOV AL, DS:[computer_speed]                     ; 1000:06ae
        CALL FUN_1000_07ef                              ; 1000:06b1
        call_script _script_06b7                        ; 1000:06b4

; 1000:06dc
LAB_1000_06dc:
        MOV AL, DS:[computer_bases]                     ; 1000:06dc
        ADD AL, 31h                                     ; 1000:06df
        CALL FUN_1000_5577                              ; 1000:06e1
        call_script _script_06e7                        ; 1000:06e4

; 1000:0701
LAB_1000_0701:
        MOV AL, DS:[playing_speed]                      ; 1000:0701
        CALL FUN_1000_07ef                              ; 1000:0704
        MOV BX, 8Eh                                     ; 1000:0707
        CALL FUN_1000_580c                              ; 1000:070a
        CALL FUN_1000_0bbe                              ; 1000:070d
; 1000:0710
LAB_1000_0710:
        INC WORD PTR DS:[rng_seed]                      ; 1000:0710
        CALL FUN_1000_0b45                              ; 1000:0714
        JZ SHORT LAB_1000_0710                          ; 1000:0717
        CMP AL, 6h                                      ; 1000:0719
        JZ SHORT LAB_1000_0732                          ; 1000:071b
        CALL FUN_1000_0b07                              ; 1000:071d
        JNZ SHORT LAB_1000_0735                         ; 1000:0720
        INC BYTE PTR DS:[setup_cursor]                  ; 1000:0722
        CMP BYTE PTR DS:[setup_cursor], 7h              ; 1000:0726
        JC SHORT LAB_1000_0732                          ; 1000:072b
        MOV BYTE PTR DS:[setup_cursor], 0               ; 1000:072d
; 1000:0732
LAB_1000_0732:
        JMP NEAR PTR LAB_1000_05c5                      ; 1000:0732
; 1000:0735
LAB_1000_0735:
        CALL FUN_1000_0b0e                              ; 1000:0735
        JNZ SHORT LAB_1000_074a                         ; 1000:0738
        DEC BYTE PTR DS:[setup_cursor]                  ; 1000:073a
        CMP BYTE PTR DS:[setup_cursor], 0FFh            ; 1000:073e
        JNZ SHORT LAB_1000_074a                         ; 1000:0743
        MOV BYTE PTR DS:[setup_cursor], 6h              ; 1000:0745
; 1000:074a
LAB_1000_074a:
        CMP AL, 0Dh                                     ; 1000:074a
        JNZ SHORT LAB_1000_078f                         ; 1000:074c
        CMP BYTE PTR DS:[setup_cursor], 0               ; 1000:074e
        JNZ SHORT LAB_1000_0760                         ; 1000:0753
        CALL FUN_1000_0b15                              ; 1000:0755
        MOV BYTE PTR DS:[setup_cursor], 0               ; 1000:0758
        JMP SHORT LAB_1000_07c1                         ; 1000:075d
; 1000:075f
        DB  90h                                         ; 1000:075f  .

; 1000:0760
LAB_1000_0760:
        CMP BYTE PTR DS:[setup_cursor], 1h              ; 1000:0760
        JNZ SHORT LAB_1000_077a                         ; 1000:0765
        MOV AL, DS:[mode_bits]                          ; 1000:0767
        AND BYTE PTR DS:[mode_bits], 0FCh               ; 1000:076a
        INC AL                                          ; 1000:076f
        AND AL, 3h                                      ; 1000:0771
        OR BYTE PTR DS:[mode_bits], AL                  ; 1000:0773
        JMP SHORT LAB_1000_07c1                         ; 1000:0777
; 1000:0779
        DB  90h                                         ; 1000:0779  .

; 1000:077a
LAB_1000_077a:
        CMP BYTE PTR DS:[setup_cursor], 2h              ; 1000:077a
        JNZ SHORT LAB_1000_0792                         ; 1000:077f
        SUB BYTE PTR DS:[player_handicap], 2h           ; 1000:0781
        AND BYTE PTR DS:[player_handicap], 3h           ; 1000:0786
        INC BYTE PTR DS:[player_handicap]               ; 1000:078b
; 1000:078f
LAB_1000_078f:
        JMP SHORT LAB_1000_07c1                         ; 1000:078f
; 1000:0791
        DB  90h                                         ; 1000:0791  .

; 1000:0792
LAB_1000_0792:
        CMP BYTE PTR DS:[setup_cursor], 3h              ; 1000:0792
        JNZ SHORT LAB_1000_07aa                         ; 1000:0797
        SUB BYTE PTR DS:[computer_handicap], 2h         ; 1000:0799
        AND BYTE PTR DS:[computer_handicap], 3h         ; 1000:079e
        INC BYTE PTR DS:[computer_handicap]             ; 1000:07a3
        JMP SHORT LAB_1000_07c1                         ; 1000:07a7
; 1000:07a9
        DB  90h                                         ; 1000:07a9  .

; 1000:07aa
LAB_1000_07aa:
        CMP BYTE PTR DS:[setup_cursor], 4h              ; 1000:07aa
        JNZ SHORT LAB_1000_07c4                         ; 1000:07af
        INC BYTE PTR DS:[computer_speed]                ; 1000:07b1
        CMP BYTE PTR DS:[computer_speed], 4h            ; 1000:07b5
        JC SHORT LAB_1000_07c1                          ; 1000:07ba
        MOV BYTE PTR DS:[computer_speed], 0             ; 1000:07bc
; 1000:07c1
LAB_1000_07c1:
        JMP NEAR PTR LAB_1000_05c5                      ; 1000:07c1
; 1000:07c4
LAB_1000_07c4:
        CMP BYTE PTR DS:[setup_cursor], 5h              ; 1000:07c4
        JNZ SHORT LAB_1000_07dd                         ; 1000:07c9
        INC BYTE PTR DS:[computer_bases]                ; 1000:07cb
        CMP BYTE PTR DS:[computer_bases], 3h            ; 1000:07cf
        JC SHORT LAB_1000_07c1                          ; 1000:07d4
        MOV BYTE PTR DS:[computer_bases], 0             ; 1000:07d6
        JMP SHORT LAB_1000_07c1                         ; 1000:07db
; 1000:07dd
LAB_1000_07dd:
        INC BYTE PTR DS:[playing_speed]                 ; 1000:07dd
        CMP BYTE PTR DS:[playing_speed], 4h             ; 1000:07e1
        JC SHORT LAB_1000_07c1                          ; 1000:07e6
        MOV BYTE PTR DS:[playing_speed], 0              ; 1000:07e8
        JMP SHORT LAB_1000_07c1                         ; 1000:07ed

; ------------------------------------------------------------
; 1000:07ef
FUN_1000_07ef:
        AND AL, AL                                      ; 1000:07ef
        JNZ SHORT LAB_1000_07ff                         ; 1000:07f1
        call_script _script_07f6                        ; 1000:07f3

; 1000:07fe
LAB_1000_07fe:
        RET                                             ; 1000:07fe
; 1000:07ff
LAB_1000_07ff:
        DEC AL                                          ; 1000:07ff
        JNZ SHORT LAB_1000_0811                         ; 1000:0801
        call_script _script_0806                        ; 1000:0803

; 1000:0810
LAB_1000_0810:
        RET                                             ; 1000:0810
; 1000:0811
LAB_1000_0811:
        DEC AL                                          ; 1000:0811
        JNZ SHORT LAB_1000_0821                         ; 1000:0813
        call_script _script_0818                        ; 1000:0815

; 1000:0820
LAB_1000_0820:
        RET                                             ; 1000:0820
; 1000:0821
LAB_1000_0821:
        call_script _script_0824                        ; 1000:0821

; 1000:082f
LAB_1000_082f:
        RET                                             ; 1000:082f

; ------------------------------------------------------------
; 1000:0830
FUN_1000_0830:
        MOV AL, DS:[mode_bits]                          ; 1000:0830
        AND AL, 1h                                      ; 1000:0833
        JNZ SHORT LAB_1000_0846                         ; 1000:0835
        call_script _script_083a                        ; 1000:0837

; 1000:0844
LAB_1000_0844:
        JMP SHORT LAB_1000_0854                         ; 1000:0844
; 1000:0846
LAB_1000_0846:
        call_script _script_0849                        ; 1000:0846

; 1000:0854
LAB_1000_0854:
        MOV AL, DS:[mode_bits]                          ; 1000:0854
        AND AL, 2h                                      ; 1000:0857
        JNZ SHORT LAB_1000_086f                         ; 1000:0859
        call_script _script_085e                        ; 1000:085b

; 1000:086e
LAB_1000_086e:
        RET                                             ; 1000:086e
; 1000:086f
LAB_1000_086f:
        call_script _script_0872                        ; 1000:086f

; 1000:0881
LAB_1000_0881:
        RET                                             ; 1000:0881

; ------------------------------------------------------------
; 1000:0882
FUN_1000_0882:
        DEC AL                                          ; 1000:0882
        JNZ SHORT LAB_1000_0894                         ; 1000:0884
        call_script _script_0889                        ; 1000:0886

; 1000:0893
LAB_1000_0893:
        RET                                             ; 1000:0893
; 1000:0894
LAB_1000_0894:
        DEC AL                                          ; 1000:0894
        JNZ SHORT LAB_1000_08a6                         ; 1000:0896
        call_script _script_089b                        ; 1000:0898

; 1000:08a5
LAB_1000_08a5:
        RET                                             ; 1000:08a5
; 1000:08a6
LAB_1000_08a6:
        DEC AL                                          ; 1000:08a6
        JNZ SHORT LAB_1000_08b8                         ; 1000:08a8
        call_script _script_08ad                        ; 1000:08aa

; 1000:08b7
LAB_1000_08b7:
        RET                                             ; 1000:08b7
; 1000:08b8
LAB_1000_08b8:
        call_script _script_08bb                        ; 1000:08b8

; 1000:08c7
LAB_1000_08c7:
        RET                                             ; 1000:08c7

; ------------------------------------------------------------
; 1000:08c8
FUN_1000_08c8:
        call_script _script_08cb                        ; 1000:08c8

; 1000:08fa
LAB_1000_08fa:
        CALL FUN_1000_0830                              ; 1000:08fa
        call_script _script_0900                        ; 1000:08fd

; 1000:0907
LAB_1000_0907:
        call_script _script_090a                        ; 1000:0907

; 1000:0923
LAB_1000_0923:
        MOV AL, DS:[player_handicap]                    ; 1000:0923
        CALL FUN_1000_0882                              ; 1000:0926
        call_script _script_092c                        ; 1000:0929

; 1000:0942
LAB_1000_0942:
        CALL FUN_1000_0c6a                              ; 1000:0942
        call_script _script_0948                        ; 1000:0945

; 1000:0961
LAB_1000_0961:
        MOV AL, DS:[com_index]                          ; 1000:0961
        ADD AL, 31h                                     ; 1000:0964
        CALL FUN_1000_5577                              ; 1000:0966
        call_script _script_096c                        ; 1000:0969

; 1000:0973
LAB_1000_0973:
        MOV AL, DS:[0A8h]                               ; 1000:0973
        CALL FUN_1000_0c52                              ; 1000:0976
        MOV AL, DS:[uart_base]                          ; 1000:0979
        CALL FUN_1000_0c52                              ; 1000:097c
        call_script _script_0982                        ; 1000:097f

; 1000:099b
LAB_1000_099b:
        MOV AL, DS:[link_type]                          ; 1000:099b
        AND AL, AL                                      ; 1000:099e
        JNZ SHORT LAB_1000_09bc                         ; 1000:09a0
        call_script _script_09a5                        ; 1000:09a2

; 1000:09b9
LAB_1000_09b9:
        JMP SHORT LAB_1000_09ce                         ; 1000:09b9
; 1000:09bb
        DB  90h                                         ; 1000:09bb  .

; 1000:09bc
LAB_1000_09bc:
        call_script _script_09bf                        ; 1000:09bc

; 1000:09ce
LAB_1000_09ce:
        call_script _script_09d1                        ; 1000:09ce

; 1000:09f1
LAB_1000_09f1:
        TEST BYTE PTR DS:[mode_bits], 0Ch               ; 1000:09f1
        MOV AL, 30h                                     ; 1000:09f6
        JZ SHORT LAB_1000_0a05                          ; 1000:09f8
        INC AL                                          ; 1000:09fa
        TEST BYTE PTR DS:[mode_bits], 8h                ; 1000:09fc
        JZ SHORT LAB_1000_0a05                          ; 1000:0a01
        INC AL                                          ; 1000:0a03
; 1000:0a05
LAB_1000_0a05:
        CALL FUN_1000_5577                              ; 1000:0a05
        call_script _script_0a0b                        ; 1000:0a08

; 1000:0a25
LAB_1000_0a25:
        MOV AL, DS:[playing_speed]                      ; 1000:0a25
        CALL FUN_1000_07ef                              ; 1000:0a28
        MOV BX, 8Eh                                     ; 1000:0a2b
        CALL FUN_1000_580c                              ; 1000:0a2e
        CALL FUN_1000_0bbe                              ; 1000:0a31
; 1000:0a34
LAB_1000_0a34:
        INC WORD PTR DS:[rng_seed]                      ; 1000:0a34
        CALL FUN_1000_0b45                              ; 1000:0a38
        JZ SHORT LAB_1000_0a34                          ; 1000:0a3b
        CMP AL, 6h                                      ; 1000:0a3d
        JZ SHORT LAB_1000_0a80                          ; 1000:0a3f
        MOV BL, 8h                                      ; 1000:0a41
        CALL FUN_1000_0b07                              ; 1000:0a43
        JNZ SHORT LAB_1000_0a57                         ; 1000:0a46
        INC BYTE PTR DS:[setup_cursor]                  ; 1000:0a48
        CMP BYTE PTR DS:[setup_cursor], BL              ; 1000:0a4c
        JC SHORT LAB_1000_0a57                          ; 1000:0a50
        MOV BYTE PTR DS:[setup_cursor], 0               ; 1000:0a52
; 1000:0a57
LAB_1000_0a57:
        CALL FUN_1000_0b0e                              ; 1000:0a57
        JNZ SHORT LAB_1000_0a6d                         ; 1000:0a5a
        DEC BYTE PTR DS:[setup_cursor]                  ; 1000:0a5c
        CMP BYTE PTR DS:[setup_cursor], 0FFh            ; 1000:0a60
        JNZ SHORT LAB_1000_0a6d                         ; 1000:0a65
        DEC BL                                          ; 1000:0a67
        MOV BYTE PTR DS:[setup_cursor], BL              ; 1000:0a69
; 1000:0a6d
LAB_1000_0a6d:
        CMP AL, 0Dh                                     ; 1000:0a6d
        JNZ SHORT LAB_1000_0a80                         ; 1000:0a6f
        MOV AL, DS:[setup_cursor]                       ; 1000:0a71
        AND AL, AL                                      ; 1000:0a74
        JNZ SHORT LAB_1000_0a83                         ; 1000:0a76
        CALL FUN_1000_0b15                              ; 1000:0a78
        MOV BYTE PTR DS:[setup_cursor], 0               ; 1000:0a7b
; 1000:0a80
LAB_1000_0a80:
        JMP NEAR PTR LAB_1000_05c5                      ; 1000:0a80
; 1000:0a83
LAB_1000_0a83:
        DEC AL                                          ; 1000:0a83
        JNZ SHORT LAB_1000_0a9a                         ; 1000:0a85
        MOV AL, DS:[mode_bits]                          ; 1000:0a87
        AND BYTE PTR DS:[mode_bits], 0FCh               ; 1000:0a8a
        INC AL                                          ; 1000:0a8f
        AND AL, 3h                                      ; 1000:0a91
        OR BYTE PTR DS:[mode_bits], AL                  ; 1000:0a93
        JMP NEAR PTR LAB_1000_05c5                      ; 1000:0a97
; 1000:0a9a
LAB_1000_0a9a:
        DEC AL                                          ; 1000:0a9a
        JNZ SHORT LAB_1000_0ab2                         ; 1000:0a9c
        DEC BYTE PTR DS:[player_handicap]               ; 1000:0a9e
        DEC BYTE PTR DS:[player_handicap]               ; 1000:0aa2
        AND BYTE PTR DS:[player_handicap], 3h           ; 1000:0aa6
        INC BYTE PTR DS:[player_handicap]               ; 1000:0aab
        JMP SHORT LAB_1000_0af2                         ; 1000:0aaf
; 1000:0ab1
        DB  90h                                         ; 1000:0ab1  .

; 1000:0ab2
LAB_1000_0ab2:
        DEC AL                                          ; 1000:0ab2
        JNZ SHORT LAB_1000_0ac7                         ; 1000:0ab4
        MOV BYTE PTR DS:[serial_dirty], 1h              ; 1000:0ab6
        INC BYTE PTR DS:[baud_index]                    ; 1000:0abb
        AND BYTE PTR DS:[baud_index], 7h                ; 1000:0abf
        JMP SHORT LAB_1000_0af2                         ; 1000:0ac4
; 1000:0ac6
        DB  90h                                         ; 1000:0ac6  .

; 1000:0ac7
LAB_1000_0ac7:
        DEC AL                                          ; 1000:0ac7
        JNZ SHORT LAB_1000_0ada                         ; 1000:0ac9
        MOV BYTE PTR DS:[serial_dirty], 1h              ; 1000:0acb
        INC BYTE PTR DS:[com_index]                     ; 1000:0ad0
        CALL FUN_1000_0585                              ; 1000:0ad4
        JMP SHORT LAB_1000_0af2                         ; 1000:0ad7
; 1000:0ad9
        DB  90h                                         ; 1000:0ad9  .

; 1000:0ada
LAB_1000_0ada:
        DEC AL                                          ; 1000:0ada
        JNZ SHORT LAB_1000_0aeb                         ; 1000:0adc
        AND BYTE PTR DS:[link_type], 1h                 ; 1000:0ade
        XOR BYTE PTR DS:[link_type], 1h                 ; 1000:0ae3
        JMP SHORT LAB_1000_0af2                         ; 1000:0ae8
; 1000:0aea
        DB  90h                                         ; 1000:0aea  .

; 1000:0aeb
LAB_1000_0aeb:
        DEC AL                                          ; 1000:0aeb
        JNZ SHORT LAB_1000_0af5                         ; 1000:0aed
        CALL FUN_1000_0b28                              ; 1000:0aef
; 1000:0af2
LAB_1000_0af2:
        JMP NEAR PTR LAB_1000_05c5                      ; 1000:0af2
; 1000:0af5
LAB_1000_0af5:
        INC BYTE PTR DS:[playing_speed]                 ; 1000:0af5
        CMP BYTE PTR DS:[playing_speed], 4h             ; 1000:0af9
        JC SHORT LAB_1000_0af2                          ; 1000:0afe
        MOV BYTE PTR DS:[playing_speed], 0              ; 1000:0b00
        JMP SHORT LAB_1000_0af2                         ; 1000:0b05

; ------------------------------------------------------------
; 1000:0b07
FUN_1000_0b07:
        CMP AL, 2Bh                                     ; 1000:0b07
        JZ SHORT LAB_1000_0b0d                          ; 1000:0b09
        CMP AL, 0D0h                                    ; 1000:0b0b
; 1000:0b0d
LAB_1000_0b0d:
        RET                                             ; 1000:0b0d

; ------------------------------------------------------------
; 1000:0b0e
FUN_1000_0b0e:
        CMP AL, 2Dh                                     ; 1000:0b0e
        JZ SHORT LAB_1000_0b14                          ; 1000:0b10
        CMP AL, 0C8h                                    ; 1000:0b12
; 1000:0b14
LAB_1000_0b14:
        RET                                             ; 1000:0b14

; ------------------------------------------------------------
; 1000:0b15
FUN_1000_0b15:
        CMP BYTE PTR DS:[player_count], 1h              ; 1000:0b15
        JZ SHORT LAB_1000_0b22                          ; 1000:0b1a
        MOV BYTE PTR DS:[player_count], 1h              ; 1000:0b1c
        RET                                             ; 1000:0b21
; 1000:0b22
LAB_1000_0b22:
        MOV BYTE PTR DS:[player_count], 2h              ; 1000:0b22
        RET                                             ; 1000:0b27

; ------------------------------------------------------------
; 1000:0b28
FUN_1000_0b28:
        MOV AL, DS:[mode_bits]                          ; 1000:0b28
        AND AL, 0Ch                                     ; 1000:0b2b
        JNZ SHORT LAB_1000_0b35                         ; 1000:0b2d
        OR BYTE PTR DS:[mode_bits], 4h                  ; 1000:0b2f
        RET                                             ; 1000:0b34
; 1000:0b35
LAB_1000_0b35:
        CMP AL, 4h                                      ; 1000:0b35
        JNZ SHORT LAB_1000_0b3f                         ; 1000:0b37
        OR BYTE PTR DS:[mode_bits], 8h                  ; 1000:0b39
        RET                                             ; 1000:0b3e
; 1000:0b3f
LAB_1000_0b3f:
        AND BYTE PTR DS:[mode_bits], 0F3h               ; 1000:0b3f
        RET                                             ; 1000:0b44

; ------------------------------------------------------------
; 1000:0b45
FUN_1000_0b45:
        MOV AH, 1h                                      ; 1000:0b45
        INT 16h                                         ; 1000:0b47
        MOV AL, 0                                       ; 1000:0b49
        JZ SHORT LAB_1000_0bae                          ; 1000:0b4b
        MOV AH, 0                                       ; 1000:0b4d
        INT 16h                                         ; 1000:0b4f
        CMP AL, 1Bh                                     ; 1000:0b51
        JNZ SHORT LAB_1000_0b63                         ; 1000:0b53
        MOV BYTE PTR DS:[instructions_seen], 1h         ; 1000:0b55
        MOV BYTE PTR DS:[pause_mask], 0                 ; 1000:0b5a
        JMP WORD PTR DS:[jump_target]                   ; 1000:0b5f
; 1000:0b63
LAB_1000_0b63:
        CMP AH, 52h                                     ; 1000:0b63
        JZ SHORT LAB_1000_0b71                          ; 1000:0b66
        CMP AH, 53h                                     ; 1000:0b68
        JZ SHORT LAB_1000_0b71                          ; 1000:0b6b
        CMP AL, 0                                       ; 1000:0b6d
        JNZ SHORT LAB_1000_0b76                         ; 1000:0b6f
; 1000:0b71
LAB_1000_0b71:
        OR AH, 80h                                      ; 1000:0b71
        MOV AL, AH                                      ; 1000:0b74
; 1000:0b76
LAB_1000_0b76:
        CMP AL, 13h                                     ; 1000:0b76
        JNZ SHORT LAB_1000_0b81                         ; 1000:0b78
        XOR BYTE PTR DS:[speaker], 3h                   ; 1000:0b7a
        JMP SHORT FUN_1000_0b45                         ; 1000:0b7f
; 1000:0b81
LAB_1000_0b81:
        CMP AL, 4h                                      ; 1000:0b81
        JNZ SHORT LAB_1000_0b85                         ; 1000:0b83
; 1000:0b85
LAB_1000_0b85:
        CMP AL, 6h                                      ; 1000:0b85
        JNZ SHORT LAB_1000_0ba0                         ; 1000:0b87
        CMP WORD PTR DS:[font_pointer], WORD PTR 28CDh  ; 1000:0b89
        MOV WORD PTR DS:[font_pointer], 28CDh           ; 1000:0b8f
        JNZ SHORT LAB_1000_0b9d                         ; 1000:0b95
        MOV WORD PTR DS:[font_pointer], 311Dh           ; 1000:0b97
; 1000:0b9d
LAB_1000_0b9d:
        AND AL, AL                                      ; 1000:0b9d
        RET                                             ; 1000:0b9f
; 1000:0ba0
LAB_1000_0ba0:
        CMP AL, 10h                                     ; 1000:0ba0
        JNZ SHORT LAB_1000_0bae                         ; 1000:0ba2
        XOR BYTE PTR DS:[palette], 1h                   ; 1000:0ba4
        CALL FUN_1000_0baf                              ; 1000:0ba9
        JMP SHORT FUN_1000_0b45                         ; 1000:0bac
; 1000:0bae
LAB_1000_0bae:
        RET                                             ; 1000:0bae

; ------------------------------------------------------------
; 1000:0baf
; CGA palette. The body is _set_palette in palette.c.
; AX and BX are restored. start and FUN_1000_0b45 call this
; label. poll_key calls _set_palette directly.
FUN_1000_0baf:
        PUSH AX
        PUSH BX
        CALL _set_palette
        POP BX
        POP AX
        RET

; ------------------------------------------------------------
; 1000:0bbe
FUN_1000_0bbe:
        call_script _script_0bc1                        ; 1000:0bbe

; 1000:0bec
LAB_1000_0bec:
        MOV AL, 1h                                      ; 1000:0bec

; ------------------------------------------------------------
; 1000:0bee
FUN_1000_0bee:
        PUSH AX                                         ; 1000:0bee
        call_script _script_0bf2                        ; 1000:0bef

; 1000:0c17
LAB_1000_0c17:
        POP AX                                          ; 1000:0c17
        AND AL, AL                                      ; 1000:0c18
        JNZ SHORT LAB_1000_0c2e                         ; 1000:0c1a
        call_script _script_0c1f                        ; 1000:0c1c

; 1000:0c2b
LAB_1000_0c2b:
        JMP SHORT LAB_1000_0c3d                         ; 1000:0c2b
; 1000:0c2d
        DB  90h                                         ; 1000:0c2d  .

; 1000:0c2e
LAB_1000_0c2e:
        call_script _script_0c31                        ; 1000:0c2e

; 1000:0c3d
LAB_1000_0c3d:
        call_script _script_0c40                        ; 1000:0c3d

; 1000:0c4b
LAB_1000_0c4b:
        RET                                             ; 1000:0c4b

; ------------------------------------------------------------
; 1000:0c4c
FUN_1000_0c4c:
        CLI                                             ; 1000:0c4c
        CALL FUN_1000_5f7b                              ; 1000:0c4d
        STI                                             ; 1000:0c50
        RET                                             ; 1000:0c51

; ------------------------------------------------------------
; 1000:0c52
FUN_1000_0c52:
        PUSH AX                                         ; 1000:0c52
        SHR AL, 1h                                      ; 1000:0c53
        SHR AL, 1h                                      ; 1000:0c55
        SHR AL, 1h                                      ; 1000:0c57
        SHR AL, 1h                                      ; 1000:0c59
        CALL thunk_FUN_1000_5577                        ; 1000:0c5b
        POP AX                                          ; 1000:0c5e
; 1000:0c5f
thunk_FUN_1000_5577:
        AND AL, 0Fh                                     ; 1000:0c5f
        ADD AL, 90h                                     ; 1000:0c61
        DAA                                             ; 1000:0c63
        ADC AL, 40h                                     ; 1000:0c64
        DAA                                             ; 1000:0c66
        JMP NEAR PTR FUN_1000_5577                      ; 1000:0c67

; ------------------------------------------------------------
; 1000:0c6a
FUN_1000_0c6a:
        MOV AL, DS:[baud_index]                         ; 1000:0c6a
        AND AL, 7h                                      ; 1000:0c6d
        MOV AH, 5h                                      ; 1000:0c6f
        MUL AH                                          ; 1000:0c71
        MOV BX, 0A9h                                    ; 1000:0c73
        ADD BX, AX                                      ; 1000:0c76
        CALL FUN_1000_580c                              ; 1000:0c78
        RET                                             ; 1000:0c7b

; ------------------------------------------------------------
; 1000:0c7c
FUN_1000_0c7c:
        MOV AL, DS:[pic_mask]
        OUT 21h, AL
        RET

FUN_1000_0d60:
        CMP BYTE PTR DS:[serial_dirty], 0               ; 1000:0d60
        JZ SHORT LAB_1000_0d6a                          ; 1000:0d65
        CALL FUN_1000_5dd6                              ; 1000:0d67
; 1000:0d6a
LAB_1000_0d6a:
        MOV BYTE PTR DS:[serial_dirty], 0               ; 1000:0d6a
        RET                                             ; 1000:0d6f
LAB_1000_0d70:
        call_script _script_0d73                        ; 1000:0d70

; 1000:0d7b
LAB_1000_0d7b:
        CALL FUN_1000_0d60                              ; 1000:0d7b
        MOV BYTE PTR DS:[0A340h], 0FFh                  ; 1000:0d7e
        CALL FUN_1000_0c4c                              ; 1000:0d83
        CALL FUN_1000_0dbd                              ; 1000:0d86
; 1000:0d89
LAB_1000_0d89:
        CALL FUN_1000_0f85                              ; 1000:0d89
        CALL FUN_1000_5e8c                              ; 1000:0d8c
        JC SHORT LAB_1000_0d97                          ; 1000:0d8f
        MOV BX, 9Bh                                     ; 1000:0d91
        CALL FUN_1000_0e91                              ; 1000:0d94
; 1000:0d97
LAB_1000_0d97:
        CALL FUN_1000_0b45                              ; 1000:0d97
        JZ SHORT LAB_1000_0d89                          ; 1000:0d9a
        CMP AL, 0Dh                                     ; 1000:0d9c
        JNZ SHORT LAB_1000_0db2                         ; 1000:0d9e
        CALL FUN_1000_5ed7                              ; 1000:0da0
        MOV AL, 0Dh                                     ; 1000:0da3
        JC SHORT LAB_1000_0db2                          ; 1000:0da5
        MOV BX, 0A0h                                    ; 1000:0da7
        CALL FUN_1000_0e91                              ; 1000:0daa
        CALL FUN_1000_5eb8                              ; 1000:0dad
        MOV AL, 0Ah                                     ; 1000:0db0
; 1000:0db2
LAB_1000_0db2:
        MOV BX, 0A0h                                    ; 1000:0db2
        CALL FUN_1000_0e91                              ; 1000:0db5
        CALL FUN_1000_5eb8                              ; 1000:0db8
        JMP SHORT LAB_1000_0d89                         ; 1000:0dbb

; ------------------------------------------------------------
; 1000:0dbd
FUN_1000_0dbd:
        MOV BYTE PTR DS:[9Bh], 0                        ; 1000:0dbd
        MOV BYTE PTR DS:[9Ch], 0                        ; 1000:0dc2
        MOV BYTE PTR DS:[0A0h], 0                       ; 1000:0dc7
        MOV BYTE PTR DS:[0A1h], 0                       ; 1000:0dcc
        MOV BYTE PTR DS:[96h], 0                        ; 1000:0dd1
        MOV BYTE PTR DS:[97h], 0                        ; 1000:0dd6
        MOV DI, 0                                       ; 1000:0ddb
        MOV CX, 0C8h                                    ; 1000:0dde
; 1000:0de1
LAB_1000_0de1:
        MOV AL, 20h                                     ; 1000:0de1
        MOV BX, 96h                                     ; 1000:0de3
        CALL FUN_1000_0e91                              ; 1000:0de6
        LOOP LAB_1000_0de1                              ; 1000:0de9
        CALL print_encoded                              ; 1000:0deb
        ; encoded string -> 1000:0e1a  <c1>------------- RECEIVE AREA -------------
; 1000:0dee
        DB  0BBh, 0DEh, 0AAh, 0D5h, 0A8h, 7Bh, 4Eh, 21h ; 1000:0dee  .....{N!
        DB  0F4h, 0C7h, 9Ah, 6Dh, 40h, 13h, 0E6h, 0B9h  ; 1000:0df6  ...m@...
        DB  7Fh, 91h, 32h, 0EBh, 0AAh, 69h, 2Dh, 0C6h   ; 1000:0dfe  ..2..i-.
        DB  5Ch, 5Dh, 2Dh, 0CEh, 85h, 23h, 10h, 0E3h    ; 1000:0e06  \]-..#..
        DB  0B6h, 89h, 5Ch, 2Fh, 02h, 0D5h, 0A8h, 7Bh   ; 1000:0e0e  ..\/...{
        DB  4Eh, 21h, 0F4h, 9Ah                         ; 1000:0e16  N!..

; 1000:0e1a
LAB_1000_0e1a:
        MOV CX, 168h                                    ; 1000:0e1a
; 1000:0e1d
LAB_1000_0e1d:
        MOV AL, 20h                                     ; 1000:0e1d
        MOV BX, 96h                                     ; 1000:0e1f
        CALL FUN_1000_0e91                              ; 1000:0e22
        LOOP LAB_1000_0e1d                              ; 1000:0e25
        CALL print_encoded                              ; 1000:0e27
        ; encoded string -> 1000:0e56  <c1>--------------- SEND AREA --------------
; 1000:0e2a
        DB  7Fh, 0DEh, 0AAh, 0D5h, 0A8h, 7Bh, 4Eh, 21h  ; 1000:0e2a  .....{N!
        DB  0F4h, 0C7h, 9Ah, 6Dh, 40h, 13h, 0E6h, 0B9h  ; 1000:0e32  ...m@...
        DB  8Ch, 5Fh, 25h, 38h, 0D7h, 9Bh, 43h, 0DBh    ; 1000:0e3a  ._%8..C.
        DB  0DCh, 0ACh, 4Dh, 04h, 0A2h, 8Fh, 62h, 35h   ; 1000:0e42  ..M...b5
        DB  08h, 0DBh, 0AEh, 81h, 54h, 27h, 0FAh, 0CDh  ; 1000:0e4a  ....T'..
        DB  0A0h, 73h, 46h, 0ECh                        ; 1000:0e52  .sF.

; 1000:0e56
LAB_1000_0e56:
        MOV CX, 168h                                    ; 1000:0e56
; 1000:0e59
LAB_1000_0e59:
        MOV AL, 20h                                     ; 1000:0e59
        MOV BX, 96h                                     ; 1000:0e5b
        CALL FUN_1000_0e91                              ; 1000:0e5e
        LOOP LAB_1000_0e59                              ; 1000:0e61
        MOV BX, 0A0h                                    ; 1000:0e63
        CALL FUN_1000_0f5c                              ; 1000:0e66
        MOV BX, 9Bh                                     ; 1000:0e69
        CALL FUN_1000_0f5c                              ; 1000:0e6c
        RET                                             ; 1000:0e6f
; 1000:0e70
print_encoded:
        POP BX                                          ; 1000:0e70
        MOV BYTE PTR DS:[0A264h], 1h                    ; 1000:0e71
; 1000:0e76
LAB_1000_0e76:
        MOV AL, BYTE PTR CS:[BX]                        ; 1000:0e76
        CALL decode_script_byte                         ; 1000:0e79
        INC BX                                          ; 1000:0e7c
        AND AL, AL                                      ; 1000:0e7d
        JZ SHORT LAB_1000_0e8f                          ; 1000:0e7f
        CMP AL, 4h                                      ; 1000:0e81
        JC SHORT LAB_1000_0e76                          ; 1000:0e83
        PUSH BX                                         ; 1000:0e85
        MOV BX, 96h                                     ; 1000:0e86
        CALL FUN_1000_0e91                              ; 1000:0e89
        POP BX                                          ; 1000:0e8c
        JMP SHORT LAB_1000_0e76                         ; 1000:0e8d
; 1000:0e8f
LAB_1000_0e8f:
        JMP BX                                          ; 1000:0e8f

; ------------------------------------------------------------
; 1000:0e91
FUN_1000_0e91:
        CALL FUN_1000_0f5c                              ; 1000:0e91
        CALL FUN_1000_0f40                              ; 1000:0e94
        CMP AL, 0Dh                                     ; 1000:0e97
        JNZ SHORT LAB_1000_0ea1                         ; 1000:0e99
        MOV BYTE PTR [BX], 0                            ; 1000:0e9b
        JMP SHORT LAB_1000_0ef7                         ; 1000:0e9e
; 1000:0ea0
        DB  90h                                         ; 1000:0ea0  .

; 1000:0ea1
LAB_1000_0ea1:
        CMP AL, 0Ah                                     ; 1000:0ea1
        JNZ SHORT LAB_1000_0eab                         ; 1000:0ea3
        INC BYTE PTR [BX + 1h]                          ; 1000:0ea5
        JMP SHORT LAB_1000_0ee4                         ; 1000:0ea8
; 1000:0eaa
        DB  90h                                         ; 1000:0eaa  .

; 1000:0eab
LAB_1000_0eab:
        CMP AL, 7h                                      ; 1000:0eab
        JNZ SHORT LAB_1000_0eb8                         ; 1000:0ead
        MOV WORD PTR DS:[sound_beep], 4h                ; 1000:0eaf
        JMP SHORT LAB_1000_0ef7                         ; 1000:0eb5
; 1000:0eb7
        DB  90h                                         ; 1000:0eb7  .

; 1000:0eb8
LAB_1000_0eb8:
        CMP AL, 8h                                      ; 1000:0eb8
        JNZ SHORT LAB_1000_0ed0                         ; 1000:0eba
        CMP BYTE PTR [BX], 0                            ; 1000:0ebc
        JZ SHORT LAB_1000_0ef7                          ; 1000:0ebf
        DEC BYTE PTR [BX]                               ; 1000:0ec1
        SUB DI, 2h                                      ; 1000:0ec3
        MOV AL, 20h                                     ; 1000:0ec6
        CALL FUN_1000_11eb                              ; 1000:0ec8
        MOV AL, 8h                                      ; 1000:0ecb
        JMP SHORT LAB_1000_0ef7                         ; 1000:0ecd
; 1000:0ecf
        DB  90h                                         ; 1000:0ecf  .

; 1000:0ed0
LAB_1000_0ed0:
        CMP AL, 20h                                     ; 1000:0ed0
        JC SHORT LAB_1000_0ef7                          ; 1000:0ed2
        CALL FUN_1000_11eb                              ; 1000:0ed4
        INC BYTE PTR [BX]                               ; 1000:0ed7
        CMP BYTE PTR [BX], 28h                          ; 1000:0ed9
        JC SHORT LAB_1000_0ee4                          ; 1000:0edc
        MOV BYTE PTR [BX], 0                            ; 1000:0ede
        INC BYTE PTR [BX + 1h]                          ; 1000:0ee1
; 1000:0ee4
LAB_1000_0ee4:
        MOV AH, BYTE PTR [BX + 1h]                      ; 1000:0ee4
        CMP AH, BYTE PTR [BX + 2h]                      ; 1000:0ee7
        JC SHORT LAB_1000_0ef7                          ; 1000:0eea
        MOV AH, BYTE PTR [BX + 2h]                      ; 1000:0eec
        DEC AH                                          ; 1000:0eef
        MOV BYTE PTR [BX + 1h], AH                      ; 1000:0ef1
        CALL FUN_1000_0efb                              ; 1000:0ef4
; 1000:0ef7
LAB_1000_0ef7:
        CALL FUN_1000_0f5c                              ; 1000:0ef7
        RET                                             ; 1000:0efa

; ------------------------------------------------------------
; 1000:0efb
FUN_1000_0efb:
        PUSH AX                                         ; 1000:0efb
        PUSH DS                                         ; 1000:0efc
        PUSH ES                                         ; 1000:0efd
        PUSH DI                                         ; 1000:0efe
        PUSH SI                                         ; 1000:0eff
        PUSH BX                                         ; 1000:0f00
        PUSH CX                                         ; 1000:0f01
        MOV DI, WORD PTR [BX + 3h]                      ; 1000:0f02
        PUSH DI                                         ; 1000:0f05
        MOV AX, 0B800h                                  ; 1000:0f06
        MOV DS, AX                                      ; 1000:0f09
        MOV ES, AX                                      ; 1000:0f0b
        MOV SI, DI                                      ; 1000:0f0d
        ADD SI, WORD PTR 140h                           ; 1000:0f0f
        MOV CX, 500h                                    ; 1000:0f13
        REP MOVSW                                       ; 1000:0f16
        MOV AX, 0                                       ; 1000:0f18
        MOV CX, 0A0h                                    ; 1000:0f1b
        REP STOSW                                       ; 1000:0f1e
        POP DI                                          ; 1000:0f20
        ADD DI, WORD PTR 2000h                          ; 1000:0f21
        MOV SI, DI                                      ; 1000:0f25
        ADD SI, WORD PTR 140h                           ; 1000:0f27
        MOV CX, 500h                                    ; 1000:0f2b
        REP MOVSW                                       ; 1000:0f2e
        MOV AX, 0                                       ; 1000:0f30
        MOV CX, 0A0h                                    ; 1000:0f33
        REP STOSW                                       ; 1000:0f36
        POP CX                                          ; 1000:0f38
        POP BX                                          ; 1000:0f39
        POP SI                                          ; 1000:0f3a
        POP DI                                          ; 1000:0f3b
        POP ES                                          ; 1000:0f3c
        POP DS                                          ; 1000:0f3d
        POP AX                                          ; 1000:0f3e
        RET                                             ; 1000:0f3f

; ------------------------------------------------------------
; 1000:0f40
FUN_1000_0f40:
        PUSH AX                                         ; 1000:0f40
        PUSH CX                                         ; 1000:0f41
        MOV AL, BYTE PTR [BX + 1h]                      ; 1000:0f42
        XOR AH, AH                                      ; 1000:0f45
        MOV CX, 140h                                    ; 1000:0f47
        MUL CX                                          ; 1000:0f4a
        MOV DI, WORD PTR [BX + 3h]                      ; 1000:0f4c
        ADD DI, AX                                      ; 1000:0f4f
        MOV AL, BYTE PTR [BX]                           ; 1000:0f51
        XOR AH, AH                                      ; 1000:0f53
        SHL AX, 1h                                      ; 1000:0f55
        ADD DI, AX                                      ; 1000:0f57
        POP CX                                          ; 1000:0f59
        POP AX                                          ; 1000:0f5a
        RET                                             ; 1000:0f5b

; ------------------------------------------------------------
; 1000:0f5c
FUN_1000_0f5c:
        CMP BX, WORD PTR 96h                            ; 1000:0f5c
        JZ SHORT LAB_1000_0f84                          ; 1000:0f60
        PUSH AX                                         ; 1000:0f62
        PUSH ES                                         ; 1000:0f63
        PUSH CX                                         ; 1000:0f64
        CALL FUN_1000_0f40                              ; 1000:0f65
        MOV AX, 0B800h                                  ; 1000:0f68
        MOV ES, AX                                      ; 1000:0f6b
        MOV CX, 4h                                      ; 1000:0f6d
; 1000:0f70
LAB_1000_0f70:
        XOR WORD PTR ES:[DI], WORD PTR 5555h            ; 1000:0f70
        XOR WORD PTR ES:[DI + 2000h], WORD PTR 5555h    ; 1000:0f75
        ADD DI, 50h                                     ; 1000:0f7c
        LOOP LAB_1000_0f70                              ; 1000:0f7f
        POP CX                                          ; 1000:0f81
        POP ES                                          ; 1000:0f82
        POP AX                                          ; 1000:0f83
; 1000:0f84
LAB_1000_0f84:
        RET                                             ; 1000:0f84

; ------------------------------------------------------------
; 1000:0f85
FUN_1000_0f85:
        MOV BYTE PTR DS:[96h], 0                        ; 1000:0f85
        MOV BYTE PTR DS:[97h], 0                        ; 1000:0f8a
        CMP BYTE PTR DS:[link_type], 0                  ; 1000:0f8f
        JZ SHORT LAB_1000_0f99                          ; 1000:0f94
        JMP NEAR PTR LAB_1000_10c3                      ; 1000:0f96
; 1000:0f99
LAB_1000_0f99:
        CALL FUN_1000_5ed7                              ; 1000:0f99
        JC SHORT LAB_1000_0fa1                          ; 1000:0f9c
        JMP NEAR PTR LAB_1000_1032                      ; 1000:0f9e
; 1000:0fa1
LAB_1000_0fa1:
        MOV AL, 1h                                      ; 1000:0fa1
        XCHG BYTE PTR DS:[0A340h], AL                   ; 1000:0fa3
        CMP AL, BYTE PTR DS:[0A340h]                    ; 1000:0fa7
        JNZ SHORT LAB_1000_0fb0                         ; 1000:0fab
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:0fad
; 1000:0fb0
LAB_1000_0fb0:
        CALL print_encoded                              ; 1000:0fb0
        ; encoded string -> 1000:102f  <c1>IN TERMINAL MODE, NO CARRIER.           ESTABLISH LINK AND
        ; PLACE HANDSET        IN COUPLER. Esc TO EXIT.
; 1000:0fb3
        DB  0F6h, 0DCh, 0AAh, 0F1h, 0ADh, 31h, 45h, 0E2h; 1000:0fb3  .....1E.
        DB  0AAh, 53h, 02h, 0BEh, 63h, 2Dh, 0B5h, 0C2h  ; 1000:0fbb  .S..c-..
        DB  77h, 1Dh, 0DAh, 7Ch, 44h, 52h, 05h, 87h     ; 1000:0fc3  w..|DR..
        DB  8Ah, 45h, 15h, 0C3h, 68h, 1Bh, 0E3h, 6Dh    ; 1000:0fcb  .E..h..m
        DB  31h, 11h, 0F1h, 0D1h, 0B1h, 91h, 71h, 51h   ; 1000:0fd3  1.....qQ
        DB  31h, 11h, 0F1h, 0F6h, 0BFh, 6Dh, 06h, 0C6h  ; 1000:0fdb  1....m..
        DB  8Eh, 3Fh, 00h, 0A2h, 32h, 3Eh, 0EFh, 0ABh   ; 1000:0fe3  .?..2>..
        DB  5Ah, 0E4h, 0E5h, 0B1h, 59h, 0F1h, 01h, 0ADh ; 1000:0feb  Z...Y...
        DB  56h, 17h, 0D6h, 6Ch, 74h, 25h, 0F1h, 99h    ; 1000:0ff3  V..lt%..
        DB  64h, 03h, 0CDh, 45h, 25h, 05h, 0E5h, 0C5h   ; 1000:0ffb  d..E%...
        DB  0A5h, 85h, 65h, 6Eh, 2Ah, 0AEh, 0B1h, 7Ah   ; 1000:1003  ..en*..z
        DB  31h, 0D7h, 83h, 30h, 0F8h, 82h, 46h, 4Bh    ; 1000:100b  1..0..FK
        DB  34h, 0B1h, 0Bh, 1Fh, 0C6h, 48h, 4Dh, 1Bh    ; 1000:1013  4....HM.
        DB  0B4h, 76h, 0FCh, 0C0h, 0A0h, 80h, 60h, 40h  ; 1000:101b  .v....`@
        DB  20h, 00h, 0E0h, 0C0h, 0A0h, 80h, 60h, 40h   ; 1000:1023   .....`@
        DB  20h, 00h, 0E0h, 0A0h                        ; 1000:102b   ...

; 1000:102f
LAB_1000_102f:
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:102f
; 1000:1032
LAB_1000_1032:
        MOV AL, 0                                       ; 1000:1032
        XCHG BYTE PTR DS:[0A340h], AL                   ; 1000:1034
        CMP AL, BYTE PTR DS:[0A340h]                    ; 1000:1038
        JNZ SHORT LAB_1000_1041                         ; 1000:103c
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:103e
; 1000:1041
LAB_1000_1041:
        CALL print_encoded                              ; 1000:1041
        ; encoded string -> 1000:10c0  <c1>IN TERMINAL MODE, CARRIER PRESENT       TO TALK, REMOVE
        ; HANDSET OR USE KEYBOARD TO SEND MESSAGE. Esc TO EXIT.
; 1000:1044
        DB  65h, 0DCh, 0AAh, 0F1h, 0ADh, 31h, 45h, 0E2h ; 1000:1044  e....1E.
        DB  0AAh, 53h, 02h, 0BEh, 63h, 2Dh, 0B5h, 0C2h  ; 1000:104c  .S..c-..
        DB  77h, 1Dh, 0DAh, 7Ch, 44h, 47h, 02h, 0D2h    ; 1000:1054  w..|DG..
        DB  80h, 25h, 0D8h, 0A0h, 1Ch, 2Ch, 0DEh, 7Fh   ; 1000:105c  .%...,..
        DB  48h, 0E7h, 0ABh, 63h, 0DBh, 0BBh, 9Bh, 7Bh  ; 1000:1064  H..c...{
        DB  5Bh, 3Bh, 1Bh, 2Fh, 0D6h, 58h, 6Ch, 05h     ; 1000:106c  [;./.Xl.
        DB  0CFh, 82h, 18h, 0E0h, 0F2h, 93h, 56h, 0Bh   ; 1000:1074  ......V.
        DB  0C3h, 5Ch, 0F2h, 0FAh, 0ABh, 77h, 1Fh, 0EAh ; 1000:107c  .\...w..
        DB  89h, 53h, 0CBh, 0DAh, 8Eh, 0Ah, 1Fh, 0C8h   ; 1000:1084  .S......
        DB  67h, 0FDh, 08h, 0B7h, 86h, 16h, 0E1h, 84h   ; 1000:108c  g.......
        DB  54h, 0F4h, 8Ch, 0A0h, 47h, 0C9h, 0DCh, 7Bh  ; 1000:1094  T...G..{
        DB  3Fh, 0E7h, 7Fh, 8Ch, 37h, 00h, 0ADh, 48h    ; 1000:109c  ?...7..H
        DB  0Dh, 0C4h, 68h, 2Ch, 31h, 1Ah, 97h, 0F1h    ; 1000:10a4  ..h,1...
        DB  05h, 0ACh, 2Eh, 33h, 01h, 9Ah, 5Ch, 0E2h    ; 1000:10ac  ...3..\.
        DB  0A6h, 86h, 66h, 46h, 26h, 06h, 0E6h, 0C6h   ; 1000:10b4  ..fF&...
        DB  0A6h, 86h, 66h, 26h                         ; 1000:10bc  ..f&

; 1000:10c0
LAB_1000_10c0:
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:10c0
; 1000:10c3
LAB_1000_10c3:
        CALL FUN_1000_5ed7                              ; 1000:10c3
        JC SHORT LAB_1000_10cb                          ; 1000:10c6
        JMP NEAR PTR LAB_1000_115c                      ; 1000:10c8
; 1000:10cb
LAB_1000_10cb:
        MOV AL, 1h                                      ; 1000:10cb
        XCHG BYTE PTR DS:[0A340h], AL                   ; 1000:10cd
        CMP AL, BYTE PTR DS:[0A340h]                    ; 1000:10d1
        JNZ SHORT LAB_1000_10da                         ; 1000:10d5
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:10d7
; 1000:10da
LAB_1000_10da:
        CALL print_encoded                              ; 1000:10da
        ; encoded string -> 1000:1159  <c1>IN TERMINAL MODE, NO CARRIER.           TYPE ATDT<number> TO
        ; ORIGINATE CALL OR       ATA TO ANSWER. Esc TO EXIT.
; 1000:10dd
        DB  0CCh, 0DBh, 0AAh, 0F1h, 0ADh, 31h, 45h, 0E2h; 1000:10dd  .....1E.
        DB  0AAh, 53h, 02h, 0BEh, 63h, 2Dh, 0B5h, 0C2h  ; 1000:10e5  .S..c-..
        DB  77h, 1Dh, 0DAh, 7Ch, 44h, 52h, 05h, 87h     ; 1000:10ed  w..|DR..
        DB  8Ah, 45h, 15h, 0C3h, 68h, 1Bh, 0E3h, 6Dh    ; 1000:10f5  .E..h..m
        DB  31h, 11h, 0F1h, 0D1h, 0B1h, 91h, 71h, 51h   ; 1000:10fd  1.....qQ
        DB  31h, 11h, 0F1h, 05h, 0B6h, 54h, 0F9h, 8Fh   ; 1000:1105  1....T..
        DB  90h, 62h, 0FEh, 0CAh, 5Eh, 54h, 0EDh, 70h   ; 1000:110d  .b..^T.p
        DB  0F8h, 99h, 41h, 9Bh, 3Fh, 53h, 0FAh, 7Ch    ; 1000:1115  ..A.?S.|
        DB  8Bh, 3Fh, 0E4h, 99h, 54h, 10h, 0B5h, 87h    ; 1000:111d  .?..T...
        DB  24h, 0BAh, 0BDh, 78h, 42h, 0F6h, 7Eh, 8Dh   ; 1000:1125  $..xB.~.
        DB  41h, 0BDh, 9Dh, 7Dh, 5Dh, 3Dh, 1Dh, 0FDh    ; 1000:112d  A..}]=..
        DB  0FEh, 0D0h, 69h, 07h, 1Bh, 0C2h, 44h, 45h   ; 1000:1135  ..i...DE
        DB  11h, 0C8h, 79h, 10h, 0D8h, 62h, 26h, 2Bh    ; 1000:113d  ..y..b&+
        DB  14h, 91h, 0EBh, 0FFh, 0A6h, 28h, 2Dh, 0FBh  ; 1000:1145  .....(-.
        DB  94h, 56h, 0DCh, 0A0h, 80h, 60h, 40h, 20h    ; 1000:114d  .V...`@ 
        DB  00h, 0E0h, 0C0h, 80h                        ; 1000:1155  ....

; 1000:1159
LAB_1000_1159:
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:1159
; 1000:115c
LAB_1000_115c:
        MOV AL, 0                                       ; 1000:115c
        XCHG BYTE PTR DS:[0A340h], AL                   ; 1000:115e
        CMP AL, BYTE PTR DS:[0A340h]                    ; 1000:1162
        JNZ SHORT LAB_1000_116b                         ; 1000:1166
        JMP NEAR PTR LAB_1000_11ea                      ; 1000:1168
; 1000:116b
LAB_1000_116b:
        CALL print_encoded                              ; 1000:116b
        ; encoded string -> 1000:11ea  <c1>IN TERMINAL MODE, CARRIER PRESENT       TYPE +++ , THEN ATH TO
        ; DROP CARRIER,    PICK UP PHONE TO TALK. Esc TO EXIT.
; 1000:116e
        DB  3Bh, 0DBh, 0AAh, 0F1h, 0ADh, 31h, 45h, 0E2h ; 1000:116e  ;....1E.
        DB  0AAh, 53h, 02h, 0BEh, 63h, 2Dh, 0B5h, 0C2h  ; 1000:1176  .S..c-..
        DB  77h, 1Dh, 0DAh, 7Ch, 44h, 47h, 02h, 0D2h    ; 1000:117e  w..|DG..
        DB  80h, 25h, 0D8h, 0A0h, 1Ch, 2Ch, 0DEh, 7Fh   ; 1000:1186  .%...,..
        DB  48h, 0E7h, 0ABh, 63h, 0DBh, 0BBh, 9Bh, 7Bh  ; 1000:118e  H..c...{
        DB  5Bh, 3Bh, 1Bh, 2Fh, 0E0h, 7Eh, 23h, 0B9h    ; 1000:1196  [;./.~#.
        DB  0A4h, 79h, 4Eh, 18h, 04h, 0CCh, 0E0h, 80h   ; 1000:119e  .yN.....
        DB  35h, 0F9h, 7Dh, 7Eh, 50h, 0F0h, 80h, 94h    ; 1000:11a6  5.}~P...
        DB  3Bh, 0BDh, 0C1h, 8Bh, 36h, 0E8h, 68h, 6Bh   ; 1000:11ae  ;...6.hk
        DB  26h, 0F6h, 0A4h, 49h, 0FCh, 0C4h, 4Ch, 14h  ; 1000:11b6  &..I..L.
        DB  0F4h, 0D4h, 0B4h, 0C4h, 6Dh, 1Eh, 0E3h, 6Dh ; 1000:11be  ....m..m
        DB  82h, 28h, 0A8h, 0B8h, 60h, 1Fh, 0CFh, 78h   ; 1000:11c6  .(..`..x
        DB  0Eh, 22h, 0C9h, 4Bh, 5Fh, 0F8h, 0C2h, 75h   ; 1000:11ce  .".K_..u
        DB  0Dh, 0D1h, 0D6h, 0BFh, 3Ch, 96h, 0AAh, 51h  ; 1000:11d6  ....<..Q
        DB  0D3h, 0D8h, 0A6h, 3Fh, 01h, 87h, 4Bh, 2Bh   ; 1000:11de  ...?..K+
        DB  0Bh, 0EBh, 0CBh, 8Bh                        ; 1000:11e6  ....

; 1000:11ea
LAB_1000_11ea:
        RET                                             ; 1000:11ea

; ------------------------------------------------------------
; 1000:11eb
FUN_1000_11eb:
        PUSH AX                                         ; 1000:11eb
        PUSH ES                                         ; 1000:11ec
        PUSH SI                                         ; 1000:11ed
        PUSH DI                                         ; 1000:11ee
        PUSH CX                                         ; 1000:11ef
        MOV CX, 0B800h                                  ; 1000:11f0
        MOV ES, CX                                      ; 1000:11f3
        MOV SI, WORD PTR DS:[font_pointer]              ; 1000:11f5
        MOV CX, 4h                                      ; 1000:11f9
; AND AX, WORD PTR 7Fh  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 7Fh, 00h                               ; 1000:11fc
        SHL AX, CL                                      ; 1000:11ff
        ADD SI, AX                                      ; 1000:1201
; 1000:1203
LAB_1000_1203:
        LODSW                                           ; 1000:1203
        MOV WORD PTR ES:[DI], AX                        ; 1000:1204
        LODSW                                           ; 1000:1207
        MOV WORD PTR ES:[DI + 2000h], AX                ; 1000:1208
        ADD DI, 50h                                     ; 1000:120d
        LOOP LAB_1000_1203                              ; 1000:1210
        POP CX                                          ; 1000:1212
        POP DI                                          ; 1000:1213
        POP SI                                          ; 1000:1214
        POP ES                                          ; 1000:1215
        POP AX                                          ; 1000:1216
        RET                                             ; 1000:1217
; 1000:1218
        DB  00h, 00h, 00h, 00h, 00h, 00h, 00h, 00h      ; 1000:1218  ........


; ------------------------------------------------------------
; 1000:1220
FUN_1000_1220:
        MOV DI, 0A226h                                  ; 1000:1220
        MOV CX, 2Ch                                     ; 1000:1223
        XOR AL, AL                                      ; 1000:1226
        REP STOSB                                       ; 1000:1228
        MOV BYTE PTR DS:[0EDh], 0                       ; 1000:122a
        CMP BYTE PTR DS:[player_count], 1h              ; 1000:122f
        JNZ SHORT LAB_1000_125b                         ; 1000:1234
        MOV SI, 7h                                      ; 1000:1236
        MOV DI, 0A226h                                  ; 1000:1239
        MOV CX, 3h                                      ; 1000:123c
        REP MOVSB                                       ; 1000:123f
        MOV AL, DS:[39C0h]                              ; 1000:1241
        STOSB                                           ; 1000:1244
        MOV AL, DS:[player_handicap]                    ; 1000:1245
        STOSB                                           ; 1000:1248
        MOV CX, 6h                                      ; 1000:1249
        MOV AL, 0                                       ; 1000:124c
        REP STOSB                                       ; 1000:124e
        MOV AL, 1h                                      ; 1000:1250
        MOV AH, BYTE PTR DS:[computer_bases]            ; 1000:1252
        INC AH                                          ; 1000:1256
        JMP SHORT LAB_1000_125e                         ; 1000:1258
; 1000:125a
        DB  90h                                         ; 1000:125a  .

; 1000:125b
LAB_1000_125b:
        CALL FUN_1000_59a0                              ; 1000:125b
; 1000:125e
LAB_1000_125e:
        PUSH AX                                         ; 1000:125e
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:125f
        JNZ SHORT LAB_1000_128e                         ; 1000:1264
        call_script _script_1269                        ; 1000:1266

; 1000:128b
LAB_1000_128b:
        JMP SHORT LAB_1000_12b4                         ; 1000:128b
; 1000:128d
        DB  90h                                         ; 1000:128d  .

; 1000:128e
LAB_1000_128e:
        call_script _script_1291                        ; 1000:128e

; 1000:12b4
LAB_1000_12b4:
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:12b4
        JZ SHORT LAB_1000_12e2                          ; 1000:12b9
        call_script _script_12be                        ; 1000:12bb

; 1000:12df
LAB_1000_12df:
        JMP SHORT LAB_1000_1304                         ; 1000:12df
; 1000:12e1
        DB  90h                                         ; 1000:12e1  .

; 1000:12e2
LAB_1000_12e2:
        call_script _script_12e5                        ; 1000:12e2

; 1000:1304
LAB_1000_1304:
        POP AX                                          ; 1000:1304
        PUSH AX                                         ; 1000:1305
        CMP AL, 2h                                      ; 1000:1306
        JC SHORT LAB_1000_1367                          ; 1000:1308
        AND AH, AH                                      ; 1000:130a
        JNZ SHORT LAB_1000_131d                         ; 1000:130c
        call_script _script_1311                        ; 1000:130e

; 1000:131d
LAB_1000_131d:
        call_script _script_1320                        ; 1000:131d

; 1000:1330
LAB_1000_1330:
        POP AX                                          ; 1000:1330
        PUSH AX                                         ; 1000:1331
        DEC AL                                          ; 1000:1332
        CALL FUN_1000_140e                              ; 1000:1334
        call_script _script_133a                        ; 1000:1337

; 1000:1344
LAB_1000_1344:
        POP AX                                          ; 1000:1344
        PUSH AX                                         ; 1000:1345
        CMP AL, 2h                                      ; 1000:1346
        JBE SHORT LAB_1000_1352                         ; 1000:1348
        call_script _script_134d                        ; 1000:134a

; 1000:1352
LAB_1000_1352:
        POP AX                                          ; 1000:1352
        PUSH AX                                         ; 1000:1353
        AND AH, AH                                      ; 1000:1354
        JZ SHORT LAB_1000_13a4                          ; 1000:1356
        call_script _script_135b                        ; 1000:1358

; 1000:1364
LAB_1000_1364:
        JMP SHORT LAB_1000_137e                         ; 1000:1364
; 1000:1366
        DB  90h                                         ; 1000:1366  .

; 1000:1367
LAB_1000_1367:
        call_script _script_136a                        ; 1000:1367

; 1000:137e
LAB_1000_137e:
        POP AX                                          ; 1000:137e
        PUSH AX                                         ; 1000:137f
        MOV AL, AH                                      ; 1000:1380
        CALL FUN_1000_140e                              ; 1000:1382
        call_script _script_1388                        ; 1000:1385

; 1000:1395
LAB_1000_1395:
        POP AX                                          ; 1000:1395
        PUSH AX                                         ; 1000:1396
        CMP AH, 1h                                      ; 1000:1397
        JZ SHORT LAB_1000_13a4                          ; 1000:139a
        call_script _script_139f                        ; 1000:139c

; 1000:13a4
LAB_1000_13a4:
        POP AX                                          ; 1000:13a4
        MOV BYTE PTR DS:[objects_per_level], 50h        ; 1000:13a5
        MOV BYTE PTR DS:[extra_record_count], 4h        ; 1000:13aa
        MOV BL, 1h                                      ; 1000:13af
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:13b1
        JZ SHORT LAB_1000_13cf                          ; 1000:13b6
        MOV BL, AL                                      ; 1000:13b8
        ADD BL, AH                                      ; 1000:13ba
        ADD BYTE PTR DS:[extra_record_count], BL        ; 1000:13bc
        MOV BH, BL                                      ; 1000:13c0
        SHL BH, 1h                                      ; 1000:13c2
        SHL BH, 1h                                      ; 1000:13c4
        SHL BH, 1h                                      ; 1000:13c6
        SUB BH, 6h                                      ; 1000:13c8
        SUB BYTE PTR DS:[objects_per_level], BH         ; 1000:13cb
; 1000:13cf
LAB_1000_13cf:
        MOV BYTE PTR DS:[galaxy_levels], BL             ; 1000:13cf
        MOV BL, 1h                                      ; 1000:13d3
        CMP AL, 1h                                      ; 1000:13d5
        JNZ SHORT LAB_1000_13dd                         ; 1000:13d7
        MOV BL, BYTE PTR DS:[computer_handicap]         ; 1000:13d9
; 1000:13dd
LAB_1000_13dd:
        MOV DI, 0A226h                                  ; 1000:13dd
        MOV CL, AH                                      ; 1000:13e0
        XOR CH, CH                                      ; 1000:13e2
        JCXZ LAB_1000_140d                              ; 1000:13e4
; 1000:13e6
LAB_1000_13e6:
        ADD DI, 0Bh                                     ; 1000:13e6
        DEC AL                                          ; 1000:13e9
        JNZ SHORT LAB_1000_13e6                         ; 1000:13eb
        XOR CH, CH                                      ; 1000:13ed
        MOV AH, 30h                                     ; 1000:13ef
; 1000:13f1
LAB_1000_13f1:
        MOV AL, 6Dh                                     ; 1000:13f1
        STOSB                                           ; 1000:13f3
        MOV AL, 65h                                     ; 1000:13f4
        STOSB                                           ; 1000:13f6
        MOV AL, AH                                      ; 1000:13f7
        STOSB                                           ; 1000:13f9
        MOV AL, DS:[39C0h]                              ; 1000:13fa
        STOSB                                           ; 1000:13fd
        MOV AL, BL                                      ; 1000:13fe
        STOSB                                           ; 1000:1400
        MOV AL, 0                                       ; 1000:1401
        STOSB                                           ; 1000:1403
        STOSB                                           ; 1000:1404
        STOSB                                           ; 1000:1405
        STOSB                                           ; 1000:1406
        STOSB                                           ; 1000:1407
        STOSB                                           ; 1000:1408
        INC AH                                          ; 1000:1409
        LOOP LAB_1000_13f1                              ; 1000:140b
; 1000:140d
LAB_1000_140d:
        RET                                             ; 1000:140d

; ------------------------------------------------------------
; 1000:140e
FUN_1000_140e:
        CMP AL, 1h                                      ; 1000:140e
        JNZ SHORT LAB_1000_141d                         ; 1000:1410
        call_script _script_1415                        ; 1000:1412

; 1000:141c
LAB_1000_141c:
        RET                                             ; 1000:141c
; 1000:141d
LAB_1000_141d:
        CMP AL, 2h                                      ; 1000:141d
        JNZ SHORT LAB_1000_142c                         ; 1000:141f
        call_script _script_1424                        ; 1000:1421

; 1000:142b
LAB_1000_142b:
        RET                                             ; 1000:142b
; 1000:142c
LAB_1000_142c:
        CMP AL, 3h                                      ; 1000:142c
        JNZ SHORT LAB_1000_143d                         ; 1000:142e
        call_script _script_1433                        ; 1000:1430

; 1000:143c
LAB_1000_143c:
        RET                                             ; 1000:143c
; 1000:143d
LAB_1000_143d:
        call_script _script_1440                        ; 1000:143d

; 1000:1448
LAB_1000_1448:
        RET                                             ; 1000:1448

; ------------------------------------------------------------
; 1000:1449
FUN_1000_1449:
        MOV CX, 4h                                      ; 1000:1449
; 1000:144c
LAB_1000_144c:
        XOR DX, DX                                      ; 1000:144c
        MOV BX, 0Ah                                     ; 1000:144e
        DIV BX                                          ; 1000:1451
        PUSH DX                                         ; 1000:1453
        LOOP LAB_1000_144c                              ; 1000:1454
        MOV CX, 4h                                      ; 1000:1456
; 1000:1459
LAB_1000_1459:
        POP AX                                          ; 1000:1459
        PUSH AX                                         ; 1000:145a
        CMP AL, 0                                       ; 1000:145b
        JNZ SHORT LAB_1000_1468                         ; 1000:145d
        POP AX                                          ; 1000:145f
        LOOP LAB_1000_1459                              ; 1000:1460
        MOV AL, 30h                                     ; 1000:1462
        CALL FUN_1000_5577                              ; 1000:1464
        RET                                             ; 1000:1467
; 1000:1468
LAB_1000_1468:
        POP AX                                          ; 1000:1468
        ADD AL, 30h                                     ; 1000:1469
        PUSH CX                                         ; 1000:146b
        CALL FUN_1000_5577                              ; 1000:146c
        POP CX                                          ; 1000:146f
        LOOP LAB_1000_1468                              ; 1000:1470
        RET                                             ; 1000:1472

; ------------------------------------------------------------
; 1000:1473
FUN_1000_1473:
        MOV BYTE PTR DS:[scanner], 7h                   ; 1000:1473
        MOV BYTE PTR DS:[local_side], 0                 ; 1000:1478
        CALL FUN_1000_1220                              ; 1000:147d
        MOV WORD PTR DS:[wait_word], 0A2h               ; 1000:1480
        call_script _script_1489                        ; 1000:1486

; 1000:14ac
LAB_1000_14ac:
        MOV AX, DS:[rng_seed]                           ; 1000:14ac
        XOR DX, DX                                      ; 1000:14af
        MOV BX, 1Ah                                     ; 1000:14b1
        DIV BX                                          ; 1000:14b4
        PUSH AX                                         ; 1000:14b6
        MOV AX, DX                                      ; 1000:14b7
        ADD AL, 41h                                     ; 1000:14b9
        CALL FUN_1000_5577                              ; 1000:14bb
        MOV AL, 2Dh                                     ; 1000:14be
        CALL FUN_1000_5577                              ; 1000:14c0
        POP AX                                          ; 1000:14c3
        CALL FUN_1000_1449                              ; 1000:14c4
        call_script _script_14ca                        ; 1000:14c7

; 1000:14ef
LAB_1000_14ef:
        CALL FUN_1000_3fd1                              ; 1000:14ef
; 1000:14f2
LAB_1000_14f2:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:14f2
        JNZ SHORT LAB_1000_14f2                         ; 1000:14f7
        CALL FUN_1000_5fa0                              ; 1000:14f9
        MOV SP, WORD PTR DS:[saved_sp]                  ; 1000:14fc
        CLI                                             ; 1000:1500
        MOV BX, OFFSET FUN_1000_0c7c                                   ; 1000:1501
        MOV DI, 0A212h                                  ; 1000:1504
        MOV CX, 14h                                     ; 1000:1507
        MOV AL, 0                                       ; 1000:150a
        REP STOSB                                       ; 1000:150c
        MOV WORD PTR DS:[key_read], 0E5h                ; 1000:150e
        MOV WORD PTR DS:[key_write], 0E5h               ; 1000:1514
        MOV BYTE PTR DS:[clock_ticks], 12h              ; 1000:151a
        MOV BYTE PTR DS:[clock_fifths], 5h              ; 1000:151f
        MOV BYTE PTR DS:[clock_seconds], 0              ; 1000:1524
        MOV BYTE PTR DS:[clock_minutes], 0              ; 1000:1529
        MOV BYTE PTR DS:[clock_hours], 0                ; 1000:152e
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:1533
        JZ SHORT LAB_1000_153f                          ; 1000:1538
        MOV BYTE PTR DS:[clock_minutes], 1Eh            ; 1000:153a
; 1000:153f
LAB_1000_153f:
        STI                                             ; 1000:153f
        CALL BX                                         ; 1000:1540
        MOV BYTE PTR DS:[clock_enable], 1h              ; 1000:1542
        MOV WORD PTR DS:[frame_delay], 0                ; 1000:1547
; 1000:154d
LAB_1000_154d:
        CMP WORD PTR DS:[frame_delay], 0                ; 1000:154d
        JNZ SHORT LAB_1000_154d                         ; 1000:1552
        MOV AH, BYTE PTR DS:[playing_speed]             ; 1000:1554
        AND AH, 3h                                      ; 1000:1558
        MOV AL, 9h                                      ; 1000:155b
        JZ SHORT LAB_1000_156f                          ; 1000:155d
        MOV AL, 8h                                      ; 1000:155f
        DEC AH                                          ; 1000:1561
        JZ SHORT LAB_1000_156f                          ; 1000:1563
        MOV AL, 7h                                      ; 1000:1565
        DEC AH                                          ; 1000:1567
        JZ SHORT LAB_1000_156f                          ; 1000:1569
        XOR AH, AH                                      ; 1000:156b
        MOV AL, 6h                                      ; 1000:156d
; 1000:156f
LAB_1000_156f:
        MOV DS:[frame_delay], AX                        ; 1000:156f
        CALL FUN_1000_1759                              ; 1000:1572
        MOV BYTE PTR DS:[0A20Ch], 80h                   ; 1000:1575
        INC WORD PTR DS:[frame_count]                   ; 1000:157a
        CALL FUN_1000_1837                              ; 1000:157e
        TEST BYTE PTR DS:[pause_mask], 80h              ; 1000:1581
        JNZ SHORT LAB_1000_159d                         ; 1000:1586
        CALL FUN_1000_1ee6                              ; 1000:1588
        CALL FUN_1000_37ac                              ; 1000:158b
        CALL FUN_1000_178f                              ; 1000:158e
        CALL FUN_1000_2b74                              ; 1000:1591
        CALL FUN_1000_3974                              ; 1000:1594
        CALL FUN_1000_178f                              ; 1000:1597
        CALL FUN_1000_2b5b                              ; 1000:159a
; 1000:159d
LAB_1000_159d:
        CALL FUN_1000_178f                              ; 1000:159d
        CALL FUN_1000_4530                              ; 1000:15a0
        CALL FUN_1000_178f                              ; 1000:15a3
        CALL FUN_1000_197b                              ; 1000:15a6
        CALL FUN_1000_15d2                              ; 1000:15a9
        CALL FUN_1000_16fe                              ; 1000:15ac
        CALL FUN_1000_15b4                              ; 1000:15af
        JMP SHORT LAB_1000_154d                         ; 1000:15b2

; ------------------------------------------------------------
; 1000:15b4
FUN_1000_15b4:
        CMP BYTE PTR DS:[player_count], 1h              ; 1000:15b4
        JNZ SHORT LAB_1000_15cc                         ; 1000:15b9
        MOV DI, 0A212h                                  ; 1000:15bb
        MOV SI, 0A20Dh                                  ; 1000:15be
        MOV CX, 4h                                      ; 1000:15c1
        REP MOVSB                                       ; 1000:15c4
        MOV AL, 1h                                      ; 1000:15c6
        STOSB                                           ; 1000:15c8
        JMP SHORT LAB_1000_15cf                         ; 1000:15c9
; 1000:15cb
        DB  90h                                         ; 1000:15cb  .

; 1000:15cc
LAB_1000_15cc:
        CALL FUN_1000_5d22                              ; 1000:15cc
; 1000:15cf
LAB_1000_15cf:
        JMP NEAR PTR FUN_1000_6310                      ; 1000:15cf

; ------------------------------------------------------------
; 1000:15d2
FUN_1000_15d2:
        CMP BYTE PTR DS:[0EDh], 1h                      ; 1000:15d2
        JZ SHORT LAB_1000_1627                          ; 1000:15d7
        CALL FUN_1000_16e9                              ; 1000:15d9
        MOV CX, 4h                                      ; 1000:15dc
        MOV BX, 89E0h                                   ; 1000:15df
        MOV AL, 0                                       ; 1000:15e2
; 1000:15e4
LAB_1000_15e4:
        CMP BYTE PTR [BX], 0                            ; 1000:15e4
        JNZ SHORT LAB_1000_15eb                         ; 1000:15e7
        INC AL                                          ; 1000:15e9
; 1000:15eb
LAB_1000_15eb:
        INC BX                                          ; 1000:15eb
        LOOP LAB_1000_15e4                              ; 1000:15ec
        CMP AL, 0                                       ; 1000:15ee
        JNZ SHORT LAB_1000_1603                         ; 1000:15f0
        MOV BX, 89E0h                                   ; 1000:15f2
        MOV CX, 4h                                      ; 1000:15f5
; 1000:15f8
LAB_1000_15f8:
        TEST BYTE PTR [BX], 80h                         ; 1000:15f8
        JNZ SHORT LAB_1000_1600                         ; 1000:15fb
        MOV BYTE PTR [BX], 4h                           ; 1000:15fd
; 1000:1600
LAB_1000_1600:
        INC BX                                          ; 1000:1600
        LOOP LAB_1000_15f8                              ; 1000:1601
; 1000:1603
LAB_1000_1603:
        CMP AL, 1h                                      ; 1000:1603
        JZ SHORT LAB_1000_1627                          ; 1000:1605
        MOV BX, 89E0h                                   ; 1000:1607
        MOV CX, 4h                                      ; 1000:160a
; 1000:160d
LAB_1000_160d:
        CMP BYTE PTR [BX], 0                            ; 1000:160d
        JZ SHORT LAB_1000_1615                          ; 1000:1610
        OR BYTE PTR [BX], 80h                           ; 1000:1612
; 1000:1615
LAB_1000_1615:
        INC BX                                          ; 1000:1615
        LOOP LAB_1000_160d                              ; 1000:1616
        MOV BL, BYTE PTR DS:[local_side]                ; 1000:1618
        XOR BH, BH                                      ; 1000:161c
        MOV AL, BYTE PTR [BX + 89E0h]                   ; 1000:161e
        CMP AL, 0                                       ; 1000:1622
        JNZ SHORT LAB_1000_1627                         ; 1000:1624
        RET                                             ; 1000:1626
; 1000:1627
LAB_1000_1627:
        MOV BL, BYTE PTR DS:[local_side]                ; 1000:1627
        MOV BYTE PTR DS:[current_side], BL              ; 1000:162b
        CALL FUN_1000_1b78                              ; 1000:162f
        MOV WORD PTR DS:[link_resume], 0                ; 1000:1632
        MOV BYTE PTR DS:[scanner], 4h                   ; 1000:1638
        CALL FUN_1000_1696                              ; 1000:163d
        CALL FUN_1000_4530                              ; 1000:1640
        CALL FUN_1000_5102                              ; 1000:1643
        CALL FUN_1000_6acb                              ; 1000:1646
        MOV WORD PTR DS:[wait_word], 24h                ; 1000:1649
; 1000:164f
LAB_1000_164f:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:164f
        JNZ SHORT LAB_1000_164f                         ; 1000:1654
        call_script _script_1659                        ; 1000:1656

; 1000:1675
LAB_1000_1675:
        MOV WORD PTR DS:[wait_word], 168h               ; 1000:1675
; 1000:167b
LAB_1000_167b:
        MOV AH, 1h                                      ; 1000:167b
        INT 16h                                         ; 1000:167d
        JZ SHORT LAB_1000_1689                          ; 1000:167f
        MOV AH, 0                                       ; 1000:1681
        INT 16h                                         ; 1000:1683
        CMP AL, 1Bh                                     ; 1000:1685
        JZ SHORT LAB_1000_1690                          ; 1000:1687
; 1000:1689
LAB_1000_1689:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:1689
        JNZ SHORT LAB_1000_167b                         ; 1000:168e
; 1000:1690
LAB_1000_1690:
        CALL FUN_1000_ac56                              ; 1000:1690
        JMP NEAR PTR FUN_1000_6bc5                      ; 1000:1693

; ------------------------------------------------------------
; 1000:1696
; FUN_1000_15d2 reads nothing back.
FUN_1000_1696:
        cdecl_gate _add_energy_score

; ------------------------------------------------------------
; 1000:16e9
; FUN_1000_15d2 reads nothing back.
FUN_1000_16e9:
        cdecl_gate _end_two_player_sides

; ------------------------------------------------------------
; 1000:16fe
; play_game reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_16fe:
        cdecl_gate _update_pause

; ------------------------------------------------------------
; 1000:1759
; play_game reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_1759:
        cdecl_gate _drain_key_ring

; ------------------------------------------------------------
; 1000:178f
; play_game and FUN_1000_5d22 read nothing back.
FUN_1000_178f:
        cdecl_gate _fill_key_ring

; ------------------------------------------------------------
; 1000:17c1
; fill_key_ring returns when this byte is 0.
FUN_1000_17c1:
        cdecl_gate _poll_key

; AH=1 peeks. AH=0 consumes. AX 0 means the buffer is empty.
PUBLIC _bios_key
_bios_key:
        MOV AH, 1
        INT 16h
        JZ SHORT bios_key_empty
        MOV AH, 0
        INT 16h
        RET
bios_key_empty:
        XOR AX, AX
        RET

; ------------------------------------------------------------
; 1000:1837
; play_game reads nothing back. SI is the ship carried into a
; side whose flag already has bit 0x10.
FUN_1000_1837:
        cdecl_gate _dispatch_ship_keys, SI

; ------------------------------------------------------------
; Near ship pointer in, then FUN_1000_1884.
; command_gate pops one return and comes back here.
PUBLIC _call_lookup_key
_call_lookup_key:
        PUSH BP
        MOV BP, SP
        PUSH SI
        PUSH DI
        MOV SI, WORD PTR [BP + 4]
        CALL FUN_1000_1884
        POP DI
        POP SI
        POP BP
        RET

; ------------------------------------------------------------
; 1000:1884
; A match jumps onward. AX 0 returns. DI is the edit line.
; dispatch_ship_keys reloads the ship from DS:A350h.
FUN_1000_1884:
        CALL _lookup_key
        PUSH AX
        MOV AL, DS:[current_side]
        XOR AH, AH
        MOV DI, 28h
        MUL DI
        MOV DI, AX
        ADD DI, 89ECh
        POP AX
        OR AX, AX
        JZ SHORT ret_1884
        CMP AH, 1
        JZ SHORT flight_1884
        MOV BX, OFFSET cmd_dispatch_tail
        JMP SHORT scan_1884
flight_1884:
        MOV BX, OFFSET cmd_dispatch
scan_1884:
        MOV AH, BYTE PTR CS:[BX]
        AND AH, AH
        JZ SHORT beep_1884
        CMP AL, AH
        JZ SHORT hit_1884
        ADD BX, 3
        JMP SHORT scan_1884
hit_1884:
        JMP WORD PTR CS:[BX + 1]
beep_1884:
        JMP NEAR PTR FUN_1000_1a68
ret_1884:
        RET
; 1000:18c4
cmd_dispatch:
        DB  2Bh                                    ; 1000:18c4
        DW  OFFSET LAB_1000_1beb
        DB  0D0h                                    ; 1000:18c7
        DW  OFFSET LAB_1000_1beb
        DB  2Dh                                    ; 1000:18ca
        DW  OFFSET LAB_1000_1c00
        DB  0C8h                                    ; 1000:18cd
        DW  OFFSET LAB_1000_1c00
        DB  20h                                    ; 1000:18d0
        DW  OFFSET LAB_1000_1c33
        DB  43h                                    ; 1000:18d3
        DW  OFFSET LAB_1000_1c17
        DB  4Dh                                    ; 1000:18d6
        DW  OFFSET LAB_1000_1d2f
        DB  50h                                    ; 1000:18d9
        DW  OFFSET LAB_1000_1d97
        DB  41h                                    ; 1000:18dc
        DW  OFFSET LAB_1000_1df8
        DB  53h                                    ; 1000:18df
        DW  OFFSET LAB_1000_1bb7
        DB  49h                                    ; 1000:18e2
        DW  OFFSET LAB_1000_1cb5
        DB  56h                                    ; 1000:18e5
        DW  OFFSET LAB_1000_1e54
        DB  5Ah                                    ; 1000:18e8
        DW  OFFSET LAB_1000_1e62
        DB  44h                                    ; 1000:18eb
        DW  OFFSET LAB_1000_1bc5
        DB  31h                                    ; 1000:18ee
        DW  OFFSET LAB_1000_1a78
        DB  32h                                    ; 1000:18f1
        DW  OFFSET LAB_1000_1a7c
        DB  33h                                    ; 1000:18f4
        DW  OFFSET LAB_1000_1a80
        DB  34h                                    ; 1000:18f7
        DW  OFFSET LAB_1000_1a84
        DB  48h                                    ; 1000:18fa
        DW  OFFSET LAB_1000_1b7f
        DB  57h                                    ; 1000:18fd
        DW  OFFSET gate_1000_1ccd
        DB  45h                                    ; 1000:1900
        DW  OFFSET LAB_1000_1d01
        DB  47h                                    ; 1000:1903
        DW  OFFSET LAB_1000_1c9f
        DB  46h                                    ; 1000:1906
        DW  OFFSET LAB_1000_1cad
cmd_dispatch_tail:
        DB  0BBh                                    ; 1000:1909
        DW  OFFSET LAB_1000_1ad9
        DB  0BCh                                    ; 1000:190c
        DW  OFFSET LAB_1000_1add
        DB  0BDh                                    ; 1000:190f
        DW  OFFSET LAB_1000_1ae1
        DB  0BEh                                    ; 1000:1912
        DW  OFFSET LAB_1000_1ae5
        DB  0BFh                                    ; 1000:1915
        DW  OFFSET LAB_1000_1ba5
        DB  0C3h                                    ; 1000:1918
        DW  OFFSET FUN_1000_1b78
        DB  0C4h                                    ; 1000:191b
        DW  OFFSET LAB_1000_1bb0
        DB  0D2h                                    ; 1000:191e
        DW  OFFSET LAB_1000_1bdf
        DB  0CBh                                    ; 1000:1921
        DW  OFFSET LAB_1000_1bdf
        DB  0D3h                                    ; 1000:1924
        DW  OFFSET LAB_1000_1bd3
        DB  0CDh                                    ; 1000:1927
        DW  OFFSET LAB_1000_1bd3
        DB  85h                                    ; 1000:192a
        DW  OFFSET LAB_1000_1e7d
        DB  86h                                    ; 1000:192d
        DW  OFFSET LAB_1000_1e8c
        DB  09h                                    ; 1000:1930
        DW  OFFSET LAB_1000_1a71
        DB  0AEh                                    ; 1000:1933
        DW  OFFSET LAB_1000_1afd
        DB  9Eh                                    ; 1000:1936
        DW  OFFSET LAB_1000_1b01
        DB  92h                                    ; 1000:1939
        DW  OFFSET LAB_1000_1b05
        DB  0B2h                                    ; 1000:193c
        DW  OFFSET LAB_1000_1b09
        DB  0A0h                                    ; 1000:193f
        DW  OFFSET LAB_1000_1b0d
        DB  97h                                    ; 1000:1942
        DW  OFFSET LAB_1000_1b11
        DB  0B0h                                    ; 1000:1945
        DW  OFFSET LAB_1000_1b15
        DB  9Fh                                    ; 1000:1948
        DW  OFFSET LAB_1000_1b19
        DB  0AFh                                    ; 1000:194b
        DW  OFFSET LAB_1000_1b1d
        DB  94h                                    ; 1000:194e
        DW  OFFSET LAB_1000_1b21
        DB  0ADh                                    ; 1000:1951
        DW  OFFSET LAB_1000_1b25
        DB  90h                                    ; 1000:1954
        DW  OFFSET LAB_1000_1b29
        DB  0A2h                                    ; 1000:1957
        DW  OFFSET LAB_1000_1b2d
        DB  0A3h                                    ; 1000:195a
        DW  OFFSET LAB_1000_1b31
        DB  0E8h                                    ; 1000:195d
        DW  OFFSET LAB_1000_1b39
        DB  0E9h                                    ; 1000:1960
        DW  OFFSET LAB_1000_1b3d
        DB  0EAh                                    ; 1000:1963
        DW  OFFSET LAB_1000_1b41
        DB  0EBh                                    ; 1000:1966
        DW  OFFSET LAB_1000_1b45
        DB  0F0h                                    ; 1000:1969
        DW  OFFSET LAB_1000_1b35
        DB  1Bh                                    ; 1000:196c
        DW  OFFSET LAB_1000_1aa7
        DB  00h                                    ; 1000:196f


; ------------------------------------------------------------
; 1000:197b
; play_game reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_197b:
        cdecl_gate _tick_message_countdown

; ------------------------------------------------------------
; 1000:1a68
FUN_1000_1a68:
        MOV AX, 1h                                      ; 1000:1a68
        MOV BX, 0A25Ah                                  ; 1000:1a6b
        JMP SHORT FUN_1000_1a97                         ; 1000:1a6e
; 1000:1a70
        DB  90h                                         ; 1000:1a70  .

LAB_1000_1a71:
        AND BYTE PTR [DI], 1h                           ; 1000:1a71
        XOR BYTE PTR [DI], 1h                           ; 1000:1a74
        RET                                             ; 1000:1a77
LAB_1000_1a78:
        MOV AL, 2h                                      ; 1000:1a78
        JMP SHORT LAB_1000_1a86                         ; 1000:1a7a
LAB_1000_1a7c:
        MOV AL, 4h                                      ; 1000:1a7c
        JMP SHORT LAB_1000_1a86                         ; 1000:1a7e
LAB_1000_1a80:
        MOV AL, 6h                                      ; 1000:1a80
        JMP SHORT LAB_1000_1a86                         ; 1000:1a82
LAB_1000_1a84:
        MOV AL, 7h                                      ; 1000:1a84
; 1000:1a86
LAB_1000_1a86:
        MOV AH, BYTE PTR DS:[current_side]              ; 1000:1a86
        XOR AH, BYTE PTR DS:[local_side]                ; 1000:1a8a
        AND AH, 3h                                      ; 1000:1a8e
        JNZ SHORT LAB_1000_1a96                         ; 1000:1a91
        MOV DS:[scanner], AL                            ; 1000:1a93
; 1000:1a96
LAB_1000_1a96:
        RET                                             ; 1000:1a96

; ------------------------------------------------------------
; 1000:1a97
; AX is stored through BX when (current_side ^ local_side) & 3 is 0.
FUN_1000_1a97:
        cdecl_gate _store_if_local, BX, , AX
LAB_1000_1aa7:
        MOV AL, 1h                                      ; 1000:1aa7
        MOV CL, BYTE PTR DS:[current_side]              ; 1000:1aa9
        SHL AL, CL                                      ; 1000:1aad
        TEST BYTE PTR DS:[pause_mask], AL               ; 1000:1aaf
        JZ SHORT LAB_1000_1ac1                          ; 1000:1ab3
        TEST BYTE PTR DS:[pause_mask], 80h              ; 1000:1ab5
        JZ SHORT LAB_1000_1ad8                          ; 1000:1aba
        XOR BYTE PTR DS:[pause_mask], AL                ; 1000:1abc
        RET                                             ; 1000:1ac0
; 1000:1ac1
LAB_1000_1ac1:
        TEST BYTE PTR DS:[pause_mask], 80h              ; 1000:1ac1
        JNZ SHORT LAB_1000_1ad8                         ; 1000:1ac6
        XOR BYTE PTR DS:[pause_mask], AL                ; 1000:1ac8
        CMP BYTE PTR DS:[pause_delay], 0                ; 1000:1acc
        JNZ SHORT LAB_1000_1ad8                         ; 1000:1ad1
        MOV BYTE PTR DS:[pause_delay], 7h               ; 1000:1ad3
; 1000:1ad8
LAB_1000_1ad8:
        RET                                             ; 1000:1ad8
LAB_1000_1ad9:
        MOV AL, 0                                       ; 1000:1ad9
        JMP SHORT LAB_1000_1ae7                         ; 1000:1adb
; 1000:1add
LAB_1000_1add:
        MOV AL, 1h                                      ; 1000:1add
        JMP SHORT LAB_1000_1ae7                         ; 1000:1adf
LAB_1000_1ae1:
        MOV AL, 2h                                      ; 1000:1ae1
        JMP SHORT LAB_1000_1ae7                         ; 1000:1ae3
LAB_1000_1ae5:
        MOV AL, 3h                                      ; 1000:1ae5
; 1000:1ae7
LAB_1000_1ae7:
        PUSH AX                                         ; 1000:1ae7
        CALL FUN_1000_2a0c                              ; 1000:1ae8
        JZ SHORT LAB_1000_1afb                          ; 1000:1aeb
        MOV WORD PTR DS:[0A350h], SI                    ; 1000:1aed
        CALL FUN_1000_1ec1                              ; 1000:1af1
        AND BYTE PTR [BX], 0E8h                         ; 1000:1af4
        POP AX                                          ; 1000:1af7
        OR BYTE PTR [BX], AL                            ; 1000:1af8
        RET                                             ; 1000:1afa
; 1000:1afb
LAB_1000_1afb:
        POP AX                                          ; 1000:1afb
        RET                                             ; 1000:1afc
LAB_1000_1afd:
        MOV AL, 0                                       ; 1000:1afd
        JMP SHORT LAB_1000_1b47                         ; 1000:1aff
LAB_1000_1b01:
        MOV AL, 1h                                      ; 1000:1b01
        JMP SHORT LAB_1000_1b47                         ; 1000:1b03
LAB_1000_1b05:
        MOV AL, 2h                                      ; 1000:1b05
        JMP SHORT LAB_1000_1b47                         ; 1000:1b07
LAB_1000_1b09:
        MOV AL, 3h                                      ; 1000:1b09
        JMP SHORT LAB_1000_1b47                         ; 1000:1b0b
LAB_1000_1b0d:
        MOV AL, 4h                                      ; 1000:1b0d
        JMP SHORT LAB_1000_1b47                         ; 1000:1b0f
LAB_1000_1b11:
        MOV AL, 5h                                      ; 1000:1b11
        JMP SHORT LAB_1000_1b47                         ; 1000:1b13
LAB_1000_1b15:
        MOV AL, 6h                                      ; 1000:1b15
        JMP SHORT LAB_1000_1b47                         ; 1000:1b17
LAB_1000_1b19:
        MOV AL, 7h                                      ; 1000:1b19
        JMP SHORT LAB_1000_1b47                         ; 1000:1b1b
LAB_1000_1b1d:
        MOV AL, 8h                                      ; 1000:1b1d
        JMP SHORT LAB_1000_1b47                         ; 1000:1b1f
LAB_1000_1b21:
        MOV AL, 9h                                      ; 1000:1b21
        JMP SHORT LAB_1000_1b47                         ; 1000:1b23
LAB_1000_1b25:
        MOV AL, 0Ah                                     ; 1000:1b25
        JMP SHORT LAB_1000_1b47                         ; 1000:1b27
LAB_1000_1b29:
        MOV AL, 0Bh                                     ; 1000:1b29
        JMP SHORT LAB_1000_1b47                         ; 1000:1b2b
LAB_1000_1b2d:
        MOV AL, 0Ch                                     ; 1000:1b2d
        JMP SHORT LAB_1000_1b47                         ; 1000:1b2f
LAB_1000_1b31:
        MOV AL, 0Dh                                     ; 1000:1b31
        JMP SHORT LAB_1000_1b47                         ; 1000:1b33
LAB_1000_1b35:
        MOV AL, 0Eh                                     ; 1000:1b35
        JMP SHORT LAB_1000_1b47                         ; 1000:1b37
LAB_1000_1b39:
        MOV AL, 10h                                     ; 1000:1b39
        JMP SHORT LAB_1000_1b47                         ; 1000:1b3b
LAB_1000_1b3d:
        MOV AL, 11h                                     ; 1000:1b3d
        JMP SHORT LAB_1000_1b47                         ; 1000:1b3f
LAB_1000_1b41:
        MOV AL, 12h                                     ; 1000:1b41
        JMP SHORT LAB_1000_1b47                         ; 1000:1b43
LAB_1000_1b45:
        MOV AL, 13h                                     ; 1000:1b45
; 1000:1b47
LAB_1000_1b47:
        CALL FUN_1000_1e92                              ; 1000:1b47
        MOV BYTE PTR [SI].ship_seek, AL                 ; 1000:1b4a
        TEST AL, 10h                                    ; 1000:1b4d
        JZ SHORT LAB_1000_1b69                          ; 1000:1b4f
        MOV CX, 5h                                      ; 1000:1b51
; 1000:1b54
LAB_1000_1b54:
        PUSH SI                                         ; 1000:1b54
        CALL FUN_1000_2a0c                              ; 1000:1b55
        MOV AL, BYTE PTR [SI].ship_seek                 ; 1000:1b58
        POP SI                                          ; 1000:1b5b
        TEST AL, 10h                                    ; 1000:1b5c
        JZ SHORT LAB_1000_1b69                          ; 1000:1b5e
        LOOP LAB_1000_1b54                              ; 1000:1b60
        MOV BYTE PTR [SI].ship_seek, 0                  ; 1000:1b62
        JMP NEAR PTR FUN_1000_1a68                      ; 1000:1b66
; 1000:1b69
LAB_1000_1b69:
        CMP BYTE PTR [SI].ship_impulse, 50h             ; 1000:1b69
        JA SHORT LAB_1000_1b77                          ; 1000:1b6d
        AND BYTE PTR [SI].ship_impulse, 0Fh             ; 1000:1b6f
        OR BYTE PTR [SI].ship_impulse, 50h              ; 1000:1b73
; 1000:1b77
LAB_1000_1b77:
        RET                                             ; 1000:1b77

; ------------------------------------------------------------
; 1000:1b78
; FUN_1000_15d2 calls this label. Key 0xC3 jumps here.
FUN_1000_1b78:
        cdecl_gate _set_base_view
LAB_1000_1b7f:
        CALL FUN_1000_1e92                              ; 1000:1b7f
        CALL pick_ptr                                   ; 1000:1b82
        ; ptr table -> 1000:1b8d  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:1b85
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:1b85  ..".0.>.

; 1000:1b8d
LAB_1000_1b8d:
        MOV AL, BYTE PTR [BX].base_level                ; 1000:1b8d
        CMP AL, BYTE PTR [SI].ship_own_side             ; 1000:1b90
        JNZ SHORT LAB_1000_1ba4                         ; 1000:1b93
        MOV BYTE PTR [SI].ship_homing_level, AL         ; 1000:1b95
        MOV AX, WORD PTR [SI].ship_x                    ; 1000:1b98
        MOV WORD PTR [SI].ship_homing_x, AX             ; 1000:1b9b
        MOV AX, WORD PTR [SI].ship_y                    ; 1000:1b9e
        MOV WORD PTR [SI].ship_homing_y, AX             ; 1000:1ba1
; 1000:1ba4
LAB_1000_1ba4:
        RET                                             ; 1000:1ba4
LAB_1000_1ba5:
        CALL FUN_1000_1e92                              ; 1000:1ba5
        INC BYTE PTR [SI].ship_fire_control             ; 1000:1ba8
        AND BYTE PTR [SI].ship_fire_control, 3h         ; 1000:1bab
        RET                                             ; 1000:1baf
LAB_1000_1bb0:
        CALL FUN_1000_1ec1                              ; 1000:1bb0
        ADD BYTE PTR [BX], 40h                          ; 1000:1bb3
        RET                                             ; 1000:1bb6
; 1000:1bb7
LAB_1000_1bb7:
        CALL FUN_1000_1e92                              ; 1000:1bb7
        OR BYTE PTR [SI].ship_flags, 20h                ; 1000:1bba
        MOV SI, WORD PTR [SI].ship_formation            ; 1000:1bbd
        AND SI, SI                                      ; 1000:1bc0
        JNZ SHORT LAB_1000_1bb7                         ; 1000:1bc2
        RET                                             ; 1000:1bc4
; 1000:1bc5
LAB_1000_1bc5:
        CALL FUN_1000_1e92                              ; 1000:1bc5
        AND BYTE PTR [SI].ship_flags, 0DFh              ; 1000:1bc8
        MOV SI, WORD PTR [SI].ship_formation            ; 1000:1bcb
        AND SI, SI                                      ; 1000:1bce
        JNZ SHORT LAB_1000_1bc5                         ; 1000:1bd0
        RET                                             ; 1000:1bd2
LAB_1000_1bd3:
        CALL FUN_1000_1e92                              ; 1000:1bd3
        MOV BYTE PTR [SI].ship_seek, 0                  ; 1000:1bd6
        ADD BYTE PTR [SI].ship_heading, 10h             ; 1000:1bda
        RET                                             ; 1000:1bde
LAB_1000_1bdf:
        CALL FUN_1000_1e92                              ; 1000:1bdf
        MOV BYTE PTR [SI].ship_seek, 0                  ; 1000:1be2
        SUB BYTE PTR [SI].ship_heading, 10h             ; 1000:1be6
        RET                                             ; 1000:1bea
LAB_1000_1beb:
        CALL FUN_1000_1e92                              ; 1000:1beb
        AND BYTE PTR [SI].ship_seek, 7Fh                ; 1000:1bee
        MOV AL, BYTE PTR [SI].ship_impulse              ; 1000:1bf2
        AND AL, 0F0h                                    ; 1000:1bf5
        CMP AL, 0A0h                                    ; 1000:1bf7
        JNC SHORT LAB_1000_1bff                         ; 1000:1bf9
        ADD BYTE PTR [SI].ship_impulse, 10h             ; 1000:1bfb
; 1000:1bff
LAB_1000_1bff:
        RET                                             ; 1000:1bff
LAB_1000_1c00:
        CALL FUN_1000_1e92                              ; 1000:1c00
        AND BYTE PTR [SI].ship_seek, 7Fh                ; 1000:1c03
        MOV AL, BYTE PTR [SI].ship_impulse              ; 1000:1c07
        AND AL, 0F0h                                    ; 1000:1c0a
        JZ SHORT LAB_1000_1c16                          ; 1000:1c0c
        SUB BYTE PTR [SI].ship_impulse, 10h             ; 1000:1c0e
        MOV BYTE PTR [SI].ship_warp, 0                  ; 1000:1c12
; 1000:1c16
LAB_1000_1c16:
        RET                                             ; 1000:1c16
; 1000:1c17
LAB_1000_1c17:
        CALL FUN_1000_1e92                              ; 1000:1c17
        MOV AL, BYTE PTR [SI].ship_shot                 ; 1000:1c1a
        AND AL, AL                                      ; 1000:1c1d
        JS SHORT LAB_1000_1c2b                          ; 1000:1c1f
        JZ SHORT LAB_1000_1c2b                          ; 1000:1c21
        CMP AL, 4h                                      ; 1000:1c23
        JC SHORT LAB_1000_1c2b                          ; 1000:1c25
        MOV BYTE PTR [SI].ship_shot, 3h                 ; 1000:1c27
; 1000:1c2b
LAB_1000_1c2b:
        MOV SI, WORD PTR [SI].ship_formation            ; 1000:1c2b
        AND SI, SI                                      ; 1000:1c2e
        JNZ SHORT LAB_1000_1c17                         ; 1000:1c30
        RET                                             ; 1000:1c32
; 1000:1c33
LAB_1000_1c33:
        CALL FUN_1000_1e92                              ; 1000:1c33
        CALL FUN_1000_1c41                              ; 1000:1c36
        MOV SI, WORD PTR [SI].ship_formation            ; 1000:1c39
        AND SI, SI                                      ; 1000:1c3c
        JNZ SHORT LAB_1000_1c33                         ; 1000:1c3e
        RET                                             ; 1000:1c40

; ------------------------------------------------------------
; 1000:1c41
FUN_1000_1c41:
        TEST BYTE PTR [SI].ship_weapons_cooldown, 0FFh  ; 1000:1c41
        JNZ SHORT LAB_1000_1c95                         ; 1000:1c45
        MOV AL, BYTE PTR [SI].ship_shot                 ; 1000:1c47
        AND AL, AL                                      ; 1000:1c4a
        JNZ SHORT LAB_1000_1c95                         ; 1000:1c4c
        MOV AX, WORD PTR [SI].ship_heading              ; 1000:1c4e
        AND AX, WORD PTR 0F0Fh                          ; 1000:1c51
        TEST BYTE PTR [SI].ship_flags, 4h               ; 1000:1c54
        JZ SHORT LAB_1000_1c5d                          ; 1000:1c57
        MOV AH, 18h                                     ; 1000:1c59
        JMP SHORT LAB_1000_1c6e                         ; 1000:1c5b
; 1000:1c5d
LAB_1000_1c5d:
        ADD AH, 9h                                      ; 1000:1c5d
        CMP AH, 13h                                     ; 1000:1c60
        JC SHORT LAB_1000_1c6e                          ; 1000:1c63
        TEST BYTE PTR [SI].ship_warp, 0FFh              ; 1000:1c65
        JZ SHORT LAB_1000_1c6e                          ; 1000:1c69
        ADD AH, 7h                                      ; 1000:1c6b
; 1000:1c6e
LAB_1000_1c6e:
        MOV WORD PTR [SI].ship_shot_heading, AX         ; 1000:1c6e
        TEST BYTE PTR [SI].ship_torpedoes, 0FFh         ; 1000:1c71
        JZ SHORT LAB_1000_1c95                          ; 1000:1c75
        DEC BYTE PTR [SI].ship_torpedoes                ; 1000:1c77
        MOV BYTE PTR [SI].ship_shot, 26h                ; 1000:1c7a
        MOV BYTE PTR [SI].ship_weapons_cooldown, 6h     ; 1000:1c7e
        MOV AX, WORD PTR [SI].ship_x                    ; 1000:1c82
        MOV WORD PTR [SI].ship_shot_x, AX               ; 1000:1c85
        MOV AX, WORD PTR [SI].ship_y                    ; 1000:1c88
        MOV WORD PTR [SI].ship_shot_y, AX               ; 1000:1c8b
        MOV AL, BYTE PTR [SI].ship_plane                ; 1000:1c8e
        MOV BYTE PTR [SI].ship_shot_level, AL           ; 1000:1c91
        RET                                             ; 1000:1c94
; 1000:1c95
LAB_1000_1c95:
        MOV AX, 4h                                      ; 1000:1c95
        MOV BX, 0A25Ah                                  ; 1000:1c98
        CALL FUN_1000_1a97                              ; 1000:1c9b
        RET                                             ; 1000:1c9e
LAB_1000_1c9f:
        CALL FUN_1000_1e92                              ; 1000:1c9f
        CMP BYTE PTR [SI].ship_byte_2a, 0               ; 1000:1ca2
        JZ SHORT LAB_1000_1cac                          ; 1000:1ca6
        XOR BYTE PTR [SI].ship_get_mine, 1h             ; 1000:1ca8
; 1000:1cac
LAB_1000_1cac:
        RET                                             ; 1000:1cac
LAB_1000_1cad:
        CALL FUN_1000_1e92                              ; 1000:1cad
        XOR BYTE PTR [SI].ship_byte_29, 2h              ; 1000:1cb0
        RET                                             ; 1000:1cb4
; 1000:1cb5
LAB_1000_1cb5:
        CALL FUN_1000_1e92                              ; 1000:1cb5
        CALL gate_1000_1cc3                             ; 1000:1cb8
        MOV SI, WORD PTR [SI].ship_formation            ; 1000:1cbb
        AND SI, SI                                      ; 1000:1cbe
        JNZ SHORT LAB_1000_1cb5                         ; 1000:1cc0
        RET                                             ; 1000:1cc2

; ------------------------------------------------------------
; 1000:1cc3
; SI is the ship. cdecl_gate pops the argument into CX, so SI
; stays this ship for the formation link.
gate_1000_1cc3:
        cdecl_gate _arm_invisible, SI
; 1000:1ccd
; W command. FUN_1000_1e92 stays the direct call. warp_ship is one
; ship; SI is kept so the formation link is still this ship.
gate_1000_1ccd:
        CALL FUN_1000_1e92
        PUSH SI
        CALL _warp_ship
        POP CX
        MOV SI, WORD PTR [SI].ship_formation
        AND SI, SI
        JNZ SHORT gate_1000_1ccd
        RET

; 1000:1d01
LAB_1000_1d01:
        CALL FUN_1000_1e92                              ; 1000:1d01
        CALL FUN_1000_1d0f                              ; 1000:1d04
        MOV SI, WORD PTR [SI].ship_formation            ; 1000:1d07
        AND SI, SI                                      ; 1000:1d0a
        JNZ SHORT LAB_1000_1d01                         ; 1000:1d0c
        RET                                             ; 1000:1d0e

; ------------------------------------------------------------
; 1000:1d0f
FUN_1000_1d0f:
        MOV AL, BYTE PTR [SI].ship_impulse              ; 1000:1d0f
; AND AX, WORD PTR 0Fh  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 0Fh, 00h                               ; 1000:1d12
; CMP AX, WORD PTR 0Ah  (opcode 3D, which TASM SMART encodes as 83)
        DB  3Dh, 0Ah, 00h                               ; 1000:1d15
        JBE SHORT LAB_1000_1d1d                         ; 1000:1d18
        MOV AX, 14h                                     ; 1000:1d1a
; 1000:1d1d
LAB_1000_1d1d:
        MOV CL, 5h                                      ; 1000:1d1d
        SHL AX, CL                                      ; 1000:1d1f
        MOV BYTE PTR [SI].ship_warp, 0                  ; 1000:1d21
        MOV BYTE PTR [SI].ship_impulse, 0               ; 1000:1d25
        MOV DI, SI                                      ; 1000:1d29
        CALL FUN_1000_239b                              ; 1000:1d2b
        RET                                             ; 1000:1d2e
; 1000:1d2f
LAB_1000_1d2f:
        CALL FUN_1000_1e92                              ; 1000:1d2f
        MOV BYTE PTR [SI + 22h], 0                      ; 1000:1d32
        CMP BYTE PTR [SI + 15h], 14h                    ; 1000:1d36
        JA SHORT LAB_1000_1d53                          ; 1000:1d3a
        CALL pick_ptr                                   ; 1000:1d3c
        ; ptr table -> 1000:1d47  [ptr] 1000:904c 1000:90ec 1000:918c 1000:922c
; 1000:1d3f
        DB  4Ch, 90h, 0ECh, 90h, 8Ch, 91h, 2Ch, 92h     ; 1000:1d3f  L.....,.

; 1000:1d47
LAB_1000_1d47:
        MOV DI, BX                                      ; 1000:1d47
; XCHG DI, SI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0FEh                                   ; 1000:1d49
        CMP BYTE PTR [DI + 6h], 0                       ; 1000:1d4b
        JNZ SHORT FUN_1000_1d64                         ; 1000:1d4f
; XCHG DI, SI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0FEh                                   ; 1000:1d51
; 1000:1d53
LAB_1000_1d53:
        MOV SI, WORD PTR [SI + 32h]                     ; 1000:1d53
        AND SI, SI                                      ; 1000:1d56
        JNZ SHORT LAB_1000_1d2f                         ; 1000:1d58
        MOV AX, 4h                                      ; 1000:1d5a
        MOV BX, 0A25Ah                                  ; 1000:1d5d
        CALL FUN_1000_1a97                              ; 1000:1d60
        RET                                             ; 1000:1d63

; ------------------------------------------------------------
; 1000:1d64
; SI is the mine array and DI is the ship. Both stay.
; A full array leaves ship_mines unchanged.
FUN_1000_1d64:
        cdecl_gate _fill_mine_slot, SI, , DI
; 1000:1d97
LAB_1000_1d97:
        CALL FUN_1000_1e92                              ; 1000:1d97
        CALL FUN_1000_1da5                              ; 1000:1d9a
        MOV SI, WORD PTR [SI + 32h]                     ; 1000:1d9d
        AND SI, SI                                      ; 1000:1da0
        JNZ SHORT LAB_1000_1d97                         ; 1000:1da2
        RET                                             ; 1000:1da4

; ------------------------------------------------------------
; 1000:1da5
FUN_1000_1da5:
        TEST BYTE PTR [SI + 15h], 0FFh                  ; 1000:1da5
        JNZ SHORT LAB_1000_1dee                         ; 1000:1da9
        TEST BYTE PTR [SI + 19h], 80h                   ; 1000:1dab
        JNZ SHORT LAB_1000_1dee                         ; 1000:1daf
        MOV AX, 0C8h                                    ; 1000:1db1
        MOV DI, SI                                      ; 1000:1db4
        CALL FUN_1000_239b                              ; 1000:1db6
        MOV AX, WORD PTR [SI + 0Ah]                     ; 1000:1db9
        AND AX, WORD PTR 0F0Fh                          ; 1000:1dbc
        ADD AH, 9h                                      ; 1000:1dbf
        CMP AH, 13h                                     ; 1000:1dc2
        JC SHORT LAB_1000_1dd0                          ; 1000:1dc5
        TEST BYTE PTR [SI + 14h], 0FFh                  ; 1000:1dc7
        JZ SHORT LAB_1000_1dd0                          ; 1000:1dcb
        ADD AH, 7h                                      ; 1000:1dcd
; 1000:1dd0
LAB_1000_1dd0:
        MOV WORD PTR [SI + 1Fh], AX                     ; 1000:1dd0
        MOV BYTE PTR [SI + 19h], 8Ch                    ; 1000:1dd3
        MOV BYTE PTR [SI + 15h], 0Ch                    ; 1000:1dd7
        MOV AX, WORD PTR [SI + 1h]                      ; 1000:1ddb
        MOV WORD PTR [SI + 1Ah], AX                     ; 1000:1dde
        MOV AX, WORD PTR [SI + 3h]                      ; 1000:1de1
        MOV WORD PTR [SI + 1Ch], AX                     ; 1000:1de4
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:1de7
        MOV BYTE PTR [SI + 1Eh], AL                     ; 1000:1dea
        RET                                             ; 1000:1ded
; 1000:1dee
LAB_1000_1dee:
        MOV AX, 4h                                      ; 1000:1dee
        MOV BX, 0A25Ah                                  ; 1000:1df1
        CALL FUN_1000_1a97                              ; 1000:1df4
        RET                                             ; 1000:1df7
; 1000:1df8
LAB_1000_1df8:
        CALL FUN_1000_1e92                              ; 1000:1df8
        CALL FUN_1000_1e06                              ; 1000:1dfb
        MOV SI, WORD PTR [SI + 32h]                     ; 1000:1dfe
        AND SI, SI                                      ; 1000:1e01
        JNZ SHORT LAB_1000_1df8                         ; 1000:1e03
        RET                                             ; 1000:1e05

; ------------------------------------------------------------
; 1000:1e06
FUN_1000_1e06:
        TEST BYTE PTR [SI + 15h], 0FFh                  ; 1000:1e06
        JNZ SHORT LAB_1000_1e4a                         ; 1000:1e0a
        TEST BYTE PTR [SI + 19h], 80h                   ; 1000:1e0c
        JNZ SHORT LAB_1000_1e4a                         ; 1000:1e10
        MOV AX, 64h                                     ; 1000:1e12
        MOV DI, SI                                      ; 1000:1e15
        CALL FUN_1000_239b                              ; 1000:1e17
        MOV AX, WORD PTR [SI + 0Ah]                     ; 1000:1e1a
        AND AH, 0Fh                                     ; 1000:1e1d
        SUB AH, 9h                                      ; 1000:1e20
        JNS SHORT LAB_1000_1e29                         ; 1000:1e23
        NEG AH                                          ; 1000:1e25
        XOR AL, 8h                                      ; 1000:1e27
; 1000:1e29
LAB_1000_1e29:
        AND AX, WORD PTR 0F0Fh                          ; 1000:1e29
        MOV WORD PTR [SI + 1Fh], AX                     ; 1000:1e2c
        MOV BYTE PTR [SI + 19h], 0CAh                   ; 1000:1e2f
        MOV BYTE PTR [SI + 15h], 0Ah                    ; 1000:1e33
        MOV AX, WORD PTR [SI + 1h]                      ; 1000:1e37
        MOV WORD PTR [SI + 1Ah], AX                     ; 1000:1e3a
        MOV AX, WORD PTR [SI + 3h]                      ; 1000:1e3d
        MOV WORD PTR [SI + 1Ch], AX                     ; 1000:1e40
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:1e43
        MOV BYTE PTR [SI + 1Eh], AL                     ; 1000:1e46
        RET                                             ; 1000:1e49
; 1000:1e4a
LAB_1000_1e4a:
        MOV AX, 4h                                      ; 1000:1e4a
        MOV BX, 0A25Ah                                  ; 1000:1e4d
        CALL FUN_1000_1a97                              ; 1000:1e50
        RET                                             ; 1000:1e53
; 1000:1e54
LAB_1000_1e54:
        CALL FUN_1000_1e92                              ; 1000:1e54
        AND BYTE PTR [SI], 0EFh                         ; 1000:1e57
        MOV SI, WORD PTR [SI + 32h]                     ; 1000:1e5a
        AND SI, SI                                      ; 1000:1e5d
        JNZ SHORT LAB_1000_1e54                         ; 1000:1e5f
        RET                                             ; 1000:1e61
LAB_1000_1e62:
        CALL FUN_1000_1e92                              ; 1000:1e62
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:1e65
        CMP AX, WORD PTR 1388h                          ; 1000:1e68
        JC SHORT LAB_1000_1e77                          ; 1000:1e6b
        MOV AX, 4h                                      ; 1000:1e6d
        MOV BX, 0A25Ah                                  ; 1000:1e70
        CALL FUN_1000_1a97                              ; 1000:1e73
        RET                                             ; 1000:1e76
; 1000:1e77
LAB_1000_1e77:
        MOV WORD PTR [SI + 0Ch], 0C350h                 ; 1000:1e77
        RET                                             ; 1000:1e7c
LAB_1000_1e7d:
        CALL pick_ptr                                   ; 1000:1e7d
        ; ptr table -> 1000:1e88  [ptr] 1000:89d8 1000:89d9 1000:89da 1000:89db
; 1000:1e80
        DB  0D8h, 89h, 0D9h, 89h, 0DAh, 89h, 0DBh, 89h  ; 1000:1e80  ........

; 1000:1e88
LAB_1000_1e88:
        OR BYTE PTR [BX], 1h                            ; 1000:1e88
        RET                                             ; 1000:1e8b
LAB_1000_1e8c:
        MOV BYTE PTR DS:[0EDh], 1h                      ; 1000:1e8c
        RET                                             ; 1000:1e91

; ------------------------------------------------------------
; 1000:1e92
FUN_1000_1e92:
        TEST BYTE PTR [SI], 80h                         ; 1000:1e92
        JZ SHORT LAB_1000_1eb6                          ; 1000:1e95
        TEST BYTE PTR DS:[pause_mask], 80h              ; 1000:1e97
        JNZ SHORT LAB_1000_1eb6                         ; 1000:1e9c
        PUSH CX                                         ; 1000:1e9e
        MOV CL, BYTE PTR DS:[current_side]              ; 1000:1e9f
        MOV CH, 1h                                      ; 1000:1ea3
        SHL CH, CL                                      ; 1000:1ea5
        AND CH, BYTE PTR DS:[pause_mask]                ; 1000:1ea7
        POP CX                                          ; 1000:1eab
        JNZ SHORT LAB_1000_1eb6                         ; 1000:1eac
        CALL FUN_1000_1ec1                              ; 1000:1eae
        TEST BYTE PTR [BX], 10h                         ; 1000:1eb1
        JZ SHORT LAB_1000_1ec0                          ; 1000:1eb4
; 1000:1eb6
LAB_1000_1eb6:
        MOV AX, 6h                                      ; 1000:1eb6
        MOV BX, 0A25Ah                                  ; 1000:1eb9
        CALL FUN_1000_1a97                              ; 1000:1ebc
        POP BX                                          ; 1000:1ebf
; 1000:1ec0
LAB_1000_1ec0:
        RET                                             ; 1000:1ec0

; ------------------------------------------------------------
; 1000:1ec1
; BX comes back as side_flags + (current_side & 3).
; side_flag_ptr returns that pointer in AX.
FUN_1000_1ec1:
        cdecl_gate _side_flag_ptr, , BX
; 1000:1ece
pick_ptr:
        POP BX                                          ; 1000:1ece
        ADD BX, 8h                                      ; 1000:1ecf
        PUSH BX                                         ; 1000:1ed2
        PUSH AX                                         ; 1000:1ed3
        SUB BX, 8h                                      ; 1000:1ed4
        MOV AL, DS:[current_side]                       ; 1000:1ed7
; AND AX, WORD PTR 3h  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 03h, 00h                               ; 1000:1eda
        SHL AX, 1h                                      ; 1000:1edd
        ADD BX, AX                                      ; 1000:1edf
        POP AX                                          ; 1000:1ee1
        MOV BX, WORD PTR CS:[BX]                        ; 1000:1ee2
        RET                                             ; 1000:1ee5

; ------------------------------------------------------------
; 1000:1ee6
; The caller uses no register afterward. cdecl_gate is CALL / RET.
FUN_1000_1ee6:
        cdecl_gate _update_all_ships

; ------------------------------------------------------------
; 1000:22a2
; The caller uses no register afterward. cdecl_gate is CALL / RET.
FUN_1000_22a2:
        cdecl_gate _walk_planets

; DI is the planet. BP and SI come back to the C caller.
; 8086 cannot address SP, so the argument is read through BP.
PUBLIC _relocate_planet
_relocate_planet:
        PUSH BP
        MOV BP, SP
        PUSH SI
        PUSH DI
        MOV DI, WORD PTR [BP + 4]
        CALL FUN_1000_2310
        POP DI
        POP SI
        POP BP
        RET

; ------------------------------------------------------------
; 1000:2310
FUN_1000_2310:
        PUSH DI                                         ; 1000:2310
; XCHG DI, SI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0FEh                                   ; 1000:2311
; 1000:2313
LAB_1000_2313:
        CALL FUN_1000_429b                              ; 1000:2313
        MOV WORD PTR [SI + 1h], AX                      ; 1000:2316
        CALL FUN_1000_429b                              ; 1000:2319
        MOV WORD PTR [SI + 3h], AX                      ; 1000:231c
        MOV BP, 3E8h                                    ; 1000:231f
        MOV DX, 1B58h                                   ; 1000:2322
        CALL FUN_1000_4217                              ; 1000:2325
        JC SHORT LAB_1000_2313                          ; 1000:2328
        MOV AL, 0Eh                                     ; 1000:232a
        CALL FUN_1000_41f0                              ; 1000:232c
        MOV BYTE PTR [SI], AL                           ; 1000:232f
        MOV BYTE PTR [SI + 7h], 0                       ; 1000:2331
        MOV BYTE PTR [SI + 8h], 0                       ; 1000:2335
        MOV BYTE PTR [SI + 6h], 0                       ; 1000:2339
        MOV BYTE PTR [SI + 0Ah], 0FFh                   ; 1000:233d
        POP DI                                          ; 1000:2341
        RET                                             ; 1000:2342

; ------------------------------------------------------------
; 1000:2343
; Nothing live in the caller. cdecl_gate is CALL / RET.
FUN_1000_2343:
        cdecl_gate _tick_mine_lifetimes

; ------------------------------------------------------------
; DI is the ship and AX is the charge. The scaled amount comes back.
PUBLIC _add_scaled_charge
_add_scaled_charge:
        PUSH BP
        MOV BP, SP
        PUSH DI
        MOV DI, WORD PTR [BP + 4]
        MOV AX, WORD PTR [BP + 6]
        CALL FUN_1000_237b
        POP DI
        POP BP
        RET

; ------------------------------------------------------------
; 1000:237b
FUN_1000_237b:
        CMP BYTE PTR [DI + 34h], 0                      ; 1000:237b
        JZ SHORT LAB_1000_2385                          ; 1000:237f
        SHR AX, 1h                                      ; 1000:2381
        SHR AX, 1h                                      ; 1000:2383
; 1000:2385
LAB_1000_2385:
        TEST BYTE PTR [DI], 20h                         ; 1000:2385
        JZ SHORT FUN_1000_239b                          ; 1000:2388
        TEST BYTE PTR [DI + 19h], 80h                   ; 1000:238a
        JNZ SHORT FUN_1000_239b                         ; 1000:238e
        PUSH DX                                         ; 1000:2390
        XOR DX, DX                                      ; 1000:2391
        PUSH CX                                         ; 1000:2393
        MOV CX, 3h                                      ; 1000:2394
        DIV CX                                          ; 1000:2397
        POP CX                                          ; 1000:2399
        POP DX                                          ; 1000:239a

; ------------------------------------------------------------
; 1000:239b
; DI is the ship and AX is the charge. Both come back.
; BX comes back as well.
FUN_1000_239b:
        PUSH BX
        PUSH AX
        PUSH DI
        CALL _add_pending_charge
        POP CX
        POP AX
        POP BX
        RET

; ------------------------------------------------------------
; 1000:23b3
; AL comes back as the current side's handicap byte.
; BX and CX stay.
FUN_1000_23b3:
        PUSH CX
        PUSH BX
        CALL _read_handicap
        POP BX
        POP CX
        RET

; ------------------------------------------------------------
; 1000:23c4
; AX is the scaled distance, or 0FFFEh when the level bytes differ.
; CF is set for 0FFFEh and 0FFFFh.
; SI and DI are position records. CL is the shift.
; CX, SI, DI, and ES stay.
FUN_1000_23c4:
        PUSH ES
        PUSH CX
        PUSH DI
        PUSH SI
        CALL _distance_or_far
        POP SI
        POP DI
        POP CX
        POP ES
        CMP AX, 0FFFEh
        JC SHORT LAB_1000_23d2
        STC
        RET
LAB_1000_23d2:
        CLC
        RET

; ------------------------------------------------------------
; 1000:2470
; AX comes back as the root, AH clear. BX is the XLAT base.
; CX, DX, and ES stay.
FUN_1000_2470:
        PUSH ES
        PUSH CX
        PUSH AX
        CALL _distance_sqrt_index
        POP CX
        POP CX
        POP ES
        PUSH CX
        MOV CL, AL
        MOV AL, AH
        XOR AH, AH
        SHL AX, 1
        MOV BX, AX
        MOV BX, WORD PTR CS:[BX + OFFSET sqrt_table_bases]
        MOV AL, CL
        XLAT BYTE PTR CS:[BX]
        XOR AH, AH
        POP CX
        RET

; Near cdecl. The argument is the sum of squares.
; AX comes back as the root from FUN_1000_2470, AH clear.
PUBLIC _distance_sqrt
_distance_sqrt:
        PUSH BP
        MOV BP, SP
        MOV AX, WORD PTR [BP + 4]
        CALL FUN_1000_2470
        POP BP
        RET

sqrt_table_bases LABEL WORD
        DW OFFSET xlat_250d
        DW OFFSET xlat_260d
        DW OFFSET xlat_268d
        DW OFFSET xlat_270d
        DW OFFSET xlat_278d
        DW OFFSET xlat_280d
        DW OFFSET xlat_288d
        DW OFFSET xlat_290d
        DW OFFSET xlat_298c

; 1000:250d
xlat_250d:
        DB  00h, 01h, 01h, 02h, 02h, 02h, 02h, 03h      ; 1000:250d  ........
        DB  03h, 03h, 03h, 03h, 03h, 04h, 04h, 04h      ; 1000:2515  ........
        DB  04h, 04h, 04h, 04h, 04h, 05h, 05h, 05h      ; 1000:251d  ........
        DB  05h, 05h, 05h, 05h, 05h, 05h, 05h, 06h      ; 1000:2525  ........
        DB  06h, 06h, 06h, 06h, 06h, 06h, 06h, 06h      ; 1000:252d  ........
        DB  06h, 06h, 06h, 07h, 07h, 07h, 07h, 07h      ; 1000:2535  ........
        DB  07h, 07h, 07h, 07h, 07h, 07h, 07h, 07h      ; 1000:253d  ........
        DB  07h, 08h, 08h, 08h, 08h, 08h, 08h, 08h      ; 1000:2545  ........
        DB  08h, 08h, 08h, 08h, 08h, 08h, 08h, 08h      ; 1000:254d  ........
        DB  08h, 09h, 09h, 09h, 09h, 09h, 09h, 09h      ; 1000:2555  ........
        DB  09h, 09h, 09h, 09h, 09h, 09h, 09h, 09h      ; 1000:255d  ........
        DB  09h, 09h, 09h, 0Ah, 0Ah, 0Ah, 0Ah, 0Ah      ; 1000:2565  ........
        DB  0Ah, 0Ah, 0Ah, 0Ah, 0Ah, 0Ah, 0Ah, 0Ah      ; 1000:256d  ........
        DB  0Ah, 0Ah, 0Ah, 0Ah, 0Ah, 0Ah, 0Ah, 0Bh      ; 1000:2575  ........
        DB  0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh      ; 1000:257d  ........
        DB  0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh      ; 1000:2585  ........
        DB  0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Ch, 0Ch, 0Ch      ; 1000:258d  ........
        DB  0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch      ; 1000:2595  ........
        DB  0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch      ; 1000:259d  ........
        DB  0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Dh, 0Dh, 0Dh      ; 1000:25a5  ........
        DB  0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh      ; 1000:25ad  ........
        DB  0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh      ; 1000:25b5  ........
        DB  0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Dh, 0Eh      ; 1000:25bd  ........
        DB  0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh      ; 1000:25c5  ........
        DB  0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh      ; 1000:25cd  ........
        DB  0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh      ; 1000:25d5  ........
        DB  0Eh, 0Eh, 0Eh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh      ; 1000:25dd  ........
        DB  0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh      ; 1000:25e5  ........
        DB  0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh      ; 1000:25ed  ........
        DB  0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh, 0Fh      ; 1000:25f5  ........
        DB  0Fh, 10h, 10h, 10h, 10h, 10h, 10h, 10h      ; 1000:25fd  ........
        DB  10h, 10h, 10h, 10h, 10h, 10h, 10h, 10h      ; 1000:2605  ........
xlat_260d:
        DB  10h, 10h, 10h, 10h, 10h, 10h, 10h, 10h      ; 1000:260d  ........
        DB  10h, 11h, 11h, 11h, 11h, 11h, 11h, 11h      ; 1000:2615  ........
        DB  11h, 11h, 11h, 11h, 11h, 11h, 11h, 11h      ; 1000:261d  ........
        DB  11h, 11h, 12h, 12h, 12h, 12h, 12h, 12h      ; 1000:2625  ........
        DB  12h, 12h, 12h, 12h, 12h, 12h, 12h, 12h      ; 1000:262d  ........
        DB  12h, 12h, 12h, 12h, 13h, 13h, 13h, 13h      ; 1000:2635  ........
        DB  13h, 13h, 13h, 13h, 13h, 13h, 13h, 13h      ; 1000:263d  ........
        DB  13h, 13h, 13h, 13h, 13h, 13h, 13h, 14h      ; 1000:2645  ........
        DB  14h, 14h, 14h, 14h, 14h, 14h, 14h, 14h      ; 1000:264d  ........
        DB  14h, 14h, 14h, 14h, 14h, 14h, 14h, 14h      ; 1000:2655  ........
        DB  14h, 14h, 14h, 15h, 15h, 15h, 15h, 15h      ; 1000:265d  ........
        DB  15h, 15h, 15h, 15h, 15h, 15h, 15h, 15h      ; 1000:2665  ........
        DB  15h, 15h, 15h, 15h, 15h, 15h, 15h, 15h      ; 1000:266d  ........
        DB  16h, 16h, 16h, 16h, 16h, 16h, 16h, 16h      ; 1000:2675  ........
        DB  16h, 16h, 16h, 16h, 16h, 16h, 16h, 16h      ; 1000:267d  ........
        DB  16h, 16h, 16h, 16h, 16h, 16h, 17h, 17h      ; 1000:2685  ........
xlat_268d:
        DB  17h, 17h, 17h, 17h, 17h, 17h, 17h, 17h      ; 1000:268d  ........
        DB  17h, 17h, 18h, 18h, 18h, 18h, 18h, 18h      ; 1000:2695  ........
        DB  18h, 18h, 18h, 18h, 18h, 18h, 19h, 19h      ; 1000:269d  ........
        DB  19h, 19h, 19h, 19h, 19h, 19h, 19h, 19h      ; 1000:26a5  ........
        DB  19h, 19h, 19h, 1Ah, 1Ah, 1Ah, 1Ah, 1Ah      ; 1000:26ad  ........
        DB  1Ah, 1Ah, 1Ah, 1Ah, 1Ah, 1Ah, 1Ah, 1Ah      ; 1000:26b5  ........
        DB  1Bh, 1Bh, 1Bh, 1Bh, 1Bh, 1Bh, 1Bh, 1Bh      ; 1000:26bd  ........
        DB  1Bh, 1Bh, 1Bh, 1Bh, 1Bh, 1Ch, 1Ch, 1Ch      ; 1000:26c5  ........
        DB  1Ch, 1Ch, 1Ch, 1Ch, 1Ch, 1Ch, 1Ch, 1Ch      ; 1000:26cd  ........
        DB  1Ch, 1Ch, 1Ch, 1Dh, 1Dh, 1Dh, 1Dh, 1Dh      ; 1000:26d5  ........
        DB  1Dh, 1Dh, 1Dh, 1Dh, 1Dh, 1Dh, 1Dh, 1Dh      ; 1000:26dd  ........
        DB  1Dh, 1Dh, 1Eh, 1Eh, 1Eh, 1Eh, 1Eh, 1Eh      ; 1000:26e5  ........
        DB  1Eh, 1Eh, 1Eh, 1Eh, 1Eh, 1Eh, 1Eh, 1Eh      ; 1000:26ed  ........
        DB  1Eh, 1Fh, 1Fh, 1Fh, 1Fh, 1Fh, 1Fh, 1Fh      ; 1000:26f5  ........
        DB  1Fh, 1Fh, 1Fh, 1Fh, 1Fh, 1Fh, 1Fh, 1Fh      ; 1000:26fd  ........
        DB  20h, 20h, 20h, 20h, 20h, 20h, 20h, 20h      ; 1000:2705          
xlat_270d:
        DB  20h, 20h, 20h, 20h, 21h, 21h, 21h, 21h      ; 1000:270d      !!!!
        DB  21h, 21h, 21h, 21h, 22h, 22h, 22h, 22h      ; 1000:2715  !!!!""""
        DB  22h, 22h, 22h, 22h, 22h, 23h, 23h, 23h      ; 1000:271d  """""###
        DB  23h, 23h, 23h, 23h, 23h, 23h, 24h, 24h      ; 1000:2725  ######$$
        DB  24h, 24h, 24h, 24h, 24h, 24h, 24h, 25h      ; 1000:272d  $$$$$$$%
        DB  25h, 25h, 25h, 25h, 25h, 25h, 25h, 25h      ; 1000:2735  %%%%%%%%
        DB  26h, 26h, 26h, 26h, 26h, 26h, 26h, 26h      ; 1000:273d  &&&&&&&&
        DB  26h, 27h, 27h, 27h, 27h, 27h, 27h, 27h      ; 1000:2745  &'''''''
        DB  27h, 27h, 27h, 28h, 28h, 28h, 28h, 28h      ; 1000:274d  '''(((((
        DB  28h, 28h, 28h, 28h, 28h, 29h, 29h, 29h      ; 1000:2755  ((((()))
        DB  29h, 29h, 29h, 29h, 29h, 29h, 29h, 2Ah      ; 1000:275d  )))))))*
        DB  2Ah, 2Ah, 2Ah, 2Ah, 2Ah, 2Ah, 2Ah, 2Ah      ; 1000:2765  ********
        DB  2Ah, 2Ah, 2Bh, 2Bh, 2Bh, 2Bh, 2Bh, 2Bh      ; 1000:276d  **++++++
        DB  2Bh, 2Bh, 2Bh, 2Bh, 2Bh, 2Ch, 2Ch, 2Ch      ; 1000:2775  +++++,,,
        DB  2Ch, 2Ch, 2Ch, 2Ch, 2Ch, 2Ch, 2Ch, 2Ch      ; 1000:277d  ,,,,,,,,
        DB  2Dh, 2Dh, 2Dh, 2Dh, 2Dh, 2Dh, 2Dh, 2Dh      ; 1000:2785  --------
xlat_278d:
        DB  2Dh, 2Eh, 2Eh, 2Eh, 2Eh, 2Eh, 2Eh, 2Fh      ; 1000:278d  -....../
        DB  2Fh, 2Fh, 2Fh, 2Fh, 2Fh, 30h, 30h, 30h      ; 1000:2795  /////000
        DB  30h, 30h, 30h, 31h, 31h, 31h, 31h, 31h      ; 1000:279d  00011111
        DB  31h, 32h, 32h, 32h, 32h, 32h, 32h, 33h      ; 1000:27a5  12222223
        DB  33h, 33h, 33h, 33h, 33h, 33h, 34h, 34h      ; 1000:27ad  33333344
        DB  34h, 34h, 34h, 34h, 35h, 35h, 35h, 35h      ; 1000:27b5  44445555
        DB  35h, 35h, 35h, 36h, 36h, 36h, 36h, 36h      ; 1000:27bd  55566666
        DB  36h, 36h, 37h, 37h, 37h, 37h, 37h, 37h      ; 1000:27c5  66777777
        DB  37h, 38h, 38h, 38h, 38h, 38h, 38h, 38h      ; 1000:27cd  78888888
        DB  39h, 39h, 39h, 39h, 39h, 39h, 39h, 3Ah      ; 1000:27d5  9999999:
        DB  3Ah, 3Ah, 3Ah, 3Ah, 3Ah, 3Ah, 3Bh, 3Bh      ; 1000:27dd  ::::::;;
        DB  3Bh, 3Bh, 3Bh, 3Bh, 3Bh, 3Ch, 3Ch, 3Ch      ; 1000:27e5  ;;;;;<<<
        DB  3Ch, 3Ch, 3Ch, 3Ch, 3Ch, 3Dh, 3Dh, 3Dh      ; 1000:27ed  <<<<<===
        DB  3Dh, 3Dh, 3Dh, 3Dh, 3Eh, 3Eh, 3Eh, 3Eh      ; 1000:27f5  ====>>>>
        DB  3Eh, 3Eh, 3Eh, 3Eh, 3Fh, 3Fh, 3Fh, 3Fh      ; 1000:27fd  >>>>????
        DB  3Fh, 3Fh, 3Fh, 3Fh, 40h, 40h, 40h, 40h      ; 1000:2805  ????@@@@
xlat_280d:
        DB  40h, 40h, 41h, 41h, 41h, 41h, 42h, 42h      ; 1000:280d  @@AAAABB
        DB  42h, 42h, 43h, 43h, 43h, 43h, 44h, 44h      ; 1000:2815  BBCCCCDD
        DB  44h, 44h, 44h, 45h, 45h, 45h, 45h, 46h      ; 1000:281d  DDDEEEEF
        DB  46h, 46h, 46h, 47h, 47h, 47h, 47h, 47h      ; 1000:2825  FFFGGGGG
        DB  48h, 48h, 48h, 48h, 49h, 49h, 49h, 49h      ; 1000:282d  HHHHIIII
        DB  49h, 4Ah, 4Ah, 4Ah, 4Ah, 4Bh, 4Bh, 4Bh      ; 1000:2835  IJJJJKKK
        DB  4Bh, 4Bh, 4Ch, 4Ch, 4Ch, 4Ch, 4Ch, 4Dh      ; 1000:283d  KKLLLLLM
        DB  4Dh, 4Dh, 4Dh, 4Dh, 4Eh, 4Eh, 4Eh, 4Eh      ; 1000:2845  MMMMNNNN
        DB  4Eh, 4Fh, 4Fh, 4Fh, 4Fh, 4Fh, 50h, 50h      ; 1000:284d  NOOOOOPP
        DB  50h, 50h, 50h, 51h, 51h, 51h, 51h, 51h      ; 1000:2855  PPPQQQQQ
        DB  52h, 52h, 52h, 52h, 52h, 53h, 53h, 53h      ; 1000:285d  RRRRRSSS
        DB  53h, 53h, 54h, 54h, 54h, 54h, 54h, 55h      ; 1000:2865  SSTTTTTU
        DB  55h, 55h, 55h, 55h, 56h, 56h, 56h, 56h      ; 1000:286d  UUUUVVVV
        DB  56h, 56h, 57h, 57h, 57h, 57h, 57h, 58h      ; 1000:2875  VVWWWWWX
        DB  58h, 58h, 58h, 58h, 58h, 59h, 59h, 59h      ; 1000:287d  XXXXXYYY
        DB  59h, 59h, 5Ah, 5Ah, 5Ah, 5Ah, 5Ah, 5Ah      ; 1000:2885  YYZZZZZZ
xlat_288d:
        DB  5Bh, 5Bh, 5Bh, 5Ch, 5Ch, 5Ch, 5Dh, 5Dh      ; 1000:288d  [[[\\\]]
        DB  5Dh, 5Eh, 5Eh, 5Eh, 5Fh, 5Fh, 5Fh, 60h      ; 1000:2895  ]^^^___`
        DB  60h, 60h, 61h, 61h, 61h, 62h, 62h, 62h      ; 1000:289d  ``aaabbb
        DB  63h, 63h, 63h, 64h, 64h, 64h, 65h, 65h      ; 1000:28a5  cccdddee
        DB  65h, 66h, 66h, 66h, 67h, 67h, 67h, 68h      ; 1000:28ad  efffgggh
        DB  68h, 68h, 68h, 69h, 69h, 69h, 6Ah, 6Ah      ; 1000:28b5  hhhiiijj
        DB  6Ah, 6Bh, 6Bh, 6Bh, 6Bh, 6Ch, 6Ch, 6Ch      ; 1000:28bd  jkkkklll
        DB  6Dh, 6Dh, 6Dh, 6Eh, 6Eh, 6Eh, 6Eh, 6Fh      ; 1000:28c5  mmmnnnno
        DB  6Fh, 6Fh, 70h, 70h, 70h, 70h, 71h, 71h      ; 1000:28cd  ooppppqq
        DB  71h, 72h, 72h, 72h, 72h, 73h, 73h, 73h      ; 1000:28d5  qrrrrsss
        DB  74h, 74h, 74h, 74h, 75h, 75h, 75h, 75h      ; 1000:28dd  ttttuuuu
        DB  76h, 76h, 76h, 77h, 77h, 77h, 77h, 78h      ; 1000:28e5  vvvwwwwx
        DB  78h, 78h, 78h, 79h, 79h, 79h, 79h, 7Ah      ; 1000:28ed  xxxyyyyz
        DB  7Ah, 7Ah, 7Bh, 7Bh, 7Bh, 7Bh, 7Ch, 7Ch      ; 1000:28f5  zz{{{{||
        DB  7Ch, 7Ch, 7Dh, 7Dh, 7Dh, 7Dh, 7Eh, 7Eh      ; 1000:28fd  ||}}}}~~
        DB  7Eh, 7Eh, 7Fh, 7Fh, 7Fh, 7Fh, 80h, 80h      ; 1000:2905  ~~......
xlat_290d:
        DB  80h, 81h, 81h, 82h, 82h, 83h, 83h, 84h      ; 1000:290d  ........
        DB  84h, 85h, 85h, 86h, 86h, 87h, 87h, 88h      ; 1000:2915  ........
        DB  88h, 88h, 89h, 89h, 8Ah, 8Ah, 8Bh, 8Bh      ; 1000:291d  ........
        DB  8Ch, 8Ch, 8Dh, 8Dh, 8Eh, 8Eh, 8Eh, 8Fh      ; 1000:2925  ........
        DB  8Fh, 90h, 90h, 91h, 91h, 91h, 92h, 92h      ; 1000:292d  ........
        DB  93h, 93h, 94h, 94h, 95h, 95h, 95h, 96h      ; 1000:2935  ........
        DB  96h, 97h, 97h, 98h, 98h, 98h, 99h, 99h      ; 1000:293d  ........
        DB  9Ah, 9Ah, 9Bh, 9Bh, 9Bh, 9Ch, 9Ch, 9Dh      ; 1000:2945  ........
        DB  9Dh, 9Dh, 9Eh, 9Eh, 9Fh, 9Fh, 9Fh, 0A0h     ; 1000:294d  ........
        DB  0A0h, 0A1h, 0A1h, 0A1h, 0A2h, 0A2h, 0A3h, 0A3h; 1000:2955  ........
        DB  0A4h, 0A4h, 0A5h, 0A5h, 0A5h, 0A6h, 0A6h, 0A6h; 1000:295d  ........
        DB  0A7h, 0A7h, 0A8h, 0A8h, 0A8h, 0A9h, 0A9h, 0AAh; 1000:2965  ........
        DB  0AAh, 0AAh, 0ABh, 0ABh, 0ABh, 0ACh, 0ACh, 0ADh; 1000:296d  ........
        DB  0ADh, 0ADh, 0AEh, 0AEh, 0AEh, 0AFh, 0AFh, 0AFh; 1000:2975  ........
        DB  0B0h, 0B0h, 0B1h, 0B1h, 0B1h, 0B2h, 0B2h, 0B2h; 1000:297d  ........
        DB  0B3h, 0B3h, 0B3h, 0B4h, 0B4h, 0B4h, 0B5h                                    ; 1000:2985
xlat_298c:
        DB  0B5h                                    ; 1000:298c
        DB  0B6h, 0B7h, 0B7h, 0B8h, 0B9h, 0BAh, 0BAh, 0BBh; 1000:298d  ........
        DB  0BCh, 0BCh, 0BDh, 0BEh, 0BEh, 0BFh, 0C0h, 0C0h; 1000:2995  ........
        DB  0C1h, 0C2h, 0C2h, 0C3h, 0C4h, 0C4h, 0C5h, 0C6h; 1000:299d  ........
        DB  0C6h, 0C7h, 0C8h, 0C8h, 0C9h, 0C9h, 0CAh, 0CBh; 1000:29a5  ........
        DB  0CBh, 0CCh, 0CDh, 0CDh, 0CEh, 0CEh, 0CFh, 0D0h; 1000:29ad  ........
        DB  0D0h, 0D1h, 0D2h, 0D2h, 0D3h, 0D3h, 0D4h, 0D5h; 1000:29b5  ........
        DB  0D5h, 0D6h, 0D6h, 0D7h, 0D8h, 0D8h, 0D9h, 0D9h; 1000:29bd  ........
        DB  0DAh, 0DBh, 0DBh, 0DCh, 0DCh, 0DDh, 0DDh, 0DEh; 1000:29c5  ........
        DB  0DFh, 0DFh, 0E0h, 0E0h, 0E1h, 0E1h, 0E2h, 0E3h; 1000:29cd  ........
        DB  0E3h, 0E4h, 0E4h, 0E5h, 0E5h, 0E6h, 0E6h, 0E7h; 1000:29d5  ........
        DB  0E8h, 0E8h, 0E9h, 0E9h, 0EAh, 0EAh, 0EBh, 0EBh; 1000:29dd  ........
        DB  0ECh, 0EDh, 0EDh, 0EEh, 0EEh, 0EFh, 0EFh, 0F0h; 1000:29e5  ........
        DB  0F0h, 0F1h, 0F1h, 0F2h, 0F2h, 0F3h, 0F3h, 0F4h; 1000:29ed  ........
        DB  0F4h, 0F5h, 0F6h, 0F6h, 0F7h, 0F7h, 0F8h, 0F8h; 1000:29f5  ........
        DB  0F9h, 0F9h, 0FAh, 0FAh, 0FBh, 0FBh, 0FCh, 0FCh; 1000:29fd  ........
        DB  0FDh, 0FDh, 0FEh, 0FEh, 0FFh, 0FFh, 0FFh    ; 1000:2a05  .......


; ------------------------------------------------------------
; 1000:2a0c
; AL & 3 is the ship on current_side. SI comes back as that ship.
; AND AL, 80h sets ZF when ship_flags bit 7 is clear.
; CX stays put for the seek command's LOOP.
FUN_1000_2a0c:
        PUSH CX
        PUSH AX
        CALL _ship_ptr_from_al
        POP CX
        POP CX
        MOV SI, AX
        MOV AL, BYTE PTR [SI]
        AND AL, 80h
        RET

; ------------------------------------------------------------
; 1000:2a26
; SI and DI are position records. Different levels
; return AX 0FFFFh and leave CX, BX, and the scratch
; words at DS:A283 through DS:A289. The same plane
; stores the short deltas and their absolute values.
; CH is the heading. CL is the shift. AX is the
; distance. BX is the absolute X word. The flags,
; DX, and ES are dead. SI and DI stay.
FUN_1000_2a26:
        PUSH BX
        PUSH CX
        MOV AX, SP
        PUSH AX
        PUSH DI
        PUSH SI
        CALL _range_heading
        ADD SP, 6
        POP CX
        POP BX
        DB  3Dh, 0FFh, 0FFh
        JZ SHORT LAB_1000_2a26_done
        MOV BX, WORD PTR DS:[0A287h]
LAB_1000_2a26_done:
        RET

; ------------------------------------------------------------
; 1000:2b5b
FUN_1000_2b5b:
        CALL FUN_1000_2c1e                              ; 1000:2b5b
        CALL FUN_1000_2ef3                              ; 1000:2b5e
        CALL FUN_1000_2e02                              ; 1000:2b61
        CALL FUN_1000_2f65                              ; 1000:2b64
        CALL FUN_1000_31f0                              ; 1000:2b67
        CALL FUN_1000_30ec                              ; 1000:2b6a
        CALL FUN_1000_2ba7                              ; 1000:2b6d
        CALL FUN_1000_36b5                              ; 1000:2b70
        RET                                             ; 1000:2b73

; ------------------------------------------------------------
; 1000:2b74
; play_game reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_2b74:
        cdecl_gate _clear_frame_scratch

; ------------------------------------------------------------
; 1000:2ba7
; SI walks the four bases. DI walks the 16
; ships. Flag bit 7, a different team, a
; nonzero shot, and a live base call hit_base
; with the shot measured at shift 1.
; FUN_1000_2b5b reads nothing back.
; cdecl_gate is CALL / RET.
FUN_1000_2ba7:
        cdecl_gate _walk_base_shots

; ------------------------------------------------------------
; 1000:2c1e
; FUN_1000_2b5b reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_2c1e:
        cdecl_gate _approach_bases

; ------------------------------------------------------------
; 1000:2e02
; SI walks the 16 ships. A zero shot skips the ship.
; FUN_1000_2b5b reads nothing back.
; cdecl_gate is CALL / RET.
FUN_1000_2e02:
        cdecl_gate _walk_shots

; ------------------------------------------------------------
; 1000:2ef3
; SI walks one side. DI walks each later ship.
; A zero flag is still compared. FUN_1000_2b5b
; reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_2ef3:
        cdecl_gate _cancel_shots_between_sides

; ------------------------------------------------------------
; 1000:2f65
; SI starts at the ships. DI starts one side later.
; A zero flag on DI skips that ship. Each live
; later ship meets the four ships of each earlier
; side. FUN_1000_2b5b reads nothing back.
; cdecl_gate is CALL / RET.
FUN_1000_2f65:
        cdecl_gate _meet_ships_between_sides

; ------------------------------------------------------------
; 1000:30ec
; DI walks the 16 ships. Flag bit 7 calls
; _sweep_mines. A clear bit skips that ship.
; FUN_1000_2b5b reads nothing back.
; cdecl_gate is CALL / RET.
FUN_1000_30ec:
        cdecl_gate _sweep_ship_mines

; ------------------------------------------------------------
; 1000:31f0
FUN_1000_31f0:
        MOV CX, 4h                                      ; 1000:31f0
        MOV DI, ships                                   ; 1000:31f3
        MOV BP, 9014h                                   ; 1000:31f6
        MOV BYTE PTR DS:[team_tag], 80h                 ; 1000:31f9
        MOV BYTE PTR DS:[current_side], 0               ; 1000:31fe
; 1000:3203
LAB_1000_3203:
        PUSH CX                                         ; 1000:3203
        MOV CX, 4h                                      ; 1000:3204
; 1000:3207
LAB_1000_3207:
        TEST BYTE PTR [DI], 80h                         ; 1000:3207
        JZ SHORT LAB_1000_3211                          ; 1000:320a
        PUSH CX                                         ; 1000:320c
        CALL FUN_1000_3247                              ; 1000:320d
        POP CX                                          ; 1000:3210
; 1000:3211
LAB_1000_3211:
        ADD DI, 3Bh                                     ; 1000:3211
        LOOP LAB_1000_3207                              ; 1000:3214
        POP CX                                          ; 1000:3216
        ADD BP, 0Eh                                     ; 1000:3217
        SHR BYTE PTR DS:[team_tag], 1h                  ; 1000:321a
        INC BYTE PTR DS:[current_side]                  ; 1000:321e
        LOOP LAB_1000_3203                              ; 1000:3222
        RET                                             ; 1000:3224

; ------------------------------------------------------------
; 1000:3225
FUN_1000_3225:
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:3225

; ------------------------------------------------------------
; 1000:3228
; AL is the level. DI comes back as that level's planet array.
; CX comes back as objects_per_level. AH comes back unchanged.
FUN_1000_3228:
        PUSH AX
        CALL _planet_array_for_level
        MOV DI, AX
        POP AX
        MOV CL, BYTE PTR DS:[objects_per_level]
        XOR CH, CH
        RET

; ------------------------------------------------------------
; 1000:3247
FUN_1000_3247:
; XCHG SI, DI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0F7h                                   ; 1000:3247
        CALL FUN_1000_3225                              ; 1000:3249
; XCHG SI, DI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0F7h                                   ; 1000:324c
        SHR CX, 1h                                      ; 1000:324e
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:3250
        JNZ SHORT LAB_1000_325a                         ; 1000:3255
        ADD SI, 0Bh                                     ; 1000:3257
; 1000:325a
LAB_1000_325a:
        PUSH CX                                         ; 1000:325a
        MOV CL, 4h                                      ; 1000:325b
        CALL FUN_1000_23c4                              ; 1000:325d
        PUSH AX                                         ; 1000:3260
        CMP AX, WORD PTR 190h                           ; 1000:3261
        JA SHORT LAB_1000_32ca                          ; 1000:3264
        MOV BL, BYTE PTR DS:[team_tag]                  ; 1000:3266
        OR BYTE PTR [SI], BL                            ; 1000:326a
        CMP AX, WORD PTR 0FAh                           ; 1000:326c
        JA SHORT LAB_1000_32ca                          ; 1000:326f
        MOV BL, BYTE PTR [SI]                           ; 1000:3271
; AND BX, WORD PTR 0Fh  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0E3h, 0Fh, 00h                         ; 1000:3273
        JZ SHORT LAB_1000_32c3                          ; 1000:3277
        CMP BL, 0Eh                                     ; 1000:3279
        JZ SHORT LAB_1000_3283                          ; 1000:327c
        CMP BL, 0Dh                                     ; 1000:327e
        JA SHORT LAB_1000_32c3                          ; 1000:3281
; 1000:3283
LAB_1000_3283:
; CMP AX, WORD PTR 46h  (opcode 3D, which TASM SMART encodes as 83)
        DB  3Dh, 46h, 00h                               ; 1000:3283
        JA SHORT LAB_1000_32ca                          ; 1000:3286
        MOV AL, BYTE PTR [DI + 11h]                     ; 1000:3288
        AND AL, 1Fh                                     ; 1000:328b
        CMP AL, 1h                                      ; 1000:328d
        JZ SHORT LAB_1000_32ca                          ; 1000:328f
; XCHG SI, DI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0F7h                                   ; 1000:3291
        CALL FUN_1000_3f57                              ; 1000:3293
; XCHG SI, DI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0F7h                                   ; 1000:3296
        JNZ SHORT LAB_1000_32ca                         ; 1000:3298
        CMP BYTE PTR [DI + 29h], 3h                     ; 1000:329a
        JNZ SHORT LAB_1000_32c3                         ; 1000:329e
        MOV AL, BYTE PTR [SI]                           ; 1000:32a0
        AND AL, 0Fh                                     ; 1000:32a2
        CMP AL, 0Ah                                     ; 1000:32a4
        JC SHORT LAB_1000_32b9                          ; 1000:32a6
        CMP AL, 0Dh                                     ; 1000:32a8
        JBE SHORT LAB_1000_32c3                         ; 1000:32aa
        CMP AL, 0Eh                                     ; 1000:32ac
        JNZ SHORT LAB_1000_32b9                         ; 1000:32ae
        MOV AL, BYTE PTR DS:[BP + 5h]                   ; 1000:32b0
        CMP AL, BYTE PTR [SI + 5h]                      ; 1000:32b4
        JNZ SHORT LAB_1000_32c3                         ; 1000:32b7
; 1000:32b9
LAB_1000_32b9:
        MOV BYTE PTR [DI + 29h], 0                      ; 1000:32b9
        MOV AL, BYTE PTR [DI + 18h]                     ; 1000:32bd
        MOV BYTE PTR [SI + 0Ah], AL                     ; 1000:32c0
; 1000:32c3
LAB_1000_32c3:
        ADD BX, BX                                      ; 1000:32c3
        CALL WORD PTR CS:[BX + (OFFSET contact_handlers)]                   ; 1000:32c5
; 1000:32ca
LAB_1000_32ca:
; XCHG SI, DI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0F7h                                   ; 1000:32ca
        CALL FUN_1000_3f57                              ; 1000:32cc
; XCHG SI, DI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0F7h                                   ; 1000:32cf
        POP AX                                          ; 1000:32d1
        JNZ SHORT LAB_1000_32d7                         ; 1000:32d2
        CALL FUN_1000_32e5                              ; 1000:32d4
; 1000:32d7
LAB_1000_32d7:
        ADD SI, 0Bh                                     ; 1000:32d7
        ADD SI, 0Bh                                     ; 1000:32da
        POP CX                                          ; 1000:32dd
        DEC CX                                          ; 1000:32de
        JZ SHORT LAB_1000_32e4                          ; 1000:32df
        JMP NEAR PTR LAB_1000_325a                      ; 1000:32e1
; 1000:32e4
LAB_1000_32e4:
        RET                                             ; 1000:32e4

; ------------------------------------------------------------
; 1000:32e5
; SI is the planet and DI is the ship.
; AX is the distance. Above 0xFA0 returns.
; A zero team_tag AND planet_type ORs 0x10
; into ship_byte_28 and returns. Above 0xBB8
; returns. Otherwise the low nibble selects
; the contact flag and that byte is ORed in.
; CX is on the stack. BX, AX, and the flags
; are dead. SI and DI stay.
FUN_1000_32e5:
        PUSH AX
        PUSH DI
        PUSH SI
        CALL _mark_planet_contact
        POP CX
        POP CX
        POP CX
        RET
; 1000:330b
contact_flags:
        DB  00h, 04h, 01h, 08h, 80h, 02h, 40h, 20h      ; 1000:330b  ......@ 
        DB  00h, 00h, 00h, 00h, 00h, 00h, 00h, 00h      ; 1000:3313  ........
contact_handlers:
        DW  OFFSET LAB_1000_333c
        DW  OFFSET LAB_1000_3352
        DW  OFFSET LAB_1000_3387
        DW  OFFSET LAB_1000_33f4
        DW  OFFSET LAB_1000_344a
        DW  OFFSET LAB_1000_341c
        DW  OFFSET LAB_1000_347b
        DW  OFFSET LAB_1000_3583
        DW  OFFSET LAB_1000_333b
        DW  OFFSET LAB_1000_333b
        DW  OFFSET LAB_1000_35d4
        DW  OFFSET LAB_1000_35d8
        DW  OFFSET LAB_1000_35dc
        DW  OFFSET LAB_1000_35e0
        DW  OFFSET LAB_1000_35fd
        DW  OFFSET LAB_1000_3685
LAB_1000_333b:
        DB  0C3h                                    ; 1000:333b
LAB_1000_333c:
        DB  3Dh, 64h, 00h, 77h, 0FAh, 86h, 0E0h                                    ; 1000:333c
        DB  0B0h, 8Ch, 2Ah, 0C4h, 32h, 0E4h, 0D1h, 0E0h ; 1000:3343  ..*.2...
        DB  05h, 32h, 00h, 0E8h, 2Ah, 0F0h, 0C3h                                    ; 1000:334b
LAB_1000_3352:
        DB  8Ah                                    ; 1000:3352
        DB  45h, 0Bh, 24h, 0Fh, 3Ch, 02h, 73h, 2Bh      ; 1000:3353  E.$.<.s+
        DB  0F6h, 45h, 11h, 10h, 75h, 25h, 80h, 45h     ; 1000:335b  .E..u%.E
        DB  0Fh, 14h, 80h, 7Dh, 0Fh, 63h, 72h, 06h      ; 1000:3363  ...}.cr.
        DB  0C6h, 45h, 0Fh, 63h, 0EBh, 09h, 0FEh, 44h   ; 1000:336b  .E.c...D
        DB  09h, 80h, 7Ch, 09h, 0Ah, 72h, 0Ch, 0C6h     ; 1000:3373  ..|..r..
        DB  44h, 09h, 00h, 0C6h, 44h, 06h, 14h, 0C6h    ; 1000:337b  D...D...
        DB  45h, 11h, 80h, 0C3h                                    ; 1000:3383
LAB_1000_3387:
        DB  8Ah, 45h, 0Bh, 24h                                    ; 1000:3387
        DB  0Fh, 3Ch, 04h, 73h, 63h, 0F6h, 45h, 11h     ; 1000:338b  .<.sc.E.
        DB  10h, 75h, 5Dh, 83h, 7Dh, 32h, 00h, 74h      ; 1000:3393  .u].}2.t
        DB  05h, 81h, 45h, 08h, 0EEh, 02h, 81h, 45h     ; 1000:339b  ..E....E
        DB  08h, 0E8h, 03h, 80h, 7Dh, 0Eh, 03h, 72h     ; 1000:33a3  ....}..r
        DB  04h, 80h, 6Dh, 0Eh, 03h, 81h, 7Dh, 08h      ; 1000:33ab  ..m...}.
        DB  30h, 75h, 72h, 1Dh, 81h, 6Dh, 08h, 0C8h     ; 1000:33b3  0ur..m..
        DB  00h, 81h, 7Dh, 08h, 0C8h, 0AFh, 72h, 11h    ; 1000:33bb  ..}...r.
        DB  81h, 6Dh, 08h, 8Ah, 02h, 81h, 7Dh, 08h      ; 1000:33c3  .m....}.
        DB  50h, 0C3h, 72h, 05h, 0C7h, 45h, 08h, 50h    ; 1000:33cb  P.r..E.P
        DB  0C3h, 0FEh, 44h, 09h, 80h, 7Ch, 09h, 14h    ; 1000:33d3  ..D..|..
        DB  72h, 16h, 80h, 4Dh, 11h, 80h, 0C6h, 44h     ; 1000:33db  r..M...D
        DB  09h, 00h, 0E8h, 92h, 0Fh, 24h, 07h, 0FEh    ; 1000:33e3  .....$..
        DB  0C0h, 88h, 44h, 09h, 0C6h, 44h, 06h, 1Eh    ; 1000:33eb  ..D..D..
        DB  0C3h                                    ; 1000:33f3
LAB_1000_33f4:
        DB  8Ah, 45h, 0Bh, 24h, 0Fh, 3Ch, 04h                                    ; 1000:33f4
        DB  73h, 1Eh, 0C6h, 45h, 11h, 80h, 0C6h, 44h    ; 1000:33fb  s..E...D
        DB  06h, 21h, 57h, 80h, 7Dh, 2Ah, 08h, 73h      ; 1000:3403  .!W.}*.s
        DB  07h, 0C6h, 45h, 2Ah, 08h, 0EBh, 08h, 90h    ; 1000:340b  ..E*....
        DB  8Bh, 7Dh, 32h, 23h, 0FFh, 75h, 0ECh, 5Fh    ; 1000:3413  .}2#.u._
        DB  0C3h                                    ; 1000:341b
LAB_1000_341c:
        DB  8Ah, 45h, 0Bh, 24h, 0Fh, 3Ch, 03h                                    ; 1000:341c
        DB  73h, 24h, 0F6h, 45h, 11h, 10h, 75h, 1Eh     ; 1000:3423  s$.E..u.
        DB  80h, 7Dh, 07h, 0Ah, 73h, 0Ch, 0FEh, 45h     ; 1000:342b  .}..s..E
        DB  07h, 0FEh, 44h, 09h, 80h, 7Ch, 09h, 0Fh     ; 1000:3433  ..D..|..
        DB  72h, 0Ch, 0C6h, 45h, 11h, 80h, 0C6h, 44h    ; 1000:343b  r..E...D
        DB  09h, 00h, 0C6h, 44h, 06h, 1Eh, 0C3h                                    ; 1000:3443
LAB_1000_344a:
        DB  8Ah                                    ; 1000:344a
        DB  45h, 11h, 24h, 1Bh, 75h, 29h, 0F6h, 45h     ; 1000:344b  E.$.u).E
        DB  11h, 10h, 75h, 23h, 57h, 0C6h, 44h, 06h     ; 1000:3453  ..u#W.D.
        DB  0Fh, 87h, 0F5h, 8Bh, 44h, 01h, 89h, 45h     ; 1000:345b  ....D..E
        DB  01h, 8Bh, 44h, 03h, 89h, 45h, 03h, 8Ah      ; 1000:3463  ..D..E..
        DB  44h, 05h, 88h, 45h, 05h, 87h, 0EEh, 8Bh     ; 1000:346b  D..E....
        DB  7Dh, 32h, 23h, 0FFh, 75h, 0E3h, 5Fh, 0C3h   ; 1000:3473  }2#.u._.
LAB_1000_347b:
        DB  8Ah, 45h, 0Bh, 24h, 0Fh, 3Ch, 03h, 73h      ; 1000:347b  .E.$.<.s
        DB  11h, 0F6h, 45h, 11h, 10h, 75h, 0Bh, 8Ah     ; 1000:3483  ..E..u..
        DB  45h, 11h, 24h, 1Fh, 74h, 05h, 3Ch, 0Ah      ; 1000:348b  E.$.t.<.
        DB  74h, 01h, 0C3h, 0E8h, 0E1h, 0Eh, 24h, 0Fh   ; 1000:3493  t.....$.
        DB  75h, 03h, 0E9h, 0C4h, 00h, 3Ch, 05h, 72h    ; 1000:349b  u....<.r
        DB  65h, 3Ch, 08h, 73h, 03h, 0E9h, 0A1h, 00h    ; 1000:34a3  e<.s....
        DB  3Ch, 09h, 73h, 02h, 0EBh, 99h, 3Ch, 0Ah     ; 1000:34ab  <.s...<.
        DB  73h, 03h, 0E9h, 0A0h, 00h, 3Ch, 0Eh, 72h    ; 1000:34b3  s....<.r
        DB  14h, 80h, 7Dh, 2Ah, 02h, 0B0h, 00h, 77h     ; 1000:34bb  ..}*...w
        DB  02h, 0B0h, 0Ah, 88h, 45h, 2Ah, 0C6h, 45h    ; 1000:34c3  ....E*.E
        DB  22h, 00h, 0EBh, 31h, 90h, 0E8h, 0A7h, 0Eh   ; 1000:34cb  "..1....
        DB  25h, 0FFh, 3Fh, 8Bh, 0D0h, 0E8h, 9Fh, 0Eh   ; 1000:34d3  %.?.....
        DB  25h, 0FFh, 3Fh, 8Bh, 0D8h, 57h, 89h, 55h    ; 1000:34db  %.?..W.U
        DB  01h, 89h, 5Dh, 03h, 0E8h, 90h, 0Eh, 24h     ; 1000:34e3  ..]....$
        DB  07h, 75h, 0Ah, 0F6h, 45h, 29h, 01h, 75h     ; 1000:34eb  .u..E).u
        DB  04h, 0C6h, 45h, 29h, 01h, 8Bh, 7Dh, 32h     ; 1000:34f3  ..E)..}2
        DB  23h, 0FFh, 75h, 0E2h, 5Fh, 0C6h, 44h, 06h   ; 1000:34fb  #.u._.D.
        DB  19h, 0C6h, 45h, 11h, 80h, 0C3h, 0C6h, 44h   ; 1000:3503  ..E....D
        DB  0Eh, 00h, 81h, 45h, 08h, 10h, 27h, 81h      ; 1000:350b  ...E..'.
        DB  7Dh, 08h, 50h, 0C3h, 72h, 07h, 0C7h, 45h    ; 1000:3513  }.P.r..E
        DB  08h, 50h, 0C3h, 0EBh, 0E0h, 81h, 7Dh, 08h   ; 1000:351b  .P....}.
        DB  0E0h, 2Eh, 77h, 0D9h, 0F7h, 45h, 08h, 10h   ; 1000:3523  ..w..E..
        DB  00h, 74h, 0D2h, 0C7h, 45h, 08h, 0B8h, 88h   ; 1000:352b  .t..E...
        DB  0C6h, 45h, 0Fh, 63h, 0C6h, 45h, 07h, 0Fh    ; 1000:3533  .E.c.E..
        DB  0C6h, 45h, 2Ah, 08h, 0C6h, 45h, 29h, 01h    ; 1000:353b  .E*..E).
        DB  0C6h, 45h, 0Eh, 00h, 0E8h, 57h, 02h, 0EBh   ; 1000:3543  .E...W..
        DB  0B4h, 80h, 7Dh, 07h, 0Ah, 77h, 0B7h, 0C6h   ; 1000:354b  ..}..w..
        DB  45h, 07h, 14h, 0EBh, 0A8h, 80h, 7Dh, 0Fh    ; 1000:3553  E.....}.
        DB  5Ah, 77h, 0ABh, 0C6h, 45h, 0Fh, 63h, 0EBh   ; 1000:355b  Zw..E.c.
        DB  9Ch, 3Eh, 80h, 7Eh, 0Dh, 04h, 75h, 9Eh      ; 1000:3563  .>.~..u.
        DB  87h, 0F5h, 0FEh, 44h, 0Ah, 0A0h, 6Fh, 0A2h  ; 1000:356b  ...D..o.
        DB  3Ah, 44h, 0Bh, 87h, 0EEh, 75h, 06h, 0C7h    ; 1000:3573  :D...u..
        DB  06h, 62h, 0A2h, 0F8h, 00h, 0E9h, 7Dh, 0FFh  ; 1000:357b  .b....}.
LAB_1000_3583:
        DB  8Ah, 45h, 0Bh, 24h, 0Fh, 3Ch, 03h, 73h      ; 1000:3583  .E.$.<.s
        DB  47h, 0F6h, 45h, 11h, 10h, 75h, 41h, 81h     ; 1000:358b  G.E..uA.
        DB  7Dh, 08h, 0D0h, 07h, 77h, 3Ah, 0C6h, 45h    ; 1000:3593  }...w:.E
        DB  0Fh, 63h, 0C7h, 45h, 08h, 30h, 75h, 0C6h    ; 1000:359b  .c.E.0u.
        DB  45h, 07h, 0Ah, 0C6h, 45h, 2Ah, 09h, 0C6h    ; 1000:35a3  E...E*..
        DB  45h, 11h, 80h, 0C6h, 44h, 06h, 3Ch, 0C6h    ; 1000:35ab  E...D.<.
        DB  45h, 0Eh, 00h, 0E8h, 0E8h, 01h, 0E8h, 0BEh  ; 1000:35b3  E.......
        DB  0Dh, 24h, 03h, 75h, 13h, 57h, 55h, 0E8h     ; 1000:35bb  .$.u.WU.
        DB  35h, 0Ch, 5Dh, 5Fh, 0C6h, 44h, 0Ah, 0FFh    ; 1000:35c3  5.]_.D..
        DB  0C6h, 44h, 06h, 0Ah, 0C6h, 44h, 08h, 00h    ; 1000:35cb  .D...D..
        DB  0C3h                                    ; 1000:35d3
LAB_1000_35d4:
        DB  0B4h, 00h, 0EBh, 0Ah                                    ; 1000:35d4
LAB_1000_35d8:
        DB  0B4h, 01h, 0EBh                                    ; 1000:35d8
        DB  06h                                    ; 1000:35db
LAB_1000_35dc:
        DB  0B4h, 02h, 0EBh, 02h                                    ; 1000:35dc
LAB_1000_35e0:
        DB  0B4h, 03h, 0F6h                                    ; 1000:35e0
        DB  45h, 11h, 10h, 75h, 14h, 0C6h, 45h, 11h     ; 1000:35e3  E..u..E.
        DB  80h, 0C6h, 44h, 06h, 05h, 57h, 88h, 65h     ; 1000:35eb  ..D..W.e
        DB  05h, 8Bh, 7Dh, 32h, 23h, 0FFh, 75h, 0F6h    ; 1000:35f3  ..}2#.u.
        DB  5Fh, 0C3h                                    ; 1000:35fb
LAB_1000_35fd:
        DB  8Ah, 45h, 0Bh, 24h, 0Fh, 3Ch                                    ; 1000:35fd
        DB  02h, 73h, 7Eh, 0F6h, 45h, 11h, 10h, 75h     ; 1000:3603  .s~.E..u
        DB  78h, 81h, 7Dh, 08h, 10h, 27h, 77h, 17h      ; 1000:360b  x.}..'w.
        DB  80h, 7Ch, 09h, 00h, 74h, 6Bh, 81h, 7Dh      ; 1000:3613  .|..tk.}
        DB  08h, 0C8h, 0AFh, 77h, 25h, 81h, 45h, 08h    ; 1000:361b  ...w%.E.
        DB  0E8h, 03h, 0FEh, 4Ch, 09h, 0EBh, 1Bh, 0F6h  ; 1000:3623  ...L....
        DB  45h, 22h, 01h, 75h, 0E3h, 81h, 7Dh, 08h     ; 1000:362b  E".u..}.
        DB  0E0h, 2Eh, 72h, 0Eh, 80h, 7Ch, 09h, 0FAh    ; 1000:3633  ..r..|..
        DB  73h, 08h, 81h, 6Dh, 08h, 0E8h, 03h, 0FEh    ; 1000:363b  s..m....
        DB  44h, 09h, 3Eh, 80h, 7Eh, 0Dh, 00h, 75h      ; 1000:3643  D.>.~..u
        DB  38h, 80h, 7Ch, 09h, 7Dh, 72h, 32h, 3Eh      ; 1000:364b  8.|.}r2>
        DB  8Bh, 46h, 01h, 87h, 44h, 01h, 3Eh, 89h      ; 1000:3653  .F..D.>.
        DB  46h, 01h, 3Eh, 8Bh, 46h, 03h, 87h, 44h      ; 1000:365b  F.>.F..D
        DB  03h, 3Eh, 89h, 46h, 03h, 8Ah, 44h, 09h      ; 1000:3663  .>.F..D.
        DB  0B4h, 64h, 0F6h, 0E4h, 3Eh, 89h, 46h, 08h   ; 1000:366b  .d..>.F.
        DB  3Eh, 0C6h, 46h, 0Dh, 04h, 8Ah, 44h, 09h     ; 1000:3673  >.F...D.
        DB  0D0h, 0E8h, 3Eh, 88h, 46h, 07h, 80h, 0Ch    ; 1000:367b  ..>.F...
        DB  0Fh, 0C3h                                    ; 1000:3683
LAB_1000_3685:
        DB  50h, 86h, 0E0h, 0B0h, 0FAh, 2Ah                                    ; 1000:3685
        DB  0C4h, 32h, 0E4h, 0D1h, 0E0h, 05h, 32h, 00h  ; 1000:368b  .2....2.
        DB  0E8h, 0E5h, 0ECh, 58h, 3Dh, 50h, 00h, 77h   ; 1000:3693  ...X=P.w
        DB  18h, 57h, 8Bh, 44h, 01h, 33h, 44h, 03h      ; 1000:369b  .W.D.3D.
        DB  89h, 45h, 03h, 35h, 42h, 13h, 89h, 45h      ; 1000:36a3  .E.5B..E
        DB  01h, 8Bh, 7Dh, 32h, 23h, 0FFh, 75h, 0EAh    ; 1000:36ab  ..}2#.u.
        DB  5Fh, 0C3h                                   ; 1000:36b3  _.


; ------------------------------------------------------------
; 1000:36b5
; FUN_1000_2b5b reads nothing back. cdecl_gate is CALL / RET.
FUN_1000_36b5:
        cdecl_gate _tend_extra_records

; ------------------------------------------------------------
; 1000:37ac
; Nothing in the callers is live. instructions_entry pushes CX
; around this call. cdecl_gate is CALL / RET.
FUN_1000_37ac:
        cdecl_gate _move_ships_and_shots

; ------------------------------------------------------------
; 1000:382a
; DI is the position record. AL is the heading and AH is the speed.
; cdecl_gate passes DI, then AX. DI stays.
FUN_1000_382a:
        cdecl_gate _step_position, DI, , AX

; unsigned short cdecl turn_pair(unsigned char row, unsigned char column)
; Row is speed minus 1. Column is heading & 3. AL is the X step
; and AH is the Y step. The table stays in _TEXT.
PUBLIC _turn_pair
_turn_pair:
        PUSH BP
        MOV BP, SP
        MOV BL, BYTE PTR [BP + 4]
        XOR BH, BH
        ADD BX, BX
        ADD BX, BX
        ADD BX, BX
        ADD BX, OFFSET turn_pairs
        MOV AL, BYTE PTR [BP + 6]
        XOR AH, AH
        ADD AX, AX
        ADD BX, AX
        MOV AX, WORD PTR CS:[BX]
        POP BP
        RET

turn_pairs:
        DB  00h, 05h, 02h, 04h, 03h, 03h, 04h, 02h      ; 1000:387c  ........
        DB  00h, 09h, 03h, 08h, 06h, 06h, 08h, 03h      ; 1000:3884  ........
        DB  00h, 0Eh, 05h, 0Ch, 0Ah, 0Ah, 0Ch, 05h      ; 1000:388c  ........
        DB  00h, 12h, 07h, 11h, 0Dh, 0Dh, 11h, 07h      ; 1000:3894  ........
        DB  00h, 17h, 09h, 15h, 10h, 10h, 15h, 09h      ; 1000:389c  ........
        DB  00h, 1Bh, 0Ah, 19h, 13h, 13h, 19h, 0Ah      ; 1000:38a4  ........
        DB  00h, 20h, 0Ch, 1Dh, 16h, 16h, 1Dh, 0Ch      ; 1000:38ac  . ......
        DB  00h, 24h, 0Eh, 21h, 19h, 19h, 21h, 0Eh      ; 1000:38b4  .$.!..!.
        DB  00h, 29h, 0Fh, 25h, 1Dh, 1Dh, 25h, 0Fh      ; 1000:38bc  .).%..%.
        DB  00h, 2Dh, 11h, 2Ah, 20h, 20h, 2Ah, 11h      ; 1000:38c4  .-.*  *.
        DB  00h, 32h, 13h, 2Eh, 23h, 23h, 2Eh, 13h      ; 1000:38cc  .2..##..
        DB  00h, 36h, 15h, 32h, 26h, 26h, 32h, 15h      ; 1000:38d4  .6.2&&2.
        DB  00h, 3Bh, 16h, 36h, 29h, 29h, 36h, 16h      ; 1000:38dc  .;.6))6.
        DB  00h, 3Fh, 18h, 3Ah, 2Dh, 2Dh, 3Ah, 18h      ; 1000:38e4  .?.:--:.
        DB  00h, 44h, 1Ah, 3Eh, 30h, 30h, 3Eh, 1Ah      ; 1000:38ec  .D.>00>.
        DB  00h, 48h, 1Ch, 43h, 33h, 33h, 43h, 1Ch      ; 1000:38f4  .H.C33C.
        DB  00h, 4Dh, 1Dh, 47h, 36h, 36h, 47h, 1Dh      ; 1000:38fc  .M.G66G.
        DB  00h, 51h, 1Fh, 4Bh, 39h, 39h, 4Bh, 1Fh      ; 1000:3904  .Q.K99K.
        DB  00h, 56h, 21h, 4Fh, 3Ch, 3Ch, 4Fh, 21h      ; 1000:390c  .V!O<<O!
        DB  00h, 5Ah, 22h, 53h, 40h, 40h, 53h, 22h      ; 1000:3914  .Z"S@@S"
        DB  00h, 5Fh, 24h, 57h, 43h, 43h, 57h, 24h      ; 1000:391c  ._$WCCW$
        DB  00h, 63h, 26h, 5Bh, 46h, 46h, 5Bh, 26h      ; 1000:3924  .c&[FF[&
        DB  00h, 68h, 28h, 60h, 49h, 49h, 60h, 28h      ; 1000:392c  .h(`II`(
        DB  00h, 6Ch, 29h, 64h, 4Ch, 4Ch, 64h, 29h      ; 1000:3934  .l)dLLd)
        DB  00h, 70h, 2Bh, 68h, 50h, 50h, 68h, 2Bh      ; 1000:393c  .p+hPPh+
        DB  00h, 75h, 2Dh, 6Ch, 53h, 53h, 6Ch, 2Dh      ; 1000:3944  .u-lSSl-
        DB  00h, 79h, 2Eh, 70h, 56h, 56h, 70h, 2Eh      ; 1000:394c  .y.pVVp.
        DB  00h, 7Eh, 30h, 74h, 59h, 59h, 74h, 30h      ; 1000:3954  .~0tYYt0
        DB  00h, 82h, 32h, 79h, 5Ch, 5Ch, 79h, 32h      ; 1000:395c  ..2y\\y2
        DB  00h, 87h, 34h, 7Dh, 5Fh, 5Fh, 7Dh, 34h      ; 1000:3964  ..4}__}4
        DB  00h, 8Ch, 36h, 82h, 62h, 62h, 82h, 36h      ; 1000:396c  ..6.bb.6


; ------------------------------------------------------------
; 1000:3974
; BX and CX reach every side. Sides 0 through 3 use
; AH 80h, 40h, 20h, and 10h. play_game reads nothing
; back. The pops land in CX, so CX comes back and BX
; is left as the C call left it.
FUN_1000_3974:
        cdecl_gate _steer_every_side, BX, , CX

; ------------------------------------------------------------
; 1000:3991
; AL is the side and is stored in current_side.
; AH is the team tag passed to _dispatch_seek.
; Slots 0 through 3 of that side are visited.
; A shot from 4 through 7Fh calls _steer_shot.
; Seek low 5 bits other than 0 call _dispatch_seek
; with that tag and the BX and CX this call was
; entered with. _steer_every_side calls this four
; times. No remaining asm caller. The gate still
; passes CX, BX, and AX and restores BX and CX.
; cdecl_gate takes two arguments.
FUN_1000_3991:
        PUSH CX
        PUSH BX
        PUSH AX
        CALL _steer_side_ships
        POP CX
        POP BX
        POP CX
        RET

; ------------------------------------------------------------
; 1000:39bf
; SI is the ship. AL is the seek kind and AH is the
; side mask. BX is the incoming probe for kind 0x0D.
; CX is the heading word kind 0x0D keeps on a
; different plane. The seek distance becomes 0xFFFF
; first. Kinds 1 through 0x0E steer toward a planet,
; a base, or a ship. Bit 0x10 with no earlier kind
; joins a ship on this side. No remaining asm
; caller. _steer_side_ships calls _dispatch_seek.
; The gate passes SI, AX, BX, and CX. cdecl_gate
; takes two arguments.
FUN_1000_39bf:
        PUSH CX
        PUSH BX
        PUSH AX
        PUSH SI
        CALL _dispatch_seek
        ADD SP, 8
        RET

; ------------------------------------------------------------
; 1000:3e2a
; SI is the ship. AX is the distance. Six energy
; thresholds, descending. Energy above a threshold
; returns AX. Otherwise AX below 0x12C returns, and
; AX at or above 0x12C loses 0x12C. CH is the heading
; nibble from FUN_1000_2a26. BX is the seek limit.
; The gate saves both. _dispatch_seek keeps CH
; for the heading and BX as the next limit.
FUN_1000_3e2a:
        PUSH CX
        PUSH BX
        PUSH AX
        PUSH SI
        CALL _discount_seek_distance
        ADD SP, 4
        POP BX
        POP CX
        RET

; ------------------------------------------------------------
; 1000:3e85
; SI is the ship. The low byte of the shot heading
; is saved, then each live base and each living ship
; of another team can replace it with a closer
; heading. Shot bits 0x44 quarter the best distance.
; At 0x190 or below the saved heading is stored.
; Otherwise the low nibble steps toward it.
; No remaining asm caller. _steer_side_ships calls
; _steer_shot. cdecl_gate passes SI.
FUN_1000_3e85:
        cdecl_gate _steer_shot, SI

; ------------------------------------------------------------
; 1000:3f57
; SI is the ship and DI is the planet.
; A nonzero lifetime returns ZF clear.
; Owner 0xFF returns ZF set. Otherwise ZF
; is set when the ship team matches.
; BX stays: FUN_1000_3247 indexes with it.
; SI and DI stay. Callers test ZF with JNZ.
FUN_1000_3f57:
        PUSH BX
        PUSH DI
        PUSH SI
        CALL _planet_team_flag
        POP CX
        POP CX
        POP BX
        TEST AX, AX
        RET

; ------------------------------------------------------------
; 1000:3f6a
; SI is the ship and DI is the other record.
; BX is the distance limit. A distance at or
; above BX returns that limit and leaves the
; ship. A closer distance is stored and becomes
; BX. At 0xC8 and below, warp is cleared and the
; impulse low nibble steps down from 5. The
; heading is stored when the distance is above
; 10. The gate passes SI, DI, and BX and moves
; AX back into BX. SI and DI stay. AX, CX, DX,
; ES, and the flags are dead. _dispatch_seek
; keeps the returned BX for the next planet.
FUN_1000_3f6a:
        PUSH BX
        PUSH DI
        PUSH SI
        CALL _paced_seek
        ADD SP, 6
        MOV BX, AX
        RET

; ------------------------------------------------------------
; 1000:3fc1
; SI is the ship. CH is the heading byte. Four byte
; adds shift it left by four and the high nibble
; falls off. That nibble replaces the high nibble
; of ship_heading. The low nibble stays. BX is the
; seek distance the callers still read. The gate
; passes SI and CX and restores BX and CX. SI and
; DI stay. AX, DX, ES, and the flags are dead.
FUN_1000_3fc1:
        PUSH BX
        PUSH CX
        PUSH SI
        CALL _store_desired_heading
        POP CX
        POP CX
        POP BX
        RET

; ------------------------------------------------------------
; 1000:3fd1
FUN_1000_3fd1:
        PUSH WORD PTR DS:[rng_seed]                     ; 1000:3fd1
        MOV DI, 89D0h                                   ; 1000:3fd5
        MOV CX, WORD PTR DS:[clear_length]              ; 1000:3fd8
        MOV AL, 0                                       ; 1000:3fdc
        REP STOSB                                       ; 1000:3fde
        POP WORD PTR DS:[rng_seed]                      ; 1000:3fe0
        MOV BYTE PTR DS:[current_side], 0               ; 1000:3fe4
        MOV BYTE PTR DS:[team_tag], 0                   ; 1000:3fe9
; 1000:3fee
LAB_1000_3fee:
        CALL pick_ptr                                   ; 1000:3fee
        ; ptr table -> 1000:3ff9  [ptr] 1000:a226 1000:a231 1000:a23c 1000:a247
; 1000:3ff1
        DB  26h, 0A2h, 31h, 0A2h, 3Ch, 0A2h, 47h, 0A2h  ; 1000:3ff1  &.1.<.G.

; 1000:3ff9
LAB_1000_3ff9:
        MOV AL, BYTE PTR [BX]                           ; 1000:3ff9
        PUSH AX                                         ; 1000:3ffb
        CALL pick_ptr                                   ; 1000:3ffc
        ; ptr table -> 1000:4007  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:3fff
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:3fff  ..".0.>.

; 1000:4007
LAB_1000_4007:
        MOV SI, BX                                      ; 1000:4007
        POP AX                                          ; 1000:4009
        AND AL, AL                                      ; 1000:400a
        JZ SHORT LAB_1000_4044                          ; 1000:400c
        CALL FUN_1000_427d                              ; 1000:400e
        INC BYTE PTR DS:[frame_count]                   ; 1000:4011
        MOV BP, 157Ch                                   ; 1000:4015
        MOV DX, 7D0h                                    ; 1000:4018
        CALL FUN_1000_4217                              ; 1000:401b
        JC SHORT LAB_1000_3fee                          ; 1000:401e
        CALL FUN_1000_23b3                              ; 1000:4020
        MOV WORD PTR [SI + 8h], 61A8h                   ; 1000:4023
        MOV BYTE PTR [SI + 7h], 0AFh                    ; 1000:4028
        CMP AL, 3h                                      ; 1000:402c
        JNC SHORT LAB_1000_4039                         ; 1000:402e
        MOV WORD PTR [SI + 8h], 4E20h                   ; 1000:4030
        MOV BYTE PTR [SI + 7h], 7Dh                     ; 1000:4035
; 1000:4039
LAB_1000_4039:
        MOV BYTE PTR [SI + 6h], 14h                     ; 1000:4039
        SHL AL, 1h                                      ; 1000:403d
        ADD AL, 4h                                      ; 1000:403f
        MOV BYTE PTR [SI + 0Ah], AL                     ; 1000:4041
; 1000:4044
LAB_1000_4044:
        MOV AL, DS:[team_tag]                           ; 1000:4044
        MOV BYTE PTR [SI + 0Ch], AL                     ; 1000:4047
        MOV AL, DS:[current_side]                       ; 1000:404a
        MOV BYTE PTR [SI + 0Bh], AL                     ; 1000:404d
        MOV BYTE PTR [SI + 0Dh], 4h                     ; 1000:4050
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:4054
        JZ SHORT LAB_1000_405e                          ; 1000:4059
        MOV BYTE PTR [SI + 5h], AL                      ; 1000:405b
; 1000:405e
LAB_1000_405e:
        CALL pick_ptr                                   ; 1000:405e
        ; ptr table -> 1000:4069  [ptr] 1000:904c 1000:90ec 1000:918c 1000:922c
; 1000:4061
        DB  4Ch, 90h, 0ECh, 90h, 8Ch, 91h, 2Ch, 92h     ; 1000:4061  L.....,.

; 1000:4069
LAB_1000_4069:
        MOV DI, BX                                      ; 1000:4069
        MOV CX, 14h                                     ; 1000:406b
        MOV AL, DS:[team_tag]                           ; 1000:406e
        MOV AH, BYTE PTR DS:[current_side]              ; 1000:4071
; 1000:4075
LAB_1000_4075:
        MOV BYTE PTR [DI], 0                            ; 1000:4075
        MOV BYTE PTR [DI + 6h], AH                      ; 1000:4078
        MOV BYTE PTR [DI + 7h], AL                      ; 1000:407b
        ADD DI, 8h                                      ; 1000:407e
        LOOP LAB_1000_4075                              ; 1000:4081
        INC BYTE PTR DS:[current_side]                  ; 1000:4083
        CMP BYTE PTR DS:[current_side], 4h              ; 1000:4087
        JNC SHORT LAB_1000_40ac                         ; 1000:408c
        CALL pick_ptr                                   ; 1000:408e
        ; ptr table -> 1000:4099  [ptr] 1000:a226 1000:a231 1000:a23c 1000:a247
; 1000:4091
        DB  26h, 0A2h, 31h, 0A2h, 3Ch, 0A2h, 47h, 0A2h  ; 1000:4091  &.1.<.G.

; 1000:4099
LAB_1000_4099:
        MOV AH, BYTE PTR DS:[current_side]              ; 1000:4099
        MOV AL, BYTE PTR [BX]                           ; 1000:409d
        CMP AL, 6Dh                                     ; 1000:409f
        JNZ SHORT LAB_1000_40a5                         ; 1000:40a1
        MOV AH, 20h                                     ; 1000:40a3
; 1000:40a5
LAB_1000_40a5:
        MOV BYTE PTR DS:[team_tag], AH                  ; 1000:40a5
        JMP NEAR PTR LAB_1000_3fee                      ; 1000:40a9
; 1000:40ac
LAB_1000_40ac:
        CMP BYTE PTR DS:[demo_flag], 1h                 ; 1000:40ac
        JNZ SHORT LAB_1000_40b4                         ; 1000:40b1
        RET                                             ; 1000:40b3
; 1000:40b4
LAB_1000_40b4:
        MOV AL, 0                                       ; 1000:40b4
; 1000:40b6
LAB_1000_40b6:
        PUSH AX                                         ; 1000:40b6
        CALL FUN_1000_3228                              ; 1000:40b7
        MOV SI, DI                                      ; 1000:40ba
        MOV CX, 0                                       ; 1000:40bc
; 1000:40bf
LAB_1000_40bf:
        POP AX                                          ; 1000:40bf
        PUSH AX                                         ; 1000:40c0
        MOV BYTE PTR [SI + 5h], AL                      ; 1000:40c1
        PUSH CX                                         ; 1000:40c4
; 1000:40c5
LAB_1000_40c5:
        CALL FUN_1000_41fa                              ; 1000:40c5
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:40c8
        JZ SHORT LAB_1000_40db                          ; 1000:40cd
        CMP AX, WORD PTR 0BB8h                          ; 1000:40cf
        JA SHORT LAB_1000_40db                          ; 1000:40d2
        POP CX                                          ; 1000:40d4
        PUSH CX                                         ; 1000:40d5
        CMP CX, 6h                                      ; 1000:40d6
        JC SHORT LAB_1000_40c5                          ; 1000:40d9
; 1000:40db
LAB_1000_40db:
        POP CX                                          ; 1000:40db
        PUSH CX                                         ; 1000:40dc
        MOV AL, 7h                                      ; 1000:40dd
        JCXZ LAB_1000_4108                              ; 1000:40df
        MOV AL, 0Eh                                     ; 1000:40e1
        CMP CX, 2h                                      ; 1000:40e3
        JBE SHORT LAB_1000_4108                         ; 1000:40e6
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:40e8
        JZ SHORT LAB_1000_40f4                          ; 1000:40ed
        CALL FUN_1000_42dd                              ; 1000:40ef
        JC SHORT LAB_1000_4108                          ; 1000:40f2
; 1000:40f4
LAB_1000_40f4:
        CALL FUN_1000_437a                              ; 1000:40f4
        AND AL, 1Fh                                     ; 1000:40f7
        CMP AL, 0Fh                                     ; 1000:40f9
        MOV DL, AL                                      ; 1000:40fb
        JZ SHORT LAB_1000_4108                          ; 1000:40fd
        MOV DL, 0                                       ; 1000:40ff
        AND AL, 3h                                      ; 1000:4101
        JZ SHORT LAB_1000_4108                          ; 1000:4103
        CALL FUN_1000_42ac                              ; 1000:4105
; 1000:4108
LAB_1000_4108:
        CALL FUN_1000_41f0                              ; 1000:4108
        MOV BYTE PTR [SI], AL                           ; 1000:410b
        MOV BYTE PTR [SI + 7h], 0                       ; 1000:410d
        MOV BYTE PTR [SI + 8h], 0                       ; 1000:4111
        MOV BYTE PTR [SI + 6h], 0                       ; 1000:4115
        MOV BYTE PTR [SI + 0Ah], 0FFh                   ; 1000:4119
        AND AL, 0Fh                                     ; 1000:411d
        JZ SHORT LAB_1000_4124                          ; 1000:411f
        JMP NEAR PTR LAB_1000_41ad                      ; 1000:4121
; 1000:4124
LAB_1000_4124:
        MOV DI, SI                                      ; 1000:4124
        CALL FUN_1000_437a                              ; 1000:4126
; AND AX, WORD PTR 3h  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 03h, 00h                               ; 1000:4129
        MOV DX, 0                                       ; 1000:412c
        JZ SHORT LAB_1000_4140                          ; 1000:412f
        MOV DL, 1h                                      ; 1000:4131
        DEC AL                                          ; 1000:4133
        JZ SHORT LAB_1000_4140                          ; 1000:4135
        MOV DL, 2h                                      ; 1000:4137
        DEC AL                                          ; 1000:4139
        JZ SHORT LAB_1000_4140                          ; 1000:413b
        MOV DX, 201h                                    ; 1000:413d
; 1000:4140
LAB_1000_4140:
        CALL FUN_1000_437a                              ; 1000:4140
        CMP AL, 0FAh                                    ; 1000:4143
        JA SHORT LAB_1000_4140                          ; 1000:4145
        CMP AL, 28h                                     ; 1000:4147
        JC SHORT LAB_1000_4140                          ; 1000:4149
        MOV BYTE PTR [SI + 6h], AL                      ; 1000:414b
; 1000:414e
LAB_1000_414e:
        POP CX                                          ; 1000:414e
        CMP DL, 0                                       ; 1000:414f
        JZ SHORT LAB_1000_41aa                          ; 1000:4152
        INC CX                                          ; 1000:4154
        CMP CL, BYTE PTR DS:[objects_per_level]         ; 1000:4155
        JZ SHORT LAB_1000_41bb                          ; 1000:4159
        PUSH CX                                         ; 1000:415b
        ADD DI, 0Bh                                     ; 1000:415c
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:415f
        MOV BYTE PTR [DI + 5h], AL                      ; 1000:4162
        MOV AX, WORD PTR [SI + 1h]                      ; 1000:4165
        MOV WORD PTR [DI + 1h], AX                      ; 1000:4168
        MOV AX, WORD PTR [SI + 3h]                      ; 1000:416b
        ADD AX, WORD PTR 0C8h                           ; 1000:416e
        CMP DL, 1h                                      ; 1000:4171
        JZ SHORT LAB_1000_4179                          ; 1000:4174
        ADD AX, WORD PTR 0C8h                           ; 1000:4176
; 1000:4179
LAB_1000_4179:
        MOV WORD PTR [DI + 3h], AX                      ; 1000:4179
        MOV BYTE PTR [DI + 6h], 0                       ; 1000:417c
        MOV BYTE PTR [DI + 7h], 0                       ; 1000:4180
        MOV BYTE PTR [DI + 8h], DL                      ; 1000:4184
        MOV BYTE PTR [DI + 0Ah], 0FFh                   ; 1000:4187
; 1000:418b
LAB_1000_418b:
        CALL FUN_1000_42ac                              ; 1000:418b
        CMP AL, 0Eh                                     ; 1000:418e
        JZ SHORT LAB_1000_418b                          ; 1000:4190
        CALL FUN_1000_41f0                              ; 1000:4192
        MOV BYTE PTR [DI], AL                           ; 1000:4195
        CALL FUN_1000_437a                              ; 1000:4197
; AND AX, WORD PTR 3Fh  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 3Fh, 00h                               ; 1000:419a
        MOV CX, AX                                      ; 1000:419d
; 1000:419f
LAB_1000_419f:
        CALL FUN_1000_43b1                              ; 1000:419f
        LOOP LAB_1000_419f                              ; 1000:41a2
        MOV DL, DH                                      ; 1000:41a4
        MOV DH, 0                                       ; 1000:41a6
        JMP SHORT LAB_1000_414e                         ; 1000:41a8
; 1000:41aa
LAB_1000_41aa:
        PUSH CX                                         ; 1000:41aa
        MOV SI, DI                                      ; 1000:41ab
; 1000:41ad
LAB_1000_41ad:
        POP CX                                          ; 1000:41ad
        ADD SI, 0Bh                                     ; 1000:41ae
        INC CX                                          ; 1000:41b1
        CMP CL, BYTE PTR DS:[objects_per_level]         ; 1000:41b2
        JZ SHORT LAB_1000_41bb                          ; 1000:41b6
        JMP NEAR PTR LAB_1000_40bf                      ; 1000:41b8
; 1000:41bb
LAB_1000_41bb:
        POP AX                                          ; 1000:41bb
        INC AL                                          ; 1000:41bc
        CMP AL, BYTE PTR DS:[galaxy_levels]             ; 1000:41be
        JNC SHORT LAB_1000_41c7                         ; 1000:41c2
        JMP NEAR PTR LAB_1000_40b6                      ; 1000:41c4
; 1000:41c7
LAB_1000_41c7:
        MOV SI, 8A8Ch                                   ; 1000:41c7
        MOV CL, BYTE PTR DS:[extra_record_count]        ; 1000:41ca
        XOR CH, CH                                      ; 1000:41ce
; 1000:41d0
LAB_1000_41d0:
        CALL FUN_1000_4312                              ; 1000:41d0
        ADD SI, 3Bh                                     ; 1000:41d3
        LOOP LAB_1000_41d0                              ; 1000:41d6
        MOV BX, side_flags                                   ; 1000:41d8
        MOV CX, 4h                                      ; 1000:41db
; 1000:41de
LAB_1000_41de:
        CALL FUN_1000_437a                              ; 1000:41de
        AND AL, 3h                                      ; 1000:41e1
        OR AL, 50h                                      ; 1000:41e3
        MOV BYTE PTR [BX], AL                           ; 1000:41e5
        INC BX                                          ; 1000:41e7
        LOOP LAB_1000_41de                              ; 1000:41e8
        MOV BYTE PTR DS:[frame_count], 0                ; 1000:41ea
        RET                                             ; 1000:41ef

; ------------------------------------------------------------
; 1000:41f0
FUN_1000_41f0:
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:41f0
        JZ SHORT LAB_1000_41f9                          ; 1000:41f5
        OR AL, 0F0h                                     ; 1000:41f7
; 1000:41f9
LAB_1000_41f9:
        RET                                             ; 1000:41f9

; ------------------------------------------------------------
; 1000:41fa
FUN_1000_41fa:
        CALL FUN_1000_429b                              ; 1000:41fa
        MOV WORD PTR [SI + 1h], AX                      ; 1000:41fd
        CALL FUN_1000_429b                              ; 1000:4200
        MOV WORD PTR [SI + 3h], AX                      ; 1000:4203
        CALL FUN_1000_425b                              ; 1000:4206
        JC SHORT FUN_1000_41fa                          ; 1000:4209
        MOV BP, 3E8h                                    ; 1000:420b
        MOV DX, 1770h                                   ; 1000:420e
        CALL FUN_1000_4217                              ; 1000:4211
        JC SHORT FUN_1000_41fa                          ; 1000:4214
        RET                                             ; 1000:4216

; ------------------------------------------------------------
; 1000:4217
; SI is the position. BP is the base radius. DX is the
; multi-plane limit. AX comes back as the last measured
; distance. CF set rejects. CX stays for the extra-record
; LOOP. BP stays as the caller passed it.
FUN_1000_4217:
        PUSH CX
        XOR BX, BX
        PUSH BX
        MOV BX, SP
        PUSH BX
        PUSH DX
        PUSH BP
        PUSH SI
        CALL _reject_near_base
        ADD SP, 8
        POP BX
        POP CX
        TEST BX, BX
        JZ SHORT clear_4217
        STC
        RET
clear_4217:
        CLC
        RET

; ------------------------------------------------------------
; 1000:425b
FUN_1000_425b:
        PUSH CX                                         ; 1000:425b
        CALL FUN_1000_3225                              ; 1000:425c
; 1000:425f
LAB_1000_425f:
        CMP WORD PTR [DI + 1h], 0                       ; 1000:425f
        JZ SHORT LAB_1000_4275                          ; 1000:4263
        CMP SI, DI                                      ; 1000:4265
        JZ SHORT LAB_1000_4275                          ; 1000:4267
        PUSH CX                                         ; 1000:4269
        MOV CL, 2h                                      ; 1000:426a
        CALL FUN_1000_23c4                              ; 1000:426c
        POP CX                                          ; 1000:426f
        CMP AX, WORD PTR 28Ah                           ; 1000:4270
        JC SHORT LAB_1000_427b                          ; 1000:4273
; 1000:4275
LAB_1000_4275:
        ADD DI, 0Bh                                     ; 1000:4275
        LOOP LAB_1000_425f                              ; 1000:4278
        CLC                                             ; 1000:427a
; 1000:427b
LAB_1000_427b:
        POP CX                                          ; 1000:427b
        RET                                             ; 1000:427c

; ------------------------------------------------------------
; 1000:427d
FUN_1000_427d:
        CALL FUN_1000_428a                              ; 1000:427d
        MOV WORD PTR [SI + 1h], AX                      ; 1000:4280
        CALL FUN_1000_428a                              ; 1000:4283
        MOV WORD PTR [SI + 3h], AX                      ; 1000:4286
        RET                                             ; 1000:4289

; ------------------------------------------------------------
; 1000:428a
FUN_1000_428a:
        CALL FUN_1000_437a                              ; 1000:428a
        AND AX, WORD PTR 3FFFh                          ; 1000:428d
        CMP AX, WORD PTR 5DCh                           ; 1000:4290
        JC SHORT FUN_1000_428a                          ; 1000:4293
        CMP AX, WORD PTR 3A24h                          ; 1000:4295
        JA SHORT FUN_1000_428a                          ; 1000:4298
        RET                                             ; 1000:429a

; ------------------------------------------------------------
; 1000:429b
FUN_1000_429b:
        CALL FUN_1000_437a                              ; 1000:429b
        AND AX, WORD PTR 3FFFh                          ; 1000:429e
        CMP AX, WORD PTR 1F4h                           ; 1000:42a1
        JC SHORT FUN_1000_429b                          ; 1000:42a4
        CMP AX, WORD PTR 3E0Ch                          ; 1000:42a6
        JA SHORT FUN_1000_429b                          ; 1000:42a9
        RET                                             ; 1000:42ab

; ------------------------------------------------------------
; 1000:42ac
FUN_1000_42ac:
        CALL FUN_1000_437a                              ; 1000:42ac
        PUSH BX                                         ; 1000:42af
; AND AX, WORD PTR 1Fh  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 1Fh, 00h                               ; 1000:42b0
        MOV BX, OFFSET curve_bytes                                   ; 1000:42b3
        ADD BX, AX                                      ; 1000:42b6
        MOV AL, BYTE PTR CS:[BX]                        ; 1000:42b8
        POP BX                                          ; 1000:42bb
        RET                                             ; 1000:42bc
; 1000:42bd
curve_bytes:
        DB  01h, 01h, 01h, 01h, 01h, 02h, 02h, 02h      ; 1000:42bd  ........
        DB  02h, 02h, 02h, 02h, 03h, 03h, 03h, 03h      ; 1000:42c5  ........
        DB  03h, 04h, 04h, 04h, 04h, 04h, 05h, 05h      ; 1000:42cd  ........
        DB  05h, 05h, 05h, 06h, 06h, 06h, 06h, 0Eh      ; 1000:42d5  ........


; ------------------------------------------------------------
; 1000:42dd
FUN_1000_42dd:
        SUB CX, 3h                                      ; 1000:42dd
        MOV BX, CX                                      ; 1000:42e0
        CMP BX, 6h                                      ; 1000:42e2
        JNC SHORT LAB_1000_4304                         ; 1000:42e5
; AND BX, WORD PTR 6h  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0E3h, 06h, 00h                         ; 1000:42e7
        SHL BX, 1h                                      ; 1000:42eb
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:42ed
; AND AX, WORD PTR 3h  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 03h, 00h                               ; 1000:42f0
        ADD BX, AX                                      ; 1000:42f3
        MOV AL, BYTE PTR CS:[BX + (OFFSET level_bytes)]                ; 1000:42f5
        CMP AL, BYTE PTR DS:[galaxy_levels]             ; 1000:42fa
        JNC SHORT LAB_1000_4304                         ; 1000:42fe
        ADD AL, 0Ah                                     ; 1000:4300
        STC                                             ; 1000:4302
        RET                                             ; 1000:4303
; 1000:4304
LAB_1000_4304:
        CLC                                             ; 1000:4304
        RET                                             ; 1000:4305
; 1000:4306
level_bytes:
        DB  01h, 00h, 00h, 00h, 02h, 02h, 01h, 01h      ; 1000:4306  ........
        DB  03h, 03h, 03h, 02h                          ; 1000:430e  ....


; ------------------------------------------------------------
; 1000:4312
; SI is one extra record. X and Y are redrawn while
; reject_near_base carries. CX stays for the extra-record
; LOOP. SI stays.
FUN_1000_4312:
        PUSH CX
        PUSH SI
        CALL _fill_extra_record
        POP CX
        POP CX
        RET

; ------------------------------------------------------------
; 1000:437a
; AX comes back as the new rng_seed. BX, CX, DX, and ES stay.
FUN_1000_437a:
        PUSH ES
        PUSH BX
        PUSH CX
        PUSH DX
        CALL _next_random
        POP DX
        POP CX
        POP BX
        POP ES
        RET

; ------------------------------------------------------------
; 1000:43b1
; DI is the planet. walk_planets calls this adapter.
; FUN_1000_3fd1 still calls the label. 8086 cannot address SP.
PUBLIC _step_orbit
_step_orbit:
        PUSH BP
        MOV BP, SP
        PUSH DI
        MOV DI, WORD PTR [BP + 4]
        CALL FUN_1000_43b1
        POP DI
        POP BP
        RET

FUN_1000_43b1:
        PUSH SI                                         ; 1000:43b1
        PUSH BX                                         ; 1000:43b2
        PUSH CX                                         ; 1000:43b3
        PUSH DX                                         ; 1000:43b4
        MOV AL, BYTE PTR [DI + 8h]                      ; 1000:43b5
        AND AL, AL                                      ; 1000:43b8
        JZ SHORT LAB_1000_43f4                          ; 1000:43ba
        MOV BX, OFFSET drift_lo                                   ; 1000:43bc
        MOV DL, 8h                                      ; 1000:43bf
        MOV CL, 1Fh                                     ; 1000:43c1
        DEC AL                                          ; 1000:43c3
        JZ SHORT LAB_1000_43ce                          ; 1000:43c5
        MOV BX, OFFSET drift_hi                                   ; 1000:43c7
        MOV DL, 10h                                     ; 1000:43ca
        MOV CL, 3Fh                                     ; 1000:43cc
; 1000:43ce
LAB_1000_43ce:
        MOV AL, BYTE PTR [DI + 7h]                      ; 1000:43ce
        INC BYTE PTR [DI + 7h]                          ; 1000:43d1
        MOV CH, AL                                      ; 1000:43d4
        AND AL, CL                                      ; 1000:43d6
        XOR AH, AH                                      ; 1000:43d8
        MOV SI, AX                                      ; 1000:43da
        MOV AL, BYTE PTR CS:[BX + SI]                   ; 1000:43dc
        CBW                                             ; 1000:43df
        ADD WORD PTR [DI + 1h], AX                      ; 1000:43e0
        MOV AL, CH                                      ; 1000:43e3
        ADD AL, DL                                      ; 1000:43e5
        AND AL, CL                                      ; 1000:43e7
        XOR AH, AH                                      ; 1000:43e9
        MOV SI, AX                                      ; 1000:43eb
        MOV AL, BYTE PTR CS:[BX + SI]                   ; 1000:43ed
        CBW                                             ; 1000:43f0
        ADD WORD PTR [DI + 3h], AX                      ; 1000:43f1
; 1000:43f4
LAB_1000_43f4:
        POP DX                                          ; 1000:43f4
        POP CX                                          ; 1000:43f5
        POP BX                                          ; 1000:43f6
        POP SI                                          ; 1000:43f7
        RET                                             ; 1000:43f8
; 1000:43f9
drift_lo:
        DB  27h, 26h, 22h, 1Eh, 19h, 13h, 0Bh, 04h      ; 1000:43f9  '&".....
        DB  0FCh, 0F5h, 0EDh, 0E7h, 0E2h, 0DEh, 0DAh, 0D9h; 1000:4401  ........
        DB  0D9h, 0DAh, 0DEh, 0E2h, 0E7h, 0EDh, 0F5h, 0FCh; 1000:4409  ........
        DB  04h, 0Bh, 13h, 19h, 1Eh, 22h, 26h, 27h      ; 1000:4411  ....."&'
drift_hi:
        DB  27h, 27h, 26h, 25h, 23h, 22h, 20h, 1Dh      ; 1000:4419  ''&%#" .
        DB  1Ah, 18h, 14h, 11h, 0Dh, 09h, 06h, 02h      ; 1000:4421  ........
        DB  0FEh, 0FAh, 0F7h, 0F3h, 0EFh, 0ECh, 0E8h, 0E6h; 1000:4429  ........
        DB  0E3h, 0E0h, 0DEh, 0DDh, 0DBh, 0DAh, 0D9h, 0D9h; 1000:4431  ........
        DB  0D9h, 0D9h, 0DAh, 0DBh, 0DDh, 0DEh, 0E0h, 0E3h; 1000:4439  ........
        DB  0E6h, 0E8h, 0ECh, 0EFh, 0F3h, 0F7h, 0FAh, 0FEh; 1000:4441  ........
        DB  02h, 06h, 09h, 0Dh, 11h, 14h, 18h, 1Ah      ; 1000:4449  ........
        DB  1Dh, 20h, 22h, 23h, 25h, 26h, 27h, 27h      ; 1000:4451  . "#%&''


; ------------------------------------------------------------
; 1000:4459
; DI is the ship and CL is the slot. AL nonzero sets carry.
; DI and CX come back. cdecl_gate cannot set carry.
FUN_1000_4459:
        PUSH CX
        PUSH DI
        CALL _spawn_ship
        POP DI
        POP CX
        OR AL, AL
        JZ SHORT LAB_1000_4523
        STC
        RET
LAB_1000_4523:
        CLC
        RET
; 1000:4525
        DB  00h, 00h, 00h, 00h, 00h, 00h, 00h, 00h      ; 1000:4525  ........
        DB  00h, 00h, 00h                               ; 1000:452d  ...


; ------------------------------------------------------------
; 1000:4530
FUN_1000_4530:
        CMP BYTE PTR DS:[demo_flag], 1h                 ; 1000:4530
        JZ SHORT LAB_1000_453a                          ; 1000:4535
        CALL FUN_1000_5450                              ; 1000:4537
; 1000:453a
LAB_1000_453a:
        MOV AL, DS:[local_side]                         ; 1000:453a
        MOV DS:[current_side], AL                       ; 1000:453d
        CALL thunk_FUN_1000_1ec1                        ; 1000:4540
        MOV AL, BYTE PTR [BX]                           ; 1000:4543
        TEST BYTE PTR [BX], 10h                         ; 1000:4545
        JZ SHORT LAB_1000_458a                          ; 1000:4548
        MOV BYTE PTR DS:[0A299h], 0                     ; 1000:454a
        CALL pick_ptr                                   ; 1000:454f
        ; ptr table -> 1000:455a  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:4552
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:4552  ..".0.>.

; 1000:455a
LAB_1000_455a:
        MOV AH, 10h                                     ; 1000:455a
        MOV AL, 0                                       ; 1000:455c
        CMP BYTE PTR [BX + 0Dh], 0                      ; 1000:455e
        JZ SHORT LAB_1000_4580                          ; 1000:4562
        MOV AH, BYTE PTR [BX + 5h]                      ; 1000:4564
        MOV BL, BYTE PTR [BX]                           ; 1000:4567
        MOV AL, 0                                       ; 1000:4569
        AND BL, 7h                                      ; 1000:456b
        JZ SHORT LAB_1000_4580                          ; 1000:456e
        MOV AL, 3h                                      ; 1000:4570
        CMP BL, 4h                                      ; 1000:4572
        JNC SHORT LAB_1000_4580                         ; 1000:4575
        MOV AL, 2h                                      ; 1000:4577
        CMP BL, 2h                                      ; 1000:4579
        JNC SHORT LAB_1000_4580                         ; 1000:457c
        MOV AL, 1h                                      ; 1000:457e
; 1000:4580
LAB_1000_4580:
        MOV BYTE PTR DS:[0A360h], AH                    ; 1000:4580
        CALL FUN_1000_5464                              ; 1000:4584
        JMP SHORT LAB_1000_4607                         ; 1000:4587
; 1000:4589
        DB  90h                                         ; 1000:4589  .

; 1000:458a
LAB_1000_458a:
        CALL FUN_1000_2a0c                              ; 1000:458a
        MOV WORD PTR DS:[0A297h], SI                    ; 1000:458d
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:4591
        MOV DS:[0A360h], AL                             ; 1000:4594
        MOV AL, BYTE PTR [SI]                           ; 1000:4597
        CALL FUN_1000_5464                              ; 1000:4599
        MOV AL, BYTE PTR [SI + 0Eh]                     ; 1000:459c
        SHL AL, 1h                                      ; 1000:459f
        SHL AL, 1h                                      ; 1000:45a1
        CLI                                             ; 1000:45a3
        AND BYTE PTR DS:[0A299h], 3h                    ; 1000:45a4
        OR BYTE PTR DS:[0A299h], AL                     ; 1000:45a9
        STI                                             ; 1000:45ad
        AND AL, 0F0h                                    ; 1000:45ae
        JNZ SHORT LAB_1000_45bd                         ; 1000:45b0
        CMP BYTE PTR DS:[0A266h], 0                     ; 1000:45b2
        JMP SHORT LAB_1000_45bd                         ; 1000:45b7
; 1000:45b9
        DB  90h, 0EBh, 5Bh, 90h                         ; 1000:45b9  ..[.

; 1000:45bd
LAB_1000_45bd:
        MOV AL, BYTE PTR [SI + 0Ah]                     ; 1000:45bd
        CALL FUN_1000_5711                              ; 1000:45c0
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:45c3
        MOV AL, BYTE PTR [SI + 0Bh]                     ; 1000:45c7
        CALL FUN_1000_56b0                              ; 1000:45ca
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:45cd
        MOV AL, BYTE PTR [SI + 6h]                      ; 1000:45d1
        CALL FUN_1000_575e                              ; 1000:45d4
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:45d7
        MOV AL, BYTE PTR [SI + 7h]                      ; 1000:45db
        CALL FUN_1000_5778                              ; 1000:45de
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:45e1
        MOV AL, BYTE PTR [SI + 14h]                     ; 1000:45e5
        MOV DX, 22h                                     ; 1000:45e8
        MOV SI, 1D41h                                   ; 1000:45eb
        CALL FUN_1000_57af                              ; 1000:45ee
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:45f1
        MOV AL, BYTE PTR [SI + 0Fh]                     ; 1000:45f5
        MOV DX, 2Ch                                     ; 1000:45f8
        MOV SI, 1D1Bh                                   ; 1000:45fb
        CALL FUN_1000_57af                              ; 1000:45fe
        CALL FUN_1000_568c                              ; 1000:4601
        CALL FUN_1000_5678                              ; 1000:4604
; 1000:4607
LAB_1000_4607:
        CALL FUN_1000_466f                              ; 1000:4607
        CALL FUN_1000_4c17                              ; 1000:460a
        CALL FUN_1000_50a9                              ; 1000:460d
        CALL FUN_1000_511b                              ; 1000:4610
        CALL blit_screen                                ; 1000:4613
        RET                                             ; 1000:4616
; 1000:4617
        DB  0B9h, 36h, 00h, 0BAh, 00h, 00h, 0E8h, 49h   ; 1000:4617  .6.....I
        DB  10h, 0E8h, 31h, 0Fh, 01h, 53h, 68h, 69h     ; 1000:461f  ..1..Shi
        DB  70h, 20h, 00h, 0E8h, 2Fh, 0Dh, 8Ah, 07h     ; 1000:4627  p ../...
        DB  24h, 03h, 0FEh, 0C0h, 04h, 30h, 32h, 0E4h   ; 1000:462f  $....02.
        DB  0E8h, 41h, 0Fh, 0E8h, 17h, 0Fh, 20h, 43h    ; 1000:4637  .A.... C
        DB  6Fh, 6Dh, 70h, 75h, 74h, 65h, 72h, 00h      ; 1000:463f  omputer.
        DB  0EBh, 0C1h                                  ; 1000:4647  ..


; ------------------------------------------------------------
; 1000:4649
FUN_1000_4649:
        PUSH DX                                         ; 1000:4649
        PUSH CX                                         ; 1000:464a
        MOV AL, DS:[palette]                            ; 1000:464b
        AND AL, 1h                                      ; 1000:464e
        JNZ SHORT LAB_1000_466c                         ; 1000:4650
        MOV AL, 10h                                     ; 1000:4652
        CMP BYTE PTR DS:[0A299h], 0                     ; 1000:4654
        JZ SHORT LAB_1000_4668                          ; 1000:4659
        DEC BYTE PTR DS:[0A299h]                        ; 1000:465b
        TEST BYTE PTR DS:[0A299h], 1h                   ; 1000:465f
        JZ SHORT LAB_1000_4668                          ; 1000:4664
        OR AL, 4h                                       ; 1000:4666
; 1000:4668
LAB_1000_4668:
        MOV DX, 3D9h                                    ; 1000:4668
        OUT DX, AL                                      ; 1000:466b
; 1000:466c
LAB_1000_466c:
        POP CX                                          ; 1000:466c
        POP DX                                          ; 1000:466d
        RET                                             ; 1000:466e

; ------------------------------------------------------------
; 1000:466f
FUN_1000_466f:
        CALL thunk_FUN_1000_1ec1                        ; 1000:466f
        TEST BYTE PTR [BX], 10h                         ; 1000:4672
        JZ SHORT LAB_1000_467a                          ; 1000:4675
        JMP NEAR PTR LAB_1000_4855                      ; 1000:4677
; 1000:467a
LAB_1000_467a:
        MOV CX, 36h                                     ; 1000:467a
        MOV DX, 38h                                     ; 1000:467d
        CALL FUN_1000_5669                              ; 1000:4680
        CALL print_cstr                                 ; 1000:4683
        ; cstring -> 1000:468d  <c1>Ship
; 1000:4686
        DB  01h, 53h, 68h, 69h, 70h, 20h, 00h           ; 1000:4686  .Ship .

; 1000:468d
LAB_1000_468d:
        CALL thunk_FUN_1000_1ec1                        ; 1000:468d
        MOV AL, BYTE PTR [BX]                           ; 1000:4690
        AND AL, 3h                                      ; 1000:4692
        INC AL                                          ; 1000:4694
        ADD AL, 30h                                     ; 1000:4696
        XOR AH, AH                                      ; 1000:4698
        CALL FUN_1000_557b                              ; 1000:469a
        CALL print_cstr                                 ; 1000:469d
        ; cstring -> 1000:46a4   E=
; 1000:46a0
        DB  20h, 45h, 3Dh, 00h                          ; 1000:46a0   E=.

; 1000:46a4
LAB_1000_46a4:
        CALL thunk_FUN_1000_1ec1                        ; 1000:46a4
        MOV AL, BYTE PTR [BX]                           ; 1000:46a7
        CALL FUN_1000_2a0c                              ; 1000:46a9
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:46ac
        CALL FUN_1000_540e                              ; 1000:46af
        MOV CX, 36h                                     ; 1000:46b2
        MOV DX, 40h                                     ; 1000:46b5
        CALL FUN_1000_5669                              ; 1000:46b8
        MOV AH, BYTE PTR [SI + 11h]                     ; 1000:46bb
        AND AH, 1Fh                                     ; 1000:46be
        JNZ SHORT LAB_1000_46c6                         ; 1000:46c1
        JMP SHORT LAB_1000_46e5                         ; 1000:46c3
; 1000:46c5
        DB  90h                                         ; 1000:46c5  .

; 1000:46c6
LAB_1000_46c6:
        CALL print_cstr                                 ; 1000:46c6
        ; cstring -> 1000:46d2  Seeking
; 1000:46c9
        DB  53h, 65h, 65h, 6Bh, 69h, 6Eh, 67h, 20h      ; 1000:46c9  Seeking 
        DB  00h                                         ; 1000:46d1  .

; 1000:46d2
LAB_1000_46d2:
        CALL FUN_1000_4b83                              ; 1000:46d2
        CALL print_cstr                                 ; 1000:46d5
        ; cstring -> 1000:46da
; 1000:46d8
        DB  20h, 00h                                    ; 1000:46d8   .

; 1000:46da
LAB_1000_46da:
        MOV AX, WORD PTR [SI + 12h]                     ; 1000:46da
        CMP AX, WORD PTR 270Fh                          ; 1000:46dd
        JA SHORT LAB_1000_46e5                          ; 1000:46e0
        CALL FUN_1000_5415                              ; 1000:46e2
; 1000:46e5
LAB_1000_46e5:
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:46e5
        JZ SHORT LAB_1000_470b                          ; 1000:46ea
        MOV CX, 36h                                     ; 1000:46ec
        MOV DX, 48h                                     ; 1000:46ef
        CALL FUN_1000_5669                              ; 1000:46f2
        CALL print_cstr                                 ; 1000:46f5
        ; cstring -> 1000:4703  <c1>  Level
; 1000:46f8
        DB  01h, 20h, 20h, 4Ch, 65h, 76h, 65h, 6Ch      ; 1000:46f8  .  Level
        DB  20h, 20h, 00h                               ; 1000:4700    .

; 1000:4703
LAB_1000_4703:
        MOV AL, DS:[0A360h]                             ; 1000:4703
        ADD AL, 41h                                     ; 1000:4706
        CALL FUN_1000_5577                              ; 1000:4708
; 1000:470b
LAB_1000_470b:
        MOV CX, 36h                                     ; 1000:470b
        MOV DX, 50h                                     ; 1000:470e
        CALL FUN_1000_5669                              ; 1000:4711
        CALL print_cstr                                 ; 1000:4714
        ; cstring -> 1000:4722  <c1>Weapons
; 1000:4717
        DB  01h, 57h, 65h, 61h, 70h, 6Fh, 6Eh, 73h      ; 1000:4717  .Weapons
        DB  20h, 20h, 00h                               ; 1000:471f    .

; 1000:4722
LAB_1000_4722:
        CMP BYTE PTR [SI + 15h], 0                      ; 1000:4722
        JZ SHORT LAB_1000_474a                          ; 1000:4726
        CMP BYTE PTR [SI + 15h], 0Ch                    ; 1000:4728
        JBE SHORT LAB_1000_4739                         ; 1000:472c
        CALL print_cstr                                 ; 1000:472e
        ; cstring -> 1000:4737  <c2>INOP
; 1000:4731
        DB  02h, 49h, 4Eh, 4Fh, 50h, 00h                ; 1000:4731  .INOP.

; 1000:4737
LAB_1000_4737:
        JMP SHORT LAB_1000_4766                         ; 1000:4737
; 1000:4739
LAB_1000_4739:
        TEST BYTE PTR [SI + 19h], 0FFh                  ; 1000:4739
        JNZ SHORT LAB_1000_4750                         ; 1000:473d
        CALL print_cstr                                 ; 1000:473f
        ; cstring -> 1000:4748  <c3>Wait
; 1000:4742
        DB  03h, 57h, 61h, 69h, 74h, 00h                ; 1000:4742  .Wait.

; 1000:4748
LAB_1000_4748:
        JMP SHORT LAB_1000_4766                         ; 1000:4748
; 1000:474a
LAB_1000_474a:
        TEST BYTE PTR [SI + 19h], 0FFh                  ; 1000:474a
        JZ SHORT LAB_1000_475c                          ; 1000:474e
; 1000:4750
LAB_1000_4750:
        CALL print_cstr                                 ; 1000:4750
        ; cstring -> 1000:475a  <c3>Fired
; 1000:4753
        DB  03h, 46h, 69h, 72h, 65h, 64h, 00h           ; 1000:4753  .Fired.

; 1000:475a
LAB_1000_475a:
        JMP SHORT LAB_1000_4766                         ; 1000:475a
; 1000:475c
LAB_1000_475c:
        CALL print_cstr                                 ; 1000:475c
        ; cstring -> 1000:4766  <c1>Ready
; 1000:475f
        DB  01h, 52h, 65h, 61h, 64h, 79h, 00h           ; 1000:475f  .Ready.

; 1000:4766
LAB_1000_4766:
        MOV CX, 36h                                     ; 1000:4766
        MOV DX, 58h                                     ; 1000:4769
        CALL FUN_1000_5669                              ; 1000:476c
        CALL print_cstr                                 ; 1000:476f
        ; cstring -> 1000:477d  <c1>Shields
; 1000:4772
        DB  01h, 53h, 68h, 69h, 65h, 6Ch, 64h, 73h      ; 1000:4772  .Shields
        DB  20h, 20h, 00h                               ; 1000:477a    .

; 1000:477d
LAB_1000_477d:
        CMP BYTE PTR [SI + 0Eh], 8h                     ; 1000:477d
        JC SHORT LAB_1000_478e                          ; 1000:4781
        CALL print_cstr                                 ; 1000:4783
        ; cstring -> 1000:478c  <c2>INOP
; 1000:4786
        DB  02h, 49h, 4Eh, 4Fh, 50h, 00h                ; 1000:4786  .INOP.

; 1000:478c
LAB_1000_478c:
        JMP SHORT LAB_1000_47a9                         ; 1000:478c
; 1000:478e
LAB_1000_478e:
        TEST BYTE PTR [SI], 20h                         ; 1000:478e
        JZ SHORT LAB_1000_479f                          ; 1000:4791
        CALL print_cstr                                 ; 1000:4793
        ; cstring -> 1000:479d  <c3>Up
; 1000:4796
        DB  03h, 55h, 70h, 20h, 20h, 20h, 00h           ; 1000:4796  .Up   .

; 1000:479d
LAB_1000_479d:
        JMP SHORT LAB_1000_47a9                         ; 1000:479d
; 1000:479f
LAB_1000_479f:
        CALL print_cstr                                 ; 1000:479f
        ; cstring -> 1000:47a9  <c1>Down
; 1000:47a2
        DB  01h, 44h, 6Fh, 77h, 6Eh, 20h, 00h           ; 1000:47a2  .Down .

; 1000:47a9
LAB_1000_47a9:
        MOV CX, 36h                                     ; 1000:47a9
        MOV DX, 60h                                     ; 1000:47ac
        CALL FUN_1000_5669                              ; 1000:47af
        CALL print_cstr                                 ; 1000:47b2
        ; cstring -> 1000:47c0  <c1>Scanner
; 1000:47b5
        DB  01h, 53h, 63h, 61h, 6Eh, 6Eh, 65h, 72h      ; 1000:47b5  .Scanner
        DB  20h, 20h, 00h                               ; 1000:47bd    .

; 1000:47c0
LAB_1000_47c0:
        CMP BYTE PTR DS:[scanner], 2h                   ; 1000:47c0
        JA SHORT LAB_1000_47d2                          ; 1000:47c5
        CALL print_cstr                                 ; 1000:47c7
        ; cstring -> 1000:47d0  Short
; 1000:47ca
        DB  53h, 68h, 6Fh, 72h, 74h, 00h                ; 1000:47ca  Short.

; 1000:47d0
LAB_1000_47d0:
        JMP SHORT LAB_1000_47fa                         ; 1000:47d0
; 1000:47d2
LAB_1000_47d2:
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:47d2
        JA SHORT LAB_1000_47e2                          ; 1000:47d7
        CALL print_cstr                                 ; 1000:47d9
        ; cstring -> 1000:47e0  Med
; 1000:47dc
        DB  4Dh, 65h, 64h, 00h                          ; 1000:47dc  Med.

; 1000:47e0
LAB_1000_47e0:
        JMP SHORT LAB_1000_47fa                         ; 1000:47e0
; 1000:47e2
LAB_1000_47e2:
        CMP BYTE PTR DS:[scanner], 6h                   ; 1000:47e2
        JA SHORT LAB_1000_47f3                          ; 1000:47e7
        CALL print_cstr                                 ; 1000:47e9
        ; cstring -> 1000:47f1  Long
; 1000:47ec
        DB  4Ch, 6Fh, 6Eh, 67h, 00h                     ; 1000:47ec  Long.

; 1000:47f1
LAB_1000_47f1:
        JMP SHORT LAB_1000_47fa                         ; 1000:47f1
; 1000:47f3
LAB_1000_47f3:
        CALL print_cstr                                 ; 1000:47f3
        ; cstring -> 1000:47fa  Map
; 1000:47f6
        DB  4Dh, 61h, 70h, 00h                          ; 1000:47f6  Map.

; 1000:47fa
LAB_1000_47fa:
        MOV CX, 36h                                     ; 1000:47fa
        MOV DX, 68h                                     ; 1000:47fd
        CALL FUN_1000_5669                              ; 1000:4800
        CALL print_cstr                                 ; 1000:4803
        ; cstring -> 1000:4811  <c1>Computer
; 1000:4806
        DB  01h, 43h, 6Fh, 6Dh, 70h, 75h, 74h, 65h      ; 1000:4806  .Compute
        DB  72h, 20h, 00h                               ; 1000:480e  r .

; 1000:4811
LAB_1000_4811:
        CMP BYTE PTR [SI + 0Eh], 0Ch                    ; 1000:4811
        JNC SHORT LAB_1000_4822                         ; 1000:4815
        CALL print_cstr                                 ; 1000:4817
        ; cstring -> 1000:4820  Ready
; 1000:481a
        DB  52h, 65h, 61h, 64h, 79h, 00h                ; 1000:481a  Ready.

; 1000:4820
LAB_1000_4820:
        JMP SHORT LAB_1000_482b                         ; 1000:4820
; 1000:4822
LAB_1000_4822:
        CALL print_cstr                                 ; 1000:4822
        ; cstring -> 1000:482b  <c2>INOP
; 1000:4825
        DB  02h, 49h, 4Eh, 4Fh, 50h, 00h                ; 1000:4825  .INOP.

; 1000:482b
LAB_1000_482b:
        MOV CX, 36h                                     ; 1000:482b
        MOV DX, 70h                                     ; 1000:482e
        CALL FUN_1000_5669                              ; 1000:4831
        CALL print_cstr                                 ; 1000:4834
        ; cstring -> 1000:4842  <c1>Fire Ctl
; 1000:4837
        DB  01h, 46h, 69h, 72h, 65h, 20h, 43h, 74h      ; 1000:4837  .Fire Ct
        DB  6Ch, 20h, 00h                               ; 1000:483f  l .

; 1000:4842
LAB_1000_4842:
        MOV AL, BYTE PTR [SI + 2Bh]                     ; 1000:4842
        CMP AL, BYTE PTR [SI + 17h]                     ; 1000:4845
        JZ SHORT LAB_1000_4850                          ; 1000:4848
        AND AL, 3h                                      ; 1000:484a
        ADD AL, 41h                                     ; 1000:484c
        JMP SHORT LAB_1000_4852                         ; 1000:484e
; 1000:4850
LAB_1000_4850:
        MOV AL, 2Ah                                     ; 1000:4850
; 1000:4852
LAB_1000_4852:
        CALL FUN_1000_5577                              ; 1000:4852
; 1000:4855
LAB_1000_4855:
        MOV CX, 36h                                     ; 1000:4855
        MOV DX, 80h                                     ; 1000:4858
        CALL FUN_1000_5669                              ; 1000:485b
        CALL pick_ptr                                   ; 1000:485e
        ; ptr table -> 1000:4869  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:4861
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:4861  ..".0.>.

; 1000:4869
LAB_1000_4869:
        CMP BYTE PTR [BX + 0Dh], 0                      ; 1000:4869
        JNZ SHORT LAB_1000_4884                         ; 1000:486d
        CALL print_cstr                                 ; 1000:486f
        ; cstring -> 1000:4881  <c1>   BASE DEAD!
; 1000:4872
        DB  01h, 20h, 20h, 20h, 42h, 41h, 53h, 45h      ; 1000:4872  .   BASE
        DB  20h, 44h, 45h, 41h, 44h, 21h, 00h           ; 1000:487a   DEAD!.

; 1000:4881
LAB_1000_4881:
        JMP NEAR PTR LAB_1000_490d                      ; 1000:4881
; 1000:4884
LAB_1000_4884:
        MOV AL, BYTE PTR [BX]                           ; 1000:4884
        TEST AL, 80h                                    ; 1000:4886
        JZ SHORT LAB_1000_4893                          ; 1000:4888
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:488a
        JZ SHORT LAB_1000_48bc                          ; 1000:488f
        JMP SHORT LAB_1000_48b1                         ; 1000:4891
; 1000:4893
LAB_1000_4893:
        AND AL, 7h                                      ; 1000:4893
        JNZ SHORT LAB_1000_48a2                         ; 1000:4895
        CALL print_cstr                                 ; 1000:4897
        ; cstring -> 1000:48a0  <c1>Base
; 1000:489a
        DB  01h, 42h, 61h, 73h, 65h, 00h                ; 1000:489a  .Base.

; 1000:48a0
LAB_1000_48a0:
        JMP SHORT LAB_1000_48c5                         ; 1000:48a0
; 1000:48a2
LAB_1000_48a2:
        CMP AL, 1h                                      ; 1000:48a2
        JNZ SHORT LAB_1000_48b1                         ; 1000:48a4
        CALL print_cstr                                 ; 1000:48a6
        ; cstring -> 1000:48af  <c3>Base
; 1000:48a9
        DB  03h, 42h, 61h, 73h, 65h, 00h                ; 1000:48a9  .Base.

; 1000:48af
LAB_1000_48af:
        JMP SHORT LAB_1000_48c5                         ; 1000:48af
; 1000:48b1
LAB_1000_48b1:
        CALL print_cstr                                 ; 1000:48b1
        ; cstring -> 1000:48ba  <c2>Base
; 1000:48b4
        DB  02h, 42h, 61h, 73h, 65h, 00h                ; 1000:48b4  .Base.

; 1000:48ba
LAB_1000_48ba:
        JMP SHORT LAB_1000_48c5                         ; 1000:48ba
; 1000:48bc
LAB_1000_48bc:
        CALL print_cstr                                 ; 1000:48bc
        ; cstring -> 1000:48c5  <c1>
; 1000:48bf
        DB  01h, 20h, 20h, 20h, 20h, 00h                ; 1000:48bf  .    .

; 1000:48c5
LAB_1000_48c5:
        CALL print_cstr                                 ; 1000:48c5
        ; cstring -> 1000:48ce  <c1>  E=
; 1000:48c8
        DB  01h, 20h, 20h, 45h, 3Dh, 00h                ; 1000:48c8  .  E=.

; 1000:48ce
LAB_1000_48ce:
        CALL pick_ptr                                   ; 1000:48ce
        ; ptr table -> 1000:48d9  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:48d1
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:48d1  ..".0.>.

; 1000:48d9
LAB_1000_48d9:
        MOV SI, BX                                      ; 1000:48d9
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:48db
        CALL FUN_1000_540e                              ; 1000:48de
        CALL print_cstr                                 ; 1000:48e1
        ; cstring -> 1000:48e6  0
; 1000:48e4
        DB  30h, 00h                                    ; 1000:48e4  0.

; 1000:48e6
LAB_1000_48e6:
        MOV CX, 36h                                     ; 1000:48e6
        MOV DX, 88h                                     ; 1000:48e9
        CALL FUN_1000_5669                              ; 1000:48ec
        CALL print_cstr                                 ; 1000:48ef
        ; cstring -> 1000:48f5  T=
; 1000:48f2
        DB  54h, 3Dh, 00h                               ; 1000:48f2  T=.

; 1000:48f5
LAB_1000_48f5:
        MOV AL, BYTE PTR [SI + 7h]                      ; 1000:48f5
        MOV BL, 20h                                     ; 1000:48f8
        CALL FUN_1000_541c                              ; 1000:48fa
        CALL print_cstr                                 ; 1000:48fd
        ; cstring -> 1000:4905    M=
; 1000:4900
        DB  20h, 20h, 4Dh, 3Dh, 00h                     ; 1000:4900    M=.

; 1000:4905
LAB_1000_4905:
        MOV AL, BYTE PTR [SI + 6h]                      ; 1000:4905
        MOV BL, 20h                                     ; 1000:4908
        CALL FUN_1000_5423                              ; 1000:490a
; 1000:490d
LAB_1000_490d:
        CALL thunk_FUN_1000_1ec1                        ; 1000:490d
        TEST BYTE PTR [BX], 10h                         ; 1000:4910
        JZ SHORT LAB_1000_4918                          ; 1000:4913
        CALL FUN_1000_4a3f                              ; 1000:4915
; 1000:4918
LAB_1000_4918:
        CALL FUN_1000_496e                              ; 1000:4918
        CALL FUN_1000_491f                              ; 1000:491b
        RET                                             ; 1000:491e

; ------------------------------------------------------------
; 1000:491f
FUN_1000_491f:
        MOV BYTE PTR DS:[0A29Bh], 3h                    ; 1000:491f
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:4924
        JZ SHORT LAB_1000_4942                          ; 1000:4929
        MOV CX, 40h                                     ; 1000:492b
        MOV DX, 0BBh                                    ; 1000:492e
        CALL FUN_1000_5669                              ; 1000:4931
        CMP BYTE PTR DS:[clock_minutes], 0              ; 1000:4934
        JNZ SHORT LAB_1000_4958                         ; 1000:4939
        MOV BYTE PTR DS:[0A29Bh], 2h                    ; 1000:493b
        JMP SHORT LAB_1000_4958                         ; 1000:4940
; 1000:4942
LAB_1000_4942:
        MOV CX, 3Ch                                     ; 1000:4942
        MOV DX, 0BBh                                    ; 1000:4945
        CALL FUN_1000_5669                              ; 1000:4948
        MOV AL, DS:[clock_hours]                        ; 1000:494b
        MOV BL, 30h                                     ; 1000:494e
        CALL FUN_1000_5423                              ; 1000:4950
        CALL print_cstr                                 ; 1000:4953
        ; cstring -> 1000:4958  :
; 1000:4956
        DB  3Ah, 00h                                    ; 1000:4956  :.

; 1000:4958
LAB_1000_4958:
        MOV AL, DS:[clock_minutes]                      ; 1000:4958
        MOV BL, 30h                                     ; 1000:495b
        CALL FUN_1000_5423                              ; 1000:495d
        CALL print_cstr                                 ; 1000:4960
        ; cstring -> 1000:4965  :
; 1000:4963
        DB  3Ah, 00h                                    ; 1000:4963  :.

; 1000:4965
LAB_1000_4965:
        MOV AL, DS:[clock_seconds]                      ; 1000:4965
        MOV BL, 30h                                     ; 1000:4968
        CALL FUN_1000_5423                              ; 1000:496a
        RET                                             ; 1000:496d

; ------------------------------------------------------------
; 1000:496e
FUN_1000_496e:
        CALL pick_ptr                                   ; 1000:496e
        ; ptr table -> 1000:4979  [ptr] 1000:8c64 1000:8d50 1000:8e3c 1000:8f28
; 1000:4971
        DB  64h, 8Ch, 50h, 8Dh, 3Ch, 8Eh, 28h, 8Fh      ; 1000:4971  d.P.<.(.

; 1000:4979
LAB_1000_4979:
        MOV SI, BX                                      ; 1000:4979
        MOV AL, 0                                       ; 1000:497b
; 1000:497d
LAB_1000_497d:
        TEST BYTE PTR [SI], 80h                         ; 1000:497d
        JNZ SHORT LAB_1000_4985                         ; 1000:4980
        JMP NEAR PTR LAB_1000_4a2c                      ; 1000:4982
; 1000:4985
LAB_1000_4985:
        PUSH AX                                         ; 1000:4985
        MOV CX, 36h                                     ; 1000:4986
        ADD AL, AL                                      ; 1000:4989
        ADD AL, AL                                      ; 1000:498b
        ADD AL, AL                                      ; 1000:498d
        MOV DL, AL                                      ; 1000:498f
        XOR DH, DH                                      ; 1000:4991
        ADD DX, WORD PTR 98h                            ; 1000:4993
        CALL FUN_1000_5669                              ; 1000:4997
        TEST BYTE PTR [SI + 0Eh], 0FFh                  ; 1000:499a
        JZ SHORT LAB_1000_49ac                          ; 1000:499e
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:49a0
        JZ SHORT LAB_1000_49ac                          ; 1000:49a5
        MOV AX, 20h                                     ; 1000:49a7
        JMP SHORT LAB_1000_49b2                         ; 1000:49aa
; 1000:49ac
LAB_1000_49ac:
        POP AX                                          ; 1000:49ac
        PUSH AX                                         ; 1000:49ad
        ADD AL, 31h                                     ; 1000:49ae
        XOR AH, AH                                      ; 1000:49b0
; 1000:49b2
LAB_1000_49b2:
        CALL FUN_1000_557b                              ; 1000:49b2
        TEST BYTE PTR [SI], 10h                         ; 1000:49b5
        MOV AX, 20h                                     ; 1000:49b8
        JZ SHORT LAB_1000_49cd                          ; 1000:49bb
        TEST BYTE PTR [SI + 19h], 0F0h                  ; 1000:49bd
        JZ SHORT LAB_1000_49ca                          ; 1000:49c1
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:49c3
        JNZ SHORT LAB_1000_49cd                         ; 1000:49c8
; 1000:49ca
LAB_1000_49ca:
        MOV AX, 1Fh                                     ; 1000:49ca
; 1000:49cd
LAB_1000_49cd:
        CALL FUN_1000_557b                              ; 1000:49cd
        MOV BYTE PTR DS:[0A29Bh], 1h                    ; 1000:49d0
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:49d5
        CALL FUN_1000_540e                              ; 1000:49d8
        TEST BYTE PTR [SI + 11h], 80h                   ; 1000:49db
        MOV AX, 21Eh                                    ; 1000:49df
        JNZ SHORT LAB_1000_49e7                         ; 1000:49e2
        MOV AX, 20h                                     ; 1000:49e4
; 1000:49e7
LAB_1000_49e7:
        CALL FUN_1000_557b                              ; 1000:49e7
        CALL FUN_1000_4b83                              ; 1000:49ea
        CALL FUN_1000_4b93                              ; 1000:49ed
        CMP BYTE PTR [SI + 2Ah], 0                      ; 1000:49f0
        MOV AX, 20h                                     ; 1000:49f4
        JZ SHORT LAB_1000_4a1a                          ; 1000:49f7
        MOV AL, 4Dh                                     ; 1000:49f9
        CMP BYTE PTR [SI + 2Ah], 6h                     ; 1000:49fb
        JA SHORT LAB_1000_4a0b                          ; 1000:49ff
        MOV AH, 3h                                      ; 1000:4a01
        CMP BYTE PTR [SI + 2Ah], 3h                     ; 1000:4a03
        JA SHORT LAB_1000_4a0b                          ; 1000:4a07
        MOV AH, 2h                                      ; 1000:4a09
; 1000:4a0b
LAB_1000_4a0b:
        CMP BYTE PTR [SI + 22h], 0                      ; 1000:4a0b
        JZ SHORT LAB_1000_4a1a                          ; 1000:4a0f
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:4a11
        JZ SHORT LAB_1000_4a1a                          ; 1000:4a16
        MOV AL, 20h                                     ; 1000:4a18
; 1000:4a1a
LAB_1000_4a1a:
        CALL FUN_1000_557b                              ; 1000:4a1a
        TEST BYTE PTR [SI], 20h                         ; 1000:4a1d
        MOV AX, 53h                                     ; 1000:4a20
        JNZ SHORT LAB_1000_4a28                         ; 1000:4a23
        MOV AX, 20h                                     ; 1000:4a25
; 1000:4a28
LAB_1000_4a28:
        CALL FUN_1000_557b                              ; 1000:4a28
        POP AX                                          ; 1000:4a2b
; 1000:4a2c
LAB_1000_4a2c:
        INC AL                                          ; 1000:4a2c
        ADD SI, 3Bh                                     ; 1000:4a2e
        CMP AL, 4h                                      ; 1000:4a31
        JZ SHORT LAB_1000_4a38                          ; 1000:4a33
        JMP NEAR PTR LAB_1000_497d                      ; 1000:4a35
; 1000:4a38
LAB_1000_4a38:
        RET                                             ; 1000:4a38
; 1000:4a39
        DB  0B8h, 20h, 00h, 0E9h, 3Ch, 0Bh              ; 1000:4a39  . ..<.


; ------------------------------------------------------------
; 1000:4a3f
FUN_1000_4a3f:
        MOV AX, 0                                       ; 1000:4a3f
        MOV WORD PTR DS:[128h], 0                       ; 1000:4a42
; 1000:4a48
LAB_1000_4a48:
        PUSH AX                                         ; 1000:4a48
        CMP AL, BYTE PTR DS:[current_side]              ; 1000:4a49
        MOV AL, 1h                                      ; 1000:4a4d
        JZ SHORT LAB_1000_4a53                          ; 1000:4a4f
        MOV AL, 2h                                      ; 1000:4a51
; 1000:4a53
LAB_1000_4a53:
        MOV DS:[0A29Bh], AL                             ; 1000:4a53
        MOV CX, 3Ah                                     ; 1000:4a56
        MOV DX, WORD PTR DS:[128h]                      ; 1000:4a59
        CALL FUN_1000_5669                              ; 1000:4a5d
        POP AX                                          ; 1000:4a60
        PUSH AX                                         ; 1000:4a61
        MOV AH, 0Bh                                     ; 1000:4a62
        MUL AH                                          ; 1000:4a64
        MOV SI, 0A226h                                  ; 1000:4a66
        ADD SI, AX                                      ; 1000:4a69
        MOV AL, BYTE PTR [SI]                           ; 1000:4a6b
        AND AL, AL                                      ; 1000:4a6d
        JNZ SHORT LAB_1000_4a73                         ; 1000:4a6f
        POP AX                                          ; 1000:4a71
        RET                                             ; 1000:4a72
; 1000:4a73
LAB_1000_4a73:
        POP AX                                          ; 1000:4a73
        PUSH AX                                         ; 1000:4a74
        PUSH SI                                         ; 1000:4a75
        ADD AL, 41h                                     ; 1000:4a76
        CALL FUN_1000_5577                              ; 1000:4a78
        MOV AL, 3Dh                                     ; 1000:4a7b
        CALL FUN_1000_5577                              ; 1000:4a7d
        POP SI                                          ; 1000:4a80
        MOV CX, 3h                                      ; 1000:4a81
; 1000:4a84
LAB_1000_4a84:
        LODSB                                           ; 1000:4a84
        CALL FUN_1000_5577                              ; 1000:4a85
        LOOP LAB_1000_4a84                              ; 1000:4a88
        MOV AL, 20h                                     ; 1000:4a8a
        CALL FUN_1000_5577                              ; 1000:4a8c
        POP BX                                          ; 1000:4a8f
        PUSH BX                                         ; 1000:4a90
        MOV AL, BYTE PTR [BX + 89E0h]                   ; 1000:4a91
        PUSH AX                                         ; 1000:4a95
        AND AL, AL                                      ; 1000:4a96
        JZ SHORT LAB_1000_4aa5                          ; 1000:4a98
        CALL print_cstr                                 ; 1000:4a9a
        ; cstring -> 1000:4aa3  (OUT)
; 1000:4a9d
        DB  28h, 4Fh, 55h, 54h, 29h, 00h                ; 1000:4a9d  (OUT).

; 1000:4aa3
LAB_1000_4aa3:
        JMP SHORT LAB_1000_4aae                         ; 1000:4aa3
; 1000:4aa5
LAB_1000_4aa5:
        SHL BX, 1h                                      ; 1000:4aa5
        MOV AX, WORD PTR [BX + 89E4h]                   ; 1000:4aa7
        CALL FUN_1000_540e                              ; 1000:4aab
; 1000:4aae
LAB_1000_4aae:
        MOV CX, 36h                                     ; 1000:4aae
        ADD WORD PTR DS:[128h], 8h                      ; 1000:4ab1
        MOV DX, WORD PTR DS:[128h]                      ; 1000:4ab6
        CALL FUN_1000_5669                              ; 1000:4aba
        POP AX                                          ; 1000:4abd
        AND AL, AL                                      ; 1000:4abe
        JZ SHORT LAB_1000_4b18                          ; 1000:4ac0
        AND AL, 0Fh                                     ; 1000:4ac2
        DEC AL                                          ; 1000:4ac4
        JNZ SHORT LAB_1000_4ad7                         ; 1000:4ac6
        CALL print_cstr                                 ; 1000:4ac8
        ; cstring -> 1000:4ad4  NO SHIPS
; 1000:4acb
        DB  4Eh, 4Fh, 20h, 53h, 48h, 49h, 50h, 53h      ; 1000:4acb  NO SHIPS
        DB  00h                                         ; 1000:4ad3  .

; 1000:4ad4
LAB_1000_4ad4:
        JMP SHORT LAB_1000_4b10                         ; 1000:4ad4
; 1000:4ad6
        DB  90h                                         ; 1000:4ad6  .

; 1000:4ad7
LAB_1000_4ad7:
        DEC AL                                          ; 1000:4ad7
        JNZ SHORT LAB_1000_4ae9                         ; 1000:4ad9
        CALL print_cstr                                 ; 1000:4adb
        ; cstring -> 1000:4ae6  NO BASE
; 1000:4ade
        DB  4Eh, 4Fh, 20h, 42h, 41h, 53h, 45h, 00h      ; 1000:4ade  NO BASE.

; 1000:4ae6
LAB_1000_4ae6:
        JMP SHORT LAB_1000_4b10                         ; 1000:4ae6
; 1000:4ae8
        DB  90h                                         ; 1000:4ae8  .

; 1000:4ae9
LAB_1000_4ae9:
        DEC AL                                          ; 1000:4ae9
        JNZ SHORT LAB_1000_4aff                         ; 1000:4aeb
        CALL print_cstr                                 ; 1000:4aed
        ; cstring -> 1000:4afc  SURRENDERED
; 1000:4af0
        DB  53h, 55h, 52h, 52h, 45h, 4Eh, 44h, 45h      ; 1000:4af0  SURRENDE
        DB  52h, 45h, 44h, 00h                          ; 1000:4af8  RED.

; 1000:4afc
LAB_1000_4afc:
        JMP SHORT LAB_1000_4b10                         ; 1000:4afc
; 1000:4afe
        DB  90h                                         ; 1000:4afe  .

; 1000:4aff
LAB_1000_4aff:
        CALL print_cstr                                 ; 1000:4aff
        ; cstring -> 1000:4b10  **** TIE ****
; 1000:4b02
        DB  2Ah, 2Ah, 2Ah, 2Ah, 20h, 54h, 49h, 45h      ; 1000:4b02  **** TIE
        DB  20h, 2Ah, 2Ah, 2Ah, 2Ah, 00h                ; 1000:4b0a   ****.

; 1000:4b10
LAB_1000_4b10:
        ADD WORD PTR DS:[128h], 8h                      ; 1000:4b10
        JMP SHORT LAB_1000_4b6e                         ; 1000:4b15
; 1000:4b17
        DB  90h                                         ; 1000:4b17  .

; 1000:4b18
LAB_1000_4b18:
        CALL print_cstr                                 ; 1000:4b18
        ; cstring -> 1000:4b1e  E=
; 1000:4b1b
        DB  45h, 3Dh, 00h                               ; 1000:4b1b  E=.

; 1000:4b1e
LAB_1000_4b1e:
        POP AX                                          ; 1000:4b1e
        PUSH AX                                         ; 1000:4b1f
        MOV AH, 0ECh                                    ; 1000:4b20
        MUL AH                                          ; 1000:4b22
        MOV SI, ships                                   ; 1000:4b24
        ADD SI, AX                                      ; 1000:4b27
        MOV CX, 4h                                      ; 1000:4b29
        MOV BX, 0                                       ; 1000:4b2c
; 1000:4b2f
LAB_1000_4b2f:
        TEST BYTE PTR [SI], 80h                         ; 1000:4b2f
        JZ SHORT LAB_1000_4b43                          ; 1000:4b32
        PUSH CX                                         ; 1000:4b34
        MOV CX, 0Ah                                     ; 1000:4b35
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:4b38
        MOV DX, 0                                       ; 1000:4b3b
        DIV CX                                          ; 1000:4b3e
        POP CX                                          ; 1000:4b40
        ADD BX, AX                                      ; 1000:4b41
; 1000:4b43
LAB_1000_4b43:
        ADD SI, 3Bh                                     ; 1000:4b43
        LOOP LAB_1000_4b2f                              ; 1000:4b46
        POP AX                                          ; 1000:4b48
        PUSH AX                                         ; 1000:4b49
        MOV AH, 0Eh                                     ; 1000:4b4a
        MUL AH                                          ; 1000:4b4c
        MOV SI, 9014h                                   ; 1000:4b4e
        ADD SI, AX                                      ; 1000:4b51
        ADD BX, WORD PTR [SI + 8h]                      ; 1000:4b53
        MOV AX, BX                                      ; 1000:4b56
        CALL FUN_1000_540e                              ; 1000:4b58
        CALL print_cstr                                 ; 1000:4b5b
        ; cstring -> 1000:4b63  0 #=
; 1000:4b5e
        DB  30h, 20h, 23h, 3Dh, 00h                     ; 1000:4b5e  0 #=.

; 1000:4b63
LAB_1000_4b63:
        POP BX                                          ; 1000:4b63
        PUSH BX                                         ; 1000:4b64
        MOV AL, BYTE PTR [BX + 89DCh]                   ; 1000:4b65
        MOV BL, 20h                                     ; 1000:4b69
        CALL FUN_1000_5423                              ; 1000:4b6b
; 1000:4b6e
LAB_1000_4b6e:
        ADD WORD PTR DS:[128h], 8h                      ; 1000:4b6e
        ADD WORD PTR DS:[128h], 8h                      ; 1000:4b73
        POP AX                                          ; 1000:4b78
        INC AL                                          ; 1000:4b79
        CMP AL, 4h                                      ; 1000:4b7b
        JNC SHORT LAB_1000_4b82                         ; 1000:4b7d
        JMP NEAR PTR LAB_1000_4a48                      ; 1000:4b7f
; 1000:4b82
LAB_1000_4b82:
        RET                                             ; 1000:4b82

; ------------------------------------------------------------
; 1000:4b83
FUN_1000_4b83:
        MOV BL, BYTE PTR [SI + 11h]                     ; 1000:4b83
; AND BX, WORD PTR 1Fh  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0E3h, 1Fh, 00h                         ; 1000:4b86
        MOV AL, BYTE PTR [BX + 110h]                    ; 1000:4b8a
        MOV AH, 0                                       ; 1000:4b8e
        JMP NEAR PTR FUN_1000_557b                      ; 1000:4b90

; ------------------------------------------------------------
; 1000:4b93
FUN_1000_4b93:
        MOV AL, BYTE PTR [SI]                           ; 1000:4b93
        AND AL, 7h                                      ; 1000:4b95
        MOV CL, AL                                      ; 1000:4b97
        MOV AL, BYTE PTR [SI + 0Eh]                     ; 1000:4b99
        AND AL, AL                                      ; 1000:4b9c
        JZ SHORT LAB_1000_4bac                          ; 1000:4b9e
        CMP AL, 5h                                      ; 1000:4ba0
        JA SHORT LAB_1000_4baa                          ; 1000:4ba2
        MOV AL, CL                                      ; 1000:4ba4
        AND AL, 2h                                      ; 1000:4ba6
        JZ SHORT LAB_1000_4bac                          ; 1000:4ba8
; 1000:4baa
LAB_1000_4baa:
        MOV AL, 3h                                      ; 1000:4baa
; 1000:4bac
LAB_1000_4bac:
        OR AL, CL                                       ; 1000:4bac
        MOV CL, AL                                      ; 1000:4bae
        MOV AL, CL                                      ; 1000:4bb0
        AND AL, 3h                                      ; 1000:4bb2
        MOV BX, OFFSET ship_mark_words                                   ; 1000:4bb4
        XOR AH, AH                                      ; 1000:4bb7
        ADD BX, AX                                      ; 1000:4bb9
        ADD BX, AX                                      ; 1000:4bbb
        MOV AX, WORD PTR CS:[BX]                        ; 1000:4bbd
        PUSH CX                                         ; 1000:4bc0
        CALL FUN_1000_557b                              ; 1000:4bc1
        POP CX                                          ; 1000:4bc4
        AND CL, 4h                                      ; 1000:4bc5
        MOV AX, 20h                                     ; 1000:4bc8
        JZ SHORT LAB_1000_4bd0                          ; 1000:4bcb
        MOV AX, 44h                                     ; 1000:4bcd
; 1000:4bd0
LAB_1000_4bd0:
        CALL FUN_1000_557b                              ; 1000:4bd0
        MOV AH, BYTE PTR [SI + 16h]                     ; 1000:4bd3
        AND AH, AH                                      ; 1000:4bd6
        JZ SHORT LAB_1000_4bfa                          ; 1000:4bd8
        MOV BL, BYTE PTR DS:[0A296h]                    ; 1000:4bda
; 1000:4bde
LAB_1000_4bde:
        ADD BL, 2h                                      ; 1000:4bde
; AND BX, WORD PTR 0Eh  (opcode 81, which TASM SMART shortens to 83)
        DB  81h, 0E3h, 0Eh, 00h                         ; 1000:4be1
        TEST BYTE PTR CS:[BX + (OFFSET scanner_bits)], AH               ; 1000:4be5
        JZ SHORT LAB_1000_4bde                          ; 1000:4bea
        MOV BYTE PTR DS:[0A296h], BL                    ; 1000:4bec
        MOV AH, 2h                                      ; 1000:4bf0
        MOV AL, BYTE PTR CS:[BX + (OFFSET scanner_char)]                ; 1000:4bf2
        JMP NEAR PTR FUN_1000_557b                      ; 1000:4bf7
; 1000:4bfa
LAB_1000_4bfa:
        MOV AL, 20h                                     ; 1000:4bfa
        JMP NEAR PTR FUN_1000_557b                      ; 1000:4bfc
; 1000:4bff
scanner_bits:
        DB  01h                                    ; 1000:4bff
scanner_char:
        DB  42h, 02h, 54h, 04h, 4Dh, 08h, 48h                                    ; 1000:4c00
        DB  10h, 52h, 20h, 50h, 40h, 53h, 80h, 3Fh      ; 1000:4c07  .R P@S.?
ship_mark_words:
        DB  47h, 01h, 59h, 03h, 1Dh, 00h, 52h, 02h      ; 1000:4c0f  G.Y...R.


; ------------------------------------------------------------
; 1000:4c17
FUN_1000_4c17:
        CALL FUN_1000_5236                              ; 1000:4c17
        CALL FUN_1000_5026                              ; 1000:4c1a
        CALL FUN_1000_4d83                              ; 1000:4c1d
        CALL FUN_1000_4ea6                              ; 1000:4c20
        CALL FUN_1000_4ceb                              ; 1000:4c23
        CALL FUN_1000_4c33                              ; 1000:4c26
        CALL FUN_1000_4eea                              ; 1000:4c29
        CALL FUN_1000_4f8e                              ; 1000:4c2c
        CALL FUN_1000_5058                              ; 1000:4c2f
        RET                                             ; 1000:4c32

; ------------------------------------------------------------
; 1000:4c33
FUN_1000_4c33:
        MOV DI, ships                                   ; 1000:4c33
        MOV CX, 10h                                     ; 1000:4c36
; 1000:4c39
LAB_1000_4c39:
        MOV AL, BYTE PTR [DI + 19h]                     ; 1000:4c39
        TEST AL, 0FFh                                   ; 1000:4c3c
        JZ SHORT LAB_1000_4c7a                          ; 1000:4c3e
        CMP AL, 4h                                      ; 1000:4c40
        JC SHORT LAB_1000_4c54                          ; 1000:4c42
        TEST AL, 80h                                    ; 1000:4c44
        JZ SHORT LAB_1000_4c6a                          ; 1000:4c46
        CMP AL, 84h                                     ; 1000:4c48
        JC SHORT LAB_1000_4c7a                          ; 1000:4c4a
        MOV BP, 2837h                                   ; 1000:4c4c
        CALL FUN_1000_4c80                              ; 1000:4c4f
        JMP SHORT LAB_1000_4c70                         ; 1000:4c52
; 1000:4c54
LAB_1000_4c54:
        MOV BP, 283Fh                                   ; 1000:4c54
        DEC AL                                          ; 1000:4c57
        MOV SI, 1373h                                   ; 1000:4c59
        JZ SHORT LAB_1000_4c70                          ; 1000:4c5c
        DEC AL                                          ; 1000:4c5e
        MOV SI, 133Bh                                   ; 1000:4c60
        JZ SHORT LAB_1000_4c70                          ; 1000:4c63
        MOV SI, 131Dh                                   ; 1000:4c65
        JMP SHORT LAB_1000_4c70                         ; 1000:4c68
; 1000:4c6a
LAB_1000_4c6a:
        MOV BP, 283Fh                                   ; 1000:4c6a
        CALL FUN_1000_4cc6                              ; 1000:4c6d
; 1000:4c70
LAB_1000_4c70:
        PUSH CX                                         ; 1000:4c70
        PUSH DI                                         ; 1000:4c71
        ADD DI, 19h                                     ; 1000:4c72
        CALL FUN_1000_535f                              ; 1000:4c75
        POP DI                                          ; 1000:4c78
        POP CX                                          ; 1000:4c79
; 1000:4c7a
LAB_1000_4c7a:
        ADD DI, 3Bh                                     ; 1000:4c7a
        LOOP LAB_1000_4c39                              ; 1000:4c7d
        RET                                             ; 1000:4c7f

; ------------------------------------------------------------
; 1000:4c80
FUN_1000_4c80:
        MOV BL, 8Ch                                     ; 1000:4c80
        CMP AL, BL                                      ; 1000:4c82
        JBE SHORT LAB_1000_4c90                         ; 1000:4c84
        CMP AL, 0C4h                                    ; 1000:4c86
        JBE SHORT LAB_1000_4cae                         ; 1000:4c88
        MOV BL, 0C9h                                    ; 1000:4c8a
        CMP AL, BL                                      ; 1000:4c8c
        JA SHORT LAB_1000_4cae                          ; 1000:4c8e
; 1000:4c90
LAB_1000_4c90:
        SUB BL, AL                                      ; 1000:4c90
        XOR BH, BH                                      ; 1000:4c92
        CMP BYTE PTR DS:[scanner], 2h                   ; 1000:4c94
        JBE SHORT LAB_1000_4ca6                         ; 1000:4c99
        SHR BX, 1h                                      ; 1000:4c9b
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:4c9d
        JBE SHORT LAB_1000_4ca6                         ; 1000:4ca2
        SHR BX, 1h                                      ; 1000:4ca4
; 1000:4ca6
LAB_1000_4ca6:
        SHL BX, 1h                                      ; 1000:4ca6
        MOV SI, WORD PTR CS:[BX + (OFFSET sprite_words)]                ; 1000:4ca8
        RET                                             ; 1000:4cad
; 1000:4cae
LAB_1000_4cae:
        MOV SI, 2837h                                   ; 1000:4cae
        RET                                             ; 1000:4cb1
; 1000:4cb2
sprite_words:
        DB  0B7h, 13h, 0CDh, 13h, 0EBh, 13h, 23h, 14h   ; 1000:4cb2  ......#.
        DB  67h, 14h, 0D1h, 14h, 4Bh, 15h, 0F7h, 15h    ; 1000:4cba  g...K...
        DB  0F7h, 15h, 0F7h, 15h                        ; 1000:4cc2  ....


; ------------------------------------------------------------
; 1000:4cc6
FUN_1000_4cc6:
        MOV AL, BYTE PTR [DI + 17h]                     ; 1000:4cc6
        CMP AL, BYTE PTR DS:[current_side]              ; 1000:4cc9
        JZ SHORT LAB_1000_4cdd                          ; 1000:4ccd
        MOV SI, 12AFh                                   ; 1000:4ccf
        MOV AL, DS:[frame_count]                        ; 1000:4cd2
        AND AL, 1h                                      ; 1000:4cd5
        JZ SHORT LAB_1000_4cea                          ; 1000:4cd7
        MOV SI, 12C5h                                   ; 1000:4cd9
        RET                                             ; 1000:4cdc
; 1000:4cdd
LAB_1000_4cdd:
        MOV SI, 12F1h                                   ; 1000:4cdd
        MOV AL, DS:[frame_count]                        ; 1000:4ce0
        AND AL, 1h                                      ; 1000:4ce3
        JZ SHORT LAB_1000_4cea                          ; 1000:4ce5
        MOV SI, 12DBh                                   ; 1000:4ce7
; 1000:4cea
LAB_1000_4cea:
        RET                                             ; 1000:4cea

; ------------------------------------------------------------
; 1000:4ceb
FUN_1000_4ceb:
        MOV AL, 0                                       ; 1000:4ceb
        MOV DI, 9014h                                   ; 1000:4ced
; 1000:4cf0
LAB_1000_4cf0:
        PUSH AX                                         ; 1000:4cf0
        MOV AH, BYTE PTR [DI + 0Dh]                     ; 1000:4cf1
        AND AH, AH                                      ; 1000:4cf4
        JZ SHORT LAB_1000_4d75                          ; 1000:4cf6
        CMP AH, 4h                                      ; 1000:4cf8
        JZ SHORT LAB_1000_4d14                          ; 1000:4cfb
        MOV SI, 262Dh                                   ; 1000:4cfd
        MOV BP, 2821h                                   ; 1000:4d00
        DEC AH                                          ; 1000:4d03
        JZ SHORT LAB_1000_4d34                          ; 1000:4d05
        MOV SI, 2671h                                   ; 1000:4d07
        DEC AH                                          ; 1000:4d0a
        JZ SHORT LAB_1000_4d34                          ; 1000:4d0c
        MOV SI, 26F3h                                   ; 1000:4d0e
        JMP SHORT LAB_1000_4d34                         ; 1000:4d11
; 1000:4d13
        DB  90h                                         ; 1000:4d13  .

; 1000:4d14
LAB_1000_4d14:
        CMP AL, BYTE PTR DS:[current_side]              ; 1000:4d14
        JNZ SHORT LAB_1000_4d3a                         ; 1000:4d18
        MOV BP, 1D0Bh                                   ; 1000:4d1a
        MOV SI, 1913h                                   ; 1000:4d1d
        CMP BYTE PTR DS:[scanner], 2h                   ; 1000:4d20
        JBE SHORT LAB_1000_4d34                         ; 1000:4d25
        MOV SI, 1C0Bh                                   ; 1000:4d27
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:4d2a
        JBE SHORT LAB_1000_4d34                         ; 1000:4d2f
        MOV SI, 1CDFh                                   ; 1000:4d31
; 1000:4d34
LAB_1000_4d34:
        CALL FUN_1000_535f                              ; 1000:4d34
        JMP SHORT LAB_1000_4d75                         ; 1000:4d37
; 1000:4d39
        DB  90h                                         ; 1000:4d39  .

; 1000:4d3a
LAB_1000_4d3a:
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:4d3a
        JA SHORT LAB_1000_4d65                          ; 1000:4d3f
        MOV BP, 1D13h                                   ; 1000:4d41
        MOV SI, 1A8Fh                                   ; 1000:4d44
        CMP BYTE PTR DS:[scanner], 2h                   ; 1000:4d47
        JBE SHORT LAB_1000_4d5b                         ; 1000:4d4c
        MOV SI, 1C75h                                   ; 1000:4d4e
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:4d51
        JBE SHORT LAB_1000_4d5b                         ; 1000:4d56
        MOV SI, 1CF5h                                   ; 1000:4d58
; 1000:4d5b
LAB_1000_4d5b:
        CALL FUN_1000_535f                              ; 1000:4d5b
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:4d5e
        JZ SHORT LAB_1000_4d75                          ; 1000:4d63
; 1000:4d65
LAB_1000_4d65:
        POP AX                                          ; 1000:4d65
        PUSH AX                                         ; 1000:4d66
        MOV AH, 1Eh                                     ; 1000:4d67
        MUL AH                                          ; 1000:4d69
        MOV SI, 1EBh                                    ; 1000:4d6b
        ADD SI, AX                                      ; 1000:4d6e
        MOV BP, SI                                      ; 1000:4d70
        CALL FUN_1000_535f                              ; 1000:4d72
; 1000:4d75
LAB_1000_4d75:
        ADD DI, 0Eh                                     ; 1000:4d75
        POP AX                                          ; 1000:4d78
        INC AL                                          ; 1000:4d79
        CMP AL, 4h                                      ; 1000:4d7b
        JNC SHORT LAB_1000_4d82                         ; 1000:4d7d
        JMP NEAR PTR LAB_1000_4cf0                      ; 1000:4d7f
; 1000:4d82
LAB_1000_4d82:
        RET                                             ; 1000:4d82

; ------------------------------------------------------------
; 1000:4d83
FUN_1000_4d83:
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:4d83
        CALL FUN_1000_3225                              ; 1000:4d87
; 1000:4d8a
LAB_1000_4d8a:
        PUSH CX                                         ; 1000:4d8a
        MOV AL, DS:[current_side]                       ; 1000:4d8b
        AND AL, 3h                                      ; 1000:4d8e
        MOV AH, 80h                                     ; 1000:4d90
        JZ SHORT LAB_1000_4da2                          ; 1000:4d92
        MOV AH, 40h                                     ; 1000:4d94
        DEC AL                                          ; 1000:4d96
        JZ SHORT LAB_1000_4da2                          ; 1000:4d98
        MOV AH, 20h                                     ; 1000:4d9a
        DEC AL                                          ; 1000:4d9c
        JZ SHORT LAB_1000_4da2                          ; 1000:4d9e
        MOV AH, 10h                                     ; 1000:4da0
; 1000:4da2
LAB_1000_4da2:
        AND AH, BYTE PTR [DI]                           ; 1000:4da2
        JZ SHORT LAB_1000_4e25                          ; 1000:4da4
        MOV AL, BYTE PTR [DI]                           ; 1000:4da6
        AND AL, 0Fh                                     ; 1000:4da8
        JNZ SHORT LAB_1000_4dcd                         ; 1000:4daa
        CMP BYTE PTR [DI + 6h], 6h                      ; 1000:4dac
        JA SHORT LAB_1000_4dbb                          ; 1000:4db0
        MOV BP, 20A7h                                   ; 1000:4db2
        MOV SI, 206Fh                                   ; 1000:4db5
        JMP SHORT LAB_1000_4e22                         ; 1000:4db8
; 1000:4dba
        DB  90h                                         ; 1000:4dba  .

; 1000:4dbb
LAB_1000_4dbb:
        MOV BP, 283Fh                                   ; 1000:4dbb
        MOV SI, 1FFFh                                   ; 1000:4dbe
        CMP BYTE PTR [DI + 6h], 0Ch                     ; 1000:4dc1
        JA SHORT LAB_1000_4dca                          ; 1000:4dc5
        MOV SI, 2037h                                   ; 1000:4dc7
; 1000:4dca
LAB_1000_4dca:
        JMP SHORT LAB_1000_4e22                         ; 1000:4dca
; 1000:4dcc
        DB  90h                                         ; 1000:4dcc  .

; 1000:4dcd
LAB_1000_4dcd:
        CMP AL, 0Fh                                     ; 1000:4dcd
        JNZ SHORT LAB_1000_4de4                         ; 1000:4dcf
        MOV BP, 2837h                                   ; 1000:4dd1
        MOV SI, 2837h                                   ; 1000:4dd4
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:4dd7
        JA SHORT LAB_1000_4e22                          ; 1000:4ddc
        MOV SI, 242Dh                                   ; 1000:4dde
        JMP SHORT LAB_1000_4e22                         ; 1000:4de1
; 1000:4de3
        DB  90h                                         ; 1000:4de3  .

; 1000:4de4
LAB_1000_4de4:
        MOV SI, 2837h                                   ; 1000:4de4
        MOV BP, 2837h                                   ; 1000:4de7
        TEST BYTE PTR [DI + 6h], 0FFh                   ; 1000:4dea
        JNZ SHORT LAB_1000_4e22                         ; 1000:4dee
; AND AX, WORD PTR 0Fh  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 0Fh, 00h                               ; 1000:4df0
        MOV BX, OFFSET sprite_pairs                                   ; 1000:4df3
        ADD BX, AX                                      ; 1000:4df6
        ADD BX, AX                                      ; 1000:4df8
        ADD BX, AX                                      ; 1000:4dfa
        ADD BX, AX                                      ; 1000:4dfc
        MOV SI, WORD PTR CS:[BX]                        ; 1000:4dfe
        MOV BP, WORD PTR CS:[BX + 2h]                   ; 1000:4e01
        CALL FUN_1000_4e30                              ; 1000:4e05
        CALL FUN_1000_535f                              ; 1000:4e08
        CMP BYTE PTR [DI + 0Ah], 0FFh                   ; 1000:4e0b
        JZ SHORT LAB_1000_4e25                          ; 1000:4e0f
        MOV AL, DS:[current_side]                       ; 1000:4e11
        CMP AL, BYTE PTR [DI + 0Ah]                     ; 1000:4e14
        MOV SI, 170Dh                                   ; 1000:4e17
        MOV BP, 2837h                                   ; 1000:4e1a
        JNZ SHORT LAB_1000_4e22                         ; 1000:4e1d
        MOV SI, 16B7h                                   ; 1000:4e1f
; 1000:4e22
LAB_1000_4e22:
        CALL FUN_1000_535f                              ; 1000:4e22
; 1000:4e25
LAB_1000_4e25:
        POP CX                                          ; 1000:4e25
        ADD DI, 0Bh                                     ; 1000:4e26
        DEC CX                                          ; 1000:4e29
        JZ SHORT LAB_1000_4e2f                          ; 1000:4e2a
        JMP NEAR PTR LAB_1000_4d8a                      ; 1000:4e2c
; 1000:4e2f
LAB_1000_4e2f:
        RET                                             ; 1000:4e2f

; ------------------------------------------------------------
; 1000:4e30
FUN_1000_4e30:
        CMP SI, 0                                       ; 1000:4e30
        JNZ SHORT LAB_1000_4e65                         ; 1000:4e33
        MOV AL, BYTE PTR [DI + 9h]                      ; 1000:4e35
        MOV SI, 2465h                                   ; 1000:4e38
        CMP AL, 0Ah                                     ; 1000:4e3b
        JC SHORT LAB_1000_4e65                          ; 1000:4e3d
        MOV SI, 246Dh                                   ; 1000:4e3f
        CMP AL, 19h                                     ; 1000:4e42
        JC SHORT LAB_1000_4e65                          ; 1000:4e44
        MOV SI, 2483h                                   ; 1000:4e46
        CMP AL, 32h                                     ; 1000:4e49
        JC SHORT LAB_1000_4e65                          ; 1000:4e4b
        MOV SI, 24A1h                                   ; 1000:4e4d
        CMP AL, 4Bh                                     ; 1000:4e50
        JC SHORT LAB_1000_4e65                          ; 1000:4e52
        MOV SI, 24D9h                                   ; 1000:4e54
        CMP AL, 64h                                     ; 1000:4e57
        JC SHORT LAB_1000_4e65                          ; 1000:4e59
        MOV SI, 251Dh                                   ; 1000:4e5b
        CMP AL, 7Dh                                     ; 1000:4e5e
        JC SHORT LAB_1000_4e65                          ; 1000:4e60
        MOV SI, 2587h                                   ; 1000:4e62
; 1000:4e65
LAB_1000_4e65:
        RET                                             ; 1000:4e65
; 1000:4e66
sprite_pairs:
        DB  0FFh, 1Fh, 3Fh, 28h, 0C5h, 20h, 43h, 28h    ; 1000:4e66  ..?(. C(
        DB  0FDh, 20h, 43h, 28h, 35h, 21h, 43h, 28h     ; 1000:4e6e  . C(5!C(
        DB  6Dh, 21h, 43h, 28h, 0A5h, 21h, 43h, 28h     ; 1000:4e76  m!C(.!C(
        DB  0DDh, 21h, 43h, 28h, 15h, 22h, 43h, 28h     ; 1000:4e7e  .!C(."C(
        DB  4Dh, 22h, 43h, 28h, 4Dh, 22h, 43h, 28h      ; 1000:4e86  M"C(M"C(
        DB  85h, 22h, 3Bh, 28h, 0EFh, 22h, 3Bh, 28h     ; 1000:4e8e  .";(.";(
        DB  59h, 23h, 3Bh, 28h, 0C3h, 23h, 3Bh, 28h     ; 1000:4e96  Y#;(.#;(
        DB  00h, 00h, 43h, 28h, 2Dh, 24h, 37h, 28h      ; 1000:4e9e  ..C(-$7(


; ------------------------------------------------------------
; 1000:4ea6
FUN_1000_4ea6:
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:4ea6
        JBE SHORT LAB_1000_4eae                         ; 1000:4eab
        RET                                             ; 1000:4ead
; 1000:4eae
LAB_1000_4eae:
        MOV AL, 0                                       ; 1000:4eae
        MOV DI, 904Ch                                   ; 1000:4eb0
; 1000:4eb3
LAB_1000_4eb3:
        MOV CX, 14h                                     ; 1000:4eb3
; 1000:4eb6
LAB_1000_4eb6:
        CMP BYTE PTR [DI], 0                            ; 1000:4eb6
        JZ SHORT LAB_1000_4ede                          ; 1000:4eb9
        CMP AL, BYTE PTR DS:[current_side]              ; 1000:4ebb
        MOV SI, 18A3h                                   ; 1000:4ebf
        JZ SHORT LAB_1000_4ec7                          ; 1000:4ec2
        MOV SI, 18C1h                                   ; 1000:4ec4
; 1000:4ec7
LAB_1000_4ec7:
        CMP BYTE PTR [DI], 2h                           ; 1000:4ec7
        JA SHORT LAB_1000_4ed4                          ; 1000:4eca
        MOV SI, 18D7h                                   ; 1000:4ecc
        JZ SHORT LAB_1000_4ed4                          ; 1000:4ecf
        MOV SI, 18F5h                                   ; 1000:4ed1
; 1000:4ed4
LAB_1000_4ed4:
        PUSH AX                                         ; 1000:4ed4
        PUSH CX                                         ; 1000:4ed5
        MOV BP, 2837h                                   ; 1000:4ed6
        CALL FUN_1000_535f                              ; 1000:4ed9
        POP CX                                          ; 1000:4edc
        POP AX                                          ; 1000:4edd
; 1000:4ede
LAB_1000_4ede:
        ADD DI, 8h                                      ; 1000:4ede
        LOOP LAB_1000_4eb6                              ; 1000:4ee1
        INC AL                                          ; 1000:4ee3
        CMP AL, 4h                                      ; 1000:4ee5
        JC SHORT LAB_1000_4eb3                          ; 1000:4ee7
        RET                                             ; 1000:4ee9

; ------------------------------------------------------------
; 1000:4eea
FUN_1000_4eea:
        CALL pick_ptr                                   ; 1000:4eea
        ; ptr table -> 1000:4ef5  [ptr] 1000:8c64 1000:8d50 1000:8e3c 1000:8f28
; 1000:4eed
        DB  64h, 8Ch, 50h, 8Dh, 3Ch, 8Eh, 28h, 8Fh      ; 1000:4eed  d.P.<.(.

; 1000:4ef5
LAB_1000_4ef5:
        MOV DI, BX                                      ; 1000:4ef5
        MOV CX, 0                                       ; 1000:4ef7
; 1000:4efa
LAB_1000_4efa:
        PUSH CX                                         ; 1000:4efa
        MOV SI, 2837h                                   ; 1000:4efb
        CALL FUN_1000_51dd                              ; 1000:4efe
        JZ SHORT LAB_1000_4f63                          ; 1000:4f01
        CALL thunk_FUN_1000_1ec1                        ; 1000:4f03
        MOV AL, BYTE PTR [BX]                           ; 1000:4f06
        AND AL, 0C0h                                    ; 1000:4f08
        CMP AL, 40h                                     ; 1000:4f0a
        JNZ SHORT LAB_1000_4f15                         ; 1000:4f0c
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:4f0e
        JNZ SHORT LAB_1000_4f43                         ; 1000:4f13
; 1000:4f15
LAB_1000_4f15:
        MOV DL, BYTE PTR [DI + 0Ah]                     ; 1000:4f15
        MOV AX, 1Eh                                     ; 1000:4f18
        AND DL, 0Fh                                     ; 1000:4f1b
        MUL DL                                          ; 1000:4f1e
        MOV SI, 97Bh                                    ; 1000:4f20
        ADD SI, AX                                      ; 1000:4f23
        MOV BP, 2843h                                   ; 1000:4f25
        CALL FUN_1000_535f                              ; 1000:4f28
        CALL thunk_FUN_1000_1ec1                        ; 1000:4f2b
        MOV AL, BYTE PTR [BX]                           ; 1000:4f2e
        AND AL, 0C0h                                    ; 1000:4f30
        JZ SHORT LAB_1000_4f66                          ; 1000:4f32
        CMP AL, 80h                                     ; 1000:4f34
        JZ SHORT LAB_1000_4f53                          ; 1000:4f36
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:4f38
        JZ SHORT LAB_1000_4f66                          ; 1000:4f3d
        CMP AL, 0C0h                                    ; 1000:4f3f
        JZ SHORT LAB_1000_4f53                          ; 1000:4f41
; 1000:4f43
LAB_1000_4f43:
        POP CX                                          ; 1000:4f43
        PUSH CX                                         ; 1000:4f44
        MOV AL, 0Ch                                     ; 1000:4f45
        MUL CL                                          ; 1000:4f47
        MOV SI, 263h                                    ; 1000:4f49
        ADD SI, AX                                      ; 1000:4f4c
        MOV BP, SI                                      ; 1000:4f4e
        JMP SHORT LAB_1000_4f63                         ; 1000:4f50
; 1000:4f52
        DB  90h                                         ; 1000:4f52  .

; 1000:4f53
LAB_1000_4f53:
        CMP BYTE PTR DS:[scanner], 7h                   ; 1000:4f53
        MOV AL, 0                                       ; 1000:4f58
        JZ SHORT LAB_1000_4f43                          ; 1000:4f5a
        POP AX                                          ; 1000:4f5c
        PUSH AX                                         ; 1000:4f5d
        CALL FUN_1000_52a4                              ; 1000:4f5e
        JMP SHORT LAB_1000_4f66                         ; 1000:4f61
; 1000:4f63
LAB_1000_4f63:
        CALL FUN_1000_535f                              ; 1000:4f63
; 1000:4f66
LAB_1000_4f66:
        MOV AL, BYTE PTR [DI]                           ; 1000:4f66
        TEST AL, 80h                                    ; 1000:4f68
        JZ SHORT LAB_1000_4f7f                          ; 1000:4f6a
        TEST AL, 20h                                    ; 1000:4f6c
        JZ SHORT LAB_1000_4f7f                          ; 1000:4f6e
        TEST BYTE PTR [DI + 19h], 80h                   ; 1000:4f70
        JNZ SHORT LAB_1000_4f7f                         ; 1000:4f74
        MOV SI, 1763h                                   ; 1000:4f76
        MOV BP, 2837h                                   ; 1000:4f79
        CALL FUN_1000_535f                              ; 1000:4f7c
; 1000:4f7f
LAB_1000_4f7f:
        ADD DI, 3Bh                                     ; 1000:4f7f
        POP CX                                          ; 1000:4f82
        INC CL                                          ; 1000:4f83
        CMP CL, 4h                                      ; 1000:4f85
        JZ SHORT LAB_1000_4f8d                          ; 1000:4f88
        JMP NEAR PTR LAB_1000_4efa                      ; 1000:4f8a
; 1000:4f8d
LAB_1000_4f8d:
        RET                                             ; 1000:4f8d

; ------------------------------------------------------------
; 1000:4f8e
FUN_1000_4f8e:
        MOV DI, ships                                   ; 1000:4f8e
        MOV CX, 10h                                     ; 1000:4f91
; 1000:4f94
LAB_1000_4f94:
        MOV AL, DS:[current_side]                       ; 1000:4f94
        CMP AL, BYTE PTR [DI + 17h]                     ; 1000:4f97
        JNZ SHORT LAB_1000_4f9f                         ; 1000:4f9a
        JMP SHORT LAB_1000_501c                         ; 1000:4f9c
; 1000:4f9e
        DB  90h                                         ; 1000:4f9e  .

; 1000:4f9f
LAB_1000_4f9f:
        PUSH CX                                         ; 1000:4f9f
        MOV SI, 2837h                                   ; 1000:4fa0
        CALL FUN_1000_51dd                              ; 1000:4fa3
        JZ SHORT LAB_1000_4fff                          ; 1000:4fa6
        CMP BYTE PTR DS:[scanner], 7h                   ; 1000:4fa8
        JZ SHORT LAB_1000_501b                          ; 1000:4fad
        TEST BYTE PTR [DI + 19h], 0F0h                  ; 1000:4faf
        JNZ SHORT LAB_1000_4fbb                         ; 1000:4fb3
        MOV AL, BYTE PTR [DI]                           ; 1000:4fb5
        TEST AL, 10h                                    ; 1000:4fb7
        JNZ SHORT LAB_1000_501b                         ; 1000:4fb9
; 1000:4fbb
LAB_1000_4fbb:
        MOV SI, 2837h                                   ; 1000:4fbb
        MOV BP, 2837h                                   ; 1000:4fbe
        CMP WORD PTR [DI + 8h], WORD PTR 3E8h           ; 1000:4fc1
        JA SHORT LAB_1000_4fcf                          ; 1000:4fc6
        TEST BYTE PTR DS:[frame_count], 2h              ; 1000:4fc8
        JNZ SHORT LAB_1000_4ffc                         ; 1000:4fcd
; 1000:4fcf
LAB_1000_4fcf:
        TEST BYTE PTR [DI], 44h                         ; 1000:4fcf
        JNZ SHORT LAB_1000_501b                         ; 1000:4fd2
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:4fd4
        JZ SHORT LAB_1000_4fec                          ; 1000:4fd9
        MOV DL, BYTE PTR [DI + 17h]                     ; 1000:4fdb
        MOV AL, 0Ch                                     ; 1000:4fde
        MUL DL                                          ; 1000:4fe0
        MOV SI, 1BBh                                    ; 1000:4fe2
        ADD SI, AX                                      ; 1000:4fe5
        MOV BP, SI                                      ; 1000:4fe7
        JMP SHORT LAB_1000_4ffc                         ; 1000:4fe9
; 1000:4feb
        DB  90h                                         ; 1000:4feb  .

; 1000:4fec
LAB_1000_4fec:
        MOV DL, BYTE PTR [DI + 0Ah]                     ; 1000:4fec
        MOV AX, 1Eh                                     ; 1000:4fef
        AND DL, 0Fh                                     ; 1000:4ff2
        MUL DL                                          ; 1000:4ff5
        MOV SI, 0B5Bh                                   ; 1000:4ff7
        ADD SI, AX                                      ; 1000:4ffa
; 1000:4ffc
LAB_1000_4ffc:
        MOV BP, 283Bh                                   ; 1000:4ffc
; 1000:4fff
LAB_1000_4fff:
        CALL FUN_1000_535f                              ; 1000:4fff
        MOV AL, BYTE PTR [DI]                           ; 1000:5002
        TEST AL, 80h                                    ; 1000:5004
        JZ SHORT LAB_1000_501b                          ; 1000:5006
        TEST AL, 20h                                    ; 1000:5008
        JZ SHORT LAB_1000_501b                          ; 1000:500a
        TEST BYTE PTR [DI + 19h], 80h                   ; 1000:500c
        JNZ SHORT LAB_1000_501b                         ; 1000:5010
        MOV SI, 1763h                                   ; 1000:5012
        MOV BP, 2837h                                   ; 1000:5015
        CALL FUN_1000_535f                              ; 1000:5018
; 1000:501b
LAB_1000_501b:
        POP CX                                          ; 1000:501b
; 1000:501c
LAB_1000_501c:
        ADD DI, 3Bh                                     ; 1000:501c
        DEC CX                                          ; 1000:501f
        JZ SHORT LAB_1000_5025                          ; 1000:5020
        JMP NEAR PTR LAB_1000_4f94                      ; 1000:5022
; 1000:5025
LAB_1000_5025:
        RET                                             ; 1000:5025

; ------------------------------------------------------------
; 1000:5026
FUN_1000_5026:
        CMP BYTE PTR DS:[scanner], 4h                   ; 1000:5026
        JA SHORT LAB_1000_5057                          ; 1000:502b
        MOV DI, 0A08Ch                                  ; 1000:502d
        MOV CX, 30h                                     ; 1000:5030
; 1000:5033
LAB_1000_5033:
        CMP BYTE PTR [DI], 0                            ; 1000:5033
        JZ SHORT LAB_1000_5052                          ; 1000:5036
        MOV AL, DS:[frame_count]                        ; 1000:5038
        SHR AL, 1h                                      ; 1000:503b
        XOR AL, BYTE PTR [DI]                           ; 1000:503d
        MOV SI, 17F3h                                   ; 1000:503f
        AND AL, 7h                                      ; 1000:5042
        MOV AH, 16h                                     ; 1000:5044
        MUL AH                                          ; 1000:5046
        ADD SI, AX                                      ; 1000:5048
        MOV BP, 2837h                                   ; 1000:504a
        PUSH CX                                         ; 1000:504d
        CALL FUN_1000_535f                              ; 1000:504e
        POP CX                                          ; 1000:5051
; 1000:5052
LAB_1000_5052:
        ADD DI, 7h                                      ; 1000:5052
        LOOP LAB_1000_5033                              ; 1000:5055
; 1000:5057
LAB_1000_5057:
        RET                                             ; 1000:5057

; ------------------------------------------------------------
; 1000:5058
FUN_1000_5058:
        MOV DI, 8A8Ch                                   ; 1000:5058
        MOV CX, 0                                       ; 1000:505b
; 1000:505e
LAB_1000_505e:
        PUSH CX                                         ; 1000:505e
        MOV SI, 2C3h                                    ; 1000:505f
        MOV AL, BYTE PTR [DI]                           ; 1000:5062
        AND AL, 3h                                      ; 1000:5064
        JZ SHORT LAB_1000_5089                          ; 1000:5066
        DEC AL                                          ; 1000:5068
        MOV SI, 373h                                    ; 1000:506a
        JZ SHORT LAB_1000_5089                          ; 1000:506d
        MOV SI, 423h                                    ; 1000:506f
        MOV BX, WORD PTR DS:[0A297h]                    ; 1000:5072
        CMP WORD PTR [BX + 8h], WORD PTR 0BB8h          ; 1000:5076
        JC SHORT LAB_1000_5089                          ; 1000:507b
        CMP BYTE PTR [BX + 0Eh], 14h                    ; 1000:507d
        JNC SHORT LAB_1000_5089                         ; 1000:5081
        MOV SI, 2837h                                   ; 1000:5083
        JMP SHORT LAB_1000_5096                         ; 1000:5086
; 1000:5088
        DB  90h                                         ; 1000:5088  .

; 1000:5089
LAB_1000_5089:
        MOV AL, DS:[frame_count]                        ; 1000:5089
        ADD AL, CL                                      ; 1000:508c
        AND AL, 3h                                      ; 1000:508e
        MOV AH, 2Ch                                     ; 1000:5090
        MUL AH                                          ; 1000:5092
        ADD SI, AX                                      ; 1000:5094
; 1000:5096
LAB_1000_5096:
        MOV BP, 2837h                                   ; 1000:5096
        CALL FUN_1000_535f                              ; 1000:5099
        ADD DI, 3Bh                                     ; 1000:509c
        POP CX                                          ; 1000:509f
        INC CL                                          ; 1000:50a0
        CMP CL, BYTE PTR DS:[extra_record_count]        ; 1000:50a2
        JNZ SHORT LAB_1000_505e                         ; 1000:50a6
        RET                                             ; 1000:50a8

; ------------------------------------------------------------
; 1000:50a9
FUN_1000_50a9:
        MOV AL, DS:[current_side]                       ; 1000:50a9
        XOR AH, AH                                      ; 1000:50ac
        MOV SI, 28h                                     ; 1000:50ae
        MUL SI                                          ; 1000:50b1
        MOV SI, AX                                      ; 1000:50b3
        ADD SI, WORD PTR 89ECh                          ; 1000:50b5
        LODSB                                           ; 1000:50b9
        CMP AL, 0                                       ; 1000:50ba
        JZ SHORT LAB_1000_50e4                          ; 1000:50bc
        MOV CX, 8h                                      ; 1000:50be
        MOV DX, 0B0h                                    ; 1000:50c1
        CALL FUN_1000_5669                              ; 1000:50c4
        LODSB                                           ; 1000:50c7
; 1000:50c8
LAB_1000_50c8:
        LODSB                                           ; 1000:50c8
        CMP AL, 0                                       ; 1000:50c9
        JZ SHORT LAB_1000_50d4                          ; 1000:50cb
        MOV AH, 1h                                      ; 1000:50cd
        CALL FUN_1000_557b                              ; 1000:50cf
        JMP SHORT LAB_1000_50c8                         ; 1000:50d2
; 1000:50d4
LAB_1000_50d4:
        MOV AL, 7Fh                                     ; 1000:50d4
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:50d6
        JZ SHORT LAB_1000_50df                          ; 1000:50db
        MOV AL, 20h                                     ; 1000:50dd
; 1000:50df
LAB_1000_50df:
        MOV AH, 1h                                      ; 1000:50df
        CALL FUN_1000_557b                              ; 1000:50e1
; 1000:50e4
LAB_1000_50e4:
        MOV SI, 0A29Eh                                  ; 1000:50e4
        LODSB                                           ; 1000:50e7
        CMP AL, 0                                       ; 1000:50e8
        JZ SHORT LAB_1000_5101                          ; 1000:50ea
        MOV CX, 8h                                      ; 1000:50ec
        MOV DX, 0B8h                                    ; 1000:50ef
        CALL FUN_1000_5669                              ; 1000:50f2
; 1000:50f5
LAB_1000_50f5:
        LODSB                                           ; 1000:50f5
        CMP AL, 0                                       ; 1000:50f6
        JZ SHORT LAB_1000_5101                          ; 1000:50f8
        MOV AH, 2h                                      ; 1000:50fa
        CALL FUN_1000_557b                              ; 1000:50fc
        JMP SHORT LAB_1000_50f5                         ; 1000:50ff
; 1000:5101
LAB_1000_5101:
        RET                                             ; 1000:5101

; ------------------------------------------------------------
; 1000:5102
FUN_1000_5102:
        CALL FUN_1000_5188                              ; 1000:5102
        call_script _script_5108                        ; 1000:5105

; 1000:511a
LAB_1000_511a:
        RET                                             ; 1000:511a

; ------------------------------------------------------------
; 1000:511b
FUN_1000_511b:
        TEST BYTE PTR DS:[pause_mask], 0FFh             ; 1000:511b
        JNZ SHORT LAB_1000_5123                         ; 1000:5120
        RET                                             ; 1000:5122
; 1000:5123
LAB_1000_5123:
        TEST BYTE PTR DS:[pause_mask], 80h              ; 1000:5123
        JZ SHORT LAB_1000_5168                          ; 1000:5128
        CALL FUN_1000_5188                              ; 1000:512a
        call_script _script_5130                        ; 1000:512d

; 1000:5141
LAB_1000_5141:
        CMP BYTE PTR DS:[demo_flag], 1h                 ; 1000:5141
        JZ SHORT LAB_1000_5167                          ; 1000:5146
        call_script _script_514b                        ; 1000:5148

; 1000:5167
LAB_1000_5167:
        RET                                             ; 1000:5167
; 1000:5168
LAB_1000_5168:
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:5168
        JZ SHORT LAB_1000_5187                          ; 1000:516d
        CALL FUN_1000_5188                              ; 1000:516f
        call_script _script_5175                        ; 1000:5172

; 1000:5187
LAB_1000_5187:
        RET                                             ; 1000:5187

; ------------------------------------------------------------
; 1000:5188
FUN_1000_5188:
        call_script _script_518b                        ; 1000:5188

; 1000:51dc
LAB_1000_51dc:
        RET                                             ; 1000:51dc

; ------------------------------------------------------------
; 1000:51dd
FUN_1000_51dd:
        MOV AL, BYTE PTR [DI]                           ; 1000:51dd
        TEST AL, 80h                                    ; 1000:51df
        JNZ SHORT LAB_1000_5235                         ; 1000:51e1
        MOV BP, 2837h                                   ; 1000:51e3
        AND AL, AL                                      ; 1000:51e6
        JZ SHORT LAB_1000_5233                          ; 1000:51e8
        MOV SI, 262Dh                                   ; 1000:51ea
        MOV BP, 2821h                                   ; 1000:51ed
        DEC AL                                          ; 1000:51f0
        JZ SHORT LAB_1000_5233                          ; 1000:51f2
        DEC AL                                          ; 1000:51f4
        JZ SHORT LAB_1000_5233                          ; 1000:51f6
        MOV SI, 260Fh                                   ; 1000:51f8
        DEC AL                                          ; 1000:51fb
        JZ SHORT LAB_1000_5233                          ; 1000:51fd
        MOV BP, 2819h                                   ; 1000:51ff
        DEC AL                                          ; 1000:5202
        JZ SHORT LAB_1000_5233                          ; 1000:5204
        MOV SI, 25F9h                                   ; 1000:5206
        DEC AL                                          ; 1000:5209
        JZ SHORT LAB_1000_5233                          ; 1000:520b
        DEC AL                                          ; 1000:520d
        JZ SHORT LAB_1000_5233                          ; 1000:520f
        MOV BP, 2815h                                   ; 1000:5211
        MOV SI, 25F1h                                   ; 1000:5214
        DEC AL                                          ; 1000:5217
        JZ SHORT LAB_1000_5233                          ; 1000:5219
        DEC AL                                          ; 1000:521b
        JZ SHORT LAB_1000_5233                          ; 1000:521d
        MOV SI, 260Fh                                   ; 1000:521f
        MOV BP, 2819h                                   ; 1000:5222
        DEC AL                                          ; 1000:5225
        JZ SHORT LAB_1000_5233                          ; 1000:5227
        DEC AL                                          ; 1000:5229
        JZ SHORT LAB_1000_5233                          ; 1000:522b
        MOV BP, 20A7h                                   ; 1000:522d
        MOV SI, 206Fh                                   ; 1000:5230
; 1000:5233
LAB_1000_5233:
        XOR AL, AL                                      ; 1000:5233
; 1000:5235
LAB_1000_5235:
        RET                                             ; 1000:5235

; ------------------------------------------------------------
; 1000:5236
FUN_1000_5236:
        MOV AL, DS:[scanner]                            ; 1000:5236
        CMP AL, 7h                                      ; 1000:5239
        JNZ SHORT LAB_1000_5259                         ; 1000:523b
        MOV SI, 12Ah                                    ; 1000:523d
        MOV WORD PTR DS:[0A28Bh], 0                     ; 1000:5240
        MOV WORD PTR DS:[0A28Fh], 0                     ; 1000:5246
        MOV WORD PTR DS:[0A28Dh], 3FFFh                 ; 1000:524c
        MOV WORD PTR DS:[0A291h], 3FFFh                 ; 1000:5252
        RET                                             ; 1000:5258
; 1000:5259
LAB_1000_5259:
        CALL thunk_FUN_1000_1ec1                        ; 1000:5259
        TEST BYTE PTR [BX], 10h                         ; 1000:525c
        JZ SHORT LAB_1000_5271                          ; 1000:525f
        CALL pick_ptr                                   ; 1000:5261
        ; ptr table -> 1000:526c  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:5264
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:5264  ..".0.>.

; 1000:526c
LAB_1000_526c:
        MOV SI, BX                                      ; 1000:526c
        JMP SHORT LAB_1000_5276                         ; 1000:526e
; 1000:5270
        DB  90h                                         ; 1000:5270  .

; 1000:5271
LAB_1000_5271:
        MOV AL, BYTE PTR [BX]                           ; 1000:5271
        CALL FUN_1000_2a0c                              ; 1000:5273
; 1000:5276
LAB_1000_5276:
        MOV CL, BYTE PTR DS:[scanner]                   ; 1000:5276
        MOV DX, 64h                                     ; 1000:527a
        SHL DX, CL                                      ; 1000:527d
        MOV BX, WORD PTR [SI + 1h]                      ; 1000:527f
        SUB BX, DX                                      ; 1000:5282
        MOV WORD PTR DS:[0A28Bh], BX                    ; 1000:5284
        ADD BX, DX                                      ; 1000:5288
        ADD BX, DX                                      ; 1000:528a
        DEC BX                                          ; 1000:528c
        MOV WORD PTR DS:[0A28Dh], BX                    ; 1000:528d
        MOV BX, WORD PTR [SI + 3h]                      ; 1000:5291
        SUB BX, DX                                      ; 1000:5294
        MOV WORD PTR DS:[0A28Fh], BX                    ; 1000:5296
        ADD BX, DX                                      ; 1000:529a
        ADD BX, DX                                      ; 1000:529c
        DEC BX                                          ; 1000:529e
        MOV WORD PTR DS:[0A291h], BX                    ; 1000:529f
        RET                                             ; 1000:52a3

; ------------------------------------------------------------
; 1000:52a4
FUN_1000_52a4:
        PUSH AX                                         ; 1000:52a4
        MOV SI, 161h                                    ; 1000:52a5
        MOV BP, SI                                      ; 1000:52a8
        CALL FUN_1000_536e                              ; 1000:52aa
        POP AX                                          ; 1000:52ad
        JNC SHORT LAB_1000_52b1                         ; 1000:52ae
        RET                                             ; 1000:52b0
; 1000:52b1
LAB_1000_52b1:
        ADD SI, 2h                                      ; 1000:52b1
        PUSH CX                                         ; 1000:52b4
        PUSH DX                                         ; 1000:52b5
        MOV AH, 0                                       ; 1000:52b6
        CMP AL, 6h                                      ; 1000:52b8
        JNC SHORT LAB_1000_52ca                         ; 1000:52ba
        INC AH                                          ; 1000:52bc
        CMP AL, 2h                                      ; 1000:52be
        JC SHORT LAB_1000_52ca                          ; 1000:52c0
        INC AH                                          ; 1000:52c2
        CMP AL, 4h                                      ; 1000:52c4
        JNC SHORT LAB_1000_52ca                         ; 1000:52c6
        INC AH                                          ; 1000:52c8
; 1000:52ca
LAB_1000_52ca:
        CMP CX, 14h                                     ; 1000:52ca
        JC SHORT LAB_1000_52f0                          ; 1000:52cd
        CMP CX, WORD PTR 0B4h                           ; 1000:52cf
        JC SHORT LAB_1000_530b                          ; 1000:52d3
        CMP DX, 14h                                     ; 1000:52d5
        JNC SHORT LAB_1000_52df                         ; 1000:52d8
        MOV AH, 2h                                      ; 1000:52da
        JMP SHORT LAB_1000_531f                         ; 1000:52dc
; 1000:52de
        DB  90h                                         ; 1000:52de  .

; 1000:52df
LAB_1000_52df:
        CMP DX, WORD PTR 0B4h                           ; 1000:52df
        JNC SHORT LAB_1000_52eb                         ; 1000:52e3
        AND AH, 2h                                      ; 1000:52e5
        JMP SHORT LAB_1000_531f                         ; 1000:52e8
; 1000:52ea
        DB  90h                                         ; 1000:52ea  .

; 1000:52eb
LAB_1000_52eb:
        MOV AH, 0                                       ; 1000:52eb
        JMP SHORT LAB_1000_531f                         ; 1000:52ed
; 1000:52ef
        DB  90h                                         ; 1000:52ef  .

; 1000:52f0
LAB_1000_52f0:
        CMP DX, 14h                                     ; 1000:52f0
        JNC SHORT LAB_1000_52fa                         ; 1000:52f3
        MOV AH, 3h                                      ; 1000:52f5
        JMP SHORT LAB_1000_531f                         ; 1000:52f7
; 1000:52f9
        DB  90h                                         ; 1000:52f9  .

; 1000:52fa
LAB_1000_52fa:
        CMP DX, WORD PTR 0B4h                           ; 1000:52fa
        JNC SHORT LAB_1000_5306                         ; 1000:52fe
        OR AH, 1h                                       ; 1000:5300
        JMP SHORT LAB_1000_531f                         ; 1000:5303
; 1000:5305
        DB  90h                                         ; 1000:5305  .

; 1000:5306
LAB_1000_5306:
        MOV AH, 1h                                      ; 1000:5306
        JMP SHORT LAB_1000_531f                         ; 1000:5308
; 1000:530a
        DB  90h                                         ; 1000:530a  .

; 1000:530b
LAB_1000_530b:
        CMP DX, 14h                                     ; 1000:530b
        JNC SHORT LAB_1000_5316                         ; 1000:530e
        OR AH, 2h                                       ; 1000:5310
        JMP SHORT LAB_1000_531f                         ; 1000:5313
; 1000:5315
        DB  90h                                         ; 1000:5315  .

; 1000:5316
LAB_1000_5316:
        CMP DX, WORD PTR 0B4h                           ; 1000:5316
        JC SHORT LAB_1000_531f                          ; 1000:531a
        AND AH, 1h                                      ; 1000:531c
; 1000:531f
LAB_1000_531f:
        PUSH AX                                         ; 1000:531f
        ADD CX, 3h                                      ; 1000:5320
        TEST AH, 1h                                     ; 1000:5323
        JZ SHORT LAB_1000_532e                          ; 1000:5326
        ADD SI, 16h                                     ; 1000:5328
        ADD CX, 0Bh                                     ; 1000:532b
; 1000:532e
LAB_1000_532e:
        TEST AH, 2h                                     ; 1000:532e
        JZ SHORT LAB_1000_5339                          ; 1000:5331
        ADD SI, 2Ch                                     ; 1000:5333
        ADD DX, 0Ah                                     ; 1000:5336
; 1000:5339
LAB_1000_5339:
        CALL FUN_1000_54ea                              ; 1000:5339
        POP AX                                          ; 1000:533c
        POP DX                                          ; 1000:533d
        POP CX                                          ; 1000:533e
        MOV SI, 263h                                    ; 1000:533f
        TEST AH, 1h                                     ; 1000:5342
        JZ SHORT LAB_1000_534a                          ; 1000:5345
        ADD CX, 14h                                     ; 1000:5347
; 1000:534a
LAB_1000_534a:
        TEST AH, 2h                                     ; 1000:534a
        JZ SHORT LAB_1000_5352                          ; 1000:534d
        ADD DX, 0Ah                                     ; 1000:534f
; 1000:5352
LAB_1000_5352:
        MOV AH, 0Ch                                     ; 1000:5352
        MUL AH                                          ; 1000:5354
        ADD SI, AX                                      ; 1000:5356
        CALL FUN_1000_54ea                              ; 1000:5358
        RET                                             ; 1000:535b
; 1000:535c
thunk_FUN_1000_1ec1:
        JMP NEAR PTR FUN_1000_1ec1                      ; 1000:535c

; ------------------------------------------------------------
; 1000:535f
FUN_1000_535f:
        CALL FUN_1000_536e                              ; 1000:535f
        JC SHORT LAB_1000_536d                          ; 1000:5362
        CMP SI, WORD PTR 2837h                          ; 1000:5364
        JZ SHORT LAB_1000_536d                          ; 1000:5368
        CALL FUN_1000_54ea                              ; 1000:536a
; 1000:536d
LAB_1000_536d:
        RET                                             ; 1000:536d

; ------------------------------------------------------------
; 1000:536e
FUN_1000_536e:
        MOV AL, BYTE PTR [DI + 5h]                      ; 1000:536e
        CMP AL, BYTE PTR DS:[0A360h]                    ; 1000:5371
        STC                                             ; 1000:5375
        JNZ SHORT LAB_1000_53ee                         ; 1000:5376
        MOV DX, WORD PTR DS:[0A28Bh]                    ; 1000:5378
        MOV CX, WORD PTR DS:[0A28Dh]                    ; 1000:537c
        MOV BX, WORD PTR [DI + 1h]                      ; 1000:5380
        CALL FUN_1000_53ef                              ; 1000:5383
        JC SHORT LAB_1000_53ee                          ; 1000:5386
        MOV DX, WORD PTR DS:[0A28Fh]                    ; 1000:5388
        MOV CX, WORD PTR DS:[0A291h]                    ; 1000:538c
        MOV BX, WORD PTR [DI + 3h]                      ; 1000:5390
        CALL FUN_1000_53ef                              ; 1000:5393
        JC SHORT LAB_1000_53ee                          ; 1000:5396
        MOV DX, WORD PTR DS:[0A291h]                    ; 1000:5398
        SUB DX, WORD PTR [DI + 3h]                      ; 1000:539c
        MOV CL, BYTE PTR DS:[scanner]                   ; 1000:539f
        CMP CL, 7h                                      ; 1000:53a3
        JNZ SHORT LAB_1000_53c2                         ; 1000:53a6
        MOV CX, 53h                                     ; 1000:53a8
        MOV AX, DX                                      ; 1000:53ab
        MOV DX, 0                                       ; 1000:53ad
        DIV CX                                          ; 1000:53b0
        PUSH AX                                         ; 1000:53b2
        MOV AX, WORD PTR [DI + 1h]                      ; 1000:53b3
        MOV DX, 0                                       ; 1000:53b6
        DIV CX                                          ; 1000:53b9
        MOV CX, AX                                      ; 1000:53bb
        POP DX                                          ; 1000:53bd
        MOV SI, BP                                      ; 1000:53be
        JMP SHORT LAB_1000_53d8                         ; 1000:53c0
; 1000:53c2
LAB_1000_53c2:
        SHR DX, CL                                      ; 1000:53c2
        MOV BX, WORD PTR [DI + 1h]                      ; 1000:53c4
        SUB BX, WORD PTR DS:[0A28Bh]                    ; 1000:53c7
        SHR BX, CL                                      ; 1000:53cb
        MOV CX, BX                                      ; 1000:53cd
        CMP BYTE PTR DS:[scanner], 5h                   ; 1000:53cf
        JC SHORT LAB_1000_53d8                          ; 1000:53d4
        MOV SI, BP                                      ; 1000:53d6
; 1000:53d8
LAB_1000_53d8:
        MOV AL, BYTE PTR [SI]                           ; 1000:53d8
        XOR AH, AH                                      ; 1000:53da
        SHR AX, 1h                                      ; 1000:53dc
        ADD CX, 10h                                     ; 1000:53de
        SUB CX, AX                                      ; 1000:53e1
        MOV AL, BYTE PTR [SI + 1h]                      ; 1000:53e3
        SHR AX, 1h                                      ; 1000:53e6
        ADD DX, 10h                                     ; 1000:53e8
        SUB DX, AX                                      ; 1000:53eb
        CLC                                             ; 1000:53ed
; 1000:53ee
LAB_1000_53ee:
        RET                                             ; 1000:53ee

; ------------------------------------------------------------
; 1000:53ef
FUN_1000_53ef:
        MOV AL, DH                                      ; 1000:53ef
        XOR AL, BH                                      ; 1000:53f1
        JS SHORT LAB_1000_53fb                          ; 1000:53f3
        CMP BX, DX                                      ; 1000:53f5
        JC SHORT LAB_1000_540c                          ; 1000:53f7
        JMP SHORT LAB_1000_53ff                         ; 1000:53f9
; 1000:53fb
LAB_1000_53fb:
        AND AL, DH                                      ; 1000:53fb
        JNS SHORT LAB_1000_540c                         ; 1000:53fd
; 1000:53ff
LAB_1000_53ff:
        MOV AL, CH                                      ; 1000:53ff
        XOR AL, BH                                      ; 1000:5401
        JS SHORT LAB_1000_5408                          ; 1000:5403
        CMP CX, BX                                      ; 1000:5405
        RET                                             ; 1000:5407
; 1000:5408
LAB_1000_5408:
        AND AL, BH                                      ; 1000:5408
        JS SHORT LAB_1000_540d                          ; 1000:540a
; 1000:540c
LAB_1000_540c:
        STC                                             ; 1000:540c
; 1000:540d
LAB_1000_540d:
        RET                                             ; 1000:540d

; ------------------------------------------------------------
; 1000:540e
FUN_1000_540e:
        MOV CX, 5h                                      ; 1000:540e
        MOV BL, 20h                                     ; 1000:5411
        JMP SHORT LAB_1000_5428                         ; 1000:5413

; ------------------------------------------------------------
; 1000:5415
FUN_1000_5415:
        MOV CX, 4h                                      ; 1000:5415
        MOV BL, 20h                                     ; 1000:5418
        JMP SHORT LAB_1000_5428                         ; 1000:541a

; ------------------------------------------------------------
; 1000:541c
FUN_1000_541c:
        MOV CX, 3h                                      ; 1000:541c
        XOR AH, AH                                      ; 1000:541f
        JMP SHORT LAB_1000_5428                         ; 1000:5421

; ------------------------------------------------------------
; 1000:5423
FUN_1000_5423:
        MOV CX, 2h                                      ; 1000:5423
        XOR AH, AH                                      ; 1000:5426
; 1000:5428
LAB_1000_5428:
        PUSH SI                                         ; 1000:5428
        PUSH DI                                         ; 1000:5429
        MOV SI, 0Ah                                     ; 1000:542a
        MOV DI, CX                                      ; 1000:542d
; 1000:542f
LAB_1000_542f:
        XOR DX, DX                                      ; 1000:542f
        DIV SI                                          ; 1000:5431
        PUSH DX                                         ; 1000:5433
        LOOP LAB_1000_542f                              ; 1000:5434
        MOV CX, DI                                      ; 1000:5436
; 1000:5438
LAB_1000_5438:
        POP AX                                          ; 1000:5438
        AND AL, AL                                      ; 1000:5439
        JZ SHORT LAB_1000_543f                          ; 1000:543b
        MOV BL, 30h                                     ; 1000:543d
; 1000:543f
LAB_1000_543f:
        OR AL, BL                                       ; 1000:543f
        CALL FUN_1000_5577                              ; 1000:5441
        CMP CX, 2h                                      ; 1000:5444
        JNZ SHORT LAB_1000_544b                         ; 1000:5447
        MOV BL, 30h                                     ; 1000:5449
; 1000:544b
LAB_1000_544b:
        LOOP LAB_1000_5438                              ; 1000:544b
        POP DI                                          ; 1000:544d
        POP SI                                          ; 1000:544e
        RET                                             ; 1000:544f

; ------------------------------------------------------------
; 1000:5450
; Zeros the 216 scanlines at DS:39C1. exec_script still
; needs BX and ES. cdecl_gate pops into CX.
FUN_1000_5450:
        PUSH BX
        PUSH ES
        CALL _clear_offscreen
        POP ES
        POP BX
        RET

; ------------------------------------------------------------
; 1000:5464
; Low 2 bits of AX select the frame color. SI stays.
; cdecl_gate pops AX into CX. fill_colors stays in _TEXT.
FUN_1000_5464:
        cdecl_gate _paint_frame, AX
; 1000:54a8
fill_colors:
        DB  55h, 55h, 0FFh, 0FFh, 0BBh, 0BBh, 0AAh, 0AAh; 1000:54a8  UU......

; 1000:54b0
; Copies 200 visible scanlines to B800. Even lines at
; offset 0, odd lines at 2000h. exec_script needs BX.
; draw_hud returns ES. cdecl_gate would drop both.
blit_screen:
        PUSH BX
        PUSH ES
        CALL _blit_screen
        POP ES
        POP BX
        RET

; ------------------------------------------------------------
; 1000:54e5
FUN_1000_54e5:
        MOV BX, 3F37h                                   ; 1000:54e5
        JMP SHORT FUN_1000_54ed                         ; 1000:54e8

; ------------------------------------------------------------
; 1000:54ea
FUN_1000_54ea:
        MOV BX, 39C1h                                   ; 1000:54ea

; ------------------------------------------------------------
; 1000:54ed
; Bitmap at SI. CX is pixel X. DL is the scanline.
; BX is the origin from 54e5, 54ea, or command 04.
; CX, DX, and ES come back. Four arguments, so the
; caller adds 8 to SP.
FUN_1000_54ed:
        PUSH ES
        PUSH DX
        PUSH CX
        PUSH DX
        PUSH CX
        PUSH BX
        PUSH SI
        CALL _paint_bitmap
        ADD SP, 8
        POP CX
        POP DX
        POP ES
        RET

; 1000:5554
print_cstr:
        POP AX                                          ; 1000:5554
        PUSH BX                                         ; 1000:5555
        MOV BX, AX                                      ; 1000:5556
; 1000:5558
LAB_1000_5558:
        MOV AL, BYTE PTR CS:[BX]                        ; 1000:5558
        INC BX                                          ; 1000:555b
        CMP AL, 0                                       ; 1000:555c
        JZ SHORT LAB_1000_5572                          ; 1000:555e
        CMP AL, 4h                                      ; 1000:5560
        JNC SHORT LAB_1000_5569                         ; 1000:5562
        MOV DS:[0A29Bh], AL                             ; 1000:5564
        JMP SHORT LAB_1000_5558                         ; 1000:5567
; 1000:5569
LAB_1000_5569:
        MOV AH, BYTE PTR DS:[0A29Bh]                    ; 1000:5569
        CALL FUN_1000_557b                              ; 1000:556d
        JMP SHORT LAB_1000_5558                         ; 1000:5570
; 1000:5572
LAB_1000_5572:
        MOV AX, BX                                      ; 1000:5572
        POP BX                                          ; 1000:5574
        PUSH AX                                         ; 1000:5575
        RET                                             ; 1000:5576

; ------------------------------------------------------------
; 1000:5577
FUN_1000_5577:
        MOV AH, BYTE PTR DS:[0A29Bh]                    ; 1000:5577

; ------------------------------------------------------------
; 1000:557b
FUN_1000_557b:
        PUSH BX                                         ; 1000:557b
        PUSH SI                                         ; 1000:557c
        PUSH CX                                         ; 1000:557d
        MOV BX, WORD PTR DS:[0A293h]                    ; 1000:557e
        ADD WORD PTR DS:[0A293h], 2h                    ; 1000:5582
        MOV SI, WORD PTR DS:[font_pointer]              ; 1000:5587
        MOV CL, 4h                                      ; 1000:558b
        CMP AL, 90h                                     ; 1000:558d
        JC SHORT LAB_1000_5594                          ; 1000:558f
        JMP NEAR PTR FUN_1000_0496                      ; 1000:5591
; 1000:5594
LAB_1000_5594:
        DEC AH                                          ; 1000:5594
        JZ SHORT LAB_1000_55a0                          ; 1000:5596
        DEC AH                                          ; 1000:5598
        JZ SHORT LAB_1000_55cf                          ; 1000:559a
        DEC AH                                          ; 1000:559c
        JZ SHORT LAB_1000_560c                          ; 1000:559e
; 1000:55a0
LAB_1000_55a0:
        XOR AH, AH                                      ; 1000:55a0
        SHL AX, CL                                      ; 1000:55a2
        ADD SI, AX                                      ; 1000:55a4
        LODSW                                           ; 1000:55a6
        MOV WORD PTR [BX], AX                           ; 1000:55a7
        LODSW                                           ; 1000:55a9
        MOV WORD PTR [BX + 54h], AX                     ; 1000:55aa
        LODSW                                           ; 1000:55ad
        MOV WORD PTR [BX + 0A8h], AX                    ; 1000:55ae
        LODSW                                           ; 1000:55b2
        MOV WORD PTR [BX + 0FCh], AX                    ; 1000:55b3
        LODSW                                           ; 1000:55b7
        MOV WORD PTR [BX + 150h], AX                    ; 1000:55b8
        LODSW                                           ; 1000:55bc
        MOV WORD PTR [BX + 1A4h], AX                    ; 1000:55bd
        LODSW                                           ; 1000:55c1
        MOV WORD PTR [BX + 1F8h], AX                    ; 1000:55c2
        LODSW                                           ; 1000:55c6
        MOV WORD PTR [BX + 24Ch], AX                    ; 1000:55c7
        POP CX                                          ; 1000:55cb
        POP SI                                          ; 1000:55cc
        POP BX                                          ; 1000:55cd
        RET                                             ; 1000:55ce
; 1000:55cf
LAB_1000_55cf:
        SHL AX, CL                                      ; 1000:55cf
        ADD SI, AX                                      ; 1000:55d1
        LODSW                                           ; 1000:55d3
        SHL AX, 1h                                      ; 1000:55d4
        MOV WORD PTR [BX], AX                           ; 1000:55d6
        LODSW                                           ; 1000:55d8
        SHL AX, 1h                                      ; 1000:55d9
        MOV WORD PTR [BX + 54h], AX                     ; 1000:55db
        LODSW                                           ; 1000:55de
        SHL AX, 1h                                      ; 1000:55df
        MOV WORD PTR [BX + 0A8h], AX                    ; 1000:55e1
        LODSW                                           ; 1000:55e5
        SHL AX, 1h                                      ; 1000:55e6
        MOV WORD PTR [BX + 0FCh], AX                    ; 1000:55e8
        LODSW                                           ; 1000:55ec
        SHL AX, 1h                                      ; 1000:55ed
        MOV WORD PTR [BX + 150h], AX                    ; 1000:55ef
        LODSW                                           ; 1000:55f3
        SHL AX, 1h                                      ; 1000:55f4
        MOV WORD PTR [BX + 1A4h], AX                    ; 1000:55f6
        LODSW                                           ; 1000:55fa
        SHL AX, 1h                                      ; 1000:55fb
        MOV WORD PTR [BX + 1F8h], AX                    ; 1000:55fd
        LODSW                                           ; 1000:5601
        SHL AX, 1h                                      ; 1000:5602
        MOV WORD PTR [BX + 24Ch], AX                    ; 1000:5604
        POP CX                                          ; 1000:5608
        POP SI                                          ; 1000:5609
        POP BX                                          ; 1000:560a
        RET                                             ; 1000:560b
; 1000:560c
LAB_1000_560c:
        SHL AX, CL                                      ; 1000:560c
        ADD SI, AX                                      ; 1000:560e
        LODSW                                           ; 1000:5610
        MOV CX, AX                                      ; 1000:5611
        SHL AX, 1h                                      ; 1000:5613
        OR AX, CX                                       ; 1000:5615
        MOV WORD PTR [BX], AX                           ; 1000:5617
        LODSW                                           ; 1000:5619
        MOV CX, AX                                      ; 1000:561a
        SHL AX, 1h                                      ; 1000:561c
        OR AX, CX                                       ; 1000:561e
        MOV WORD PTR [BX + 54h], AX                     ; 1000:5620
        LODSW                                           ; 1000:5623
        MOV CX, AX                                      ; 1000:5624
        SHL AX, 1h                                      ; 1000:5626
        OR AX, CX                                       ; 1000:5628
        MOV WORD PTR [BX + 0A8h], AX                    ; 1000:562a
        LODSW                                           ; 1000:562e
        MOV CX, AX                                      ; 1000:562f
        SHL AX, 1h                                      ; 1000:5631
        OR AX, CX                                       ; 1000:5633
        MOV WORD PTR [BX + 0FCh], AX                    ; 1000:5635
        LODSW                                           ; 1000:5639
        MOV CX, AX                                      ; 1000:563a
        SHL AX, 1h                                      ; 1000:563c
        OR AX, CX                                       ; 1000:563e
        MOV WORD PTR [BX + 150h], AX                    ; 1000:5640
        LODSW                                           ; 1000:5644
        MOV CX, AX                                      ; 1000:5645
        SHL AX, 1h                                      ; 1000:5647
        OR AX, CX                                       ; 1000:5649
        MOV WORD PTR [BX + 1A4h], AX                    ; 1000:564b
        LODSW                                           ; 1000:564f
        MOV CX, AX                                      ; 1000:5650
        SHL AX, 1h                                      ; 1000:5652
        OR AX, CX                                       ; 1000:5654
        MOV WORD PTR [BX + 1F8h], AX                    ; 1000:5656
        LODSW                                           ; 1000:565a
        MOV CX, AX                                      ; 1000:565b
        SHL AX, 1h                                      ; 1000:565d
        OR AX, CX                                       ; 1000:565f
        MOV WORD PTR [BX + 24Ch], AX                    ; 1000:5661
        POP CX                                          ; 1000:5665
        POP SI                                          ; 1000:5666
        POP BX                                          ; 1000:5667
        RET                                             ; 1000:5668

; ------------------------------------------------------------
; 1000:5669
; CX is the byte column. DL is the scanline.
; text_cursor becomes 3F01h + CX + DL*54h.
; exec_script command 05 still holds BX and ES.
FUN_1000_5669:
        PUSH ES
        PUSH BX
        PUSH DX
        PUSH CX
        CALL _move_cursor
        ADD SP, 4
        POP BX
        POP ES
        RET

; ------------------------------------------------------------
; 1000:5678
; The low two bits of speaker clear, and the mark stays
; unpainted. Otherwise DS:0133 is painted at 3F37h.
FUN_1000_5678:
        cdecl_gate _draw_speaker_mark

; ------------------------------------------------------------
; 1000:568c
FUN_1000_568c:
        MOV SI, WORD PTR DS:[0A297h]                    ; 1000:568c
        TEST BYTE PTR [SI + 29h], 1h                    ; 1000:5690
        JZ SHORT LAB_1000_56af                          ; 1000:5694
        TEST BYTE PTR [SI + 29h], 2h                    ; 1000:5696
        JZ SHORT LAB_1000_56a3                          ; 1000:569a
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:569c
        JZ SHORT LAB_1000_56af                          ; 1000:56a1
; 1000:56a3
LAB_1000_56a3:
        MOV CX, 1Fh                                     ; 1000:56a3
        MOV DX, 1Ah                                     ; 1000:56a6
        MOV SI, 13Fh                                    ; 1000:56a9
        CALL FUN_1000_54e5                              ; 1000:56ac
; 1000:56af
LAB_1000_56af:
        RET                                             ; 1000:56af

; ------------------------------------------------------------
; 1000:56b0
FUN_1000_56b0:
        PUSH AX                                         ; 1000:56b0
        MOV CX, 24h                                     ; 1000:56b1
        MOV DX, 0                                       ; 1000:56b4
        MOV SI, 4D3h                                    ; 1000:56b7
        CALL FUN_1000_54e5                              ; 1000:56ba
        POP DX                                          ; 1000:56bd
        PUSH DX                                         ; 1000:56be
        AND DL, 0F0h                                    ; 1000:56bf
        SHR DL, 1h                                      ; 1000:56c2
        SHR DL, 1h                                      ; 1000:56c4
        SHR DL, 1h                                      ; 1000:56c6
        SHR DL, 1h                                      ; 1000:56c8
        CMP DL, 0Bh                                     ; 1000:56ca
        JC SHORT LAB_1000_56d1                          ; 1000:56cd
        MOV DL, 0Bh                                     ; 1000:56cf
; 1000:56d1
LAB_1000_56d1:
        MOV AX, 14h                                     ; 1000:56d1
        MUL DL                                          ; 1000:56d4
        MOV SI, 0D3Bh                                   ; 1000:56d6
        ADD SI, AX                                      ; 1000:56d9
        MOV CL, BYTE PTR [SI]                           ; 1000:56db
        XOR CH, CH                                      ; 1000:56dd
        ADD CX, 24h                                     ; 1000:56df
        INC SI                                          ; 1000:56e2
        MOV DL, BYTE PTR [SI]                           ; 1000:56e3
        XOR DH, DH                                      ; 1000:56e5
        INC SI                                          ; 1000:56e7
        CALL FUN_1000_54e5                              ; 1000:56e8
        POP DX                                          ; 1000:56eb
        AND DL, 0Fh                                     ; 1000:56ec
        CMP DL, 0Bh                                     ; 1000:56ef
        JC SHORT LAB_1000_56f6                          ; 1000:56f2
        MOV DL, 0Bh                                     ; 1000:56f4
; 1000:56f6
LAB_1000_56f6:
        MOV AX, 14h                                     ; 1000:56f6
        MUL DL                                          ; 1000:56f9
        MOV SI, 0E2Bh                                   ; 1000:56fb
        ADD SI, AX                                      ; 1000:56fe
        MOV CL, BYTE PTR [SI]                           ; 1000:5700
        XOR CH, CH                                      ; 1000:5702
        ADD CX, 24h                                     ; 1000:5704
        INC SI                                          ; 1000:5707
        MOV DL, BYTE PTR [SI]                           ; 1000:5708
        XOR DH, DH                                      ; 1000:570a
        INC SI                                          ; 1000:570c
        CALL FUN_1000_54e5                              ; 1000:570d
        RET                                             ; 1000:5710

; ------------------------------------------------------------
; 1000:5711
FUN_1000_5711:
        PUSH AX                                         ; 1000:5711
        MOV CX, 0                                       ; 1000:5712
        MOV DX, 0                                       ; 1000:5715
        MOV SI, 727h                                    ; 1000:5718
        CALL FUN_1000_54e5                              ; 1000:571b
        POP DX                                          ; 1000:571e
        PUSH DX                                         ; 1000:571f
        AND DL, 0F0h                                    ; 1000:5720
        SHR DL, 1h                                      ; 1000:5723
        SHR DL, 1h                                      ; 1000:5725
        SHR DL, 1h                                      ; 1000:5727
        SHR DL, 1h                                      ; 1000:5729
        MOV AX, 1Ch                                     ; 1000:572b
        MUL DL                                          ; 1000:572e
        MOV SI, 0F1Bh                                   ; 1000:5730
        ADD SI, AX                                      ; 1000:5733
        MOV CL, BYTE PTR [SI]                           ; 1000:5735
        XOR CH, CH                                      ; 1000:5737
        INC SI                                          ; 1000:5739
        MOV DL, BYTE PTR [SI]                           ; 1000:573a
        XOR DH, DH                                      ; 1000:573c
        INC SI                                          ; 1000:573e
        CALL FUN_1000_54e5                              ; 1000:573f
        POP DX                                          ; 1000:5742
        AND DL, 0Fh                                     ; 1000:5743
        MOV AX, 1Ch                                     ; 1000:5746
        MUL DL                                          ; 1000:5749
        MOV SI, 10D3h                                   ; 1000:574b
        ADD SI, AX                                      ; 1000:574e
        MOV CL, BYTE PTR [SI]                           ; 1000:5750
        XOR CH, CH                                      ; 1000:5752
        INC SI                                          ; 1000:5754
        MOV DL, BYTE PTR [SI]                           ; 1000:5755
        XOR DH, DH                                      ; 1000:5757
        INC SI                                          ; 1000:5759
        CALL FUN_1000_54e5                              ; 1000:575a
        RET                                             ; 1000:575d

; ------------------------------------------------------------
; 1000:575e
FUN_1000_575e:
        MOV CX, 4Ah                                     ; 1000:575e
        MOV DX, 0                                       ; 1000:5761
; 1000:5764
LAB_1000_5764:
        CMP AL, 0                                       ; 1000:5764
        JZ SHORT LAB_1000_5777                          ; 1000:5766
        PUSH AX                                         ; 1000:5768
        MOV SI, 18A3h                                   ; 1000:5769
        CALL FUN_1000_54e5                              ; 1000:576c
        ADD CX, 8h                                      ; 1000:576f
        POP AX                                          ; 1000:5772
        DEC AL                                          ; 1000:5773
        JNZ SHORT LAB_1000_5764                         ; 1000:5775
; 1000:5777
LAB_1000_5777:
        RET                                             ; 1000:5777

; ------------------------------------------------------------
; 1000:5778
FUN_1000_5778:
        PUSH AX                                         ; 1000:5778
        CMP AL, 0Bh                                     ; 1000:5779
        JC SHORT LAB_1000_577f                          ; 1000:577b
        MOV AL, 9h                                      ; 1000:577d
; 1000:577f
LAB_1000_577f:
        MOV CX, 4Bh                                     ; 1000:577f
        MOV DX, 0Ch                                     ; 1000:5782
; 1000:5785
LAB_1000_5785:
        CMP AL, 0                                       ; 1000:5785
        JZ SHORT LAB_1000_57a3                          ; 1000:5787
        PUSH AX                                         ; 1000:5789
        MOV SI, 128Bh                                   ; 1000:578a
        CALL FUN_1000_54e5                              ; 1000:578d
        POP AX                                          ; 1000:5790
        ADD CX, 8h                                      ; 1000:5791
        CMP CX, 73h                                     ; 1000:5794
        JNZ SHORT LAB_1000_579f                         ; 1000:5797
        ADD DX, 0Bh                                     ; 1000:5799
        MOV CX, 4Bh                                     ; 1000:579c
; 1000:579f
LAB_1000_579f:
        DEC AL                                          ; 1000:579f
        JNZ SHORT LAB_1000_5785                         ; 1000:57a1
; 1000:57a3
LAB_1000_57a3:
        POP AX                                          ; 1000:57a3
        CMP AL, 0Bh                                     ; 1000:57a4
        JC SHORT LAB_1000_57ae                          ; 1000:57a6
        MOV SI, 129Dh                                   ; 1000:57a8
        CALL FUN_1000_54e5                              ; 1000:57ab
; 1000:57ae
LAB_1000_57ae:
        RET                                             ; 1000:57ae

; ------------------------------------------------------------
; 1000:57af
FUN_1000_57af:
        PUSH AX                                         ; 1000:57af
        PUSH DX                                         ; 1000:57b0
        MOV CX, 2h                                      ; 1000:57b1
        CALL FUN_1000_54e5                              ; 1000:57b4
        POP DX                                          ; 1000:57b7
        POP AX                                          ; 1000:57b8
        PUSH DX                                         ; 1000:57b9
        ADD DX, 1h                                      ; 1000:57ba
        MOV CX, 0Ah                                     ; 1000:57bd
; 1000:57c0
LAB_1000_57c0:
        AND AL, AL                                      ; 1000:57c0
        JZ SHORT LAB_1000_57f0                          ; 1000:57c2
        CMP AL, 4h                                      ; 1000:57c4
        JC SHORT LAB_1000_57cf                          ; 1000:57c6
        SUB AL, 4h                                      ; 1000:57c8
        MOV SI, 1D97h                                   ; 1000:57ca
        JMP SHORT LAB_1000_57e2                         ; 1000:57cd
; 1000:57cf
LAB_1000_57cf:
        MOV SI, 1D87h                                   ; 1000:57cf
        CMP AL, 3h                                      ; 1000:57d2
        JZ SHORT LAB_1000_57e0                          ; 1000:57d4
        MOV SI, 1D77h                                   ; 1000:57d6
        CMP AL, 2h                                      ; 1000:57d9
        JZ SHORT LAB_1000_57e0                          ; 1000:57db
        MOV SI, 1D67h                                   ; 1000:57dd
; 1000:57e0
LAB_1000_57e0:
        XOR AL, AL                                      ; 1000:57e0
; 1000:57e2
LAB_1000_57e2:
        PUSH AX                                         ; 1000:57e2
        PUSH DX                                         ; 1000:57e3
        PUSH CX                                         ; 1000:57e4
        CALL FUN_1000_54e5                              ; 1000:57e5
        POP CX                                          ; 1000:57e8
        POP DX                                          ; 1000:57e9
        POP AX                                          ; 1000:57ea
        ADD CX, 4h                                      ; 1000:57eb
        JMP SHORT LAB_1000_57c0                         ; 1000:57ee
; 1000:57f0
LAB_1000_57f0:
        POP DX                                          ; 1000:57f0
        MOV CX, 0Ah                                     ; 1000:57f1
        MOV SI, 1DA7h                                   ; 1000:57f4
        CALL FUN_1000_54e5                              ; 1000:57f7
        RET                                             ; 1000:57fa
; 1000:57fb
; The bytes after the CALL are plaintext script commands.
print_inline:
        POP BX                                          ; 1000:5800
        PUSH ES                                         ; 1000:5801
        MOV AX, CS                                      ; 1000:5802
        MOV ES, AX                                      ; 1000:5804
        CALL exec_script                                ; 1000:5806
        POP ES                                          ; 1000:5809
        PUSH BX                                         ; 1000:580a
        RET                                             ; 1000:580b

; ------------------------------------------------------------
; 1000:580c
; The bytes at BX are a plaintext script in the data segment.
FUN_1000_580c:
        MOV AX, DS                                      ; 1000:5811
        MOV ES, AX                                      ; 1000:5813
; 1000:5815
exec_script:
        MOV AL, BYTE PTR ES:[BX]                        ; 1000:5815
        INC BX                                          ; 1000:581b
        CMP AL, 0FFh                                    ; 1000:581c
        JZ SHORT LAB_1000_5827                          ; 1000:581e
        CMP AL, 0                                       ; 1000:5820
        JNZ SHORT LAB_1000_582c                         ; 1000:5822
        CALL blit_screen                                ; 1000:5824
; 1000:5827
LAB_1000_5827:
        MOV AX, DS                                      ; 1000:5827
        MOV ES, AX                                      ; 1000:5829
        RET                                             ; 1000:582b
; 1000:582c
LAB_1000_582c:
        CMP AL, 10h                                     ; 1000:582c
        JBE SHORT LAB_1000_5839                         ; 1000:582e
        MOV AH, BYTE PTR DS:[0A29Bh]                    ; 1000:5830
        CALL FUN_1000_557b                              ; 1000:5834
        JMP SHORT exec_script                           ; 1000:5837
; 1000:5839
LAB_1000_5839:
        CMP AL, 3h                                      ; 1000:5839
        JA SHORT LAB_1000_5842                          ; 1000:583b
        MOV DS:[0A29Bh], AL                             ; 1000:583d
        JMP SHORT exec_script                           ; 1000:5840
; 1000:5842
LAB_1000_5842:
        CMP AL, 4h                                      ; 1000:5842
        JNZ SHORT LAB_1000_5849                         ; 1000:5844
        JMP NEAR PTR LAB_1000_58da                      ; 1000:5846
; 1000:5849
LAB_1000_5849:
        CMP AL, 5h                                      ; 1000:5849
        JNZ SHORT LAB_1000_585f                         ; 1000:584b
        MOV CX, WORD PTR ES:[BX]                        ; 1000:584d
        ADD CX, 4h                                      ; 1000:5850
        MOV DX, WORD PTR ES:[BX + 2h]                   ; 1000:5853
        ADD BX, 4h                                      ; 1000:5857
        CALL FUN_1000_5669                              ; 1000:585a
        JMP SHORT exec_script                           ; 1000:585d
; 1000:585f
LAB_1000_585f:
        CMP AL, 7h                                      ; 1000:585f
        JNZ SHORT LAB_1000_5868                         ; 1000:5861
        CALL FUN_1000_58ff                              ; 1000:5863
        JMP SHORT exec_script                           ; 1000:5866
; 1000:5868
LAB_1000_5868:
        CMP AL, 0Dh                                     ; 1000:5868
        JNZ SHORT LAB_1000_5885                         ; 1000:586a
        MOV AX, DS:[0A293h]                             ; 1000:586c
        SUB AX, WORD PTR 3F05h                          ; 1000:586f
        MOV CX, 2F4h                                    ; 1000:5872
        XOR DX, DX                                      ; 1000:5875
        DIV CX                                          ; 1000:5877
        XOR DX, DX                                      ; 1000:5879
        MUL CX                                          ; 1000:587b
        ADD AX, WORD PTR 3F05h                          ; 1000:587d
        MOV DS:[0A293h], AX                             ; 1000:5880
        JMP SHORT exec_script                           ; 1000:5883
; 1000:5885
LAB_1000_5885:
        CMP AL, 0Ah                                     ; 1000:5885
        JNZ SHORT LAB_1000_58ba                         ; 1000:5887
        MOV AX, DS:[0A293h]                             ; 1000:5889
        ADD AX, WORD PTR 2F4h                           ; 1000:588c
        CMP AX, WORD PTR 7E05h                          ; 1000:588f
        JNC SHORT LAB_1000_589a                         ; 1000:5892
        MOV DS:[0A293h], AX                             ; 1000:5894
        JMP NEAR PTR exec_script                        ; 1000:5897
; 1000:589a
LAB_1000_589a:
        PUSH ES                                         ; 1000:589a
        PUSH SI                                         ; 1000:589b
        PUSH DI                                         ; 1000:589c
        MOV AX, DS                                      ; 1000:589d
        MOV ES, AX                                      ; 1000:589f
        MOV SI, 41F5h                                   ; 1000:58a1
        MOV DI, 3F01h                                   ; 1000:58a4
        MOV CX, 1F02h                                   ; 1000:58a7
        CLD                                             ; 1000:58aa
        REP MOVSW                                       ; 1000:58ab
        XOR AX, AX                                      ; 1000:58ad
        MOV CX, 17Ah                                    ; 1000:58af
        REP STOSW                                       ; 1000:58b2
        POP DI                                          ; 1000:58b4
        POP SI                                          ; 1000:58b5
        POP ES                                          ; 1000:58b6
        JMP NEAR PTR exec_script                        ; 1000:58b7
; 1000:58ba
LAB_1000_58ba:
        CMP AL, 0Bh                                     ; 1000:58ba
        JNZ SHORT LAB_1000_58ca                         ; 1000:58bc
        CALL FUN_1000_5450                              ; 1000:58be
        MOV WORD PTR DS:[0A293h], 3F05h                 ; 1000:58c1
        JMP NEAR PTR exec_script                        ; 1000:58c7
; 1000:58ca
LAB_1000_58ca:
        CMP AL, 0Ch                                     ; 1000:58ca
        JNZ SHORT LAB_1000_58d7                         ; 1000:58cc
        MOV WORD PTR DS:[0A293h], 3F05h                 ; 1000:58ce
        JMP NEAR PTR exec_script                        ; 1000:58d4
; 1000:58d7
LAB_1000_58d7:
        JMP NEAR PTR exec_script                        ; 1000:58d7
; 1000:58da
LAB_1000_58da:
        PUSH BX                                         ; 1000:58da
        MOV SI, WORD PTR ES:[BX]                        ; 1000:58db
        MOV CX, WORD PTR ES:[BX + 2h]                   ; 1000:58de
        MOV DX, WORD PTR ES:[BX + 4h]                   ; 1000:58e2
        MOV BX, 3F05h                                   ; 1000:58e6
        MOV WORD PTR DS:[5h], 50h                       ; 1000:58e9
        CALL FUN_1000_54ed                              ; 1000:58ef
        MOV WORD PTR DS:[5h], 35h                       ; 1000:58f2
        POP BX                                          ; 1000:58f8
        ADD BX, 6h                                      ; 1000:58f9
        JMP NEAR PTR exec_script                        ; 1000:58fc

; ------------------------------------------------------------
; 1000:58ff
FUN_1000_58ff:
        PUSH BX                                         ; 1000:58ff
        MOV AX, 4h                                      ; 1000:5900
        MOV BX, 0A25Ah                                  ; 1000:5903
        CALL FUN_1000_1a97                              ; 1000:5906
        POP BX                                          ; 1000:5909
        RET                                             ; 1000:590a
; 1000:590b
        DB  3Ch, 07h, 74h, 0F0h, 3Ch, 0Dh, 75h, 1Ch     ; 1000:590b  <.t.<.u.
        DB  0A1h, 93h, 0A2h, 2Dh, 05h, 3Fh, 51h, 52h    ; 1000:5913  ...-.?QR
        DB  0B9h, 0F4h, 02h, 33h, 0D2h, 0F7h, 0F1h, 33h ; 1000:591b  ...3...3
        DB  0D2h, 0F7h, 0E1h, 5Ah, 59h, 05h, 05h, 3Fh   ; 1000:5923  ...ZY..?
        DB  0A3h, 93h, 0A2h, 0C3h, 3Ch, 0Ah, 75h, 2Fh   ; 1000:592b  ....<.u/
        DB  0A1h, 93h, 0A2h, 05h, 0F4h, 02h, 3Dh, 05h   ; 1000:5933  ......=.
        DB  7Eh, 73h, 04h, 0A3h, 93h, 0A2h, 0C3h, 06h   ; 1000:593b  ~s......
        DB  8Ch, 0D8h, 8Eh, 0C0h, 56h, 57h, 0BEh, 0F5h  ; 1000:5943  ....VW..
        DB  41h, 0BFh, 01h, 3Fh, 51h, 0B9h, 02h, 1Fh    ; 1000:594b  A..?Q...
        DB  0FCh, 0F3h, 0A5h, 33h, 0C0h, 0B9h, 7Ah, 01h ; 1000:5953  ...3..z.
        DB  0F3h, 0ABh, 59h, 5Fh, 5Eh, 07h, 0C3h, 8Ah   ; 1000:595b  ..Y_^...
        DB  26h, 9Bh, 0A2h, 0E8h, 12h, 0FCh, 0E9h, 44h  ; 1000:5963  &......D
        DB  0FBh                                        ; 1000:596b  .

; 1000:596c
; print_encoded and the title strings still use this. A script's first
; word is a header. At the original COM address, BX plus that word was
; 0ECA9h, so the start key was 0A9h and the sum ORed into DS:A201 was
; 0. The key is the constant here. print_inline does not call this.
decode_script_byte:
        CMP BYTE PTR DS:[0A264h], 2h                    ; 1000:596c
        JZ SHORT LAB_1000_599e                          ; 1000:5971
        CMP BYTE PTR DS:[0A264h], 1h                    ; 1000:5973
        JNZ SHORT LAB_1000_5996                         ; 1000:5978
        MOV BYTE PTR DS:[0A264h], 0                     ; 1000:597a
        ADD BX, 2h                                      ; 1000:5985
        MOV BYTE PTR DS:[0A265h], 0A9h                  ; 1000:5988
        MOV AL, BYTE PTR CS:[BX]                        ; 1000:5993
; 1000:5996
LAB_1000_5996:
        SUB AL, BYTE PTR DS:[0A265h]                    ; 1000:5996
        SUB BYTE PTR DS:[0A265h], AL                    ; 1000:599a
; 1000:599e
LAB_1000_599e:
        RET                                             ; 1000:599e
; 1000:599f
        DB  00h                                         ; 1000:599f  .


; ------------------------------------------------------------
; 1000:59a0
FUN_1000_59a0:
        call_script _script_59a3                        ; 1000:59a0

; 1000:59c7
LAB_1000_59c7:
        CALL FUN_1000_5cfb                              ; 1000:59c7
; 1000:59ca
LAB_1000_59ca:
        CALL FUN_1000_0c4c                              ; 1000:59ca
        MOV BYTE PTR DS:[local_side], 0                 ; 1000:59cd
        MOV DX, 415Ah                                   ; 1000:59d2
        TEST BYTE PTR DS:[0A486h], 1h                   ; 1000:59d5
        JZ SHORT LAB_1000_59e3                          ; 1000:59da
        MOV BYTE PTR DS:[local_side], 1h                ; 1000:59dc
; XCHG DL, DH  (ModRM byte of XCHG reg, reg)
        DB  86h, 0D6h                                   ; 1000:59e1
; 1000:59e3
LAB_1000_59e3:
        PUSH DX                                         ; 1000:59e3
        CALL FUN_1000_5cfb                              ; 1000:59e4
        CALL FUN_1000_0b45                              ; 1000:59e7
        POP DX                                          ; 1000:59ea
        PUSH DX                                         ; 1000:59eb
        MOV AL, DH                                      ; 1000:59ec
        CALL FUN_1000_5eb8                              ; 1000:59ee
        CALL FUN_1000_5e8c                              ; 1000:59f1
        POP DX                                          ; 1000:59f4
        JC SHORT LAB_1000_59e3                          ; 1000:59f5
        CMP AL, DL                                      ; 1000:59f7
        JZ SHORT LAB_1000_5a21                          ; 1000:59f9
        CMP AL, DH                                      ; 1000:59fb
        JZ SHORT LAB_1000_5a06                          ; 1000:59fd
        PUSH DX                                         ; 1000:59ff
        CALL FUN_1000_0c4c                              ; 1000:5a00
        POP DX                                          ; 1000:5a03
        JMP SHORT LAB_1000_59e3                         ; 1000:5a04
; 1000:5a06
LAB_1000_5a06:
        call_script _script_5a09                        ; 1000:5a06

; 1000:5a1f
LAB_1000_5a1f:
        JMP SHORT LAB_1000_59ca                         ; 1000:5a1f
; 1000:5a21
LAB_1000_5a21:
        MOV AL, 0A0h                                    ; 1000:5a21
        CALL FUN_1000_5eb8                              ; 1000:5a23
        MOV BYTE PTR DS:[wait_byte], 36h                ; 1000:5a26
; 1000:5a2b
LAB_1000_5a2b:
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:5a2b
        JZ SHORT LAB_1000_5a06                          ; 1000:5a30
        CALL FUN_1000_0b45                              ; 1000:5a32
        CALL FUN_1000_5e8c                              ; 1000:5a35
        JC SHORT LAB_1000_5a2b                          ; 1000:5a38
        CMP AL, 0A0h                                    ; 1000:5a3a
        JNZ SHORT LAB_1000_5a2b                         ; 1000:5a3c
        MOV AL, DS:[39C0h]                              ; 1000:5a3e
        CALL FUN_1000_5eb8                              ; 1000:5a41
; 1000:5a44
LAB_1000_5a44:
        CALL FUN_1000_0b45                              ; 1000:5a44
        CALL FUN_1000_5e8c                              ; 1000:5a47
        JC SHORT LAB_1000_5a44                          ; 1000:5a4a
        CMP AL, BYTE PTR DS:[39C0h]                     ; 1000:5a4c
        JZ SHORT LAB_1000_5a55                          ; 1000:5a50
        JMP NEAR PTR LAB_1000_5c42                      ; 1000:5a52
; 1000:5a55
LAB_1000_5a55:
        TEST BYTE PTR DS:[local_side], 1h               ; 1000:5a55
        JNZ SHORT LAB_1000_5a5f                         ; 1000:5a5a
        JMP NEAR PTR LAB_1000_5af3                      ; 1000:5a5c
; 1000:5a5f
LAB_1000_5a5f:
        MOV BX, 0                                       ; 1000:5a5f
        CALL FUN_1000_5d14                              ; 1000:5a62
        MOV DS:[0A483h], AL                             ; 1000:5a65
        CALL FUN_1000_5d14                              ; 1000:5a68
        MOV DL, AL                                      ; 1000:5a6b
        CALL FUN_1000_5d14                              ; 1000:5a6d
        MOV DH, AL                                      ; 1000:5a70
        MOV WORD PTR DS:[rng_seed], DX                  ; 1000:5a72
        MOV WORD PTR DS:[0A484h], DX                    ; 1000:5a76
        MOV DI, 0A231h                                  ; 1000:5a7a
        MOV SI, 7h                                      ; 1000:5a7d
        MOV CX, 3h                                      ; 1000:5a80
        REP MOVSB                                       ; 1000:5a83
        INC DI                                          ; 1000:5a85
        MOV AL, DS:[player_handicap]                    ; 1000:5a86
        STOSB                                           ; 1000:5a89
        MOV DI, 0A226h                                  ; 1000:5a8a
        CALL FUN_1000_5d14                              ; 1000:5a8d
        STOSB                                           ; 1000:5a90
        CALL FUN_1000_5d14                              ; 1000:5a91
        STOSB                                           ; 1000:5a94
        CALL FUN_1000_5d14                              ; 1000:5a95
        STOSB                                           ; 1000:5a98
        INC DI                                          ; 1000:5a99
        CALL FUN_1000_5d14                              ; 1000:5a9a
        STOSB                                           ; 1000:5a9d
        PUSH BX                                         ; 1000:5a9e
        CALL FUN_1000_5d14                              ; 1000:5a9f
        POP BX                                          ; 1000:5aa2
        CMP AL, BL                                      ; 1000:5aa3
        JNZ SHORT LAB_1000_5aed                         ; 1000:5aa5
        PUSH BX                                         ; 1000:5aa7
        CALL FUN_1000_5d14                              ; 1000:5aa8
        POP BX                                          ; 1000:5aab
        CMP AL, BH                                      ; 1000:5aac
        JNZ SHORT LAB_1000_5aed                         ; 1000:5aae
        MOV BX, 0                                       ; 1000:5ab0
        MOV AL, DS:[mode_bits]                          ; 1000:5ab3
        CALL FUN_1000_5d0c                              ; 1000:5ab6
        MOV DX, WORD PTR DS:[rng_seed]                  ; 1000:5ab9
        MOV AL, DL                                      ; 1000:5abd
        CALL FUN_1000_5d0c                              ; 1000:5abf
        MOV AL, DH                                      ; 1000:5ac2
        CALL FUN_1000_5d0c                              ; 1000:5ac4
        MOV SI, 7h                                      ; 1000:5ac7
        LODSB                                           ; 1000:5aca
        CALL FUN_1000_5d0c                              ; 1000:5acb
        LODSB                                           ; 1000:5ace
        CALL FUN_1000_5d0c                              ; 1000:5acf
        LODSB                                           ; 1000:5ad2
        CALL FUN_1000_5d0c                              ; 1000:5ad3
        MOV AL, DS:[player_handicap]                    ; 1000:5ad6
        CALL FUN_1000_5d0c                              ; 1000:5ad9
        MOV AL, BL                                      ; 1000:5adc
        CALL FUN_1000_5eb8                              ; 1000:5ade
        MOV AL, BH                                      ; 1000:5ae1
        CALL FUN_1000_5eb8                              ; 1000:5ae3
        CALL FUN_1000_5d14                              ; 1000:5ae6
        CMP AL, 40h                                     ; 1000:5ae9
        JZ SHORT LAB_1000_5af0                          ; 1000:5aeb
; 1000:5aed
LAB_1000_5aed:
        JMP NEAR PTR FUN_1000_59a0                      ; 1000:5aed
; 1000:5af0
LAB_1000_5af0:
        JMP NEAR PTR LAB_1000_5b81                      ; 1000:5af0
; 1000:5af3
LAB_1000_5af3:
        MOV BX, 0                                       ; 1000:5af3
        MOV AL, DS:[mode_bits]                          ; 1000:5af6
        CALL FUN_1000_5d0c                              ; 1000:5af9
        MOV DX, WORD PTR DS:[rng_seed]                  ; 1000:5afc
        MOV AL, DL                                      ; 1000:5b00
        CALL FUN_1000_5d0c                              ; 1000:5b02
        MOV AL, DH                                      ; 1000:5b05
        CALL FUN_1000_5d0c                              ; 1000:5b07
        MOV SI, 7h                                      ; 1000:5b0a
        LODSB                                           ; 1000:5b0d
        CALL FUN_1000_5d0c                              ; 1000:5b0e
        LODSB                                           ; 1000:5b11
        CALL FUN_1000_5d0c                              ; 1000:5b12
        LODSB                                           ; 1000:5b15
        CALL FUN_1000_5d0c                              ; 1000:5b16
        MOV AL, DS:[player_handicap]                    ; 1000:5b19
        CALL FUN_1000_5d0c                              ; 1000:5b1c
        MOV AL, BL                                      ; 1000:5b1f
        CALL FUN_1000_5eb8                              ; 1000:5b21
        MOV AL, BH                                      ; 1000:5b24
        CALL FUN_1000_5eb8                              ; 1000:5b26
        MOV BX, 0                                       ; 1000:5b29
        CALL FUN_1000_5d14                              ; 1000:5b2c
        MOV DS:[0A483h], AL                             ; 1000:5b2f
        CALL FUN_1000_5d14                              ; 1000:5b32
        MOV DL, AL                                      ; 1000:5b35
        CALL FUN_1000_5d14                              ; 1000:5b37
        MOV DH, AL                                      ; 1000:5b3a
        MOV WORD PTR DS:[0A484h], DX                    ; 1000:5b3c
        MOV DI, 0A226h                                  ; 1000:5b40
        MOV SI, 7h                                      ; 1000:5b43
        MOV CX, 3h                                      ; 1000:5b46
        REP MOVSB                                       ; 1000:5b49
        INC DI                                          ; 1000:5b4b
        MOV AL, DS:[player_handicap]                    ; 1000:5b4c
        STOSB                                           ; 1000:5b4f
        MOV DI, 0A231h                                  ; 1000:5b50
        CALL FUN_1000_5d14                              ; 1000:5b53
        STOSB                                           ; 1000:5b56
        CALL FUN_1000_5d14                              ; 1000:5b57
        STOSB                                           ; 1000:5b5a
        CALL FUN_1000_5d14                              ; 1000:5b5b
        STOSB                                           ; 1000:5b5e
        INC DI                                          ; 1000:5b5f
        CALL FUN_1000_5d14                              ; 1000:5b60
        STOSB                                           ; 1000:5b63
        PUSH BX                                         ; 1000:5b64
        CALL FUN_1000_5d14                              ; 1000:5b65
        POP BX                                          ; 1000:5b68
        CMP AL, BL                                      ; 1000:5b69
        JNZ SHORT LAB_1000_5b7e                         ; 1000:5b6b
        PUSH BX                                         ; 1000:5b6d
        CALL FUN_1000_5d14                              ; 1000:5b6e
        POP BX                                          ; 1000:5b71
        CMP AL, BH                                      ; 1000:5b72
        JNZ SHORT LAB_1000_5b7e                         ; 1000:5b74
        MOV AL, 40h                                     ; 1000:5b76
        CALL FUN_1000_5eb8                              ; 1000:5b78
        JMP SHORT LAB_1000_5b81                         ; 1000:5b7b
; 1000:5b7d
        DB  90h                                         ; 1000:5b7d  .

; 1000:5b7e
LAB_1000_5b7e:
        JMP NEAR PTR FUN_1000_59a0                      ; 1000:5b7e
; 1000:5b81
LAB_1000_5b81:
        MOV AX, DS:[rng_seed]                           ; 1000:5b81
        CMP AX, WORD PTR DS:[0A484h]                    ; 1000:5b84
        JNZ SHORT LAB_1000_5b7e                         ; 1000:5b88
        MOV SI, 0A226h                                  ; 1000:5b8a
        MOV DI, 0A231h                                  ; 1000:5b8d
        MOV CX, 3h                                      ; 1000:5b90
        REPE CMPSB                                      ; 1000:5b93
        JNZ SHORT LAB_1000_5b9a                         ; 1000:5b95
        JMP SHORT LAB_1000_5bb8                         ; 1000:5b97
; 1000:5b99
        DB  90h                                         ; 1000:5b99  .

; 1000:5b9a
LAB_1000_5b9a:
        MOV AL, DS:[0A483h]                             ; 1000:5b9a
        AND BYTE PTR DS:[mode_bits], AL                 ; 1000:5b9d
        MOV AL, 2h                                      ; 1000:5ba1
        MOV AH, 2h                                      ; 1000:5ba3
        TEST BYTE PTR DS:[mode_bits], 8h                ; 1000:5ba5
        JNZ SHORT LAB_1000_5bb7                         ; 1000:5baa
        DEC AH                                          ; 1000:5bac
        TEST BYTE PTR DS:[mode_bits], 4h                ; 1000:5bae
        JNZ SHORT LAB_1000_5bb7                         ; 1000:5bb3
        DEC AH                                          ; 1000:5bb5
; 1000:5bb7
LAB_1000_5bb7:
        RET                                             ; 1000:5bb7
; 1000:5bb8
LAB_1000_5bb8:
        call_script _script_5bbb                        ; 1000:5bb8

; 1000:5c3f
LAB_1000_5c3f:
        JMP NEAR PTR LAB_1000_5cf6                      ; 1000:5c3f
; 1000:5c42
LAB_1000_5c42:
        JA SHORT LAB_1000_5c74                          ; 1000:5c42
        call_script _script_5c47                        ; 1000:5c44

; 1000:5c71
LAB_1000_5c71:
        JMP SHORT LAB_1000_5c9d                         ; 1000:5c71
; 1000:5c73
        DB  90h                                         ; 1000:5c73  .

; 1000:5c74
LAB_1000_5c74:
        call_script _script_5c77                        ; 1000:5c74

; 1000:5c9d
LAB_1000_5c9d:
        call_script _script_5ca0                        ; 1000:5c9d

; 1000:5cf6
LAB_1000_5cf6:
        CALL FUN_1000_0b45                              ; 1000:5cf6
        JMP SHORT LAB_1000_5cf6                         ; 1000:5cf9

; ------------------------------------------------------------
; 1000:5cfb
FUN_1000_5cfb:
        MOV BYTE PTR DS:[wait_byte], 0Ah                ; 1000:5cfb
; 1000:5d00
LAB_1000_5d00:
        INC BYTE PTR DS:[0A486h]                        ; 1000:5d00
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:5d04
        JNZ SHORT LAB_1000_5d00                         ; 1000:5d09
        RET                                             ; 1000:5d0b

; ------------------------------------------------------------
; 1000:5d0c
FUN_1000_5d0c:
        PUSH AX                                         ; 1000:5d0c
        CALL FUN_1000_62e9                              ; 1000:5d0d
        POP AX                                          ; 1000:5d10
        JMP NEAR PTR FUN_1000_5eb8                      ; 1000:5d11

; ------------------------------------------------------------
; 1000:5d14
FUN_1000_5d14:
        CALL FUN_1000_0b45                              ; 1000:5d14
        CALL FUN_1000_5e8c                              ; 1000:5d17
        JC SHORT FUN_1000_5d14                          ; 1000:5d1a
        PUSH AX                                         ; 1000:5d1c
        CALL FUN_1000_62e9                              ; 1000:5d1d
        POP AX                                          ; 1000:5d20
        RET                                             ; 1000:5d21

; ------------------------------------------------------------
; 1000:5d22
FUN_1000_5d22:
        MOV WORD PTR DS:[wait_word], 21Ch               ; 1000:5d22
; 1000:5d28
LAB_1000_5d28:
        CALL FUN_1000_178f                              ; 1000:5d28
        TEST BYTE PTR DS:[0A20Ch], 1h                   ; 1000:5d2b
        JZ SHORT LAB_1000_5d35                          ; 1000:5d30
        JMP SHORT LAB_1000_5db1                         ; 1000:5d32
; 1000:5d34
        DB  90h                                         ; 1000:5d34  .

; 1000:5d35
LAB_1000_5d35:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:5d35
        JNZ SHORT LAB_1000_5d28                         ; 1000:5d3a
        call_script _script_5d3f                        ; 1000:5d3c

; 1000:5dac
LAB_1000_5dac:
        CALL FUN_1000_0b45                              ; 1000:5dac
        JMP SHORT LAB_1000_5dac                         ; 1000:5daf
; 1000:5db1
LAB_1000_5db1:
        MOV SI, 0A20Dh                                  ; 1000:5db1
        MOV BX, 0A47Ch                                  ; 1000:5db4
        TEST BYTE PTR DS:[local_side], 1h               ; 1000:5db7
        JZ SHORT LAB_1000_5dc0                          ; 1000:5dbc
; XCHG BX, SI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0DEh                                   ; 1000:5dbe
; 1000:5dc0
LAB_1000_5dc0:
        MOV DI, 0A212h                                  ; 1000:5dc0
        MOV CX, 4h                                      ; 1000:5dc3
        REP MOVSB                                       ; 1000:5dc6
        MOV AL, 1h                                      ; 1000:5dc8
        STOSB                                           ; 1000:5dca
; XCHG BX, SI  (ModRM byte of XCHG reg, reg)
        DB  87h, 0DEh                                   ; 1000:5dcb
        MOV CX, 4h                                      ; 1000:5dcd
        REP MOVSB                                       ; 1000:5dd0
        MOV AL, 1h                                      ; 1000:5dd2
        STOSB                                           ; 1000:5dd4
        RET                                             ; 1000:5dd5

; ------------------------------------------------------------
; 1000:5dd6
FUN_1000_5dd6:
        MOV AX, DS:[uart_base]                          ; 1000:5dd6
        AND AX, AX                                      ; 1000:5dd9
        JNZ SHORT LAB_1000_5dde                         ; 1000:5ddb
        RET                                             ; 1000:5ddd
; 1000:5dde
LAB_1000_5dde:
        CLI                                             ; 1000:5dde
        PUSH ES                                         ; 1000:5ddf
        XOR DX, DX                                      ; 1000:5de0
        MOV ES, DX                                      ; 1000:5de2
        TEST BYTE PTR DS:[com_index], 1h                ; 1000:5de4
        JNZ SHORT LAB_1000_5df9                         ; 1000:5de9
        MOV WORD PTR ES:[30h], OFFSET serial_isr ; 1000:5deb
        MOV WORD PTR ES:[32h], CS                       ; 1000:5df2
        JMP SHORT LAB_1000_5e05                         ; 1000:5df7
; 1000:5df9
LAB_1000_5df9:
        MOV WORD PTR ES:[2Ch], OFFSET serial_isr ; 1000:5df9
        MOV WORD PTR ES:[2Eh], CS                       ; 1000:5e00
; 1000:5e05
LAB_1000_5e05:
        POP ES                                          ; 1000:5e05
        CALL FUN_1000_5e0e                              ; 1000:5e06
        CALL FUN_1000_5f7b                              ; 1000:5e09
        STI                                             ; 1000:5e0c
        RET                                             ; 1000:5e0d

; ------------------------------------------------------------
; 1000:5e0e
FUN_1000_5e0e:
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5e0e
        ADD DX, 3h                                      ; 1000:5e12
        MOV AL, 80h                                     ; 1000:5e15
        OUT DX, AL                                      ; 1000:5e17
        MOV AL, DS:[baud_index]                         ; 1000:5e18
; AND AX, WORD PTR 7h  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 07h, 00h                               ; 1000:5e1b
        SHL AX, 1h                                      ; 1000:5e1e
        SHL AX, 1h                                      ; 1000:5e20
        MOV DI, 3976h                                   ; 1000:5e22
        ADD DI, AX                                      ; 1000:5e25
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5e27
        INC DX                                          ; 1000:5e2b
        MOV AL, BYTE PTR [DI + 1h]                      ; 1000:5e2c
        JMP SHORT LAB_1000_5e31                         ; 1000:5e2f
; 1000:5e31
LAB_1000_5e31:
        OUT DX, AL                                      ; 1000:5e31
        DEC DX                                          ; 1000:5e32
        MOV AL, BYTE PTR [DI]                           ; 1000:5e33
        JMP SHORT LAB_1000_5e37                         ; 1000:5e35
; 1000:5e37
LAB_1000_5e37:
        OUT DX, AL                                      ; 1000:5e37
        ADD DX, 3h                                      ; 1000:5e38
        MOV AL, 3h                                      ; 1000:5e3b
        JMP SHORT LAB_1000_5e3f                         ; 1000:5e3d
; 1000:5e3f
LAB_1000_5e3f:
        OUT DX, AL                                      ; 1000:5e3f
        SUB DX, 3h                                      ; 1000:5e40
        XOR CX, CX                                      ; 1000:5e43
; 1000:5e45
LAB_1000_5e45:
        JMP SHORT LAB_1000_5e47                         ; 1000:5e45
; 1000:5e47
LAB_1000_5e47:
        IN AL, DX                                       ; 1000:5e47
        LOOP LAB_1000_5e45                              ; 1000:5e48
        ADD DX, 6h                                      ; 1000:5e4a
        JMP SHORT LAB_1000_5e4f                         ; 1000:5e4d
; 1000:5e4f
LAB_1000_5e4f:
        IN AL, DX                                       ; 1000:5e4f
        JMP SHORT LAB_1000_5e52                         ; 1000:5e50
; 1000:5e52
LAB_1000_5e52:
        IN AL, DX                                       ; 1000:5e52
        SUB DX, 2h                                      ; 1000:5e53
        MOV AL, 0Bh                                     ; 1000:5e56
        JMP SHORT LAB_1000_5e5a                         ; 1000:5e58
; 1000:5e5a
LAB_1000_5e5a:
        OUT DX, AL                                      ; 1000:5e5a
        SUB DX, 3h                                      ; 1000:5e5b
        MOV AL, 3h                                      ; 1000:5e5e
        JMP SHORT LAB_1000_5e62                         ; 1000:5e60
; 1000:5e62
LAB_1000_5e62:
        OUT DX, AL                                      ; 1000:5e62
        INC DX                                          ; 1000:5e63
        JMP SHORT LAB_1000_5e66                         ; 1000:5e64
; 1000:5e66
LAB_1000_5e66:
        IN AL, DX                                       ; 1000:5e66
        MOV AL, DS:[pic_mask]                           ; 1000:5e67
        OR AL, 18h                                      ; 1000:5e6a
        TEST BYTE PTR DS:[com_index], 1h                ; 1000:5e6c
        JZ SHORT LAB_1000_5e77                          ; 1000:5e71
        AND AL, 0F7h                                    ; 1000:5e73
        JMP SHORT LAB_1000_5e79                         ; 1000:5e75
; 1000:5e77
LAB_1000_5e77:
        AND AL, 0EFh                                    ; 1000:5e77
; 1000:5e79
LAB_1000_5e79:
        MOV DS:[pic_mask], AL                           ; 1000:5e79
        OUT 21h, AL                                     ; 1000:5e7c
        RET                                             ; 1000:5e7e

; ------------------------------------------------------------
; 1000:5e7f
FUN_1000_5e7f:
        CLI                                             ; 1000:5e7f
        MOV AL, DS:[pic_mask]                           ; 1000:5e80
        OR AL, 18h                                      ; 1000:5e83
        MOV DS:[pic_mask], AL                           ; 1000:5e85
        OUT 21h, AL                                     ; 1000:5e88
        STI                                             ; 1000:5e8a
        RET                                             ; 1000:5e8b

; ------------------------------------------------------------
; 1000:5e8c
FUN_1000_5e8c:
        CLI                                             ; 1000:5e8c
        CALL FUN_1000_5e92                              ; 1000:5e8d
        STI                                             ; 1000:5e90
        RET                                             ; 1000:5e91

; ------------------------------------------------------------
; 1000:5e92
FUN_1000_5e92:
        CLD                                             ; 1000:5e92
        PUSH SI                                         ; 1000:5e93
        MOV AL, 0                                       ; 1000:5e94
        CMP WORD PTR DS:[3970h], 0                      ; 1000:5e96
        STC                                             ; 1000:5e9b
        JZ SHORT LAB_1000_5eb6                          ; 1000:5e9c
        MOV SI, WORD PTR DS:[3974h]                     ; 1000:5e9e
        LODSB                                           ; 1000:5ea2
        DEC WORD PTR DS:[3970h]                         ; 1000:5ea3
        CMP SI, WORD PTR 0A470h                         ; 1000:5ea7
        JNZ SHORT LAB_1000_5eb0                         ; 1000:5eab
        MOV SI, 0A370h                                  ; 1000:5ead
; 1000:5eb0
LAB_1000_5eb0:
        MOV WORD PTR DS:[3974h], SI                     ; 1000:5eb0
        INC SI                                          ; 1000:5eb4
        CLC                                             ; 1000:5eb5
; 1000:5eb6
LAB_1000_5eb6:
        POP SI                                          ; 1000:5eb6
        RET                                             ; 1000:5eb7

; ------------------------------------------------------------
; 1000:5eb8
FUN_1000_5eb8:
        CALL FUN_1000_5ebe                              ; 1000:5eb8
        JC SHORT FUN_1000_5eb8                          ; 1000:5ebb
        RET                                             ; 1000:5ebd

; ------------------------------------------------------------
; 1000:5ebe
FUN_1000_5ebe:
        PUSH DX                                         ; 1000:5ebe
        PUSH AX                                         ; 1000:5ebf
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5ec0
        ADD DX, 5h                                      ; 1000:5ec4
        IN AL, DX                                       ; 1000:5ec7
        AND AL, 20h                                     ; 1000:5ec8
        POP AX                                          ; 1000:5eca
        STC                                             ; 1000:5ecb
        JZ SHORT LAB_1000_5ed5                          ; 1000:5ecc
        SUB DX, 5h                                      ; 1000:5ece
        JMP SHORT LAB_1000_5ed3                         ; 1000:5ed1
; 1000:5ed3
LAB_1000_5ed3:
        OUT DX, AL                                      ; 1000:5ed3
        CLC                                             ; 1000:5ed4
; 1000:5ed5
LAB_1000_5ed5:
        POP DX                                          ; 1000:5ed5
        RET                                             ; 1000:5ed6

; ------------------------------------------------------------
; 1000:5ed7
FUN_1000_5ed7:
        PUSH AX                                         ; 1000:5ed7
        PUSH DX                                         ; 1000:5ed8
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5ed9
        ADD DX, 6h                                      ; 1000:5edd
        IN AL, DX                                       ; 1000:5ee0
        AND AL, 80h                                     ; 1000:5ee1
        POP DX                                          ; 1000:5ee3
        POP AX                                          ; 1000:5ee4
        STC                                             ; 1000:5ee5
        JZ SHORT LAB_1000_5ee9                          ; 1000:5ee6
        CLC                                             ; 1000:5ee8
; 1000:5ee9
LAB_1000_5ee9:
        RET                                             ; 1000:5ee9
; 1000:5eea
serial_isr:
        CLD                                             ; 1000:5eea
        PUSH AX                                         ; 1000:5eeb
        PUSH BX                                         ; 1000:5eec
        PUSH CX                                         ; 1000:5eed
        PUSH DX                                         ; 1000:5eee
        PUSH DS                                         ; 1000:5eef
        PUSH ES                                         ; 1000:5ef0
        PUSH DI                                         ; 1000:5ef1
        PUSH SI                                         ; 1000:5ef2
        MOV AX, CS:[relocated_ds]                       ; 1000:5ef3
        MOV DS, AX                                      ; 1000:5ef7
        MOV ES, AX                                      ; 1000:5ef9
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5efb
        ADD DX, 2h                                      ; 1000:5eff
        IN AL, DX                                       ; 1000:5f02
        CMP AL, 4h                                      ; 1000:5f03
        JZ SHORT LAB_1000_5f17                          ; 1000:5f05
        TEST AL, 1h                                     ; 1000:5f07
        JNZ SHORT LAB_1000_5f17                         ; 1000:5f09
        CMP AL, 6h                                      ; 1000:5f0b
        JZ SHORT LAB_1000_5f59                          ; 1000:5f0d
        CMP AL, 2h                                      ; 1000:5f0f
        JZ SHORT LAB_1000_5f63                          ; 1000:5f11
        CMP AL, 0                                       ; 1000:5f13
        JZ SHORT LAB_1000_5f71                          ; 1000:5f15
; 1000:5f17
LAB_1000_5f17:
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5f17
        ADD DX, 5h                                      ; 1000:5f1b
        IN AL, DX                                       ; 1000:5f1e
        TEST AL, 1h                                     ; 1000:5f1f
        JZ SHORT LAB_1000_5f4a                          ; 1000:5f21
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5f23
        JMP SHORT LAB_1000_5f29                         ; 1000:5f27
; 1000:5f29
LAB_1000_5f29:
        IN AL, DX                                       ; 1000:5f29
        CMP WORD PTR DS:[3970h], WORD PTR 100h          ; 1000:5f2a
        JZ SHORT LAB_1000_5f4a                          ; 1000:5f30
        INC WORD PTR DS:[3970h]                         ; 1000:5f32
        MOV SI, WORD PTR DS:[3972h]                     ; 1000:5f36
        MOV BYTE PTR [SI], AL                           ; 1000:5f3a
        INC SI                                          ; 1000:5f3c
        CMP SI, WORD PTR 0A470h                         ; 1000:5f3d
        JNZ SHORT LAB_1000_5f46                         ; 1000:5f41
        MOV SI, 0A370h                                  ; 1000:5f43
; 1000:5f46
LAB_1000_5f46:
        MOV WORD PTR DS:[3972h], SI                     ; 1000:5f46
; 1000:5f4a
LAB_1000_5f4a:
        INT 1h                                          ; 1000:5f4a
        POP SI                                          ; 1000:5f4c
        POP DI                                          ; 1000:5f4d
        POP ES                                          ; 1000:5f4e
        POP DS                                          ; 1000:5f4f
        POP DX                                          ; 1000:5f50
        POP CX                                          ; 1000:5f51
        POP BX                                          ; 1000:5f52
        MOV AL, 20h                                     ; 1000:5f53
        OUT 20h, AL                                     ; 1000:5f55
        POP AX                                          ; 1000:5f57
        IRET                                            ; 1000:5f58
; 1000:5f59
LAB_1000_5f59:
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5f59
        ADD DX, 5h                                      ; 1000:5f5d
        IN AL, DX                                       ; 1000:5f60
        JMP SHORT LAB_1000_5f17                         ; 1000:5f61
; 1000:5f63
LAB_1000_5f63:
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5f63
        ADD DX, 2h                                      ; 1000:5f67
        IN AL, DX                                       ; 1000:5f6a
        INC DX                                          ; 1000:5f6b
        JMP SHORT LAB_1000_5f6e                         ; 1000:5f6c
; 1000:5f6e
LAB_1000_5f6e:
        IN AL, DX                                       ; 1000:5f6e
        JMP SHORT LAB_1000_5f17                         ; 1000:5f6f
; 1000:5f71
LAB_1000_5f71:
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5f71
        ADD DX, 6h                                      ; 1000:5f75
        IN AL, DX                                       ; 1000:5f78
        JMP SHORT LAB_1000_5f17                         ; 1000:5f79

; ------------------------------------------------------------
; 1000:5f7b
FUN_1000_5f7b:
        MOV WORD PTR DS:[3974h], 0A370h                 ; 1000:5f7b
        MOV WORD PTR DS:[3972h], 0A370h                 ; 1000:5f81
        MOV WORD PTR DS:[3970h], 0                      ; 1000:5f87
        PUSH DX                                         ; 1000:5f8d
        PUSH AX                                         ; 1000:5f8e
        PUSH CX                                         ; 1000:5f8f
        MOV DX, WORD PTR DS:[uart_base]                 ; 1000:5f90
        MOV CX, 1F4h                                    ; 1000:5f94
; 1000:5f97
LAB_1000_5f97:
        JMP SHORT LAB_1000_5f99                         ; 1000:5f97
; 1000:5f99
LAB_1000_5f99:
        IN AL, DX                                       ; 1000:5f99
        LOOP LAB_1000_5f97                              ; 1000:5f9a
        POP CX                                          ; 1000:5f9c
        POP AX                                          ; 1000:5f9d
        POP DX                                          ; 1000:5f9e
        RET                                             ; 1000:5f9f

; ------------------------------------------------------------
; 1000:5fa0
FUN_1000_5fa0:
        CMP BYTE PTR DS:[player_count], 2h              ; 1000:5fa0
        JZ SHORT LAB_1000_5fae                          ; 1000:5fa5
        MOV WORD PTR DS:[link_resume], 0                ; 1000:5fa7
        RET                                             ; 1000:5fad
; 1000:5fae
LAB_1000_5fae:
        MOV BYTE PTR DS:[0A470h], 0                     ; 1000:5fae
        MOV AL, DS:[baud_index]                         ; 1000:5fb3
; AND AX, WORD PTR 7h  (opcode 25, which TASM SMART encodes as 83)
        DB  25h, 07h, 00h                               ; 1000:5fb6
        SHL AX, 1h                                      ; 1000:5fb9
        SHL AX, 1h                                      ; 1000:5fbb
        MOV DI, 3976h                                   ; 1000:5fbd
        ADD DI, AX                                      ; 1000:5fc0
        TEST BYTE PTR DS:[local_side], 1h               ; 1000:5fc2
        JZ SHORT LAB_1000_5fd5                          ; 1000:5fc7
        MOV AL, BYTE PTR [DI + 2h]                      ; 1000:5fc9
        MOV DS:[0A482h], AL                             ; 1000:5fcc
        MOV DS:[0A481h], AL                             ; 1000:5fcf
        JMP NEAR PTR LAB_1000_6151                      ; 1000:5fd2
; 1000:5fd5
LAB_1000_5fd5:
        MOV AL, BYTE PTR [DI + 3h]                      ; 1000:5fd5
        MOV DS:[0A482h], AL                             ; 1000:5fd8
        MOV BYTE PTR DS:[0A481h], 1Eh                   ; 1000:5fdb
        JMP SHORT LAB_1000_5ff1                         ; 1000:5fe0
; 1000:5fe2
        DB  90h                                         ; 1000:5fe2  .

; 1000:5fe3
int01_trap:
        CMP WORD PTR DS:[link_resume], 0                ; 1000:5fe3
        JZ SHORT LAB_1000_5ff0                          ; 1000:5fe8
        MOV BX, WORD PTR DS:[link_resume]               ; 1000:5fea
        CALL BX                                         ; 1000:5fee
; 1000:5ff0
LAB_1000_5ff0:
        IRET                                            ; 1000:5ff0
; 1000:5ff1
LAB_1000_5ff1:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_5ff1            ; 1000:5ff1
        CMP BYTE PTR DS:[0A20Ch], 80h                   ; 1000:5ff7
        JZ SHORT LAB_1000_5fff                          ; 1000:5ffc
; 1000:5ffe
LAB_1000_5ffe:
        RET                                             ; 1000:5ffe
; 1000:5fff
LAB_1000_5fff:
        MOV SI, 0A20Dh                                  ; 1000:5fff
        MOV DI, 0A474h                                  ; 1000:6002
        MOV CX, 4h                                      ; 1000:6005
        REP MOVSB                                       ; 1000:6008
        MOV BYTE PTR DS:[0A20Ch], 0                     ; 1000:600a
LAB_1000_600f:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_600f            ; 1000:600f
        MOV AL, DS:[0A470h]                             ; 1000:6015
        CALL FUN_1000_5ebe                              ; 1000:6018
        JC SHORT LAB_1000_5ffe                          ; 1000:601b
        MOV WORD PTR DS:[0A471h], 0                     ; 1000:601d
        CALL FUN_1000_62dd                              ; 1000:6023
LAB_1000_6026:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6026            ; 1000:6026
        MOV AL, DS:[0A474h]                             ; 1000:602c
        CALL FUN_1000_5ebe                              ; 1000:602f
        JC SHORT LAB_1000_5ffe                          ; 1000:6032
        CALL FUN_1000_62dd                              ; 1000:6034
LAB_1000_6037:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6037            ; 1000:6037
        MOV AL, DS:[0A475h]                             ; 1000:603d
        CALL FUN_1000_5ebe                              ; 1000:6040
        JC SHORT LAB_1000_5ffe                          ; 1000:6043
        CALL FUN_1000_62dd                              ; 1000:6045
LAB_1000_6048:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6048            ; 1000:6048
        MOV AL, DS:[0A476h]                             ; 1000:604e
        CALL FUN_1000_5ebe                              ; 1000:6051
        JC SHORT LAB_1000_60b5                          ; 1000:6054
        CALL FUN_1000_62dd                              ; 1000:6056
LAB_1000_6059:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6059            ; 1000:6059
        MOV AL, DS:[0A477h]                             ; 1000:605f
        CALL FUN_1000_5ebe                              ; 1000:6062
        JC SHORT LAB_1000_60b5                          ; 1000:6065
        CALL FUN_1000_62dd                              ; 1000:6067
LAB_1000_606a:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_606a            ; 1000:606a
        MOV AL, DS:[local_side]                         ; 1000:6070
        CALL FUN_1000_5ebe                              ; 1000:6073
        JC SHORT LAB_1000_60b5                          ; 1000:6076
        CALL FUN_1000_62dd                              ; 1000:6078
LAB_1000_607b:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_607b            ; 1000:607b
        MOV AL, DS:[0A471h]                             ; 1000:6081
        CALL FUN_1000_5ebe                              ; 1000:6084
        JC SHORT LAB_1000_60b5                          ; 1000:6087
LAB_1000_6089:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6089            ; 1000:6089
        MOV AL, DS:[0A472h]                             ; 1000:608f
        CALL FUN_1000_5ebe                              ; 1000:6092
        JC SHORT LAB_1000_60b5                          ; 1000:6095
        MOV AL, DS:[0A481h]                             ; 1000:6097
        MOV DS:[wait_byte], AL                          ; 1000:609a
        MOV AL, DS:[0A482h]                             ; 1000:609d
        MOV DS:[0A481h], AL                             ; 1000:60a0
LAB_1000_60a3:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_60a3            ; 1000:60a3
        CALL FUN_1000_5e92                              ; 1000:60a9
        JNC SHORT LAB_1000_60b9                         ; 1000:60ac
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:60ae
        JZ SHORT LAB_1000_60b6                          ; 1000:60b3
; 1000:60b5
LAB_1000_60b5:
        RET                                             ; 1000:60b5
; 1000:60b6
LAB_1000_60b6:
        JMP NEAR PTR LAB_1000_6138                      ; 1000:60b6
; 1000:60b9
LAB_1000_60b9:
        CMP AL, BYTE PTR DS:[0A470h]                    ; 1000:60b9
        JNZ SHORT LAB_1000_6138                         ; 1000:60bd
LAB_1000_60bf:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_60bf            ; 1000:60bf
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:60c5
        JZ SHORT LAB_1000_6138                          ; 1000:60ca
        CMP WORD PTR DS:[3970h], 7h                     ; 1000:60cc
        JC SHORT LAB_1000_6150                          ; 1000:60d1
        MOV BX, 0                                       ; 1000:60d3
        MOV AL, DS:[0A470h]                             ; 1000:60d6
        CALL FUN_1000_62e9                              ; 1000:60d9
        CALL FUN_1000_5e92                              ; 1000:60dc
        MOV DS:[0A478h], AL                             ; 1000:60df
        CALL FUN_1000_62e9                              ; 1000:60e2
        CALL FUN_1000_5e92                              ; 1000:60e5
        MOV DS:[0A479h], AL                             ; 1000:60e8
        CALL FUN_1000_62e9                              ; 1000:60eb
        CALL FUN_1000_5e92                              ; 1000:60ee
        MOV DS:[0A47Ah], AL                             ; 1000:60f1
        CALL FUN_1000_62e9                              ; 1000:60f4
        CALL FUN_1000_5e92                              ; 1000:60f7
        MOV DS:[0A47Bh], AL                             ; 1000:60fa
        CALL FUN_1000_62e9                              ; 1000:60fd
        CALL FUN_1000_5e92                              ; 1000:6100
        MOV DS:[0A480h], AL                             ; 1000:6103
        CALL FUN_1000_62e9                              ; 1000:6106
        CALL FUN_1000_5e92                              ; 1000:6109
        CMP AL, BL                                      ; 1000:610c
        JNZ SHORT LAB_1000_6138                         ; 1000:610e
        CALL FUN_1000_5e92                              ; 1000:6110
        CMP AL, BH                                      ; 1000:6113
        JNZ SHORT LAB_1000_6138                         ; 1000:6115
        MOV AL, DS:[local_side]                         ; 1000:6117
        CMP AL, BYTE PTR DS:[0A480h]                    ; 1000:611a
        JZ SHORT LAB_1000_6138                          ; 1000:611e
        ADD BYTE PTR DS:[0A470h], 1h                    ; 1000:6120
        MOV SI, 0A478h                                  ; 1000:6125
        MOV DI, 0A47Ch                                  ; 1000:6128
        MOV CX, 4h                                      ; 1000:612b
        REP MOVSB                                       ; 1000:612e
        MOV BYTE PTR DS:[0A20Ch], 1h                    ; 1000:6130
        JMP NEAR PTR LAB_1000_5ff1                      ; 1000:6135
; 1000:6138
LAB_1000_6138:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6138            ; 1000:6138
        CALL FUN_1000_62cf                              ; 1000:613e
        CALL FUN_1000_5e92                              ; 1000:6141
        JNC SHORT LAB_1000_6138                         ; 1000:6144
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:6146
        JNZ SHORT LAB_1000_6150                         ; 1000:614b
        JMP NEAR PTR LAB_1000_5fff                      ; 1000:614d
; 1000:6150
LAB_1000_6150:
        RET                                             ; 1000:6150
; 1000:6151
LAB_1000_6151:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6151            ; 1000:6151
        CMP WORD PTR DS:[3970h], 0                      ; 1000:6157
        JZ SHORT LAB_1000_6178                          ; 1000:615c
        MOV AL, DS:[0A481h]                             ; 1000:615e
        MOV DS:[wait_byte], AL                          ; 1000:6161
LAB_1000_6164:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6164            ; 1000:6164
        CMP WORD PTR DS:[3970h], 8h                     ; 1000:616a
        JNC SHORT LAB_1000_6179                         ; 1000:616f
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:6171
        JZ SHORT LAB_1000_6151                          ; 1000:6176
; 1000:6178
LAB_1000_6178:
        RET                                             ; 1000:6178
; 1000:6179
LAB_1000_6179:
        MOV BX, 0                                       ; 1000:6179
        CALL FUN_1000_5e92                              ; 1000:617c
        MOV BYTE PTR DS:[0A473h], 0                     ; 1000:617f
        CMP AL, BYTE PTR DS:[0A470h]                    ; 1000:6184
        JZ SHORT LAB_1000_619c                          ; 1000:6188
        ADD AL, 1h                                      ; 1000:618a
        CMP AL, BYTE PTR DS:[0A470h]                    ; 1000:618c
        JZ SHORT LAB_1000_6195                          ; 1000:6190
; 1000:6192
LAB_1000_6192:
        JMP NEAR PTR LAB_1000_62b7                      ; 1000:6192
; 1000:6195
LAB_1000_6195:
        MOV BYTE PTR DS:[0A473h], 1h                    ; 1000:6195
        SUB AL, 1h                                      ; 1000:619a
; 1000:619c
LAB_1000_619c:
        CALL FUN_1000_62e9                              ; 1000:619c
        CALL FUN_1000_5e92                              ; 1000:619f
        MOV DS:[0A478h], AL                             ; 1000:61a2
        CALL FUN_1000_62e9                              ; 1000:61a5
        CALL FUN_1000_5e92                              ; 1000:61a8
        MOV DS:[0A479h], AL                             ; 1000:61ab
        CALL FUN_1000_62e9                              ; 1000:61ae
        CALL FUN_1000_5e92                              ; 1000:61b1
        MOV DS:[0A47Ah], AL                             ; 1000:61b4
        CALL FUN_1000_62e9                              ; 1000:61b7
        CALL FUN_1000_5e92                              ; 1000:61ba
        MOV DS:[0A47Bh], AL                             ; 1000:61bd
        CALL FUN_1000_62e9                              ; 1000:61c0
        CALL FUN_1000_5e92                              ; 1000:61c3
        MOV DS:[0A480h], AL                             ; 1000:61c6
        CALL FUN_1000_62e9                              ; 1000:61c9
        CALL FUN_1000_5e92                              ; 1000:61cc
        CMP AL, BL                                      ; 1000:61cf
        JNZ SHORT LAB_1000_6192                         ; 1000:61d1
        CALL FUN_1000_5e92                              ; 1000:61d3
        CMP AL, BH                                      ; 1000:61d6
        JNZ SHORT LAB_1000_6192                         ; 1000:61d8
        MOV AL, DS:[local_side]                         ; 1000:61da
        CMP AL, BYTE PTR DS:[0A480h]                    ; 1000:61dd
        JZ SHORT LAB_1000_6192                          ; 1000:61e1
        CMP BYTE PTR DS:[0A473h], 0                     ; 1000:61e3
        JNZ SHORT LAB_1000_6207                         ; 1000:61e8
LAB_1000_61ea:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_61ea            ; 1000:61ea
        CMP BYTE PTR DS:[0A20Ch], 80h                   ; 1000:61f0
        JNZ SHORT LAB_1000_6219                         ; 1000:61f5
        MOV SI, 0A20Dh                                  ; 1000:61f7
        MOV DI, 0A474h                                  ; 1000:61fa
        MOV CX, 4h                                      ; 1000:61fd
        REP MOVSB                                       ; 1000:6200
        MOV BYTE PTR DS:[0A20Ch], 0                     ; 1000:6202
; 1000:6207
LAB_1000_6207:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6207            ; 1000:6207
        MOV AL, DS:[0A470h]                             ; 1000:620d
        SUB AL, BYTE PTR DS:[0A473h]                    ; 1000:6210
        CALL FUN_1000_5ebe                              ; 1000:6214
        JNC SHORT LAB_1000_621a                         ; 1000:6217
; 1000:6219
LAB_1000_6219:
        RET                                             ; 1000:6219
; 1000:621a
LAB_1000_621a:
        MOV WORD PTR DS:[0A471h], 0                     ; 1000:621a
        CALL FUN_1000_62dd                              ; 1000:6220
LAB_1000_6223:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6223            ; 1000:6223
        MOV AL, DS:[0A474h]                             ; 1000:6229
        CALL FUN_1000_5ebe                              ; 1000:622c
        JC SHORT LAB_1000_6219                          ; 1000:622f
        CALL FUN_1000_62dd                              ; 1000:6231
LAB_1000_6234:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6234            ; 1000:6234
        MOV AL, DS:[0A475h]                             ; 1000:623a
        CALL FUN_1000_5ebe                              ; 1000:623d
        JC SHORT LAB_1000_6219                          ; 1000:6240
        CALL FUN_1000_62dd                              ; 1000:6242
LAB_1000_6245:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6245            ; 1000:6245
        MOV AL, DS:[0A476h]                             ; 1000:624b
        CALL FUN_1000_5ebe                              ; 1000:624e
        JC SHORT LAB_1000_6219                          ; 1000:6251
        CALL FUN_1000_62dd                              ; 1000:6253
LAB_1000_6256:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6256            ; 1000:6256
        MOV AL, DS:[0A477h]                             ; 1000:625c
        CALL FUN_1000_5ebe                              ; 1000:625f
        JC SHORT LAB_1000_6219                          ; 1000:6262
        CALL FUN_1000_62dd                              ; 1000:6264
LAB_1000_6267:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6267            ; 1000:6267
        MOV AL, DS:[local_side]                         ; 1000:626d
        CALL FUN_1000_5ebe                              ; 1000:6270
        JC SHORT LAB_1000_62b6                          ; 1000:6273
        CALL FUN_1000_62dd                              ; 1000:6275
LAB_1000_6278:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6278            ; 1000:6278
        MOV AL, DS:[0A471h]                             ; 1000:627e
        CALL FUN_1000_5ebe                              ; 1000:6281
        JC SHORT LAB_1000_62b6                          ; 1000:6284
LAB_1000_6286:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_6286            ; 1000:6286
        MOV AL, DS:[0A472h]                             ; 1000:628c
        CALL FUN_1000_5ebe                              ; 1000:628f
        JC SHORT LAB_1000_62b6                          ; 1000:6292
        CMP BYTE PTR DS:[0A473h], 0                     ; 1000:6294
        JZ SHORT LAB_1000_629e                          ; 1000:6299
        JMP NEAR PTR LAB_1000_6151                      ; 1000:629b
; 1000:629e
LAB_1000_629e:
        ADD BYTE PTR DS:[0A470h], 1h                    ; 1000:629e
        MOV SI, 0A478h                                  ; 1000:62a3
        MOV DI, 0A47Ch                                  ; 1000:62a6
        MOV CX, 4h                                      ; 1000:62a9
        REP MOVSB                                       ; 1000:62ac
        MOV BYTE PTR DS:[0A20Ch], 1h                    ; 1000:62ae
        JMP NEAR PTR LAB_1000_6151                      ; 1000:62b3
; 1000:62b6
LAB_1000_62b6:
        RET                                             ; 1000:62b6
; 1000:62b7
LAB_1000_62b7:
        MOV WORD PTR DS:[link_resume], OFFSET LAB_1000_62b7            ; 1000:62b7
        CALL FUN_1000_62cf                              ; 1000:62bd
        CALL FUN_1000_5e92                              ; 1000:62c0
        JNC SHORT LAB_1000_62b7                         ; 1000:62c3
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:62c5
        JNZ SHORT LAB_1000_62b6                         ; 1000:62ca
        JMP NEAR PTR LAB_1000_6151                      ; 1000:62cc

; ------------------------------------------------------------
; 1000:62cf
FUN_1000_62cf:
        CMP WORD PTR DS:[sound_long], 0                 ; 1000:62cf
        JNZ SHORT LAB_1000_62dc                         ; 1000:62d4
        MOV WORD PTR DS:[sound_long], 1h                ; 1000:62d6
; 1000:62dc
LAB_1000_62dc:
        RET                                             ; 1000:62dc

; ------------------------------------------------------------
; 1000:62dd
FUN_1000_62dd:
        MOV BX, WORD PTR DS:[0A471h]                    ; 1000:62dd
        CALL FUN_1000_62e9                              ; 1000:62e1
        MOV WORD PTR DS:[0A471h], BX                    ; 1000:62e4
        RET                                             ; 1000:62e8

; ------------------------------------------------------------
; 1000:62e9
FUN_1000_62e9:
        PUSH DX                                         ; 1000:62e9
        XOR DX, DX                                      ; 1000:62ea
        XOR AL, BH                                      ; 1000:62ec
        JP SHORT LAB_1000_62f3                          ; 1000:62ee
        MOV DL, 2h                                      ; 1000:62f0
        STC                                             ; 1000:62f2
; 1000:62f3
LAB_1000_62f3:
        RCR AL, 1h                                      ; 1000:62f3
        MOV DH, AL                                      ; 1000:62f5
        RCR DL, 1h                                      ; 1000:62f7
        MOV AH, DL                                      ; 1000:62f9
        RCR AL, 1h                                      ; 1000:62fb
        RCR DL, 1h                                      ; 1000:62fd
        XOR AL, DH                                      ; 1000:62ff
        MOV DH, AL                                      ; 1000:6301
        MOV AL, DL                                      ; 1000:6303
        XOR AL, AH                                      ; 1000:6305
        XOR AL, BL                                      ; 1000:6307
        MOV BH, AL                                      ; 1000:6309
        MOV BL, DH                                      ; 1000:630b
        POP DX                                          ; 1000:630d
        RET                                             ; 1000:630e
; 1000:630f
        DB  00h                                         ; 1000:630f  .


; ------------------------------------------------------------
; 1000:6310
FUN_1000_6310:
        MOV DI, 0A212h                                  ; 1000:6310
        MOV SI, 0A226h                                  ; 1000:6313
        MOV BX, 0                                       ; 1000:6316
; 1000:6319
LAB_1000_6319:
        CMP BYTE PTR [SI], 6Dh                          ; 1000:6319
        JNZ SHORT LAB_1000_633d                         ; 1000:631c
        CMP BYTE PTR [BX + 89E0h], 0                    ; 1000:631e
        JNZ SHORT LAB_1000_633d                         ; 1000:6323
        PUSH BX                                         ; 1000:6325
        PUSH SI                                         ; 1000:6326
        PUSH DI                                         ; 1000:6327
        CALL FUN_1000_634b                              ; 1000:6328
        POP DI                                          ; 1000:632b
        POP SI                                          ; 1000:632c
        POP BX                                          ; 1000:632d
        STOSB                                           ; 1000:632e
        MOV AL, 0                                       ; 1000:632f
        STOSB                                           ; 1000:6331
        MOV AL, 0                                       ; 1000:6332
        STOSB                                           ; 1000:6334
        MOV AL, 0                                       ; 1000:6335
        STOSB                                           ; 1000:6337
        MOV AL, 1h                                      ; 1000:6338
        STOSB                                           ; 1000:633a
        JMP SHORT LAB_1000_6340                         ; 1000:633b
; 1000:633d
LAB_1000_633d:
        ADD DI, 5h                                      ; 1000:633d
; 1000:6340
LAB_1000_6340:
        ADD SI, 0Bh                                     ; 1000:6340
        INC BL                                          ; 1000:6343
        CMP BL, 4h                                      ; 1000:6345
        JC SHORT LAB_1000_6319                          ; 1000:6348
        RET                                             ; 1000:634a

; ------------------------------------------------------------
; 1000:634b
FUN_1000_634b:
        MOV BYTE PTR DS:[current_side], BL              ; 1000:634b
        CALL pick_ptr                                   ; 1000:634f
        ; ptr table -> 1000:635a  [ptr] 1000:a268 1000:a269 1000:a26a 1000:a26b
; 1000:6352
        DB  68h, 0A2h, 69h, 0A2h, 6Ah, 0A2h, 6Bh, 0A2h  ; 1000:6352  h.i.j.k.

; 1000:635a
LAB_1000_635a:
        MOV AL, BYTE PTR [BX]                           ; 1000:635a
        AND AL, AL                                      ; 1000:635c
        JZ SHORT LAB_1000_6365                          ; 1000:635e
        DEC BYTE PTR [BX]                               ; 1000:6360
        XOR AL, AL                                      ; 1000:6362
        RET                                             ; 1000:6364
; 1000:6365
LAB_1000_6365:
        MOV AL, DS:[computer_speed]                     ; 1000:6365
        MOV AH, 14h                                     ; 1000:6368
        AND AL, AL                                      ; 1000:636a
        JZ SHORT LAB_1000_637c                          ; 1000:636c
        MOV AH, 0Dh                                     ; 1000:636e
        DEC AL                                          ; 1000:6370
        JZ SHORT LAB_1000_637c                          ; 1000:6372
        DEC AL                                          ; 1000:6374
        MOV AH, 6h                                      ; 1000:6376
        JZ SHORT LAB_1000_637c                          ; 1000:6378
        MOV AH, 0                                       ; 1000:637a
; 1000:637c
LAB_1000_637c:
        MOV BYTE PTR [BX], AH                           ; 1000:637c
        CALL FUN_1000_63ec                              ; 1000:637e
        JNZ SHORT LAB_1000_6386                         ; 1000:6381
        MOV AL, 85h                                     ; 1000:6383
        RET                                             ; 1000:6385
; 1000:6386
LAB_1000_6386:
        CALL pick_ptr                                   ; 1000:6386
        ; ptr table -> 1000:6391  [ptr] 1000:a275 1000:a276 1000:a277 1000:a278
; 1000:6389
        DB  75h, 0A2h, 76h, 0A2h, 77h, 0A2h, 78h, 0A2h  ; 1000:6389  u.v.w.x.

; 1000:6391
LAB_1000_6391:
        MOV AL, BYTE PTR [BX]                           ; 1000:6391
        AND AL, AL                                      ; 1000:6393
        JZ SHORT LAB_1000_639b                          ; 1000:6395
        MOV BYTE PTR [BX], 0                            ; 1000:6397
        RET                                             ; 1000:639a
; 1000:639b
LAB_1000_639b:
        CALL pick_ptr                                   ; 1000:639b
        ; ptr table -> 1000:63a6  [ptr] 1000:89d4 1000:89d5 1000:89d6 1000:89d7
; 1000:639e
        DB  0D4h, 89h, 0D5h, 89h, 0D6h, 89h, 0D7h, 89h  ; 1000:639e  ........

; 1000:63a6
LAB_1000_63a6:
        MOV AL, BYTE PTR [BX]                           ; 1000:63a6
        MOV CX, 4h                                      ; 1000:63a8
; 1000:63ab
LAB_1000_63ab:
        PUSH CX                                         ; 1000:63ab
        INC AL                                          ; 1000:63ac
        AND AL, 3h                                      ; 1000:63ae
        PUSH AX                                         ; 1000:63b0
        CALL FUN_1000_2a0c                              ; 1000:63b1
        JZ SHORT LAB_1000_63bb                          ; 1000:63b4
        CALL FUN_1000_673a                              ; 1000:63b6
        JC SHORT LAB_1000_63c2                          ; 1000:63b9
; 1000:63bb
LAB_1000_63bb:
        POP AX                                          ; 1000:63bb
        POP CX                                          ; 1000:63bc
        LOOP LAB_1000_63ab                              ; 1000:63bd
        XOR AL, AL                                      ; 1000:63bf
        RET                                             ; 1000:63c1
; 1000:63c2
LAB_1000_63c2:
        POP AX                                          ; 1000:63c2
        POP CX                                          ; 1000:63c3
        PUSH BX                                         ; 1000:63c4
        CALL pick_ptr                                   ; 1000:63c5
        ; ptr table -> 1000:63d0  [ptr] 1000:89d4 1000:89d5 1000:89d6 1000:89d7
; 1000:63c8
        DB  0D4h, 89h, 0D5h, 89h, 0D6h, 89h, 0D7h, 89h  ; 1000:63c8  ........

; 1000:63d0
LAB_1000_63d0:
        AND BYTE PTR [BX], 0ECh                         ; 1000:63d0
        OR BYTE PTR [BX], AL                            ; 1000:63d3
        POP BX                                          ; 1000:63d5
        MOV AH, AL                                      ; 1000:63d6
        MOV AL, BL                                      ; 1000:63d8
        PUSH AX                                         ; 1000:63da
        PUSH BX                                         ; 1000:63db
        CALL pick_ptr                                   ; 1000:63dc
        ; ptr table -> 1000:63e7  [ptr] 1000:a275 1000:a276 1000:a277 1000:a278
; 1000:63df
        DB  75h, 0A2h, 76h, 0A2h, 77h, 0A2h, 78h, 0A2h  ; 1000:63df  u.v.w.x.

; 1000:63e7
LAB_1000_63e7:
        POP AX                                          ; 1000:63e7
        MOV BYTE PTR [BX], AH                           ; 1000:63e8
        POP AX                                          ; 1000:63ea
        RET                                             ; 1000:63eb

; ------------------------------------------------------------
; 1000:63ec
FUN_1000_63ec:
        CMP BYTE PTR DS:[frame_count], 0Ah              ; 1000:63ec
        JNC SHORT LAB_1000_63f4                         ; 1000:63f1
        RET                                             ; 1000:63f3
; 1000:63f4
LAB_1000_63f4:
        MOV BYTE PTR DS:[0A490h], 0                     ; 1000:63f4
        CALL pick_ptr                                   ; 1000:63f9
        ; ptr table -> 1000:6404  [ptr] 1000:8c64 1000:8d50 1000:8e3c 1000:8f28
; 1000:63fc
        DB  64h, 8Ch, 50h, 8Dh, 3Ch, 8Eh, 28h, 8Fh      ; 1000:63fc  d.P.<.(.

; 1000:6404
LAB_1000_6404:
        MOV SI, BX                                      ; 1000:6404
        MOV CL, 0                                       ; 1000:6406
; 1000:6408
LAB_1000_6408:
        TEST BYTE PTR [SI], 80h                         ; 1000:6408
        JZ SHORT LAB_1000_6445                          ; 1000:640b
        INC BYTE PTR DS:[0A490h]                        ; 1000:640d
        PUSH SI                                         ; 1000:6411
        PUSH CX                                         ; 1000:6412
        CMP WORD PTR [SI + 24h], 0                      ; 1000:6413
        JNZ SHORT LAB_1000_643d                         ; 1000:6417
        MOV BYTE PTR [SI + 11h], 0                      ; 1000:6419
        CALL FUN_1000_437a                              ; 1000:641d
        MOV BYTE PTR [SI + 0Ah], AL                     ; 1000:6420
        MOV AX, 0Ch                                     ; 1000:6423
        MUL CL                                          ; 1000:6426
        MOV BYTE PTR [SI + 23h], AL                     ; 1000:6428
        MOV AX, 320h                                    ; 1000:642b
        XOR DX, DX                                      ; 1000:642e
        MUL CX                                          ; 1000:6430
        ADD AX, WORD PTR 0BB8h                          ; 1000:6432
        MOV WORD PTR [SI + 26h], AX                     ; 1000:6435
        MOV WORD PTR [SI + 24h], OFFSET FUN_1000_6455 ; 1000:6438
; 1000:643d
LAB_1000_643d:
        CALL WORD PTR [SI + 24h]                        ; 1000:643d
        CALL FUN_1000_6721                              ; 1000:6440
        POP CX                                          ; 1000:6443
        POP SI                                          ; 1000:6444
; 1000:6445
LAB_1000_6445:
        ADD SI, 3Bh                                     ; 1000:6445
        INC CL                                          ; 1000:6448
        CMP CL, 4h                                      ; 1000:644a
        JNZ SHORT LAB_1000_6408                         ; 1000:644d
        TEST BYTE PTR DS:[0A490h], 0FFh                 ; 1000:644f
        RET                                             ; 1000:6454

; ------------------------------------------------------------
; 1000:6455
FUN_1000_6455:
        CALL pick_ptr                                   ; 1000:6455
        ; ptr table -> 1000:6460  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:6458
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:6458  ..".0.>.

; 1000:6460
LAB_1000_6460:
        CMP WORD PTR [BX + 8h], 0                       ; 1000:6460
        JZ SHORT LAB_1000_648b                          ; 1000:6464
        MOV BYTE PTR [SI + 11h], 0                      ; 1000:6466
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:646a
        CMP AX, WORD PTR [SI + 26h]                     ; 1000:646d
        JC SHORT LAB_1000_648a                          ; 1000:6470
        CALL FUN_1000_6801                              ; 1000:6472
        CMP AL, BYTE PTR [SI + 23h]                     ; 1000:6475
        JNC SHORT LAB_1000_648b                         ; 1000:6478
        CMP BYTE PTR [SI + 23h], 0                      ; 1000:647a
        JZ SHORT LAB_1000_648a                          ; 1000:647e
        TEST BYTE PTR DS:[frame_count], 3h              ; 1000:6480
        JNZ SHORT LAB_1000_648a                         ; 1000:6485
        DEC BYTE PTR [SI + 23h]                         ; 1000:6487
; 1000:648a
LAB_1000_648a:
        RET                                             ; 1000:648a
; 1000:648b
LAB_1000_648b:
        MOV WORD PTR [SI + 24h], OFFSET LAB_1000_649a ; 1000:648b
        CALL FUN_1000_437a                              ; 1000:6490
        AND AL, 0Fh                                     ; 1000:6493
        ADD AL, 7h                                      ; 1000:6495
        JMP NEAR PTR FUN_1000_666c                      ; 1000:6497
; 1000:649a
LAB_1000_649a:
        CMP BYTE PTR [SI + 14h], 0                      ; 1000:649a
        JZ SHORT LAB_1000_64ab                          ; 1000:649e
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:64a0
        JZ SHORT LAB_1000_64b0                          ; 1000:64a5
        DEC BYTE PTR [SI + 14h]                         ; 1000:64a7
        RET                                             ; 1000:64aa
; 1000:64ab
LAB_1000_64ab:
        MOV WORD PTR [SI + 24h], OFFSET LAB_1000_64b1 ; 1000:64ab
; 1000:64b0
LAB_1000_64b0:
        RET                                             ; 1000:64b0
; 1000:64b1
LAB_1000_64b1:
        TEST BYTE PTR [SI], 44h                         ; 1000:64b1
        JZ SHORT LAB_1000_64c5                          ; 1000:64b4
        CMP WORD PTR [SI + 8h], WORD PTR 0FA0h          ; 1000:64b6
        JC SHORT LAB_1000_64c4                          ; 1000:64bb
        CMP WORD PTR [SI + 8h], WORD PTR 3E80h          ; 1000:64bd
        JC SHORT LAB_1000_64c5                          ; 1000:64c2
; 1000:64c4
LAB_1000_64c4:
        RET                                             ; 1000:64c4
; 1000:64c5
LAB_1000_64c5:
        CMP WORD PTR [SI + 8h], WORD PTR 61A8h          ; 1000:64c5
        JC SHORT LAB_1000_64e5                          ; 1000:64ca
        CMP BYTE PTR [SI + 7h], 8h                      ; 1000:64cc
        JC SHORT LAB_1000_64e5                          ; 1000:64d0
        CMP BYTE PTR [SI + 2Ah], 6h                     ; 1000:64d2
        JC SHORT LAB_1000_64e5                          ; 1000:64d6
        CALL FUN_1000_6801                              ; 1000:64d8
        CMP AL, 14h                                     ; 1000:64db
        JC SHORT LAB_1000_64e5                          ; 1000:64dd
        MOV WORD PTR [SI + 24h], OFFSET LAB_1000_667a ; 1000:64df
        RET                                             ; 1000:64e4
; 1000:64e5
LAB_1000_64e5:
        TEST BYTE PTR [SI + 28h], 0FFh                  ; 1000:64e5
        JNZ SHORT LAB_1000_64ee                         ; 1000:64e9
        JMP NEAR PTR LAB_1000_65d5                      ; 1000:64eb
; 1000:64ee
LAB_1000_64ee:
        TEST BYTE PTR [SI + 28h], 8h                    ; 1000:64ee
        JZ SHORT LAB_1000_64ff                          ; 1000:64f2
        CMP BYTE PTR [SI + 2Ah], 4h                     ; 1000:64f4
        JA SHORT LAB_1000_64ff                          ; 1000:64f8
        MOV AL, 3h                                      ; 1000:64fa
        JMP NEAR PTR LAB_1000_65fd                      ; 1000:64fc
; 1000:64ff
LAB_1000_64ff:
        TEST BYTE PTR [SI + 28h], 20h                   ; 1000:64ff
        JZ SHORT LAB_1000_6511                          ; 1000:6503
        CMP WORD PTR [SI + 8h], WORD PTR 0DACh          ; 1000:6505
        JA SHORT LAB_1000_6511                          ; 1000:650a
        MOV AL, 0Bh                                     ; 1000:650c
        JMP NEAR PTR LAB_1000_65fd                      ; 1000:650e
; 1000:6511
LAB_1000_6511:
        TEST BYTE PTR [SI + 28h], 2h                    ; 1000:6511
        JZ SHORT LAB_1000_6522                          ; 1000:6515
        CMP BYTE PTR [SI + 7h], 5h                      ; 1000:6517
        JA SHORT LAB_1000_6522                          ; 1000:651b
        MOV AL, 9h                                      ; 1000:651d
        JMP NEAR PTR LAB_1000_65fd                      ; 1000:651f
; 1000:6522
LAB_1000_6522:
        TEST BYTE PTR [SI + 28h], 1h                    ; 1000:6522
        JZ SHORT LAB_1000_6534                          ; 1000:6526
        CMP WORD PTR [SI + 8h], WORD PTR 2AF8h          ; 1000:6528
        JA SHORT LAB_1000_6534                          ; 1000:652d
        MOV AL, 2h                                      ; 1000:652f
        JMP NEAR PTR LAB_1000_65fd                      ; 1000:6531
; 1000:6534
LAB_1000_6534:
        TEST BYTE PTR [SI + 28h], 4h                    ; 1000:6534
        JZ SHORT LAB_1000_6545                          ; 1000:6538
        CMP BYTE PTR [SI + 0Fh], 0Ah                    ; 1000:653a
        JA SHORT LAB_1000_6545                          ; 1000:653e
        MOV AL, 5h                                      ; 1000:6540
        JMP NEAR PTR LAB_1000_65fd                      ; 1000:6542
; 1000:6545
LAB_1000_6545:
        TEST BYTE PTR [SI + 28h], 80h                   ; 1000:6545
        JZ SHORT LAB_1000_656f                          ; 1000:6549
        CALL pick_ptr                                   ; 1000:654b
        ; ptr table -> 1000:6556  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:654e
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:654e  ..".0.>.

; 1000:6556
LAB_1000_6556:
        CMP WORD PTR [BX + 8h], 0                       ; 1000:6556
        JZ SHORT LAB_1000_656f                          ; 1000:655a
        CMP WORD PTR [BX + 8h], WORD PTR 1D4Ch          ; 1000:655c
        JA SHORT LAB_1000_656f                          ; 1000:6561
        CMP WORD PTR [SI + 8h], WORD PTR 4E20h          ; 1000:6563
        JC SHORT LAB_1000_656f                          ; 1000:6568
        MOV AL, 4h                                      ; 1000:656a
        JMP NEAR PTR LAB_1000_65fd                      ; 1000:656c
; 1000:656f
LAB_1000_656f:
        TEST BYTE PTR [SI + 28h], 2h                    ; 1000:656f
        JZ SHORT LAB_1000_6580                          ; 1000:6573
        CMP BYTE PTR [SI + 7h], 9h                      ; 1000:6575
        JNC SHORT LAB_1000_6580                         ; 1000:6579
        MOV AL, 9h                                      ; 1000:657b
        JMP SHORT LAB_1000_65fd                         ; 1000:657d
; 1000:657f
        DB  90h                                         ; 1000:657f  .

; 1000:6580
LAB_1000_6580:
        TEST BYTE PTR [SI + 28h], 40h                   ; 1000:6580
        JZ SHORT LAB_1000_6591                          ; 1000:6584
        TEST BYTE PTR [SI + 16h], 40h                   ; 1000:6586
        JZ SHORT LAB_1000_6591                          ; 1000:658a
        MOV AL, 0Ah                                     ; 1000:658c
        JMP SHORT LAB_1000_65fd                         ; 1000:658e
; 1000:6590
        DB  90h                                         ; 1000:6590  .

; 1000:6591
LAB_1000_6591:
        TEST BYTE PTR [SI + 28h], 80h                   ; 1000:6591
        JZ SHORT LAB_1000_65a3                          ; 1000:6595
        CMP WORD PTR [SI + 8h], WORD PTR 7D0h           ; 1000:6597
        JA SHORT LAB_1000_65a3                          ; 1000:659c
        MOV AL, 4h                                      ; 1000:659e
        JMP SHORT LAB_1000_65fd                         ; 1000:65a0
; 1000:65a2
        DB  90h                                         ; 1000:65a2  .

; 1000:65a3
LAB_1000_65a3:
        TEST BYTE PTR [SI + 28h], 1h                    ; 1000:65a3
        JZ SHORT LAB_1000_65ae                          ; 1000:65a7
        MOV AL, 2h                                      ; 1000:65a9
        JMP SHORT LAB_1000_65fd                         ; 1000:65ab
; 1000:65ad
        DB  90h                                         ; 1000:65ad  .

; 1000:65ae
LAB_1000_65ae:
        TEST BYTE PTR [SI + 28h], 4h                    ; 1000:65ae
        JZ SHORT LAB_1000_65bf                          ; 1000:65b2
        CMP BYTE PTR [SI + 0Fh], 32h                    ; 1000:65b4
        JA SHORT LAB_1000_65bf                          ; 1000:65b8
        MOV AL, 5h                                      ; 1000:65ba
        JMP SHORT LAB_1000_65fd                         ; 1000:65bc
; 1000:65be
        DB  90h                                         ; 1000:65be  .

; 1000:65bf
LAB_1000_65bf:
        TEST BYTE PTR [SI + 28h], 10h                   ; 1000:65bf
        JZ SHORT LAB_1000_65ca                          ; 1000:65c3
        MOV AL, 1h                                      ; 1000:65c5
        JMP SHORT LAB_1000_65fd                         ; 1000:65c7
; 1000:65c9
        DB  90h                                         ; 1000:65c9  .

; 1000:65ca
LAB_1000_65ca:
        TEST BYTE PTR [SI + 28h], 40h                   ; 1000:65ca
        JZ SHORT LAB_1000_65d5                          ; 1000:65ce
        MOV AL, 0Ah                                     ; 1000:65d0
        JMP SHORT LAB_1000_65fd                         ; 1000:65d2
; 1000:65d4
        DB  90h                                         ; 1000:65d4  .

; 1000:65d5
LAB_1000_65d5:
        TEST BYTE PTR [SI + 16h], 40h                   ; 1000:65d5
        JZ SHORT LAB_1000_65e7                          ; 1000:65d9
        CMP WORD PTR [SI + 8h], WORD PTR 1F40h          ; 1000:65db
        JA SHORT LAB_1000_6605                          ; 1000:65e0
        MOV AL, 8h                                      ; 1000:65e2
        JMP SHORT LAB_1000_65fd                         ; 1000:65e4
; 1000:65e6
        DB  90h                                         ; 1000:65e6  .

; 1000:65e7
LAB_1000_65e7:
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:65e7
        MOV AL, 2h                                      ; 1000:65ec
        JNZ SHORT LAB_1000_65fd                         ; 1000:65ee
        CALL FUN_1000_6801                              ; 1000:65f0
        CMP AL, BYTE PTR DS:[objects_per_level]         ; 1000:65f3
        MOV AL, 2h                                      ; 1000:65f7
        JZ SHORT LAB_1000_65fd                          ; 1000:65f9
        MOV AL, 1h                                      ; 1000:65fb
; 1000:65fd
LAB_1000_65fd:
        MOV BYTE PTR [SI + 11h], AL                     ; 1000:65fd
        MOV WORD PTR [SI + 24h], OFFSET LAB_1000_660a ; 1000:6600
; 1000:6605
LAB_1000_6605:
        MOV AL, 5h                                      ; 1000:6605
        JMP SHORT FUN_1000_666c                         ; 1000:6607
; 1000:6609
        DB  90h                                         ; 1000:6609  .

; 1000:660a
LAB_1000_660a:
        MOV AL, BYTE PTR [SI + 11h]                     ; 1000:660a
        TEST AL, 80h                                    ; 1000:660d
        JNZ SHORT LAB_1000_6659                         ; 1000:660f
        AND AL, 1Fh                                     ; 1000:6611
        CMP AL, 4h                                      ; 1000:6613
        JZ SHORT LAB_1000_6662                          ; 1000:6615
        CMP AL, 1h                                      ; 1000:6617
        JNZ SHORT LAB_1000_6624                         ; 1000:6619
        TEST BYTE PTR [SI + 28h], 0EFh                  ; 1000:661b
        JNZ SHORT LAB_1000_6659                         ; 1000:661f
        JMP SHORT LAB_1000_6633                         ; 1000:6621
; 1000:6623
        DB  90h                                         ; 1000:6623  .

; 1000:6624
LAB_1000_6624:
        CMP AL, 6h                                      ; 1000:6624
        JZ SHORT LAB_1000_6644                          ; 1000:6626
        CMP AL, 7h                                      ; 1000:6628
        JZ SHORT LAB_1000_6644                          ; 1000:662a
        CMP WORD PTR [SI + 12h], WORD PTR 1194h         ; 1000:662c
        JA SHORT LAB_1000_6659                          ; 1000:6631
; 1000:6633
LAB_1000_6633:
        AND AL, 1Fh                                     ; 1000:6633
        JZ SHORT LAB_1000_6659                          ; 1000:6635
        CMP AL, 8h                                      ; 1000:6637
        JNZ SHORT LAB_1000_6662                         ; 1000:6639
        TEST BYTE PTR [SI + 16h], 42h                   ; 1000:663b
        JZ SHORT LAB_1000_6659                          ; 1000:663f
        JMP SHORT LAB_1000_6662                         ; 1000:6641
; 1000:6643
        DB  90h                                         ; 1000:6643  .

; 1000:6644
LAB_1000_6644:
        CMP WORD PTR [SI + 8h], WORD PTR 2EE0h          ; 1000:6644
        JC SHORT LAB_1000_6659                          ; 1000:6649
        CMP BYTE PTR [SI + 7h], 1h                      ; 1000:664b
        JC SHORT LAB_1000_6662                          ; 1000:664f
        TEST BYTE PTR [SI + 16h], 63h                   ; 1000:6651
        MOV AL, 5h                                      ; 1000:6655
        JNZ SHORT FUN_1000_666c                         ; 1000:6657
; 1000:6659
LAB_1000_6659:
        MOV BYTE PTR [SI + 11h], 0                      ; 1000:6659
        MOV WORD PTR [SI + 24h], OFFSET LAB_1000_64b1 ; 1000:665d
; 1000:6662
LAB_1000_6662:
        CMP WORD PTR [SI + 8h], WORD PTR 2328h          ; 1000:6662
        MOV AL, 0Ah                                     ; 1000:6667
        JA SHORT FUN_1000_666c                          ; 1000:6669
        RET                                             ; 1000:666b

; ------------------------------------------------------------
; 1000:666c
FUN_1000_666c:
        MOV BYTE PTR [SI + 14h], AL                     ; 1000:666c
        MOV AL, BYTE PTR [SI + 0Bh]                     ; 1000:666f
        AND AL, 0Fh                                     ; 1000:6672
        OR AL, 0B0h                                     ; 1000:6674
        MOV BYTE PTR [SI + 0Bh], AL                     ; 1000:6676
        RET                                             ; 1000:6679
; 1000:667a
LAB_1000_667a:
        CMP WORD PTR [SI + 8h], WORD PTR 2710h          ; 1000:667a
        JC SHORT LAB_1000_668d                          ; 1000:667f
        CMP BYTE PTR [SI + 7h], 2h                      ; 1000:6681
        JC SHORT LAB_1000_668d                          ; 1000:6685
        CMP BYTE PTR [SI + 2Ah], 3h                     ; 1000:6687
        JNC SHORT LAB_1000_6697                         ; 1000:668b
; 1000:668d
LAB_1000_668d:
        MOV WORD PTR [SI + 24h], OFFSET LAB_1000_64b1 ; 1000:668d
        MOV BYTE PTR [SI + 11h], 0                      ; 1000:6692
        RET                                             ; 1000:6696
; 1000:6697
LAB_1000_6697:
        MOV AL, BYTE PTR [SI + 11h]                     ; 1000:6697
        AND AL, 1Fh                                     ; 1000:669a
        JNZ SHORT LAB_1000_66fe                         ; 1000:669c
        TEST WORD PTR [SI + 8h], 1h                     ; 1000:669e
        MOV AL, 6h                                      ; 1000:66a3
        JNZ SHORT LAB_1000_66a9                         ; 1000:66a5
        MOV AL, 7h                                      ; 1000:66a7
; 1000:66a9
LAB_1000_66a9:
        CMP BYTE PTR DS:[current_side], 1h              ; 1000:66a9
        JZ SHORT LAB_1000_66bb                          ; 1000:66ae
        MOV AL, 6h                                      ; 1000:66b0
        CMP BYTE PTR DS:[current_side], 2h              ; 1000:66b2
        JZ SHORT LAB_1000_66bb                          ; 1000:66b7
        MOV AL, 7h                                      ; 1000:66b9
; 1000:66bb
LAB_1000_66bb:
        TEST BYTE PTR DS:[mode_bits], 2h                ; 1000:66bb
        JZ SHORT LAB_1000_66f5                          ; 1000:66c0
        MOV AH, BYTE PTR DS:[current_side]              ; 1000:66c2
        CMP AH, BYTE PTR [SI + 5h]                      ; 1000:66c6
        JNZ SHORT LAB_1000_66d0                         ; 1000:66c9
        MOV AL, 0Ch                                     ; 1000:66cb
        JMP SHORT LAB_1000_66f5                         ; 1000:66cd
; 1000:66cf
        DB  90h                                         ; 1000:66cf  .

; 1000:66d0
LAB_1000_66d0:
        PUSH AX                                         ; 1000:66d0
        MOV AL, DS:[current_side]                       ; 1000:66d1
        PUSH AX                                         ; 1000:66d4
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:66d5
        MOV DS:[current_side], AL                       ; 1000:66d8
        CALL pick_ptr                                   ; 1000:66db
        ; ptr table -> 1000:66e6  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
; 1000:66de
        DB  14h, 90h, 22h, 90h, 30h, 90h, 3Eh, 90h      ; 1000:66de  ..".0.>.

; 1000:66e6
LAB_1000_66e6:
        POP AX                                          ; 1000:66e6
        MOV DS:[current_side], AL                       ; 1000:66e7
        POP AX                                          ; 1000:66ea
        MOV AH, BYTE PTR [SI + 18h]                     ; 1000:66eb
        CMP AH, BYTE PTR [BX + 0Ch]                     ; 1000:66ee
        JNZ SHORT LAB_1000_66f5                         ; 1000:66f1
        MOV AL, 0Ch                                     ; 1000:66f3
; 1000:66f5
LAB_1000_66f5:
        MOV BYTE PTR [SI + 11h], AL                     ; 1000:66f5
; 1000:66f8
LAB_1000_66f8:
        MOV AL, 5h                                      ; 1000:66f8
        CALL FUN_1000_666c                              ; 1000:66fa
        RET                                             ; 1000:66fd
; 1000:66fe
LAB_1000_66fe:
        TEST BYTE PTR [SI + 11h], 80h                   ; 1000:66fe
        JNZ SHORT LAB_1000_66f8                         ; 1000:6702
        CMP WORD PTR [SI + 12h], WORD PTR 1F40h         ; 1000:6704
        JC SHORT LAB_1000_66f8                          ; 1000:6709
        MOV AL, BYTE PTR [SI + 11h]                     ; 1000:670b
        AND AL, 1Fh                                     ; 1000:670e
        CMP AL, 0Ch                                     ; 1000:6710
        JNZ SHORT LAB_1000_6717                         ; 1000:6712
        JMP NEAR PTR LAB_1000_668d                      ; 1000:6714
; 1000:6717
LAB_1000_6717:
        CMP AL, 6h                                      ; 1000:6717
        MOV AL, 6h                                      ; 1000:6719
        JNZ SHORT LAB_1000_671f                         ; 1000:671b
        MOV AL, 7h                                      ; 1000:671d
; 1000:671f
LAB_1000_671f:
        JMP SHORT LAB_1000_66f5                         ; 1000:671f

; ------------------------------------------------------------
; 1000:6721
FUN_1000_6721:
        TEST BYTE PTR [SI + 16h], 4h                    ; 1000:6721
        JZ SHORT LAB_1000_6739                          ; 1000:6725
        CMP BYTE PTR [SI + 2Ah], 3h                     ; 1000:6727
        JA SHORT LAB_1000_6739                          ; 1000:672b
        MOV AL, BYTE PTR [SI + 0Bh]                     ; 1000:672d
        AND AL, 0Fh                                     ; 1000:6730
        CMP AL, 3h                                      ; 1000:6732
        JBE SHORT LAB_1000_6739                         ; 1000:6734
        DEC BYTE PTR [SI + 0Bh]                         ; 1000:6736
; 1000:6739
LAB_1000_6739:
        RET                                             ; 1000:6739

; ------------------------------------------------------------
; 1000:673a
FUN_1000_673a:
        MOV BX, 0                                       ; 1000:673a
        TEST BYTE PTR [SI + 16h], 42h                   ; 1000:673d
        JZ SHORT LAB_1000_675e                          ; 1000:6741
        TEST BYTE PTR [SI + 16h], 40h                   ; 1000:6743
        JZ SHORT LAB_1000_6754                          ; 1000:6747
        CMP WORD PTR [SI + 8h], WORD PTR 1F4h           ; 1000:6749
        JA SHORT LAB_1000_6754                          ; 1000:674e
        MOV BL, 5Ah                                     ; 1000:6750
        STC                                             ; 1000:6752
        RET                                             ; 1000:6753
; 1000:6754
LAB_1000_6754:
        CMP WORD PTR [SI + 8h], WORD PTR 1B58h          ; 1000:6754
        JA SHORT LAB_1000_675e                          ; 1000:6759
        JMP SHORT LAB_1000_6788                         ; 1000:675b
; 1000:675d
        DB  90h                                         ; 1000:675d  .

; 1000:675e
LAB_1000_675e:
        CMP BYTE PTR [SI + 7h], 0                       ; 1000:675e
        JZ SHORT LAB_1000_678e                          ; 1000:6762
        TEST BYTE PTR [SI + 19h], 0FFh                  ; 1000:6764
        JNZ SHORT LAB_1000_6788                         ; 1000:6768
        MOV AL, BYTE PTR [SI + 11h]                     ; 1000:676a
        AND AL, 1Fh                                     ; 1000:676d
        CMP AL, 6h                                      ; 1000:676f
        JNZ SHORT LAB_1000_677a                         ; 1000:6771
        CMP WORD PTR [SI + 12h], WORD PTR 0FA0h         ; 1000:6773
        JC SHORT LAB_1000_6780                          ; 1000:6778
; 1000:677a
LAB_1000_677a:
        TEST BYTE PTR [SI + 16h], 63h                   ; 1000:677a
        JZ SHORT LAB_1000_678e                          ; 1000:677e
; 1000:6780
LAB_1000_6780:
        TEST BYTE PTR [SI + 15h], 0FFh                  ; 1000:6780
        JNZ SHORT LAB_1000_6788                         ; 1000:6784
        MOV BL, 20h                                     ; 1000:6786
; 1000:6788
LAB_1000_6788:
        CALL FUN_1000_67ed                              ; 1000:6788
        JMP SHORT LAB_1000_67a8                         ; 1000:678b
; 1000:678d
        DB  90h                                         ; 1000:678d  .

; 1000:678e
LAB_1000_678e:
        TEST BYTE PTR [SI + 19h], 0FFh                  ; 1000:678e
        JNZ SHORT LAB_1000_6788                         ; 1000:6792
        TEST BYTE PTR [SI + 16h], 50h                   ; 1000:6794
        JZ SHORT LAB_1000_67a5                          ; 1000:6798
        TEST BYTE PTR [SI + 15h], 0FFh                  ; 1000:679a
        JNZ SHORT LAB_1000_6788                         ; 1000:679e
        MOV BL, 50h                                     ; 1000:67a0
        JMP SHORT LAB_1000_67a8                         ; 1000:67a2
; 1000:67a4
        DB  90h                                         ; 1000:67a4  .

; 1000:67a5
LAB_1000_67a5:
        AND BYTE PTR [SI], 0CFh                         ; 1000:67a5
; 1000:67a8
LAB_1000_67a8:
        MOV DX, 50h                                     ; 1000:67a8
        MOV AH, 3h                                      ; 1000:67ab
        OR BYTE PTR [SI + 29h], 2h                      ; 1000:67ad
        MOV AL, BYTE PTR [SI + 11h]                     ; 1000:67b1
        CMP AL, 2h                                      ; 1000:67b4
        JZ SHORT LAB_1000_67d5                          ; 1000:67b6
        CMP AL, 3h                                      ; 1000:67b8
        JZ SHORT LAB_1000_67d5                          ; 1000:67ba
        CMP AL, 0Ah                                     ; 1000:67bc
        JZ SHORT LAB_1000_67d5                          ; 1000:67be
        CMP AL, 0Bh                                     ; 1000:67c0
        JZ SHORT LAB_1000_67d5                          ; 1000:67c2
        AND BYTE PTR [SI + 29h], 0FDh                   ; 1000:67c4
        CMP AL, 9h                                      ; 1000:67c8
        JZ SHORT LAB_1000_67d5                          ; 1000:67ca
        CMP AL, 6h                                      ; 1000:67cc
        JNZ SHORT LAB_1000_67e7                         ; 1000:67ce
        MOV DX, 0FAh                                    ; 1000:67d0
        MOV AH, 0Fh                                     ; 1000:67d3
; 1000:67d5
LAB_1000_67d5:
        TEST BYTE PTR DS:[frame_count], AH              ; 1000:67d5
        JNZ SHORT LAB_1000_67e7                         ; 1000:67d9
        CMP WORD PTR [SI + 12h], DX                     ; 1000:67db
        JA SHORT LAB_1000_67e7                          ; 1000:67de
        CMP BL, 0                                       ; 1000:67e0
        JNZ SHORT LAB_1000_67e7                         ; 1000:67e3
        MOV BL, 4Dh                                     ; 1000:67e5
; 1000:67e7
LAB_1000_67e7:
        AND BX, BX                                      ; 1000:67e7
        JZ SHORT LAB_1000_67ec                          ; 1000:67e9
        STC                                             ; 1000:67eb
; 1000:67ec
LAB_1000_67ec:
        RET                                             ; 1000:67ec

; ------------------------------------------------------------
; 1000:67ed
FUN_1000_67ed:
        CMP BYTE PTR [SI + 0Fh], 1h                     ; 1000:67ed
        JC SHORT LAB_1000_67f6                          ; 1000:67f1
        OR BYTE PTR [SI], 10h                           ; 1000:67f3
; 1000:67f6
LAB_1000_67f6:
        CMP WORD PTR [DI + 8h], WORD PTR 7530h          ; 1000:67f6
        JA SHORT LAB_1000_6800                          ; 1000:67fb
        OR BYTE PTR [SI], 20h                           ; 1000:67fd
; 1000:6800
LAB_1000_6800:
        RET                                             ; 1000:6800

; ------------------------------------------------------------
; 1000:6801
FUN_1000_6801:
        CALL FUN_1000_3225                              ; 1000:6801
        PUSH CX                                         ; 1000:6804
        MOV AH, 80h                                     ; 1000:6805
        MOV CL, BYTE PTR DS:[current_side]              ; 1000:6807
        SHR AH, CL                                      ; 1000:680b
        POP CX                                          ; 1000:680d
        XOR AL, AL                                      ; 1000:680e
; 1000:6810
LAB_1000_6810:
        TEST BYTE PTR [DI], AH                          ; 1000:6810
        JZ SHORT LAB_1000_6816                          ; 1000:6812
        INC AL                                          ; 1000:6814
; 1000:6816
LAB_1000_6816:
        ADD DI, 0Bh                                     ; 1000:6816
        LOOP LAB_1000_6810                              ; 1000:6819
        RET                                             ; 1000:681b
; 1000:681c
        DB  00h, 00h, 00h, 00h                          ; 1000:681c  ....

; 1000:6820
int1c_timer:
        CLD                                             ; 1000:6820
        PUSH AX                                         ; 1000:6821
        PUSH BX                                         ; 1000:6822
        PUSH CX                                         ; 1000:6823
        PUSH DX                                         ; 1000:6824
        PUSH SI                                         ; 1000:6825
        PUSH DI                                         ; 1000:6826
        PUSH BP                                         ; 1000:6827
        PUSH DS                                         ; 1000:6828
        PUSH ES                                         ; 1000:6829
        MOV AX, CS:[relocated_ds]                       ; 1000:682a
        MOV DS, AX                                      ; 1000:682e
        MOV ES, AX                                      ; 1000:6830
        INT 3                                           ; 1000:6832
        INT 1h                                          ; 1000:6833
        CALL FUN_1000_688e                              ; 1000:6835
        CALL FUN_1000_4649                              ; 1000:6838
        CALL FUN_1000_6903                              ; 1000:683b
        CALL FUN_1000_686d                              ; 1000:683e
        POP ES                                          ; 1000:6841
        POP DS                                          ; 1000:6842
        POP BP                                          ; 1000:6843
        POP DI                                          ; 1000:6844
        POP SI                                          ; 1000:6845
        POP DX                                          ; 1000:6846
        POP CX                                          ; 1000:6847
        POP BX                                          ; 1000:6848
        POP AX                                          ; 1000:6849
        IRET                                            ; 1000:684a
; 1000:684b
int03_break:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:684b
        JZ SHORT LAB_1000_6856                          ; 1000:6850
        DEC WORD PTR DS:[wait_word]                     ; 1000:6852
; 1000:6856
LAB_1000_6856:
        CMP BYTE PTR DS:[wait_byte], 0                  ; 1000:6856
        JZ SHORT LAB_1000_6861                          ; 1000:685b
        DEC BYTE PTR DS:[wait_byte]                     ; 1000:685d
; 1000:6861
LAB_1000_6861:
        CMP WORD PTR DS:[frame_delay], 0                ; 1000:6861
        JZ SHORT LAB_1000_686c                          ; 1000:6866
        DEC WORD PTR DS:[frame_delay]                   ; 1000:6868
; 1000:686c
LAB_1000_686c:
        IRET                                            ; 1000:686c

; ------------------------------------------------------------
; 1000:686d
FUN_1000_686d:
        PUSH ES                                         ; 1000:686d
        MOV BX, 0                                       ; 1000:686e
        MOV ES, BX                                      ; 1000:6871
        MOV AL, ES:[417h]                               ; 1000:6873
        POP ES                                          ; 1000:6877
        AND AL, 8h                                      ; 1000:6878
        JZ SHORT LAB_1000_6888                          ; 1000:687a
        CMP BYTE PTR DS:[0A266h], 0                     ; 1000:687c
        JZ SHORT LAB_1000_6887                          ; 1000:6881
        DEC BYTE PTR DS:[0A266h]                        ; 1000:6883
; 1000:6887
LAB_1000_6887:
        RET                                             ; 1000:6887
; 1000:6888
LAB_1000_6888:
        MOV BYTE PTR DS:[0A266h], 0Ch                   ; 1000:6888
        RET                                             ; 1000:688d

; ------------------------------------------------------------
; 1000:688e
FUN_1000_688e:
        CMP WORD PTR DS:[sound_beep], 0                 ; 1000:688e
        JZ SHORT LAB_1000_689f                          ; 1000:6893
        MOV AX, 300h                                    ; 1000:6895
        DEC WORD PTR DS:[sound_beep]                    ; 1000:6898
        JMP SHORT LAB_1000_68e7                         ; 1000:689c
; 1000:689e
        DB  90h                                         ; 1000:689e  .

; 1000:689f
LAB_1000_689f:
        CMP WORD PTR DS:[sound_list], 0                 ; 1000:689f
        JZ SHORT LAB_1000_68c2                          ; 1000:68a4
        MOV BX, WORD PTR DS:[sound_list]                ; 1000:68a6
        MOV AX, WORD PTR [BX]                           ; 1000:68aa
        ADD WORD PTR DS:[sound_list], 2h                ; 1000:68ac
; CMP AX, WORD PTR 0FFFFh  (opcode 3D, which TASM SMART encodes as 83)
        DB  3Dh, 0FFh, 0FFh                             ; 1000:68b1
        JNZ SHORT LAB_1000_68bf                         ; 1000:68b4
        MOV WORD PTR DS:[sound_list], 0                 ; 1000:68b6
        JMP SHORT LAB_1000_68fc                         ; 1000:68bc
; 1000:68be
        DB  90h                                         ; 1000:68be  .

; 1000:68bf
LAB_1000_68bf:
        JMP SHORT LAB_1000_68e7                         ; 1000:68bf
; 1000:68c1
        DB  90h                                         ; 1000:68c1  .

; 1000:68c2
LAB_1000_68c2:
        CMP WORD PTR DS:[sound_mid], 0                  ; 1000:68c2
        JZ SHORT LAB_1000_68d3                          ; 1000:68c7
        DEC WORD PTR DS:[sound_mid]                     ; 1000:68c9
        MOV AX, 600h                                    ; 1000:68cd
        JMP SHORT LAB_1000_68e7                         ; 1000:68d0
; 1000:68d2
        DB  90h                                         ; 1000:68d2  .

; 1000:68d3
LAB_1000_68d3:
        CMP WORD PTR DS:[sound_long], 0                 ; 1000:68d3
        JZ SHORT LAB_1000_68e4                          ; 1000:68d8
        DEC WORD PTR DS:[sound_long]                    ; 1000:68da
        MOV AX, 6000h                                   ; 1000:68de
        JMP SHORT LAB_1000_68e7                         ; 1000:68e1
; 1000:68e3
        DB  90h                                         ; 1000:68e3  .

; 1000:68e4
LAB_1000_68e4:
        JMP SHORT LAB_1000_68fc                         ; 1000:68e4
; 1000:68e6
        DB  90h                                         ; 1000:68e6  .

; 1000:68e7
LAB_1000_68e7:
        OUT 42h, AL                                     ; 1000:68e7
        MOV AL, AH                                      ; 1000:68e9
        JMP SHORT LAB_1000_68ed                         ; 1000:68eb
; 1000:68ed
LAB_1000_68ed:
        OUT 42h, AL                                     ; 1000:68ed
        JMP SHORT LAB_1000_68f1                         ; 1000:68ef
; 1000:68f1
LAB_1000_68f1:
        IN AL, 61h                                      ; 1000:68f1
        AND AL, 0FCh                                    ; 1000:68f3
        OR AL, BYTE PTR DS:[speaker]                    ; 1000:68f5
        OUT 61h, AL                                     ; 1000:68f9
        RET                                             ; 1000:68fb
; 1000:68fc
LAB_1000_68fc:
        IN AL, 61h                                      ; 1000:68fc
        AND AL, 0FCh                                    ; 1000:68fe
        OUT 61h, AL                                     ; 1000:6900
        RET                                             ; 1000:6902

; ------------------------------------------------------------
; 1000:6903
FUN_1000_6903:
        TEST BYTE PTR DS:[pause_mask], 80h              ; 1000:6903
        JNZ SHORT LAB_1000_6977                         ; 1000:6908
        CMP BYTE PTR DS:[clock_enable], 1h              ; 1000:690a
        JNZ SHORT LAB_1000_6977                         ; 1000:690f
        DEC BYTE PTR DS:[clock_ticks]                   ; 1000:6911
        JNZ SHORT LAB_1000_6977                         ; 1000:6915
        MOV BYTE PTR DS:[clock_ticks], 12h              ; 1000:6917
        DEC BYTE PTR DS:[clock_fifths]                  ; 1000:691c
        JNZ SHORT LAB_1000_692b                         ; 1000:6920
        INC BYTE PTR DS:[clock_ticks]                   ; 1000:6922
        MOV BYTE PTR DS:[clock_fifths], 5h              ; 1000:6926
; 1000:692b
LAB_1000_692b:
        TEST BYTE PTR DS:[mode_bits], 1h                ; 1000:692b
        JZ SHORT LAB_1000_6953                          ; 1000:6930
        DEC BYTE PTR DS:[clock_seconds]                 ; 1000:6932
        JNS SHORT LAB_1000_6977                         ; 1000:6936
        MOV BYTE PTR DS:[clock_seconds], 3Bh            ; 1000:6938
        DEC BYTE PTR DS:[clock_minutes]                 ; 1000:693d
        JNS SHORT LAB_1000_6977                         ; 1000:6941
        MOV BYTE PTR DS:[clock_minutes], 0              ; 1000:6943
        MOV BYTE PTR DS:[clock_seconds], 0              ; 1000:6948
        MOV BYTE PTR DS:[clock_enable], 0               ; 1000:694d
        RET                                             ; 1000:6952
; 1000:6953
LAB_1000_6953:
        INC BYTE PTR DS:[clock_seconds]                 ; 1000:6953
        CMP BYTE PTR DS:[clock_seconds], 3Ch            ; 1000:6957
        JC SHORT LAB_1000_6977                          ; 1000:695c
        MOV BYTE PTR DS:[clock_seconds], 0              ; 1000:695e
        INC BYTE PTR DS:[clock_minutes]                 ; 1000:6963
        CMP BYTE PTR DS:[clock_minutes], 3Ch            ; 1000:6967
        JC SHORT LAB_1000_6977                          ; 1000:696c
        MOV BYTE PTR DS:[clock_minutes], 0              ; 1000:696e
        INC BYTE PTR DS:[clock_hours]                   ; 1000:6973
; 1000:6977
LAB_1000_6977:
        RET                                             ; 1000:6977
; 1000:6978
        DB  00h, 00h, 00h, 00h, 00h, 00h, 00h, 00h      ; 1000:6978  ........


; ------------------------------------------------------------
; 1000:6980
FUN_1000_6980:
        MOV BYTE PTR DS:[0A273h], 0                     ; 1000:6980
        TEST BYTE PTR DS:[0A4A9h], 1h                   ; 1000:6985
        JZ SHORT LAB_1000_698d                          ; 1000:698a
        RET                                             ; 1000:698c
; 1000:698d
LAB_1000_698d:
        MOV AX, 0                                       ; 1000:698d
        MOV ES, AX                                      ; 1000:6990
        MOV WORD PTR ES:[90h], OFFSET int24_criterr ; 1000:6992
        MOV WORD PTR ES:[92h], CS                       ; 1000:6999
        MOV AX, DS                                      ; 1000:699e
        MOV ES, AX                                      ; 1000:69a0
        MOV DX, OFFSET score_filename                    ; 1000:69a2
        MOV AX, 3D02h                                   ; 1000:69a5
        INT 21h                                         ; 1000:69a8
        JNC SHORT LAB_1000_69cd                         ; 1000:69aa
        MOV DX, OFFSET score_filename                    ; 1000:69ac
        MOV AX, 3C00h                                   ; 1000:69af
        MOV CX, 0                                       ; 1000:69b2
        INT 21h                                         ; 1000:69b5
        JC SHORT LAB_1000_69ec                          ; 1000:69b7
        MOV DS:[0A4ABh], AX                             ; 1000:69b9
        CALL FUN_1000_6d4c                              ; 1000:69bc
        MOV DI, 0A4ADh                                  ; 1000:69bf
        MOV CX, 200h                                    ; 1000:69c2
        MOV AX, 0                                       ; 1000:69c5
        REP STOSB                                       ; 1000:69c8
        JMP NEAR PTR FUN_1000_6c8c                      ; 1000:69ca
; 1000:69cd
LAB_1000_69cd:
        MOV DS:[0A4ABh], AX                             ; 1000:69cd
        MOV BX, WORD PTR DS:[0A4ABh]                    ; 1000:69d0
        MOV DX, 0A4ADh                                  ; 1000:69d4
        MOV CX, 200h                                    ; 1000:69d7
        MOV AH, 3Fh                                     ; 1000:69da
        INT 21h                                         ; 1000:69dc
        JC SHORT LAB_1000_69ec                          ; 1000:69de
        CMP BYTE PTR DS:[0A273h], 0                     ; 1000:69e0
        JNZ SHORT LAB_1000_69ec                         ; 1000:69e5
        CMP AX, WORD PTR 200h                           ; 1000:69e7
        JZ SHORT LAB_1000_69f2                          ; 1000:69ea
; 1000:69ec
LAB_1000_69ec:
        MOV BYTE PTR DS:[0A273h], 1h                    ; 1000:69ec
        RET                                             ; 1000:69f1
; 1000:69f2
LAB_1000_69f2:
        OR BYTE PTR DS:[0A4A9h], 1h                     ; 1000:69f2
        MOV DI, 0A4ADh                                  ; 1000:69f7
        MOV AX, WORD PTR [DI]                           ; 1000:69fa
; CMP AX, WORD PTR 0  (opcode 3D, which TASM SMART encodes as 83)
        DB  3Dh, 00h, 00h                               ; 1000:69fc
        JZ SHORT LAB_1000_6a06                          ; 1000:69ff
        MOV BYTE PTR DS:[instructions_seen], 1h         ; 1000:6a01
; 1000:6a06
LAB_1000_6a06:
        CALL FUN_1000_6d4c                              ; 1000:6a06
        JMP NEAR PTR FUN_1000_6c9d                      ; 1000:6a09
; 1000:6a0c
int24_criterr:
        STI                                             ; 1000:6a0c
        PUSH DS                                         ; 1000:6a0d
        PUSH ES                                         ; 1000:6a0e
        PUSH BX                                         ; 1000:6a0f
        PUSH CX                                         ; 1000:6a10
        PUSH DX                                         ; 1000:6a11
        MOV AX, CS:[relocated_ds]                       ; 1000:6a12
        MOV DS, AX                                      ; 1000:6a16
        MOV ES, AX                                      ; 1000:6a18
        PUSH DI                                         ; 1000:6a1a
        call_script _script_6a1e                        ; 1000:6a1b

; 1000:6a27
LAB_1000_6a27:
        POP AX                                          ; 1000:6a27
        CMP AL, 0                                       ; 1000:6a28
        JNZ SHORT LAB_1000_6a4a                         ; 1000:6a2a
        call_script _script_6a2f                        ; 1000:6a2c

; 1000:6a47
LAB_1000_6a47:
        JMP SHORT LAB_1000_6a5f                         ; 1000:6a47
; 1000:6a49
        DB  90h                                         ; 1000:6a49  .

; 1000:6a4a
LAB_1000_6a4a:
        call_script _script_6a4d                        ; 1000:6a4a

; 1000:6a5f
LAB_1000_6a5f:
        call_script _script_6a62                        ; 1000:6a5f

; 1000:6a99
LAB_1000_6a99:
        CALL FUN_1000_0b45                              ; 1000:6a99
        JNZ SHORT LAB_1000_6a99                         ; 1000:6a9c
; 1000:6a9e
LAB_1000_6a9e:
        CALL FUN_1000_0b45                              ; 1000:6a9e
        JZ SHORT LAB_1000_6a9e                          ; 1000:6aa1
        CMP AL, 6h                                      ; 1000:6aa3
        JNZ SHORT LAB_1000_6aa9                         ; 1000:6aa5
        JMP SHORT LAB_1000_6a9e                         ; 1000:6aa7
; 1000:6aa9
LAB_1000_6aa9:
        AND AL, 0DFh                                    ; 1000:6aa9
        CMP AL, 51h                                     ; 1000:6aab
        JZ SHORT LAB_1000_6abc                          ; 1000:6aad
        CMP AL, 52h                                     ; 1000:6aaf
        JNZ SHORT LAB_1000_6a9e                         ; 1000:6ab1
        POP DX                                          ; 1000:6ab3
        POP CX                                          ; 1000:6ab4
        POP BX                                          ; 1000:6ab5
        POP ES                                          ; 1000:6ab6
        POP DS                                          ; 1000:6ab7
        MOV AX, 1h                                      ; 1000:6ab8
        IRET                                            ; 1000:6abb
; 1000:6abc
LAB_1000_6abc:
        ADD SP, 1Ch                                     ; 1000:6abc
        MOV BYTE PTR DS:[0A273h], 1h                    ; 1000:6abf
        POP BP                                          ; 1000:6ac4
        POP DS                                          ; 1000:6ac5
        POP ES                                          ; 1000:6ac6
        MOV AX, 9999h                                   ; 1000:6ac7
        IRET                                            ; 1000:6aca

; ------------------------------------------------------------
; 1000:6acb
FUN_1000_6acb:
        MOV BX, 0A4ADh                                  ; 1000:6acb
        INC WORD PTR [BX]                               ; 1000:6ace
        SUB WORD PTR DS:[frame_delay], 64h              ; 1000:6ad0
        CALL FUN_1000_6b1d                              ; 1000:6ad5
        PUSH AX                                         ; 1000:6ad8
        MOV CX, 24h                                     ; 1000:6ad9
        MOV DI, 0A4C3h                                  ; 1000:6adc
; 1000:6adf
LAB_1000_6adf:
        MOV SI, 0A4A3h                                  ; 1000:6adf
        CMP BYTE PTR [DI], 0                            ; 1000:6ae2
        JZ SHORT LAB_1000_6b0c                          ; 1000:6ae5
        PUSH CX                                         ; 1000:6ae7
        MOV CX, 6h                                      ; 1000:6ae8
        PUSH DI                                         ; 1000:6aeb
        REPE CMPSB                                      ; 1000:6aec
        POP DI                                          ; 1000:6aee
        POP CX                                          ; 1000:6aef
        JZ SHORT LAB_1000_6af9                          ; 1000:6af0
        ADD DI, 0Ah                                     ; 1000:6af2
        LOOP LAB_1000_6adf                              ; 1000:6af5
        POP AX                                          ; 1000:6af7
        RET                                             ; 1000:6af8
; 1000:6af9
LAB_1000_6af9:
        POP AX                                          ; 1000:6af9
        TEST AL, 1h                                     ; 1000:6afa
        JZ SHORT LAB_1000_6b01                          ; 1000:6afc
        INC WORD PTR [DI + 6h]                          ; 1000:6afe
; 1000:6b01
LAB_1000_6b01:
        TEST AL, 2h                                     ; 1000:6b01
        JZ SHORT LAB_1000_6b08                          ; 1000:6b03
        INC WORD PTR [DI + 8h]                          ; 1000:6b05
; 1000:6b08
LAB_1000_6b08:
        CALL FUN_1000_6d27                              ; 1000:6b08
        RET                                             ; 1000:6b0b
; 1000:6b0c
LAB_1000_6b0c:
        PUSH DI                                         ; 1000:6b0c
        MOV CX, 6h                                      ; 1000:6b0d
        REP MOVSB                                       ; 1000:6b10
        MOV CX, 4h                                      ; 1000:6b12
        XOR AL, AL                                      ; 1000:6b15
        REP STOSB                                       ; 1000:6b17
        POP DI                                          ; 1000:6b19
        JMP SHORT LAB_1000_6af9                         ; 1000:6b1a
; 1000:6b1c
        DB  0C3h                                        ; 1000:6b1c  .


; ------------------------------------------------------------
; 1000:6b1d
FUN_1000_6b1d:
        CMP BYTE PTR DS:[0A231h], 6Dh                   ; 1000:6b1d
        JNZ SHORT LAB_1000_6b5c                         ; 1000:6b22
        MOV BX, WORD PTR DS:[89E6h]                     ; 1000:6b24
        CMP BYTE PTR DS:[0A23Ch], 6Dh                   ; 1000:6b28
        MOV DH, 31h                                     ; 1000:6b2d
        JNZ SHORT LAB_1000_6b50                         ; 1000:6b2f
        CMP BX, WORD PTR DS:[89E8h]                     ; 1000:6b31
        JNC SHORT LAB_1000_6b3b                         ; 1000:6b35
        MOV BX, WORD PTR DS:[89E8h]                     ; 1000:6b37
; 1000:6b3b
LAB_1000_6b3b:
        INC DH                                          ; 1000:6b3b
        CMP BYTE PTR DS:[0A247h], 6Dh                   ; 1000:6b3d
        JNZ SHORT LAB_1000_6b50                         ; 1000:6b42
        INC DH                                          ; 1000:6b44
        CMP BX, WORD PTR DS:[89EAh]                     ; 1000:6b46
        JNC SHORT LAB_1000_6b50                         ; 1000:6b4a
        MOV BX, WORD PTR DS:[89ECh]                     ; 1000:6b4c
; 1000:6b50
LAB_1000_6b50:
        MOV AX, DS:[89E4h]                              ; 1000:6b50
        CMP AX, BX                                      ; 1000:6b53
        MOV BH, 6Dh                                     ; 1000:6b55
        MOV CH, 65h                                     ; 1000:6b57
        JMP SHORT LAB_1000_6b6f                         ; 1000:6b59
; 1000:6b5b
        DB  90h                                         ; 1000:6b5b  .

; 1000:6b5c
LAB_1000_6b5c:
        MOV BH, BYTE PTR DS:[0A231h]                    ; 1000:6b5c
        MOV CH, BYTE PTR DS:[0A232h]                    ; 1000:6b60
        MOV DH, BYTE PTR DS:[0A233h]                    ; 1000:6b64
        MOV AX, DS:[89E4h]                              ; 1000:6b68
        CMP AX, WORD PTR DS:[89E6h]                     ; 1000:6b6b
; 1000:6b6f
LAB_1000_6b6f:
        MOV AH, 1h                                      ; 1000:6b6f
        JA SHORT LAB_1000_6b79                          ; 1000:6b71
        MOV AH, 2h                                      ; 1000:6b73
        JC SHORT LAB_1000_6b79                          ; 1000:6b75
        INC AH                                          ; 1000:6b77
; 1000:6b79
LAB_1000_6b79:
        MOV AL, AH                                      ; 1000:6b79
        MOV SI, 0A226h                                  ; 1000:6b7b
        MOV BL, BYTE PTR [SI]                           ; 1000:6b7e
        MOV CL, BYTE PTR [SI + 1h]                      ; 1000:6b80
        MOV DL, BYTE PTR [SI + 2h]                      ; 1000:6b83
        CMP BL, BH                                      ; 1000:6b86
        JA SHORT LAB_1000_6b9c                          ; 1000:6b88
        JC SHORT LAB_1000_6baf                          ; 1000:6b8a
        CMP CL, CH                                      ; 1000:6b8c
        JA SHORT LAB_1000_6b9c                          ; 1000:6b8e
        JC SHORT LAB_1000_6baf                          ; 1000:6b90
        CMP DL, DH                                      ; 1000:6b92
        JA SHORT LAB_1000_6b9c                          ; 1000:6b94
        JC SHORT LAB_1000_6baf                          ; 1000:6b96
        STC                                             ; 1000:6b98
        JMP SHORT LAB_1000_6baf                         ; 1000:6b99
; 1000:6b9b
        DB  90h                                         ; 1000:6b9b  .

; 1000:6b9c
LAB_1000_6b9c:
        MOV AH, AL                                      ; 1000:6b9c
        AND AL, 1h                                      ; 1000:6b9e
        AND AH, 2h                                      ; 1000:6ba0
        SHL AL, 1h                                      ; 1000:6ba3
        SHR AH, 1h                                      ; 1000:6ba5
        OR AL, AH                                       ; 1000:6ba7
; XCHG BL, BH  (ModRM byte of XCHG reg, reg)
        DB  86h, 0DFh                                   ; 1000:6ba9
; XCHG CL, CH  (ModRM byte of XCHG reg, reg)
        DB  86h, 0CDh                                   ; 1000:6bab
; XCHG DL, DH  (ModRM byte of XCHG reg, reg)
        DB  86h, 0D6h                                   ; 1000:6bad
; 1000:6baf
LAB_1000_6baf:
        MOV DI, 0A4A3h                                  ; 1000:6baf
        MOV BYTE PTR [DI], BL                           ; 1000:6bb2
        MOV BYTE PTR [DI + 1h], CL                      ; 1000:6bb4
        MOV BYTE PTR [DI + 2h], DL                      ; 1000:6bb7
        MOV BYTE PTR [DI + 3h], BH                      ; 1000:6bba
        MOV BYTE PTR [DI + 4h], CH                      ; 1000:6bbd
        MOV BYTE PTR [DI + 5h], DH                      ; 1000:6bc0
        CLC                                             ; 1000:6bc3
        RET                                             ; 1000:6bc4

; ------------------------------------------------------------
; 1000:6bc5
FUN_1000_6bc5:
        call_script _script_6bc8                        ; 1000:6bc5

; 1000:6be8
LAB_1000_6be8:
        MOV BX, 0A4ADh                                  ; 1000:6be8
        MOV AX, WORD PTR [BX]                           ; 1000:6beb
        CALL FUN_1000_5415                              ; 1000:6bed
        call_script _script_6bf3                        ; 1000:6bf0

; 1000:6bfb
LAB_1000_6bfb:
        MOV SI, 0A4C3h                                  ; 1000:6bfb
        MOV CX, 12h                                     ; 1000:6bfe
; 1000:6c01
LAB_1000_6c01:
        PUSH CX                                         ; 1000:6c01
        CALL FUN_1000_6cae                              ; 1000:6c02
        call_script _script_6c08                        ; 1000:6c05

; 1000:6c0f
LAB_1000_6c0f:
        CALL FUN_1000_6cae                              ; 1000:6c0f
        call_script _script_6c15                        ; 1000:6c12

; 1000:6c1b
LAB_1000_6c1b:
        POP CX                                          ; 1000:6c1b
        LOOP LAB_1000_6c01                              ; 1000:6c1c
        call_script _script_6c21                        ; 1000:6c1e

; 1000:6c46
LAB_1000_6c46:
        CALL FUN_1000_0b45                              ; 1000:6c46
        JZ SHORT LAB_1000_6c46                          ; 1000:6c49
        CMP AL, 6h                                      ; 1000:6c4b
        JZ SHORT LAB_1000_6c89                          ; 1000:6c4d
        AND AL, 0DFh                                    ; 1000:6c4f
        CMP AL, 5Ah                                     ; 1000:6c51
        JNZ SHORT LAB_1000_6c46                         ; 1000:6c53
; 1000:6c55
LAB_1000_6c55:
        CALL FUN_1000_0b45                              ; 1000:6c55
        JZ SHORT LAB_1000_6c55                          ; 1000:6c58
        CMP AL, 6h                                      ; 1000:6c5a
        JZ SHORT LAB_1000_6c89                          ; 1000:6c5c
        AND AL, 0DFh                                    ; 1000:6c5e
        CMP AL, 41h                                     ; 1000:6c60
        JNZ SHORT LAB_1000_6c46                         ; 1000:6c62
; 1000:6c64
LAB_1000_6c64:
        CALL FUN_1000_0b45                              ; 1000:6c64
        JZ SHORT LAB_1000_6c64                          ; 1000:6c67
        CMP AL, 6h                                      ; 1000:6c69
        JZ SHORT LAB_1000_6c89                          ; 1000:6c6b
        AND AL, 0DFh                                    ; 1000:6c6d
        CMP AL, 50h                                     ; 1000:6c6f
        JNZ SHORT LAB_1000_6c46                         ; 1000:6c71
        MOV DI, 0A4ADh                                  ; 1000:6c73
        XOR AX, AX                                      ; 1000:6c76
        STOSW                                           ; 1000:6c78
        ADD DI, 0Eh                                     ; 1000:6c79
        MOV CX, 168h                                    ; 1000:6c7c
        MOV AL, 0                                       ; 1000:6c7f
        REP STOSB                                       ; 1000:6c81
        CALL FUN_1000_6d27                              ; 1000:6c83
        JMP NEAR PTR FUN_1000_0166                      ; 1000:6c86
; 1000:6c89
LAB_1000_6c89:
        JMP NEAR PTR FUN_1000_6bc5                      ; 1000:6c89

; ------------------------------------------------------------
; 1000:6c8c
FUN_1000_6c8c:
        MOV DI, 0A4AFh                                  ; 1000:6c8c
        MOV SI, 7h                                      ; 1000:6c8f
        MOV CX, 14h                                     ; 1000:6c92
        REP MOVSB                                       ; 1000:6c95
        CALL FUN_1000_6d27                              ; 1000:6c97
        JMP NEAR PTR FUN_1000_0166                      ; 1000:6c9a

; ------------------------------------------------------------
; 1000:6c9d
FUN_1000_6c9d:
        MOV SI, 0A4AFh                                  ; 1000:6c9d
        MOV DI, 7h                                      ; 1000:6ca0
        MOV CX, 14h                                     ; 1000:6ca3
        REP MOVSB                                       ; 1000:6ca6
        MOV BYTE PTR DS:[menu_index], 5h                ; 1000:6ca8
        RET                                             ; 1000:6cad

; ------------------------------------------------------------
; 1000:6cae
FUN_1000_6cae:
        MOV AL, BYTE PTR [SI]                           ; 1000:6cae
        AND AL, AL                                      ; 1000:6cb0
        JZ SHORT LAB_1000_6cf5                          ; 1000:6cb2
        CALL FUN_1000_6d0f                              ; 1000:6cb4
        MOV AL, BYTE PTR [SI + 1h]                      ; 1000:6cb7
        CALL FUN_1000_6d0f                              ; 1000:6cba
        MOV AL, BYTE PTR [SI + 2h]                      ; 1000:6cbd
        CALL FUN_1000_6d0f                              ; 1000:6cc0
        MOV AX, WORD PTR [SI + 6h]                      ; 1000:6cc3
        PUSH SI                                         ; 1000:6cc6
        CALL FUN_1000_5415                              ; 1000:6cc7
        call_script _script_6ccd                        ; 1000:6cca

; 1000:6cd5
LAB_1000_6cd5:
        POP SI                                          ; 1000:6cd5
        MOV AL, BYTE PTR [SI + 3h]                      ; 1000:6cd6
        CALL FUN_1000_6d0f                              ; 1000:6cd9
        MOV AL, BYTE PTR [SI + 4h]                      ; 1000:6cdc
        CALL FUN_1000_6d0f                              ; 1000:6cdf
        MOV AL, BYTE PTR [SI + 5h]                      ; 1000:6ce2
        CALL FUN_1000_6d0f                              ; 1000:6ce5
        MOV AX, WORD PTR [SI + 8h]                      ; 1000:6ce8
        PUSH SI                                         ; 1000:6ceb
        CALL FUN_1000_5415                              ; 1000:6cec
        POP SI                                          ; 1000:6cef
        ADD SI, 0Ah                                     ; 1000:6cf0
        CLC                                             ; 1000:6cf3
        RET                                             ; 1000:6cf4
; 1000:6cf5
LAB_1000_6cf5:
        call_script _script_6cf8                        ; 1000:6cf5

; 1000:6d0e
LAB_1000_6d0e:
        RET                                             ; 1000:6d0e

; ------------------------------------------------------------
; 1000:6d0f
FUN_1000_6d0f:
        PUSH SI                                         ; 1000:6d0f
        MOV AH, 1h                                      ; 1000:6d10
        CALL FUN_1000_557b                              ; 1000:6d12
        POP SI                                          ; 1000:6d15
        RET                                             ; 1000:6d16

; ------------------------------------------------------------
; 1000:6d17
FUN_1000_6d17:
        MOV WORD PTR DS:[wait_word], 0B4h               ; 1000:6d17
; 1000:6d1d
LAB_1000_6d1d:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:6d1d
        JNZ SHORT LAB_1000_6d1d                         ; 1000:6d22
        JMP NEAR PTR FUN_1000_0496                      ; 1000:6d24

; ------------------------------------------------------------
; 1000:6d27
FUN_1000_6d27:
        MOV DX, OFFSET score_filename                    ; 1000:6d27
        MOV AX, 3D02h                                   ; 1000:6d2a
        INT 21h                                         ; 1000:6d2d
        MOV DS:[0A4ABh], AX                             ; 1000:6d2f
        MOV BX, AX                                      ; 1000:6d32
        MOV DX, 0A4ADh                                  ; 1000:6d34
        MOV CX, 200h                                    ; 1000:6d37
        MOV AH, 40h                                     ; 1000:6d3a
        INT 21h                                         ; 1000:6d3c
        MOV BX, WORD PTR DS:[0A4ABh]                    ; 1000:6d3e
        MOV DX, 0A4ADh                                  ; 1000:6d42
        MOV CX, 0                                       ; 1000:6d45
        MOV AH, 40h                                     ; 1000:6d48
        INT 21h                                         ; 1000:6d4a

; ------------------------------------------------------------
; 1000:6d4c
FUN_1000_6d4c:
        MOV BX, WORD PTR DS:[0A4ABh]                    ; 1000:6d4c
        MOV AH, 3Eh                                     ; 1000:6d50
        INT 21h                                         ; 1000:6d52
        RET                                             ; 1000:6d54
; 1000:6d55
        DB  00h, 00h, 00h, 00h, 00h, 00h, 00h, 00h      ; 1000:6d55  ........
        DB  00h, 00h, 00h                               ; 1000:6d5d  ...

instructions_entry:
        MOV DS, WORD PTR CS:[relocated_ds]              ; 1000:6d60
        MOV AL, DS:[mode_bits]                          ; 1000:6d65
        MOV DS:[39B0h], AL                              ; 1000:6d68
        MOV BYTE PTR DS:[39B1h], 2h                     ; 1000:6d6b
        MOV BYTE PTR DS:[clock_hours], 0                ; 1000:6d70
        MOV BYTE PTR DS:[clock_minutes], 0              ; 1000:6d75
        MOV BYTE PTR DS:[clock_seconds], 0              ; 1000:6d7a
        MOV BYTE PTR DS:[clock_enable], 1h              ; 1000:6d7f
        MOV BYTE PTR DS:[current_side], 0               ; 1000:6d84
        MOV BYTE PTR DS:[scanner], 1h                   ; 1000:6d89
        MOV WORD PTR DS:[rng_seed], 0                   ; 1000:6d8e
        MOV BYTE PTR DS:[demo_flag], 1h                 ; 1000:6d94
        MOV BYTE PTR DS:[0A231h], 6Dh                   ; 1000:6d99
        MOV BYTE PTR DS:[0A232h], 65h                   ; 1000:6d9e
        MOV BYTE PTR DS:[0A233h], 31h                   ; 1000:6da3
        MOV BYTE PTR DS:[0A235h], 1h                    ; 1000:6da8
        MOV BYTE PTR DS:[0A226h], 43h                   ; 1000:6dad
        MOV BYTE PTR DS:[0A227h], 42h                   ; 1000:6db2
        MOV BYTE PTR DS:[0A228h], 4Dh                   ; 1000:6db7
        MOV BYTE PTR DS:[0A22Ah], 1h                    ; 1000:6dbc
        CALL FUN_1000_3fd1                              ; 1000:6dc1
        MOV BYTE PTR DS:[89DCh], 0Ah                    ; 1000:6dc4
        MOV BYTE PTR DS:[89DDh], 0Ah                    ; 1000:6dc9
        MOV BYTE PTR DS:[current_side], 0               ; 1000:6dce
        MOV CL, 0                                       ; 1000:6dd3
        MOV DI, ships                                   ; 1000:6dd5
; 1000:6dd8
LAB_1000_6dd8:
        PUSH CX                                         ; 1000:6dd8
        CALL FUN_1000_4459                              ; 1000:6dd9
        POP CX                                          ; 1000:6ddc
        INC CL                                          ; 1000:6ddd
        ADD DI, 3Bh                                     ; 1000:6ddf
        CMP CL, 4h                                      ; 1000:6de2
        JC SHORT LAB_1000_6dd8                          ; 1000:6de5
        MOV BYTE PTR DS:[current_side], 1h              ; 1000:6de7
        MOV CL, 0                                       ; 1000:6dec
; 1000:6dee
LAB_1000_6dee:
        PUSH CX                                         ; 1000:6dee
        CALL FUN_1000_4459                              ; 1000:6def
        POP CX                                          ; 1000:6df2
        INC CL                                          ; 1000:6df3
        CMP CL, 4h                                      ; 1000:6df5
        JC SHORT LAB_1000_6dee                          ; 1000:6df8
        MOV BYTE PTR DS:[current_side], 0               ; 1000:6dfa
        MOV CX, 0Ah                                     ; 1000:6dff
; 1000:6e02
LAB_1000_6e02:
        PUSH CX                                         ; 1000:6e02
        CALL FUN_1000_37ac                              ; 1000:6e03
        POP CX                                          ; 1000:6e06
        LOOP LAB_1000_6e02                              ; 1000:6e07
        MOV BYTE PTR DS:[local_side], 0                 ; 1000:6e09
        MOV BYTE PTR DS:[side_flags], 40h                    ; 1000:6e0e
        MOV SI, ships                                   ; 1000:6e13
        MOV BYTE PTR [SI + 0Ah], 20h                    ; 1000:6e16
        MOV BYTE PTR [SI + 0Bh], 20h                    ; 1000:6e1a
        MOV BYTE PTR [SI + 6h], 5h                      ; 1000:6e1e
        MOV BYTE PTR [SI + 7h], 0Ah                     ; 1000:6e22
        MOV BYTE PTR [SI + 0Fh], 0Ah                    ; 1000:6e26
        OR BYTE PTR [SI], 35h                           ; 1000:6e2a
        MOV BYTE PTR [SI + 2Ah], 0Ah                    ; 1000:6e2d
        MOV BYTE PTR [SI + 11h], 81h                    ; 1000:6e31
        MOV WORD PTR [SI + 12h], 2A2h                   ; 1000:6e35
        MOV BYTE PTR [SI + 16h], 8h                     ; 1000:6e3a
        MOV CX, 7h                                      ; 1000:6e3e
; 1000:6e41
LAB_1000_6e41:
        ADD SI, 3Bh                                     ; 1000:6e41
        OR BYTE PTR [SI], 4h                            ; 1000:6e44
        LOOP LAB_1000_6e41                              ; 1000:6e47
        MOV SI, OFFSET instr_pages                                   ; 1000:6e49
; 1000:6e4c
LAB_1000_6e4c:
        PUSH SI                                         ; 1000:6e4c
        INC BYTE PTR DS:[frame_count]                   ; 1000:6e4d
        CALL WORD PTR CS:[SI]                           ; 1000:6e51
        JNC SHORT LAB_1000_6e59                         ; 1000:6e54
        POP AX                                          ; 1000:6e56
        JMP SHORT LAB_1000_6e4c                         ; 1000:6e57
; 1000:6e59
LAB_1000_6e59:
        MOV AL, DS:[39B0h]                              ; 1000:6e59
        MOV DS:[mode_bits], AL                          ; 1000:6e5c
        CALL FUN_1000_0b45                              ; 1000:6e5f
        MOV BYTE PTR DS:[pause_mask], 0                 ; 1000:6e62
        MOV AH, BYTE PTR DS:[39B1h]                     ; 1000:6e67
        MOV BYTE PTR DS:[mode_bits], AH                 ; 1000:6e6b
        POP SI                                          ; 1000:6e6f
        JZ SHORT LAB_1000_6e4c                          ; 1000:6e70
        CMP AL, 6h                                      ; 1000:6e72
        JZ SHORT LAB_1000_6e4c                          ; 1000:6e74
        CMP AL, 0C9h                                    ; 1000:6e76
        JZ SHORT LAB_1000_6e82                          ; 1000:6e78
        CMP AL, 2Dh                                     ; 1000:6e7a
        JZ SHORT LAB_1000_6e82                          ; 1000:6e7c
        CMP AL, 0C8h                                    ; 1000:6e7e
        JNZ SHORT LAB_1000_6e8d                         ; 1000:6e80
; 1000:6e82
LAB_1000_6e82:
        CMP SI, OFFSET instr_pages                          ; 1000:6e82
        JZ SHORT LAB_1000_6ea5                          ; 1000:6e86
        SUB SI, 2h                                      ; 1000:6e88
        JMP SHORT LAB_1000_6e4c                         ; 1000:6e8b
; 1000:6e8d
LAB_1000_6e8d:
        CMP AL, 0D1h                                    ; 1000:6e8d
        JZ SHORT LAB_1000_6e99                          ; 1000:6e8f
        CMP AL, 2Bh                                     ; 1000:6e91
        JZ SHORT LAB_1000_6e99                          ; 1000:6e93
        CMP AL, 0D0h                                    ; 1000:6e95
        JNZ SHORT LAB_1000_6ea5                         ; 1000:6e97
; 1000:6e99
LAB_1000_6e99:
        CMP WORD PTR CS:[SI + 2h], 0                    ; 1000:6e99
        JZ SHORT LAB_1000_6ea5                          ; 1000:6e9e
        ADD SI, 2h                                      ; 1000:6ea0
        JMP SHORT LAB_1000_6e4c                         ; 1000:6ea3
; 1000:6ea5
LAB_1000_6ea5:
        PUSH SI                                         ; 1000:6ea5
        CALL FUN_1000_58ff                              ; 1000:6ea6
        POP SI                                          ; 1000:6ea9
        JMP SHORT LAB_1000_6e4c                         ; 1000:6eaa
; 1000:6eac
        DB  0CFh                                    ; 1000:6eac
instr_pages:
        DW  OFFSET FUN_1000_6f19
        DW  OFFSET FUN_1000_7079
        DW  OFFSET LAB_1000_738d
        DW  OFFSET LAB_1000_75ac
        DW  OFFSET LAB_1000_7743
        DW  OFFSET LAB_1000_79c3
        DW  OFFSET LAB_1000_7be6
        DW  OFFSET LAB_1000_7ddb
        DW  OFFSET LAB_1000_7fed
        DW  OFFSET LAB_1000_8296
        DW  OFFSET LAB_1000_874d
        DW  OFFSET LAB_1000_89ac
        DW  OFFSET LAB_1000_8b02
        DW  OFFSET LAB_1000_8c4b
        DW  OFFSET LAB_1000_8e76
        DW  OFFSET LAB_1000_90ea
        DW  OFFSET LAB_1000_9322
        DW  OFFSET LAB_1000_9514
        DW  OFFSET LAB_1000_96ca
        DW  OFFSET LAB_1000_9937
        DW  OFFSET LAB_1000_99cc
        DW  OFFSET LAB_1000_9a28
        DW  OFFSET LAB_1000_9a82
        DW  OFFSET LAB_1000_9aae
        DW  OFFSET LAB_1000_9adc
        DW  OFFSET LAB_1000_9b70
        DW  OFFSET LAB_1000_9bb0
        DW  OFFSET LAB_1000_9bf0
        DW  OFFSET LAB_1000_9c65
        DW  OFFSET LAB_1000_9cb5
        DW  OFFSET LAB_1000_9d32
        DW  OFFSET LAB_1000_9d7d
        DW  OFFSET LAB_1000_9dbc
        DW  OFFSET LAB_1000_9e02
        DW  OFFSET LAB_1000_9e3c
        DW  OFFSET LAB_1000_9eb6
        DW  OFFSET LAB_1000_9f0c
        DW  OFFSET LAB_1000_9f3a
        DW  OFFSET LAB_1000_9fcc
        DW  OFFSET LAB_1000_9ff2
        DW  OFFSET LAB_1000_a037
        DW  OFFSET LAB_1000_a08d
        DW  OFFSET LAB_1000_a127
        DW  OFFSET LAB_1000_a150
        DW  OFFSET LAB_1000_a1fe
        DW  OFFSET LAB_1000_a260
        DW  OFFSET LAB_1000_a2f3
        DW  OFFSET LAB_1000_a322
        DW  OFFSET LAB_1000_a370
        DW  OFFSET LAB_1000_a40a
        DW  OFFSET LAB_1000_a46c
        DW  OFFSET LAB_1000_a4ca
        DW  OFFSET LAB_1000_a547
        DW  0


; ------------------------------------------------------------
; 1000:6f19
FUN_1000_6f19:
        MOV BYTE PTR DS:[side_flags], 40h                    ; 1000:6f19
        MOV BYTE PTR DS:[39B1h], 2h                     ; 1000:6f1e
        call_script _script_6f26                        ; 1000:6f23

; 1000:6fb7
LAB_1000_6fb7:
        CMP BYTE PTR DS:[instructions_seen], 1h         ; 1000:6fb7
        JNZ SHORT LAB_1000_6fc7                         ; 1000:6fbc
        call_script _script_6fc1                        ; 1000:6fbe

; 1000:6fc5
LAB_1000_6fc5:
        CLC                                             ; 1000:6fc5
        RET                                             ; 1000:6fc6
; 1000:6fc7
LAB_1000_6fc7:
        call_script _script_6fca                        ; 1000:6fc7

; 1000:7077
LAB_1000_7077:
        CLC                                             ; 1000:7077
        RET                                             ; 1000:7078

; ------------------------------------------------------------
; 1000:7079
FUN_1000_7079:
        call_script _script_707c                        ; 1000:7079

; 1000:738b
LAB_1000_738b:
        CLC                                             ; 1000:738b
        RET                                             ; 1000:738c
LAB_1000_738d:
        call_script _script_7390                        ; 1000:738d

; 1000:75aa
LAB_1000_75aa:
        CLC                                             ; 1000:75aa
        RET                                             ; 1000:75ab
LAB_1000_75ac:
        call_script _script_75af                        ; 1000:75ac

; 1000:7741
LAB_1000_7741:
        CLC                                             ; 1000:7741
        RET                                             ; 1000:7742
LAB_1000_7743:
        call_script _script_7746                        ; 1000:7743

; 1000:79c1
LAB_1000_79c1:
        CLC                                             ; 1000:79c1
        RET                                             ; 1000:79c2
LAB_1000_79c3:
        call_script _script_79c6                        ; 1000:79c3

; 1000:7b7b
LAB_1000_7b7b:
        MOV AL, DS:[frame_count]                        ; 1000:7b7b
        AND AL, 3h                                      ; 1000:7b7e
        JNZ SHORT LAB_1000_7b99                         ; 1000:7b80
        call_script _script_7b85                        ; 1000:7b82

; 1000:7b97
LAB_1000_7b97:
        CLC                                             ; 1000:7b97
        RET                                             ; 1000:7b98
; 1000:7b99
LAB_1000_7b99:
        DEC AL                                          ; 1000:7b99
        JNZ SHORT LAB_1000_7bb4                         ; 1000:7b9b
        call_script _script_7ba0                        ; 1000:7b9d

; 1000:7bb2
LAB_1000_7bb2:
        CLC                                             ; 1000:7bb2
        RET                                             ; 1000:7bb3
; 1000:7bb4
LAB_1000_7bb4:
        DEC AL                                          ; 1000:7bb4
        JNZ SHORT LAB_1000_7bcf                         ; 1000:7bb6
        call_script _script_7bbb                        ; 1000:7bb8

; 1000:7bcd
LAB_1000_7bcd:
        CLC                                             ; 1000:7bcd
        RET                                             ; 1000:7bce
; 1000:7bcf
LAB_1000_7bcf:
        call_script _script_7bd2                        ; 1000:7bcf

; 1000:7be4
LAB_1000_7be4:
        CLC                                             ; 1000:7be4
        RET                                             ; 1000:7be5
LAB_1000_7be6:
        call_script _script_7be9                        ; 1000:7be6

; 1000:7dd9
LAB_1000_7dd9:
        CLC                                             ; 1000:7dd9
        RET                                             ; 1000:7dda
LAB_1000_7ddb:
        call_script _script_7dde                        ; 1000:7ddb

; 1000:7feb
LAB_1000_7feb:
        CLC                                             ; 1000:7feb
        RET                                             ; 1000:7fec
LAB_1000_7fed:
        call_script _script_7ff0                        ; 1000:7fed

; 1000:8294
LAB_1000_8294:
        CLC                                             ; 1000:8294
        RET                                             ; 1000:8295
LAB_1000_8296:
        call_script _script_8299                        ; 1000:8296

; 1000:8594
LAB_1000_8594:
        MOV AL, DS:[frame_count]                        ; 1000:8594
        SHR AL, 1h                                      ; 1000:8597
        AND AL, 7h                                      ; 1000:8599
        JNZ SHORT LAB_1000_85d0                         ; 1000:859b
        call_script _script_85a0                        ; 1000:859d

; 1000:85ce
LAB_1000_85ce:
        CLC                                             ; 1000:85ce
        RET                                             ; 1000:85cf
; 1000:85d0
LAB_1000_85d0:
        DEC AL                                          ; 1000:85d0
        JNZ SHORT LAB_1000_8607                         ; 1000:85d2
        call_script _script_85d7                        ; 1000:85d4

; 1000:8605
LAB_1000_8605:
        CLC                                             ; 1000:8605
        RET                                             ; 1000:8606
; 1000:8607
LAB_1000_8607:
        DEC AL                                          ; 1000:8607
        JNZ SHORT LAB_1000_863e                         ; 1000:8609
        call_script _script_860e                        ; 1000:860b

; 1000:863c
LAB_1000_863c:
        CLC                                             ; 1000:863c
        RET                                             ; 1000:863d
; 1000:863e
LAB_1000_863e:
        DEC AL                                          ; 1000:863e
        JNZ SHORT LAB_1000_8675                         ; 1000:8640
        call_script _script_8645                        ; 1000:8642

; 1000:8673
LAB_1000_8673:
        CLC                                             ; 1000:8673
        RET                                             ; 1000:8674
; 1000:8675
LAB_1000_8675:
        DEC AL                                          ; 1000:8675
        JNZ SHORT LAB_1000_86ac                         ; 1000:8677
        call_script _script_867c                        ; 1000:8679

; 1000:86aa
LAB_1000_86aa:
        CLC                                             ; 1000:86aa
        RET                                             ; 1000:86ab
; 1000:86ac
LAB_1000_86ac:
        DEC AL                                          ; 1000:86ac
        JNZ SHORT LAB_1000_86e3                         ; 1000:86ae
        call_script _script_86b3                        ; 1000:86b0

; 1000:86e1
LAB_1000_86e1:
        CLC                                             ; 1000:86e1
        RET                                             ; 1000:86e2
; 1000:86e3
LAB_1000_86e3:
        DEC AL                                          ; 1000:86e3
        JNZ SHORT LAB_1000_871a                         ; 1000:86e5
        call_script _script_86ea                        ; 1000:86e7

; 1000:8718
LAB_1000_8718:
        CLC                                             ; 1000:8718
        RET                                             ; 1000:8719
; 1000:871a
LAB_1000_871a:
        call_script _script_871d                        ; 1000:871a

; 1000:874b
LAB_1000_874b:
        CLC                                             ; 1000:874b
        RET                                             ; 1000:874c
LAB_1000_874d:
        call_script _script_8750                        ; 1000:874d

; 1000:89aa
LAB_1000_89aa:
        CLC                                             ; 1000:89aa
        RET                                             ; 1000:89ab
LAB_1000_89ac:
        call_script _script_89af                        ; 1000:89ac

; 1000:8b00
LAB_1000_8b00:
        CLC                                             ; 1000:8b00
        RET                                             ; 1000:8b01
LAB_1000_8b02:
        call_script _script_8b05                        ; 1000:8b02

; 1000:8c49
LAB_1000_8c49:
        CLC                                             ; 1000:8c49
        RET                                             ; 1000:8c4a
LAB_1000_8c4b:
        call_script _script_8c4e                        ; 1000:8c4b

; 1000:8e74
LAB_1000_8e74:
        CLC                                             ; 1000:8e74
        RET                                             ; 1000:8e75
LAB_1000_8e76:
        call_script _script_8e79                        ; 1000:8e76

; 1000:90e8
LAB_1000_90e8:
        CLC                                             ; 1000:90e8
        RET                                             ; 1000:90e9
LAB_1000_90ea:
        call_script _script_90ed                        ; 1000:90ea

; 1000:9320
LAB_1000_9320:
        CLC                                             ; 1000:9320
        RET                                             ; 1000:9321
LAB_1000_9322:
        call_script _script_9325                        ; 1000:9322

; 1000:9512
LAB_1000_9512:
        CLC                                             ; 1000:9512
        RET                                             ; 1000:9513
LAB_1000_9514:
        call_script _script_9517                        ; 1000:9514

; 1000:96c8
LAB_1000_96c8:
        CLC                                             ; 1000:96c8
        RET                                             ; 1000:96c9
LAB_1000_96ca:
        call_script _script_96cd                        ; 1000:96ca

; 1000:9935
LAB_1000_9935:
        CLC                                             ; 1000:9935
        RET                                             ; 1000:9936
LAB_1000_9937:
        call_script _script_993a                        ; 1000:9937

; 1000:99b8
LAB_1000_99b8:
        MOV BYTE PTR DS:[pause_mask], 80h               ; 1000:99b8
        MOV WORD PTR DS:[39B5h], 4Eh                    ; 1000:99bd
        MOV WORD PTR DS:[39B7h], 82h                    ; 1000:99c3
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:99c9
LAB_1000_99cc:
        call_script _script_99cf                        ; 1000:99cc

; 1000:9a19
LAB_1000_9a19:
        MOV WORD PTR DS:[39B5h], 0C8h                   ; 1000:9a19
        MOV WORD PTR DS:[39B7h], 16h                    ; 1000:9a1f
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9a25
LAB_1000_9a28:
        call_script _script_9a2b                        ; 1000:9a28

; 1000:9a73
LAB_1000_9a73:
        MOV WORD PTR DS:[39B5h], 0ECh                   ; 1000:9a73
        MOV WORD PTR DS:[39B7h], 16h                    ; 1000:9a79
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9a7f
LAB_1000_9a82:
        call_script _script_9a85                        ; 1000:9a82

; 1000:9a9f
LAB_1000_9a9f:
        MOV WORD PTR DS:[39B5h], 110h                   ; 1000:9a9f
        MOV WORD PTR DS:[39B7h], 8h                     ; 1000:9aa5
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9aab
LAB_1000_9aae:
        call_script _script_9ab1                        ; 1000:9aae

; 1000:9acd
LAB_1000_9acd:
        MOV WORD PTR DS:[39B5h], 112h                   ; 1000:9acd
        MOV WORD PTR DS:[39B7h], 16h                    ; 1000:9ad3
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9ad9
LAB_1000_9adc:
        call_script _script_9adf                        ; 1000:9adc

; 1000:9b61
LAB_1000_9b61:
        MOV WORD PTR DS:[39B5h], 0D8h                   ; 1000:9b61
        MOV WORD PTR DS:[39B7h], 1Dh                    ; 1000:9b67
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9b6d
LAB_1000_9b70:
        call_script _script_9b73                        ; 1000:9b70

; 1000:9ba1
LAB_1000_9ba1:
        MOV WORD PTR DS:[39B5h], 0C0h                   ; 1000:9ba1
        MOV WORD PTR DS:[39B7h], 26h                    ; 1000:9ba7
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9bad
LAB_1000_9bb0:
        call_script _script_9bb3                        ; 1000:9bb0

; 1000:9be1
LAB_1000_9be1:
        MOV WORD PTR DS:[39B5h], 0C0h                   ; 1000:9be1
        MOV WORD PTR DS:[39B7h], 30h                    ; 1000:9be7
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9bed
LAB_1000_9bf0:
        call_script _script_9bf3                        ; 1000:9bf0

; 1000:9c56
LAB_1000_9c56:
        MOV WORD PTR DS:[39B5h], 0E3h                   ; 1000:9c56
        MOV WORD PTR DS:[39B7h], 3Ch                    ; 1000:9c5c
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9c62
LAB_1000_9c65:
        call_script _script_9c68                        ; 1000:9c65

; 1000:9ca6
LAB_1000_9ca6:
        MOV WORD PTR DS:[39B5h], 0FCh                   ; 1000:9ca6
        MOV WORD PTR DS:[39B7h], 44h                    ; 1000:9cac
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9cb2
LAB_1000_9cb5:
        call_script _script_9cb8                        ; 1000:9cb5

; 1000:9d23
LAB_1000_9d23:
        MOV WORD PTR DS:[39B5h], 0E3h                   ; 1000:9d23
        MOV WORD PTR DS:[39B7h], 4Ch                    ; 1000:9d29
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9d2f
LAB_1000_9d32:
        call_script _script_9d35                        ; 1000:9d32

; 1000:9d6e
LAB_1000_9d6e:
        MOV WORD PTR DS:[39B5h], 100h                   ; 1000:9d6e
        MOV WORD PTR DS:[39B7h], 54h                    ; 1000:9d74
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9d7a
LAB_1000_9d7d:
        call_script _script_9d80                        ; 1000:9d7d

; 1000:9dad
LAB_1000_9dad:
        MOV WORD PTR DS:[39B5h], 100h                   ; 1000:9dad
        MOV WORD PTR DS:[39B7h], 5Ch                    ; 1000:9db3
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9db9
LAB_1000_9dbc:
        call_script _script_9dbf                        ; 1000:9dbc

; 1000:9df3
LAB_1000_9df3:
        MOV WORD PTR DS:[39B5h], 100h                   ; 1000:9df3
        MOV WORD PTR DS:[39B7h], 64h                    ; 1000:9df9
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9dff
LAB_1000_9e02:
        call_script _script_9e05                        ; 1000:9e02

; 1000:9e2d
LAB_1000_9e2d:
        MOV WORD PTR DS:[39B5h], 100h                   ; 1000:9e2d
        MOV WORD PTR DS:[39B7h], 6Ch                    ; 1000:9e33
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9e39
LAB_1000_9e3c:
        call_script _script_9e3f                        ; 1000:9e3c

; 1000:9ea7
LAB_1000_9ea7:
        MOV WORD PTR DS:[39B5h], 100h                   ; 1000:9ea7
        MOV WORD PTR DS:[39B7h], 74h                    ; 1000:9ead
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9eb3
LAB_1000_9eb6:
        call_script _script_9eb9                        ; 1000:9eb6

; 1000:9efd
LAB_1000_9efd:
        MOV WORD PTR DS:[39B5h], 0B8h                   ; 1000:9efd
        MOV WORD PTR DS:[39B7h], 84h                    ; 1000:9f03
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9f09
LAB_1000_9f0c:
        call_script _script_9f0f                        ; 1000:9f0c

; 1000:9f2b
LAB_1000_9f2b:
        MOV WORD PTR DS:[39B5h], 0B8h                   ; 1000:9f2b
        MOV WORD PTR DS:[39B7h], 0A8h                   ; 1000:9f31
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9f37
LAB_1000_9f3a:
        call_script _script_9f3d                        ; 1000:9f3a

; 1000:9fbd
LAB_1000_9fbd:
        MOV WORD PTR DS:[39B5h], 0C4h                   ; 1000:9fbd
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:9fc3
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9fc9
LAB_1000_9fcc:
        call_script _script_9fcf                        ; 1000:9fcc

; 1000:9fe3
LAB_1000_9fe3:
        MOV WORD PTR DS:[39B5h], 0D4h                   ; 1000:9fe3
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:9fe9
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:9fef
LAB_1000_9ff2:
        call_script _script_9ff5                        ; 1000:9ff2

; 1000:a028
LAB_1000_a028:
        MOV WORD PTR DS:[39B5h], 0F2h                   ; 1000:a028
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a02e
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a034
LAB_1000_a037:
        call_script _script_a03a                        ; 1000:a037

; 1000:a07e
LAB_1000_a07e:
        MOV WORD PTR DS:[39B5h], 0FCh                   ; 1000:a07e
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a084
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a08a
LAB_1000_a08d:
        call_script _script_a090                        ; 1000:a08d

; 1000:a118
LAB_1000_a118:
        MOV WORD PTR DS:[39B5h], 104h                   ; 1000:a118
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a11e
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a124
LAB_1000_a127:
        call_script _script_a12a                        ; 1000:a127

; 1000:a141
LAB_1000_a141:
        MOV WORD PTR DS:[39B5h], 10Ch                   ; 1000:a141
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a147
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a14d
LAB_1000_a150:
        call_script _script_a153                        ; 1000:a150

; 1000:a1ef
LAB_1000_a1ef:
        MOV WORD PTR DS:[39B5h], 114h                   ; 1000:a1ef
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a1f5
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a1fb
LAB_1000_a1fe:
        call_script _script_a201                        ; 1000:a1fe

; 1000:a251
LAB_1000_a251:
        MOV WORD PTR DS:[39B5h], 11Ch                   ; 1000:a251
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a257
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a25d
LAB_1000_a260:
        call_script _script_a263                        ; 1000:a260

; 1000:a2e4
LAB_1000_a2e4:
        MOV WORD PTR DS:[39B5h], 11Ch                   ; 1000:a2e4
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a2ea
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a2f0
LAB_1000_a2f3:
        call_script _script_a2f6                        ; 1000:a2f3

; 1000:a313
LAB_1000_a313:
        MOV WORD PTR DS:[39B5h], 124h                   ; 1000:a313
        MOV WORD PTR DS:[39B7h], 9Ch                    ; 1000:a319
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a31f
LAB_1000_a322:
        call_script _script_a325                        ; 1000:a322

; 1000:a35c
LAB_1000_a35c:
        MOV WORD PTR DS:[39B5h], 0D7h                   ; 1000:a35c
        MOV WORD PTR DS:[39B7h], 3h                     ; 1000:a362
        MOV BYTE PTR DS:[side_flags], 40h                    ; 1000:a368
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a36d
LAB_1000_a370:
        call_script _script_a373                        ; 1000:a370

; 1000:a3fe
LAB_1000_a3fe:
        CALL FUN_1000_4530                              ; 1000:a3fe
        call_script _script_a404                        ; 1000:a401

; 1000:a408
LAB_1000_a408:
        CLC                                             ; 1000:a408
        RET                                             ; 1000:a409
LAB_1000_a40a:
        call_script _script_a40d                        ; 1000:a40a

; 1000:a458
LAB_1000_a458:
        MOV WORD PTR DS:[39B5h], 0B8h                   ; 1000:a458
        MOV WORD PTR DS:[39B7h], 1Eh                    ; 1000:a45e
        MOV BYTE PTR DS:[side_flags], 50h                    ; 1000:a464
        JMP NEAR PTR LAB_1000_a52e                      ; 1000:a469
LAB_1000_a46c:
        call_script _script_a46f                        ; 1000:a46c

; 1000:a4b6
LAB_1000_a4b6:
        MOV BYTE PTR DS:[39B1h], 2h                     ; 1000:a4b6
        MOV WORD PTR DS:[39B5h], 0D4h                   ; 1000:a4bb
        MOV WORD PTR DS:[39B7h], 0BEh                   ; 1000:a4c1
        JMP SHORT LAB_1000_a52e                         ; 1000:a4c7
; 1000:a4c9
        DB  90h                                         ; 1000:a4c9  .

LAB_1000_a4ca:
        call_script _script_a4cd                        ; 1000:a4ca

; 1000:a50e
LAB_1000_a50e:
        MOV BYTE PTR DS:[39B1h], 3h                     ; 1000:a50e
        MOV WORD PTR DS:[39B5h], 0E0h                   ; 1000:a513
        MOV WORD PTR DS:[39B7h], 0BEh                   ; 1000:a519
        CMP BYTE PTR DS:[clock_minutes], 0              ; 1000:a51f
        JNZ SHORT LAB_1000_a52b                         ; 1000:a524
        MOV BYTE PTR DS:[clock_minutes], 1Eh            ; 1000:a526
; 1000:a52b
LAB_1000_a52b:
        JMP SHORT LAB_1000_a52e                         ; 1000:a52b
; 1000:a52d
        DB  90h                                         ; 1000:a52d  .

; 1000:a52e
LAB_1000_a52e:
        CALL FUN_1000_4530                              ; 1000:a52e
        TEST BYTE PTR DS:[frame_count], 1h              ; 1000:a531
        JNZ SHORT LAB_1000_a53e                         ; 1000:a536
        MOV BX, 39B2h                                   ; 1000:a538
        CALL FUN_1000_580c                              ; 1000:a53b
; 1000:a53e
LAB_1000_a53e:
        call_script _script_a541                        ; 1000:a53e

; 1000:a545
LAB_1000_a545:
        CLC                                             ; 1000:a545
        RET                                             ; 1000:a546
LAB_1000_a547:
        MOV BYTE PTR DS:[instructions_seen], 1h         ; 1000:a547
        call_script _script_a54f                        ; 1000:a54c

; 1000:a727
LAB_1000_a727:
        CLC                                             ; 1000:a727
        RET                                             ; 1000:a728
; 1000:a729
        DB  0E8h, 0CFh, 0B0h, 7Dh, 45h, 0ABh, 0B2h, 0A6h; 1000:a729  ...}E...
        DB  9Ch, 92h, 88h, 94h, 0A8h, 48h, 01h, 0C2h    ; 1000:a731  .....H..
        DB  3Ch, 45h, 06h, 80h, 94h, 34h, 0E9h, 7Fh     ; 1000:a739  <E...4..
        DB  84h, 48h, 0F0h, 88h, 97h, 3Fh, 0D3h, 0E7h   ; 1000:a741  .H...?..
        DB  87h, 3Ch, 0D2h, 0DBh, 97h, 4Eh, 0FCh, 0A6h  ; 1000:a749  .<...N..
        DB  57h, 0F0h, 0BEh, 5Fh, 1Ch, 0CCh, 83h, 0Bh   ; 1000:a751  W.._....
        DB  0BCh, 0ACh, 0DAh, 97h, 68h, 07h, 0C1h, 59h  ; 1000:a759  ....h..Y
        DB  68h, 18h, 9Ch, 0A4h, 63h, 1Ch, 8Eh, 9Ah     ; 1000:a761  h...c...
        DB  51h, 01h, 0ACh, 3Eh, 57h, 0F4h, 0ABh, 21h   ; 1000:a769  Q..>W..!
        DB  34h, 0DEh, 83h, 47h, 0FFh, 77h, 89h, 2Ah    ; 1000:a771  4..G.w.*
        DB  0E1h, 0A3h, 64h, 20h, 0CBh, 4Ah, 3Ah, 7Ah   ; 1000:a779  ..d .J:z
        DB  1Ah, 0CFh, 92h, 24h, 0ECh, 05h, 0A2h, 59h   ; 1000:a781  ...$...Y
        DB  0CFh, 0D0h, 0A0h, 41h, 0D7h, 0E5h, 98h, 4Eh ; 1000:a789  ...A...N
        DB  0C6h, 0D6h, 88h, 29h, 0EFh, 90h, 60h, 01h   ; 1000:a791  ...)..`.
        DB  0BBh, 53h, 6Ch, 0FFh, 0C9h, 41h, 55h, 0FCh  ; 1000:a799  .Sl..AU.
        DB  7Eh, 8Eh, 3Ah, 0E3h, 0BAh, 15h, 05h, 41h    ; 1000:a7a1  ~.:....A
        DB  0EDh, 9Ah, 51h, 22h, 0C1h, 57h, 5Eh, 1Fh    ; 1000:a7a9  ..Q".W^.
        DB  0A1h, 0B5h, 55h, 17h, 0C2h, 79h, 16h, 0D0h  ; 1000:a7b1  ..U..y..
        DB  60h, 74h, 14h, 0C9h, 8Ch, 12h, 13h, 0D8h    ; 1000:a7b9  `t......
        DB  8Bh, 52h, 0Eh, 92h, 93h, 5Fh, 07h, 9Fh      ; 1000:a7c1  .R..._..
        DB  0B1h, 52h, 09h, 0CBh, 50h, 40h, 80h, 20h    ; 1000:a7c9  .R..P@. 
        DB  0D5h, 98h, 1Eh, 1Fh, 0BDh, 0C9h, 7Ah, 3Ch   ; 1000:a7d1  ......z<
        DB  0E8h, 8Ch, 39h, 0CFh, 0D2h, 98h, 4Fh, 04h   ; 1000:a7d9  ..9...O.
        DB  0A3h, 6Bh, 0F5h, 0A6h, 96h, 82h, 0B8h, 14h  ; 1000:a7e1  .k......
        DB  00h, 0E2h, 0FEh, 48h, 75h, 0FBh, 0BEh, 0ADh ; 1000:a7e9  ...Hu...
        DB  6Eh, 0F9h, 0C3h, 00h, 00h, 00h, 00h, 00h    ; 1000:a7f1  n.......
        DB  00h, 00h, 00h, 00h, 00h, 00h, 00h           ; 1000:a7f9  .......


; ------------------------------------------------------------
; 1000:a800
FUN_1000_a800:
        MOV SI, 39C1h                                   ; 1000:a800
        MOV DX, 21h                                     ; 1000:a803
        MOV AX, 0B800h                                  ; 1000:a806
        MOV ES, AX                                      ; 1000:a809
        MOV DI, 3D0h                                    ; 1000:a80b
; 1000:a80e
LAB_1000_a80e:
        MOV CX, 50h                                     ; 1000:a80e
        SUB CX, DX                                      ; 1000:a811
        REP MOVSB                                       ; 1000:a813
        ADD DI, DX                                      ; 1000:a815
        SUB DI, 50h                                     ; 1000:a817
        ADD DI, WORD PTR 2000h                          ; 1000:a81a
        MOV CX, 50h                                     ; 1000:a81e
        SUB CX, DX                                      ; 1000:a821
        REP MOVSB                                       ; 1000:a823
        ADD DI, DX                                      ; 1000:a825
        SUB DI, WORD PTR 2000h                          ; 1000:a827
        CMP SI, WORD PTR 4C1Dh                          ; 1000:a82b
        JC SHORT LAB_1000_a80e                          ; 1000:a82f
        MOV BYTE PTR DS:[rng_seed], 67h                 ; 1000:a831
        MOV CX, 2BCh                                    ; 1000:a836
; 1000:a839
LAB_1000_a839:
        CALL FUN_1000_437a                              ; 1000:a839
        MOV DI, AX                                      ; 1000:a83c
        AND DI, WORD PTR 3FFFh                          ; 1000:a83e
        PUSH CX                                         ; 1000:a842
        MOV CL, 5h                                      ; 1000:a843
        SHR AH, CL                                      ; 1000:a845
        AND AH, 6h                                      ; 1000:a847
        MOV CL, AH                                      ; 1000:a84a
        MOV AL, 3h                                      ; 1000:a84c
        SHL AL, CL                                      ; 1000:a84e
        MOV AH, BYTE PTR ES:[DI]                        ; 1000:a850
        TEST AH, 0AAh                                   ; 1000:a853
        JNZ SHORT LAB_1000_a85d                         ; 1000:a856
        AND AL, 11h                                     ; 1000:a858
        XOR BYTE PTR ES:[DI], AL                        ; 1000:a85a
; 1000:a85d
LAB_1000_a85d:
        CALL FUN_1000_a874                              ; 1000:a85d
        POP CX                                          ; 1000:a860
        PUSH CX                                         ; 1000:a861
        CMP CX, WORD PTR 226h                           ; 1000:a862
        JA SHORT LAB_1000_a86b                          ; 1000:a866
        CALL FUN_1000_0b45                              ; 1000:a868
; 1000:a86b
LAB_1000_a86b:
        MOV CX, 50h                                     ; 1000:a86b
; 1000:a86e
LAB_1000_a86e:
        LOOP LAB_1000_a86e                              ; 1000:a86e
        POP CX                                          ; 1000:a870
        LOOP LAB_1000_a839                              ; 1000:a871
        RET                                             ; 1000:a873

; ------------------------------------------------------------
; 1000:a874
FUN_1000_a874:
        MOV DI, 168Ah                                   ; 1000:a874
        MOV BX, OFFSET title_text_1                                  ; 1000:a877
        CALL FUN_1000_a899                              ; 1000:a87a
        MOV DI, 1908h                                   ; 1000:a87d
        MOV BX, OFFSET title_text_2                                  ; 1000:a880
        CALL FUN_1000_a899                              ; 1000:a883
        MOV DI, 1B95h                                   ; 1000:a886
        MOV BX, OFFSET title_text_3                                  ; 1000:a889
        CALL FUN_1000_a899                              ; 1000:a88c
        MOV DI, 1E07h                                   ; 1000:a88f
        MOV BX, OFFSET title_text_4                                  ; 1000:a892
        CALL FUN_1000_a899                              ; 1000:a895
        RET                                             ; 1000:a898

; ------------------------------------------------------------
; 1000:a899
FUN_1000_a899:
        MOV BYTE PTR DS:[0A264h], 1h                    ; 1000:a899
; 1000:a89e
LAB_1000_a89e:
        MOV AL, BYTE PTR CS:[BX]                        ; 1000:a89e
        CALL decode_script_byte                         ; 1000:a8a1
        INC BX                                          ; 1000:a8a4
        AND AL, AL                                      ; 1000:a8a5
        JZ SHORT LAB_1000_a8d0                          ; 1000:a8a7
        CMP AL, 4h                                      ; 1000:a8a9
        JC SHORT LAB_1000_a89e                          ; 1000:a8ab
        PUSH DI                                         ; 1000:a8ad
        MOV SI, WORD PTR DS:[font_pointer]              ; 1000:a8ae
        MOV CX, 4h                                      ; 1000:a8b2
        XOR AH, AH                                      ; 1000:a8b5
        SHL AX, CL                                      ; 1000:a8b7
        ADD SI, AX                                      ; 1000:a8b9
; 1000:a8bb
LAB_1000_a8bb:
        LODSW                                           ; 1000:a8bb
        MOV WORD PTR ES:[DI], AX                        ; 1000:a8bc
        LODSW                                           ; 1000:a8bf
        MOV WORD PTR ES:[DI + 2000h], AX                ; 1000:a8c0
        ADD DI, 50h                                     ; 1000:a8c5
        LOOP LAB_1000_a8bb                              ; 1000:a8c8
        POP DI                                          ; 1000:a8ca
        ADD DI, 2h                                      ; 1000:a8cb
        JMP SHORT LAB_1000_a89e                         ; 1000:a8ce
; 1000:a8d0
LAB_1000_a8d0:
        RET                                             ; 1000:a8d0
; 1000:a8d1
        DB  90h, 0FCh, 83h, 0AFh                                    ; 1000:a8d1
title_text_1:
        DB  0D4h, 43h, 0ACh, 0FCh                                    ; 1000:a8d5
        DB  95h, 5Dh, 0Ch, 0AFh, 6Ch, 1Ch, 0A0h, 92h    ; 1000:a8d9  .]..l...
        DB  5Ch, 38h, 0E8h, 0C8h, 0B2h, 88h, 54h, 34h   ; 1000:a8e1  \8....T4
        DB  16h, 25h, 0C7h, 78h, 48h, 0E9h, 8Ch, 89h    ; 1000:a8e9  .%.xH...
        DB  1Ch, 0ECh, 8Dh, 25h, 0E1h, 0E8h, 02h, 0AFh  ; 1000:a8f1  ...%....
title_text_2:
        DB  0B0h, 43h, 0ACh, 0E9h, 0B2h, 64h, 1Dh, 0BDh ; 1000:a8f9  .C...d..
        DB  62h, 17h, 0D1h, 95h, 0Dh, 0E9h, 0D1h, 0C2h  ; 1000:a901  b.......
        DB  99h, 5Fh, 26h, 0E4h, 0ACh, 0AFh, 6Ah, 3Ah   ; 1000:a909  ._&...j:
        DB  0E2h, 6Ah, 77h, 40h, 0C6h, 6Fh, 44h, 0DEh   ; 1000:a911  .jw@.oD.
        DB  9Dh, 51h, 0FBh, 5Fh, 0E8h, 0DBh, 0AEh                                    ; 1000:a919
title_text_3:
        DB  89h                                    ; 1000:a920
        DB  43h, 0ACh, 0E7h, 0B1h, 65h, 0EDh, 0FFh, 0A4h; 1000:a921  C...e...
        DB  59h, 13h, 0D7h, 82h, 0FCh, 0Eh, 0AFh, 78h   ; 1000:a929  Y......x
        DB  17h, 0DFh, 91h, 2Ah, 0E4h, 5Ch, 0E8h, 0C1h  ; 1000:a931  ...*.\..
        DB  0AEh                                    ; 1000:a939
title_text_4:
        DB  6Fh, 43h, 0ACh, 0A6h                                    ; 1000:a93a


; ------------------------------------------------------------
; 1000:a93e
; intro_script in script.c is this banner. show_intro passes
; it to print_inline2. ES stays DS for the clear at resume_banner.
FUN_1000_a93e:
        PUSH ES
        CALL _show_intro
        POP ES
; 1000:ac29
LAB_1000_ac29:
        MOV WORD PTR DS:[wait_word], 48h                ; 1000:ac29
; 1000:ac2f
LAB_1000_ac2f:
        CMP WORD PTR DS:[wait_word], 0                  ; 1000:ac2f
        JNZ SHORT LAB_1000_ac2f                         ; 1000:ac34
        RET                                             ; 1000:ac36

; ------------------------------------------------------------
; SI comes back. age_debris calls this when a lifetime hits 0.
PUBLIC _checksum_stub
_checksum_stub:
        PUSH SI
        CALL FUN_1000_ac37
        POP SI
        RET

; ------------------------------------------------------------
; 1000:ac37
FUN_1000_ac37:
        RET

FUN_1000_ac56:
        MOV WORD PTR DS:[frame_delay], 0                ; 1000:ac56
        CLI                                             ; 1000:ac5c
        MOV AL, DS:[pic_mask]                           ; 1000:ac5d
        AND AL, 0FDh                                    ; 1000:ac60
        OUT 21h, AL                                     ; 1000:ac62
        STI                                             ; 1000:ac64
        RET                                             ; 1000:ac65

END start
