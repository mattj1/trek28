# Port order

Bottom-up order for moving `small/trek.asm` procedures into C. A function is ready when every procedure it calls is already in C, or is one of the four call-shape routines left in asm. Port the level-0 rows first, then the next level, walking back toward `start` and `play_game`.

An edge is a `CALL`, a tail `JMP`, a conditional branch to another procedure, or a fall-through into the next procedure. `INT` does not count. Calls to `_set_palette`, `_arm_invisible`, and `_warp_ship` are already satisfied. There is no mutual recursion. `FUN_1000_666c` calls itself, so it can be ported once its other callees are in C.

Instruction counts are assembly lines. `DB` bytes are not counted. Arguments come from `small/FUNCTIONS.md`. `key` in the callers column means the command table jumps there; that jump is indirect, so it is not a porting edge.

## Already in C

- `FUN_1000_0baf` is `_set_palette` in `palette.c`. The asm wrapper saves AX and BX.
- `gate_1000_1cc3` is `_arm_invisible` in `ship.c`.
- `_warp_ship` in `ship.c` is the old body of the W command. `gate_1000_1ccd` still calls `FUN_1000_1e92` and then `_warp_ship`, and it stays in asm until that gate is ported.
- `FUN_1000_1ec1` is `_side_flag_ptr` in `side.c`. `cdecl_gate` copies the returned pointer from AX to BX.
- `FUN_1000_1a97` is `_store_if_local` in `side.c`. BX is the word pointer and AX is the value. The store happens when `(current_side ^ local_side) & 3` is 0.
- `FUN_1000_239b` is `_add_pending_charge` in `ship.c`. The wrapper restores AX and BX. `FUN_1000_237b` still falls into this label.
- `FUN_1000_2a0c` is `_ship_ptr_from_al` in `ship.c`. The wrapper copies the pointer to SI, tests ship_flags bit 7, and restores CX.
- `FUN_1000_3228` is `_planet_array_for_level` in `planet.c`. The wrapper copies the pointer to DI, restores AX, and loads objects_per_level into CX. `FUN_1000_3225` still falls into this label.
- `FUN_1000_20e3` is `_enforce_damage` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship.
- `FUN_1000_2002` is `_spawn_debris` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship.
- `FUN_1000_221e` is `_slew_heading` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship.
- `FUN_1000_437a` is `_next_random` in `rng.c`. AX comes back as the new rng_seed. The wrapper restores BX, CX, DX, and ES.
- `FUN_1000_2470` is `_distance_sqrt_index` in `distance.c`. AH is the XLAT table and AL is the index. The gate leaves the root in AX, leaves BX as the table base, and restores CX, DX, and ES.
- `FUN_1000_1d64` is `_fill_mine_slot` in `ship.c`. `cdecl_gate` passes SI as the mine array and DI as the ship. A full array leaves `ship_mines` unchanged. `LAB_1000_1d2f` still branches into this label.
- `FUN_1000_2055` is `_charge_impulse_and_heal` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship. The charge calls `add_pending_charge`.
- `FUN_1000_21af` is `_step_impulse` in `ship.c`. BL comes back as the actual nibble and the gate restores BH. The step calls `add_pending_charge`.
- `FUN_1000_23b3` is `_read_handicap` in `side.c`. AL is the current side's handicap byte. The gate restores BX and CX.
- `FUN_1000_23cc` is `_toroidal_distance` in `distance.c`. AX is the scaled distance, or `0xFFFF` with carry set when a shifted axis exceeds a byte or the sum of squares overflows. The gate restores CX, SI, DI, and ES. The body calls `_distance_sqrt`, which calls `FUN_1000_2470`.
- `FUN_1000_23c4` is `_distance_or_far` in `distance.c`. Different level bytes return `0xFFFE` with carry set. The same level returns `_toroidal_distance`. The gate restores CX, SI, DI, and ES.
- `FUN_1000_218b` is `_slew_impulse` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship. Warp 0 pulls an impulse byte of `0xB0` or more down by `0x10` before `_step_impulse`.
- `FUN_1000_226c` is `_drain_invisibility` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship. Even frames count `ship_invisibility` down while flag bit `0x10` is set and no shot is in flight. Handicap 4 or more skips a frame whose low two bits are clear.
- `FUN_1000_4459` is `_spawn_ship` in `ship.c`. DI is the ship and CL is the slot. The gate restores both and sets carry when the base refuses. The body reads `game.bases[current_side & 3]` and calls `_read_handicap`.
- `FUN_1000_210a` is `_apply_energy_charge` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the ship. The body calls `_read_handicap` and `_fill_mine_slot`.
- `FUN_1000_1f1c` is `_update_side_ships` in `ship.c`. `cdecl_gate` passes DI and leaves that register as the first ship. The tail reads `side_end`, `side_89d8`, `side_89dc`, and `side_score` by `current_side`. Bases, the wiped ships, and the id records use `current_side & 3`.
- `FUN_1000_22a2` is `_walk_planets` in `planet.c`. `cdecl_gate` has no argument. The level starts at 0 and always runs once. `byte_a280` arms a scatter for nibbles 1 through `0x0A`. `_step_orbit` and `_relocate_planet` stay in `trek.asm` and call `FUN_1000_43b1` and `FUN_1000_2310`.
- `FUN_1000_1ee6` is `_update_all_ships` in `ship.c`. `cdecl_gate` has no argument. It calls `_walk_planets`, `_age_debris`, and `_tick_mine_lifetimes`, then `_update_side_ships` for sides 0 through 3.
- `FUN_1000_202f` is `_age_debris` in `ship.c`. `cdecl_gate` has no argument. A frame whose low 3 bits are 4 counts each nonzero wreck lifetime down. Hitting 0 calls `_checksum_stub`, which calls `FUN_1000_ac37` and restores SI.
- `FUN_1000_2343` is `_tick_mine_lifetimes` in `ship.c`. `cdecl_gate` has no argument. A lifetime of 1 clears and increments `base_mines`. A lifetime of 2 decrements on every call. A higher lifetime decrements when the low 3 bits of `frame_count` are clear.
- `FUN_1000_382a` is `_step_position` in `ship.c`. `cdecl_gate` passes DI, then AX, and leaves DI. AL is the heading and AH is the speed. `_turn_pair` reads `turn_pairs` in `_TEXT`. `_dispatch_seek` and `_move_ships_and_shots` call the C function. The asm label remains.
- `FUN_1000_37ac` is `_move_ships_and_shots` in `ship.c`. `cdecl_gate` has no argument. It walks `extra_records[8]` at `0x8A8C` and then `ships[16]`. Flag bit 7 steps the ship. Impulse `0x0B` or more, a nonzero warp byte, and energy of at least `0x07D0` decrement warp, charge `0x64`, and add 9 to that step. A shot below 4 stores `shot << 2` in the high byte of `ship_shot_heading`. The shot then counts down, and `0x80` or `0xC0` becomes 0. `instructions_entry` pushes CX around the call. `play_game` stays.
- `FUN_1000_2b74` is `_clear_frame_scratch` in `ship.c`. `cdecl_gate` has no argument. The sixteen ships lose `ship_byte_16`, `ship_byte_28`, the formation word, and `ship_byte_34`. Flag bit 7 clears flag bits 0 and 1. Each `base_hud` loses its low 3 bits. The eight records at `0x8A8C` stay. `play_game` is the only caller.
- `FUN_1000_16fe` is `_update_pause` in `side.c`. `cdecl_gate` has no argument. A zero mask clears `pause_delay`. Bit 7 clear ORs `0x8F` when the delay is 0 and otherwise decrements it. Bit 7 set clears a side bit when `side_end` is nonzero or the first id letter is `m`. A zero low nibble stores the mask as 0. `play_game` is the only caller.
- `FUN_1000_1759` is `_drain_key_ring` in `ship.c`. `cdecl_gate` has no argument. Up to four nonzero keys move from the ring at `0x00E5` into `key_packet`. The read pointer wraps from `0x00ED` to `0x00E5`. An empty ring or a zero key fills the remaining bytes with `0`, or with `0x86` when `clock_enable` is 0. A zero key is consumed first. `play_game` is the only caller.
- `FUN_1000_1a4d` is `_scroll_message_queue` in `ship.c`. Lines 1, 2, and 3 move onto lines 0, 1, and 2, and line 3 is cleared. The gate saves CX and ES. Borland keeps DI. `_edit_message_line` and `_tick_message_countdown` call the C function.
- `FUN_1000_197b` is `_tick_message_countdown` in `ship.c`. `cdecl_gate` has no argument. A countdown of 0 returns. Any other value decrements. Reaching 0 scrolls the queue, and a nonzero first byte stores `0x14` back. `play_game` is the only caller.
- `FUN_1000_1970` is `_to_upper` in `ship.c`. A byte from `'a'` through `'z'` is masked with `0x5F`. The gate saves BX and passes AX. `_lookup_key` calls the C function. The gate stays.
- `FUN_1000_1b78` is `_set_base_view` in `side.c`. `cdecl_gate` has no argument. It ORs `0x10` into the current side's flag byte through `_side_flag_ptr`. `_dispatch_ship_keys` calls the C function. `FUN_1000_15d2` calls the label, and key `0xC3` jumps here.
- `FUN_1000_1998` is `_edit_message_line` in `ship.c`. DI is the edit line. The gate passes DI and leaves it. Carry is the return, and AL is reloaded from `message_char`. A second byte of `:` keeps a line for `local_side`. Any other line is kept when `current_side` differs from `local_side`. `_lookup_key` calls the C function. The gate stays.
- `FUN_1000_1884` is `_lookup_key` in `ship.c`. `current_side` selects the edit line in `pad_89ec`. A nonzero first byte edits it. AX 0 returns. AH 1 scans `cmd_dispatch` with the uppercased key. AH 2 scans `cmd_dispatch_tail` with the raw key. The gate sets DI and jumps to a match. A zero table byte jumps to `FUN_1000_1a68`. The flight table falls through into the tail. `_call_lookup_key` is the caller.
- `FUN_1000_1837` is `_dispatch_ship_keys` in `ship.c`. `cdecl_gate` passes SI. Four sides keep the ship when the flag already has bit `0x10`. Otherwise the flag selects a ship, and a zero `ship_flags` calls `set_base_view`. The offset is stored at `selected_ship`. Up to four keys from each 5-byte group in `pad_a212` go through `_call_lookup_key`. A zero key ends the group. `current_side` is 4 on return. `play_game` reads nothing back.
- `FUN_1000_17c1` is `_poll_key` in `ship.c`. `cdecl_gate` has no argument. `_fill_key_ring` returns when the byte is 0. Insert and Delete, and a zero ASCII byte, return the scancode with bit 7 set. Key `0x86` and Ctrl-D are swallowed. Ctrl-S toggles the speaker. The second Ctrl-C returns `0x85`. Ctrl-F toggles the font. Ctrl-P toggles the palette and calls `set_palette`. `_platform_key` in `platform.c` is the key source and calls `_bios_key`. Another platform replaces that file.
- `FUN_1000_178f` is `_fill_key_ring` in `ship.c`. `cdecl_gate` has no argument. It polls until `poll_key` returns 0. Each key is stored at `key_write`. The pointer increments, and `0x00ED` wraps to `0x00E5`. When the incremented pointer equals `key_read`, the key is dropped and `sound_beep` is set to 2. `play_game` and `FUN_1000_5d22` read nothing back.
- `FUN_1000_16e9` is `_end_two_player_sides` in `ship.c`. `cdecl_gate` has no argument. `player_count` must be 2, and `side_end[0]` or `side_end[1]` must be nonzero. Then `side_end[2]` and `side_end[3]` become 3. The first two bytes stay as they were. `FUN_1000_15d2` reads nothing back.
- `FUN_1000_1696` is `_add_energy_score` in `ship.c`. `cdecl_gate` has no argument. Each side adds `round(ship_energy / 100)` for ships whose flag bit 7 is set, plus `round(base_energy / 10)`. A remainder of 50 or 5 rounds up. The word is added to `side_score` and wraps. The eight records ahead of the ships stay. `FUN_1000_15d2` reads nothing back.
- `FUN_1000_2ed4` is `_add_score_div100` in `ship.c`. `BL` is the side and `AX` is the amount. A side of 4 or more returns. `BH` is ignored. The amount is divided by 100, and a remainder of 50 rounds up. The word is added to `side_score` and wraps. The gate saves `CX` and `DX`. `FUN_1000_2ba7` loops on `CX` after `FUN_1000_2be8`. Callers read nothing else back.
- `FUN_1000_2be8` is `_hit_base` in `ship.c`. `SI` is the base and `DI` is the ship. `AX` is the distance. A distance above `0xA0` returns. Otherwise `base_hud` bit 7 is set, and a shot below 4 returns. A base whose side equals `local_side` stores `0x00EE` in `sound_list`. The ship's own side scores `0x1388`. The shot becomes 3. Base energy loses `0x1F4`, and a difference with the high bit set is stored as 0. The gate saves `CX`. `SI` and `DI` stay. `FUN_1000_2ba7` reads nothing else back.
- `FUN_1000_2c6d` is `_close_on_base` in `ship.c`. `SI` is the base and `DI` is the ship. `AX` is the distance. A distance of `0x7D0` or more returns. A flag byte of `0x0C` or less drains the base when the distance is at most `0x3E8` and the flags are at least 2. The drain is `(flags - 2)` shifted left 3, then right once at `0x12C` and again at `0x1F4`. A larger flag byte sets `ship_byte_16` bit 0 and `base_hud` bits by distance. Below `0xFA` the charge goes through `_add_scaled_charge`. A charge below `0x96` is that amount. Otherwise the cooldown becomes `0x10`, the side scores `0x3E8`, the base loses `0x64`, and the charge is `0x1F4`. A difference with the high bit set is stored as 0. `SI` and `DI` stay. `FUN_1000_2c1e` has `CX` on the stack and reads nothing else back.
- `FUN_1000_2d70` is `_transfer_base_stock` in `ship.c`. `SI` is the base and `DI` is the ship. The low 3 bits of `frame_count` nonzero only OR bit 2 into `byte_a29c`. Otherwise the byte is cleared. Ship energy at or below `0x2710` with base energy above `0x64` takes `0x32` from the base and adds `0x1F4` to the ship. Otherwise bit 0 is set. In that case ship energy at or above `0x3A98` and base energy in `[0x19, 0x4E20)` moves `0x64` onto the base, takes `0x3E8` from the ship, and increments a base torpedo stock of `0x63` or less. A ship with fewer than 10 torpedoes takes one from a nonzero base stock, or bit 1 is set. Frame bit 3 skips the mines. Otherwise a ship with fewer than 5 mines takes one, or bit 2 is set. The compare of the byte with 7 falls through. `SI` and `DI` stay. `FUN_1000_2cfa` sets the carry and reads nothing else back.
- `FUN_1000_2cfa` is `_reach_base` in `ship.c`. `SI` is the base and `DI` is the ship. `AX` is the distance. Flag bit 7 clear returns. A `base_alive` other than 4 stores `ship_pending_charge` `0xC350` when the distance is at most `0xFA`. Alive 4 returns above `0xA0`, and above `0x5F` when `ship_formation` is nonzero. Otherwise flag bit 2 is set. A seek nibble of 4 becomes seek `0x80` and counts as nibble 0. While flag bit 6 is clear, a distance below `0x3C` stores impulse `0x11` when that byte is 0. A distance of `0x3C` or more sets bit 6, and nibble 0 clears the impulse, stores seek 7, and copies `ship_own_side` into `ship_fire_control`. The dock path clears `ship_damage`, clears `base_hud` bit 7, and calls `_transfer_base_stock`. `SI` and `DI` stay. `FUN_1000_2c1e` has `CX` on the stack and reads nothing else back.
- `FUN_1000_2c1e` is `_approach_bases` in `ship.c`. `DI` walks the 16 ships. A flag byte of 0 skips the ship. Any other flag byte clears bit 2, then the four bases are walked. A base whose alive byte is 0 is skipped. A different team measures at shift 4 and calls `_close_on_base`. The same team measures at shift 0 and calls `_reach_base`. Bit 6 is then cleared unless bits 7 and 2 are both set. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_2f24` is `_cancel_close_shots` in `ship.c`. `SI` is one ship and `DI` is the other. Both shot bytes must be in `3..0x7F`. The shot position at `ship_shot` is measured at shift 1. A distance above `0x5A` leaves both shots. Otherwise a shot of 4 or more is stored as 3. A shot of 3 stays 3. The gate saves `CX`. `FUN_1000_2ef3` loops on it. `SI` and `DI` stay. The caller reads nothing else back.
- `FUN_1000_2ef3` is `_cancel_shots_between_sides` in `ship.c`. Side 0 is paired with sides 1 through 3, side 1 with sides 2 and 3, and side 2 with side 3. Each pair calls `_cancel_close_shots`. A zero flag is still compared. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_2e3d` is `_resolve_shot_hit` in `ship.c`. `SI` is the shooter and `DI` is the target. Flag bits `0x44` and the same team return before the distance. The shot is measured at shift 2. Bit 7 sets `ship_byte_16` bit 5 within `0x258`, and inside `0x1C2` charges 5 times the gap from `0x1EA`. Bit 6 makes that 7 times the gap plus `0x19`. A nibble below 4 charges nothing. Any other shot sets bit 1 when the teams differ and the distance is within `0x258`. Inside `0x8C` the charge is the shot times 8 times the gap from `0xC8`, plus `0x96`. A shot of 4 or more with flag bits `0x44` returns. Otherwise that shot becomes 3 and the factor is `0x41`. The multiply keeps the old shot and the low 16 bits. `_add_scaled_charge` charges the target. The amount it returns scores the shooter's own side. `FUN_1000_2e02` has `CX` on the stack. `SI` and `DI` stay. The caller reads nothing else back.
- `FUN_1000_2e02` is `_walk_shots` in `ship.c`. `SI` walks the 16 ships. A shot byte of 0 skips that ship. Otherwise `DI` walks the same 16. Flag bit 7 clear skips a target, and so does the shooter itself. A nonzero `ship_byte_34` and the same team also skip. Every other target is passed to `_resolve_shot_hit`. A shot that changes is what the later targets see. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_30a4` is `_scale_hit_charge` in `ship.c`. `SI` is the source ship and `DI` receives the charge. `AX` is the amount. A flag byte above `0x0C` returns. Otherwise that byte selects one of the 13 range words. A zero word returns. The charge is the square root of the low half of `AX` times `0x32`, times that word, divided by `AX`. `_add_scaled_charge` may shrink it, and the amount it returns scores the source side. `FUN_1000_3066` reads `AX` back. `DX` stays. `SI` and `DI` stay.
- `FUN_1000_3066` is `_bump_close_ships` in `ship.c`. `SI` and `DI` are the two ships. `AX` is the distance. Two is added, and a sum above `0x9C4` returns. Each ship then scale-charges the other with that sum. A sum above `0x78` returns. Otherwise both weapon bytes add 2, and each ship is charged its own energy shifted right 3. `FUN_1000_2f9d` reads the original distance back. `SI` and `DI` stay.
- `FUN_1000_2f9d` is `_meet_ships` in `ship.c`. `SI` and `DI` are the two ships. A zero flag on `SI` returns. Otherwise the ships are measured at shift 3. A distance above `0x7D0` returns. The same team returns above `0x12C`, unless both team bytes are `0x20` and `DI` flag bits `0x44` are clear. Both weapon bytes are stored as 2. `DI`'s impulse nibble above 6 is decremented twice. Different teams call `_bump_close_ships`. `DI` is marked, then `SI`. The limit is `0x7D0`, or `0x3E8` when that ship's energy is at most `0x9C40`, the other shot's high nibble is 0, and the other flag has bit `0x10`. Inside the limit, byte `0x16` gains bit 6. A living flag stores a greater byte whose low bits are 1, 2, or 3 by half and quarter of the limit. `cdecl_gate` passes `SI` and `DI`. `FUN_1000_2f65` has `CX` on the stack. `SI` and `DI` stay.
- `FUN_1000_2f65` is `_meet_ships_between_sides` in `ship.c`. `SI` starts at the ships and `DI` starts one side later. The outer count is 12, then 8, then 4. Side 0 meets ships 4 through 15, side 1 meets ships 8 through 15, and side 2 meets ships 12 through 15. A later flag byte of 0 skips that ship. Each live later ship meets the four earlier ships through `_meet_ships`. An earlier flag of 0 still makes that call. Ships on one side are not paired. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_3f57` is `_planet_team_flag` in `ship.c`. `SI` is the ship and `DI` is the planet. A nonzero `planet_lifetime` returns 1. Owner `0xFF` returns 0. Otherwise 0 means `ship_team` equals `planet_byte_0a`. Callers test ZF with `JNZ`. The gate saves `BX`. `FUN_1000_3247` indexes with it. `_dispatch_seek` calls the C function. `SI` and `DI` stay.
- `FUN_1000_32e5` is `_mark_planet_contact` in `ship.c`. `SI` is the planet and `DI` is the ship. `AX` is the distance. A distance above `0xFA0` returns. A zero `team_tag` AND `planet_type` ORs `0x10` into `ship_byte_28` and returns. A distance above `0xBB8` returns. Otherwise the low nibble selects the contact flag and that byte is ORed in. The gate passes `AX`, `DI`, and `SI`. `CX` is on the stack. `SI` and `DI` stay. The sixteen `contact_flags` bytes and `contact_handlers` stay in `_TEXT`.
- `FUN_1000_31d1` is `_decay_impulse` in `ship.c`. `DI` is the ship. A seek whose low 5 bits are nonzero returns. Byte `0x16` bit 2 clear returns. `ship_byte_2a` at or below 2 returns. An impulse low nibble at or below 6 returns. Otherwise the impulse byte decrements. `cdecl_gate` passes `DI`. `CX` is on the stack. `SI` stays. `FUN_1000_3109` reads nothing else back.
- `FUN_1000_3109` is `_sweep_mines` in `ship.c`. `DI` is the ship. `team_tag` starts at 0 and ends at 4. Eighty mine slots are walked. An empty slot, a dead ship, or a distance of at least `0x258` decays. A same-team mine inside `0x64` can be picked up. A different team sets byte `0x16` bit 2 and, inside `0x104`, charges from the impulse nibble. The score uses the amount `_add_scaled_charge` returns. `cdecl_gate` passes `DI`. `CX` is on the stack. `DI` stays. `FUN_1000_30ec` reads nothing else back.
- `FUN_1000_30ec` is `_sweep_ship_mines` in `ship.c`. `DI` walks the 16 ships. Flag bit 7 calls `_sweep_mines`. A clear bit skips that ship. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_2ba7` is `_walk_base_shots` in `ship.c`. `SI` walks the four bases. `DI` walks the 16 ships. Flag bit 7, a different team, a nonzero shot, and a live base call `_hit_base`. The shot at `ship_shot` is measured against the base at shift 1. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_37a1` is `_cap_weapons_cooldown` in `ship.c`. `DI` is the ship. A weapons cooldown above `0x0C` is stored as `0x0C`. The gate saves `BX` because `FUN_1000_36b5` passes it to the next ship. `SI` and `DI` stay. `CX` is on the stack.
- `FUN_1000_4217` is `_reject_near_base` in `planet.c`. `SI` is the position. `BP` is the base radius and `DX` is the multi-plane limit. Mode bit 2 measures DS:0100 at shift 5 and rejects a distance at or above `DX`. A radius of `0x157C` then becomes `0x1F4` for the base tests. The four bases are measured at shift 4. `SI` itself and an energy word of 0 are skipped. A distance below the radius rejects. `AX` is the last measured distance. The gate leaves the caller's `BP` alone. `CX` stays. `SI` stays.
- `FUN_1000_4312` is `_fill_extra_record` in `planet.c`. `SI` is one extra record. The first random's low 3 bits of 0 store flag `0x82`. Any other value draws again and stores `0x80` or `0x81`. X and Y are redrawn while `_reject_near_base` carries, with radius `0x32` and limit `0x1388`. Heading is the next low byte. Impulse is the next low 3 bits plus 5, and another 5 when the flag is `0x82`. Energy is the next low byte plus `0x64`. Mode bit 2 stores a plane below `galaxy_levels`. The gate saves `CX`. `SI` stays.
- `FUN_1000_2b36` is `_short_delta` in `ship.c`. `BX` is a coordinate difference. Bit 15 clear and `BX` below `0x2000` returns `BX`. A larger word subtracts `0x4000`. Bit 15 set negates, and a magnitude below `0x2000` negates again. Otherwise `0x4000` is subtracted before the second negate. `0x8000` returns `0xC000`. `cdecl_gate` passes `BX` and moves AX back into BX. Both callers in `FUN_1000_2a26` store `BX`.
- `FUN_1000_2b52` is `_abs_word` in `ship.c`. `BX` is a word. Bit 15 clear returns `BX`. Bit 15 set negates. `0x8000` stays `0x8000`. The gate saves `DX` and `AX`. The second caller in `FUN_1000_2a26` still has `10 * abs(Y)` in `DX:AX`. Both callers store `BX`.
- `FUN_1000_241a` is the existing `_distance_or_far` in `distance.c`. `SI` and `DI` are position records and `CL` is the shift. Different level bytes return `0xFFFE`. A shifted axis above `0xFF`, or a sum of squares that wraps, returns `0xFFFF`. Otherwise the square root shifts back by `CL`. The gate restores `CX` and `BX`. `CH` is the heading and `CL` is the shift `FUN_1000_2a26` increments.
- `FUN_1000_2a26` is `_range_heading` in `ship.c`. `SI` and `DI` are position records. Different level bytes return `0xFFFF` and leave `CX`, `BX`, and the four scratch words. The same plane stores the short deltas at DS:A283 and DS:A285 and the absolute values at DS:A287 and DS:A289. `CH` is the heading nibble from `(10 * abs Y) / abs X` and the short-delta signs. Abs X of 0, a quotient of at least `0x32`, or a product past 16 bits with abs X below 10, uses only the Y sign. `CL` is the shift that lets `_distance_or_far` return a distance other than `0xFFFF`. The gate passes `SI`, `DI`, and a slot for `CX`. A returned `AX` of `0xFFFF` keeps the caller's `BX`. Any other `AX` loads `BX` from DS:A287.
- `FUN_1000_3fb3` is `_seek_in_range` in `ship.c`. `SI` is the extra record and `DI` is the ship. `BX` is the distance limit. A distance above `BX` returns that distance and leaves `BX`. Equal and below store the distance in `ship_seek_distance`, set `BX` to that distance, and replace the high nibble of `ship_heading`. `CH` is shifted left four times as a byte. A different plane returns `0xFFFF` and leaves the scratch words. The caller's `CH` is used only when that `0xFFFF` is stored. The gate passes `SI`, `DI`, `BX`, and `CX`. `FUN_1000_36b5` keeps the returned `BX` as the next ship's limit.
- `FUN_1000_36b5` is `_tend_extra_records` in `ship.c`. The count byte selects how many records at `0x8A8C` run. A count of 0 wraps through 65536 passes. Each pass decrements energy and calls `_fill_extra_record` when that word hits 0. Kind 2 engages a live ship at energy `0xBB8` or below, or at damage 9 or more. Other kinds engage on a shot high nibble, or when flag bit 4 is clear. Bits `0x44` and a dead ship skip. One limit starts at `0x3E80` and only shrinks. A distance above `0x15E` skips the effect. Kind 0 sets byte `0x16` bit 4. Shot bit 7 below energy `0x15` stores 1 and returns. At `0x64` or below it charges `energy / 0x3C` through `_add_scaled_charge`. Kind 1 sets bit 3 and, at `0x55` or below, adds 2 to the weapons byte. Kinds 2 and 3 at `0x64` or below repair the ship and store energy 1. Energy above 4 then drops by 3. `_slew_heading` runs after all sixteen ships. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.
- `FUN_1000_3e2a` is `_discount_seek_distance` in `ship.c`. `SI` is the ship and `AX` is the distance. Six unsigned thresholds, descending. Energy above a threshold returns `AX`. Otherwise `AX` below `0x12C` returns, and `AX` at or above `0x12C` loses `0x12C`. Energy above `0x61A8` subtracts nothing. Energy at or below `0x0FA0` can subtract six times. The gate saves `CX` and `BX`. `CH` is the heading nibble `FUN_1000_3fc1` ORs into the heading. `BX` is the seek limit the next base pushes. `SI` and `DI` stay.
- `FUN_1000_3e85` is `_steer_shot` in `ship.c`. `SI` is the ship. The low byte of the shot heading is saved at `pad_a281`. The best distance starts at `0x0BB8`. A live base of another team is measured when fire control matches `ship_own_side` or `base_side`. A living ship of another team is measured the same way, and flag bit `0x10` skips it on an odd frame. A closer or equal distance stores `CH`. Shot bits `0x44` quarter the best distance. Above `0x190` the low nibble steps toward the saved byte. At `0x190` or below that byte is stored. The high byte stays. `cdecl_gate` passes `SI`. No remaining asm caller. `_steer_side_ships` calls `_steer_shot`.
- `FUN_1000_3fc1` is `_store_desired_heading` in `ship.c`. `SI` is the ship. `CH` is the heading byte. Four byte shifts move its low nibble to the high nibble. That value replaces the high nibble of `ship_heading`. The low nibble stays. The gate passes `SI` and `CX` and restores `BX` and `CX`. `SI` and `DI` stay. `AX`, `DX`, `ES`, and the flags are dead. `_dispatch_seek` and `_paced_seek` call the C function. The asm label remains.
- `FUN_1000_3f6a` is `_paced_seek` in `ship.c`. `SI` is the ship and `DI` is the other record. `BX` is the distance limit. A distance at or above `BX` returns that limit and leaves the ship. A closer distance is stored in `ship_seek_distance` and becomes `BX`. At `0xC8` and below, warp is cleared and the impulse low nibble steps down from 5. An equal bound steps too. The heading is stored when the distance is above 10. A different plane returns `0xFFFF` and leaves the scratch words. The gate passes `SI`, `DI`, and `BX` and moves AX back into BX. `_dispatch_seek` calls the C function and keeps the returned limit for the next planet. `SI` and `DI` stay. The asm label remains.
- `FUN_1000_3991` is `_steer_side_ships` in `ship.c`. AL is stored in `current_side`. AH is the team tag. Slots 0 through 3 of that side are visited. A shot from 4 through `0x7F` calls `_steer_shot`. Seek low 5 bits other than 0 call `_dispatch_seek` with that tag and the BX and CX this call was entered with. The same pair reaches every slot. `_steer_every_side` calls this four times. No remaining asm caller. The gate still passes CX, BX, and AX and restores BX and CX. `cdecl_gate` takes two arguments.
- `FUN_1000_3974` is `_steer_every_side` in `ship.c`. BX and CX reach every side. Sides 0 through 3 use AH `0x80`, `0x40`, `0x20`, and `0x10`. `cdecl_gate` passes BX and CX. The pops land in CX, so CX comes back and BX is left as the C call left it. `play_game` reads nothing back.
- `FUN_1000_5450` is `_clear_offscreen` in `platform.c`. It zeros `game.offscreen`, 216 scanlines from DS:39C1 through DS:80A0. The gate saves BX and ES. `draw_hud` calls it when `demo_flag` is not 1. `exec_script` command `0B` calls it and then stores the cursor `3F05`. Both callers read nothing back.
- `FUN_1000_5464` is `_paint_frame` in `platform.c`. The low 2 bits of AX select the color. Edges cover the 200 visible scanlines, then 50-byte bars are written on the first two and last two lines. `cdecl_gate` passes AX. The second `draw_hud` call still reads SI. `fill_colors` stays in `_TEXT`.
- `blit_screen` is `_blit_screen` in `platform.c`. Even visible lines go to `B800:0000` and odd lines go to `B800:2000`. Each line copies 80 bytes and skips the 4-byte left margin. The gate saves BX and ES. `draw_hud` and `exec_script` command 0 call it.
- `FUN_1000_54ed` is `_paint_bitmap` in `platform.c`. `BX` is the origin, `CX` is the pixel X, and the low byte of `DX` is the scanline. The bitmap's first word is the width and the height. Each later pair is a mask and a pixel byte. The clip word is DS:0005. The gate saves `CX`, `DX`, and `ES`. `FUN_1000_54e5` stores `BX = 3F37h` and jumps to it. `FUN_1000_54ea` stores `BX = 39C1h` and falls into it.
- `FUN_1000_5669` is `_move_cursor` in `platform.c`. `CX` is the byte column and the low byte of `DX` is the scanline. `text_cursor` at DS:A293 becomes `0x3F01 + CX + DL * 0x54`. The gate saves `BX` and `ES`. `exec_script` command `05` adds 4 to the column before the call.
- `FUN_1000_5678` is `_draw_speaker_mark` in `platform.c`. The low two bits of `speaker` clear, and the mark stays unpainted. Otherwise the sprite at DS:0133 is painted at origin `0x3F37`, pixel X `0x21`, scanline 0. `cdecl_gate` has no argument. `draw_hud` reads nothing back.

