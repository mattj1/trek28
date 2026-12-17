# TREK28 function arguments

Register arguments for the Small-model procedures in `small/trek.asm`, plus the C functions linked with that file. A near pointer is a DS offset.

## Calling shapes

- Command handlers are reached by `JMP WORD PTR` from `cmd_dispatch` or `cmd_dispatch_tail`. The dispatcher has already selected a ship. SI is that ship, including when the handler body does not read SI. The saved copy is DS:A350h.
- `FUN_1000_1ee6` walks the four sides and passes each side's first ship in DI. `FUN_1000_1f1c` then steps DI by `0x3B`, four ships per side. Helpers on that path (`FUN_1000_218b`, `FUN_1000_221e`, `FUN_1000_21af`, `FUN_1000_239b`, and the others it calls) take the ship in DI.
- `sizeof(SHIP)` is `0x3B`. The next ship on the same side is one record ahead. The next side is `0xEC` ahead (`8C64`, `8D50`, `8E3C`, `8F28`). Bases are `0x0E` bytes at `9014`. Mines are 8 bytes, 20 per side, from `904C`. Wrecks are 7 bytes at `A08C`. Planets are `0x0B` bytes from `92CC`. The same layouts are `SHIP`, `BASE`, `MINE`, `WRECK`, and `PLANET` in `small/game.h`.
- A position record means the shared header: a word at +1 (x), a word at +3 (y), and a byte at +5 (level or plane). Ship, base, mine, wreck, and planet all use that header. `SHIP or BASE` means the bytes that were read fit both records. The body does not touch a field that belongs to only one of them.
- A terminal cursor is the screen cell used by `terminal_putc`: column at +0, row at +1, row limit at +2, and a video word at +3. That layout is not a ship.
- `FUN_1000_1e92` (command_gate) has to stay the direct call in a command walker. If the ship is dead, paused, or in base view, it beeps and pops the return address, so the body is skipped. Do not call it from C. The extra pop would leave the C frame.
- C functions are near cdecl. The pointer is pushed, and the caller pops it. Borland keeps SI, DI, and BP. The asm gates push SI and pop into CX so the formation walk still sees the same ship. `_set_palette` has no arguments; its wrapper saves AX and BX because the palette call uses both.
- `pick_ptr` pops the return address, reads one of the four CS words after the CALL (indexed by `current_side`), and returns past those 8 bytes with the pointer in BX.
- `print_inline`, `print_encoded`, and `print_cstr` consume the bytes after the CALL and return past them.

An argument is a register the body reads before it writes it. `XOR` or `SUB` of a register with itself is a clear. `PUSH` and `POP` of the same register are a save, not an argument. `PUSH SI` / `POP CX` passes SI. A return is a register the procedure writes, does not restore, and a caller then reads. Where the body only touches the first byte, the record type comes from a stride (`0x3B`, `0x0E`, 8, 7, `0x0B`), from the address loaded at the call, or from the command convention.

## C functions

`_set_palette` in `palette.c`, called from `FUN_1000_0baf`.

- args: none. Reads `game.palette` (`0015h`) and programs the CGA palette.
- The wrapper saves AX and BX.

`_arm_invisible` in `ship.c`, called from `gate_1000_1cc3`.

- `void cdecl arm_invisible(SHIP near *ship)`
- The I command (`LAB_1000_1cb5`) calls the command gate, then this gate, then follows `ship_formation`.
- Sets `ship_flags` bit `0x10` when `ship_invisibility` is at least 1.

`_side_flag_ptr` in `side.c`, called from `FUN_1000_1ec1`.

- `unsigned char * cdecl side_flag_ptr(void)`
- Returns `&game.side_flags[game.current_side & 3]`. `cdecl_gate` copies AX into BX.

`_store_if_local` in `side.c`, called from `FUN_1000_1a97`.

- `void cdecl store_if_local(unsigned short *cell, unsigned short value)`
- Writes `value` through `cell` when `(current_side ^ local_side) & 3` is 0. The wrapper passes BX as `cell` and AX as `value`.

`_read_handicap` in `side.c`, called from `FUN_1000_23b3`.

- `unsigned char cdecl read_handicap(void)`
- Returns `game.side_ids[game.current_side & 3].id_handicap`, byte 4 of the 11-byte id record. The gate leaves that byte in AL and restores BX and CX.

`_update_pause` in `side.c`, called from `FUN_1000_16fe`.

- `void cdecl update_pause(void)`
- A mask of 0 stores `pause_delay` 0. While bit 7 is clear, a delay of 0 ORs `0x8F` into the mask and any other delay decrements. While bit 7 is set, a side loses its bit when `side_end` is nonzero or the first id letter is `m`. A low nibble of 0 then stores the mask as 0.
- `cdecl_gate` has no argument. `play_game` reads nothing back.

`_set_base_view` in `side.c`, called from `FUN_1000_1b78`.

- `void cdecl set_base_view(void)`
- ORs `0x10` into the current side's flag byte. `side_flag_ptr` masks `current_side` with 3.
- `cdecl_gate` has no argument. `_dispatch_ship_keys` calls the C function. `FUN_1000_15d2` calls the label. Key `0xC3` also jumps here.

`_add_pending_charge` in `ship.c`, called from `FUN_1000_239b`.

- `void cdecl add_pending_charge(SHIP near *ship, unsigned short charge)`
- Adds `charge` to `ship_pending_charge` and stops at `0xFFFF`. When `charge >> 10` is nonzero, that byte is added to `ship_damage`.
- The wrapper passes DI as `ship` and AX as `charge`, then restores AX and BX.

`_ship_ptr_from_al` in `ship.c`, called from `FUN_1000_2a0c`.

- `SHIP near * cdecl ship_ptr_from_al(unsigned char index)`
- `index & 3` is the ship on `game.current_side`. The slot is that index combined with `current_side << 2`.
- The wrapper copies the returned pointer from AX to SI, then `AND AL, 80h` so ZF is set when `ship_flags` bit 7 is clear. It also restores CX.

`_planet_array_for_level` in `planet.c`, called from `FUN_1000_3228`.

- `PLANET near * cdecl planet_array_for_level(unsigned char level)`
- Levels 0, 1, and 2 select `game.planets[level]`. Any other level selects `game.planets[3]`.
- The wrapper copies the pointer from AX to DI, restores AX, and loads `objects_per_level` into CX. `FUN_1000_3225` still falls into this label.

`_enforce_damage` in `ship.c`, called from `FUN_1000_20e3`.

- `void cdecl enforce_damage(SHIP near *ship)`
- Reads `ship_damage` once. Damage of `8` or more clears `ship_flags` bits `0x30`. `0x0C` or more also clears `ship_seek`. `0x10` or more also sets `ship_weapons_cooldown` to `0x18`. `0x14` or more also clears `ship_byte_2a` and `ship_get_mine`.
- `cdecl_gate` passes DI and pops the copy into CX, so DI stays the ship.

`_spawn_debris` in `ship.c`, called from `FUN_1000_2002`.

- `void cdecl spawn_debris(SHIP near *ship)`
- Finds the first of the 48 wrecks whose lifetime is 0. That slot gets lifetime `0xC8`, the ship's position, `ship_team`, and `ship_plane` stored in `wreck_level`. A full list leaves the wrecks unchanged.
- `cdecl_gate` passes DI and pops the copy into CX, so DI stays the ship.

`_slew_heading` in `ship.c`, called from `FUN_1000_221e`.

- `void cdecl slew_heading(SHIP near *ship)`
- The high nibble of `ship_heading` is the desired heading and the low nibble is the actual heading. When `ship_seek & 0x1F` is nonzero and `ship_seek_distance` is `0xFA` or less, the actual heading becomes the desired heading. Otherwise the forward distance picks the step: `1..4` moves `+1`, `5..8` moves `+2`, `9..0x0B` moves `-2`, and `12..15` moves `-1`.
- `cdecl_gate` passes DI and pops the copy into CX, so DI stays the ship.

`_fill_mine_slot` in `ship.c`, called from `FUN_1000_1d64`.

- `void cdecl fill_mine_slot(MINE near *mines, SHIP near *ship)`
- Scans 20 slots from the mine array. The first slot with lifetime 0 decrements `ship_mines` and stores lifetime `0xFA`, `ship_x`, `ship_y`, `ship_plane` in `mine_level`, `ship_team`, and `ship_own_side`. A full array leaves `ship_mines` unchanged.
- `cdecl_gate` passes SI as the mine array and DI as the ship, then pops both copies into CX, so SI and DI stay.

`_charge_impulse_and_heal` in `ship.c`, called from `FUN_1000_2055`.

- `void cdecl charge_impulse_and_heal(SHIP near *ship)`
- `side_89d8[current_side] == 1` stores `ship_energy` 0 and returns. Otherwise a nonzero `ship_weapons_cooldown` decrements, and energy at or below `0x07D0` clears `ship_warp`.
- When the low byte of `frame_count` has bits 0 and 1 clear, the actual impulse nibble costs 0, 5, 10, 15, or 10. Energy at or below `0x03E8` halves that cost. `ship_flags` bit `0x20` adds `ship_energy / 0x4B`. The sum is passed to `add_pending_charge`. Damage then decrements when it is nonzero, on every such frame if frame bit 2 is set, and otherwise only when the actual nibble is at most 2.
- `cdecl_gate` passes DI and pops the copy into CX, so DI stays the ship.

`_step_impulse` in `ship.c`, called from `FUN_1000_21af`.

- `unsigned char cdecl step_impulse(SHIP near *ship, unsigned char impulse)`
- The high nibble of `impulse` is desired and the low nibble is actual. A match stores `ship_impulse_wait` 0. A zero wait is armed to `((0x0C - gap) >> 2) + 1`. A nonzero wait decrements. The call that reaches 0 steps the actual nibble by one and passes `2 * gap` to `add_pending_charge`. The wait stored after a step is `((0x0C - gap) >> 1) + 1`. `0x0C - gap` wraps in a byte.
- The gate leaves that nibble in BL and restores BH. DI stays the ship.

`_slew_impulse` in `ship.c`, called from `FUN_1000_218b`.

- `void cdecl slew_impulse(SHIP near *ship)`
- Calls `slew_heading`. While `ship_warp` is 0, an impulse byte of `0xB0` or more loses `0x10` before the step. The high nibble of that byte is saved, `step_impulse` returns the actual nibble, and the stored byte is the two ORed together.
- `cdecl_gate` passes DI and pops the copy into CX, so DI stays the ship.

`_drain_invisibility` in `ship.c`, called from `FUN_1000_226c`.

- `void cdecl drain_invisibility(SHIP near *ship)`
- An odd low byte of `frame_count` returns. A nonzero `ship_shot`, flag bit `0x10` clear, or flag bits `0x44` set also return. An invisibility byte of 0 clears bit `0x10`.
- Otherwise the byte decrements. Handicap below 4 does that on every even frame. Handicap 4 or more skips the frame when the low two bits of `frame_count` are clear. Reaching 0 clears bit `0x10`.
- `cdecl_gate` passes DI and pops the copy into CX, so DI stays the ship.

`_spawn_ship` in `ship.c`, called from `FUN_1000_4459`.

- `unsigned char cdecl spawn_ship(SHIP near *ship, unsigned char index)`
- Clears `ship_formation`, `ship_byte_34`, and `ship_seek` first. No ships left, or base energy at or below 200, returns 1 and leaves the rest of the ship and the base alone.
- Otherwise the base spends one ship and 100 energy. The record is then zeroed and filled from that base. Handicap 4, or `mode_bits` bit 0, keeps torpedoes 5, energy `0x1D4C`, and invisibility `0x63`. Handicap 3 steps to 2, `0x0BB8`, and `0x32`. Any other handicap stores 0, `0x03E8`, and `0x14`. The heading byte is `index` times 68, wrapped in a byte.
- The gate restores DI and CX. A nonzero return sets carry.

`_apply_energy_charge` in `ship.c`, called from `FUN_1000_210a`.

- `void cdecl apply_energy_charge(SHIP near *ship)`
- Handicap 3 or more halves `ship_pending_charge`. Flag bits `0x44` shift that charge twice more, and twice again when it is still at least `0x1F40`. Energy below `0x2710` stays. Energy at or above `0x2710` subtracts the charge and is floored at `0x2710`.
- The other path adds 10 when the low byte of `frame_count` has its low two bits clear and energy is at most `0x88B8`. A zero result or a borrow dumps one mine per mine carried and replaces the flag byte with 8, or with 12 when the original pending word is at least `0xC350`. A full list of 20 leaves `ship_mines` unchanged, so that loop repeats.
- Stored energy at or below `0xC8` clears flag bit `0x10`. Every path stores pending charge 0. `cdecl_gate` leaves DI as the ship.

`_update_side_ships` in `ship.c`, called from `FUN_1000_1f1c`.

- `void cdecl update_side_ships(SHIP near *ships)`
- `byte_a295` counts records still alive. Flag bit 7 runs `charge_impulse_and_heal`, `slew_impulse`, `drain_invisibility`, `enforce_damage`, and `apply_energy_charge`. If bit 7 is clear afterward, a flag byte of 0 calls `spawn_ship` with the slot. A nonzero return leaves the count down. Any other flag byte counts down, and reaching 0 calls `spawn_debris`.
- A nonzero `side_end` returns after that walk. `side_89d8` equal to 1 stores end code 3 and leaves `side_89dc` alone. Otherwise a base energy of 0 clears `base_ships` and decrements `base_alive` when that byte is nonzero. `side_89dc` receives the wrapping sum of the alive count and `base_ships`. A zero sum stores end code 1.
- A nonzero end code clears the base stock, energy, and alive byte. It clears flag bit 7 on the side's own four records in the data image, stores 0 in id byte 5, and zeroes that side's score. `cdecl_gate` leaves DI as the first ship.

`_age_debris` in `ship.c`, called from `FUN_1000_202f`.

- `void cdecl age_debris(void)`
- The low byte of `frame_count` must have its low 3 bits equal to 4. Each of the 48 wrecks with a nonzero lifetime counts down. Hitting 0 calls `checksum_stub`. The other six bytes of the slot stay.
- `cdecl_gate` has no argument. `_checksum_stub` calls `FUN_1000_ac37` and restores SI.

`_tick_mine_lifetimes` in `ship.c`, called from `FUN_1000_2343`.

- `void cdecl tick_mine_lifetimes(void)`
- Four bases, 20 mines each. A lifetime of 0 stays. A lifetime of 1 clears and `base_mines` increments, wrapping in the byte. A lifetime of 2 decrements on every call. A higher lifetime decrements when the low byte of `frame_count` has its low 3 bits clear.
- `cdecl_gate` has no argument.

`_step_position` in `ship.c`, called from `FUN_1000_382a`.

- `void cdecl step_position(POS *pos, unsigned short motion)`
- `motion` is the caller's AX. AL is the heading and AH is the speed. Callers pass a speed of 1 through 31. The index is that byte minus 1.
- Heading bits 0 and 1 select one pair from that row of `turn_pairs`. Bits 2 and 3 rotate the pair. Both axes are added and then masked with `0x3FFF`. The level byte stays as it is.
- `cdecl_gate` passes DI, then AX, and leaves DI as the record. `_turn_pair` reads the CS table.

`_move_ships_and_shots` in `ship.c`, called from `FUN_1000_37ac`.

- `void cdecl move_ships_and_shots(void)`
- Walks the eight records at `0x8A8C` and then the sixteen ships. Flag bit 7 steps the ship from the impulse nibble. Impulse `0x0B` or more, a nonzero warp byte, and energy of at least `0x07D0` decrement warp, charge `0x64`, and add 9 to the speed for that step. The impulse byte stays as stored.
- A shot below 4 stores `shot << 2` in the high byte of `ship_shot_heading`. The shot then counts down, and a result of `0x80` or `0xC0` is stored as 0. A record whose flag bit 7 is clear still steps a shot.
- `cdecl_gate` has no argument. `instructions_entry` pushes CX around the call. The body calls `add_pending_charge` and `step_position`.

`_clear_frame_scratch` in `ship.c`, called from `FUN_1000_2b74`.

- `void cdecl clear_frame_scratch(void)`
- The sixteen ships lose `ship_byte_16`, `ship_byte_28`, the `ship_formation` word, and `ship_byte_34`. Flag bit 7 also clears flag bits 0 and 1. Each `base_hud` loses its low 3 bits. The eight records at `0x8A8C` stay as they are.
- `cdecl_gate` has no argument. `play_game` reads nothing back.

`_drain_key_ring` in `ship.c`, called from `FUN_1000_1759`.

- `void cdecl drain_key_ring(void)`
- Copies up to four nonzero keys from the eight-byte ring at `0x00E5` into `key_packet`. The read pointer wraps from `0x00ED` back to `0x00E5`. An empty ring does not advance the pointer. A zero key is consumed, and the bytes after it stay in the ring.
- Either stop fills the packet slots still counted, including the slot that was not stored. The fill is `0` while `clock_enable` is nonzero, and `0x86` when it is 0. Four successful stores return before the fill.
- `cdecl_gate` has no argument. `play_game` reads nothing back.

`_scroll_message_queue` in `ship.c`, called from `FUN_1000_1a4d`.

- `void cdecl scroll_message_queue(void)`
- Lines 1, 2, and 3 of `message_queue` move onto lines 0, 1, and 2. Line 3 is then cleared. Each line is `0x28` bytes.
- The gate saves CX and ES. Borland keeps DI. `_edit_message_line` and `_tick_message_countdown` call the C function. The label stays.

`_tick_message_countdown` in `ship.c`, called from `FUN_1000_197b`.

- `void cdecl tick_message_countdown(void)`
- A countdown of 0 returns. Any other value decrements. Reaching 0 calls `scroll_message_queue`. A nonzero first byte of line 0 stores `0x14` back. A cleared first byte leaves the countdown at 0.
- `cdecl_gate` has no argument. `play_game` reads nothing back.

`_to_upper` in `ship.c`, called from `FUN_1000_1970`.

- `unsigned char cdecl to_upper(unsigned char key)`
- A byte from `'a'` through `'z'` is masked with `0x5F`. Every other byte stays as it is.
- The gate pushes BX, then AX, and restores BX. `_lookup_key` calls the C function. The label stays.

