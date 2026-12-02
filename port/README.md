# Trek 2.8 port

Odin port of TREK28.COM. The disassembly stays in `../disassembly`. This directory is the program.

Every procedure in the Ghidra function list has an Odin procedure. The listing is in a comment above the body. An unread procedure is named `fun_` plus its address, and the body is empty. A `notes:` line is a name already recorded in the annotation notes. Translating a procedure means writing the body and moving its address from `listing_procs` to `translated_procs` in `src/proc_index.odin`.

Five named entries sit in the listing without a Ghidra function header: `serial_isr` (`1000:5eea`), `int01_trap` (`1000:5fe3`), `int1c_timer` (`1000:6820`), `int03_break` (`1000:684b`), and `int24_criterr` (`1000:6a0c`). Each one is its own procedure. A label inside a larger procedure stays in that procedure's comment. The bytes before `1000:0018` are the DOS entry stub.

`odin test src` checks that the procedure list matches `../disassembly/functions.txt`.

DOS and CGA sit behind `Host` in `src/host.odin`. The game will keep writing its offscreen frame. `host_blit` is the copy to the screen. Keys, the speaker, the score file, and quitting are the other seams. The timer will call into the game later. There is no interrupt vector table.

Drawing procedures are in `src/draw.odin`. Stores into CGA video memory (segment B800) and writes to port `0x3D9` stay empty stubs.

## Build

The compiler used here is the `dev-2026-11` binary in `/opt/odin-sdk`, on `PATH` as `odin`. Linking needs `clang`.

```
odin test src
odin run src
```

`src/machine.odin` embeds `../TREK28.COM` with `#load`. Rebuild after that file changes.

## Translated