## Leave these call shapes in asm

These are not ordinary near calls. Porting the body first would rewrite every caller. C code can keep calling the asm symbol.

- `pick_ptr` pops the return address, reads one of four CS words after the `CALL`, and returns past those 8 bytes.
- `print_inline`, `print_encoded`, and `print_cstr` read the bytes after the `CALL` and return past them.
- `FUN_1000_1e92` (`command_gate`) is level 1, not a leaf. On refusal it pops the return address. It has to stay the direct call in a command walker.

## Graph

The caller sits above the procedure it waits on. Port the bottom row first. `pick_ptr` is on this graph and stays in asm, so a caller that uses it can still be ported.

```mermaid
flowchart TB
  pending["239b add_pending_charge"]
  heading["221e slew_heading"]
  debris["2002 spawn_debris"]
  hurt["20e3 damage and flags"]
  mine["1d64 mine slot"]
  store["1a97 store_if_local"]
  flag["1ec1 side_flag_ptr"]
  sqrt["2470 distance_sqrt"]
  parr["3228 planet array"]
  orbit["43b1 step_orbit"]
  rng["437a rng_seed"]
  pick["pick_ptr stays in asm"]
  charge["2055 charge_impulse"]
  nibble["21af impulse nibble"]
  hand["23b3 read_handicap"]
  dist["23cc toroidal_distance"]
  gate["1e92 command_gate stays direct"]
  slew["218b slew_impulse"]
  invis["226c drain_invisibility"]
  energy["210a apply_energy_charge"]
  spawn["4459 spawn_ship"]
  side["1f1c update_side_ships"]
  planets["22a2 planet tick"]
  allships["1ee6 update_all_ships"]
  charge --> pending
  nibble --> pending
  slew --> nibble
  slew --> heading
  invis --> hand
  hand --> pick
  energy --> mine
  energy --> hand
  spawn --> hand
  dist --> sqrt
  gate --> store
  gate --> flag
  side --> charge
  side --> slew
  side --> invis
  side --> energy
  side --> spawn
  side --> debris
  side --> hurt
  side --> pick
  planets --> parr
  planets --> orbit
  planets --> rng
  allships --> side
  allships --> planets
```