`_edit_message_line` in `ship.c`, called from `FUN_1000_1998`.

- `unsigned char cdecl edit_message_line(unsigned char *line)`
- `line[1]` is the length and the text starts at `line[2]`. `message_char` of `0x0D`, or a stored character that raises the length to `0x16`, commits. Backspace clears the byte after the last character and decrements a nonzero length. A byte below `0x20` or above `0x7E` returns 1.
- A second byte of `:` keeps the line when the first byte minus `'A'` equals `local_side` and the length is at least 3. The two-byte prefix is not copied. Any other second byte is kept when `current_side` differs from `local_side`. `player_count` above 2 appends `,` and `current_side + 'A'`. A queued line stores countdown `0x14` when it was 0. Every commit clears `0x28` bytes at `line`.
- The gate passes DI and pops the copy into CX, so DI stays the line. It reloads AL from `message_char`. A return of 0 clears carry and a return of 1 sets it. `_lookup_key` calls the C function. The label stays.

`_lookup_key` in `ship.c`, called from `FUN_1000_1884`.

- `unsigned short cdecl lookup_key(void)`
- `current_side` selects the edit line at `pad_89ec`. A nonzero first byte calls `edit_message_line`. A return of 0 from that call returns 0. A return of 1 returns `0x0200` plus the raw `message_char`. An idle line returns `0x0100` plus `to_upper` of `message_char`.
- The gate sets DI to that line. AX 0 returns to `_call_lookup_key`. AH 1 scans `cmd_dispatch`. AH 2 scans `cmd_dispatch_tail`. A match jumps to the handler. A zero table byte jumps to `FUN_1000_1a68`. The flight table falls through into the tail.

`_dispatch_ship_keys` in `ship.c`, called from `FUN_1000_1837`.

- `void cdecl dispatch_ship_keys(SHIP near *ship)`
- `ship` is SI. Sides 0 through 3 store `current_side`. A side flag with bit `0x10` keeps that ship. Otherwise `ship_ptr_from_al` selects the ship, and a zero `ship_flags` calls `set_base_view`.
- The DS offset is stored in `selected_ship` before the keys. Each group in `pad_a212` is 5 bytes. At most four bytes are keys, and a zero ends the group. Each nonzero key is stored in `message_char` and passed to `_call_lookup_key`. The ship is reloaded from `selected_ship` after each key. `current_side` is 4 on return.
- `cdecl_gate` pushes SI and pops the copy into CX. `play_game` reads nothing back.

`_platform_key` in `platform.c`, called from `_poll_key`.

- `unsigned short cdecl platform_key(void)`
- Returns the next key. AL is the ASCII byte and AH is the scancode. AX 0 means no key. Another platform replaces this function. The DOS build calls `_bios_key`.

`_clear_offscreen` in `platform.c`, called from `FUN_1000_5450`.

- `void cdecl clear_offscreen(void)`
- Zeros `game.offscreen`, 216 scanlines from DS:39C1 through DS:80A0 (`0x2370` words). Each scanline is 4 bytes of left margin and 80 pixel bytes. The gate saves BX and ES.

`_paint_frame` in `platform.c`, called from `FUN_1000_5464`.

- `void cdecl paint_frame(unsigned short ax)`
- The low 2 bits of `ax` select `5555`, `FFFF`, `BBBB`, or `AAAA`. All 200 visible scanlines store the masked high byte at column 0 and the low nibble at column `0x31`. Then 25 words of the unmasked color are stored on `line[0]`, `line[1]`, `line[198]`, and `line[199]`. `cdecl_gate` passes AX and pops it into CX. `fill_colors` stays in `_TEXT`.

`_blit_screen` in `platform.c`, called from `blit_screen`.

- `void cdecl blit_screen(void)`
- Copies the 200 visible scanlines to CGA segment `B800`. Even lines start at offset 0 and odd lines start at `2000h`. Each copy is 80 bytes from `line[n].pixels`, and the 4-byte left margin is skipped. The gate saves BX and ES. `exec_script` command 0 still holds the script pointer in BX. `draw_hud` returns ES to `print_inline`.

`_paint_bitmap` in `platform.c`, called from `FUN_1000_54ed`.

- `void cdecl paint_bitmap(unsigned char *sprite, unsigned short bx, unsigned short cx, unsigned short dx)`
- `BX` is the origin, `CX` is the pixel X, and the low byte of `DX` is the scanline. The bitmap's first word is the width and the height. Each later pair is a mask byte and a pixel byte. The byte column is `CX >> 2` and the in-byte shift is `(CX & 3) << 1`. The clip word is the second and third bytes of `pad_0004`. The gate saves `CX`, `DX`, and `ES`.

`_move_cursor` in `platform.c`, called from `FUN_1000_5669`.

- `void cdecl move_cursor(unsigned short cx, unsigned short dx)`
- `CX` is the byte column and the low byte of `DX` is the scanline. `text_cursor` at DS:A293 becomes `0x3F01 + CX + DL * 0x54`. The gate saves `BX` and `ES`. `exec_script` command `05` adds 4 to the column before the call.

`_draw_speaker_mark` in `platform.c`, called from `FUN_1000_5678`.

- `void cdecl draw_speaker_mark(void)`
- The low two bits of `speaker` clear, and the mark stays unpainted. Otherwise the sprite at DS:0133 is painted at origin `0x3F37`, pixel X `0x21`, scanline 0. `cdecl_gate` has no argument. `draw_hud` reads nothing back.

`_poll_key` in `ship.c`, called from `FUN_1000_17c1`.

- `unsigned char cdecl poll_key(void)`
- Reads through `platform_key`. Insert and Delete, and a zero ASCII byte, return the scancode with bit 7 set. Key `0x86` and Ctrl-D are swallowed. Ctrl-S toggles `speaker` with 3. The Ctrl-C that lands on 2 returns `0x85` and leaves `ctrl_c_count` at 2. Ctrl-F toggles `font_pointer` between `0x28CD` and `0x311D`. Ctrl-P toggles `palette` and calls `set_palette`. Those keys continue the poll. Any other key clears `ctrl_c_count` and returns.
- `cdecl_gate` has no argument. `_fill_key_ring` returns when the byte is 0.

`_fill_key_ring` in `ship.c`, called from `FUN_1000_178f`.

- `void cdecl fill_key_ring(void)`
- Polls until `poll_key` returns 0. Each key is stored at `key_write`. The pointer increments, and `0x00ED` wraps to `0x00E5`. When the incremented pointer equals `key_read`, the key is dropped and `sound_beep` is set to 2.
- `cdecl_gate` has no argument. `play_game` and `FUN_1000_5d22` read nothing back.

`_end_two_player_sides` in `ship.c`, called from `FUN_1000_16e9`.

- `void cdecl end_two_player_sides(void)`
- `player_count` must be 2, and `side_end[0]` or `side_end[1]` must be nonzero. Then `side_end[2]` and `side_end[3]` become 3. The first two bytes stay as they were.
- `cdecl_gate` has no argument. `FUN_1000_15d2` reads nothing back.

`_add_energy_score` in `ship.c`, called from `FUN_1000_1696`.

- `void cdecl add_energy_score(void)`
- Each side adds `round(ship_energy / 100)` for ships whose flag bit 7 is set, plus `round(base_energy / 10)`. A remainder of 50 or 5 rounds up. The word is added to `side_score` and wraps. The eight records ahead of the ships stay.
- `cdecl_gate` has no argument. `FUN_1000_15d2` reads nothing back.

`_add_score_div100` in `ship.c`, called from `FUN_1000_2ed4`.

- `void cdecl add_score_div100(unsigned char side, unsigned short amount)`
- `BL` is the side and `AX` is the amount. A side of 4 or more returns. `BH` is ignored. The amount is divided by 100, and a remainder of 50 rounds up. The word is added to `side_score` and wraps.
- The gate saves `CX` and `DX`. `FUN_1000_2ba7` loops on `CX` after `FUN_1000_2be8`. Callers read nothing else back.

`_hit_base` in `ship.c`, called from `FUN_1000_2be8`.

- `void cdecl hit_base(BASE *base, SHIP *ship, unsigned short distance)`
- `SI` is the base and `DI` is the ship. `AX` is the distance. A distance above `0xA0` returns. Otherwise `base_hud` bit 7 is set, and a shot below 4 returns. A base whose side equals `local_side` stores `0x00EE` in `sound_list`. The ship's own side scores `0x1388` through `_add_score_div100`. The shot becomes 3. Base energy loses `0x1F4`, and a difference with the high bit set is stored as 0.
- The gate saves `CX`. `SI` and `DI` stay. `FUN_1000_2ba7` reads nothing else back.

`_close_on_base` in `ship.c`, called from `FUN_1000_2c6d`.

- `void cdecl close_on_base(BASE *base, SHIP *ship, unsigned short distance)`
- `SI` is the base and `DI` is the ship. `AX` is the distance. A distance of `0x7D0` or more returns. A flag byte of `0x0C` or less drains the base when the distance is at most `0x3E8` and the flags are at least 2. The drain is `(flags - 2)` shifted left 3, then right once at `0x12C` and again at `0x1F4`. A larger flag byte sets `ship_byte_16` bit 0 and `base_hud` bits by distance. Below `0xFA` the charge goes through `_add_scaled_charge`. A charge below `0x96` is that amount. Otherwise the cooldown becomes `0x10`, the side scores `0x3E8`, the base loses `0x64`, and the charge is `0x1F4`. A difference with the high bit set is stored as 0.
- `SI` and `DI` stay. `FUN_1000_2c1e` has `CX` on the stack and reads nothing else back.

`_transfer_base_stock` in `ship.c`, called from `FUN_1000_2d70`.

- `void cdecl transfer_base_stock(BASE *base, SHIP *ship)`
- `SI` is the base and `DI` is the ship. The low 3 bits of `frame_count` nonzero only OR bit 2 into `byte_a29c`. Otherwise the byte is cleared. Ship energy at or below `0x2710` with base energy above `0x64` takes `0x32` from the base and adds `0x1F4` to the ship. Otherwise bit 0 is set. In that case ship energy at or above `0x3A98` and base energy in `[0x19, 0x4E20)` moves `0x64` onto the base, takes `0x3E8` from the ship, and increments a base torpedo stock of `0x63` or less. A ship with fewer than 10 torpedoes takes one from a nonzero base stock, or bit 1 is set. Frame bit 3 skips the mines. Otherwise a ship with fewer than 5 mines takes one, or bit 2 is set. The compare of the byte with 7 falls through.
- `SI` and `DI` stay. `FUN_1000_2cfa` sets the carry and reads nothing else back.

`_reach_base` in `ship.c`, called from `FUN_1000_2cfa`.

- `void cdecl reach_base(BASE *base, SHIP *ship, unsigned short distance)`
- `SI` is the base and `DI` is the ship. `AX` is the distance. Flag bit 7 clear returns. A `base_alive` other than 4 stores `ship_pending_charge` `0xC350` when the distance is at most `0xFA`. Alive 4 returns above `0xA0`, and above `0x5F` when `ship_formation` is nonzero. Otherwise flag bit 2 is set. A seek nibble of 4 becomes seek `0x80` and counts as nibble 0. While flag bit 6 is clear, a distance below `0x3C` stores impulse `0x11` when that byte is 0. A distance of `0x3C` or more sets bit 6, and nibble 0 clears the impulse, stores seek 7, and copies `ship_own_side` into `ship_fire_control`. The dock path clears `ship_damage`, clears `base_hud` bit 7, and calls `_transfer_base_stock`.
- `SI` and `DI` stay. `FUN_1000_2c1e` has `CX` on the stack and reads nothing else back.

`_approach_bases` in `ship.c`, called from `FUN_1000_2c1e`.

- `void cdecl approach_bases(void)`
- `DI` walks the 16 ships. A flag byte of 0 skips the ship. Any other flag byte clears bit 2, then the four bases are walked. A base whose alive byte is 0 is skipped. A different team measures at shift 4 and calls `_close_on_base`. The same team measures at shift 0 and calls `_reach_base`. Bit 6 is then cleared unless bits 7 and 2 are both set.
- `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

`_cancel_close_shots` in `ship.c`, called from `FUN_1000_2f24`.

- `void cdecl cancel_close_shots(SHIP *self, SHIP *other)`
- `SI` is one ship and `DI` is the other. Both shot bytes must be in `3..0x7F`. The shot position at `ship_shot` is measured at shift 1. A distance above `0x5A` leaves both shots. Otherwise a shot of 4 or more is stored as 3. A shot of 3 stays 3.
- The gate saves `CX`. `FUN_1000_2ef3` loops on it. `SI` and `DI` stay. The caller reads nothing else back.

`_cancel_shots_between_sides` in `ship.c`, called from `FUN_1000_2ef3`.

- `void cdecl cancel_shots_between_sides(void)`
- Side 0 is paired with sides 1 through 3, side 1 with sides 2 and 3, and side 2 with side 3. Each pair calls `_cancel_close_shots`. A zero flag is still compared.
- `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

`_resolve_shot_hit` in `ship.c`, called from `FUN_1000_2e3d`.

- `void cdecl resolve_shot_hit(SHIP *shooter, SHIP *target)`
- `SI` is the shooter and `DI` is the target. Flag bits `0x44` and the same team return before the distance. The shot is measured at shift 2. Bit 7 sets `ship_byte_16` bit 5 within `0x258`, and inside `0x1C2` charges 5 times the gap from `0x1EA`. Bit 6 makes that 7 times the gap plus `0x19`. A nibble below 4 charges nothing. Any other shot sets bit 1 when the teams differ and the distance is within `0x258`. Inside `0x8C` the charge is the shot times 8 times the gap from `0xC8`, plus `0x96`. A shot of 4 or more with flag bits `0x44` returns. Otherwise that shot becomes 3 and the factor is `0x41`. The multiply keeps the old shot and the low 16 bits. `_add_scaled_charge` charges the target. The amount it returns scores the shooter's own side.
- `FUN_1000_2e02` has `CX` on the stack. `SI` and `DI` stay. The caller reads nothing else back.

`_walk_shots` in `ship.c`, called from `FUN_1000_2e02`.

- `void cdecl walk_shots(void)`
- `SI` walks the 16 ships. A shot byte of 0 skips that ship. Otherwise `DI` walks the same 16. Flag bit 7 clear skips a target, and so does the shooter itself. A nonzero `ship_byte_34` and the same team also skip. Every other target is passed to `_resolve_shot_hit`. A shot that changes is what the later targets see.
- `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

`_reject_near_base` in `planet.c`, called from `FUN_1000_4217`.

- `unsigned short cdecl reject_near_base(POS *self, unsigned short radius, unsigned short limit, unsigned short *rejected)`
- `SI` is the position. `BP` is the base radius and `DX` is the multi-plane limit. Mode bit 2 measures the record at DS:0100 with shift 5 and rejects a distance at or above `DX`. A radius of `0x157C` then becomes `0x1F4` for the base tests. The four bases are measured at shift 4. `SI` itself and an energy word of 0 are skipped. A distance below the radius rejects. `AX` is the last measured distance. With bit 2 clear and no live base, `AX` is 0. The gate leaves the caller's `BP` alone. `CX` stays. `SI` stays.

`_fill_extra_record` in `planet.c`, called from `FUN_1000_4312`.

- `void cdecl fill_extra_record(SHIP *record)`
- `SI` is one extra record. The first random's low 3 bits of 0 store flag `0x82`. Any other value draws again and stores `0x80` or `0x81`. X and Y are redrawn while `_reject_near_base` carries, with radius `0x32` and limit `0x1388`. Heading is the next low byte. Impulse is the next low 3 bits plus 5, and another 5 when the flag is `0x82`. Energy is the next low byte plus `0x64`. Mode bit 2 stores a plane below `galaxy_levels`. The gate saves `CX`. `SI` stays.

`_cap_weapons_cooldown` in `ship.c`, called from `FUN_1000_37a1`.

- `void cdecl cap_weapons_cooldown(SHIP *ship)`
- `DI` is the ship. A weapons cooldown above `0x0C` is stored as `0x0C`. `0` and `0x0C` stay. The gate saves `BX`. `FUN_1000_36b5` passes that register to the next ship. `SI` and `DI` stay. `CX` is on the stack at that call.

`_walk_base_shots` in `ship.c`, called from `FUN_1000_2ba7`.

- `void cdecl walk_base_shots(void)`
- `SI` walks the four bases. `DI` walks the 16 ships. Flag bit 7, a different team, a nonzero shot, and a live base call `_hit_base`. The shot at `ship_shot` is measured against the base at shift 1. The first base sees the original shot. A later base sees the shot after that store.
- `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

`_sweep_ship_mines` in `ship.c`, called from `FUN_1000_30ec`.

