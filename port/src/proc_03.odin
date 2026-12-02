package trek

// Procedures 1000:3066 through 1000:3fc1.
// The assembly is the listing. The body is empty until the procedure is translated.
// A notes line is a name already supported by the annotation notes.

// 1000:3066 bump_close_ships is in ship.odin.

// 1000:30a4 scale_hit_charge is in ship.odin.

// 1000:30ec sweep_ship_mines is in ship.odin.

// 1000:3109 sweep_mines is in ship.odin.

// 1000:31d1 decay_impulse is in ship.odin.

// 1000:31f0 scan_side_planets is in ship.odin.

// 1000:3225 planet_array_for_record is in planet.odin.

// 1000:3228 planet_array_for_level is in ship.odin.

// 1000:3247 scan_near_planets is in ship.odin.

// 1000:32e5 mark_planet_contact is in ship.odin.

// 1000:36b5 tend_extra_records is in ship.odin.

// 1000:37a1 cap_weapons_cooldown is in ship.odin.

// 1000:37ac move_ships_and_shots is in ship.odin.

// 1000:382a step_position is in ship.odin.

// @proc 1000:3974
// listing: FUN_1000_3974
// status: unread
// 1000:3974  FUN_1000_3974:
// 1000:3974      b0 00                    MOV AL,0x0
// 1000:3976      b4 80                    MOV AH,0x80
// 1000:3978      e8 16 00                 CALL 0x1000:3991
// 1000:397b      b0 01                    MOV AL,0x1
// 1000:397d      b4 40                    MOV AH,0x40
// 1000:397f      e8 0f 00                 CALL 0x1000:3991
// 1000:3982      b0 02                    MOV AL,0x2
// 1000:3984      b4 20                    MOV AH,0x20
// 1000:3986      e8 08 00                 CALL 0x1000:3991
// 1000:3989      b0 03                    MOV AL,0x3
// 1000:398b      b4 10                    MOV AH,0x10
// 1000:398d      e8 01 00                 CALL 0x1000:3991
// 1000:3990      c3                       RET
fun_3974 :: proc() {
}

// @proc 1000:3991
// listing: FUN_1000_3991
// status: unread
// 1000:3991  FUN_1000_3991:
// 1000:3991      a2 74 a2                 MOV [0xa274],AL
// 1000:3994      b0 00                    MOV AL,0x0
// 1000:3996  LAB_1000_3996:
// 1000:3996      50                       PUSH AX
// 1000:3997      e8 72 f0                 CALL 0x1000:2a0c
// 1000:399a      58                       POP AX
// 1000:399b      50                       PUSH AX
// 1000:399c      80 7c 19 04              CMP byte ptr [SI + 0x19],0x4
// 1000:39a0      72 0b                    JC 0x1000:39ad
// 1000:39a2      80 7c 19 80              CMP byte ptr [SI + 0x19],0x80
// 1000:39a6      73 05                    JNC 0x1000:39ad
// 1000:39a8      e8 da 04                 CALL 0x1000:3e85
// 1000:39ab      58                       POP AX
// 1000:39ac      50                       PUSH AX
// 1000:39ad  LAB_1000_39ad:
// 1000:39ad      8a 44 11                 MOV AL,byte ptr [SI + 0x11]
// 1000:39b0      24 1f                    AND AL,0x1f
// 1000:39b2      74 03                    JZ 0x1000:39b7
// 1000:39b4      e8 08 00                 CALL 0x1000:39bf
// 1000:39b7  LAB_1000_39b7:
// 1000:39b7      58                       POP AX
// 1000:39b8      fe c0                    INC AL
// 1000:39ba      3c 04                    CMP AL,0x4
// 1000:39bc      72 d8                    JC 0x1000:3996
// 1000:39be      c3                       RET
fun_3991 :: proc() {
}

// 1000:39bf dispatch_seek is in ship.odin.

// 1000:3e2a discount_seek_distance is in ship.odin.

// 1000:3e85 steer_shot is in ship.odin.

// 1000:3f57 planet_team_flag is in ship.odin.

// 1000:3f6a paced_seek is in ship.odin.

// 1000:3fb3 seek_in_range is in ship.odin.

// 1000:3fc1 store_desired_heading is in ship.odin.