`FUN_1000_23c4` calls `_distance_or_far`. `FUN_1000_3225` falls into `FUN_1000_3228`: `3225` only loads the level byte, and `3228` returns the planet array.

`play_game` (`FUN_1000_1473`) and `start` are level 8. They become ready last.

## First ports

These are ordinary level-0 functions on the graph above, smallest useful ones first. Each one is a near call. The asm caller keeps `PUSH` / `CALL _name` / pop into a spare register when the register must survive, the same shape as `gate_1000_1cc3`.

| Order | Procedure | Why this one is next |
| --- | --- | --- |
| 1 | `FUN_1000_1ec1` side_flag_ptr | Done. The body is `_side_flag_ptr`. `command_gate` still calls this label. |
| 2 | `FUN_1000_1a97` store_if_local | Done. The body is `_store_if_local`. `command_gate` still calls this label to beep. |
| 3 | `FUN_1000_239b` add_pending_charge | Done. The body is `_add_pending_charge`. The wrapper restores AX and BX. `FUN_1000_237b` still falls into this label. |
| 4 | `FUN_1000_2a0c` ship_ptr_from_al | Done. The body is `_ship_ptr_from_al`. The wrapper copies the pointer to SI, tests ship_flags bit 7, and restores CX. |
| 5 | `FUN_1000_3228` planet_array_for_level | Done. The body is `_planet_array_for_level`. The wrapper copies the pointer to DI, restores AX, and loads the count into CX. `FUN_1000_3225` still falls into this label. |
| 6 | `FUN_1000_20e3` enforce_damage | Done. The body is `_enforce_damage`. `cdecl_gate` passes DI and leaves that register as the ship. |
| 7 | `FUN_1000_2002` spawn_debris | Done. The body is `_spawn_debris`. `cdecl_gate` passes DI and leaves that register as the ship. |
| 8 | `FUN_1000_221e` slew_heading | Done. The body is `_slew_heading`. `cdecl_gate` passes DI and leaves that register as the ship. |
| 9 | `FUN_1000_437a` next_random | Done. The body is `_next_random`. AX comes back as the new rng_seed. The wrapper restores BX, CX, DX, and ES. |
| 10 | `FUN_1000_2470` distance_sqrt | Done. The index is `_distance_sqrt_index`. The gate leaves the root in AX and the XLAT base in BX, and restores CX, DX, and ES. |
| 11 | `FUN_1000_1d64` fill_mine_slot | Done. The body is `_fill_mine_slot`. `cdecl_gate` passes SI and DI and leaves both registers. A full array leaves ship_mines unchanged. |