- `void cdecl sweep_ship_mines(void)`
- `DI` walks the 16 ships. Flag bit 7 calls `_sweep_mines`. A clear bit skips that ship.
- `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

`_sweep_mines` in `ship.c`, called from `FUN_1000_3109`.

- `void cdecl sweep_mines(SHIP *ship)`
- `DI` is the ship. `team_tag` starts at 0 and ends at 4. Eighty mine slots are walked. An empty slot, a ship whose flag bit 7 is clear, or a distance of at least `0x258` calls `_decay_impulse`. A same-team mine does not. Inside `0x64`, with the same owner side, a nonzero `ship_byte_2a`, and get-mine bit 0, fewer than 5 mines clears the slot and gains one mine. Holding 5 stores get-mine as 0. A different team sets byte `0x16` bit 2. Above `0x104` it decays. At `0x104` or below, a lifetime above 2 becomes 2. Lifetime 1 with flag bits `0x44` clear decrements `ship_byte_2a`, and a result with bit 7 set is stored as 0 and charges `0x1388`. The impulse low nibble, or `0x14` when that nibble is above 10, is shifted left 6 and added to `0xC8`. Both scores use `mine_side` and the amount `_add_scaled_charge` returns.
- `cdecl_gate` passes `DI`. `CX` is on the stack. `DI` stays. `FUN_1000_30ec` reads nothing else back.

`_decay_impulse` in `ship.c`, called from `FUN_1000_31d1`.

- `void cdecl decay_impulse(SHIP *ship)`
- `DI` is the ship. A seek whose low 5 bits are nonzero returns. Byte `0x16` bit 2 clear returns. `ship_byte_2a` of 0, 1, or 2 returns, and `0xFF` continues. An impulse low nibble of 0 through 6 returns. Otherwise the whole impulse byte decrements by one.
- `cdecl_gate` passes `DI`. `CX` is on the stack. `SI` stays. `FUN_1000_3109` reads nothing else back.

`_mark_planet_contact` in `ship.c`, called from `FUN_1000_32e5`.

- `void cdecl mark_planet_contact(PLANET *planet, SHIP *ship, unsigned short distance)`
- `SI` is the planet and `DI` is the ship. `AX` is the distance. A distance above `0xFA0` returns. A zero `team_tag` AND `planet_type` ORs `0x10` into `ship_byte_28` and returns. A distance above `0xBB8` returns. Otherwise the low nibble selects `0x04`, `0x01`, `0x08`, `0x80`, `0x02`, `0x40`, or `0x20`. Nibbles 0 and 8 through 15 select 0. That byte is ORed in.
- The gate passes `AX`, `DI`, and `SI`. `CX` is on the stack. `BX`, `AX`, and the flags are dead. `SI` and `DI` stay.

`_planet_team_flag` in `ship.c`, called from `FUN_1000_3f57`.

- `unsigned short cdecl planet_team_flag(SHIP *ship, PLANET *planet)`
- `SI` is the ship and `DI` is the planet. A nonzero `planet_lifetime` returns 1. Owner `0xFF` returns 0. Otherwise 0 means `ship_team` equals `planet_byte_0a`. Callers test ZF with `JNZ`, so 0 sets ZF.
- The gate saves `BX`. `FUN_1000_3247` indexes with it. `_dispatch_seek` calls the C function. `SI` and `DI` stay.

`_meet_ships_between_sides` in `ship.c`, called from `FUN_1000_2f65`.

- `void cdecl meet_ships_between_sides(void)`
- `SI` starts at the ships and `DI` starts one side later. The outer count is 12, then 8, then 4. A later flag byte of 0 skips that ship. Each live later ship meets the four earlier ships through `_meet_ships`. An earlier flag of 0 still makes that call. Ships on one side are not paired.
- `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

`_meet_ships` in `ship.c`, called from `FUN_1000_2f9d`.

- `void cdecl meet_ships(SHIP *self, SHIP *other)`
- `SI` and `DI` are the two ships. A zero flag on `SI` returns. Otherwise the ships are measured at shift 3. A distance above `0x7D0` returns. The same team returns above `0x12C`, unless both team bytes are `0x20` and `DI` flag bits `0x44` are clear. Both weapon bytes are stored as 2. `DI`'s impulse nibble above 6 is decremented twice. Different teams call `_bump_close_ships`. `DI` is marked, then `SI`. The limit is `0x7D0`, or `0x3E8` when that ship's energy is at most `0x9C40`, the other shot's high nibble is 0, and the other flag has bit `0x10`. Inside the limit, byte `0x16` gains bit 6. A living flag stores a greater byte whose low bits are 1, 2, or 3 by half and quarter of the limit.
- `cdecl_gate` passes `SI` and `DI`. `FUN_1000_2f65` has `CX` on the stack. `SI` and `DI` stay.

`_bump_close_ships` in `ship.c`, called from `FUN_1000_3066`.

- `void cdecl bump_close_ships(SHIP *source, SHIP *other, unsigned short amount)`
- `SI` and `DI` are the two ships. `AX` is the distance. Two is added, and a sum above `0x9C4` returns. Each ship then scale-charges the other with that sum. A sum above `0x78` returns. Otherwise both weapon bytes add 2, and each ship is charged its own energy shifted right 3.
- `FUN_1000_2f9d` reads the original distance back. `SI` and `DI` stay.

`_scale_hit_charge` in `ship.c`, called from `FUN_1000_30a4`.

- `void cdecl scale_hit_charge(SHIP *source, SHIP *target, unsigned short amount)`
- `SI` is the source ship and `DI` receives the charge. `AX` is the amount. A flag byte above `0x0C` returns. Otherwise that byte selects one of the 13 range words. A zero word returns. The charge is the square root of the low half of `AX` times `0x32`, times that word, divided by `AX`. `_add_scaled_charge` may shrink it, and the amount it returns scores the source side.
- `FUN_1000_3066` reads `AX` back. `DX` stays. `SI` and `DI` stay.

`_add_scaled_charge` in `trek.asm`, called from `_close_on_base`.

- `unsigned short cdecl add_scaled_charge(SHIP *ship, unsigned short amount)`
- Calls `FUN_1000_237b`. A nonzero `ship_byte_34` quarters the amount. Flag bit `0x20` with shot bit 7 clear divides by 3. The scaled amount is added to `ship_pending_charge` and is the return value.

`_bios_key` in `trek.asm`, called from `_platform_key`.

- `unsigned short cdecl bios_key(void)`
- AH=1 peeks. An empty buffer returns AX 0. AH=0 then consumes the key and returns it in AX.

`_call_lookup_key` in `trek.asm`, called from `_dispatch_ship_keys`.

- `void cdecl call_lookup_key(SHIP near *ship)`
- Puts the near pointer in SI and calls `FUN_1000_1884`. Saves BP, SI, and DI. `command_gate` pops one return and comes back here.

`_update_all_ships` in `ship.c`, called from `FUN_1000_1ee6`.

- `void cdecl update_all_ships(void)`
- Calls `walk_planets`, then `age_debris`, then `tick_mine_lifetimes`. Sides 0 through 3 then store `current_side` and update `ships[side << 2]`. `current_side` is 3 on return.
- `cdecl_gate` has no argument. `age_debris` and `tick_mine_lifetimes` are in this file.

`_walk_planets` in `planet.c`, called from `FUN_1000_22a2`.

- `void cdecl walk_planets(void)`
- The level starts at 0 and the body always runs once. It continues while the next level is still below `galaxy_levels`. Levels 3 and above share `planets[3]`.
- `byte_a280` starts clear on each level. A low nibble of 0 ages `planet_lifetime` when the low 7 bits of `frame_count` are clear. Reaching 0 sets `byte_a280` and scatters. A nibble of 1 through `0x0A` scatters while that byte is 1. Any other nibble calls `step_orbit` when `(frame_count + remaining) & 7` is 0, then decrements a nonzero lifetime. The remaining count includes the current record.
- A scatter nibble of 0 calls `relocate_planet`. Any other nibble ORs `planet_type` with `0x0F`. `cdecl_gate` has no argument.

`_next_random` in `rng.c`, called from `FUN_1000_437a`.

- `unsigned short cdecl next_random(void)`
- Mixes the low byte of `frame_count` with `rng_seed` and stores the new seed. The wrapper leaves that word in AX and restores BX, CX, DX, and ES.

`_distance_sqrt_index` in `distance.c`, called from `FUN_1000_2470`.

- `unsigned short cdecl distance_sqrt_index(unsigned short sum)`
- `sum` is the sum of squares in AX. AH comes back as the XLAT table number and AL as the index. The gate loads that CS table, leaves the root in AX with AH clear, and leaves BX as the table base. CX, DX, and ES stay.

`_toroidal_distance` in `distance.c`, called from `FUN_1000_23cc`.

- `unsigned short cdecl toroidal_distance(POS near *self, POS near *other, unsigned char shift)`
- `self` is SI and `other` is DI. Both are position records (`pos_x` at +1, `pos_y` at +3). `shift` is CL.
- Each axis takes the absolute wrapped delta on a `0x4000` torus, shifts it right by CL, and rejects the distance when the result exceeds a byte. The sum of the byte squares rejects on carry. Otherwise the root from `_distance_sqrt` is shifted left by CL.
- `0xFFFF` in AX means the reject path. The gate sets carry for that value and clears it for a usable distance. CX, SI, DI, and ES stay.

`_distance_or_far` in `distance.c`, called from `FUN_1000_23c4`.

- `unsigned short cdecl distance_or_far(POS near *self, POS near *other, unsigned char shift)`
- `self` is SI and `other` is DI. `shift` is CL. `pos_level` is the byte at +5.
- Different level bytes return `0xFFFE`. The same level returns `_toroidal_distance`.
- The gate sets carry when AX is `0xFFFE` or `0xFFFF` and clears it when AX is below `0xFFFE`. CX, SI, DI, and ES stay.

`_warp_ship` in `ship.c`, called from `gate_1000_1ccd`.

- `void cdecl warp_ship(SHIP near *ship)`
- The W command calls the command gate, then this function, then follows `ship_formation`.
- Clears seek bit 7. The desired impulse nibble becomes 11. The actual nibble becomes 11 when `ship_flags & 0x44` is set. The warp timer gains `0x0A` while it is `0x5A` or below, and becomes `0x64` above that.

## Command handlers

The key byte is matched by `FUN_1000_1884`. Handlers in `cmd_dispatch_tail` are reached while a message is being entered; flight keys are not.

| Key | Handler | What it receives |
| --- | --- | --- |
| `+` / `2Bh` | `LAB_1000_1beb` impulse up | SI: SHIP * [selected ship] |
| `D0h` | `LAB_1000_1beb` impulse up | SI: SHIP * [selected ship] |
| `-` / `2Dh` | `LAB_1000_1c00` impulse down | SI: SHIP * [selected ship] |
| `C8h` | `LAB_1000_1c00` impulse down | SI: SHIP * [selected ship] |
| `space` / `20h` | `LAB_1000_1c33` fire torpedo | SI: SHIP * [selected ship] |
| `C` / `43h` | `LAB_1000_1c17` cancel torpedo | SI: SHIP * [selected ship] |
| `M` / `4Dh` | `LAB_1000_1d2f` drop mine | SI: SHIP * [selected ship] |
| `P` / `50h` | `LAB_1000_1d97` forward phasers | SI: SHIP * [selected ship] |
| `A` / `41h` | `LAB_1000_1df8` aft phasers | SI: SHIP * [selected ship] |
| `S` / `53h` | `LAB_1000_1bb7` super shields | SI: SHIP * [selected ship] |
| `I` / `49h` | `LAB_1000_1cb5` invisible | SI: SHIP * [selected ship] |
| `V` / `56h` | `LAB_1000_1e54` visible | SI: SHIP * [selected ship] |
| `Z` / `5Ah` | `LAB_1000_1e62` destruct | SI: SHIP * [selected ship] |
| `D` / `44h` | `LAB_1000_1bc5` drop super shields | SI: SHIP * [selected ship] |
| `1` / `31h` | `LAB_1000_1a78` scan short | SI: SHIP * [selected ship] |
| `2` / `32h` | `LAB_1000_1a7c` scan medium | SI: SHIP * [selected ship] |
| `3` / `33h` | `LAB_1000_1a80` scan long | SI: SHIP * [selected ship] |
| `4` / `34h` | `LAB_1000_1a84` scan map | SI: SHIP * [selected ship] |
| `H` / `48h` | `LAB_1000_1b7f` drop homing device | SI: SHIP * [selected ship] |
| `W` / `57h` | `gate_1000_1ccd` warp | SI: SHIP * [selected ship] |
| `E` / `45h` | `LAB_1000_1d01` emergency stop | SI: SHIP * [selected ship] |
| `G` / `47h` | `LAB_1000_1c9f` get mine | SI: SHIP * [selected ship] |
| `F` / `46h` | `LAB_1000_1cad` flag planet | SI: SHIP * [selected ship] |
| `BBh` | `LAB_1000_1ad9` select ship 1 | SI: SHIP * [selected ship] |
| `BCh` | `LAB_1000_1add` select ship 2 | SI: SHIP * [selected ship] |
| `BDh` | `LAB_1000_1ae1` select ship 3 | SI: SHIP * [selected ship] |
| `BEh` | `LAB_1000_1ae5` select ship 4 | SI: SHIP * [selected ship] |
| `BFh` | `LAB_1000_1ba5` select enemy | SI: SHIP * [selected ship] |
| `C3h` | `FUN_1000_1b78` base view | SI: SHIP * [selected ship] |
| `C4h` | `LAB_1000_1bb0` change ship id | SI: SHIP * [selected ship] |
| `D2h` | `LAB_1000_1bdf` turn counterclockwise | SI: SHIP * [selected ship] |
| `CBh` | `LAB_1000_1bdf` turn counterclockwise | SI: SHIP * [selected ship] |
| `D3h` | `LAB_1000_1bd3` turn clockwise | SI: SHIP * [selected ship] |
| `CDh` | `LAB_1000_1bd3` turn clockwise | SI: SHIP * [selected ship] |
| `85h` | `LAB_1000_1e7d` set side bit 0 | SI: SHIP * [selected ship] |
| `86h` | `LAB_1000_1e8c` mark game over | SI: SHIP * [selected ship] |
| `09h` | `LAB_1000_1a71` message window | SI: SHIP * [selected ship]; DI: pointer |
| `AEh` | `LAB_1000_1afd` seek type 0 | SI: SHIP * [selected ship] |
| `9Eh` | `LAB_1000_1b01` seek type 1 | SI: SHIP * [selected ship] |
| `92h` | `LAB_1000_1b05` seek type 2 | SI: SHIP * [selected ship] |
| `B2h` | `LAB_1000_1b09` seek type 3 | SI: SHIP * [selected ship] |
| `A0h` | `LAB_1000_1b0d` seek type 4 | SI: SHIP * [selected ship] |
| `97h` | `LAB_1000_1b11` seek type 5 | SI: SHIP * [selected ship] |
| `B0h` | `LAB_1000_1b15` seek type 6 | SI: SHIP * [selected ship] |
| `9Fh` | `LAB_1000_1b19` seek type 7 | SI: SHIP * [selected ship] |
| `AFh` | `LAB_1000_1b1d` seek type 8 | SI: SHIP * [selected ship] |
| `94h` | `LAB_1000_1b21` seek type 9 | SI: SHIP * [selected ship] |
| `ADh` | `LAB_1000_1b25` seek type 10 | SI: SHIP * [selected ship] |
| `90h` | `LAB_1000_1b29` seek type 11 | SI: SHIP * [selected ship] |
| `A2h` | `LAB_1000_1b2d` seek type 12 | SI: SHIP * [selected ship] |
| `A3h` | `LAB_1000_1b31` seek type 13 | SI: SHIP * [selected ship] |
| `E8h` | `LAB_1000_1b39` seek own ship | SI: SHIP * [selected ship] |
| `E9h` | `LAB_1000_1b3d` seek own ship | SI: SHIP * [selected ship] |
| `EAh` | `LAB_1000_1b41` seek own ship | SI: SHIP * [selected ship] |
| `EBh` | `LAB_1000_1b45` seek own ship | SI: SHIP * [selected ship] |
| `F0h` | `LAB_1000_1b35` seek mini-base | SI: SHIP * [selected ship] |
| `1Bh` | `LAB_1000_1aa7` pause this ship | SI: SHIP * [selected ship] |

## Procedures

306 procedures. Address order follows the `1000:` comments in `small/trek.asm`.

### `1000:0018` `start` — start

- args: none
- calls: `FUN_1000_0113`, `FUN_1000_0baf`, `FUN_1000_a800`, `FUN_1000_a93e`, `FUN_1000_0585`, `FUN_1000_0b45`, `FUN_1000_0c7c`, `FUN_1000_6980` (+10 more)

### `1000:0113` `FUN_1000_0113` — check_dos_and_memory

- args: BP
- calls: `FUN_1000_0158`
- only called from `start`

### `1000:0158` `FUN_1000_0158` — puts_dos

- args: SI: DS bytes
- only called from `FUN_1000_0113`

### `1000:0166` `FUN_1000_0166` — primary_menu

- args: none
- calls: `FUN_1000_0c7c`, `FUN_1000_6980`, `FUN_1000_0393`, `print_inline`, `FUN_1000_07ef`, `FUN_1000_5577`, `FUN_1000_580c`, `FUN_1000_0bee` (+5 more)

### `1000:0393` `FUN_1000_0393` — menu_row_from_index

- args: none
- only called from `FUN_1000_0166`

### `1000:0496` `FUN_1000_0496` — quit_to_dos

- args: none
- calls: `FUN_1000_5e7f`

### `1000:04cd` `FUN_1000_04cd` — edit_initials

- args: none
- calls: `print_inline`, `FUN_1000_0562`, `FUN_1000_0b45`, `FUN_1000_0c7c`, `FUN_1000_6980`, `FUN_1000_0393`, `FUN_1000_07ef`, `FUN_1000_5577` (+5 more)

### `1000:0562` `FUN_1000_0562` — print_initials

- args: none
- calls: `FUN_1000_5577`
- called from `FUN_1000_0166`, `FUN_1000_04cd`

### `1000:0585` `FUN_1000_0585` — find_com_port

- args: none
- called from `start`, `FUN_1000_08c8`

### `1000:07ef` `FUN_1000_07ef` — print_speed_name

- args: AL
- calls: `print_inline`
- called from `FUN_1000_0166`, `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:0830` `FUN_1000_0830` — print_game_mode

- args: none
- calls: `print_inline`
- called from `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:0882` `FUN_1000_0882` — print_handicap

- args: AL
- calls: `print_inline`
- called from `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:08c8` `FUN_1000_08c8`

- args: none
- calls: `print_inline`, `FUN_1000_0830`, `FUN_1000_0882`, `FUN_1000_0c6a`, `FUN_1000_5577`, `FUN_1000_0c52`, `FUN_1000_07ef`, `FUN_1000_580c` (+7 more)

### `1000:0b07` `FUN_1000_0b07` — key_is_down

- args: AL
- returns: flags ZF
- called from `FUN_1000_0166`, `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:0b0e` `FUN_1000_0b0e` — key_is_up

- args: AL
- returns: flags ZF
- called from `FUN_1000_0166`, `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:0b15` `FUN_1000_0b15` — toggle_player_count

- args: none
- called from `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:0b28` `FUN_1000_0b28` — cycle_computer_count

- args: none
- only called from `FUN_1000_08c8`

