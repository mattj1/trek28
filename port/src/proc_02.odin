package trek

// Procedures 1000:202f through 1000:2f9d.
// The assembly is the listing. The body is empty until the procedure is translated.
// A notes line is a name already supported by the annotation notes.

// 1000:1f1c update_side_ships is in ship.odin.

// 1000:2002 spawn_debris is in ship.odin.

// @proc 1000:202f
// listing: FUN_1000_202f
// notes: age_debris
// status: unread
// 1000:202f  FUN_1000_202f:
// 1000:202f      a0 d2 89                 MOV AL,[0x89d2]
// 1000:2032      24 07                    AND AL,0x7
// 1000:2034      3c 04                    CMP AL,0x4
// 1000:2036      74 01                    JZ 0x1000:2039
// 1000:2038      c3                       RET
// 1000:2039  LAB_1000_2039:
// 1000:2039      be 8c a0                 MOV SI,0xa08c
// 1000:203c      b9 30 00                 MOV CX,0x30
// 1000:203f  LAB_1000_203f:
// 1000:203f      80 3c 00                 CMP byte ptr [SI],0x0
// 1000:2042      74 0b                    JZ 0x1000:204f
// 1000:2044      fe 0c                    DEC byte ptr [SI]
// 1000:2046      75 07                    JNZ 0x1000:204f
// 1000:2048      56                       PUSH SI
// 1000:2049      51                       PUSH CX
// 1000:204a      e8 ea 8b                 CALL 0x1000:ac37
// 1000:204d      59                       POP CX
// 1000:204e      5e                       POP SI
// 1000:204f  LAB_1000_204f:
// 1000:204f      83 c6 07                 ADD SI,0x7
// 1000:2052      e2 eb                    LOOP 0x1000:203f
// 1000:2054      c3                       RET
fun_202f :: proc() {
}

// 1000:2055 charge_impulse_and_heal is in ship.odin.

// 1000:20e3 apply_damage_thresholds is in ship.odin.

// 1000:210a apply_energy_charge is in ship.odin.

// 1000:218b slew_impulse and 1000:21af step_impulse are in ship.odin.

// 1000:221e slew_heading is in ship.odin.

// 1000:226c drain_invisibility is in ship.odin.

// 1000:22a2 walk_planets is in planet.odin.

// 1000:2310 relocate_planet is in planet.odin.

// 1000:2343 tick_mine_lifetimes is in ship.odin.

// 1000:237b add_scaled_charge is in ship.odin.

// 1000:239b add_pending_charge is in ship.odin.

// 1000:23b3 read_handicap is in ship.odin.

// 1000:2a0c ship_ptr_from_al is in ship.odin.

// 1000:2a26 range_heading is in ship.odin.

// 1000:2b36 short_delta is in ship.odin.

// 1000:2b52 abs_word is in ship.odin.

// @proc 1000:2b5b
// listing: FUN_1000_2b5b
// status: unread
// 1000:2b5b  FUN_1000_2b5b:
// 1000:2b5b      e8 c0 00                 CALL 0x1000:2c1e
// 1000:2b5e      e8 92 03                 CALL 0x1000:2ef3
// 1000:2b61      e8 9e 02                 CALL 0x1000:2e02
// 1000:2b64      e8 fe 03                 CALL 0x1000:2f65
// 1000:2b67      e8 86 06                 CALL 0x1000:31f0
// 1000:2b6a      e8 7f 05                 CALL 0x1000:30ec
// 1000:2b6d      e8 37 00                 CALL 0x1000:2ba7
// 1000:2b70      e8 42 0b                 CALL 0x1000:36b5
// 1000:2b73      c3                       RET
fun_2b5b :: proc() {
}

// 1000:2b74 clear_frame_scratch is in ship.odin.

// 1000:2ba7 walk_base_shots is in ship.odin.

// 1000:2be8 hit_base is in ship.odin.

// 1000:2c1e approach_bases is in ship.odin.

// 1000:2c6d close_on_base is in ship.odin.

// 1000:2cfa reach_base is in ship.odin.

// 1000:2d70 transfer_base_stock is in ship.odin.

// 1000:2e02 walk_shots is in ship.odin.

// 1000:2e3d resolve_shot_hit is in ship.odin.

// 1000:2ed4 add_score_div100 is in ship.odin.

// 1000:2ef3 cancel_shots_between_sides is in ship.odin.

// 1000:2f24 cancel_close_shots is in ship.odin.

// 1000:2f65 meet_ships_between_sides is in ship.odin.

// 1000:2f9d meet_ships is in ship.odin.