After those, `FUN_1000_23cc` is `_toroidal_distance`, `FUN_1000_23c4` is `_distance_or_far`, `FUN_1000_218b` is `_slew_impulse`, `FUN_1000_226c` is `_drain_invisibility`, `FUN_1000_4459` is `_spawn_ship`, `FUN_1000_210a` is `_apply_energy_charge`, `FUN_1000_1f1c` is `_update_side_ships`, `FUN_1000_22a2` is `_walk_planets`, `FUN_1000_1ee6` is `_update_all_ships`, `FUN_1000_202f` is `_age_debris`, and `FUN_1000_2343` is `_tick_mine_lifetimes`. `FUN_1000_2055` is `_charge_impulse_and_heal`. `FUN_1000_21af` is `_step_impulse`. `FUN_1000_23b3` is `_read_handicap`. That layer is in C through `FUN_1000_2343`. `FUN_1000_382a` is `_step_position`. `FUN_1000_37ac` is `_move_ships_and_shots`. `FUN_1000_2b74` is `_clear_frame_scratch`. `FUN_1000_16fe` is `_update_pause`. `FUN_1000_1759` is `_drain_key_ring`. `FUN_1000_1a4d` is `_scroll_message_queue`. `FUN_1000_197b` is `_tick_message_countdown`. `FUN_1000_1970` is `_to_upper`. `FUN_1000_1b78` is `_set_base_view`. `FUN_1000_1998` is `_edit_message_line`. `FUN_1000_1884` is `_lookup_key`. `FUN_1000_1837` is `_dispatch_ship_keys`. `FUN_1000_17c1` is `_poll_key`. `FUN_1000_178f` is `_fill_key_ring`. `FUN_1000_16e9` is `_end_two_player_sides`. `FUN_1000_1696` is `_add_energy_score`. `FUN_1000_2ed4` is `_add_score_div100`. `FUN_1000_2be8` is `_hit_base`. `FUN_1000_2c6d` is `_close_on_base`. `FUN_1000_2d70` is `_transfer_base_stock`. `FUN_1000_2cfa` is `_reach_base`. `FUN_1000_2c1e` is `_approach_bases`. `FUN_1000_2f24` is `_cancel_close_shots`. `FUN_1000_2ef3` is `_cancel_shots_between_sides`. `FUN_1000_2e3d` is `_resolve_shot_hit`. `FUN_1000_2e02` is `_walk_shots`. `FUN_1000_30a4` is `_scale_hit_charge`. `FUN_1000_3066` is `_bump_close_ships`. `FUN_1000_2f9d` is `_meet_ships`. `FUN_1000_2f65` is `_meet_ships_between_sides`. `FUN_1000_3f57` is `_planet_team_flag`. `FUN_1000_32e5` is `_mark_planet_contact`. `FUN_1000_31d1` is `_decay_impulse`. `FUN_1000_3109` is `_sweep_mines`. `FUN_1000_30ec` is `_sweep_ship_mines`. `FUN_1000_2ba7` is `_walk_base_shots`. `FUN_1000_37a1` is `_cap_weapons_cooldown`. `FUN_1000_4217` is `_reject_near_base`. `FUN_1000_4312` is `_fill_extra_record`. `FUN_1000_2b36` is `_short_delta`. `FUN_1000_2b52` is `_abs_word`. `FUN_1000_241a` is `_distance_or_far`. `FUN_1000_2a26` is `_range_heading`. `FUN_1000_3fb3` is `_seek_in_range`. `FUN_1000_36b5` is `_tend_extra_records`. `FUN_1000_3e2a` is `_discount_seek_distance`. `FUN_1000_3e85` is `_steer_shot`. `FUN_1000_3fc1` is `_store_desired_heading`. `FUN_1000_3f6a` is `_paced_seek`. `FUN_1000_39bf` is `_dispatch_seek`. `FUN_1000_3991` is `_steer_side_ships`. `FUN_1000_3974` is `_steer_every_side`. `FUN_1000_5450` is `_clear_offscreen` in `platform.c`. `FUN_1000_5464` is `_paint_frame` in `platform.c`. `blit_screen` is `_blit_screen` in `platform.c`. `FUN_1000_54ed` is `_paint_bitmap` in `platform.c`. `FUN_1000_5669` is `_move_cursor` in `platform.c`. `FUN_1000_5678` is `_draw_speaker_mark` in `platform.c`. `play_game` stays until the procedures it still calls are ported.

The asm labels with no remaining asm caller are gone: `FUN_1000_1970`, `FUN_1000_1998`, `FUN_1000_1a4d`, `FUN_1000_1f1c`, `FUN_1000_2002`, `FUN_1000_202f`, `FUN_1000_2055`, `FUN_1000_20e3`, `FUN_1000_210a`, `FUN_1000_218b`, `FUN_1000_21af`, `FUN_1000_221e`, `FUN_1000_226c`, `FUN_1000_23cc`, `FUN_1000_241a`, `FUN_1000_2b36`, `FUN_1000_2b52`, `FUN_1000_2be8`, `FUN_1000_2c6d`, `FUN_1000_2cfa`, `FUN_1000_2d70`, `FUN_1000_2e3d`, `FUN_1000_2ed4`, `FUN_1000_2f24`, `FUN_1000_2f9d`, `FUN_1000_3066`, `FUN_1000_30a4`, `FUN_1000_3109`, `FUN_1000_31d1`, `FUN_1000_37a1`, and `FUN_1000_3fb3`. The C functions stay. `FUN_1000_23c4` still calls `_distance_or_far`. `FUN_1000_30ec` still calls `_sweep_ship_mines`.

Key handlers with an empty call list (scan range, select ship, pause) are also level 0. They can move at any time. Porting one does not unblock another procedure, because the dispatcher reaches them through the key table.

## Fall-through entries

Port the target first. The upper entry then calls it. Both entries share one straight-line body today.

| Upper entry | Falls into |
| --- | --- |
| `FUN_1000_0bbe` | `FUN_1000_0bee` |
| `FUN_1000_0c52` | `thunk_FUN_1000_5577` |
| `LAB_1000_1b45` | `LAB_1000_1b47` |
| `FUN_1000_237b` | `FUN_1000_239b` |
| `FUN_1000_3225` | `FUN_1000_3228` |
| `FUN_1000_54ea` | `FUN_1000_54ed` |
| `FUN_1000_5577` | `FUN_1000_557b` |
| `FUN_1000_580c` | `exec_script` |
| `FUN_1000_6d27` | `FUN_1000_6d4c` |

## Levels

Level 0 calls no other procedure. Level N calls something in level N−1 and nothing higher. Counts: level 0 = 96, level 1 = 53, level 2 = 53, level 3 = 51, level 4 = 28, level 5 = 13, level 6 = 5, level 7 = 5, level 8 = 2. Rows in a level are grouped by record type, then by address. The first-ports table is the order to follow on the ship-update graph.

### Level 0