### `1000:0b45` `FUN_1000_0b45` — poll_key

- args: none
- returns: AL, flags ZF
- calls: `FUN_1000_0baf`
- called from 14 places

### `1000:0baf` `FUN_1000_0baf` — set_palette

- args: none
- calls: `_set_palette`
- called from `start`, `FUN_1000_0b45`
- Saves AX and BX around _set_palette. The C function reads game.palette and calls INT 10h AH=0Bh, BH=1. `_poll_key` calls `_set_palette` directly.

### `1000:0bbe` `FUN_1000_0bbe`

- args: none
- calls: `print_inline`
- called from `FUN_1000_0585`, `FUN_1000_08c8`

### `1000:0bee` `FUN_1000_0bee`

- args: AL
- calls: `print_inline`
- only called from `FUN_1000_0166`

### `1000:0c4c` `FUN_1000_0c4c` — serial_cli_call

- args: none
- calls: `FUN_1000_5f7b`
- called from `FUN_1000_0d60`, `FUN_1000_59a0`

### `1000:0c52` `FUN_1000_0c52` — print_al_hex

- args: SI: DS bytes; AL
- calls: `thunk_FUN_1000_5577`, `FUN_1000_5e7f`
- only called from `FUN_1000_08c8`

### `1000:0c5f` `thunk_FUN_1000_5577`

- args: SI: DS bytes; AL
- calls: `FUN_1000_5e7f`
- only called from `FUN_1000_0c52`

### `1000:0c6a` `FUN_1000_0c6a` — print_baud

- args: none
- calls: `FUN_1000_580c`
- called from `FUN_1000_0166`, `FUN_1000_08c8`

### `1000:0c7c` `FUN_1000_0c7c` — reload_pic_mask

- args: none
- only called from `FUN_1000_0166`
- Small-model stub. Reloads port 21h from DS:[pic_mask] and returns.

### `1000:0d60` `FUN_1000_0d60` — apply_serial_if_dirty

- args: none
- calls: `FUN_1000_5dd6`
- only called from `FUN_1000_0562`

### `1000:0dbd` `FUN_1000_0dbd` — draw_terminal_screen

- args: none
- calls: `FUN_1000_0e91`, `print_encoded`, `FUN_1000_0f5c`
- only called from `FUN_1000_0d60`

### `1000:0e70` `print_encoded` — print_encoded

- args: none
- calls: `decode_script_byte`, `FUN_1000_0e91`
- called from `FUN_1000_0dbd`, `FUN_1000_0f85`
- Pops the return address and prints the ciphered CS string. A decoded 0 jumps to the byte after the terminator.

### `1000:0e91` `FUN_1000_0e91` — terminal_putc

- args: BX: terminal cursor (column +0, row +1, limit +2, video word +3); AL
- calls: `FUN_1000_0f5c`, `FUN_1000_0f40`, `FUN_1000_0efb`, `FUN_1000_11eb`
- called from `FUN_1000_0d60`, `FUN_1000_0dbd`, `print_encoded`
- BX is the terminal cursor, not a ship. +0 is the column, +1 the row, +2 the row limit, and the word at +3 is the CGA offset.

### `1000:0efb` `FUN_1000_0efb`

- args: BX: terminal cursor (column +0, row +1, limit +2, video word +3)
- only called from `FUN_1000_0e91`
- BX is the terminal cursor. The word at +3 is the CGA row offset used to scroll video memory.

### `1000:0f40` `FUN_1000_0f40`

- args: BX: terminal cursor (column +0, row +1, limit +2, video word +3)
- returns: DI
- called from `FUN_1000_0e91`, `FUN_1000_0f5c`
- BX is the terminal cursor. DI comes back as the CGA offset of that column and row.

### `1000:0f5c` `FUN_1000_0f5c`

- args: BX
- calls: `FUN_1000_0f40`
- called from `FUN_1000_0dbd`, `FUN_1000_0e91`

### `1000:0f85` `FUN_1000_0f85`

- args: none
- calls: `FUN_1000_5ed7`, `print_encoded`
- only called from `FUN_1000_0d60`

### `1000:11eb` `FUN_1000_11eb`

- args: SI: DS bytes; DI: bytes (ES:DI); AL
- only called from `FUN_1000_0e91`

### `1000:1220` `FUN_1000_1220`

- args: DI: DS bytes
- calls: `print_inline`, `FUN_1000_140e`, `FUN_1000_59a0`
- only called from `FUN_1000_1473`

### `1000:140e` `FUN_1000_140e`

- args: AL
- calls: `print_inline`
- only called from `FUN_1000_1220`

### `1000:1449` `FUN_1000_1449`

- args: AX
- calls: `FUN_1000_5577`
- only called from `FUN_1000_1473`

### `1000:1473` `FUN_1000_1473` — play_game

- args: none
- calls: `FUN_1000_1220`, `print_inline`, `FUN_1000_5577`, `FUN_1000_1449`, `FUN_1000_3fd1`, `FUN_1000_5fa0`, `BX`, `FUN_1000_1759` (+12 more)

### `1000:15b4` `FUN_1000_15b4` — send_command_packet

- args: DI: DS bytes
- calls: `FUN_1000_634b`, `FUN_1000_5d22`
- only called from `FUN_1000_1473`

### `1000:15d2` `FUN_1000_15d2` — check_game_over

- args: DI: DS bytes
- calls: `FUN_1000_16e9`, `FUN_1000_1b78`, `FUN_1000_1696`, `FUN_1000_4530`, `FUN_1000_5102`, `FUN_1000_6acb`, `print_inline`, `FUN_1000_ac56` (+15 more)
- only called from `FUN_1000_1473`

### `1000:1696` `FUN_1000_1696` — add_energy_score

- args: none
- only called from `FUN_1000_15d2`
- The body is `_add_energy_score`. Each side adds `round(ship_energy / 100)` for ships whose flag bit 7 is set, plus `round(base_energy / 10)`. A remainder of 50 or 5 rounds up. The word is added to `side_score` and wraps. The eight records ahead of the ships stay. `cdecl_gate` has no argument. The caller reads nothing back.

### `1000:16e9` `FUN_1000_16e9` — end_two_player_sides

- args: none
- only called from `FUN_1000_15d2`
- The body is `_end_two_player_sides`. `player_count` must be 2, and `side_end[0]` or `side_end[1]` must be nonzero. Then `side_end[2]` and `side_end[3]` become 3. The first two bytes stay as they were. `cdecl_gate` has no argument. The caller reads nothing back.

### `1000:16fe` `FUN_1000_16fe` — update_pause

- args: none
- only called from `FUN_1000_1473`
- The body is `_update_pause`. A zero mask clears `pause_delay`. Bit 7 clear arms the mask with `0x8F` when the delay is 0, and otherwise decrements the delay. Bit 7 set clears a side bit when `side_end` is nonzero or the first id letter is `m`. A zero low nibble stores the mask as 0. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:1759` `FUN_1000_1759` — drain_key_ring

- args: none
- only called from `FUN_1000_1473`
- The body is `_drain_key_ring`. Up to four nonzero keys move from the ring at `0x00E5` into `key_packet`. The read pointer wraps from `0x00ED` to `0x00E5`. An empty ring or a zero key fills the remaining packet bytes with `0`, or with `0x86` when `clock_enable` is 0. A zero key is consumed first. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:178f` `FUN_1000_178f` — fill_key_ring

- args: none
- called from `FUN_1000_1473`, `FUN_1000_5d22`
- The body is `_fill_key_ring`. It polls until `poll_key` returns 0. Each key is stored at `key_write`. The pointer increments, and `0x00ED` wraps to `0x00E5`. When the incremented pointer equals `key_read`, the key is dropped and `sound_beep` is set to 2. `cdecl_gate` has no argument. The callers read nothing back.

### `1000:17c1` `FUN_1000_17c1` — poll_key

- args: none
- returns: AL
- only called from `FUN_1000_178f`
- The body is `_poll_key`. It reads through `_platform_key`, which calls `_bios_key`. Insert and Delete, and a zero ASCII byte, return the scancode with bit 7 set. Key `0x86` and Ctrl-D are swallowed. Ctrl-S toggles the speaker. The second Ctrl-C returns `0x85`. Ctrl-F toggles the font. Ctrl-P toggles the palette and calls `set_palette`. `cdecl_gate` has no argument. `_fill_key_ring` returns when the byte is 0.

### `1000:1837` `FUN_1000_1837` — dispatch_ship_keys

- args: SI: SHIP *
- only called from `FUN_1000_1473`
- The body is `_dispatch_ship_keys`. A side flag with bit `0x10` keeps SI. Otherwise the flag selects the ship, and a zero `ship_flags` calls `set_base_view`. The offset is stored at `selected_ship`. Up to four keys from each 5-byte group in `pad_a212` go to `_call_lookup_key`. A zero key ends the group. The ship is reloaded from `selected_ship` after each key. `current_side` is 4 on return. `cdecl_gate` pushes SI and pops the copy into CX. `play_game` reads nothing back.

### `1000:1884` `FUN_1000_1884` — lookup_key

- args: none
- called from `_call_lookup_key`
- The body is `_lookup_key`. `current_side` selects the edit line. A nonzero first byte edits it and a clear result returns. Carry scans `cmd_dispatch_tail` with the raw key. An idle line scans `cmd_dispatch` with the uppercased key. The gate sets DI. A match jumps to the handler. A zero table byte jumps to `FUN_1000_1a68`. The body calls `_edit_message_line` and `_to_upper`.

### `1000:1970` `FUN_1000_1970` — to_upper

- The asm label is gone.
- args: AL
- returns: AL
- `_lookup_key` calls the C function directly.
- The body is `_to_upper`. A byte from `'a'` through `'z'` is masked with `0x5F`. The gate saves BX and passes AX. AL comes back as the result. The label stays.

### `1000:197b` `FUN_1000_197b` — tick_message_countdown

- args: none
- only called from `FUN_1000_1473`
- The body is `_tick_message_countdown`. A countdown of 0 returns. Any other value decrements. Reaching 0 scrolls the queue, and a nonzero first byte stores `0x14` back. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`. The body calls `_scroll_message_queue`.

### `1000:1998` `FUN_1000_1998` — edit_message_line

- The asm label is gone.
- args: DI: pointer (+1 byte, +2 byte, +3 byte, +1 byte, +1 byte)
- returns: AL, flags CF
- `_lookup_key` calls the C function directly.
- The body is `_edit_message_line`. `line[1]` is the length and the text starts at `line[2]`. CR, or a length that reaches `0x16`, commits. Backspace clears the byte after the last character. A byte below `0x20` or above `0x7E` sets carry. The gate passes DI and leaves that register. It reloads AL from `message_char`. A return of 1 sets carry. The body calls `_scroll_message_queue`. The label stays.

### `1000:1a4d` `FUN_1000_1a4d` — scroll_message_queue

- The asm label is gone.
- args: none
- `_edit_message_line` and `_tick_message_countdown` call the C function directly.
- The body is `_scroll_message_queue`. Lines 1, 2, and 3 move onto lines 0, 1, and 2, and line 3 is cleared. The gate saves CX and ES. Borland keeps DI.

### `1000:1a68` `FUN_1000_1a68`

- args: none

### `1000:1a71` `LAB_1000_1a71` — message window

- args: SI: SHIP * [selected ship]; DI: pointer (byte at +0)
- reached from the command table, not by CALL

### `1000:1a78` `LAB_1000_1a78` — scan short

- args: SI: SHIP * [selected ship]
- reached from the command table, not by CALL

### `1000:1a7c` `LAB_1000_1a7c` — scan medium

- args: SI: SHIP * [selected ship]
- reached from the command table, not by CALL

### `1000:1a80` `LAB_1000_1a80` — scan long

- args: SI: SHIP * [selected ship]
- reached from the command table, not by CALL

### `1000:1a84` `LAB_1000_1a84` — scan map

- args: SI: SHIP * [selected ship]
- reached from the command table, not by CALL

### `1000:1a97` `FUN_1000_1a97` — store_if_local

- args: BX: pointer (+0 word); AX
- called from 7 places
- The body is `_store_if_local`. AX is stored through BX when `(current_side ^ local_side) & 3` is 0.

### `1000:1aa7` `LAB_1000_1aa7` — pause this ship

- args: SI: SHIP * [selected ship]
- reached from the command table, not by CALL

### `1000:1ad9` `LAB_1000_1ad9` — select ship 1

- args: SI: SHIP * [selected ship]
- calls: `FUN_1000_2a0c`, `FUN_1000_1ec1`
- reached from the command table, not by CALL

### `1000:1add` `LAB_1000_1add` — select ship 2

- args: SI: SHIP * [selected ship]
- calls: `FUN_1000_2a0c`, `FUN_1000_1ec1`
- reached from the command table, not by CALL

### `1000:1ae1` `LAB_1000_1ae1` — select ship 3

- args: SI: SHIP * [selected ship]
- calls: `FUN_1000_2a0c`, `FUN_1000_1ec1`
- reached from the command table, not by CALL

### `1000:1ae5` `LAB_1000_1ae5` — select ship 4

- args: SI: SHIP * [selected ship]
- calls: `FUN_1000_2a0c`, `FUN_1000_1ec1`
- reached from the command table, not by CALL

### `1000:1afd` `LAB_1000_1afd` — seek type 0

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b01` `LAB_1000_1b01` — seek type 1

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b05` `LAB_1000_1b05` — seek type 2

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b09` `LAB_1000_1b09` — seek type 3

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b0d` `LAB_1000_1b0d` — seek type 4

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b11` `LAB_1000_1b11` — seek type 5

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b15` `LAB_1000_1b15` — seek type 6

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b19` `LAB_1000_1b19` — seek type 7

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b1d` `LAB_1000_1b1d` — seek type 8

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b21` `LAB_1000_1b21` — seek type 9

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b25` `LAB_1000_1b25` — seek type 10

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b29` `LAB_1000_1b29` — seek type 11

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b2d` `LAB_1000_1b2d` — seek type 12

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b31` `LAB_1000_1b31` — seek type 13

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b35` `LAB_1000_1b35` — seek mini-base

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b39` `LAB_1000_1b39` — seek own ship

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b3d` `LAB_1000_1b3d` — seek own ship

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b41` `LAB_1000_1b41` — seek own ship

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b45` `LAB_1000_1b45` — seek own ship

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`
- reached from the command table, not by CALL

### `1000:1b47` `LAB_1000_1b47` — set_seek; set seek

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]; AL
- calls: `FUN_1000_1e92`, `FUN_1000_2a0c`

### `1000:1b78` `FUN_1000_1b78` — base view

- args: SI: SHIP * [selected ship]
- called from `FUN_1000_15d2`
- The body is `_set_base_view`. It ORs `0x10` into the current side's flag byte. The body calls `_side_flag_ptr`. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`. `_dispatch_ship_keys` calls the C function. Key `0xC3` also jumps here.

### `1000:1b7f` `LAB_1000_1b7f` — drop homing device

- args: SI: SHIP * (ship_own_side, ship_homing_level, ship_x, ship_homing_x, ship_y, ship_homing_y) [selected ship]
- calls: `FUN_1000_1e92`, `pick_ptr`
- reached from the command table, not by CALL

### `1000:1ba5` `LAB_1000_1ba5` — select enemy

- args: SI: SHIP * (ship_fire_control) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1bb0` `LAB_1000_1bb0` — change ship id

- args: SI: SHIP * [selected ship]
- calls: `FUN_1000_1ec1`
- reached from the command table, not by CALL

### `1000:1bb7` `LAB_1000_1bb7` — super shields

- args: SI: SHIP * (ship_flags, ship_formation) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1bc5` `LAB_1000_1bc5` — drop super shields

- args: SI: SHIP * (ship_flags, ship_formation) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1bd3` `LAB_1000_1bd3` — turn clockwise

- args: SI: SHIP * (ship_seek, ship_heading) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1bdf` `LAB_1000_1bdf` — turn counterclockwise

- args: SI: SHIP * (ship_seek, ship_heading) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1beb` `LAB_1000_1beb` — impulse up

- args: SI: SHIP * (ship_seek, ship_impulse) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1c00` `LAB_1000_1c00` — impulse down

- args: SI: SHIP * (ship_seek, ship_impulse, ship_warp) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1c17` `LAB_1000_1c17` — cancel torpedo

- args: SI: SHIP * (ship_shot, ship_formation) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1c33` `LAB_1000_1c33` — fire torpedo