| Address | Procedure | Status |
| --- | --- | --- |
| `1000:2470` | `isqrt_xlat` | tested |
| `1000:23cc` | `toroidal_distance` | tested |
| `1000:23c4`, `1000:241a` | `distance_if_same_plane` | tested. `241a` is a second copy of `23c4` |
| `1000:239b` | `add_pending_charge` | tested. `Ship_Record.pending_charge` saturates at `0xFFFF`. `damage` gains `AX >> 10` and the byte wraps |
| `1000:237b` | `add_scaled_charge` | tested. A nonzero `byte_34` shifts `AX` right twice. Flag bit `0x20` with shot bit 7 clear divides `AX` by 3. The result is added and returned |
| `1000:23b3` | `read_handicap` | tested. Returns `ids[current_side & 3][4]` |
| `1000:22a2` | `walk_planets` | tested. The name is inferred. Walks each level, including level 0 when `galaxy_levels` is 0. Levels from 3 share `planets[3]`. A zero nibble ages on frames whose low 7 bits are clear and scatters when the lifetime hits 0. Nibbles `1..0x0A` scatter while `byte_a280` is 1. Other records step their orbit when `(frame + CL) & 7` is 0 |
| `1000:226c` | `drain_invisibility` | tested. On an even frame, with no shot and flag bit `0x10` set, the invisibility byte counts down. A handicap of 4 or more skips the frames whose low two bits are clear. Zero clears bit `0x10` |
| `1000:2002` | `spawn_debris` | tested. The first debris slot with a zero lifetime receives `0xC8`, the ship's X and Y, its plane, and its team |
| `1000:1d64` | `fill_mine_slot` | tested. The name is inferred. The first empty mine slot receives lifetime `0xFA` and the ship's position, plane, side, and team, and the mine count decrements. A full side leaves the ship untouched |
| `1000:2310` | `relocate_planet` | tested. The name is inferred. Draws a planet coordinate pair until `reject_near_base` accepts it, stores type `0x0E` through `timed_type`, and clears the phase, the orbit kind, and the lifetime |
| `1000:2343` | `tick_mine_lifetimes` | tested. Lifetime 1 clears the mine and increments base stock, which wraps. Lifetime 2 decrements every call. A higher lifetime decrements when `frame_count & 7` is 0 |
| `1000:16fe` | `update_pause` | tested. A zero mask clears the delay. Bit 7 clear arms `0x8F` or counts the delay down. Bit 7 set drops a side bit when that side is out or its id does not start with `m`, and a zero low nibble clears the mask |
| `1000:1759` | `drain_key_ring` | tested. Copies up to four ring bytes into the packet. An empty ring or a zero key fills the rest with 0, or with `0x86` when the clock is stopped |
| `1000:382a` | `step_position` | tested. One step from the word table at `CS:387C`. Heading bits 2–3 rotate the vector, and both axes are masked with `0x3FFF` |
| `1000:37ac` | `move_ships_and_shots` | tested. Walks the 24 records at `8A8C`. An alive record steps on its actual impulse. Warp at impulse 11 or more charges `0x64` and adds 9 to the speed. A shot steps from `+1F`, then counts down and clears at `0x80` or `0xC0` |
| `1000:4459` | `spawn_ship` | tested. A base with no ships left, or energy at or below 200, returns carry and only clears formation, byte 34, and seek. Otherwise it spends one ship and 100 energy, zeroes the record, and fills side, team, plane, position, and a heading of index times 68 |
| `1000:1f1c` | `update_side_ships` | tested. Four records run the alive chain, a countdown, or a spawn. A side already out returns. End code 3, or a zero sum of living ships and ships remaining, wipes the base, the alive flags, id byte 5, and the score |
| `1000:221e` | `slew_heading` | tested. Actual heading steps toward desired by 1 or 2 around the 16-step circle. Seek distance `<= 0xFA` copies desired into actual |
| `1000:21af` | `step_impulse` | tested. Actual impulse steps by 1 when `impulse_wait` reaches 0, and charges `2 * gap`. A zero wait only arms the countdown |
| `1000:218b` | `slew_impulse` | tested. Slews heading, pulls a desired impulse of 11 down to 10 while warp is 0, then stores the nibble from `step_impulse` |
| `1000:20e3` | `apply_damage_thresholds` | tested. Damage from 8 clears flag bits 4 and 5. From `0x0C` it zeros seek. From `0x10` it stores weapons cooldown `0x18` on every call. From `0x14` it zeros `byte_2a` and `get_mine` |
| `1000:2055` | `charge_impulse_and_heal` | tested. A side byte of 1 zeros energy. Otherwise the weapons cooldown ticks, low energy clears warp, and every fourth frame charges the actual impulse and may heal one damage |
| `1000:210a` | `apply_energy_charge` | tested. A handicap of 3 or more halves the pending charge. Flag bits `0x44` floor energy at `0x2710`. Otherwise the charge is subtracted, a quiet frame may add 10 first, and a zero or a borrow dumps the mines and stores flag 8, or 12 when the charge was at least `0xC350`. The charge word is cleared on every path |
| `1000:3225` | `planet_array_for_record` | tested. The name is inferred. Loads the level at `SI+5`, wrapping a word at the top of the segment, and falls into `planet_array_for_level` |
| `1000:3228` | `planet_array_for_level` | tested. Levels 0, 1, and 2 select the arrays at `92CC`, `963C`, and `99AC`. Any other level byte selects `9D1C`. The count is `objects_per_level`, zero-extended |
| `1000:437a` | `mix_rng` | tested. The low byte of `frame_count` is mixed into `rng_seed`. Even parity leaves carry clear. Odd parity rotates in a set carry. The stored seed is the return value |
| `1000:41f0` | `timed_type` | tested. The name is inferred. Mode bit 0 ORs the type in AL with `0xF0` |
| `1000:4217` | `reject_near_base` | tested. The name is inferred. Carry set rejects the position. Mode bit 1 rejects when the shift-5 distance from `DS:0100` is at least DX. A base with energy rejects when the shift-4 distance is below BP. BP `0x157C` shrinks to `0x1F4` for that walk |
| `1000:425b` | `reject_near_planet` | tested. The name is inferred. Carry set when another occupied planet on this level is closer than `0x28A`. An X of 0 and the record itself are skipped. A zero `objects_per_level` walks nothing |
| `1000:428a` | `random_base_coord` | tested. The name is inferred. Keeps drawing until the low 14 bits of the seed are in `[0x5DC, 0x3A24]` |
| `1000:429b` | `random_planet_coord` | tested. The name is inferred. Same draw, accepted window `[0x1F4, 0x3E0C]` |
| `1000:42ac` | `random_planet_type` | tested. The name is inferred. The low 5 bits of the seed index the 32-byte table at `CS:42BD` |
| `1000:43b1` | `step_orbit` | tested. Kind 0 leaves the planet alone. Kind 1 steps through the 32-byte table at `CS:43F9`. Any other kind uses the 64-byte table at `CS:4419`. The phase byte wraps, and the sign-extended step is added to X and Y |
| `1000:1970` | `to_upper` | tested. `'a'..'z'` loses bit 5. Every other byte is unchanged |
| `1000:0b07` | `key_is_down` | tested. ZF is set for `'+'` and for `0xD0` |
| `1000:0b0e` | `key_is_up` | tested. ZF is set for `'-'` and for `0xC8` |
| `1000:0b15` | `toggle_player_count` | tested. A count of 1 becomes 2. Every other value becomes 1 |
| `1000:0b28` | `cycle_computer_count` | tested. Mode bits 2–3 cycle `00`, `04`, `0C`, then `00`. The other bits stay |
| `1000:2b36` | `short_delta` | tested. The name is inferred. A positive value at or above `0x2000` loses `0x4000` and stays negative. A negative value whose magnitude reaches `0x2000` comes back positive. `0x8000` returns `0xC000` |
| `1000:1cc3` | `set_invisible_bit` | tested. The name is inferred. An invisibility charge of at least 1 ORs flag bit `0x10`. A charge of 0 leaves the bit alone |
| `1000:31d1` | `decay_impulse` | tested. The name is inferred. The impulse byte decrements when seek's low 5 bits are 0, byte `0x16` has bit 2, byte `0x2A` is above 2, and the actual nibble is above 6 |
| `1000:37a1` | `cap_weapons_cooldown` | tested. The name is inferred. A cooldown above `0x0C` is stored as `0x0C` |
| `1000:2b52` | `abs_word` | tested. The name is inferred. Bit 15 selects `NEG`. `0x8000` stays `0x8000` |
| `1000:1a97` | `store_if_local_ship` | tested. AX is stored at DS:BX when `(current_side XOR local_side) & 3` is 0. A word at `FFFF` wraps onto `0000` |
| `1000:1ec1` | `ship_flag_ptr` | tested. Returns `side_flags` indexed by `current_side & 3` |
| `1000:2a0c` | `ship_ptr_from_al` | tested. AL keeps its low 2 bits. `current_side` is shifted left twice as a byte and ORed in. The record is `0x8C64` plus that index times `0x3B`. Bit 7 is the alive flag. An index of 16 or more is past the 16 ships |
| `1000:2ed4` | `add_score_div100` | tested. BL below 4 adds round(AX / 100) into that side's score. A remainder of `0x32` or more rounds up. The word add wraps |
| `1000:1cdb` | `apply_warp` | tested. The name is inferred. Seek bit 7 is cleared. Flag bits `0x44` force the actual impulse nibble to 11, then the byte is stored with desired nibble 11. Warp above `0x5A` becomes `0x64`. Otherwise it gains 10 |
| `1000:1d0f` | `emergency_stop` | tested. The name is inferred. The actual impulse nibble, or `0x14` when that nibble is above 10, is shifted left 5 and charged. Warp and the impulse byte are cleared |
| `1000:1696` | `add_energy_score` | tested. The name is inferred. Each side adds round(energy / 100) for its four living ships and round(base energy / 10). A dead ship adds nothing. The total is added to that side's score and wraps |
| `1000:16e9` | `end_two_player_sides` | tested. The name is inferred. When two players are in and the word at `side_end[0]` is nonzero, `side_end[2]` and `side_end[3]` become 3 |
| `1000:1a4d` | `scroll_message_queue` | tested. The name is inferred. The last three message lines move up, and the last line is cleared |
| `1000:2b74` | `clear_frame_scratch` | tested. The name is inferred. The 16 ships lose bytes `0x16`, `0x28`, and `0x34`, and the formation word. An alive ship also loses flag bits 0 and 1. Each base byte 0 loses its low 3 bits |
| `1000:2f24` | `cancel_close_shots` | tested. The name is inferred. Both shot bytes must be in 3..`0x7F`. A same-plane distance of `0x5A` or less stores 3 into a shot that is at least 4 |
| `1000:3f57` | `planet_team_flag` | tested. The name is inferred. Returns ZF. A nonzero planet lifetime clears it. An owner of `0xFF` sets it. Otherwise it is set when the ship team matches the owner |
| `1000:3fc1` | `store_desired_heading` | tested. The name is inferred. CH is shifted left 4 as a byte and stored in the desired heading nibble. The actual nibble stays |
| `1000:42dd` | `satellite_level` | tested. The name is inferred. CX in 3..8 indexes the 12-byte table at `CS:4306`. A table byte below `galaxy_levels` gains 10 and sets carry. Any other CX returns 0 with carry clear. The 8086 left AL unchanged on that path |
| `1000:1a68` | `beep` | tested. The name is inferred. Stores 1 in `sound_beep` when the side is local, through `store_if_local_ship`. The bytes from `1a71` stay unread |
| `1000:1b78` | `set_base_view` | tested. The name is inferred. ORs bit `0x10` into `side_flags[current_side & 3]`. The bytes from `1b7f` stay unread |
| `1000:197b` | `tick_message_countdown` | tested. The name is inferred. A zero countdown returns. At zero after the decrement it scrolls the queue, and a nonempty first line stores `0x14` |
| `1000:427d` | `place_base_coords` | tested. The name is inferred. Two draws from `random_base_coord` are stored at `SI+1` and `SI+3`. A word at `FFFF` wraps onto `0000` |
| `1000:41fa` | `place_planet_coords` | tested. The name is inferred. A planet pair is kept when `reject_near_planet` and `reject_near_base` (`BP` `0x3E8`, `DX` `0x1770`) both accept it. Either rejection draws a new pair |
| `1000:3e2a` | `discount_seek_distance` | tested. The name is inferred. Each energy threshold the ship fails to clear, from `0x61A8` down to `0x0FA0`, subtracts `0x12C` from AX while AX is at least `0x12C` |
| `1000:2be8` | `hit_base` | tested. The name is inferred. AX above `0xA0` returns. Bit 7 of the base flag is set. A shot below 4 returns. Otherwise the ship's side scores `0x1388`, the shot becomes 3, and base energy loses `0x1F4`. A negative result is stored as 0. `0x8000 - 0x1F4` stays `0x7E0C`. The local base points `sound_list` at `0x00EE` |
| `1000:2ef3` | `cancel_shots_between_sides` | tested. The name is inferred. Each side's four ships are compared with every ship of a later side, through `cancel_close_shots`. Extra records are not included |
| `1000:32e5` | `mark_planet_contact` | tested. The name is inferred. AX above `0x0FA0` returns. A zero `team_tag AND` planet byte ORs bit `0x10` into ship byte `0x28`. AX above `0x0BB8` returns. Otherwise the planet byte's low nibble indexes the 16 bytes at `CS:330B` and that byte is ORed in. The bytes at `331B` are not read |
| `1000:1998` | `edit_message_line` | tested. The name is inferred. CR, BS, or a byte in `0x20`..`0x7E` edits the line at DI. Length `0x16` or CR commits. A `X:` prefix must name `local_side` and is stripped. Any other line is kept only when `current_side` differs from `local_side`. `player_count` above 2 appends a comma and the side letter. Commit clears `0x28` bytes and returns DI advanced by `0x28`. Backspace returns DI+1 |
| `1000:2d70` | `transfer_base_stock` | tested. The name is inferred. Any frame whose low 3 bits are set only ORs bit 2 into `byte_a29c`. A multiple of 8 can move `0x32` of base energy into `0x1F4` of ship energy, or the other way when the ship is full and the base is not. Torpedoes and mines move from the base onto the ship. Bit 3 of the frame skips the mines |
| `1000:2c6d` | `close_on_base` | tested. The name is inferred. AX at or above `0x7D0` returns with carry clear. A flag byte at or below `0x0C` drains base energy from `(flags - 2) << 3`, halved at `0x12C` and again at `0x1F4`. A negative result is stored as 0. A higher flag byte sets base color bits as AX falls, and below `0xFA` charges the ship. A charge of at least `0x96` scores `0x3E8`, takes `0x64` from the base, and charges `0x1F4` |
| `1000:2cfa` | `reach_base` | tested. The name is inferred. A dead ship returns with carry clear. A base whose state is not 4 stores pending charge `0xC350` when AX is at most `0xFA`. State 4 docks when AX is at most `0xA0`, unless a formation link is set and AX is above `0x5F`. Docking sets flag bit 2, may set bit 6 and rewrite seek, clears damage and the base blink bit, and calls `transfer_base_stock` |
| `1000:30a4` | `scale_hit_charge` | tested. The name is inferred. A flag byte above `0x0C` returns. Otherwise that byte indexes the 13 words at `CS:30D2`. A zero word returns. The charge is the square root of the low half of `AX * 0x32`, times the word, divided by AX. `add_scaled_charge` may shrink it, and that stored amount is what the source side scores |
| `1000:2e3d` | `resolve_shot_hit` | tested. The name is inferred. Flag bits `0x44` and a matching team return before the distance. A shot with bit 7 charges `5 * (0x1EA - AX)` inside `0x1C2`, or seven gaps plus `0x19` when bit 6 is set, and a nibble below 4 does not charge. Another shot inside `0x8C` multiplies the shot byte by `8 * (0xC8 - AX) + 0x96`. A shot of at least 4 becomes 3 and uses `0x41`, unless flag bits `0x44` are set |
| `1000:3109` | `sweep_mines` | tested. The name is inferred. Each of 80 mine slots is measured against one ship. An empty slot, a dead ship, or a distance of at least `0x258` calls `decay_impulse`. A same-team mine inside `0x64` can be picked up, and those paths skip the decay. A different team sets byte `0x16` bit 2, and inside `0x104` charges from the impulse nibble and may clear byte `0x2A`. The score uses the mine owner and the amount `add_scaled_charge` stored |
| `1000:4312` | `fill_extra_record` | tested. The name is inferred. Low 3 bits of 0 store flag `0x82`. Any other draw stores `0x80` or `0x81`. X and Y are redrawn while `reject_near_base` (`BP` `0x32`, `DX` `0x1388`) rejects them. Byte `0x0B` is the next low 3 bits plus 5, plus another 5 when the flag is `0x82`. The energy word is the next low byte plus `0x64`. Multi-plane stores a level below `galaxy_levels` at byte `0x05` |
| `1000:2a26` | `range_heading` | tested. The name is inferred. Different planes return AX `0xFFFF` and leave the scratch words alone. Otherwise CH is the heading nibble from `(10 * abs Y) / abs X` and the short-delta signs. Abs X of 0, a quotient of at least `0x32`, or a product past 16 bits with abs X below 10, uses only the Y sign. CL is the shift that lets `distance_if_same_plane` return a distance other than `0xFFFF` |
| `1000:3fb3` | `seek_in_range` | tested. The name is inferred. AX above BX returns. Equal and below store AX as the seek distance and fall into `store_desired_heading` with CH from `range_heading`. A different plane returns AX `0xFFFF`, so the store runs only when BX is `0xFFFF` |
| `1000:3f6a` | `paced_seek` | tested. The name is inferred. AX at or above BX returns. Below that, the seek distance is stored. At most `0xC8`, warp is cleared and the desired impulse nibble steps down from 5. The heading is stored only when the value left in AX is above 10, and after the impulse path that value is the low byte |
| `1000:30ec` | `sweep_ship_mines` | tested. The name is inferred. Each of the 16 ships at `8C64` with flag bit 7 set is passed to `sweep_mines`. A clear bit skips that ship |
| `1000:2e02` | `walk_shots` | tested. The name is inferred. A nonzero shot is tried on every other alive ship. A same-team target whose byte `0x34` is nonzero is skipped. The shot byte the later targets see is whatever the earlier hit stored |
| `1000:2ba7` | `walk_base_shots` | tested. The name is inferred. An alive ship whose shot is set, on a different team from a live base, is measured at the shot object with shift 1 and passed to `hit_base`. A shot that becomes 3 is what the later bases see |
| `1000:2c1e` | `approach_bases` | tested. The name is inferred. A flag byte of 0 skips the ship. Otherwise bit 2 is cleared. A different-team live base uses shift 4 and `close_on_base`. A same-team live base uses shift 0 and `reach_base`. Bit 6 is cleared unless bits 7 and 2 are both still set |
| `1000:3066` | `bump_close_ships` | tested. The name is inferred. AX plus 2 above `0x9C4` returns. Both ships scale-charge each other with that sum. The sum above `0x78` returns. Otherwise both weapon bytes add 2 and each ship is charged its own energy shifted right 3. `scale_hit_charge` does nothing when the flag byte is above `0x0C` |
| `1000:2f9d` | `meet_ships` | tested. The name is inferred. A zero flag byte on SI returns. A distance above `0x7D0` returns. The same team returns above `0x12C`, or unless both teams are `0x20` and DI's flag bits `0x44` are clear. Then both weapon bytes become 2, and DI's impulse nibble above 6 is decremented twice. Different teams call `bump_close_ships`. Each ship's low flag bits then rise when the distance is inside `0x7D0`, or inside `0x3E8` when the other ship has flag bit 4, a clear shot high nibble, and this ship's energy is at most `0x9C40` |
| `1000:2f65` | `meet_ships_between_sides` | tested. The name is inferred. Each side's four ships are compared with every ship of a later side whose flag byte is nonzero, through `meet_ships`. A zero flag byte skips that ship. Ships on the same side are not compared. Extra records are not included |
| `1000:36b5` | `tend_extra_records` | tested. The name is inferred. A count of 0 runs zero times. Each counted record decrements its energy, and a result of 0 calls `fill_extra_record`. A living ship without flag bits `0x44` is measured. Kind 2 engages when ship energy is at most `0xBB8` or damage is at least 9. Other kinds engage when the shot high nibble is set or flag bit 4 is clear. Inside `0x3E80` the seek is stored. Inside `0x15E`, kind 0 charges the ship's energy divided by `0x3C`, kind 1 adds 2 to the weapon byte, and kinds 2 and 3 repair the ship. `slew_heading` then runs on the extra record |
| `1000:333b` | `ignore_planet_kind` | tested. The name is inferred. Planet nibbles 8 and 9 of the word table at `CS:331B` land on one `RET`. Ghidra did not list this address |
| `1000:3352` | `charge_invisibility` | tested. The name is inferred. Planet nibble 1. An impulse nibble of 2 or more returns. Seek bit 4 returns. Invisibility adds `0x14` and the byte wraps. Below `0x63`, planet byte 9 increments, and a value still below `0x0A` returns. At `0x63` or above, invisibility is stored as `0x63`. The tail stores byte 9 as 0, lifetime `0x14`, and seek `0x80` |
| `1000:341c` | `stock_torpedoes` | tested. The name is inferred. Planet nibble 5. An impulse nibble of 3 or more returns. Seek bit 4 returns. Torpedoes below `0x0A` increment, and so does planet byte 9. Byte 9 still below `0x0F` returns. Otherwise seek becomes `0x80`, byte 9 becomes 0, and lifetime becomes `0x1E` |
| `1000:33f4` | `raise_byte_2a` | tested. The name is inferred. Planet nibble 3. An impulse nibble of 4 or more returns. Otherwise seek becomes `0x80` and lifetime becomes `0x21`. The first ship in the formation chain whose byte `0x2A` is below 8 is stored as 8, and the walk stops. A byte already at 8 follows the formation word. Zero ends the chain |
| `1000:344a` | `copy_base_position` | tested. The name is inferred. Planet nibble 4. Seek bits `0x1B` return. Bit 4 is already in that mask. Otherwise lifetime becomes `0x0F` once, and this ship and each formation link copy X, Y, and plane from the base. `1000:347b` jumps here when its draw is 8 |
| `1000:35d4`, `1000:35d8`, `1000:35dc`, `1000:35e0` | `set_linked_plane` | tested. The name is inferred. Planet nibbles 10 through 13. Each entry loads a plane of 0, 1, 2, or 3 and falls into the same body. Seek bit 4 returns. Otherwise seek becomes `0x80`, lifetime becomes 5, and this ship and each formation link store that plane |
| `1000:333c` | `charge_planet_distance` | tested. The name is inferred. Planet nibble 0. AX above `0x64` returns. Otherwise `add_scaled_charge` receives `(0x8C - AL) * 2 + 0x32`. AL is the low byte of the distance |
| `1000:3685` | `charge_planet_scatter` | tested. The name is inferred. Planet nibble 15. The charge always runs: `(0xFA - AL) * 2 + 0x32`, and the byte subtract wraps. AX above `0x50` then returns. Otherwise this ship and each formation link store Y as planet X XOR planet Y, and X as that word XOR `0x1342` |
| `1000:3387` | `grant_planet_energy` | tested. The name is inferred. Planet nibble 2. An impulse nibble of 4 or more returns. Seek bit 4 returns. A nonzero formation adds `0x2EE`, then energy always adds `0x3E8`. Damage of 3 or more loses 3. At `0x7530` energy loses `0xC8`, then `0x28A` at `0xAFC8`, then clamps to `0xC350`. Planet byte 9 increments. At `0x14`, seek bit 7 is set and byte 9 becomes the next `mix_rng` low 3 bits plus 1, and lifetime becomes `0x1E` |
| `1000:35fd` | `balance_planet_energy` | tested. The name is inferred. Planet nibble 14. An impulse nibble of 2 or more returns. Seek bit 4 returns. Energy at or below `0x2710`, or get-mine bit 0, adds `0x3E8` and decrements planet byte 9 unless that byte is 0 or energy is above `0xAFC8`. Otherwise energy at least `0x2EE0` and byte 9 below `0xFA` subtract `0x3E8` and increment byte 9. A base state of 0 and byte 9 at least `0x7D` swap X and Y with the base, store byte 9 times `0x64` as base energy, set the base state to 4, and OR `0x0F` into the planet byte |
| `1000:3583` | `renew_ship` | tested. The name is inferred. Planet nibble 7. An impulse nibble of 3 or more returns. Seek bit 4 returns. Energy above `0x7D0` returns. Otherwise the ship is refilled, damage is cleared, lifetime becomes `0x3C`, and weapons are capped. When the next `mix_rng` low 2 bits are zero, `place_planet_coords` runs and the planet's team byte becomes `0xFF`, lifetime `0x0A`, and byte 8 becomes 0 |
| `1000:347b` | `dispatch_planet_kind` | tested. The name is inferred. Planet nibble 6. An impulse nibble of 3 or more returns. Seek bit 4 returns. Seek's low 5 bits must be 0 or `0x0A`. The next `mix_rng` low nibble selects the path. 0 increments base ships when the state is 4, and stores `0x00F8` at `sound_list` when the base side matches `local_side`. 1 through 4, and any path that falls through, clear the byte at SI+`0x0E` and add `0x2710` to energy. Energy clamps at `0xC350`. Above `0x2EE0`, or with bit 4 clear, the added energy stays. Otherwise the ship is repaired and weapons are capped. 5 through 7 store `0x14` torpedoes when the count is at most `0x0A`. 8 jumps to `copy_base_position` and skips the tail. 9 stores invisibility `0x63` when it is at most `0x5A`. `0x0A` through `0x0D` place this ship and each formation link at one coordinate pair, and a zero low 3 bits with byte `0x29` bit 0 clear stores 1. `0x0E` and `0x0F` store byte `0x2A` as 0 when it was above 2, otherwise `0x0A`, and clear get-mine. Every path except 8 sets lifetime `0x19` and seek `0x80` |

`Ship_Record` in `src/ds.odin` is one ship. `DS_Segment.ships` is `[4][4]Ship_Record` and `extra_records` is `[8]Ship_Record`. `Machine.ds` stays a raw segment for the image copy and for an offset that is only known at runtime.

Word arithmetic wraps through `intrinsics.overflow_add` and `overflow_sub` in `src/cpu.odin`. A shift of 16 or more yields 0.

## Next

`1000:1ee6` updates every side. It calls `walk_planets` and `1000:202f` before `update_side_ships`. `1000:202f` ages debris and, at expiry, calls `1000:ac37`. Those stay unported until `ac37` is an explicit decision: check the embedded COM, or a stub that returns.

`1000:3247` calls through the word table at `CS:331B`. Every target is translated. `1000:31f0` and `1000:2b5b` stay unported until `1000:3247` is translated. `1000:1ee6` and `1000:202f` stay unported until `1000:ac37` is an explicit decision.

How to resume on another machine is in `RESUME.md`.