96 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 1a71 | `LAB_1000_1a71` message window | SI: SHIP *; DI: pointer (byte at +0) | 3 | key | — |
| 1a78 | `LAB_1000_1a78` scan short | SI: SHIP * | 2 | key | — |
| 1a7c | `LAB_1000_1a7c` scan medium | SI: SHIP * | 2 | key | — |
| 1a80 | `LAB_1000_1a80` scan long | SI: SHIP * | 2 | key | — |
| 1a84 | `LAB_1000_1a84` scan map | SI: SHIP * | 7 | key | — |
| 1aa7 | `LAB_1000_1aa7` pause this ship | SI: SHIP * | 16 | key | — |
| 1ad9 | `LAB_1000_1ad9` select ship 1 | SI: SHIP * | 2 | key | — |
| 1add | `LAB_1000_1add` select ship 2 | SI: SHIP * | 2 | key | — |
| 1ae1 | `LAB_1000_1ae1` select ship 3 | SI: SHIP * | 2 | key | — |
| 1d64 | `FUN_1000_1d64` | SI: MINE * (mine_lifetime, mine_x, mine_y, mine_level, mine_team, mine_side); DI: SHIP ... | 19 | 2 calls | — |
| 1e8c | `LAB_1000_1e8c` mark game over | SI: SHIP * | 2 | key | — |
| 2002 | `FUN_1000_2002` spawn_debris | DI: SHIP * (ship_x, ship_y, ship_team, ship_plane) | 17 | 1 calls | — |
| 20e3 | `FUN_1000_20e3` | DI: SHIP * (ship_damage, ship_flags, ship_seek, ship_weapons_cooldown, ship_byte_2a, sh... | 15 | 1 calls | — |
| 221e | `FUN_1000_221e` slew_heading | DI: SHIP * (ship_heading, ship_seek, ship_seek_distance) | 31 | 2 calls | — |
| 239b | `FUN_1000_239b` add_pending_charge | DI: SHIP * (ship_pending_charge, ship_damage); AX | 11 | 7 calls | — |
| 31d1 | `FUN_1000_31d1` | DI: SHIP * (ship_seek, ship_byte_16, ship_byte_2a, ship_impulse) | 12 | 1 calls | — |
| 32e5 | `FUN_1000_32e5` | SI: pointer (byte at +0); DI: SHIP * (ship_byte_28); AX | 13 | 1 calls | — |
| 37a1 | `FUN_1000_37a1` | DI: SHIP * (ship_weapons_cooldown) | 4 | 1 calls | — |
| 4b83 | `FUN_1000_4b83` | SI: SHIP * (ship_seek) | 4 | 2 calls | indirect |
| 4cc6 | `FUN_1000_4cc6` | DI: SHIP * (ship_own_side) | 15 | 1 calls | — |
| 6721 | `FUN_1000_6721` | SI: SHIP * (ship_byte_16, ship_byte_2a, ship_impulse) | 10 | 1 calls | — |
| 43b1 | `FUN_1000_43b1` step_orbit | DI: PLANET * (planet_orbit, planet_phase, planet_x, planet_y) | 37 | 2 calls | — |
| 4e30 | `FUN_1000_4e30` | SI; DI: PLANET * (planet_byte_09) | 23 | 1 calls | — |
| 382a | `FUN_1000_382a` step_position | DI: position record (x +1, y +3, level +5); AX | 36 | 2 calls | — |
| 42dd | `FUN_1000_42dd` | SI: position record (x +1, y +3, level +5); CX | 15 | 1 calls | — |
| 2d70 | `FUN_1000_2d70` | SI: SHIP * or BASE *; DI: SHIP * or BASE * | 44 | 1 calls | — |
| 3e2a | `FUN_1000_3e2a` | SI: SHIP * or BASE *; AX | 31 | 1 calls | — |
| 3f57 | `FUN_1000_3f57` | SI: SHIP * (ship_team); DI: SHIP * or BASE * or PLANET * | 7 | 2 calls | — |
| 3fc1 | `FUN_1000_3fc1` | SI: SHIP * or BASE * or PLANET *; CH | 7 | 3 calls | — |
| 67ed | `FUN_1000_67ed` | SI: SHIP * (ship_invisibility, ship_flags); DI: SHIP * or BASE * | 7 | 1 calls | — |
| 0efb | `FUN_1000_0efb` | BX: terminal cursor (column +0, row +1, limit +2, video word +3) | 36 | 1 calls | — |
| 0f40 | `FUN_1000_0f40` | BX: terminal cursor (column +0, row +1, limit +2, video word +3) | 15 | 2 calls | — |
| 0b07 | `FUN_1000_0b07` key_is_down | AL | 4 | 3 calls | — |
| 0b0e | `FUN_1000_0b0e` key_is_up | AL | 4 | 3 calls | — |
| 0b15 | `FUN_1000_0b15` toggle_player_count | none | 6 | 2 calls | — |
| 0b28 | `FUN_1000_0b28` cycle_computer_count | none | 11 | 1 calls | — |
| 0c7c | `FUN_1000_0c7c` reload_pic_mask | none | 3 | 1 calls | — |
| 11eb | `FUN_1000_11eb` | SI: DS bytes; DI: bytes (ES:DI); AL | 23 | 1 calls | — |
| 1696 | `FUN_1000_1696` | none | 39 | 1 calls | — |
| 16e9 | `FUN_1000_16e9` | none | 6 | 1 calls | — |
| 16fe | `FUN_1000_16fe` update_pause | none | 32 | 1 calls | — |
| 1759 | `FUN_1000_1759` drain_key_ring | DI: DS bytes | 22 | 1 calls | — |
| 1970 | `FUN_1000_1970` to_upper | AL | 6 | 1 calls | — |
| 1a4d | `FUN_1000_1a4d` | none | 15 | 2 calls | — |
| 1a97 | `FUN_1000_1a97` store_if_local | BX: pointer (+0 word); AX | 8 | 8 calls | — |
| 1ec1 | `FUN_1000_1ec1` side_flag_ptr | none | 3 | 5 calls | — |
| 1ece | `pick_ptr` pick_ptr | none | 11 | 18 calls | — |
| 2343 | `FUN_1000_2343` | none | 24 | 1 calls | — |
| 2470 | `FUN_1000_2470` distance_sqrt | BX: xlat base; AX | 67 | 3 calls | — |
| 2a0c | `FUN_1000_2a0c` ship_ptr_from_al | AL | 12 | 8 calls | — |
| 2b36 | `FUN_1000_2b36` | BX; flags SF | 11 | 1 calls | — |
| 2b52 | `FUN_1000_2b52` | BX | 4 | 1 calls | — |
| 2b74 | `FUN_1000_2b74` | none | 17 | 1 calls | — |
| 2ed4 | `FUN_1000_2ed4` add_score_div100 | AX; BL | 16 | 5 calls | — |
| 3228 | `FUN_1000_3228` planet_array_for_level | AL | 13 | 3 calls | — |
| 41f0 | `FUN_1000_41f0` | AL | 4 | 2 calls | — |
| 437a | `FUN_1000_437a` | none | 28 | 9 calls | — |
| 4649 | `FUN_1000_4649` cga_blink_tick | none | 17 | 1 calls | — |
| 4c80 | `FUN_1000_4c80` | AL | 21 | 1 calls | — |
| 51dd | `FUN_1000_51dd` | DI: pointer (byte at +0) | 39 | 2 calls | — |
| 53ef | `FUN_1000_53ef` | BX; CX; DX | 17 | 1 calls | — |
| 540e | `FUN_1000_540e` | AX | 3 | 3 calls | — |
| 5415 | `FUN_1000_5415` | AX | 3 | 3 calls | — |
| 541c | `FUN_1000_541c` | AL; BL | 3 | 1 calls | — |
| 5450 | `FUN_1000_5450` | none | 13 | 2 calls | — |
| 5464 | `FUN_1000_5464` | AL | 25 | 1 calls | — |
| 54b0 | `blit_screen` blit_screen | none | 27 | 2 calls | — |
| 54ed | `FUN_1000_54ed` | SI: pointer (+0 word); BX; CX; DL | 54 | 2 calls | — |
| 5669 | `FUN_1000_5669` move_cursor | CX; AH; DL | 8 | 6 calls | — |
| 596c | `decode_script_byte` decode_script_byte | BX; AL | 11 | 3 calls | — |
| 5cfb | `FUN_1000_5cfb` | none | 5 | 1 calls | — |
| 5e0e | `FUN_1000_5e0e` | none | 53 | 1 calls | — |
| 5e7f | `FUN_1000_5e7f` | none | 7 | 1 calls | — |
| 5e92 | `FUN_1000_5e92` | SI: DS bytes | 17 | 2 calls | — |
| 5ebe | `FUN_1000_5ebe` | AL | 15 | 2 calls | — |
| 5ed7 | `FUN_1000_5ed7` | none | 12 | 2 calls | — |
| 5eea | `serial_isr` serial_isr | none | 70 | — | — |
| 5f7b | `FUN_1000_5f7b` | none | 15 | 2 calls | — |
| 62cf | `FUN_1000_62cf` | none | 4 | 1 calls | — |
| 62e9 | `FUN_1000_62e9` | BX; AL | 21 | 4 calls | — |
| 684b | `int03_break` int03_break | none | 10 | — | — |
| 686d | `FUN_1000_686d` | none | 13 | 1 calls | — |
| 688e | `FUN_1000_688e` sound_tick | none | 39 | 1 calls | — |
| 6903 | `FUN_1000_6903` clock_tick | none | 32 | 1 calls | — |
| 6b1d | `FUN_1000_6b1d` | none | 62 | 1 calls | — |
| 6c9d | `FUN_1000_6c9d` load_settings | none | 6 | — | — |
| ac37 | `FUN_1000_ac37` checksum_stub | none | 1 | 1 calls | — |
| ac56 | `FUN_1000_ac56` | none | 7 | 1 calls | — |
| 0158 | `FUN_1000_0158` puts_dos | SI: DS bytes | 8 | 1 calls | — |
| 0c5f | `thunk_FUN_1000_5577` | SI: DS bytes; AL | 6 | 1 calls | indirect |
| 535c | `thunk_FUN_1000_1ec1` | none | 1 | 4 calls | indirect |
| 557b | `FUN_1000_557b` draw_glyph | SI: DS bytes; AX | 115 | 8 calls | indirect |
| 5fa0 | `FUN_1000_5fa0` start_two_player_link | none | 20 | 1 calls | indirect |
| 6d17 | `FUN_1000_6d17` | none | 4 | — | indirect |
| 0baf | `FUN_1000_0baf` set_palette (in C) | none | 6 | 3 calls | — |
| 1cc3 | `gate_1000_1cc3` arm_invisible gate (in C) | SI: SHIP * | 4 | 1 calls | — |

### Level 1

53 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 1ae5 | `LAB_1000_1ae5` select ship 4 | SI: SHIP * | 12 | key | FUN_1000_1ec1, FUN_1000_2a0c |
| 1b78 | `FUN_1000_1b78` base view | SI: SHIP * | 3 | key, 2 calls | FUN_1000_1ec1 |
| 1bb0 | `LAB_1000_1bb0` change ship id | SI: SHIP * | 3 | key | FUN_1000_1ec1 |
| 1c41 | `FUN_1000_1c41` | SI: SHIP * (ship_weapons_cooldown, ship_shot, ship_heading, ship_flags, ship_shot_headi... | 34 | 1 calls | FUN_1000_1a97 |
| 1d0f | `FUN_1000_1d0f` | SI: SHIP * (ship_impulse, ship_warp) | 10 | 1 calls | FUN_1000_239b |
| 1da5 | `FUN_1000_1da5` | SI: SHIP * (ship_weapons_cooldown, ship_shot, ship_heading, ship_warp, ship_shot_headin... | 29 | 1 calls | FUN_1000_1a97, FUN_1000_239b |
| 1e06 | `FUN_1000_1e06` | SI: SHIP * (ship_weapons_cooldown, ship_shot, ship_heading, ship_shot_heading, ship_x, ... | 28 | 1 calls | FUN_1000_1a97, FUN_1000_239b |
| 1e7d | `LAB_1000_1e7d` set side bit 0 | SI: SHIP * | 3 | key | pick_ptr |
| 1e92 | `FUN_1000_1e92` command_gate | SI: SHIP * (ship_flags) | 19 | 21 calls | FUN_1000_1a97, FUN_1000_1ec1 |
| 2055 | `FUN_1000_2055` charge_impulse_and_heal | DI: SHIP * (ship_energy, ship_weapons_cooldown, ship_warp, ship_impulse, ship_flags, sh... | 54 | 1 calls | FUN_1000_239b |
| 21af | `FUN_1000_21af` | DI: SHIP * (ship_impulse_wait); AL | 52 | 1 calls | FUN_1000_239b |
| 237b | `FUN_1000_237b` | DI: SHIP * (ship_byte_34, ship_flags, ship_shot, ship_pending_charge, ship_damage); AX | 15 | 6 calls | FUN_1000_239b (falls through) |
| 2cfa | `FUN_1000_2cfa` | SI: BASE * (base_alive, base_hud); DI: SHIP * (ship_flags, ship_pending_charge, ship_fo... | 41 | 1 calls | FUN_1000_2d70 |
| 4b93 | `FUN_1000_4b93` | SI: SHIP * (ship_flags, ship_damage, ship_byte_16) | 42 | 1 calls | FUN_1000_557b, indirect |
| 666c | `FUN_1000_666c` | SI: SHIP * (ship_warp, ship_impulse); AL | 60 | 1 calls | pick_ptr, calls itself, indirect |
| 673a | `FUN_1000_673a` | SI: SHIP * (ship_byte_16, ship_energy, ship_byte_29, ship_seek, ship_seek_distance, shi... | 69 | 1 calls | FUN_1000_67ed |
| 23cc | `FUN_1000_23cc` toroidal_distance | SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5); CL | 34 | 2 calls | FUN_1000_2470 |
| 241a | `FUN_1000_241a` | SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5); CL | 40 | 1 calls | FUN_1000_2470 |
| 3225 | `FUN_1000_3225` | SI: position record (x +1, y +3, level +5) | 1 | 5 calls | FUN_1000_3228 (falls through) |
| 536e | `FUN_1000_536e` | SI: pointer (+0 byte, +1 byte); DI: position record (x +1, y +3, level +5); BP | 50 | 2 calls | FUN_1000_53ef |
| 2be8 | `FUN_1000_2be8` | SI: SHIP * or BASE *; DI: SHIP * (ship_shot, ship_own_side); AX | 17 | 1 calls | FUN_1000_2ed4 |
| 0b45 | `FUN_1000_0b45` poll_key | none | 39 | 14 calls | FUN_1000_0baf, indirect |
| 0c4c | `FUN_1000_0c4c` serial_cli_call | none | 4 | 1 calls | FUN_1000_5f7b |
| 0c52 | `FUN_1000_0c52` print_al_hex | SI: DS bytes; AL | 7 | 1 calls | thunk_FUN_1000_5577 (falls through) |
| 0f5c | `FUN_1000_0f5c` | BX | 17 | 2 calls | FUN_1000_0f40 |
| 17c1 | `FUN_1000_17c1` | none | 44 | 1 calls | FUN_1000_0baf |
| 197b | `FUN_1000_197b` | none | 9 | 1 calls | FUN_1000_1a4d |
| 1998 | `FUN_1000_1998` | DI: pointer (+1 byte, +2 byte, +3 byte, +1 byte, +1 byte) | 79 | 1 calls | FUN_1000_1a4d |
| 1a68 | `FUN_1000_1a68` | none | 3 | — | FUN_1000_1a97 (tail) |
| 202f | `FUN_1000_202f` age_debris | none | 19 | 1 calls | FUN_1000_ac37 |
| 23b3 | `FUN_1000_23b3` read_handicap | none | 5 | 4 calls | pick_ptr |
| 37ac | `FUN_1000_37ac` move_ships_and_shots | none | 52 | 2 calls | FUN_1000_239b, FUN_1000_382a |
| 428a | `FUN_1000_428a` | none | 7 | 1 calls | FUN_1000_437a |
| 429b | `FUN_1000_429b` | none | 7 | 2 calls | FUN_1000_437a |
| 42ac | `FUN_1000_42ac` | none | 7 | 1 calls | FUN_1000_437a |
| 50a9 | `FUN_1000_50a9` | SI: DS bytes | 39 | 1 calls | FUN_1000_557b, FUN_1000_5669 |
| 5236 | `FUN_1000_5236` | none | 35 | 1 calls | pick_ptr, FUN_1000_2a0c, thunk_FUN_1000_1ec1 |
| 54e5 | `FUN_1000_54e5` | SI: pointer (+0 word); CX; DL | 2 | 7 calls | FUN_1000_54ed (tail) |
| 54ea | `FUN_1000_54ea` | SI: pointer (+0 word); CX; DL | 1 | 2 calls | FUN_1000_54ed (falls through) |
| 5554 | `print_cstr` print_cstr | none | 18 | 3 calls | FUN_1000_557b |
| 5577 | `FUN_1000_5577` | SI: DS bytes; AL | 1 | 9 calls | FUN_1000_557b (falls through) |
| 58ff | `FUN_1000_58ff` | none | 6 | 2 calls | FUN_1000_1a97 |
| 5d0c | `FUN_1000_5d0c` | none | 4 | 1 calls | FUN_1000_62e9, indirect |
| 5dd6 | `FUN_1000_5dd6` | none | 20 | 1 calls | FUN_1000_5e0e, FUN_1000_5f7b |
| 5e8c | `FUN_1000_5e8c` | none | 4 | 3 calls | FUN_1000_5e92 |
| 5eb8 | `FUN_1000_5eb8` | none | 3 | 2 calls | FUN_1000_5ebe |
| 62dd | `FUN_1000_62dd` | none | 4 | 1 calls | FUN_1000_62e9 |
| 63ec | `FUN_1000_63ec` | CH | 36 | 1 calls | pick_ptr, FUN_1000_437a, FUN_1000_6721, indirect |
| 6820 | `int1c_timer` int1c_timer | none | 29 | — | FUN_1000_4649, FUN_1000_686d, FUN_1000_688e, FUN_1000_6903 |
| 6d0f | `FUN_1000_6d0f` | none | 5 | 1 calls | FUN_1000_557b |
| a899 | `FUN_1000_a899` | SI: DS bytes; DI: bytes (ES:DI); BX: bytes (CS:BX) | 24 | 1 calls | decode_script_byte |
| 0113 | `FUN_1000_0113` check_dos_and_memory | BP | 21 | 1 calls | FUN_1000_0158, indirect |
| 0496 | `FUN_1000_0496` quit_to_dos | none | 16 | — | FUN_1000_5e7f, indirect |

### Level 2

53 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 1b47 | `LAB_1000_1b47` set_seek; set seek | SI: SHIP * (ship_seek, ship_impulse); AL | 19 | 19 calls | FUN_1000_1e92, FUN_1000_2a0c, indirect |
| 1b7f | `LAB_1000_1b7f` drop homing device | SI: SHIP * (ship_own_side, ship_homing_level, ship_x, ship_homing_x, ship_y, ship_homin... | 11 | key | FUN_1000_1e92, pick_ptr |
| 1ba5 | `LAB_1000_1ba5` select enemy | SI: SHIP * (ship_fire_control) | 4 | key | FUN_1000_1e92 |
| 1bb7 | `LAB_1000_1bb7` super shields | SI: SHIP * (ship_flags, ship_formation) | 6 | key | FUN_1000_1e92 |
| 1bc5 | `LAB_1000_1bc5` drop super shields | SI: SHIP * (ship_flags, ship_formation) | 6 | key | FUN_1000_1e92 |
| 1bd3 | `LAB_1000_1bd3` turn clockwise | SI: SHIP * (ship_seek, ship_heading) | 4 | key | FUN_1000_1e92 |
| 1bdf | `LAB_1000_1bdf` turn counterclockwise | SI: SHIP * (ship_seek, ship_heading) | 4 | key | FUN_1000_1e92 |
| 1beb | `LAB_1000_1beb` impulse up | SI: SHIP * (ship_seek, ship_impulse) | 8 | key | FUN_1000_1e92 |
| 1c00 | `LAB_1000_1c00` impulse down | SI: SHIP * (ship_seek, ship_impulse, ship_warp) | 8 | key | FUN_1000_1e92 |
| 1c17 | `LAB_1000_1c17` cancel torpedo | SI: SHIP * (ship_shot, ship_formation) | 12 | key | FUN_1000_1e92 |
| 1c33 | `LAB_1000_1c33` fire torpedo | SI: SHIP * (ship_formation) | 6 | key | FUN_1000_1c41, FUN_1000_1e92 |
| 1c9f | `LAB_1000_1c9f` get mine | SI: SHIP * (ship_byte_2a, ship_get_mine) | 5 | key | FUN_1000_1e92 |
| 1cad | `LAB_1000_1cad` flag planet | SI: SHIP * (ship_byte_29) | 3 | key | FUN_1000_1e92 |
| 1cb5 | `LAB_1000_1cb5` invisible | SI: SHIP * (ship_formation) | 6 | key | gate_1000_1cc3, FUN_1000_1e92 |
| 1ccd | `gate_1000_1ccd` warp gate; warp (body in C) | SI: SHIP * (ship_formation) | 8 | key | FUN_1000_1e92 |
| 1d01 | `LAB_1000_1d01` emergency stop | SI: SHIP * (ship_formation) | 6 | key | FUN_1000_1d0f, FUN_1000_1e92 |
| 1d2f | `LAB_1000_1d2f` drop mine | SI: SHIP * (ship_get_mine, ship_weapons_cooldown, ship_formation) | 15 | key | FUN_1000_1a97, FUN_1000_1d64 (branch), FUN_1000_1e92, pick_ptr |
| 1d97 | `LAB_1000_1d97` forward phasers | SI: SHIP * (ship_formation) | 6 | key | FUN_1000_1da5, FUN_1000_1e92 |
| 1df8 | `LAB_1000_1df8` aft phasers | SI: SHIP * (ship_formation) | 6 | key | FUN_1000_1e06, FUN_1000_1e92 |
| 1e54 | `LAB_1000_1e54` visible | SI: SHIP * (ship_flags, ship_formation) | 6 | key | FUN_1000_1e92 |
| 1e62 | `LAB_1000_1e62` destruct | SI: SHIP * (ship_energy, ship_pending_charge) | 10 | key | FUN_1000_1a97, FUN_1000_1e92 |
| 210a | `FUN_1000_210a` apply_energy_charge | DI: SHIP * (ship_pending_charge, ship_energy, ship_flags, ship_mines) | 46 | 1 calls | FUN_1000_1d64, pick_ptr, FUN_1000_23b3 |
| 218b | `FUN_1000_218b` slew_impulse | DI: SHIP * (ship_warp, ship_impulse) | 13 | 1 calls | FUN_1000_21af, FUN_1000_221e |
| 226c | `FUN_1000_226c` drain_invisibility | DI: SHIP * (ship_shot, ship_flags, ship_invisibility) | 22 | 1 calls | FUN_1000_23b3 |
| 2c6d | `FUN_1000_2c6d` | SI: BASE * (base_energy, base_hud, base_alive); DI: SHIP * (ship_flags, ship_byte_16, s... | 55 | 1 calls | FUN_1000_237b, FUN_1000_2ed4 |
| 30a4 | `FUN_1000_30a4` | SI: SHIP * (ship_flags, ship_own_side); AX | 22 | 1 calls | FUN_1000_237b, FUN_1000_2470, FUN_1000_2ed4 |
| 4459 | `FUN_1000_4459` spawn_ship | DI: SHIP * (ship_formation, ship_byte_34, ship_seek, ship_own_side, ship_fire_control, ... | 69 | 2 calls | pick_ptr, FUN_1000_23b3 |
| 23c4 | `FUN_1000_23c4` distance_or_far | SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5); CL | 3 | 8 calls | FUN_1000_23cc (falls through) |
| 2a26 | `FUN_1000_2a26` | SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5) | 92 | 4 calls | FUN_1000_241a, FUN_1000_2b36, FUN_1000_2b52, indirect |
| 427d | `FUN_1000_427d` | SI: position record (x +1, y +3, level +5) | 5 | 1 calls | FUN_1000_428a |
| 0e91 | `FUN_1000_0e91` terminal_putc | BX: terminal cursor (column +0, row +1, limit +2, video word +3); AL | 41 | 3 calls | FUN_1000_0efb, FUN_1000_0f40, FUN_1000_0f5c, FUN_1000_11eb |
| 0393 | `FUN_1000_0393` menu_row_from_index | none | 22 | 1 calls | FUN_1000_0b45 |
| 1449 | `FUN_1000_1449` | AX | 23 | 1 calls | FUN_1000_5577 |
| 178f | `FUN_1000_178f` | none | 21 | 2 calls | FUN_1000_17c1 |
| 1884 | `FUN_1000_1884` lookup_key | none | 26 | key, 1 calls | FUN_1000_1970, FUN_1000_1998, indirect |
| 4217 | `FUN_1000_4217` | SI; BP; DX | 32 | 4 calls | FUN_1000_23cc |
| 496e | `FUN_1000_496e` | none | 73 | 1 calls | pick_ptr, FUN_1000_4b83, FUN_1000_4b93, FUN_1000_540e, FUN_1000_557b, FUN_1000_5669, indirect |
| 52a4 | `FUN_1000_52a4` | AL | 77 | 1 calls | FUN_1000_536e, FUN_1000_54ea |
| 535f | `FUN_1000_535f` | none | 6 | 8 calls | FUN_1000_536e, FUN_1000_54ea |
| 5423 | `FUN_1000_5423` | AL; BL | 24 | 3 calls | FUN_1000_5577 |
| 5678 | `FUN_1000_5678` | none | 7 | 1 calls | FUN_1000_54e5 |
| 568c | `FUN_1000_568c` | none | 12 | 1 calls | FUN_1000_54e5 |
| 56b0 | `FUN_1000_56b0` draw_impulse_gauge | AX | 45 | 1 calls | FUN_1000_54e5 |
| 5711 | `FUN_1000_5711` draw_heading_gauge | AX | 37 | 1 calls | FUN_1000_54e5 |
| 575e | `FUN_1000_575e` draw_mine_icons | AL | 12 | 1 calls | FUN_1000_54e5 |
| 5778 | `FUN_1000_5778` draw_torpedo_icons | AL | 25 | 1 calls | FUN_1000_54e5 |
| 57af | `FUN_1000_57af` draw_bar_meter | DX; AL | 38 | 1 calls | FUN_1000_54e5 |
| 5815 | `exec_script` exec_script | BX: bytes (ES:BX) | 82 | 2 calls | FUN_1000_5450, blit_screen, FUN_1000_557b, FUN_1000_5669, FUN_1000_58ff, decode_script_byte, indirect |
| 5d14 | `FUN_1000_5d14` | none | 7 | 1 calls | FUN_1000_0b45, FUN_1000_5e8c, FUN_1000_62e9 |
| 5fe3 | `int01_trap` int01_resume | none | 226 | — | FUN_1000_5e92, FUN_1000_5ebe, FUN_1000_62cf, FUN_1000_62dd, FUN_1000_62e9, indirect |
| 634b | `FUN_1000_634b` | BL | 62 | 1 calls | pick_ptr, FUN_1000_2a0c, FUN_1000_63ec, FUN_1000_673a |
| 6801 | `FUN_1000_6801` | none | 13 | 1 calls | FUN_1000_3225 |
| a874 | `FUN_1000_a874` | none | 13 | 1 calls | FUN_1000_a899 |

### Level 3

51 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 1afd | `LAB_1000_1afd` seek type 0 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b01 | `LAB_1000_1b01` seek type 1 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b05 | `LAB_1000_1b05` seek type 2 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b09 | `LAB_1000_1b09` seek type 3 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b0d | `LAB_1000_1b0d` seek type 4 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b11 | `LAB_1000_1b11` seek type 5 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b15 | `LAB_1000_1b15` seek type 6 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b19 | `LAB_1000_1b19` seek type 7 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b1d | `LAB_1000_1b1d` seek type 8 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b21 | `LAB_1000_1b21` seek type 9 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b25 | `LAB_1000_1b25` seek type 10 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b29 | `LAB_1000_1b29` seek type 11 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b2d | `LAB_1000_1b2d` seek type 12 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b31 | `LAB_1000_1b31` seek type 13 | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b35 | `LAB_1000_1b35` seek mini-base | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b39 | `LAB_1000_1b39` seek own ship | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b3d | `LAB_1000_1b3d` seek own ship | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b41 | `LAB_1000_1b41` seek own ship | SI: SHIP * (ship_seek, ship_impulse) | 2 | key | LAB_1000_1b47 (tail) |
| 1b45 | `LAB_1000_1b45` seek own ship | SI: SHIP * (ship_seek, ship_impulse) | 1 | key | LAB_1000_1b47 (falls through) |
| 1f1c | `FUN_1000_1f1c` update_side_ships | DI: SHIP * (ship_flags) | 73 | 1 calls | pick_ptr, FUN_1000_2002, FUN_1000_2055, FUN_1000_20e3, FUN_1000_210a, FUN_1000_218b, FUN_1000_226c, FUN_1000_4459 |
| 2e3d | `FUN_1000_2e3d` | SI: SHIP * (ship_team, ship_shot, ship_own_side); DI: SHIP * (ship_flags, ship_team, sh... | 61 | 1 calls | FUN_1000_237b, FUN_1000_23c4, FUN_1000_2ed4 |
| 2f24 | `FUN_1000_2f24` | SI: SHIP * (ship_shot); DI: SHIP * (ship_shot) | 28 | 1 calls | FUN_1000_23c4 |
| 3066 | `FUN_1000_3066` | SI: SHIP *; DI: SHIP *; AX | 20 | 1 calls | FUN_1000_237b, FUN_1000_30a4 |
| 3109 | `FUN_1000_3109` | DI: SHIP * (ship_flags, ship_team, ship_own_side, ship_byte_2a, ship_get_mine, ship_min... | 71 | 1 calls | FUN_1000_237b, FUN_1000_23c4, FUN_1000_2ed4, FUN_1000_31d1, indirect |
| 3e85 | `FUN_1000_3e85` | SI: SHIP * (ship_shot_heading, ship_team, ship_fire_control, ship_own_side, ship_shot) | 88 | 1 calls | FUN_1000_2a26 |
| 3f6a | `FUN_1000_3f6a` | SI: SHIP * (ship_seek_distance, ship_warp, ship_impulse, ship_heading); BX | 32 | 1 calls | FUN_1000_2a26, FUN_1000_3fc1 (branch) |
| 3fb3 | `FUN_1000_3fb3` | SI: SHIP * (ship_seek_distance, ship_heading); BX | 7 | 1 calls | FUN_1000_2a26, FUN_1000_3fc1 (falls through) |
| 6455 | `FUN_1000_6455` | SI: SHIP * (ship_seek, ship_energy, ship_word_26, ship_byte_23, ship_word_24, ship_warp... | 159 | — | pick_ptr, FUN_1000_437a, FUN_1000_666c (tail), FUN_1000_6801, indirect |
| 3247 | `FUN_1000_3247` | SI; DI; BP: position record (x +1, y +3, level +5) | 57 | 1 calls | FUN_1000_23c4, FUN_1000_3225, FUN_1000_32e5, FUN_1000_3f57, indirect |
| 4312 | `FUN_1000_4312` | SI: SHIP * or BASE * | 38 | 2 calls | FUN_1000_4217, FUN_1000_437a |
| 0e70 | `print_encoded` print_encoded | none | 15 | 2 calls | FUN_1000_0e91, decode_script_byte |
| 1837 | `FUN_1000_1837` dispatch_ship_keys | SI | 33 | 1 calls | FUN_1000_1884, FUN_1000_1b78, FUN_1000_1ec1, FUN_1000_2a0c |
| 2310 | `FUN_1000_2310` | SI; DI | 18 | 1 calls | FUN_1000_41f0, FUN_1000_4217, FUN_1000_429b |
| 2ba7 | `FUN_1000_2ba7` | none | 28 | 1 calls | FUN_1000_23c4, FUN_1000_2be8 |
| 2c1e | `FUN_1000_2c1e` | none | 33 | 1 calls | FUN_1000_23c4, FUN_1000_2c6d, FUN_1000_2cfa |
| 425b | `FUN_1000_425b` | SI | 17 | 1 calls | FUN_1000_23c4, FUN_1000_3225 |
| 491f | `FUN_1000_491f` | none | 25 | 1 calls | FUN_1000_5423, print_cstr, FUN_1000_5669 |
| 4a3f | `FUN_1000_4a3f` | SI: DS bytes | 113 | 1 calls | FUN_1000_540e, FUN_1000_5423, print_cstr, FUN_1000_5577, FUN_1000_5669, indirect |
| 4c33 | `FUN_1000_4c33` | none | 34 | 1 calls | FUN_1000_4c80, FUN_1000_4cc6, FUN_1000_535f |
| 4ceb | `FUN_1000_4ceb` | none | 57 | 1 calls | FUN_1000_535f, indirect |
| 4d83 | `FUN_1000_4d83` | none | 66 | 1 calls | FUN_1000_3225, FUN_1000_4e30, FUN_1000_535f, indirect |
| 4ea6 | `FUN_1000_4ea6` | none | 29 | 1 calls | FUN_1000_535f |
| 4eea | `FUN_1000_4eea` | AH | 65 | 1 calls | pick_ptr, FUN_1000_51dd, FUN_1000_52a4, thunk_FUN_1000_1ec1, FUN_1000_535f, indirect |
| 4f8e | `FUN_1000_4f8e` | AH | 58 | 1 calls | FUN_1000_51dd, FUN_1000_535f, indirect |
| 5026 | `FUN_1000_5026` | none | 21 | 1 calls | FUN_1000_535f |
| 5058 | `FUN_1000_5058` | none | 32 | 1 calls | FUN_1000_535f |
| 57fb | `print_inline` print_inline | none | 9 | 24 calls | exec_script |
| 580c | `FUN_1000_580c` | BX: bytes (ES:BX) | 3 | 5 calls | exec_script (falls through) |
| 6310 | `FUN_1000_6310` | DI: DS bytes | 30 | — | FUN_1000_634b |
| a800 | `FUN_1000_a800` | none | 46 | 1 calls | FUN_1000_0b45, FUN_1000_437a, FUN_1000_a874 |
| 6d4c | `FUN_1000_6d4c` | none | 83 | 2 calls | FUN_1000_0b45, FUN_1000_37ac, FUN_1000_4459, FUN_1000_58ff, indirect |

### Level 4

28 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 2f9d | `FUN_1000_2f9d` | SI: SHIP * (ship_flags, ship_team, ship_weapons_cooldown); DI: SHIP * (ship_team, ship_... | 85 | 1 calls | FUN_1000_23c4, FUN_1000_3066 |
| 39bf | `FUN_1000_39bf` seek_steering | SI: SHIP * (ship_seek_distance, ship_seek, ship_team, ship_fire_control, ship_own_side,... | 474 | 1 calls | pick_ptr, FUN_1000_2a26, FUN_1000_3225, FUN_1000_382a, FUN_1000_3e2a, FUN_1000_3f57, FUN_1000_3f6a, FUN_1000_3fc1, indirect |
| 41fa | `FUN_1000_41fa` | SI: position record (x +1, y +3, level +5) | 11 | 1 calls | FUN_1000_4217, FUN_1000_425b, FUN_1000_429b |
| 6cae | `FUN_1000_6cae` print_score_row | SI: SHIP * or BASE * or PLANET * | 28 | 1 calls | FUN_1000_5415, print_inline, FUN_1000_6d0f |
| 07ef | `FUN_1000_07ef` print_speed_name | AL | 14 | 3 calls | print_inline |
| 0830 | `FUN_1000_0830` print_game_mode | none | 13 | 2 calls | print_inline |
| 0882 | `FUN_1000_0882` print_handicap | AL | 14 | 2 calls | print_inline |
| 0bee | `FUN_1000_0bee` | AL | 10 | 2 calls | print_inline |
| 0c6a | `FUN_1000_0c6a` print_baud | none | 8 | 2 calls | FUN_1000_580c |
| 0dbd | `FUN_1000_0dbd` draw_terminal_screen | none | 29 | — | print_encoded, FUN_1000_0e91, FUN_1000_0f5c |
| 0f85 | `FUN_1000_0f85` | none | 26 | 1 calls | print_encoded, FUN_1000_5ed7, indirect |
| 140e | `FUN_1000_140e` | AL | 14 | 1 calls | print_inline |
| 22a2 | `FUN_1000_22a2` | none | 42 | 1 calls | FUN_1000_2310, FUN_1000_3228, FUN_1000_437a, FUN_1000_43b1 |
| 2e02 | `FUN_1000_2e02` | none | 25 | 1 calls | FUN_1000_2e3d |
| 2ef3 | `FUN_1000_2ef3` | none | 24 | 1 calls | FUN_1000_2f24 |
| 30ec | `FUN_1000_30ec` | none | 14 | 1 calls | FUN_1000_3109 |
| 31f0 | `FUN_1000_31f0` | none | 20 | 1 calls | FUN_1000_3247 |
| 36b5 | `FUN_1000_36b5` | none | 85 | 1 calls | FUN_1000_221e, FUN_1000_237b, FUN_1000_37a1, FUN_1000_3fb3, FUN_1000_4312, indirect |
| 466f | `FUN_1000_466f` draw_status_text | none | 163 | 1 calls | pick_ptr, FUN_1000_2a0c, FUN_1000_491f, FUN_1000_496e, FUN_1000_4a3f, FUN_1000_4b83, thunk_FUN_1000_1ec1, FUN_1000_540e, FUN_1000_5415, FUN_1000_541c, FUN_1000_5423, print_cstr, FUN_1000_5577, FUN_1000_557b, FUN_1000_5669, indirect |
| 4c17 | `FUN_1000_4c17` | none | 10 | 1 calls | FUN_1000_4c33, FUN_1000_4ceb, FUN_1000_4d83, FUN_1000_4ea6, FUN_1000_4eea, FUN_1000_4f8e, FUN_1000_5026, FUN_1000_5058, FUN_1000_5236 |
| 5188 | `FUN_1000_5188` | none | 2 | 2 calls | print_inline |
| 59a0 | `FUN_1000_59a0` | SI: DS bytes; DI: DS bytes | 138 | 1 calls | FUN_1000_0b45, FUN_1000_0c4c, print_inline, FUN_1000_5cfb, FUN_1000_5d0c, FUN_1000_5d14, FUN_1000_5e8c, FUN_1000_5eb8, indirect |
| 5d22 | `FUN_1000_5d22` | DI: DS bytes | 24 | 1 calls | FUN_1000_0b45, FUN_1000_178f, print_inline |
| 6a0c | `int24_criterr` | DI; BX; CX; DX | 44 | — | FUN_1000_0b45, print_inline |
| 6f19 | `FUN_1000_6f19` | none | 11 | — | print_inline |
| a93e | `FUN_1000_a93e` | none | 5 | 1 calls | print_inline |
| 6980 | `FUN_1000_6980` open_score_file | none | 46 | 1 calls | FUN_1000_6d4c, indirect |
| 6d27 | `FUN_1000_6d27` write_score_file | none | 14 | 3 calls | FUN_1000_6d4c (falls through) |

### Level 5

13 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 0bbe | `FUN_1000_0bbe` | none | 2 | 2 calls | FUN_1000_0bee (falls through), print_inline |
| 0d60 | `FUN_1000_0d60` apply_serial_if_dirty | none | 25 | 1 calls | FUN_1000_0b45, FUN_1000_0e91, FUN_1000_0f85, FUN_1000_5dd6, FUN_1000_5e8c, FUN_1000_5eb8, FUN_1000_5ed7 |
| 1220 | `FUN_1000_1220` | DI: DS bytes | 118 | 1 calls | FUN_1000_140e, print_inline, FUN_1000_59a0 |
| 15b4 | `FUN_1000_15b4` send_command_packet | DI: DS bytes | 11 | 1 calls | FUN_1000_5d22, indirect |
| 1ee6 | `FUN_1000_1ee6` update_all_ships | none | 16 | 1 calls | FUN_1000_1f1c, FUN_1000_202f, FUN_1000_22a2, FUN_1000_2343 |
| 2f65 | `FUN_1000_2f65` | none | 28 | 1 calls | FUN_1000_2f9d |
| 3991 | `FUN_1000_3991` | AL | 22 | 1 calls | FUN_1000_2a0c, FUN_1000_39bf, FUN_1000_3e85 |
| 3fd1 | `FUN_1000_3fd1` build_universe | none | 192 | 1 calls | pick_ptr, FUN_1000_23b3, FUN_1000_3228, FUN_1000_41f0, FUN_1000_41fa, FUN_1000_4217, FUN_1000_427d, FUN_1000_42ac, FUN_1000_42dd, FUN_1000_4312, FUN_1000_437a, FUN_1000_43b1, indirect |
| 5102 | `FUN_1000_5102` | none | 3 | 1 calls | FUN_1000_5188, print_inline |
| 511b | `FUN_1000_511b` | none | 16 | 1 calls | FUN_1000_5188, print_inline |
| 6acb | `FUN_1000_6acb` | none | 38 | 1 calls | FUN_1000_6b1d, FUN_1000_6d27 |
| 6bc5 | `FUN_1000_6bc5` show_statistics | DI: DS bytes | 46 | — | FUN_1000_0b45, FUN_1000_5415, print_inline, FUN_1000_6cae, FUN_1000_6d27, indirect |
| 6c8c | `FUN_1000_6c8c` save_settings | none | 6 | — | FUN_1000_6d27, indirect |

### Level 6

5 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 0562 | `FUN_1000_0562` print_initials | none | 9 | 2 calls | FUN_1000_0d60, FUN_1000_5577, indirect |
| 0585 | `FUN_1000_0585` find_com_port | none | 105 | 2 calls | FUN_1000_07ef, FUN_1000_0830, FUN_1000_0882, FUN_1000_0b07, FUN_1000_0b0e, FUN_1000_0b15, FUN_1000_0b45, FUN_1000_0bbe, FUN_1000_5577, print_inline, FUN_1000_580c, indirect |
| 2b5b | `FUN_1000_2b5b` | none | 9 | 1 calls | FUN_1000_2ba7, FUN_1000_2c1e, FUN_1000_2e02, FUN_1000_2ef3, FUN_1000_2f65, FUN_1000_30ec, FUN_1000_31f0, FUN_1000_36b5 |
| 3974 | `FUN_1000_3974` | none | 13 | 1 calls | FUN_1000_3991 |
| 4530 | `FUN_1000_4530` draw_hud | none | 76 | 3 calls | pick_ptr, FUN_1000_2a0c, FUN_1000_466f, FUN_1000_4c17, FUN_1000_50a9, FUN_1000_511b, thunk_FUN_1000_1ec1, FUN_1000_5450, FUN_1000_5464, blit_screen, FUN_1000_5678, FUN_1000_568c, FUN_1000_56b0, FUN_1000_5711, FUN_1000_575e, FUN_1000_5778, FUN_1000_57af |

### Level 7

5 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 0166 | `FUN_1000_0166` primary_menu | none | 75 | 1 calls | FUN_1000_0393, FUN_1000_0562, FUN_1000_07ef, FUN_1000_0b07, FUN_1000_0b0e, FUN_1000_0b45, FUN_1000_0bee, FUN_1000_0c6a, FUN_1000_0c7c, FUN_1000_5577, print_inline, FUN_1000_580c, FUN_1000_6980, indirect |
| 04cd | `FUN_1000_04cd` edit_initials | none | 32 | — | FUN_1000_0562, FUN_1000_0b45, print_inline, indirect |
| 08c8 | `FUN_1000_08c8` | none | 107 | — | FUN_1000_0585, FUN_1000_07ef, FUN_1000_0830, FUN_1000_0882, FUN_1000_0b07, FUN_1000_0b0e, FUN_1000_0b15, FUN_1000_0b28, FUN_1000_0b45, FUN_1000_0bbe, FUN_1000_0c52, FUN_1000_0c6a, FUN_1000_5577, print_inline, FUN_1000_580c, indirect |
| 15d2 | `FUN_1000_15d2` check_game_over | DI: DS bytes | 60 | 1 calls | FUN_1000_1696, FUN_1000_16e9, FUN_1000_1b78, FUN_1000_4530, FUN_1000_5102, print_inline, FUN_1000_6acb, FUN_1000_ac56, indirect |
| 7079 | `FUN_1000_7079` | none | 58 | — | FUN_1000_4530, print_inline, FUN_1000_580c |

### Level 8

2 procedures.

| Address | Procedure | Args | Ins | Callers | Port after |
| --- | --- | --- | --- | --- | --- |
| 1473 | `FUN_1000_1473` play_game | none | 79 | — | FUN_1000_1220, FUN_1000_1449, FUN_1000_15b4, FUN_1000_15d2, FUN_1000_16fe, FUN_1000_1759, FUN_1000_178f, FUN_1000_1837, FUN_1000_197b, FUN_1000_1ee6, FUN_1000_2b5b, FUN_1000_2b74, FUN_1000_37ac, FUN_1000_3974, FUN_1000_3fd1, FUN_1000_4530, FUN_1000_5577, print_inline, FUN_1000_5fa0 |
| 0018 | `start` start | none | 79 | — | FUN_1000_0113, FUN_1000_0166 (tail), FUN_1000_0585, FUN_1000_0b45, FUN_1000_0baf, FUN_1000_a800, FUN_1000_a93e |