- args: SI: SHIP * (ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_1c41`
- reached from the command table, not by CALL

### `1000:1c41` `FUN_1000_1c41`

- args: SI: SHIP * (ship_weapons_cooldown, ship_shot, ship_heading, ship_flags, ship_shot_heading, ship_torpedoes, ship_x, ship_shot_x)
- calls: `FUN_1000_1a97`
- only called from `LAB_1000_1c33`

### `1000:1c9f` `LAB_1000_1c9f` — get mine

- args: SI: SHIP * (ship_byte_2a, ship_get_mine) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1cad` `LAB_1000_1cad` — flag planet

- args: SI: SHIP * (ship_byte_29) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1cb5` `LAB_1000_1cb5` — invisible

- args: SI: SHIP * (ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `gate_1000_1cc3`
- reached from the command table, not by CALL

### `1000:1cc3` `gate_1000_1cc3` — arm_invisible gate

- args: SI: SHIP *
- calls: `_arm_invisible`
- only called from `LAB_1000_1cb5`
- Pushes SI as the cdecl argument to _arm_invisible and pops it into CX, so SI stays this ship for the formation link.

### `1000:1ccd` `gate_1000_1ccd` — warp gate; warp

- args: SI: SHIP * (ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `_warp_ship`
- reached from the command table, not by CALL
- Calls command_gate, pushes SI for _warp_ship, pops the argument into CX, then follows ship_formation. The gate stays the direct call.

### `1000:1d01` `LAB_1000_1d01` — emergency stop

- args: SI: SHIP * (ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_1d0f`
- reached from the command table, not by CALL

### `1000:1d0f` `FUN_1000_1d0f`

- args: SI: SHIP * (ship_impulse, ship_warp)
- calls: `FUN_1000_239b`
- only called from `LAB_1000_1d01`

### `1000:1d2f` `LAB_1000_1d2f` — drop mine

- args: SI: SHIP * (ship_get_mine, ship_weapons_cooldown, ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `pick_ptr`, `FUN_1000_1a97`
- reached from the command table, not by CALL

### `1000:1d64` `FUN_1000_1d64` — fill_mine_slot

- args: SI: MINE * (mine_lifetime, mine_x, mine_y, mine_level, mine_team, mine_side); DI: SHIP * (ship_mines, ship_x, ship_y, ship_plane, ship_team, ship_own_side)
- `LAB_1000_1d2f` branches into this label. That return leaves the drop-mine command. `_apply_energy_charge` calls `_fill_mine_slot` directly.
- The body is `_fill_mine_slot`. The first empty slot of 20 gets lifetime 0xFA and the ship position, plane, team, and own side, and `ship_mines` is decremented. A full array leaves `ship_mines` unchanged. `cdecl_gate` leaves SI as the mine array and DI as the ship.

### `1000:1d97` `LAB_1000_1d97` — forward phasers

- args: SI: SHIP * (ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_1da5`
- reached from the command table, not by CALL

### `1000:1da5` `FUN_1000_1da5`

- args: SI: SHIP * (ship_weapons_cooldown, ship_shot, ship_heading, ship_warp, ship_shot_heading, ship_x, ship_shot_x, ship_y)
- calls: `FUN_1000_239b`, `FUN_1000_1a97`
- only called from `LAB_1000_1d97`

### `1000:1df8` `LAB_1000_1df8` — aft phasers

- args: SI: SHIP * (ship_formation) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_1e06`
- reached from the command table, not by CALL

### `1000:1e06` `FUN_1000_1e06`

- args: SI: SHIP * (ship_weapons_cooldown, ship_shot, ship_heading, ship_shot_heading, ship_x, ship_shot_x, ship_y, ship_shot_y)
- calls: `FUN_1000_239b`, `FUN_1000_1a97`
- only called from `LAB_1000_1df8`

### `1000:1e54` `LAB_1000_1e54` — visible

- args: SI: SHIP * (ship_flags, ship_formation) [selected ship]
- calls: `FUN_1000_1e92`
- reached from the command table, not by CALL

### `1000:1e62` `LAB_1000_1e62` — destruct

- args: SI: SHIP * (ship_energy, ship_pending_charge) [selected ship]
- calls: `FUN_1000_1e92`, `FUN_1000_1a97`
- reached from the command table, not by CALL

### `1000:1e7d` `LAB_1000_1e7d` — set side bit 0

- args: SI: SHIP * [selected ship]
- calls: `pick_ptr`
- reached from the command table, not by CALL

### `1000:1e8c` `LAB_1000_1e8c` — mark game over

- args: SI: SHIP * [selected ship]
- reached from the command table, not by CALL

### `1000:1e92` `FUN_1000_1e92` — command_gate

- args: SI: SHIP * (ship_flags)
- calls: `FUN_1000_1ec1`, `FUN_1000_1a97`
- called from 21 places
- On refusal (ship not alive, a pause bit, or base view) it beeps and pops the return address, so the command body does not run and the walker returns to the dispatcher. Keep this the direct call in the walker.

### `1000:1ec1` `FUN_1000_1ec1` — side_flag_ptr

- args: none
- returns: BX
- called from `LAB_1000_1ae5`, `LAB_1000_1bb0`, `FUN_1000_1e92`
- BX comes back as `&game.side_flags[current_side & 3]` (`89D4h` plus the side). The body is `_side_flag_ptr`. `_dispatch_ship_keys` and `_set_base_view` call the C function. That byte is the side's flag, not a ship, base, mine, wreck, or planet.

### `1000:1ece` `pick_ptr` — pick_ptr

- args: none
- returns: BX
- called from 18 places
- Pops the return address, indexes the four CS words that follow the CALL by current_side, and returns 8 bytes past the CALL with that pointer in BX.

### `1000:1ee6` `FUN_1000_1ee6` — update_all_ships

- args: none
- calls: `_walk_planets`, `_age_debris`, `_tick_mine_lifetimes`, `_update_side_ships`
- only called from `FUN_1000_1473`
- The body is `_update_all_ships`. Sides 0 through 3 store `current_side` and pass that side's first ship. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:1f1c` `FUN_1000_1f1c` — update_side_ships

- The asm label is gone.
- args: DI: SHIP * (ship_flags)
- calls: `_charge_impulse_and_heal`, `_slew_impulse`, `_drain_invisibility`, `_enforce_damage`, `_apply_energy_charge`, `_spawn_ship`, `_spawn_debris`
- called from `_update_all_ships`
- The body is `_update_side_ships`. DI is the first of four ships. `byte_a295` counts the ones still alive. A nonzero `side_end` returns after the walk. End code 3 comes from `side_89d8` equal to 1. A zero alive-plus-stock sum stores end code 1. A nonzero end code wipes that side's own four records in the data image. `cdecl_gate` leaves DI as the first ship.

### `1000:2002` `FUN_1000_2002` — spawn_debris

- The asm label is gone.
- args: DI: SHIP * (ship_x, ship_y, ship_team, ship_plane)
- only called from `FUN_1000_1f1c`
- The body is `_spawn_debris`. The first empty wreck gets lifetime 0xC8, the ship position, ship_team, and ship_plane in wreck_level. `cdecl_gate` leaves DI as the ship.

### `1000:202f` `FUN_1000_202f` — age_debris

- The asm label is gone.
- args: none
- calls: `_checksum_stub`
- called from `_update_all_ships`
- The body is `_age_debris`. The low byte of `frame_count` must have its low 3 bits equal to 4. A lifetime that hits 0 calls the checksum stub. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:2055` `FUN_1000_2055` — charge_impulse_and_heal

- The asm label is gone.
- args: DI: SHIP * (ship_energy, ship_weapons_cooldown, ship_warp, ship_impulse, ship_flags, ship_damage)
- only called from `FUN_1000_1f1c`
- The body is `_charge_impulse_and_heal`. A side byte of exactly 1 stores energy 0. Otherwise the impulse nibble spends energy every fourth frame, flag bit 0x20 adds energy / 0x4B, and a slow ship heals one damage. The charge goes through `add_pending_charge`. `cdecl_gate` leaves DI as the ship.

### `1000:20e3` `FUN_1000_20e3` — enforce_damage

- The asm label is gone.
- args: DI: SHIP * (ship_damage, ship_flags, ship_seek, ship_weapons_cooldown, ship_byte_2a, ship_get_mine)
- only called from `FUN_1000_1f1c`
- The body is `_enforce_damage`. Damage of 8 or more clears ship_flags bits 0x30, 0x0C or more clears ship_seek, 0x10 or more sets ship_weapons_cooldown to 0x18, and 0x14 or more clears ship_byte_2a and ship_get_mine. `cdecl_gate` leaves DI as the ship.

### `1000:210a` `FUN_1000_210a` — apply_energy_charge

- The asm label is gone.
- args: DI: SHIP * (ship_pending_charge, ship_energy, ship_flags, ship_mines)
- calls: `_read_handicap`, `_fill_mine_slot`
- only called from `FUN_1000_1f1c`
- The body is `_apply_energy_charge`. Handicap 3 or more halves the pending charge. Flag bits `0x44` shift it further and floor energy at `0x2710`. Otherwise a charge that meets or passes the energy, after a possible +10, dumps the mines and replaces the flag byte. `cdecl_gate` leaves DI as the ship.

### `1000:218b` `FUN_1000_218b` — slew_impulse

- The asm label is gone.
- args: DI: SHIP * (ship_warp, ship_impulse, ship_heading, ship_impulse_wait)
- calls: `_slew_heading`, `_step_impulse`
- only called from `FUN_1000_1f1c`
- The body is `_slew_impulse`. Warp 0 pulls an impulse byte of `0xB0` or more down by `0x10`, then the actual nibble is stepped and ORed with the desired nibble. `cdecl_gate` leaves DI as the ship.

### `1000:21af` `FUN_1000_21af` — step_impulse

- The asm label is gone.
- args: DI: SHIP * (ship_impulse_wait); AL
- returns: BL
- only called from `FUN_1000_218b`
- The body is `_step_impulse`. AL is the impulse byte. BL comes back as the actual nibble. The gate restores BH so the caller can OR the desired nibble back in. A match clears `ship_impulse_wait`. The step that reaches a zero wait calls `add_pending_charge` with `2 * gap`.

### `1000:221e` `FUN_1000_221e` — slew_heading

- The asm label is gone.
- args: DI: SHIP * (ship_heading, ship_seek, ship_seek_distance)
- called from `FUN_1000_218b`. `_tend_extra_records` calls `_slew_heading`
- The body is `_slew_heading`. The high nibble is the desired heading. A close seek copies it into the low nibble. Otherwise the low nibble steps toward it by +1, +2, -2, or -1. `cdecl_gate` leaves DI as the ship.

### `1000:226c` `FUN_1000_226c` — drain_invisibility

- The asm label is gone.
- args: DI: SHIP * (ship_shot, ship_flags, ship_invisibility)
- calls: `_read_handicap`
- only called from `FUN_1000_1f1c`
- The body is `_drain_invisibility`. Even frames with no shot and flag bit `0x10` set count `ship_invisibility` down. Handicap 4 or more skips a frame whose low two bits are clear. Zero clears bit `0x10`. `cdecl_gate` leaves DI as the ship.

### `1000:22a2` `FUN_1000_22a2` — walk_planets

- args: none
- calls: `_planet_array_for_level`, `_next_random`, `_step_orbit`, `_relocate_planet`
- called from `_update_all_ships`
- The body is `_walk_planets`. The level starts at 0 and always runs once. `byte_a280` arms the scatter for nibbles 1 through `0x0A`. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:2310` `FUN_1000_2310`

- args: DI: PLANET *
- calls: `FUN_1000_429b`, `FUN_1000_4217`, `FUN_1000_41f0`
- called from `_relocate_planet`
- `_walk_planets` calls the adapter. The adapter passes the planet in DI and restores BP and SI. `FUN_1000_2310` stores `0x3E8` in BP and leaves SI on the planet.

### `1000:2343` `FUN_1000_2343` — tick_mine_lifetimes

- args: none
- called from `_update_all_ships`
- The body is `_tick_mine_lifetimes`. A lifetime of 1 clears and increments `base_mines`. A lifetime of 2 decrements on every call. A higher lifetime decrements when the low 3 bits of `frame_count` are clear. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:237b` `FUN_1000_237b`

- args: DI: SHIP * (ship_byte_34, ship_flags, ship_shot, ship_pending_charge, ship_damage); AX
- called from 6 places
- `_add_scaled_charge` calls this label. A nonzero `ship_byte_34` quarters `AX`. Flag bit `0x20` with shot bit 7 clear divides by 3. The body falls into `FUN_1000_239b`. The scaled amount stays in `AX`.

### `1000:239b` `FUN_1000_239b` — add_pending_charge

- args: DI: SHIP * (ship_pending_charge, ship_damage); AX
- called from 6 places
- The body is `_add_pending_charge`. AX is added to ship_pending_charge, which stops at `0xFFFF`, and then AX is restored. When `charge >> 10` is nonzero that byte is added to ship_damage. The wrapper also restores BX.

### `1000:23b3` `FUN_1000_23b3` — read_handicap

- args: none
- returns: AL
- called from `FUN_1000_3fd1`. `_drain_invisibility`, `_spawn_ship`, and `_apply_energy_charge` call `_read_handicap` directly.
- The body is `_read_handicap`. AL is `side_ids[current_side & 3].id_handicap`. The gate restores BX and CX.

### `1000:23c4` `FUN_1000_23c4` — distance_or_far

- args: SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5); CL
- returns: AX
- calls: `_toroidal_distance`
- called from 8 places
- The body is `_distance_or_far`. Different `pos_level` bytes return AX=`0xFFFE` with CF set. The same level returns the scaled distance from `_toroidal_distance`. The gate restores CX, SI, DI, and ES.

### `1000:23cc` `FUN_1000_23cc` — toroidal_distance

- The asm label is gone.
- args: SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5); CL
- returns: AX
- calls: `_distance_sqrt`, which calls `FUN_1000_2470`
- The gate remains. `_reject_near_base` and `_distance_or_far` call `_toroidal_distance`.
- `_distance_or_far` calls `_toroidal_distance` when the level bytes match. `FUN_1000_23c4` returns from its own gate.
- The body is `_toroidal_distance`. AX is the scaled distance, or `0xFFFF` with CF set when a shifted axis exceeds a byte or the sum of squares overflows. The gate restores CX, SI, DI, and ES.

### `1000:241a` `FUN_1000_241a` — distance_or_far

- The asm label is gone.
- args: SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5); CL
- returns: AX
- calls: `_distance_or_far`
- no remaining asm caller. `_range_heading` calls `_distance_or_far`
- The body is `_distance_or_far`. Different level bytes return `0xFFFE`. Each axis folds by `0x4000` when its magnitude reaches `0x2000`, then shifts by CL. A shifted axis above `0xFF`, or a sum of squares that wraps, returns `0xFFFF`. Otherwise the square root shifts back by CL. The gate passes SI, DI, and CL and restores CX and BX. CH is the heading and CL is the shift `FUN_1000_2a26` increments. The flags, DX, and ES are dead. SI and DI stay.

### `1000:2470` `FUN_1000_2470` — distance_sqrt

- args: AX
- returns: AX, BX
- called from `_distance_sqrt`, `FUN_1000_30a4`
- The index is `_distance_sqrt_index`. AH is the XLAT table and AL is the index. The gate leaves the root in AX with AH clear and leaves BX as the table base. CX, DX, and ES stay.

### `1000:2a0c` `FUN_1000_2a0c` — ship_ptr_from_al

- args: AL
- returns: SI: SHIP *, flags ZF
- called from 7 places
- The body is `_ship_ptr_from_al`. AL & 3 is the ship index. current_side selects the side. SI comes back as ships + ((side * 4 + index) * 0x3B). The wrapper masks ship_flags with 80h, so ZF is set when bit 7 is clear, and it restores CX. `_dispatch_ship_keys` calls the C function.

### `1000:2a26` `FUN_1000_2a26` — range_heading

- args: SI: position record (x +1, y +3, level +5); DI: position record (x +1, y +3, level +5)
- returns: AX, BX, CX
- calls: `_short_delta`, `_abs_word`, `_distance_or_far`
- no remaining asm caller. `_dispatch_seek`, `_seek_in_range`, `_steer_shot`, and `_paced_seek` call `_range_heading`
- The body is `_range_heading`. Different level bytes return AX `0xFFFF` and leave CX, BX, and the four scratch words. The same plane stores the short deltas at DS:A283 and DS:A285 and the absolute values at DS:A287 and DS:A289. CH is the heading nibble from `(10 * abs Y) / abs X` and the short-delta signs. Abs X of 0, a quotient of at least `0x32`, or a product past 16 bits with abs X below 10, uses only the Y sign. CL is the shift that lets `_distance_or_far` return a distance other than `0xFFFF`. The gate passes SI, DI, and a slot for CX. A returned AX of `0xFFFF` keeps the caller's BX. Any other AX loads BX from DS:A287. The flags, DX, and ES are dead. SI and DI stay.

### `1000:2b36` `FUN_1000_2b36` — short_delta

- The asm label is gone.
- args: BX
- returns: BX
- no remaining asm caller. `_range_heading` calls `_short_delta`
- The body is `_short_delta`. Both call sites subtract a word into BX and call here, so the sign flag is bit 15 of BX. Bit 15 clear and BX below `0x2000` returns BX. A larger word subtracts `0x4000`. Bit 15 set negates, and a magnitude below `0x2000` negates again. Otherwise `0x4000` is subtracted before the second negate. `0x8000` returns `0xC000`. `cdecl_gate` passes BX and moves AX back into BX. Both stores in `FUN_1000_2a26` read BX. AX, CX, DX, ES, and the flags are dead. SI and DI stay.

### `1000:2b52` `FUN_1000_2b52` — abs_word

- The asm label is gone.
- args: BX
- returns: BX
- no remaining asm caller. `_range_heading` calls `_abs_word`
- The body is `_abs_word`. Bit 15 clear returns BX. Bit 15 set negates. `0x8000` stays `0x8000`. The gate saves DX and AX. The second call still has `10 * abs(Y)` in DX:AX for `CMP DX, 0` and `DIV BX`. Both stores read BX. The flags are dead. SI and DI stay.

### `1000:2b5b` `FUN_1000_2b5b`

- args: none
- calls: `FUN_1000_2c1e`, `FUN_1000_2ef3`, `FUN_1000_2e02`, `FUN_1000_2f65`, `FUN_1000_31f0`, `FUN_1000_30ec`, `FUN_1000_2ba7`, `FUN_1000_36b5`
- only called from `FUN_1000_1473`

### `1000:2b74` `FUN_1000_2b74` — clear_frame_scratch

- args: none
- only called from `FUN_1000_1473`
- The body is `_clear_frame_scratch`. The sixteen ships lose bytes `0x16` and `0x28`, the formation word, and byte `0x34`. Flag bit 7 clears flag bits 0 and 1. Each base HUD byte loses its low 3 bits. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`.

### `1000:2ba7` `FUN_1000_2ba7` — walk_base_shots

- args: none
- calls: `_distance_or_far`, `_hit_base`
- only called from `FUN_1000_2b5b`
- The body is `_walk_base_shots`. `SI` walks the four bases. `DI` walks the 16 ships. Flag bit 7, a different team, a nonzero shot, and a live base call `_hit_base`. The shot at `ship_shot` is measured against the base at shift 1. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:2be8` `FUN_1000_2be8` — hit_base

- The asm label is gone.
- args: SI: BASE *; DI: SHIP * (ship_shot, ship_own_side); AX
- only called from `FUN_1000_2ba7`
- The body is `_hit_base`. A distance above `0xA0` returns. Otherwise `base_hud` bit 7 is set, and a shot below 4 returns. A base whose side equals `local_side` stores `0x00EE` in `sound_list`. The ship's own side scores `0x1388` through `_add_score_div100`. The shot becomes 3. Base energy loses `0x1F4`, and a difference with the high bit set is stored as 0. The gate saves `CX`. `SI` and `DI` stay. The caller reads nothing else back.

### `1000:2c1e` `FUN_1000_2c1e` — approach_bases

- args: none
- only called from `FUN_1000_2b5b`
- The body is `_approach_bases`. `DI` walks the 16 ships. A flag byte of 0 skips the ship. Any other flag byte clears bit 2, then the four bases are walked. A base whose alive byte is 0 is skipped. A different team measures at shift 4 and calls `_close_on_base`. The same team measures at shift 0 and calls `_reach_base`. Bit 6 is then cleared unless bits 7 and 2 are both set. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:2c6d` `FUN_1000_2c6d` — close_on_base

- The asm label is gone.
- args: SI: BASE * (base_energy, base_hud, base_alive); DI: SHIP * (ship_flags, ship_byte_16, ship_weapons_cooldown, ship_own_side); AX
- only called from `FUN_1000_2c1e`
- The body is `_close_on_base`. A distance of `0x7D0` or more returns. A flag byte of `0x0C` or less drains the base when the distance is at most `0x3E8` and the flags are at least 2. The drain is `(flags - 2)` shifted left 3, then right once at `0x12C` and again at `0x1F4`. A larger flag byte sets `ship_byte_16` bit 0 and `base_hud` bits by distance. Below `0xFA` the charge goes through `_add_scaled_charge`. A charge below `0x96` is that amount. Otherwise the cooldown becomes `0x10`, the side scores `0x3E8`, the base loses `0x64`, and the charge is `0x1F4`. A difference with the high bit set is stored as 0. `SI` and `DI` stay. The caller has `CX` on the stack and reads nothing else back.

### `1000:2cfa` `FUN_1000_2cfa` — reach_base

- The asm label is gone.
- args: SI: BASE * (base_alive, base_hud); DI: SHIP * (ship_flags, ship_pending_charge, ship_formation, ship_seek, ship_impulse, ship_own_side, ship_fire_control, ship_damage); AX
- only called from `FUN_1000_2c1e`
- The body is `_reach_base`. Flag bit 7 clear returns. A `base_alive` other than 4 stores `ship_pending_charge` `0xC350` when the distance is at most `0xFA`. Alive 4 returns above `0xA0`, and above `0x5F` when `ship_formation` is nonzero. Otherwise flag bit 2 is set. A seek nibble of 4 becomes seek `0x80` and counts as nibble 0. While flag bit 6 is clear, a distance below `0x3C` stores impulse `0x11` when that byte is 0. A distance of `0x3C` or more sets bit 6, and nibble 0 clears the impulse, stores seek 7, and copies `ship_own_side` into `ship_fire_control`. The dock path clears `ship_damage`, clears `base_hud` bit 7, and calls `_transfer_base_stock`. `SI` and `DI` stay. `FUN_1000_2c1e` has `CX` on the stack and reads nothing else back.

### `1000:2d70` `FUN_1000_2d70` — transfer_base_stock

- The asm label is gone.
- args: SI: BASE * (base_energy, base_torpedoes, base_mines); DI: SHIP * (ship_energy, ship_torpedoes, ship_mines)
- only called from `FUN_1000_2cfa`
- The body is `_transfer_base_stock`. The low 3 bits of `frame_count` nonzero only OR bit 2 into `byte_a29c`. Otherwise the byte is cleared. Ship energy at or below `0x2710` with base energy above `0x64` takes `0x32` from the base and adds `0x1F4` to the ship. Otherwise bit 0 is set. In that case ship energy at or above `0x3A98` and base energy in `[0x19, 0x4E20)` moves `0x64` onto the base, takes `0x3E8` from the ship, and increments a base torpedo stock of `0x63` or less. A ship with fewer than 10 torpedoes takes one from a nonzero base stock, or bit 1 is set. Frame bit 3 skips the mines. Otherwise a ship with fewer than 5 mines takes one, or bit 2 is set. The compare of the byte with 7 falls through. `SI` and `DI` stay. `FUN_1000_2cfa` sets the carry and reads nothing else back.

### `1000:2e02` `FUN_1000_2e02` — walk_shots

- args: none
- only called from `FUN_1000_2b5b`
- The body is `_walk_shots`. `SI` walks the 16 ships. A shot byte of 0 skips that ship. Otherwise `DI` walks the same 16. Flag bit 7 clear skips a target, and so does the shooter itself. A nonzero `ship_byte_34` and the same team also skip. Every other target is passed to `_resolve_shot_hit`. A shot that changes is what the later targets see. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:2e3d` `FUN_1000_2e3d` — resolve_shot_hit

- The asm label is gone.
- args: SI: SHIP * (ship_team, ship_shot, ship_own_side); DI: SHIP * (ship_flags, ship_team, ship_byte_16)
- only called from `FUN_1000_2e02`
- The body is `_resolve_shot_hit`. Flag bits `0x44` and the same team return before the distance. The shot is measured at shift 2. Bit 7 sets `ship_byte_16` bit 5 within `0x258`, and inside `0x1C2` charges 5 times the gap from `0x1EA`. Bit 6 makes that 7 times the gap plus `0x19`. A nibble below 4 charges nothing. Any other shot sets bit 1 when the teams differ and the distance is within `0x258`. Inside `0x8C` the charge is the shot times 8 times the gap from `0xC8`, plus `0x96`. A shot of 4 or more with flag bits `0x44` returns. Otherwise that shot becomes 3 and the factor is `0x41`. The multiply keeps the old shot and the low 16 bits. `_add_scaled_charge` charges the target. The amount it returns scores the shooter's own side. `FUN_1000_2e02` has `CX` on the stack. `SI` and `DI` stay. The caller reads nothing else back.

### `1000:2ed4` `FUN_1000_2ed4` — add_score_div100

- The asm label is gone.
- args: AX; BL
- called from `FUN_1000_2be8`, `FUN_1000_2c6d`, `FUN_1000_2e3d`, `FUN_1000_30a4`, `FUN_1000_3109`
- The body is `_add_score_div100`. `BL` is the side and `AX` is the amount. A side of 4 or more returns. `BH` is ignored. The amount is divided by 100, and a remainder of 50 rounds up. The word is added to `side_score` and wraps. The gate saves `CX` and `DX`. `FUN_1000_2ba7` loops on `CX` after `FUN_1000_2be8`. Callers read nothing else back.

### `1000:2ef3` `FUN_1000_2ef3` — cancel_shots_between_sides

- args: none
- only called from `FUN_1000_2b5b`
- The body is `_cancel_shots_between_sides`. Side 0 is paired with sides 1 through 3, side 1 with sides 2 and 3, and side 2 with side 3. Each pair calls `_cancel_close_shots`. A zero flag is still compared. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:2f24` `FUN_1000_2f24` — cancel_close_shots

- The asm label is gone.
- args: SI: SHIP * (ship_shot); DI: SHIP * (ship_shot)
- only called from `FUN_1000_2ef3`
- The body is `_cancel_close_shots`. Both shot bytes must be in `3..0x7F`. The shot position at `ship_shot` is measured at shift 1. A distance above `0x5A` leaves both shots. Otherwise a shot of 4 or more is stored as 3. A shot of 3 stays 3. The gate saves `CX`. `FUN_1000_2ef3` loops on it. `SI` and `DI` stay. The caller reads nothing else back.

### `1000:2f65` `FUN_1000_2f65` — meet_ships_between_sides

- args: none
- only called from `FUN_1000_2b5b`
- The body is `_meet_ships_between_sides`. Side 0 meets ships 4 through 15, side 1 meets ships 8 through 15, and side 2 meets ships 12 through 15. A later flag byte of 0 skips that ship. Each live later ship meets the four earlier ships. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:2f9d` `FUN_1000_2f9d` — meet_ships

- The asm label is gone.
- args: SI: SHIP * (ship_flags, ship_team, ship_weapons_cooldown); DI: SHIP * (ship_team, ship_flags, ship_weapons_cooldown, ship_impulse)
- only called from `FUN_1000_2f65`
- The body is `_meet_ships`. A zero flag on `SI` returns. Otherwise the ships are measured at shift 3. A distance above `0x7D0` returns. The same team returns above `0x12C`, unless both team bytes are `0x20` and `DI` flag bits `0x44` are clear. Both weapon bytes are stored as 2. `DI`'s impulse nibble above 6 is decremented twice. Different teams call `_bump_close_ships`. `DI` is marked, then `SI`. The limit is `0x7D0`, or `0x3E8` when that ship's energy is at most `0x9C40`, the other shot's high nibble is 0, and the other flag has bit `0x10`. Inside the limit, byte `0x16` gains bit 6. A living flag stores a greater byte whose low bits are 1, 2, or 3 by half and quarter of the limit. `FUN_1000_2f65` has `CX` on the stack. `SI` and `DI` stay.

### `1000:3066` `FUN_1000_3066` — bump_close_ships

- The asm label is gone.
- args: SI: SHIP *; DI: SHIP *; AX
- only called from `FUN_1000_2f9d`
- The body is `_bump_close_ships`. Two is added, and a sum above `0x9C4` returns. Each ship then scale-charges the other with that sum. A sum above `0x78` returns. Otherwise both weapon bytes add 2, and each ship is charged its own energy shifted right 3. `FUN_1000_2f9d` reads the original distance back. `SI` and `DI` stay.

### `1000:30a4` `FUN_1000_30a4` — scale_hit_charge

- The asm label is gone.
- args: SI: SHIP * (ship_flags, ship_own_side); DI: SHIP *; AX
- only called from `FUN_1000_3066`
- The body is `_scale_hit_charge`. A flag byte above `0x0C` returns. Otherwise that byte selects one of the 13 range words. A zero word returns. The charge is the square root of the low half of `AX` times `0x32`, times that word, divided by `AX`. `_add_scaled_charge` may shrink it, and the amount it returns scores the source side. `FUN_1000_3066` reads `AX` back. `DX` stays. `SI` and `DI` stay.

### `1000:30ec` `FUN_1000_30ec` — sweep_ship_mines

- args: none
- calls: `_sweep_mines`
- only called from `FUN_1000_2b5b`
- The body is `_sweep_ship_mines`. `DI` walks the 16 ships. Flag bit 7 calls `_sweep_mines`. A clear bit skips that ship. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:3109` `FUN_1000_3109` — sweep_mines

- The asm label is gone.
- args: DI: SHIP * (ship_flags, ship_team, ship_own_side, ship_byte_2a, ship_get_mine, ship_mines, ship_byte_16, ship_impulse)
- calls: `_distance_or_far`, `_decay_impulse`, `_add_scaled_charge`, `_add_score_div100`
- only called from `FUN_1000_30ec`
- The body is `_sweep_mines`. `team_tag` starts at 0 and ends at 4. An empty slot, a dead ship, or a distance of at least `0x258` decays. A same-team mine inside `0x64` can be picked up. A different team sets byte `0x16` bit 2 and, inside `0x104`, charges from the impulse nibble. The score uses the amount `_add_scaled_charge` returns. `cdecl_gate` passes `DI`. `CX` is on the stack. `DI` stays.

### `1000:31d1` `FUN_1000_31d1` — decay_impulse

- The asm label is gone.
- args: DI: SHIP * (ship_seek, ship_byte_16, ship_byte_2a, ship_impulse)
- only called from `FUN_1000_3109`
- The body is `_decay_impulse`. A seek whose low 5 bits are nonzero returns. Byte `0x16` bit 2 clear returns. `ship_byte_2a` at or below 2 returns. An impulse low nibble at or below 6 returns. Otherwise the impulse byte decrements. `cdecl_gate` passes `DI`. `CX` is on the stack. `SI` stays.

### `1000:31f0` `FUN_1000_31f0`

- args: none
- calls: `FUN_1000_3247`
- only called from `FUN_1000_2b5b`

### `1000:3225` `FUN_1000_3225`

- args: SI: position record (x +1, y +3, level +5)
- returns: CX, AL, DI: PLANET *
- called from `FUN_1000_3247`, `FUN_1000_425b`, `FUN_1000_4d83`, `FUN_1000_6801`
- Reads the level at SI+5, then falls through into FUN_1000_3228. DI comes back as that level's planet array. CX is the object count.

### `1000:3228` `FUN_1000_3228` — planet_array_for_level

- args: AL
- returns: CX, DI: PLANET *
- called from `FUN_1000_22a2`, `FUN_1000_3fd1`
- The body is `_planet_array_for_level`. AL is the level. DI comes back as 92CCh, 963Ch, 99ACh, or 9D1Ch. CX is objects_per_level. The wrapper restores AX, so AH comes back unchanged. `_dispatch_seek` keeps the side mask in a local.

### `1000:3247` `FUN_1000_3247`

- args: SI; DI; BP: position record (x +1, y +3, level +5)
- returns: DI
- calls: `FUN_1000_3225`, `FUN_1000_23c4`, `FUN_1000_3f57`, `indirect`, `FUN_1000_32e5`
- only called from `FUN_1000_31f0`

### `1000:32e5` `FUN_1000_32e5` — mark_planet_contact

- args: SI: PLANET * (planet_type); DI: SHIP * (ship_byte_28); AX
- only called from `FUN_1000_3247`
- The body is `_mark_planet_contact`. A distance above `0xFA0` returns. A zero `team_tag` AND `planet_type` ORs `0x10` into `ship_byte_28` and returns. A distance above `0xBB8` returns. Otherwise the low nibble selects the contact flag and that byte is ORed in. The gate passes `AX`, `DI`, and `SI`. `CX` is on the stack. `SI` and `DI` stay. The sixteen `contact_flags` bytes and `contact_handlers` stay in `_TEXT`.

### `1000:36b5` `FUN_1000_36b5` — tend_extra_records

- args: none
- calls: `_fill_extra_record`, `_seek_in_range`, `_slew_heading`, `_add_scaled_charge`, `_cap_weapons_cooldown`
- only called from `FUN_1000_2b5b`
- The body is `_tend_extra_records`. The count byte is the outer loop. A count of 0 wraps through 65536 passes. Each record decrements energy and calls `_fill_extra_record` when that word hits 0. Sixteen ships are tested. Flag bit 7 clear, or bits `0x44` set, skips. Kind 2 engages when energy is at most `0xBB8` or damage is at least 9. Other kinds engage on a shot high nibble, or when flag bit 4 is clear. `_seek_in_range` threads one limit from `0x3E80`. A distance above `0x15E` skips the effect. Kind 0 sets byte `0x16` bit 4. Shot bit 7 with energy below `0x15` stores 1. Otherwise shot bit 7 subtracts `0x14`, and a distance of at most `0x64` charges `energy / 0x3C` and may drain 3. Kind 1 sets bit 3 and, at `0x55` or below, adds 2 to the weapons cooldown, then the same drain. Kinds 2 and 3 at `0x64` or below repair the ship, cap the weapons cooldown, and store energy 1. Energy above 4 drops by 3 on the drain path. Equal to 4 does not. `_slew_heading` runs after the sixteen ships. `cdecl_gate` has no argument. `FUN_1000_2b5b` reads nothing back.

### `1000:37a1` `FUN_1000_37a1` — cap_weapons_cooldown

- The asm label is gone.
- args: DI: SHIP * (ship_weapons_cooldown)
- the handler bytes at original `3547h` and `35b6h` (listing `2549h` and `25B8h`) still compute `27A3h`, `0xE8` past this gate. `_tend_extra_records` calls `_cap_weapons_cooldown`
- The body is `_cap_weapons_cooldown`. A weapons cooldown above `0x0C` is stored as `0x0C`. The gate saves `BX`. `SI` and `DI` stay. `CX` is on the stack at the `FUN_1000_36b5` call.

### `1000:37ac` `FUN_1000_37ac` — move_ships_and_shots

- args: none
- calls: `_add_pending_charge`, `_step_position`
- called from `FUN_1000_1473`, `instructions_entry`
- The body is `_move_ships_and_shots`. Eight records at `0x8A8C` and the sixteen ships each take one pass. Flag bit 7 steps the ship. A shot below 4 replaces the high byte of `ship_shot_heading` with `shot << 2`, then the shot counts down. `cdecl_gate` has no argument, so the gate is `CALL` / `RET`. `instructions_entry` pushes CX around the call.

### `1000:382a` `FUN_1000_382a` — step_position

- args: DI: position record (x +1, y +3, level +5); AX
- no remaining asm caller. `_dispatch_seek` and `_move_ships_and_shots` call the C function. The asm label remains.
- The body is `_step_position`. AL is the heading and AH is the speed. Heading bits 2 and 3 rotate the pair from `turn_pairs`, and both axes are masked with `0x3FFF`. `cdecl_gate` passes DI, then AX, and leaves DI. `_turn_pair` reads the CS table.

### `1000:3974` `FUN_1000_3974` — steer_every_side

- args: BX; CX
- calls: `_steer_side_ships`
- only called from `FUN_1000_1473`
- The body is `_steer_every_side`. Sides 0 through 3 are visited with AH `0x80`, `0x40`, `0x20`, and `0x10`. The same BX and CX reach every side. `cdecl_gate` passes BX and CX. The pops land in CX, so CX comes back and BX is left as the C call left it. `play_game` reads nothing back.

### `1000:3991` `FUN_1000_3991` — steer_side_ships

- args: AX; BX; CX
- calls: `_ship_ptr_from_al`, `_steer_shot`, `_dispatch_seek`
- no remaining asm caller. `_steer_every_side` calls `_steer_side_ships`. The asm label remains.
- The body is `_steer_side_ships`. AL is stored in `current_side`. AH is the team tag. Slots 0 through 3 of that side are visited. A shot from 4 through `0x7F` calls `_steer_shot`. Seek low 5 bits other than 0 call `_dispatch_seek` with that tag and the BX and CX this call was entered with. The same pair reaches every slot. `_steer_every_side` calls this four times, with AH `0x80`, `0x40`, `0x20`, and `0x10`. No remaining asm caller. The gate still passes CX, BX, and AX and restores BX and CX. `cdecl_gate` takes two arguments.

### `1000:39bf` `FUN_1000_39bf` — dispatch_seek

- args: SI: SHIP *; AX; BX; CX
- calls: `_planet_array_for_level`, `_range_heading`, `_store_desired_heading`, `_planet_team_flag`, `_paced_seek`, `_discount_seek_distance`, `_step_position`
- no remaining asm caller. `_steer_side_ships` calls `_dispatch_seek`. The asm label remains.
- The body is `_dispatch_seek`. AL is the seek kind and AH is the side mask. The seek distance becomes `0xFFFF` first. Kind 1 keeps an untagged planet at or under the running limit and at or under `0x270F`. The first candidate drops the `0x9C40` sentinel even when the distance is rejected. Nothing found stores seek `0x80`. Kinds 2, 3, 5, 9, `0x0A`, and `0x0E` pace a planet whose tag bit is set, whose low nibble matches, and whose team flag is 0. Kind `0x0E` uses limit `0x4E20`. The others use `0x3E80`. Kind 4 stores this side's base distance, stores the heading at `0x3E80` or below, and paces nibble 4 against that distance. Base energy 0 stores seek `0x80`. Kind 6 clears seek bits above the low 6 and walks the four bases. A closer or equal raw distance is stored. The discounted distance ORs `0xC0` at `0x384` or below and adds 4, 2, and 1 to the heading at `0x2BC`, `0x1F4`, and `0x1DB`. Kind 7 walks the sixteen ships with limit `0x1D4C` and the same mask. At `0x190` or below the impulse low nibble counts down by `0x32`. Kind 8 uses limit `0x1770` and adds `(ship_x high byte & 7) + 4` to the heading. Kind `0x0B` returns when energy is above `0x0BB8`, then paces nibble 7 inside `0x4E20`. Kind `0x0C` tests the team flag before nibbles `0x0A` through `0x0D`, then paces when `bases[nibble]` has energy. `current_side` stays. Kind `0x0D` measures the homing record. A probe above `0xFFF0` stores seek `0x80`. The probe is the incoming BX when the distance is `0xFFFF`, and absolute X otherwise. A distance at `0x28` or below clears impulse and stores seek `0x80`. Bit `0x10` joins `ships[((current_side & 3) << 2) + (ship_seek & 3)]`. A dead target stores seek `0x80`. Past `0xFA` the distance and heading are stored. Inside `0xFA` both byte `0x34` values become 1, the target place, warp, and heading are copied, the formation chain is linked, and energy, torpedoes, and invisibility are shared. The gate passes SI, AX, BX, and CX. `cdecl_gate` takes two arguments. `_steer_side_ships` passes the entry BX and CX and reads nothing back.

### `1000:3e2a` `FUN_1000_3e2a` — discount_seek_distance

- args: SI: SHIP * (ship_energy); AX
- returns: AX
- no remaining asm caller. `_dispatch_seek` calls `_discount_seek_distance`
- The body is `_discount_seek_distance`. Six unsigned thresholds, descending: `0x61A8`, `0x4E20`, `0x3A98`, `0x2710`, `0x1D4C`, `0x0FA0`. Energy above a threshold returns AX. Otherwise AX below `0x12C` returns, and AX at or above `0x12C` loses `0x12C`. Energy above `0x61A8` subtracts nothing. Energy at or below `0x0FA0` can subtract six times. `CH` is the heading nibble from `_range_heading`. `BX` is the raw distance `_dispatch_seek` keeps as the next limit. The gate saves both. `SI` and `DI` stay. The flags, `DX`, and `ES` are dead.

### `1000:3e85` `FUN_1000_3e85` — steer_shot

- args: SI: SHIP * (ship_shot_heading, ship_team, ship_fire_control, ship_own_side, ship_shot)
- no remaining asm caller. `_steer_side_ships` calls `_steer_shot`. The asm label remains.
- The body is `_steer_shot`. The low byte of `ship_shot_heading` is saved at `pad_a281`. The best distance starts at `0x0BB8`. A base with nonzero energy, a different team, and fire control equal to `ship_own_side` or `base_side` is measured from the shot at `ship_shot`. A living ship of another team is measured the same way. Flag bit `0x10` skips that ship when the low byte of `frame_count` is odd. Fire control must equal this ship's own side or the target's own side. A distance above the best is ignored. An equal distance replaces it and stores `CH` at `pad_a281`. A different plane returns `0xFFFF` and leaves the best. Shot bits `0x44` shift the best right twice. Above `0x190` the low nibble steps toward the saved byte. At `0x190` or below that byte is stored. The high byte stays. `pad_a281` keeps the chosen heading. `cdecl_gate` passes `SI`. `_steer_side_ships` reads nothing back.

### `1000:3f57` `FUN_1000_3f57` — planet_team_flag

- args: SI: SHIP * (ship_team); DI: PLANET * (planet_lifetime, planet_byte_0a)
- returns: flags ZF
- called from `FUN_1000_3247`. `_dispatch_seek` calls `_planet_team_flag`
- The body is `_planet_team_flag`. A nonzero lifetime returns ZF clear. Owner `0xFF` returns ZF set. Otherwise ZF is set when the ship team matches `planet_byte_0a`. The gate saves `BX`. `SI` and `DI` stay. Callers test ZF with `JNZ`.

### `1000:3f6a` `FUN_1000_3f6a` — paced_seek

- args: SI: SHIP * (ship_seek_distance, ship_warp, ship_impulse, ship_heading); DI: position record (x +1, y +3, level +5); BX
- returns: BX
- calls: `_range_heading`, `_store_desired_heading`
- no remaining asm caller. `_dispatch_seek` calls `_paced_seek`
- The body is `_paced_seek`. BX is the distance limit. A distance at or above BX returns that limit and leaves the ship. A closer distance is stored in `ship_seek_distance` and becomes BX. At `0xC8` and below, warp is cleared and the impulse low nibble steps down from 5. The bounds are `0x96`, `0x6E`, `0x55`, `0x3C`, and `0x28`, and an equal bound steps too. The heading is stored when the distance is above 10. `CH` is masked to a nibble before that store. A different plane returns `0xFFFF` and leaves the scratch words. The gate passes SI, DI, and BX and moves AX back into BX. `_dispatch_seek` keeps the returned limit for the next planet. SI and DI stay. AX, CX, DX, ES, and the flags are dead.

### `1000:3fb3` `FUN_1000_3fb3` — seek_in_range

- The asm label is gone.
- args: SI: SHIP * (ship_seek_distance, ship_heading); DI: SHIP * (ship_x, ship_y, ship_plane); BX
- returns: AX, BX
- calls: `_range_heading`
- no remaining asm caller. `_tend_extra_records` calls `_seek_in_range`
- The body is `_seek_in_range`. BX is the distance limit. A distance above BX returns that distance and leaves BX. Equal and below store the distance in `ship_seek_distance`, set BX to that distance, and replace the high nibble of `ship_heading`. CH is shifted left four times as a byte. A different plane returns `0xFFFF` and leaves the scratch words. The caller's CH is the heading nibble only when that `0xFFFF` is stored, which requires BX to be `0xFFFF`. The gate passes SI, DI, BX, and CX. The flags, DX, ES, and CX are dead. SI and DI stay.

### `1000:3fc1` `FUN_1000_3fc1` — store_desired_heading

- args: SI: SHIP * (ship_heading); CX (CH is the heading byte)
- no remaining asm caller. `_dispatch_seek` and `_paced_seek` call `_store_desired_heading`
- The body is `_store_desired_heading`. CH is shifted left four times as a byte, so bits above the low nibble fall off. That nibble replaces the high nibble of `ship_heading`. The low nibble stays. The gate saves `BX`. `SI` and `DI` stay. `CX` comes back. `AX`, `DX`, `ES`, and the flags are dead.

### `1000:3fd1` `FUN_1000_3fd1` — build_universe

- args: none
- returns: CH
- calls: `pick_ptr`, `FUN_1000_427d`, `FUN_1000_4217`, `FUN_1000_23b3`, `FUN_1000_3228`, `FUN_1000_41fa`, `FUN_1000_42dd`, `FUN_1000_437a` (+4 more)
- called from `FUN_1000_1473`, `FUN_1000_6d4c`

### `1000:41f0` `FUN_1000_41f0`

- args: AL
- returns: AL
- called from `FUN_1000_2310`, `FUN_1000_3fd1`

### `1000:41fa` `FUN_1000_41fa`

- args: SI: position record (x +1, y +3, level +5)
- returns: AX
- calls: `FUN_1000_429b`, `FUN_1000_425b`, `FUN_1000_4217`
- only called from `FUN_1000_3fd1`

### `1000:4217` `FUN_1000_4217` — reject_near_base

- args: SI: position record (x +1, y +3, level +5); BP; DX
- returns: AX; flags CF
- calls: `_toroidal_distance`
- called from `FUN_1000_2310`, `FUN_1000_3fd1`, `FUN_1000_41fa`
- `_fill_extra_record` calls `_reject_near_base`.
- The body is `_reject_near_base`. Mode bit 2 measures DS:0100 at shift 5 and rejects a distance at or above `DX`. A radius of `0x157C` then becomes `0x1F4` for the base tests. The four bases are measured at shift 4. `SI` itself and an energy word of 0 are skipped. A distance below the radius rejects. `AX` is the last measured distance. With bit 2 clear and no live base, `AX` is 0. The gate leaves the caller's `BP` alone. `CX` stays. `SI` stays.

### `1000:425b` `FUN_1000_425b`

- args: SI
- returns: flags CF
- calls: `FUN_1000_3225`, `FUN_1000_23c4`
- only called from `FUN_1000_41fa`

### `1000:427d` `FUN_1000_427d`

- args: SI: position record (x +1, y +3, level +5)
- calls: `FUN_1000_428a`
- only called from `FUN_1000_3fd1`

### `1000:428a` `FUN_1000_428a`

- args: none
- returns: AX
- calls: `FUN_1000_437a`
- only called from `FUN_1000_427d`

### `1000:429b` `FUN_1000_429b`

- args: none
- returns: AX
- calls: `FUN_1000_437a`
- called from `FUN_1000_2310`, `FUN_1000_41fa`

### `1000:42ac` `FUN_1000_42ac`

- args: none
- returns: AL
- calls: `FUN_1000_437a`
- only called from `FUN_1000_3fd1`

### `1000:42dd` `FUN_1000_42dd`

- args: SI: position record (x +1, y +3, level +5); CX
- returns: flags CF
- only called from `FUN_1000_3fd1`

### `1000:4312` `FUN_1000_4312` — fill_extra_record

- args: SI: SHIP * (ship_flags, ship_x, ship_y, ship_plane, ship_energy, ship_heading, ship_impulse)
- calls: `_next_random`, `_reject_near_base`
- called from `FUN_1000_3fd1`. `_tend_extra_records` calls `_fill_extra_record`
- The body is `_fill_extra_record`. The first random's low 3 bits of 0 store flag `0x82`. Any other value draws again and stores `0x80` or `0x81`. X and Y are redrawn while `_reject_near_base` carries, with radius `0x32` and limit `0x1388`. Heading is the next low byte. Impulse is the next low 3 bits plus 5, and another 5 when the flag is `0x82`. Energy is the next low byte plus `0x64`. Mode bit 2 stores a plane below `galaxy_levels`. The gate saves `CX`. `SI` stays.

### `1000:437a` `FUN_1000_437a` — next_random

- args: none
- returns: AX
- The body is `_next_random`. AX comes back as the new `rng_seed`. The wrapper restores BX, CX, DX, and ES.

### `1000:43b1` `FUN_1000_43b1` — step_orbit

- args: DI: PLANET * (planet_orbit, planet_phase, planet_x, planet_y)
- called from `_step_orbit`, `FUN_1000_3fd1`
- `_walk_planets` calls the adapter. The adapter passes the planet in DI and restores DI. `FUN_1000_3fd1` still calls this label.

### `1000:4459` `FUN_1000_4459` — spawn_ship

- args: DI: SHIP * (ship_formation, ship_byte_34, ship_seek, ship_own_side, ship_fire_control, ship_team, ship_plane, ship_homing_level); CL
- returns: flags CF
- calls: `_read_handicap`
- called from `FUN_1000_1f1c`, `instructions_entry`
- The body is `_spawn_ship`. CL is the slot. Carry set means the base refused. The gate restores DI and CX. `instructions_entry` ignores carry.

### `1000:4530` `FUN_1000_4530` — draw_hud

- args: none
- calls: `FUN_1000_5450`, `thunk_FUN_1000_1ec1`, `pick_ptr`, `FUN_1000_5464`, `FUN_1000_466f`, `FUN_1000_4c17`, `FUN_1000_50a9`, `FUN_1000_511b` (+9 more)
- called from `FUN_1000_1473`, `FUN_1000_15d2`, `FUN_1000_7079`

### `1000:4649` `FUN_1000_4649` — cga_blink_tick

- args: none
- only called from `int1c_timer`

### `1000:466f` `FUN_1000_466f` — draw_status_text

- args: none
- calls: `thunk_FUN_1000_1ec1`, `FUN_1000_5669`, `pick_ptr`, `print_cstr`, `FUN_1000_4a3f`, `FUN_1000_496e`, `FUN_1000_491f`, `FUN_1000_540e` (+7 more)
- only called from `FUN_1000_4530`

### `1000:491f` `FUN_1000_491f`

- args: none
- calls: `FUN_1000_5669`, `FUN_1000_5423`, `print_cstr`
- only called from `FUN_1000_466f`

### `1000:496e` `FUN_1000_496e`

- args: none
- calls: `pick_ptr`, `FUN_1000_5669`, `FUN_1000_557b`, `FUN_1000_540e`, `FUN_1000_4b83`, `FUN_1000_4b93`
- only called from `FUN_1000_466f`

### `1000:4a3f` `FUN_1000_4a3f`

- args: SI: DS bytes
- calls: `FUN_1000_5669`, `FUN_1000_5577`, `print_cstr`, `FUN_1000_540e`, `FUN_1000_5423`
- only called from `FUN_1000_466f`

### `1000:4b83` `FUN_1000_4b83`

- args: SI: SHIP * (ship_seek)
- calls: `FUN_1000_5e7f`
- called from `FUN_1000_466f`, `FUN_1000_496e`

### `1000:4b93` `FUN_1000_4b93`

- args: SI: SHIP * (ship_flags, ship_damage, ship_byte_16)
- calls: `FUN_1000_557b`, `FUN_1000_5e7f`
- only called from `FUN_1000_496e`

### `1000:4c17` `FUN_1000_4c17`

- args: none
- calls: `FUN_1000_5236`, `FUN_1000_5026`, `FUN_1000_4d83`, `FUN_1000_4ea6`, `FUN_1000_4ceb`, `FUN_1000_4c33`, `FUN_1000_4eea`, `FUN_1000_4f8e` (+1 more)
- only called from `FUN_1000_4530`

### `1000:4c33` `FUN_1000_4c33`

- args: none
- calls: `FUN_1000_4c80`, `FUN_1000_535f`, `FUN_1000_4cc6`
- only called from `FUN_1000_4c17`

### `1000:4c80` `FUN_1000_4c80`

- args: AL
- only called from `FUN_1000_4c33`

### `1000:4cc6` `FUN_1000_4cc6`

- args: DI: SHIP * (ship_own_side)
- only called from `FUN_1000_4c33`

### `1000:4ceb` `FUN_1000_4ceb`

- args: none
- calls: `FUN_1000_535f`
- only called from `FUN_1000_4c17`

### `1000:4d83` `FUN_1000_4d83`

- args: none
- calls: `FUN_1000_3225`, `FUN_1000_535f`, `FUN_1000_4e30`
- only called from `FUN_1000_4c17`

### `1000:4e30` `FUN_1000_4e30`

- args: SI; DI: PLANET * (planet_byte_09)
- only called from `FUN_1000_4d83`

### `1000:4ea6` `FUN_1000_4ea6`

- args: none
- calls: `FUN_1000_535f`
- only called from `FUN_1000_4c17`

### `1000:4eea` `FUN_1000_4eea`

- args: AH
- calls: `pick_ptr`, `FUN_1000_51dd`, `thunk_FUN_1000_1ec1`, `FUN_1000_535f`, `FUN_1000_52a4`
- only called from `FUN_1000_4c17`

### `1000:4f8e` `FUN_1000_4f8e`

- args: AH
- calls: `FUN_1000_51dd`, `FUN_1000_535f`
- only called from `FUN_1000_4c17`

### `1000:5026` `FUN_1000_5026`

- args: none
- calls: `FUN_1000_535f`
- only called from `FUN_1000_4c17`

### `1000:5058` `FUN_1000_5058`

- args: none
- calls: `FUN_1000_535f`
- only called from `FUN_1000_4c17`

### `1000:50a9` `FUN_1000_50a9`

- args: SI: DS bytes
- calls: `FUN_1000_5669`, `FUN_1000_557b`
- only called from `FUN_1000_4530`

### `1000:5102` `FUN_1000_5102`

- args: none
- calls: `FUN_1000_5188`, `print_inline`
- only called from `FUN_1000_15d2`

### `1000:511b` `FUN_1000_511b`

- args: none
- calls: `FUN_1000_5188`, `print_inline`
- only called from `FUN_1000_4530`

### `1000:5188` `FUN_1000_5188`

- args: none
- calls: `print_inline`
- called from `FUN_1000_5102`, `FUN_1000_511b`

### `1000:51dd` `FUN_1000_51dd`

- args: DI: pointer (byte at +0)
- returns: flags ZF
- called from `FUN_1000_4eea`, `FUN_1000_4f8e`

### `1000:5236` `FUN_1000_5236`

- args: none
- calls: `thunk_FUN_1000_1ec1`, `pick_ptr`, `FUN_1000_2a0c`
- only called from `FUN_1000_4c17`

### `1000:52a4` `FUN_1000_52a4`

- args: AL
- calls: `FUN_1000_536e`, `FUN_1000_54ea`
- only called from `FUN_1000_4eea`

### `1000:535c` `thunk_FUN_1000_1ec1`

- args: none
- returns: BX
- called from `FUN_1000_4530`, `FUN_1000_466f`, `FUN_1000_4eea`, `FUN_1000_5236`

### `1000:535f` `FUN_1000_535f`

- args: none
- calls: `FUN_1000_536e`, `FUN_1000_54ea`
- called from 8 places

### `1000:536e` `FUN_1000_536e`

- args: SI: pointer (+0 byte, +1 byte); DI: position record (x +1, y +3, level +5); BP
- returns: CX, DX, SI, flags CF
- calls: `FUN_1000_53ef`
- called from `FUN_1000_52a4`, `FUN_1000_535f`

### `1000:53ef` `FUN_1000_53ef`

- args: BX; CX; DX
- returns: flags CF
- only called from `FUN_1000_536e`

### `1000:540e` `FUN_1000_540e`

- args: AX
- calls: `FUN_1000_5577`
- called from `FUN_1000_466f`, `FUN_1000_496e`, `FUN_1000_4a3f`

### `1000:5415` `FUN_1000_5415`

- args: AX
- calls: `FUN_1000_5577`
- called from `FUN_1000_466f`, `FUN_1000_6bc5`, `FUN_1000_6cae`

### `1000:541c` `FUN_1000_541c`

- args: AL; BL
- calls: `FUN_1000_5577`
- only called from `FUN_1000_466f`

### `1000:5423` `FUN_1000_5423`

- args: AL; BL
- calls: `FUN_1000_5577`
- called from `FUN_1000_466f`, `FUN_1000_491f`, `FUN_1000_4a3f`

### `1000:5450` `FUN_1000_5450` — clear_offscreen

- args: none
- calls: `_clear_offscreen`
- called from `FUN_1000_4530`, `exec_script`
- The body is `_clear_offscreen` in `platform.c`. It zeros `game.offscreen`, 216 scanlines from DS:39C1 through DS:80A0 (`0x2370` words). The gate saves BX and ES. `draw_hud` skips the call when `demo_flag` is 1. `exec_script` command `0B` then stores the cursor `3F05`. Both callers read nothing back.

### `1000:5464` `FUN_1000_5464` — paint_frame

- args: AL
- calls: `_paint_frame`
- only called from `FUN_1000_4530`
- The body is `_paint_frame` in `platform.c`. The low 2 bits of AX select the color word. Edges are stored on every visible scanline, then the four bars overwrite the first two and last two lines. `cdecl_gate` passes AX. The second call in `draw_hud` still reads SI. `fill_colors` stays in `_TEXT`. `LAB_1000_547a` is gone.

### `1000:54b0` `blit_screen` — blit_screen

- args: none
- calls: `_blit_screen`
- called from `FUN_1000_4530`, `exec_script`
- The body is `_blit_screen` in `platform.c`. Even visible lines go to `B800:0000` and odd lines go to `B800:2000`. Each line copies 80 bytes and skips the 4-byte left margin. The last copied byte is DS:80A0. The gate saves BX and ES. `LAB_1000_54c2` is gone.

### `1000:54e5` `FUN_1000_54e5`

- args: SI: pointer (+0 word); CX; DL
- calls: `FUN_1000_54ed`
- called from 7 places
- Stores `BX = 3F37h` and jumps to `FUN_1000_54ed`.

### `1000:54ea` `FUN_1000_54ea`

- args: SI: pointer (+0 word); CX; DL
- calls: `FUN_1000_54ed` (falls through)
- called from `FUN_1000_52a4`, `FUN_1000_535f`
- Stores `BX = 39C1h` and falls into `FUN_1000_54ed`.

### `1000:54ed` `FUN_1000_54ed`

- args: SI: pointer (+0 word); BX; CX; DL
- calls: `_paint_bitmap`
- called from `exec_script`, `FUN_1000_54e5`, `FUN_1000_54ea`
- The body is `_paint_bitmap` in `platform.c`. `BX` is the origin, `CX` is the pixel X, and the low byte of `DX` is the scanline. The bitmap's first word is the width and the height. Each later pair is a mask and a pixel byte. The clip word is DS:0005. The gate saves `CX`, `DX`, and `ES`. `LAB_1000_5513`, `LAB_1000_5516`, `LAB_1000_5531`, and `LAB_1000_553f` are gone.

### `1000:5554` `print_cstr` — print_cstr

- args: none
- calls: `FUN_1000_557b`
- called from `FUN_1000_466f`, `FUN_1000_491f`, `FUN_1000_4a3f`
- Prints the CS bytes that follow the CALL. 0 ends the string, 1 to 3 set the color, and the return resumes after the 0.

### `1000:5577` `FUN_1000_5577`

- args: SI: DS bytes; AL
- returns: AH
- calls: `FUN_1000_5e7f`
- called from 9 places

### `1000:557b` `FUN_1000_557b` — draw_glyph

- args: SI: DS bytes; AX
- calls: `FUN_1000_5e7f`
- called from 7 places

### `1000:5669` `FUN_1000_5669` — move_cursor

- args: CX; DL
- calls: `_move_cursor`
- called from `FUN_1000_466f`, `FUN_1000_491f`, `FUN_1000_496e`, `FUN_1000_4a3f`, `FUN_1000_50a9`, `exec_script`
- The body is `_move_cursor` in `platform.c`. `CX` is the byte column and the low byte of `DX` is the scanline. `text_cursor` at DS:A293 becomes `0x3F01 + CX + DL * 0x54`. The gate saves `BX` and `ES`. `exec_script` command `05` still holds the script pointer.

### `1000:5678` `FUN_1000_5678` — draw_speaker_mark

- args: none
- calls: `_draw_speaker_mark`
- only called from `FUN_1000_4530`
- The body is `_draw_speaker_mark` in `platform.c`. The low two bits of `speaker` clear, and the mark stays unpainted. Otherwise the sprite at DS:0133 is painted at origin `0x3F37`, pixel X `0x21`, scanline 0. `cdecl_gate` has no argument. `LAB_1000_568b` is gone.

### `1000:568c` `FUN_1000_568c`

- args: none
- calls: `FUN_1000_54e5`
- only called from `FUN_1000_4530`

### `1000:56b0` `FUN_1000_56b0` — draw_impulse_gauge

- args: AX
- calls: `FUN_1000_54e5`
- only called from `FUN_1000_4530`

### `1000:5711` `FUN_1000_5711` — draw_heading_gauge

- args: AX
- calls: `FUN_1000_54e5`
- only called from `FUN_1000_4530`

### `1000:575e` `FUN_1000_575e` — draw_mine_icons

- args: AL
- calls: `FUN_1000_54e5`
- only called from `FUN_1000_4530`

### `1000:5778` `FUN_1000_5778` — draw_torpedo_icons

- args: AL
- calls: `FUN_1000_54e5`
- only called from `FUN_1000_4530`

### `1000:57af` `FUN_1000_57af` — draw_bar_meter

- args: DX; AL
- calls: `FUN_1000_54e5`
- only called from `FUN_1000_4530`

### `1000:57fb` `print_inline` — print_inline

- args: none
- returns: AX, flags ZF
- calls: `exec_script`
- called from 26 places
- The ciphered script follows the CALL. This pops the return address, runs the script with ES = CS, and returns after the script. The cipher and each command are documented in `PRINT_INLINE.md`.

### `1000:580c` `FUN_1000_580c`

- args: BX: bytes (ES:BX)
- calls: `decode_script_byte`, `blit_screen`, `FUN_1000_557b`, `FUN_1000_54ed`, `FUN_1000_5669`, `FUN_1000_58ff`, `FUN_1000_5450`
- called from `FUN_1000_0166`, `FUN_1000_0585`, `FUN_1000_08c8`, `FUN_1000_0c6a`, `FUN_1000_7079`

### `1000:5815` `exec_script` — exec_script

- args: BX: bytes (ES:BX)
- returns: BX
- calls: `decode_script_byte`, `blit_screen`, `FUN_1000_557b`, `FUN_1000_54ed`, `FUN_1000_5669`, `FUN_1000_58ff`, `FUN_1000_5450`
- only called from `print_inline`
- ES:BX points at the script bytes. BX is left past the bytes that were consumed.

### `1000:58ff` `FUN_1000_58ff`

- args: none
- calls: `FUN_1000_1a97`
- called from `exec_script`, `FUN_1000_6d4c`

### `1000:596c` `decode_script_byte` — decode_script_byte

- args: BX; AL
- returns: BX, AL
- called from `print_encoded`, `exec_script`, `FUN_1000_a899`
- AL is the cipher byte on later bytes of a script. On the first byte, BX is the CS cursor: the header word is skipped and the key is set to 0A9h. Mode 2 returns AL unchanged.

### `1000:59a0` `FUN_1000_59a0`

- args: SI: DS bytes; DI: DS bytes
- returns: AX
- calls: `print_inline`, `FUN_1000_5cfb`, `FUN_1000_0c4c`, `FUN_1000_0b45`, `FUN_1000_5eb8`, `FUN_1000_5e8c`, `FUN_1000_5d0c`, `FUN_1000_5d14`
- only called from `FUN_1000_1220`

### `1000:5cfb` `FUN_1000_5cfb`

- args: none
- only called from `FUN_1000_59a0`

### `1000:5d0c` `FUN_1000_5d0c`

- args: none
- returns: BL
- calls: `FUN_1000_62e9`, `FUN_1000_5ebe`
- only called from `FUN_1000_59a0`

### `1000:5d14` `FUN_1000_5d14`

- args: none
- returns: BX, AL
- calls: `FUN_1000_0b45`, `FUN_1000_5e8c`, `FUN_1000_62e9`
- only called from `FUN_1000_59a0`

### `1000:5d22` `FUN_1000_5d22`

- args: DI: DS bytes
- calls: `FUN_1000_178f`, `print_inline`, `FUN_1000_0b45`
- only called from `FUN_1000_15b4`

### `1000:5dd6` `FUN_1000_5dd6`

- args: none
- calls: `FUN_1000_5e0e`, `FUN_1000_5f7b`
- only called from `FUN_1000_0d60`

### `1000:5e0e` `FUN_1000_5e0e`

- args: none
- only called from `FUN_1000_5dd6`

### `1000:5e7f` `FUN_1000_5e7f`

- args: none
- only called from `FUN_1000_0496`

### `1000:5e8c` `FUN_1000_5e8c`

- args: none
- returns: AL, flags CF
- calls: `FUN_1000_5e92`
- called from `FUN_1000_0d60`, `FUN_1000_59a0`, `FUN_1000_5d14`

### `1000:5e92` `FUN_1000_5e92`

- args: SI: DS bytes
- returns: AL, flags CF
- called from `FUN_1000_5e8c`, `int01_trap`

### `1000:5eb8` `FUN_1000_5eb8`

- args: none
- calls: `FUN_1000_5ebe`
- called from `FUN_1000_0d60`, `FUN_1000_59a0`

### `1000:5ebe` `FUN_1000_5ebe`

- args: AL
- returns: flags CF
- called from `FUN_1000_5eb8`, `int01_trap`

### `1000:5ed7` `FUN_1000_5ed7`

- args: none
- returns: flags CF
- called from `FUN_1000_0d60`, `FUN_1000_0f85`

### `1000:5eea` `serial_isr` — serial_isr

- args: none

### `1000:5f7b` `FUN_1000_5f7b`

- args: none
- called from `FUN_1000_0c4c`, `FUN_1000_5dd6`

### `1000:5fa0` `FUN_1000_5fa0` — start_two_player_link

- args: none
- calls: `FUN_1000_5e92`, `FUN_1000_62cf`, `FUN_1000_62e9`, `FUN_1000_5ebe`, `FUN_1000_62dd`
- only called from `FUN_1000_1473`

### `1000:5fe3` `int01_trap` — int01_resume

- args: none
- calls: `BX`

### `1000:62cf` `FUN_1000_62cf`

- args: none
- only called from `int01_trap`

### `1000:62dd` `FUN_1000_62dd`

- args: none
- calls: `FUN_1000_62e9`
- only called from `int01_trap`

### `1000:62e9` `FUN_1000_62e9`

- args: BX; AL
- returns: BX
- called from `FUN_1000_5d0c`, `FUN_1000_5d14`, `int01_trap`, `FUN_1000_62dd`

### `1000:6310` `FUN_1000_6310`

- args: DI: DS bytes
- calls: `FUN_1000_634b`

### `1000:634b` `FUN_1000_634b`

- args: BL
- returns: AL
- calls: `pick_ptr`, `FUN_1000_63ec`, `FUN_1000_2a0c`, `FUN_1000_673a`
- only called from `FUN_1000_6310`

### `1000:63ec` `FUN_1000_63ec`

- args: CH
- returns: flags ZF
- calls: `pick_ptr`, `FUN_1000_437a`, `indirect`, `FUN_1000_6721`
- only called from `FUN_1000_634b`

### `1000:6455` `FUN_1000_6455`

- args: SI: SHIP * (ship_seek, ship_energy, ship_word_26, ship_byte_23, ship_word_24, ship_warp, ship_impulse)
- calls: `pick_ptr`, `FUN_1000_6801`, `FUN_1000_437a`

### `1000:666c` `FUN_1000_666c`

- args: SI: SHIP * (ship_warp, ship_impulse); AL

### `1000:6721` `FUN_1000_6721`

- args: SI: SHIP * (ship_byte_16, ship_byte_2a, ship_impulse)
- only called from `FUN_1000_63ec`

### `1000:673a` `FUN_1000_673a`

- args: SI: SHIP * (ship_byte_16, ship_energy, ship_byte_29, ship_seek, ship_seek_distance, ship_torpedoes, ship_shot, ship_weapons_cooldown)
- returns: BX, flags CF
- calls: `FUN_1000_67ed`
- only called from `FUN_1000_634b`

### `1000:67ed` `FUN_1000_67ed`

- args: SI: SHIP * (ship_invisibility, ship_flags); DI: SHIP * or BASE *
- only called from `FUN_1000_673a`

### `1000:6801` `FUN_1000_6801`

- args: none
- returns: AL
- calls: `FUN_1000_3225`
- only called from `FUN_1000_6455`

### `1000:6820` `int1c_timer` — int1c_timer

- args: none
- calls: `FUN_1000_688e`, `FUN_1000_4649`, `FUN_1000_6903`, `FUN_1000_686d`

### `1000:684b` `int03_break` — int03_break

- args: none

### `1000:686d` `FUN_1000_686d`

- args: none
- only called from `int1c_timer`

### `1000:688e` `FUN_1000_688e` — sound_tick

- args: none
- only called from `int1c_timer`

### `1000:6903` `FUN_1000_6903` — clock_tick

- args: none
- only called from `int1c_timer`

### `1000:6980` `FUN_1000_6980` — open_score_file

- args: none
- calls: `FUN_1000_6d4c`, `FUN_1000_6d27`, `FUN_1000_0c7c`, `FUN_1000_6980`, `FUN_1000_0393`, `print_inline`, `FUN_1000_07ef`, `FUN_1000_5577` (+7 more)
- only called from `FUN_1000_0166`

### `1000:6a0c` `int24_criterr`

- args: DI; BX; CX; DX
- calls: `print_inline`, `FUN_1000_0b45`

### `1000:6acb` `FUN_1000_6acb`

- args: none
- calls: `FUN_1000_6b1d`, `FUN_1000_6d27`
- only called from `FUN_1000_15d2`

### `1000:6b1d` `FUN_1000_6b1d`

- args: none
- returns: AX
- only called from `FUN_1000_6acb`

### `1000:6bc5` `FUN_1000_6bc5` — show_statistics

- args: DI: DS bytes
- calls: `print_inline`, `FUN_1000_5415`, `FUN_1000_6cae`, `FUN_1000_0b45`, `FUN_1000_6d27`, `FUN_1000_0c7c`, `FUN_1000_6980`, `FUN_1000_0393` (+8 more)

### `1000:6c8c` `FUN_1000_6c8c` — save_settings

- args: none
- calls: `FUN_1000_6d27`, `FUN_1000_0c7c`, `FUN_1000_6980`, `FUN_1000_0393`, `print_inline`, `FUN_1000_07ef`, `FUN_1000_5577`, `FUN_1000_580c` (+6 more)

### `1000:6c9d` `FUN_1000_6c9d` — load_settings

- args: none

### `1000:6cae` `FUN_1000_6cae` — print_score_row

- args: SI: SHIP * or BASE * or PLANET *
- calls: `FUN_1000_6d0f`, `FUN_1000_5415`, `print_inline`
- only called from `FUN_1000_6bc5`

### `1000:6d0f` `FUN_1000_6d0f`

- args: none
- calls: `FUN_1000_557b`
- only called from `FUN_1000_6cae`

### `1000:6d17` `FUN_1000_6d17`

- args: none
- calls: `FUN_1000_5e7f`

### `1000:6d27` `FUN_1000_6d27` — write_score_file

- args: none
- called from `FUN_1000_6acb`, `FUN_1000_6bc5`, `FUN_1000_6c8c`

### `1000:6d4c` `FUN_1000_6d4c`

- args: none
- only called from `FUN_1000_6980`

### `1000:6f19` `FUN_1000_6f19`

- args: none
- calls: `print_inline`

### `1000:7079` `FUN_1000_7079`

- args: none
- calls: `print_inline`

### `1000:a800` `FUN_1000_a800`

- args: none
- calls: `FUN_1000_437a`, `FUN_1000_a874`, `FUN_1000_0b45`
- only called from `start`

### `1000:a874` `FUN_1000_a874`

- args: none
- calls: `FUN_1000_a899`
- only called from `FUN_1000_a800`

### `1000:a899` `FUN_1000_a899`

- args: SI: DS bytes; DI: bytes (ES:DI); BX: bytes (CS:BX)
- calls: `decode_script_byte`
- only called from `FUN_1000_a874`

### `1000:a93e` `FUN_1000_a93e`

- args: none
- calls: `print_inline`
- only called from `start`

### `1000:ac37` `FUN_1000_ac37` — checksum_stub

- args: none
- called from `_checksum_stub`
- Small-model stub. Returns immediately. The COM wreck-path checksum is not in this file. `_age_debris` calls the adapter, which restores SI. The calls at `1000:0174` and `CALL BX` at `1000:1540` are separate.

### `1000:ac56` `FUN_1000_ac56`

- args: none
- only called from `FUN_1000_15d2`
