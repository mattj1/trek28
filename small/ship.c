/* ship.c
 * Ship-record functions. The command gates pass SI.
 *
 * arm_invisible: the I command, once per ship in the formation.
 * A charge of at least 1 sets the invisible flag, bit 0x10.
 *
 * warp_ship: the W command, once per ship in the formation.
 * The desired impulse nibble becomes 11. The actual nibble
 * becomes 11 when ship_flags & 0x44 is already set. The warp
 * timer gains 10 while it is 0x5A or below, and becomes 0x64
 * above that.
 *
 * add_pending_charge is FUN_1000_239b. DI is the ship and AX
 * is the charge. The gate restores both, and BX as well.
 *
 * ship_ptr_from_al is FUN_1000_2a0c. AL & 3 is the ship on
 * current_side. The gate copies the pointer to SI and tests
 * ship_flags bit 7.
 *
 * enforce_damage is FUN_1000_20e3. DI is the ship. Rising
 * damage clears flags and seek, sets the weapon cooldown,
 * then clears the mine bytes.
 *
 * spawn_debris is FUN_1000_2002. DI is the destroyed ship.
 * The first empty wreck slot takes its position, team, and plane.
 *
 * slew_heading is FUN_1000_221e. DI is the ship. The high
 * nibble of ship_heading is the desired heading and the low
 * nibble steps toward it.
 *
 * fill_mine_slot is FUN_1000_1d64. SI is the mine array and
 * DI is the ship. The first empty slot of 20 takes the ship
 * position, plane, team, and own side, with lifetime 0xFA.
 * A full array leaves ship_mines unchanged.
 *
 * charge_impulse_and_heal is FUN_1000_2055. DI is the ship.
 * A side byte of exactly 1 stores energy 0. Otherwise the
 * impulse nibble spends energy every fourth frame, and a
 * slow ship heals one damage on that frame.
 *
 * step_impulse is FUN_1000_21af. AL is the impulse byte.
 * The high nibble is desired and the low nibble is actual.
 * The gate returns the actual nibble in BL and keeps BH.
 *
 * slew_impulse is FUN_1000_218b. DI is the ship. It slews
 * the heading, pulls a desired impulse nibble of 11 or more
 * down by one while warp is 0, then steps the actual nibble.
 *
 * drain_invisibility is FUN_1000_226c. DI is the ship. On an
 * even frame, with no shot and flag bit 0x10 set, the
 * invisibility byte counts down. Handicap 4 or more skips a
 * frame whose low two bits are clear. Zero clears bit 0x10.
 *
 * spawn_ship is FUN_1000_4459. DI is the ship and CL is the
 * slot. A base with no ships left, or energy at or below 200,
 * returns carry after clearing formation, byte 34, and seek.
 * Otherwise it spends one ship and 100 energy, zeroes the
 * record, and fills it. The gate turns a nonzero return into
 * carry and restores DI and CX.
 *
 * apply_energy_charge is FUN_1000_210a. DI is the ship.
 * Handicap 3 or more halves the pending charge. Flag bits
 * 0x44 shift it further and floor a high energy at 0x2710.
 * The other path can add 10, then subtracts the charge. A
 * zero or a borrow dumps one mine per mine carried and
 * replaces the flag byte. A full mine list does not decrement
 * the count, so that dump repeats. Pending charge ends at 0.
 *
 * update_side_ships is FUN_1000_1f1c. DI is the first of
 * four ships. Bit 7 runs the charge, slew, drain, damage,
 * and energy calls. A cleared bit counts the flag down, and
 * zero calls spawn_ship or spawn_debris. The tail writes
 * the side sum. A nonzero end code wipes that side's own
 * four records in the data image.
 *
 * update_all_ships is FUN_1000_1ee6. It walks planets, ages
 * wrecks, ticks mines, then updates sides 0 through 3.
 * current_side is stored before each side. The ship pointer
 * is that side's first record.
 *
 * age_debris is FUN_1000_202f. The low byte of frame_count
 * must have its low 3 bits equal to 4. Each of the 48 wrecks
 * with a nonzero lifetime counts down. Hitting 0 calls the
 * checksum stub. The other six bytes of the slot stay.
 *
 * tick_mine_lifetimes is FUN_1000_2343. Four bases, 20 mines
 * each. A lifetime of 1 clears and increments base_mines.
 * A lifetime of 2 decrements on every call. A higher lifetime
 * decrements when the low 3 bits of frame_count are clear.
 *
 * step_position is FUN_1000_382a. DI is a position record
 * and AX is the heading in AL and the speed in AH. The
 * speed byte minus 1 selects a row of turn_pairs. Heading
 * bits 0 and 1 select the pair. Bits 2 and 3 rotate it.
 * Both axes are masked with 0x3FFF.
 *
 * move_ships_and_shots is FUN_1000_37ac. It walks the eight
 * records at 0x8A8C and then the sixteen ships. Flag bit 7
 * steps the ship from the impulse nibble. Impulse 0x0B or
 * more, a nonzero warp byte, and energy of at least 0x07D0
 * decrement warp, charge 0x64, and add 9 to that step.
 * A shot below 4 stores shot << 2 in the high byte of
 * ship_shot_heading. The shot byte then counts down, and
 * 0x80 or 0xC0 becomes 0.
 *
 * clear_frame_scratch is FUN_1000_2b74. The sixteen ships
 * lose byte 16, byte 28, the formation word, and byte 34.
 * Flag bit 7 also clears flag bits 0 and 1. Each base HUD
 * byte loses its low 3 bits.
 *
 * drain_key_ring is FUN_1000_1759. Up to four nonzero keys
 * are copied from the ring at 0x00E5 into key_packet. The
 * read pointer wraps from 0x00ED back to 0x00E5. An empty
 * ring or a zero key fills the remaining packet bytes with
 * 0, or with 0x86 when clock_enable is 0. A zero key is
 * consumed before that fill.
 *
 * scroll_message_queue is FUN_1000_1a4d. Lines 1, 2, and 3
 * move onto lines 0, 1, and 2. Line 3 is then cleared.
 * Each line is 0x28 bytes.
 *
 * tick_message_countdown is FUN_1000_197b. A zero countdown
 * returns. Any other value decrements. Reaching 0 scrolls
 * the queue, and a nonzero first byte stores 0x14 back.
 *
 * to_upper is FUN_1000_1970. A byte from 'a' through 'z'
 * loses bits 5 and 7. Every other byte stays as it is.
 *
 * edit_message_line is FUN_1000_1998. DI is the edit line.
 * Byte 1 is the length and the text starts at byte 2.
 * message_char is CR, BS, or a byte from 0x20 through
 * 0x7E. Anything else returns carry. Length 0x16, or CR,
 * commits. A second byte of ':' keeps the line when the
 * first byte minus 'A' equals local_side and the length
 * is at least 3. Any other second byte is kept when
 * current_side differs from local_side. The gate leaves
 * DI and reloads AL from message_char. Carry is the return.
 *
 * lookup_key is FUN_1000_1884. current_side selects the
 * edit line in pad_89ec. A nonzero first byte edits that
 * line. A return of 0 goes back to the caller. A return of
 * 1 scans the tail table with the raw message_char. An idle
 * line returns the uppercased key and scans the flight
 * table. The gate sets DI and jumps to a match.
 *
 * dispatch_ship_keys is FUN_1000_1837. SI is the ship.
 * Four sides store current_side, then keep that ship when
 * the side flag already has bit 0x10. Otherwise the flag
 * selects a ship, and a zero ship_flags calls set_base_view.
 * The offset is stored at selected_ship. Up to four keys
 * from each 5-byte group in pad_a212 are stored in
 * message_char and passed to call_lookup_key. A zero key
 * ends the group. The ship is reloaded from selected_ship
 * after each key. current_side is 4 on return.
 *
 * poll_key is FUN_1000_17c1. It reads one key through
 * platform_key. Insert and Delete, and any key whose ASCII
 * byte is 0, return the scancode with bit 7 set. Key 0x86
 * and Ctrl-D are swallowed. Ctrl-S toggles the speaker.
 * The Ctrl-C that lands on 2 returns 0x85. Ctrl-F toggles
 * the font between 0x28CD and 0x311D. Ctrl-P toggles the
 * palette and calls set_palette. Those keys continue the
 * poll. Any other key clears ctrl_c_count and returns.
 * fill_key_ring returns when this byte is 0.
 *
 * fill_key_ring is FUN_1000_178f. It polls until the byte
 * is 0. Each key is stored at key_write. The pointer
 * increments, and 0x00ED wraps to 0x00E5. When that
 * pointer equals key_read, the key is dropped and
 * sound_beep is set to 2. play_game and FUN_1000_5d22
 * read nothing back.
 *
 * end_two_player_sides is FUN_1000_16e9. player_count
 * must be 2, and side_end[0] or side_end[1] must be
 * nonzero. Then side_end[2] and side_end[3] become 3.
 * The first two bytes stay as they were. FUN_1000_15d2
 * reads nothing back.
 *
 * add_energy_score is FUN_1000_1696. Each side adds
 * round(ship_energy / 100) for ships whose flag bit 7 is
 * set, plus round(base_energy / 10). A remainder of 50
 * or 5 rounds up. The word is added to side_score and
 * wraps. The eight records ahead of the ships stay.
 * FUN_1000_15d2 reads nothing back.
 *
 * add_score_div100 is FUN_1000_2ed4. BL is the side and
 * AX is the amount. A side of 4 or more returns. BH is
 * ignored. The amount is divided by 100, and a remainder
 * of 50 rounds up. The word is added to side_score and
 * wraps. CX and DX stay. Callers read nothing else back.
 *
 * hit_base is FUN_1000_2be8. AX above 0xA0 returns.
 * Otherwise base_hud bit 7 is set. A shot below 4 returns.
 * A base whose side equals local_side points sound_list at
 * the divisor list at DS:00EE. The ship's own side scores
 * 0x1388. The shot becomes 3. Base energy loses 0x1F4.
 * The sign bit of that difference stores 0. 0x8000 - 0x1F4
 * stays, because its high bit is clear. CX stays.
 * FUN_1000_2ba7 reads nothing else back.
 *
 * close_on_base is FUN_1000_2c6d. AX of 0x7D0 or more
 * returns. A flag byte of 0x0C or less drains the base
 * when the distance is at most 0x3E8 and the flags are
 * at least 2. The drain is (flags - 2) shifted left 3,
 * then right once at 0x12C and again at 0x1F4. A larger
 * flag byte sets ship_byte_16 bit 0 and base_hud bits
 * by distance. Below 0xFA the charge is (0x12C -
 * distance) shifted left, and once more when base_alive
 * is not 4. A charge below 0x96 is passed through.
 * Otherwise the cooldown becomes 0x10, the side scores
 * 0x3E8, the base loses 0x64, and the charge is 0x1F4.
 * The sign bit of an energy difference stores 0.
 * add_scaled_charge calls FUN_1000_237b. SI and DI stay.
 * FUN_1000_2c1e reads nothing else back.
 *
 * transfer_base_stock is FUN_1000_2d70. The low 3 bits
 * of frame_count nonzero only OR bit 2 into byte_a29c.
 * Otherwise the byte is cleared. Ship energy at or
 * below 0x2710 with base energy above 0x64 takes 0x32
 * from the base and adds 0x1F4 to the ship. Otherwise
 * bit 0 is set. In that case ship energy at or above
 * 0x3A98 and base energy in [0x19, 0x4E20) moves 0x64
 * onto the base, takes 0x3E8 from the ship, and
 * increments a base torpedo stock of 0x63 or less.
 * A ship with fewer than 10 torpedoes takes one from
 * a nonzero base stock, or bit 1 is set. Frame bit 3
 * skips the mines. Otherwise a ship with fewer than
 * 5 mines takes one, or bit 2 is set. The compare of
 * the byte with 7 falls through. SI and DI stay.
 * FUN_1000_2cfa sets the carry and reads nothing else
 * back.
 *
 * reach_base is FUN_1000_2cfa. Flag bit 7 clear returns.
 * A base whose alive byte is not 4 stores pending charge
 * 0xC350 when the distance is at most 0xFA. Alive 4
 * returns above 0xA0, and above 0x5F when the formation
 * word is nonzero. Otherwise flag bit 2 is set. A seek
 * nibble of 4 becomes seek 0x80 and counts as nibble 0.
 * While flag bit 6 is clear, a distance below 0x3C stores
 * impulse 0x11 when the impulse byte is 0. A distance of
 * 0x3C or more sets bit 6, and nibble 0 clears the
 * impulse, stores seek 7, and copies own_side into
 * fire_control. The dock path clears damage, clears
 * base_hud bit 7, and calls transfer_base_stock.
 * SI and DI stay. FUN_1000_2c1e has CX on the stack
 * and reads nothing else back.
 *
 * approach_bases is FUN_1000_2c1e. DI walks the 16
 * ships. A flag byte of 0 skips the ship. Any other
 * flag byte clears bit 2, then the four bases are
 * walked. A base whose alive byte is 0 is skipped.
 * A different team measures at shift 4 and calls
 * close_on_base. The same team measures at shift 0
 * and calls reach_base. Bit 6 is then cleared unless
 * bits 7 and 2 are both set. FUN_1000_2b5b reads
 * nothing back.
 *
 * cancel_close_shots is FUN_1000_2f24. Both shot
 * bytes must be in 3..0x7F. The shot position at
 * ship_shot is measured at shift 1. A distance
 * above 0x5A leaves both shots. Otherwise a shot
 * of 4 or more is stored as 3. A shot of 3 stays 3.
 * CX stays. FUN_1000_2ef3 loops on it. SI and DI
 * stay. The caller reads nothing else back.
 *
 * cancel_shots_between_sides is FUN_1000_2ef3.
 * Side 0 is paired with sides 1 through 3, side 1
 * with sides 2 and 3, and side 2 with side 3.
 * Each pair calls cancel_close_shots. A zero flag
 * is still compared. FUN_1000_2b5b reads nothing
 * back.
 *
 * resolve_shot_hit is FUN_1000_2e3d. SI is the
 * shooter and DI is the target. Flag bits 0x44 and
 * the same team return before the distance. The
 * shot is measured at shift 2. Bit 7 sets byte 0x16
 * bit 5 within 0x258, and inside 0x1C2 charges 5
 * times the gap from 0x1EA. Bit 6 makes that 7 times
 * the gap plus 0x19. A nibble below 4 charges
 * nothing. Any other shot sets bit 1 when the teams
 * differ and the distance is within 0x258. Inside
 * 0x8C the charge is the shot times 8 times the gap
 * from 0xC8, plus 0x96. A shot of 4 or more with
 * flag bits 0x44 returns. Otherwise that shot
 * becomes 3 and the factor is 0x41. The multiply
 * keeps the old shot and the low 16 bits.
 * add_scaled_charge charges the target. The amount
 * it returns scores the shooter's own side.
 * FUN_1000_2e02 has CX on the stack. SI and DI stay.
 *
 * walk_shots is FUN_1000_2e02. SI walks the 16
 * ships. A shot byte of 0 skips that ship.
 * Otherwise DI walks the same 16. Flag bit 7
 * clear skips a target, and so does the shooter
 * itself. A nonzero ship_byte_34 and the same
 * team also skip. Every other target is passed
 * to resolve_shot_hit. A shot that changes is
 * what the later targets see. FUN_1000_2b5b
 * reads nothing back.
 *
 * scale_hit_charge is FUN_1000_30a4. SI is the
 * source ship and DI receives the charge. AX is
 * the amount. A flag byte above 0x0C returns.
 * Otherwise that byte selects one of the 13
 * range words. A zero word returns. The charge
 * is the square root of the low half of AX times
 * 0x32, times that word, divided by AX.
 * add_scaled_charge may shrink it, and the amount
 * it returns scores the source side. FUN_1000_3066
 * reads AX back. DX stays. SI and DI stay.
 *
 * bump_close_ships is FUN_1000_3066. SI and DI
 * are the two ships. AX is the distance. Two is
 * added, and a sum above 0x9C4 returns. Each
 * ship then scale-charges the other with that
 * sum. A sum above 0x78 returns. Otherwise both
 * weapon bytes add 2, and each ship is charged
 * its own energy shifted right 3.
 * FUN_1000_2f9d reads the original distance
 * back. SI and DI stay.
 *
 * meet_ships is FUN_1000_2f9d. SI and DI are
 * the two ships. A zero flag on SI returns.
 * Otherwise the ships are measured at shift 3.
 * A distance above 0x7D0 returns. The same team
 * returns above 0x12C, unless both team bytes
 * are 0x20 and DI flag bits 0x44 are clear.
 * Both weapon bytes are stored as 2. DI's
 * impulse nibble above 6 is decremented twice.
 * Different teams call bump_close_ships. DI is
 * marked, then SI. The limit is 0x7D0, or
 * 0x3E8 when that ship's energy is at most
 * 0x9C40, the other shot's high nibble is 0,
 * and the other flag has bit 0x10. Inside the
 * limit, byte 0x16 gains bit 6. A living flag
 * stores a greater byte whose low bits are 1,
 * 2, or 3 by half and quarter of the limit.
 * FUN_1000_2f65 has CX on the stack. SI and DI
 * stay.
 *
 * meet_ships_between_sides is FUN_1000_2f65.
 * SI starts at the ships. DI starts one side
 * later. The outer count is 12, then 8, then
 * 4. A zero flag on DI skips that ship. Each
 * live later ship meets the four ships of
 * each earlier side, slot 0 through slot 3.
 * An earlier flag of 0 still calls meet_ships.
 * Ships on one side are not paired. The extra
 * records stay outside the walk.
 * FUN_1000_2b5b reads nothing back.
 *
 * planet_team_flag is FUN_1000_3f57. SI is the
 * ship and DI is the planet. A nonzero lifetime
 * returns 1. Owner 0xFF returns 0. Otherwise
 * 0 means the ship team matches planet_byte_0a.
 * Callers test ZF with JNZ. BX stays.
 * FUN_1000_3247 indexes with it.
 * SI and DI stay.
 *
 * mark_planet_contact is FUN_1000_32e5. SI is
 * the planet and DI is the ship. AX is the
 * distance. A distance above 0xFA0 returns.
 * A zero team_tag AND planet_type ORs 0x10
 * into ship_byte_28 and returns. A distance
 * above 0xBB8 returns. Otherwise the low
 * nibble selects 04, 01, 08, 80, 02, 40, or
 * 20, and nibbles 0 and 8 through 15 select 0.
 * That byte is ORed in. CX is on the stack.
 * SI and DI stay. FUN_1000_3247 reads nothing
 * else back.
 *
 * decay_impulse is FUN_1000_31d1. DI is the
 * ship. A seek whose low 5 bits are nonzero
 * returns. Byte 0x16 bit 2 clear returns.
 * ship_byte_2a at or below 2 returns. An
 * impulse low nibble at or below 6 returns.
 * Otherwise the impulse byte decrements.
 * CX is on the stack. SI stays.
 * FUN_1000_3109 reads nothing else back.
 *
 * sweep_mines is FUN_1000_3109. DI is the
 * ship. team_tag starts at 0 and ends at 4.
 * Eighty mine slots are walked. An empty
 * slot, a dead ship, or a distance of at
 * least 0x258 decays. A same-team mine inside
 * 0x64 can be picked up. A different team
 * sets byte 0x16 bit 2 and, inside 0x104,
 * charges from the impulse nibble. The score
 * uses the amount add_scaled_charge returns.
 * CX is on the stack. DI stays.
 * FUN_1000_30ec reads nothing else back.
 *
 * sweep_ship_mines is FUN_1000_30ec. DI walks
 * the 16 ships. Flag bit 7 calls sweep_mines.
 * A clear bit skips that ship.
 * FUN_1000_2b5b reads nothing back.
 *
 * walk_base_shots is FUN_1000_2ba7. SI walks
 * the four bases. DI walks the 16 ships.
 * Flag bit 7, a different team, a nonzero
 * shot, and a live base call hit_base with
 * the shot measured at shift 1.
 * FUN_1000_2b5b reads nothing back.
 *
 * cap_weapons_cooldown is FUN_1000_37a1. DI is
 * the ship. A weapons cooldown above 0x0C is
 * stored as 0x0C. BX stays for FUN_1000_36b5.
 * SI stays. CX is on the stack.
 *
 * short_delta is FUN_1000_2b36. BX is a
 * coordinate difference. Bit 15 clear and BX
 * below 0x2000 returns BX. A larger word
 * subtracts 0x4000. Bit 15 set negates, and
 * a magnitude below 0x2000 negates again.
 * 0x8000 returns 0xC000. Both callers in
 * FUN_1000_2a26 store BX.
 *
 * abs_word is FUN_1000_2b52. BX is a word.
 * Bit 15 clear returns BX. Bit 15 set
 * negates. 0x8000 stays 0x8000. The second
 * caller in FUN_1000_2a26 still has
 * 10 * abs(Y) in DX:AX. Both callers store BX.
 *
 * range_heading is FUN_1000_2a26. SI and DI are
 * position records. Different levels return
 * 0xFFFF and leave the scratch words. The same
 * plane stores the short deltas and their
 * absolute values. CH is the heading nibble.
 * CL is the shift passed to distance_or_far.
 * AX is the distance.
 *
 * seek_in_range is FUN_1000_3fb3. SI is the extra
 * record and DI is the ship. BX is the distance
 * limit. A distance above BX returns that distance
 * and leaves BX. Equal and below store the seek
 * distance, set BX to the distance, and replace
 * the high heading nibble. A different plane
 * returns 0xFFFF. The caller's CH is used only
 * when that value is stored.
 *
 * tend_extra_records is FUN_1000_36b5. The count
 * byte selects how many records at 0x8A8C run.
 * A count of 0 wraps through 65536 passes. Each
 * pass decrements energy and refills on 0.
 * Kind 2 engages a live ship at energy 0xBB8 or
 * below, or at damage 9 or more. Other kinds
 * engage on a shot high nibble, or when flag
 * bit 4 is clear. Bits 0x44 and a dead ship
 * skip. One limit starts at 0x3E80 and only
 * shrinks. A distance above 0x15E skips the
 * effect. Kind 0 sets byte 0x16 bit 4. Shot
 * bit 7 below energy 0x15 stores 1 and returns.
 * At 0x64 or below it charges energy / 0x3C.
 * Kind 1 sets bit 3 and, at 0x55 or below,
 * adds 2 to the weapons byte. Kinds 2 and 3
 * at 0x64 or below repair the ship and store
 * energy 1. Energy above 4 then drops by 3
 * on the drain path. slew_heading runs after
 * all sixteen ships. FUN_1000_2b5b reads
 * nothing back.
 *
 * discount_seek_distance is FUN_1000_3e2a. SI is
 * the ship and AX is the distance. Six unsigned
 * thresholds, descending. Energy above a threshold
 * returns the distance. Otherwise a distance below
 * 0x12C returns, and a distance at or above 0x12C
 * loses 0x12C. Energy above 0x61A8 subtracts
 * nothing. Energy at or below 0x0FA0 can subtract
 * six times.
 *
 * steer_shot is FUN_1000_3e85. SI is the ship. The
 * low byte of the shot heading is saved, then each
 * live base and each living ship of another team
 * can replace it with a closer heading. Shot bits
 * 0x44 quarter the best distance. At 0x190 or below
 * the saved heading is stored. Otherwise the low
 * nibble steps toward it. The high byte of the shot
 * heading stays. _steer_side_ships calls this
 * function and reads nothing back.
 *
 * store_desired_heading is FUN_1000_3fc1. SI is the
 * ship. CH is the heading byte. Four byte shifts
 * move its low nibble to the high nibble. That
 * value replaces the high nibble of ship_heading.
 * The low nibble stays. BX is the seek distance
 * the callers still read.
 *
 * paced_seek is FUN_1000_3f6a. SI is the ship and
 * DI is the other record. BX is the distance limit.
 * A distance at or above BX returns that limit and
 * leaves the ship. A closer distance is stored in
 * ship_seek_distance and becomes the limit. At
 * 0xC8 and below, warp is cleared and the impulse
 * low nibble steps down from 5. An equal bound
 * steps too. The heading is stored when the
 * distance is above 10. _dispatch_seek keeps the
 * returned limit for the next planet.
 *
 * dispatch_seek is FUN_1000_39bf. SI is the ship.
 * AL is the seek kind and AH is the side mask.
 * BX is the kind 0x0D probe. CX is the heading
 * word a different plane keeps. The seek distance
 * becomes 0xFFFF first. Kind 1 scans untagged
 * planets. The first candidate drops the 0x9C40
 * sentinel. A distance above the running limit,
 * or above 0x270F, is skipped. Nothing found
 * stores seek 0x80. Kinds 2, 3, 5, 9, 0x0A, and
 * 0x0E pace a planet whose tag bit is set, whose
 * low nibble matches, and whose team flag is 0.
 * Kind 0x0E and kind 0x0B use limit 0x4E20.
 * Kind 0x0B returns first when energy is above
 * 0x0BB8. Kind 4 reads this side's base. Energy 0
 * stores seek 0x80. Otherwise the base distance
 * is stored, and the heading is stored at 0x3E80
 * or below. Nibble 4 planets then pace against
 * that distance. Kind 6 walks the four bases and
 * clears seek bits above the low 6. The same
 * team, energy 0, and a fire-control miss are
 * skipped. A closer or equal raw distance is
 * stored. The discounted distance ORs 0xC0 at
 * 0x384 or below and adds 4, 2, and 1 to the
 * heading at 0x2BC, 0x1F4, and 0x1DB. Kind 7
 * walks the sixteen ships with limit 0x1D4C and
 * the same seek mask. Kind 8 uses limit 0x1770
 * and adds the ship X high bits. Kind 0x0C
 * requires the team flag before the nibble, then
 * a live base selected by that nibble.
 * current_side stays. Kind 0x0D measures the
 * homing record at ship+0x2C. A probe above
 * 0xFFF0 stores seek 0x80. The probe is the
 * incoming BX when the distance is 0xFFFF, and
 * the absolute X word otherwise. A distance at
 * 0x28 or below clears impulse and stores seek
 * 0x80. Bit 0x10 joins the ship selected by
 * current_side and the low two seek bits. A dead
 * target stores seek 0x80. Past 0xFA the distance
 * and heading are stored. Inside 0xFA both byte
 * 0x34 values become 1, the target place, warp,
 * and heading are copied, the formation chain is
 * linked, and energy, torpedoes, and invisibility
 * are shared. _steer_side_ships calls this function
 * and reads nothing back.
 *
 * steer_side_ships is FUN_1000_3991. AL is the side
 * and is stored in current_side. AH is the team tag
 * passed to dispatch_seek. Slots 0 through 3 of that
 * side are visited. A shot from 4 through 0x7F is
 * steered. Seek low 5 bits other than 0 call
 * dispatch_seek with that tag and the BX and CX
 * this call was entered with. The same pair reaches
 * every slot. _steer_every_side calls this four
 * times, with AH 0x80, 0x40, 0x20, and 0x10, and
 * passes the same BX and CX to every side.
 *
 * steer_every_side is FUN_1000_3974. It visits sides
 * 0 through 3 with those tags. play_game reads
 * nothing back.
 *
 * platform_key, in platform.c, is the key source. Another
 * platform replaces that function. The DOS build calls bios_key.
 */

#include "game.h"

void cdecl arm_invisible(SHIP *ship)
{
    if (ship->ship_invisibility >= 1)
        ship->ship_flags |= 0x10;
}

void cdecl warp_ship(SHIP *ship)
{
    unsigned char actual;

    ship->ship_seek &= 0x7f;
    actual = ship->ship_impulse & 0x0f;
    if (ship->ship_flags & 0x44)
        actual = 0x0b;
    ship->ship_impulse = (unsigned char)(actual | 0xb0);
    if (ship->ship_warp > 0x5a)
        ship->ship_warp = 0x64;
    else
        ship->ship_warp += 0x0a;
}

void cdecl add_pending_charge(SHIP *ship, unsigned short charge)
{
    unsigned short pending;
    unsigned char damage;

    pending = ship->ship_pending_charge;
    ship->ship_pending_charge += charge;
    if (ship->ship_pending_charge < pending)
        ship->ship_pending_charge = 0xffff;

    damage = (unsigned char)(charge >> 10);
    if (damage != 0)
        ship->ship_damage += damage;
}

SHIP * cdecl ship_ptr_from_al(unsigned char index)
{
    unsigned char slot;

    slot = (unsigned char)((index & 3) | (game.current_side << 2));
    return &game.ships[slot];
}

void cdecl enforce_damage(SHIP *ship)
{
    unsigned char damage;

    damage = ship->ship_damage;
    if (damage < 8)
        return;
    ship->ship_flags &= 0xcf;
    if (damage < 0x0c)
        return;
    ship->ship_seek = 0;
    if (damage < 0x10)
        return;
    ship->ship_weapons_cooldown = 0x18;
    if (damage < 0x14)
        return;
    ship->ship_byte_2a = 0;
    ship->ship_get_mine = 0;
}

void cdecl spawn_debris(SHIP *ship)
{
    int i;

    for (i = 0; i < 48; i++) {
        if (game.wrecks[i].wreck_lifetime != 0)
            continue;
        game.wrecks[i].wreck_lifetime = 0xc8;
        game.wrecks[i].wreck_x = ship->ship_x;
        game.wrecks[i].wreck_y = ship->ship_y;
        game.wrecks[i].wreck_team = ship->ship_team;
        game.wrecks[i].wreck_level = ship->ship_plane;
        return;
    }
}

void cdecl slew_heading(SHIP *ship)
{
    unsigned char desired;
    unsigned char actual;
    unsigned char delta;

    desired = (unsigned char)(ship->ship_heading >> 4);
    actual = (unsigned char)(ship->ship_heading & 0x0f);
    ship->ship_heading &= 0xf0;
    if ((ship->ship_seek & 0x1f) != 0 && ship->ship_seek_distance <= 0xfa)
        actual = desired;

    delta = (unsigned char)(desired - actual);
    if ((signed char)delta < 0)
        delta = (unsigned char)(delta + 16);
    if (delta != 0) {
        actual++;
        if (delta > 4) {
            actual++;
            if (delta > 8) {
                actual -= 4;
                if (delta > 0x0b)
                    actual++;
            }
        }
    }
    ship->ship_heading |= (unsigned char)(actual & 0x0f);
}

void cdecl fill_mine_slot(MINE *mines, SHIP *ship)
{
    int slot;

    for (slot = 0; slot < 20; slot++) {
        if (mines[slot].mine_lifetime != 0)
            continue;
        ship->ship_mines--;
        mines[slot].mine_lifetime = 0xfa;
        mines[slot].mine_x = ship->ship_x;
        mines[slot].mine_y = ship->ship_y;
        mines[slot].mine_level = ship->ship_plane;
        mines[slot].mine_team = ship->ship_team;
        mines[slot].mine_side = ship->ship_own_side;
        return;
    }
}

void cdecl charge_impulse_and_heal(SHIP *ship)
{
    unsigned char impulse;
    unsigned char frame;
    unsigned short cost;
    unsigned short charge;
    unsigned short quot;
    unsigned short rem;
    unsigned short bit;

    if (game.side_89d8[game.current_side] == 1) {
        ship->ship_energy = 0;
        return;
    }
    if (ship->ship_weapons_cooldown != 0)
        ship->ship_weapons_cooldown--;
    if (ship->ship_energy <= 0x07d0)
        ship->ship_warp = 0;

    frame = (unsigned char)game.frame_count;
    if ((frame & 3) != 0)
        return;

    impulse = (unsigned char)(ship->ship_impulse & 0x0f);
    if (impulse == 0)
        cost = 0;
    else if (impulse < 4)
        cost = 5;
    else if (impulse < 8)
        cost = 10;
    else if (impulse < 0x0b)
        cost = 15;
    else
        cost = 10;
    if (ship->ship_energy <= 0x03e8)
        cost >>= 1;

    charge = cost;
    if (ship->ship_flags & 0x20) {
        quot = 0;
        rem = 0;
        for (bit = 0x8000; bit != 0; bit >>= 1) {
            rem <<= 1;
            if (ship->ship_energy & bit)
                rem |= 1;
            if (rem >= 0x4b) {
                rem -= 0x4b;
                quot |= bit;
            }
        }
        charge = (unsigned short)(cost + quot);
    }
    add_pending_charge(ship, charge);

    frame = (unsigned char)game.frame_count;
    if ((frame & 3) != 0)
        return;
    if ((frame & 4) == 0 && (ship->ship_impulse & 0x0f) > 2)
        return;
    if (ship->ship_damage != 0)
        ship->ship_damage--;
}

unsigned char cdecl step_impulse(SHIP *ship, unsigned char impulse)
{
    unsigned char desired;
    unsigned char actual;
    unsigned char gap;
    unsigned char wait;
    unsigned char raw;

    desired = (unsigned char)(impulse >> 4);
    actual = (unsigned char)(impulse & 0x0f);
    if (desired == actual) {
        ship->ship_impulse_wait = 0;
        return actual;
    }

    if (desired >= actual)
        gap = (unsigned char)(desired - actual);
    else
        gap = (unsigned char)(actual - desired);

    wait = ship->ship_impulse_wait;
    if (wait == 0) {
        raw = (unsigned char)(0x0c - gap);
        ship->ship_impulse_wait = (unsigned char)((raw >> 2) + 1);
        return actual;
    }

    wait--;
    ship->ship_impulse_wait = wait;
    if (wait != 0) {
        raw = (unsigned char)(0x0c - gap);
        if (raw > wait)
            return actual;
        ship->ship_impulse_wait = (unsigned char)((raw >> 1) + 1);
        return actual;
    }

    if (desired < actual)
        actual--;
    else
        actual++;
    raw = (unsigned char)(0x0c - gap);
    ship->ship_impulse_wait = (unsigned char)((raw >> 1) + 1);
    add_pending_charge(ship, (unsigned short)(gap << 1));
    return actual;
}

void cdecl slew_impulse(SHIP *ship)
{
    unsigned char impulse;
    unsigned char desired;

    slew_heading(ship);
    if (ship->ship_warp == 0 && ship->ship_impulse >= 0xb0)
        ship->ship_impulse = (unsigned char)(ship->ship_impulse - 0x10);
    impulse = ship->ship_impulse;
    desired = (unsigned char)(impulse & 0xf0);
    ship->ship_impulse = (unsigned char)(step_impulse(ship, impulse) | desired);
}

extern unsigned char cdecl read_handicap(void);

void cdecl drain_invisibility(SHIP *ship)
{
    unsigned char frame;

    frame = (unsigned char)game.frame_count;
    if (frame & 1)
        return;
    if (ship->ship_shot != 0)
        return;
    if ((ship->ship_flags & 0x10) == 0)
        return;
    if (ship->ship_flags & 0x44)
        return;
    if (ship->ship_invisibility == 0) {
        ship->ship_flags &= 0xef;
        return;
    }
    if (read_handicap() >= 4 &&
        ((unsigned char)game.frame_count & 3) == 0)
        return;
    ship->ship_invisibility--;
    if (ship->ship_invisibility == 0)
        ship->ship_flags &= 0xef;
}

unsigned char cdecl spawn_ship(SHIP *ship, unsigned char index)
{
    BASE *base;
    unsigned char *bytes;
    unsigned char count;
    unsigned char handicap;
    unsigned char heading;

    ship->ship_formation = 0;
    ship->ship_byte_34 = 0;
    ship->ship_seek = 0;

    base = &game.bases[game.current_side & 3];
    if (base->base_ships == 0)
        return 1;
    if (base->base_energy <= 0x00c8)
        return 1;

    base->base_ships--;
    base->base_energy -= 0x0064;

    bytes = (unsigned char *)ship;
    count = (unsigned char)sizeof(SHIP);
    do {
        *bytes++ = 0;
        count--;
    } while (count != 0);

    ship->ship_own_side = base->base_side;
    ship->ship_fire_control = base->base_side;
    ship->ship_team = base->base_team;
    ship->ship_plane = base->base_level;
    ship->ship_homing_level = base->base_level;
    ship->ship_flags = 0x80;
    ship->ship_pad_2c = 0;
    ship->ship_x = base->base_x;
    ship->ship_homing_x = base->base_x;
    ship->ship_y = base->base_y;
    ship->ship_homing_y = base->base_y;
    ship->ship_mines = 0;
    ship->ship_byte_2a = 0;

    handicap = read_handicap();
    ship->ship_torpedoes = 5;
    ship->ship_energy = 0x1d4c;
    ship->ship_invisibility = 0x63;
    if (handicap != 4 && (game.mode_bits & 1) == 0) {
        ship->ship_torpedoes = 2;
        ship->ship_energy = 0x0bb8;
        ship->ship_invisibility = 0x32;
        if (handicap != 3) {
            ship->ship_torpedoes = 0;
            ship->ship_energy = 0x03e8;
            ship->ship_invisibility = 0x14;
        }
    }

    heading = index;
    heading = (unsigned char)(heading + heading);
    heading = (unsigned char)(heading + heading);
    heading = (unsigned char)(heading + heading);
    heading = (unsigned char)(heading + heading);
    heading = (unsigned char)(heading + index);
    heading = (unsigned char)(heading + heading);
    heading = (unsigned char)(heading + heading);
    ship->ship_heading = heading;
    ship->ship_impulse = 0x11;
    ship->ship_byte_29 = 1;
    return 0;
}

void cdecl apply_energy_charge(SHIP *ship)
{
    unsigned short charge;
    unsigned short energy;
    unsigned char side;

    charge = ship->ship_pending_charge;
    if (read_handicap() >= 3)
        charge >>= 1;

    if (ship->ship_flags & 0x44) {
        charge >>= 1;
        charge >>= 1;
        if (charge >= 0x1f40) {
            charge >>= 1;
            charge >>= 1;
        }
        if (ship->ship_energy >= 0x2710) {
            energy = (unsigned short)(ship->ship_energy - charge);
            if (energy <= 0x2710)
                energy = 0x2710;
            ship->ship_energy = energy;
            if (energy <= 0x00c8)
                ship->ship_flags &= 0xef;
        }
    } else {
        energy = ship->ship_energy;
        if (((unsigned char)game.frame_count & 3) == 0 &&
            energy <= 0x88b8)
            energy = (unsigned short)(energy + 10);
        if (charge >= energy) {
            while (ship->ship_mines != 0) {
                side = (unsigned char)(game.current_side & 3);
                fill_mine_slot(&game.mines[(side << 4) + (side << 2)], ship);
            }
            ship->ship_flags = 8;
            if (ship->ship_pending_charge >= 0xc350)
                ship->ship_flags = 12;
        } else {
            energy = (unsigned short)(energy - charge);
            ship->ship_energy = energy;
            if (energy <= 0x00c8)
                ship->ship_flags &= 0xef;
        }
    }
    ship->ship_pending_charge = 0;
}

void cdecl update_side_ships(SHIP *ships)
{
    unsigned char index;
    unsigned char side;
    unsigned char sum;
    unsigned char end_code;
    BASE *base;
    SHIP *slot;

    game.byte_a295 = 0;
    for (index = 0; index < 4; index++) {
        game.byte_a295++;
        if (ships[index].ship_flags & 0x80) {
            charge_impulse_and_heal(&ships[index]);
            slew_impulse(&ships[index]);
            drain_invisibility(&ships[index]);
            enforce_damage(&ships[index]);
            apply_energy_charge(&ships[index]);
            if (ships[index].ship_flags & 0x80)
                continue;
        }
        game.byte_a295--;
        if (ships[index].ship_flags == 0) {
            if (spawn_ship(&ships[index], index) == 0)
                game.byte_a295++;
        } else {
            ships[index].ship_flags--;
            if (ships[index].ship_flags == 0)
                spawn_debris(&ships[index]);
        }
    }

    side = game.current_side;
    if (game.side_end[side] != 0)
        return;

    base = &game.bases[side & 3];
    if (game.side_89d8[side] == 1) {
        end_code = 3;
    } else {
        if (base->base_energy == 0) {
            base->base_ships = 0;
            if (base->base_alive != 0)
                base->base_alive--;
        }
        sum = (unsigned char)(game.byte_a295 + base->base_ships);
        game.side_89dc[side] = sum;
        end_code = 0;
        if (sum == 0)
            end_code = 1;
    }
    game.side_end[side] = end_code;
    if (end_code == 0)
        return;

    base->base_ships = 0;
    base->base_energy = 0;
    base->base_alive = 0;
    slot = &game.ships[(side & 3) << 2];
    for (index = 0; index < 4; index++) {
        if (slot[index].ship_flags & 0x80)
            slot[index].ship_flags = 0;
    }
    game.side_ids[side & 3].id_pad[0] = 0;
    game.side_score[side] = 0;
}

extern void cdecl walk_planets(void);
extern void cdecl checksum_stub(void);

void cdecl age_debris(void)
{
    unsigned char index;

    if (((unsigned char)game.frame_count & 7) != 4)
        return;
    for (index = 0; index < 48; index++) {
        if (game.wrecks[index].wreck_lifetime == 0)
            continue;
        game.wrecks[index].wreck_lifetime--;
        if (game.wrecks[index].wreck_lifetime == 0)
            checksum_stub();
    }
}

void cdecl tick_mine_lifetimes(void)
{
    unsigned char side;
    unsigned char slot;
    unsigned char life;
    MINE *mine;

    for (side = 0; side < 4; side++) {
        for (slot = 0; slot < 20; slot++) {
            mine = &game.mines[(side << 4) + (side << 2) + slot];
            life = mine->mine_lifetime;
            if (life == 0)
                continue;
            if (life == 1) {
                mine->mine_lifetime = 0;
                game.bases[side].base_mines++;
            } else if (life == 2 ||
                       ((unsigned char)game.frame_count & 7) == 0) {
                mine->mine_lifetime--;
            }
        }
    }
}

void cdecl update_all_ships(void)
{
    unsigned char side;

    walk_planets();
    age_debris();
    tick_mine_lifetimes();
    for (side = 0; side < 4; side++) {
        game.current_side = side;
        update_side_ships(&game.ships[side << 2]);
    }
}

extern unsigned short cdecl turn_pair(unsigned char row,
                                      unsigned char column);

void cdecl step_position(POS *pos, unsigned short motion)
{
    unsigned char heading;
    unsigned char speed;
    unsigned char quadrant;
    unsigned short raw;
    unsigned short step_x;
    unsigned short step_y;

    heading = (unsigned char)motion;
    speed = (unsigned char)(motion >> 8);
    raw = turn_pair((unsigned char)(speed - 1), heading & 3);
    step_x = raw & 0x00FF;
    step_y = raw >> 8;
    quadrant = heading & 0x0C;
    if (quadrant != 0) {
        raw = step_x;
        step_x = step_y;
        step_y = (unsigned short)(0 - raw);
        if (quadrant != 4) {
            raw = step_x;
            step_x = step_y;
            step_y = (unsigned short)(0 - raw);
            if (quadrant != 8) {
                raw = step_x;
                step_x = step_y;
                step_y = (unsigned short)(0 - raw);
            }
        }
    }
    pos->pos_x = (pos->pos_x + step_x) & 0x3FFF;
    pos->pos_y = (pos->pos_y + step_y) & 0x3FFF;
}

static void move_one_record(SHIP *ship)
{
    unsigned char speed;
    unsigned short motion;

    if (ship->ship_flags & 0x80) {
        speed = (unsigned char)(ship->ship_impulse & 0x0F);
        if (speed >= 0x0B && ship->ship_warp != 0
            && ship->ship_energy >= 0x07D0) {
            ship->ship_warp--;
            add_pending_charge(ship, 0x64);
            speed = (unsigned char)(speed + 9);
        }
        speed = (unsigned char)(speed & 0x1F);
        if (speed != 0) {
            motion = (unsigned short)((ship->ship_heading & 0x0F)
                | ((unsigned short)speed << 8));
            step_position((POS *)ship, motion);
        }
    }
    if (ship->ship_shot != 0) {
        if (ship->ship_shot < 4) {
            ship->ship_shot_heading =
                (unsigned short)((ship->ship_shot_heading & 0x00FF)
                | ((unsigned short)(ship->ship_shot << 2) << 8));
        }
        speed = (unsigned char)((ship->ship_shot_heading >> 8) & 0x1F);
        if (speed != 0) {
            motion = (unsigned short)((ship->ship_shot_heading & 0x0F)
                | ((unsigned short)speed << 8));
            step_position((POS *)&ship->ship_shot, motion);
        }
        ship->ship_shot--;
        if (ship->ship_shot == 0x80 || ship->ship_shot == 0xC0)
            ship->ship_shot = 0;
    }
}

void cdecl move_ships_and_shots(void)
{
    unsigned char index;

    for (index = 0; index < 8; index++)
        move_one_record(&game.extra_records[index]);
    for (index = 0; index < 16; index++)
        move_one_record(&game.ships[index]);
}

void cdecl clear_frame_scratch(void)
{
    unsigned char index;
    SHIP *ship;

    for (index = 0; index < 16; index++) {
        ship = &game.ships[index];
        ship->ship_byte_16 = 0;
        ship->ship_byte_28 = 0;
        ship->ship_formation = 0;
        ship->ship_byte_34 = 0;
        if (ship->ship_flags & 0x80)
            ship->ship_flags &= 0xFC;
    }
    for (index = 0; index < 4; index++)
        game.bases[index].base_hud &= 0xF8;
}

void cdecl drain_key_ring(void)
{
    unsigned char count;
    unsigned char index;
    unsigned char key;
    unsigned char fill;

    index = 0;
    count = 4;
    while (count != 0) {
        if (game.key_read == game.key_write)
            break;
        key = game.key_ring[game.key_read - 0x00E5];
        game.key_read++;
        if (game.key_read == 0x00ED)
            game.key_read = 0x00E5;
        if (key == 0)
            break;
        game.key_packet[index] = key;
        index++;
        count--;
    }
    if (count == 0)
        return;
    fill = 0;
    if (game.clock_enable == 0)
        fill = 0x86;
    while (count != 0) {
        game.key_packet[index] = fill;
        index++;
        count--;
    }
}

void cdecl scroll_message_queue(void)
{
    unsigned char line;
    unsigned char column;

    for (line = 0; line < 3; line++) {
        for (column = 0; column < 0x28; column++)
            game.message_queue[line][column] =
                game.message_queue[line + 1][column];
    }
    for (column = 0; column < 0x28; column++)
        game.message_queue[3][column] = 0;
}

void cdecl tick_message_countdown(void)
{
    if (game.message_countdown == 0)
        return;
    game.message_countdown--;
    if (game.message_countdown != 0)
        return;
    scroll_message_queue();
    if (game.message_queue[0][0] != 0)
        game.message_countdown = 0x14;
}

unsigned char cdecl to_upper(unsigned char key)
{
    if (key >= 'a' && key <= 'z')
        return (unsigned char)(key & 0x5F);
    return key;
}

static void commit_message_line(unsigned char *line)
{
    unsigned char count;
    unsigned char *text;
    unsigned char *row;
    unsigned char rows;
    unsigned char i;
    unsigned char at;

    count = line[1];
    if (count != 0) {
        text = line + 2;
        if (line[3] == ':') {
            if ((unsigned char)(line[2] - 0x41) == game.local_side
                && count > 2) {
                count = (unsigned char)(count - 2);
                text = line + 4;
            } else {
                count = 0;
            }
        } else if (game.current_side == game.local_side) {
            count = 0;
        }
        if (count != 0) {
            row = &game.message_queue[0][0];
            for (;;) {
                rows = 4;
                while (rows != 0 && row[0] != 0) {
                    row += 0x28;
                    rows--;
                }
                if (rows != 0)
                    break;
                scroll_message_queue();
                row = &game.message_queue[0][0];
            }
            row[0] = 1;
            for (i = 0; i < count; i++)
                row[i + 1] = text[i];
            at = (unsigned char)(count + 1);
            if (game.player_count > 2) {
                row[at] = ',';
                at++;
                row[at] = (unsigned char)(game.current_side + 0x41);
                at++;
            }
            row[at] = 0;
            if (game.message_countdown == 0)
                game.message_countdown = 0x14;
        }
    }
    for (i = 0; i < 0x28; i++)
        line[i] = 0;
}

unsigned char cdecl edit_message_line(unsigned char *line)
{
    unsigned char key;
    unsigned char length;

    key = game.message_char;
    if (key == 0x0D) {
        commit_message_line(line);
        return 0;
    }
    if (key == 0x08) {
        length = line[1];
        if (length != 0) {
            line[length + 2] = 0;
            line[1] = (unsigned char)(length - 1);
        }
        return 0;
    }
    if (key < 0x20 || key > 0x7E)
        return 1;
    length = line[1];
    line[length + 2] = key;
    line[length + 3] = 0;
    length++;
    line[1] = length;
    if (length >= 0x16)
        commit_message_line(line);
    return 0;
}

unsigned short cdecl lookup_key(void)
{
    unsigned char side;
    unsigned char *line;
    unsigned char key;

    side = game.current_side;
    line = &game.pad_89ec[(side << 5) + (side << 3)];
    if (line[0] != 0) {
        if (edit_message_line(line) == 0)
            return 0;
        return (unsigned short)(0x0200 | game.message_char);
    }
    key = to_upper(game.message_char);
    return (unsigned short)(0x0100 | key);
}

extern unsigned char * cdecl side_flag_ptr(void);
extern void cdecl set_base_view(void);
extern void cdecl call_lookup_key(SHIP *ship);

void cdecl dispatch_ship_keys(SHIP *ship)
{
    unsigned char side;
    unsigned char count;
    unsigned char key;
    unsigned char flags;
    unsigned char *keys;

    for (side = 0; side < 4; side++) {
        game.current_side = side;
        flags = *side_flag_ptr();
        if ((flags & 0x10) == 0) {
            ship = ship_ptr_from_al(flags);
            if (ship->ship_flags == 0)
                set_base_view();
        }
        game.selected_ship =
            (unsigned short)((unsigned char *)ship - (unsigned char *)&game);
        keys = &game.pad_a212[(side << 2) + side];
        for (count = 4; count != 0; count--) {
            key = *keys++;
            if (key == 0)
                break;
            game.message_char = key;
            call_lookup_key(ship);
            ship = (SHIP *)((unsigned char *)&game + game.selected_ship);
        }
    }
    game.current_side = 4;
}

extern unsigned short cdecl platform_key(void);
extern void cdecl set_palette(void);

unsigned char cdecl poll_key(void)
{
    unsigned short raw;
    unsigned char key;
    unsigned char scan;

    for (;;) {
        raw = platform_key();
        if (raw == 0)
            return 0;
        key = (unsigned char)raw;
        scan = (unsigned char)(raw >> 8);
        if (scan == 0x52 || scan == 0x53 || key == 0)
            key = (unsigned char)(scan | 0x80);
        if (key == 0x86)
            continue;
        if (key == 0x13) {
            game.speaker ^= 3;
            continue;
        }
        if (key == 0x03) {
            game.ctrl_c_count++;
            if (game.ctrl_c_count == 2)
                return 0x85;
            continue;
        }
        if (key == 0x04)
            continue;
        game.ctrl_c_count = 0;
        if (key == 0x06) {
            if (game.font_pointer == 0x28cd)
                game.font_pointer = 0x311d;
            else
                game.font_pointer = 0x28cd;
            continue;
        }
        if (key == 0x10) {
            game.palette ^= 1;
            set_palette();
            continue;
        }
        return key;
    }
}

void cdecl fill_key_ring(void)
{
    unsigned char key;
    unsigned short next;

    for (;;) {
        key = poll_key();
        if (key == 0)
            return;
        next = game.key_write;
        next++;
        if (next == 0x00ED)
            next = 0x00E5;
        if (next == game.key_read) {
            game.sound_beep = 2;
            continue;
        }
        game.key_ring[game.key_write - 0x00E5] = key;
        game.key_write = next;
    }
}

void cdecl end_two_player_sides(void)
{
    if (game.player_count != 2)
        return;
    if (game.side_end[0] == 0 && game.side_end[1] == 0)
        return;
    game.side_end[2] = 3;
    game.side_end[3] = 3;
}

static unsigned short rounded_div(unsigned short value,
                                  unsigned short divisor,
                                  unsigned short half)
{
    unsigned short quot;
    unsigned short rem;
    unsigned short bit;

    quot = 0;
    rem = 0;
    for (bit = 0x8000; bit != 0; bit >>= 1) {
        rem <<= 1;
        if (value & bit)
            rem |= 1;
        if (rem >= divisor) {
            rem = (unsigned short)(rem - divisor);
            quot |= bit;
        }
    }
    if (rem >= half)
        quot++;
    return quot;
}

void cdecl add_energy_score(void)
{
    unsigned char side;
    unsigned char slot;
    unsigned short sum;
    SHIP *ship;

    for (side = 0; side < 4; side++) {
        sum = 0;
        for (slot = 0; slot < 4; slot++) {
            ship = &game.ships[(side << 2) + slot];
            if ((ship->ship_flags & 0x80) == 0)
                continue;
            sum = (unsigned short)(sum +
                rounded_div(ship->ship_energy, 100, 50));
        }
        sum = (unsigned short)(sum +
            rounded_div(game.bases[side].base_energy, 10, 5));
        game.side_score[side] =
            (unsigned short)(game.side_score[side] + sum);
    }
}

void cdecl add_score_div100(unsigned char side, unsigned short amount)
{
    unsigned short points;

    if (side >= 4)
        return;
    points = rounded_div(amount, 100, 50);
    game.side_score[side] =
        (unsigned short)(game.side_score[side] + points);
}

void cdecl hit_base(BASE *base, SHIP *ship, unsigned short distance)
{
    unsigned short energy;

    if (distance > 0xA0)
        return;
    base->base_hud |= 0x80;
    if (ship->ship_shot < 4)
        return;
    if (game.local_side == base->base_side)
        game.sound_list = 0x00EE;
    add_score_div100(ship->ship_own_side, 0x1388);
    ship->ship_shot = 3;
    energy = (unsigned short)(base->base_energy - 0x1F4);
    if (energy & 0x8000)
        energy = 0;
    base->base_energy = energy;
}

extern unsigned short cdecl add_scaled_charge(SHIP *ship,
                                              unsigned short amount);

void cdecl close_on_base(BASE *base, SHIP *ship, unsigned short distance)
{
    unsigned short drain;
    unsigned short amount;
    unsigned short energy;

    if (distance >= 0x7D0)
        return;
    if (ship->ship_flags <= 0x0C) {
        if (distance > 0x3E8 || ship->ship_flags < 2)
            return;
        drain = (unsigned short)(ship->ship_flags - 2);
        drain = (unsigned short)(drain << 3);
        if (distance >= 0x12C) {
            drain >>= 1;
            if (distance >= 0x1F4)
                drain >>= 1;
        }
        energy = (unsigned short)(base->base_energy - drain);
        if (energy & 0x8000)
            energy = 0;
        base->base_energy = energy;
        return;
    }
    ship->ship_byte_16 |= 1;
    base->base_hud |= 1;
    if (distance > 0x5DC)
        return;
    base->base_hud |= 2;
    if (distance > 0x2EE)
        return;
    base->base_hud |= 4;
    if (distance >= 0xFA)
        return;
    amount = (unsigned short)(0x12C - distance);
    amount = (unsigned short)(amount << 1);
    if (base->base_alive != 4)
        amount = (unsigned short)(amount << 1);
    if (amount >= 0x96) {
        ship->ship_weapons_cooldown = 0x10;
        add_score_div100(ship->ship_own_side, 0x3E8);
        amount = 0x1F4;
        energy = (unsigned short)(base->base_energy - 0x64);
        if (energy & 0x8000)
            energy = 0;
        base->base_energy = energy;
    }
    add_scaled_charge(ship, amount);
}

void cdecl transfer_base_stock(BASE *base, SHIP *ship)
{
    unsigned char frame;

    frame = (unsigned char)game.frame_count;
    if (frame & 7) {
        game.byte_a29c |= 4;
        return;
    }
    game.byte_a29c = 0;
    if (ship->ship_energy <= 0x2710 && base->base_energy > 0x64) {
        base->base_energy = (unsigned short)(base->base_energy - 0x32);
        ship->ship_energy = (unsigned short)(ship->ship_energy + 0x1F4);
    } else {
        if (ship->ship_energy >= 0x3A98 && base->base_energy < 0x4E20
            && base->base_energy >= 0x19) {
            base->base_energy = (unsigned short)(base->base_energy + 0x64);
            ship->ship_energy = (unsigned short)(ship->ship_energy - 0x3E8);
            if (base->base_torpedoes <= 0x63)
                base->base_torpedoes++;
        }
        game.byte_a29c |= 1;
    }
    if (ship->ship_torpedoes < 0x0A && base->base_torpedoes != 0) {
        base->base_torpedoes--;
        ship->ship_torpedoes++;
    } else {
        game.byte_a29c |= 2;
    }
    if ((frame & 8) == 0) {
        if (ship->ship_mines < 5 && base->base_mines != 0) {
            base->base_mines--;
            ship->ship_mines++;
        } else {
            game.byte_a29c |= 4;
        }
    }
}

void cdecl reach_base(BASE *base, SHIP *ship, unsigned short distance)
{
    unsigned char nibble;

    if ((ship->ship_flags & 0x80) == 0)
        return;
    if (base->base_alive != 4) {
        if (distance > 0xFA)
            return;
        ship->ship_pending_charge = 0xC350;
        return;
    }
    if (distance > 0xA0)
        return;
    if (ship->ship_formation != 0 && distance > 0x5F)
        return;
    ship->ship_flags |= 4;
    nibble = (unsigned char)(ship->ship_seek & 0x1F);
    if (nibble == 4) {
        nibble = 0;
        ship->ship_seek = 0x80;
    }
    if ((ship->ship_flags & 0x40) == 0) {
        if (distance < 0x3C) {
            if (ship->ship_impulse == 0)
                ship->ship_impulse = 0x11;
        } else {
            ship->ship_flags |= 0x40;
            if (nibble == 0) {
                ship->ship_impulse = 0;
                ship->ship_seek = 7;
                ship->ship_fire_control = ship->ship_own_side;
            }
        }
    }
    ship->ship_damage = 0;
    base->base_hud &= 0x7F;
    transfer_base_stock(base, ship);
}

extern unsigned short cdecl distance_or_far(POS *self, POS *other,
                                            unsigned char shift);

void cdecl approach_bases(void)
{
    unsigned char ship_left;
    unsigned char base_left;
    unsigned short distance;
    SHIP *ship;
    BASE *base;

    ship = game.ships;
    for (ship_left = 16; ship_left != 0; ship_left--) {
        if (ship->ship_flags != 0) {
            ship->ship_flags &= 0xFB;
            base = game.bases;
            for (base_left = 4; base_left != 0; base_left--) {
                if (base->base_alive != 0) {
                    if (ship->ship_team != base->base_team) {
                        distance = distance_or_far((POS *)base,
                                                   (POS *)ship, 4);
                        close_on_base(base, ship, distance);
                    } else {
                        distance = distance_or_far((POS *)base,
                                                   (POS *)ship, 0);
                        reach_base(base, ship, distance);
                    }
                }
                base++;
            }
            if ((ship->ship_flags & 0x84) != 0x84)
                ship->ship_flags &= 0xBF;
        }
        ship++;
    }
}

void cdecl cancel_close_shots(SHIP *self, SHIP *other)
{
    unsigned short distance;

    if (self->ship_shot < 3 || self->ship_shot >= 0x80)
        return;
    if (other->ship_shot < 3 || other->ship_shot >= 0x80)
        return;
    distance = distance_or_far((POS *)&self->ship_shot,
                               (POS *)&other->ship_shot, 1);
    if (distance > 0x5A)
        return;
    if (self->ship_shot >= 4)
        self->ship_shot = 3;
    if (other->ship_shot >= 4)
        other->ship_shot = 3;
}

void cdecl cancel_shots_between_sides(void)
{
    unsigned char groups;
    unsigned char across;
    unsigned char ship_left;
    SHIP *side;
    SHIP *other;
    SHIP *other_mark;
    SHIP *ship;

    side = game.ships;
    other = (SHIP *)((unsigned char *)side + 0xEC);
    for (groups = 12; groups != 0; groups = (unsigned char)(groups - 4)) {
        other_mark = other;
        for (across = groups; across != 0; across--) {
            ship = side;
            for (ship_left = 4; ship_left != 0; ship_left--) {
                cancel_close_shots(ship, other);
                ship++;
            }
            other++;
        }
        side = (SHIP *)((unsigned char *)side + 0xEC);
        other = (SHIP *)((unsigned char *)other_mark + 0xEC);
    }
}

static unsigned short mul_low(unsigned char factor, unsigned short value)
{
    unsigned short product;

    product = 0;
    while (factor != 0) {
        if (factor & 1)
            product = (unsigned short)(product + value);
        value = (unsigned short)(value << 1);
        factor = (unsigned char)(factor >> 1);
    }
    return product;
}

void cdecl resolve_shot_hit(SHIP *shooter, SHIP *target)
{
    unsigned short distance;
    unsigned short gap;
    unsigned short doubled;
    unsigned short amount;
    unsigned char shot;
    unsigned short scored;

    if ((target->ship_flags & 0x44) != 0 &&
        target->ship_team == shooter->ship_team)
        return;
    distance = distance_or_far((POS *)&shooter->ship_shot,
                               (POS *)target, 2);
    if (shooter->ship_shot & 0x80) {
        if (distance > 0x258)
            return;
        target->ship_byte_16 |= 0x20;
        if (distance > 0x1C2)
            return;
        gap = (unsigned short)(0x1EA - distance);
        doubled = (unsigned short)(gap << 1);
        amount = (unsigned short)(gap + doubled);
        amount = (unsigned short)(amount + doubled);
        if (shooter->ship_shot & 0x40) {
            amount = (unsigned short)(amount + doubled);
            amount = (unsigned short)(amount + 0x19);
        }
        if ((shooter->ship_shot & 0x0F) < 4)
            return;
    } else {
        if (distance > 0x258)
            return;
        if (target->ship_team != shooter->ship_team)
            target->ship_byte_16 |= 0x02;
        if (distance > 0x8C)
            return;
        gap = (unsigned short)(0xC8 - distance);
        amount = (unsigned short)(gap << 1);
        amount = (unsigned short)(amount << 1);
        amount = (unsigned short)(amount << 1);
        amount = (unsigned short)(amount + 0x96);
        shot = shooter->ship_shot;
        if (shot >= 4) {
            if ((target->ship_flags & 0x44) != 0)
                return;
            shooter->ship_shot = 3;
            amount = 0x41;
        }
        amount = mul_low(shot, amount);
    }
    scored = add_scaled_charge(target, amount);
    add_score_div100(shooter->ship_own_side, scored);
}

void cdecl walk_shots(void)
{
    unsigned char shooter_left;
    unsigned char target_left;
    SHIP *shooter;
    SHIP *target;

    shooter = game.ships;
    for (shooter_left = 16; shooter_left != 0; shooter_left--) {
        if (shooter->ship_shot != 0) {
            target = game.ships;
            for (target_left = 16; target_left != 0; target_left--) {
                if ((target->ship_flags & 0x80) != 0 &&
                    target != shooter &&
                    (target->ship_byte_34 == 0 ||
                     target->ship_team != shooter->ship_team))
                    resolve_shot_hit(shooter, target);
                target++;
            }
        }
        shooter++;
    }
}

extern unsigned short cdecl distance_sqrt(unsigned short sum);

static unsigned short range_word(unsigned char flags)
{
    if (flags == 0)
        return 0x1F40;
    if (flags == 1)
        return 0x1770;
    if (flags == 2)
        return 0x1194;
    if (flags == 3)
        return 0x09C4;
    if (flags == 4)
        return 0x05DC;
    if (flags == 5)
        return 0x03E8;
    if (flags == 6)
        return 0x01F4;
    if (flags == 7)
        return 0x00FA;
    if (flags == 8)
        return 0x007D;
    if (flags == 9)
        return 0x0032;
    if (flags == 10)
        return 0x0019;
    if (flags == 11)
        return 0x000F;
    return 0;
}

static unsigned short scaled_hit(unsigned short amount, unsigned short word)
{
    unsigned short low;
    unsigned short root;
    unsigned short a_lo;
    unsigned short a_hi;
    unsigned short factor;
    unsigned short prod_lo;
    unsigned short prod_hi;
    unsigned short sum;
    unsigned short rem;
    unsigned short quot;
    unsigned short carry;
    unsigned char step;

    low = (unsigned short)(amount << 1);
    low = (unsigned short)(low + (unsigned short)(amount << 4));
    low = (unsigned short)(low + (unsigned short)(amount << 5));
    root = distance_sqrt(low);
    a_lo = root;
    a_hi = 0;
    factor = word;
    prod_lo = 0;
    prod_hi = 0;
    while (factor != 0) {
        if (factor & 1) {
            sum = (unsigned short)(prod_lo + a_lo);
            prod_hi = (unsigned short)(prod_hi + a_hi);
            if (sum < prod_lo)
                prod_hi++;
            prod_lo = sum;
        }
        factor = (unsigned short)(factor >> 1);
        a_hi = (unsigned short)((a_hi << 1) | (a_lo >> 15));
        a_lo = (unsigned short)(a_lo << 1);
    }
    rem = prod_hi;
    quot = 0;
    for (step = 0; step < 16; step++) {
        carry = (unsigned short)(rem >> 15);
        rem = (unsigned short)((rem << 1) | (prod_lo >> 15));
        prod_lo = (unsigned short)(prod_lo << 1);
        quot = (unsigned short)(quot << 1);
        if (carry != 0 || rem >= amount) {
            rem = (unsigned short)(rem - amount);
            quot = (unsigned short)(quot | 1);
        }
    }
    return quot;
}

void cdecl scale_hit_charge(SHIP *source, SHIP *target,
                            unsigned short amount)
{
    unsigned char flags;
    unsigned short word;
    unsigned short quot;
    unsigned short scored;

    flags = source->ship_flags;
    if (flags > 0x0C)
        return;
    word = range_word(flags);
    if (word == 0)
        return;
    quot = scaled_hit(amount, word);
    scored = add_scaled_charge(target, quot);
    add_score_div100(source->ship_own_side, scored);
}

void cdecl bump_close_ships(SHIP *source, SHIP *other,
                            unsigned short amount)
{
    unsigned short bumped;

    bumped = (unsigned short)(amount + 2);
    if (bumped > 0x9C4)
        return;
    scale_hit_charge(source, other, bumped);
    scale_hit_charge(other, source, bumped);
    if (bumped > 0x78)
        return;
    other->ship_weapons_cooldown =
        (unsigned char)(other->ship_weapons_cooldown + 2);
    source->ship_weapons_cooldown =
        (unsigned char)(source->ship_weapons_cooldown + 2);
    add_scaled_charge(other,
        (unsigned short)(other->ship_energy >> 3));
    add_scaled_charge(source,
        (unsigned short)(source->ship_energy >> 3));
}

static void mark_meeting(SHIP *marked, SHIP *other,
                         unsigned short distance)
{
    unsigned short limit;
    unsigned char updated;

    limit = 0x7D0;
    if (marked->ship_energy <= 0x9C40 &&
        (other->ship_shot & 0xF0) == 0 &&
        (other->ship_flags & 0x10) != 0)
        limit = (unsigned short)(limit >> 1);
    if (distance > limit)
        return;
    marked->ship_byte_16 =
        (unsigned char)(marked->ship_byte_16 | 0x40);
    updated = (unsigned char)(marked->ship_flags & 0xFC);
    if ((updated & 0x80) == 0)
        return;
    updated = (unsigned char)(updated | 1);
    limit = (unsigned short)(limit >> 1);
    if (distance <= limit) {
        updated = (unsigned char)(updated + 1);
        limit = (unsigned short)(limit >> 1);
        if (distance <= limit)
            updated = (unsigned char)(updated + 1);
    }
    if (updated > marked->ship_flags)
        marked->ship_flags = updated;
}

void cdecl meet_ships(SHIP *self, SHIP *other)
{
    unsigned short distance;

    if (self->ship_flags == 0)
        return;
    distance = distance_or_far((POS *)self, (POS *)other, 3);
    if (distance > 0x7D0)
        return;
    if (other->ship_team == self->ship_team) {
        if (distance > 0x12C)
            return;
        if (other->ship_team != 0x20)
            return;
        if ((other->ship_flags & 0x44) != 0)
            return;
        other->ship_weapons_cooldown = 2;
        self->ship_weapons_cooldown = 2;
        if ((other->ship_impulse & 0x0F) <= 6)
            return;
        other->ship_impulse =
            (unsigned char)(other->ship_impulse - 1);
        other->ship_impulse =
            (unsigned char)(other->ship_impulse - 1);
        return;
    }
    bump_close_ships(self, other, distance);
    mark_meeting(other, self, distance);
    mark_meeting(self, other, distance);
}

void cdecl meet_ships_between_sides(void)
{
    unsigned char groups;
    unsigned char across;
    unsigned char ship_left;
    SHIP *side;
    SHIP *other;
    SHIP *other_mark;
    SHIP *ship;

    side = game.ships;
    other = (SHIP *)((unsigned char *)side + 0xEC);
    for (groups = 12; groups != 0; groups = (unsigned char)(groups - 4)) {
        other_mark = other;
        for (across = groups; across != 0; across--) {
            if (other->ship_flags != 0) {
                ship = side;
                for (ship_left = 4; ship_left != 0; ship_left--) {
                    meet_ships(ship, other);
                    ship++;
                }
            }
            other++;
        }
        side = (SHIP *)((unsigned char *)side + 0xEC);
        other = (SHIP *)((unsigned char *)other_mark + 0xEC);
    }
}

unsigned short cdecl planet_team_flag(SHIP *ship, PLANET *planet)
{
    if (planet->planet_lifetime != 0)
        return 1;
    if (planet->planet_byte_0a == 0xFF)
        return 0;
    if (ship->ship_team == planet->planet_byte_0a)
        return 0;
    return 1;
}

static unsigned char contact_flag(unsigned char kind)
{
    if (kind == 1)
        return 0x04;
    if (kind == 2)
        return 0x01;
    if (kind == 3)
        return 0x08;
    if (kind == 4)
        return 0x80;
    if (kind == 5)
        return 0x02;
    if (kind == 6)
        return 0x40;
    if (kind == 7)
        return 0x20;
    return 0;
}

void cdecl mark_planet_contact(PLANET *planet, SHIP *ship,
                               unsigned short distance)
{
    if (distance > 0xFA0)
        return;
    if ((game.team_tag & planet->planet_type) == 0) {
        ship->ship_byte_28 |= 0x10;
        return;
    }
    if (distance > 0xBB8)
        return;
    ship->ship_byte_28 |= contact_flag(planet->planet_type & 0x0F);
}

void cdecl decay_impulse(SHIP *ship)
{
    if ((ship->ship_seek & 0x1F) != 0)
        return;
    if ((ship->ship_byte_16 & 0x04) == 0)
        return;
    if (ship->ship_byte_2a <= 2)
        return;
    if ((ship->ship_impulse & 0x0F) <= 6)
        return;
    ship->ship_impulse--;
}

void cdecl sweep_mines(SHIP *ship)
{
    unsigned char side;
    unsigned char slot;
    MINE *mine;
    unsigned short distance;
    unsigned short nibble;
    unsigned short stored;

    game.team_tag = 0;
    mine = game.mines;
    for (side = 0; side < 4; side++) {
        for (slot = 0; slot < 20; slot++) {
            if (mine->mine_lifetime == 0 ||
                (ship->ship_flags & 0x80) == 0) {
                decay_impulse(ship);
            } else {
                distance = distance_or_far((POS *)mine, (POS *)ship, 2);
                if (distance >= 0x258)
                    decay_impulse(ship);
                else if (mine->mine_team == ship->ship_team) {
                    if (distance <= 0x64 &&
                        mine->mine_side == ship->ship_own_side &&
                        ship->ship_byte_2a != 0 &&
                        (ship->ship_get_mine & 1) != 0) {
                        if (ship->ship_mines >= 5)
                            ship->ship_get_mine = 0;
                        else {
                            mine->mine_lifetime = 0;
                            ship->ship_mines++;
                        }
                    }
                } else {
                    ship->ship_byte_16 |= 4;
                    if (distance > 0x104)
                        decay_impulse(ship);
                    else {
                        if (mine->mine_lifetime > 2)
                            mine->mine_lifetime = 2;
                        if ((ship->ship_flags & 0x44) == 0 &&
                            mine->mine_lifetime == 1) {
                            ship->ship_byte_2a--;
                            if ((ship->ship_byte_2a & 0x80) != 0) {
                                ship->ship_byte_2a = 0;
                                stored = add_scaled_charge(ship, 0x1388);
                                add_score_div100(mine->mine_side, stored);
                            }
                        }
                        nibble = (unsigned short)(ship->ship_impulse & 0x0F);
                        if (nibble > 10)
                            nibble = 0x14;
                        stored = add_scaled_charge(ship,
                            (unsigned short)((nibble << 6) + 0xC8));
                        add_score_div100(mine->mine_side, stored);
                        decay_impulse(ship);
                    }
                }
            }
            mine++;
        }
        game.team_tag++;
    }
}

void cdecl sweep_ship_mines(void)
{
    unsigned char side;
    unsigned char slot;
    SHIP *ship;

    ship = game.ships;
    for (side = 0; side < 4; side++) {
        for (slot = 0; slot < 4; slot++) {
            if ((ship->ship_flags & 0x80) != 0)
                sweep_mines(ship);
            ship++;
        }
    }
}

void cdecl walk_base_shots(void)
{
    unsigned char side;
    unsigned char slot;
    BASE *base;
    SHIP *ship;

    base = game.bases;
    for (side = 0; side < 4; side++) {
        ship = game.ships;
        for (slot = 0; slot < 16; slot++) {
            if ((ship->ship_flags & 0x80) != 0 &&
                ship->ship_team != base->base_team &&
                ship->ship_shot != 0 &&
                base->base_alive != 0)
                hit_base(base, ship,
                    distance_or_far((POS *)base,
                        (POS *)&ship->ship_shot, 1));
            ship++;
        }
        base++;
    }
}

void cdecl cap_weapons_cooldown(SHIP *ship)
{
    if (ship->ship_weapons_cooldown > 0x0C)
        ship->ship_weapons_cooldown = 0x0C;
}

unsigned short cdecl short_delta(unsigned short bx)
{
    if ((bx & 0x8000) == 0) {
        if (bx < 0x2000)
            return bx;
        return (unsigned short)(bx - 0x4000);
    }
    bx = (unsigned short)(-bx);
    if (bx < 0x2000)
        return (unsigned short)(-bx);
    bx = (unsigned short)(bx - 0x4000);
    return (unsigned short)(-bx);
}

unsigned short cdecl abs_word(unsigned short bx)
{
    if ((bx & 0x8000) == 0)
        return bx;
    return (unsigned short)(-bx);
}

static void store_scratch(unsigned char *cell, unsigned short value)
{
    cell[0] = (unsigned char)value;
    cell[1] = (unsigned char)(value >> 8);
}

static void mul10(unsigned short value, unsigned short *hi, unsigned short *lo)
{
    unsigned short lo1;
    unsigned short hi1;
    unsigned short lo3;
    unsigned short hi3;
    unsigned short sum;

    lo1 = (unsigned short)(value << 1);
    hi1 = (unsigned short)(value >> 15);
    lo3 = (unsigned short)(value << 3);
    hi3 = (unsigned short)(value >> 13);
    sum = (unsigned short)(lo1 + lo3);
    *lo = sum;
    *hi = (unsigned short)(hi1 + hi3);
    if (sum < lo1)
        *hi = (unsigned short)(*hi + 1);
}

static unsigned short div_words(unsigned short hi, unsigned short lo,
                                unsigned short divisor)
{
    unsigned short quot;
    unsigned char i;
    unsigned short new_hi;

    quot = 0;
    i = 0;
    while (i < 16) {
        new_hi = (unsigned short)((hi << 1) | (lo >> 15));
        lo = (unsigned short)(lo << 1);
        hi = new_hi;
        quot = (unsigned short)(quot << 1);
        if (hi >= divisor) {
            hi = (unsigned short)(hi - divisor);
            quot = (unsigned short)(quot | 1);
        }
        i++;
    }
    return quot;
}

static unsigned char heading_nibble(unsigned short delta_x,
                                    unsigned short delta_y,
                                    unsigned short abs_x,
                                    unsigned short abs_y)
{
    unsigned short hi;
    unsigned short lo;
    unsigned short quot;
    unsigned char x_neg;
    unsigned char y_neg;

    mul10(abs_y, &hi, &lo);
    y_neg = (unsigned char)((delta_y & 0x8000) != 0);
    if (abs_x == 0 || (hi != 0 && abs_x < 10))
        return (unsigned char)(y_neg ? 0 : 8);
    quot = div_words(hi, lo, abs_x);
    x_neg = (unsigned char)((delta_x & 0x8000) != 0);
    if (quot <= 2)
        return (unsigned char)(x_neg ? 4 : 0x0C);
    if (quot <= 7) {
        if (x_neg == 0)
            return (unsigned char)(y_neg ? 0x0D : 0x0B);
        return (unsigned char)(y_neg ? 3 : 5);
    }
    if (quot <= 0x0F) {
        if (x_neg == 0)
            return (unsigned char)(y_neg ? 0x0E : 0x0A);
        return (unsigned char)(y_neg ? 2 : 6);
    }
    if (quot >= 0x32)
        return (unsigned char)(y_neg ? 0 : 8);
    if (x_neg == 0)
        return (unsigned char)(y_neg ? 0x0F : 9);
    return (unsigned char)(y_neg ? 1 : 7);
}

unsigned short cdecl range_heading(POS *self, POS *other,
                                   unsigned short *packed)
{
    unsigned short delta_x;
    unsigned short delta_y;
    unsigned short abs_x;
    unsigned short abs_y;
    unsigned short span;
    unsigned char heading;
    unsigned char shift;
    unsigned short distance;
    unsigned char *bytes;

    if (self->pos_level != other->pos_level)
        return 0xFFFF;

    delta_x = short_delta((unsigned short)(self->pos_x - other->pos_x));
    delta_y = short_delta((unsigned short)(self->pos_y - other->pos_y));
    store_scratch(game.pad_a283, delta_x);
    store_scratch(game.pad_a283 + 2, delta_y);
    abs_y = abs_word(delta_y);
    store_scratch(game.pad_a283 + 6, abs_y);
    abs_x = abs_word(delta_x);
    store_scratch(game.pad_a283 + 4, abs_x);

    heading = heading_nibble(delta_x, delta_y, abs_x, abs_y);
    span = abs_x;
    if (span <= abs_y)
        span = abs_y;
    shift = 0;
    while ((span & 0xFF00) != 0) {
        shift++;
        span = (unsigned short)(span >> 1);
    }
    for (;;) {
        distance = distance_or_far(self, other, shift);
        if (distance != 0xFFFF)
            break;
        shift++;
    }
    bytes = (unsigned char *)packed;
    bytes[0] = shift;
    bytes[1] = heading;
    return distance;
}

unsigned short cdecl seek_in_range(SHIP *self, POS *other,
                                   unsigned short *limit,
                                   unsigned short incoming_cx)
{
    unsigned short packed;
    unsigned short distance;
    unsigned char heading;

    packed = incoming_cx;
    distance = range_heading((POS *)self, other, &packed);
    if (distance > *limit)
        return distance;
    self->ship_seek_distance = distance;
    *limit = distance;
    heading = (unsigned char)(packed >> 8);
    heading = (unsigned char)(heading << 4);
    self->ship_heading =
        (unsigned char)((self->ship_heading & 0x0F) | heading);
    return distance;
}

extern void cdecl fill_extra_record(SHIP *record);

void cdecl tend_extra_records(void)
{
    SHIP *extra;
    unsigned short count;

    extra = game.extra_records;
    count = game.extra_record_count;
    do {
        unsigned short ship_i;
        unsigned short limit;
        SHIP *ship;

        extra->ship_energy--;
        if (extra->ship_energy == 0)
            fill_extra_record(extra);
        limit = 0x3E80;
        ship = game.ships;
        for (ship_i = 0; ship_i < 16; ship_i++) {
            unsigned char flags;
            unsigned char kind;
            unsigned short distance;
            int engage;

            flags = ship->ship_flags;
            engage = 0;
            if ((flags & 0x80) != 0 && (flags & 0x44) == 0) {
                kind = (unsigned char)(extra->ship_flags & 3);
                if (kind == 2) {
                    if (ship->ship_energy <= 0x0BB8 ||
                        ship->ship_damage >= 9)
                        engage = 1;
                } else if ((ship->ship_shot & 0xF0) != 0 ||
                           (flags & 0x10) == 0)
                    engage = 1;
            }
            if (engage) {
                distance = seek_in_range(extra, (POS *)ship, &limit, 0);
                if (distance <= 0x015E) {
                    kind = (unsigned char)(extra->ship_flags & 3);
                    if (kind == 0) {
                        ship->ship_byte_16 =
                            (unsigned char)(ship->ship_byte_16 | 0x10);
                        if ((ship->ship_shot & 0x80) != 0 &&
                            extra->ship_energy < 0x15) {
                            extra->ship_energy = 1;
                        } else {
                            if ((ship->ship_shot & 0x80) != 0)
                                extra->ship_energy = (unsigned short)
                                    (extra->ship_energy - 0x14);
                            if (distance <= 0x64) {
                                add_scaled_charge(ship,
                                    div_words(0, ship->ship_energy, 0x3C));
                                if (extra->ship_energy > 4)
                                    extra->ship_energy = (unsigned short)
                                        (extra->ship_energy - 3);
                            }
                        }
                    } else if (kind == 1) {
                        ship->ship_byte_16 =
                            (unsigned char)(ship->ship_byte_16 | 0x08);
                        if (distance <= 0x55) {
                            ship->ship_weapons_cooldown = (unsigned char)
                                (ship->ship_weapons_cooldown + 2);
                            if (extra->ship_energy > 4)
                                extra->ship_energy = (unsigned short)
                                    (extra->ship_energy - 3);
                        }
                    } else if (distance <= 0x64) {
                        ship->ship_energy = 0x88B8;
                        ship->ship_torpedoes = 0x14;
                        ship->ship_invisibility = 0x63;
                        ship->ship_byte_2a = 8;
                        ship->ship_damage = 0;
                        cap_weapons_cooldown(ship);
                        extra->ship_energy = 1;
                    }
                }
            }
            ship++;
        }
        slew_heading(extra);
        extra++;
        count--;
    } while (count != 0);
}

unsigned short cdecl discount_seek_distance(SHIP *ship, unsigned short distance)
{
    if (ship->ship_energy > 0x61A8)
        return distance;
    if (distance < 0x12C)
        return distance;
    distance = (unsigned short)(distance - 0x12C);
    if (ship->ship_energy > 0x4E20)
        return distance;
    if (distance < 0x12C)
        return distance;
    distance = (unsigned short)(distance - 0x12C);
    if (ship->ship_energy > 0x3A98)
        return distance;
    if (distance < 0x12C)
        return distance;
    distance = (unsigned short)(distance - 0x12C);
    if (ship->ship_energy > 0x2710)
        return distance;
    if (distance < 0x12C)
        return distance;
    distance = (unsigned short)(distance - 0x12C);
    if (ship->ship_energy > 0x1D4C)
        return distance;
    if (distance < 0x12C)
        return distance;
    distance = (unsigned short)(distance - 0x12C);
    if (ship->ship_energy > 0x0FA0)
        return distance;
    if (distance < 0x12C)
        return distance;
    distance = (unsigned short)(distance - 0x12C);
    return distance;
}

void cdecl steer_shot(SHIP *ship)
{
    BASE *base;
    SHIP *target;
    unsigned short best;
    unsigned short distance;
    unsigned short packed;
    unsigned short count;
    unsigned char heading;
    unsigned char actual;
    unsigned char delta;

    game.pad_a281[0] = (unsigned char)ship->ship_shot_heading;
    best = 0x0BB8;
    base = game.bases;
    for (count = 4; count != 0; count--) {
        if (base->base_energy != 0 &&
            base->base_team != ship->ship_team &&
            (ship->ship_fire_control == ship->ship_own_side ||
             ship->ship_fire_control == base->base_side)) {
            distance = range_heading((POS *)&ship->ship_shot,
                                     (POS *)base, &packed);
            if (distance <= best) {
                best = distance;
                game.pad_a281[0] = (unsigned char)(packed >> 8);
            }
        }
        base++;
    }
    target = game.ships;
    for (count = 16; count != 0; count--) {
        if (target->ship_team != ship->ship_team &&
            (target->ship_flags & 0x80) != 0 &&
            ((target->ship_flags & 0x10) == 0 ||
             (game.frame_count & 1) == 0) &&
            (ship->ship_fire_control == ship->ship_own_side ||
             ship->ship_fire_control == target->ship_own_side)) {
            distance = range_heading((POS *)&ship->ship_shot,
                                     (POS *)target, &packed);
            if (distance <= best) {
                best = distance;
                game.pad_a281[0] = (unsigned char)(packed >> 8);
            }
        }
        target++;
    }
    if ((ship->ship_shot & 0x44) != 0) {
        best = (unsigned short)(best >> 1);
        best = (unsigned short)(best >> 1);
    }
    heading = game.pad_a281[0];
    actual = (unsigned char)ship->ship_shot_heading;
    if (best <= 0x190)
        actual = heading;
    actual = (unsigned char)(actual & 0x0F);
    delta = (unsigned char)(heading - actual);
    if ((signed char)delta < 0)
        delta = (unsigned char)(delta + 16);
    if (delta != 0) {
        actual++;
        if (delta > 4) {
            actual++;
            if (delta > 8) {
                actual = (unsigned char)(actual - 4);
                if (delta > 0x0B)
                    actual++;
            }
        }
    }
    ship->ship_shot_heading = (unsigned short)
        ((ship->ship_shot_heading & 0xFF00) | (actual & 0x0F));
}

void cdecl store_desired_heading(SHIP *ship, unsigned short packed)
{
    unsigned char heading;

    heading = (unsigned char)(packed >> 8);
    heading = (unsigned char)(heading << 4);
    ship->ship_heading = (unsigned char)((ship->ship_heading & 0x0F) | heading);
}

unsigned short cdecl paced_seek(SHIP *ship, POS *other, unsigned short limit)
{
    unsigned short distance;
    unsigned short packed;
    unsigned char nibble;
    unsigned char al;

    packed = 0;
    distance = range_heading((POS *)ship, other, &packed);
    if (distance >= limit)
        return limit;
    ship->ship_seek_distance = distance;
    if (distance <= 0xC8) {
        ship->ship_warp = 0;
        al = (unsigned char)distance;
        nibble = 5;
        if (al <= 0x96)
            nibble--;
        if (al <= 0x6E)
            nibble--;
        if (al <= 0x55)
            nibble--;
        if (al <= 0x3C)
            nibble--;
        if (al <= 0x28)
            nibble--;
        ship->ship_impulse =
            (unsigned char)((ship->ship_impulse & 0xF0) | nibble);
    }
    if (distance > 0x0A)
        store_desired_heading(ship, (unsigned short)(packed & 0x0F00));
    return distance;
}

extern PLANET * cdecl planet_array_for_level(unsigned char level);

static SHIP *ship_from_offset(unsigned short offset)
{
    return (SHIP *)((unsigned char *)&game + offset);
}

static unsigned short ship_offset(SHIP *ship)
{
    return (unsigned short)((unsigned char *)ship - (unsigned char *)&game);
}

static unsigned short scratch_abs_x(void)
{
    return (unsigned short)(game.pad_a283[4]
        | ((unsigned short)game.pad_a283[5] << 8));
}

static unsigned short pace_matching_planets(SHIP *ship,
    unsigned char team_tag, unsigned char nibble, unsigned short limit)
{
    PLANET *planet;
    unsigned short count;

    planet = planet_array_for_level(ship->ship_plane);
    count = game.objects_per_level;
    do {
        if ((planet->planet_type & team_tag) != 0 &&
            (unsigned char)(planet->planet_type & 0x0F) == nibble &&
            planet_team_flag(ship, planet) == 0)
            limit = paced_seek(ship, (POS *)planet, limit);
        planet++;
        count--;
    } while (count != 0);
    return limit;
}

static void seek_untagged_planet(SHIP *ship, unsigned char team_tag)
{
    PLANET *planet;
    unsigned short count;
    unsigned short limit;
    unsigned short distance;
    unsigned short packed;

    planet = planet_array_for_level(ship->ship_plane);
    count = game.objects_per_level;
    limit = 0x9C40;
    do {
        if ((planet->planet_type & team_tag) == 0) {
            if (limit == 0x9C40)
                limit--;
            packed = 0;
            distance = range_heading((POS *)ship, (POS *)planet, &packed);
            if (distance <= limit && distance <= 0x270F) {
                ship->ship_seek_distance = distance;
                limit = distance;
                store_desired_heading(ship, packed);
            }
        }
        planet++;
        count--;
    } while (count != 0);
    if (limit == 0x9C40)
        ship->ship_seek = 0x80;
}

static void seek_base_and_planets(SHIP *ship, unsigned char team_tag)
{
    BASE *base;
    unsigned short distance;
    unsigned short packed;

    base = &game.bases[game.current_side & 3];
    if (base->base_energy == 0) {
        ship->ship_seek = 0x80;
        return;
    }
    packed = 0;
    distance = range_heading((POS *)ship, (POS *)base, &packed);
    ship->ship_seek_distance = distance;
    if (distance <= 0x3E80)
        store_desired_heading(ship, packed);
    pace_matching_planets(ship, team_tag, 4, distance);
}

static void seek_enemy_bases(SHIP *ship)
{
    BASE *base;
    unsigned short count;
    unsigned short limit;
    unsigned short distance;
    unsigned short adjusted;
    unsigned short packed;
    unsigned char heading;

    ship->ship_seek = (unsigned char)(ship->ship_seek & 0x3F);
    base = game.bases;
    count = 4;
    limit = 0x3E80;
    do {
        if (base->base_team != ship->ship_team &&
            base->base_energy != 0 &&
            (ship->ship_fire_control == ship->ship_own_side ||
             ship->ship_fire_control == base->base_side)) {
            packed = 0;
            distance = range_heading((POS *)ship, (POS *)base, &packed);
            if (distance <= limit) {
                ship->ship_seek_distance = distance;
                limit = distance;
                adjusted = discount_seek_distance(ship, distance);
                heading = (unsigned char)(packed >> 8);
                if (adjusted <= 0x384) {
                    ship->ship_seek =
                        (unsigned char)(ship->ship_seek | 0xC0);
                    if (adjusted <= 0x2BC) {
                        heading = (unsigned char)(heading + 4);
                        if (adjusted <= 0x1F4) {
                            heading = (unsigned char)(heading + 2);
                            if (adjusted <= 0x1DB)
                                heading = (unsigned char)(heading + 1);
                        }
                    }
                }
                store_desired_heading(ship,
                    (unsigned short)((heading & 0x0F) << 8));
            }
        }
        base++;
        count--;
    } while (count != 0);
}

static void nudge_impulse(SHIP *ship, unsigned short distance)
{
    unsigned char cl;
    unsigned short ax;

    cl = (unsigned char)(ship->ship_impulse >> 4);
    ax = distance;
    while ((cl & 0x0F) != 0) {
        cl--;
        ax = (unsigned short)(ax + 0x32);
        if (ax >= 0x190)
            break;
    }
    if (ship->ship_impulse >= cl)
        ship->ship_impulse =
            (unsigned char)((ship->ship_impulse & 0xF0) | cl);
}

static void seek_enemy_ships(SHIP *ship)
{
    SHIP *target;
    unsigned short count;
    unsigned short limit;
    unsigned short distance;
    unsigned short packed;

    ship->ship_seek = (unsigned char)(ship->ship_seek & 0x3F);
    target = game.ships;
    count = 16;
    limit = 0x1D4C;
    do {
        if (target->ship_team != ship->ship_team &&
            (target->ship_flags & 0x80) != 0 &&
            (target->ship_flags & 0x44) == 0 &&
            (ship->ship_energy > 0x9C40 ||
             (target->ship_flags & 0x10) == 0 ||
             (target->ship_shot & 0xF0) != 0) &&
            (ship->ship_fire_control == ship->ship_own_side ||
             ship->ship_fire_control == target->ship_own_side)) {
            packed = 0;
            distance = range_heading((POS *)ship, (POS *)target, &packed);
            if (distance <= limit) {
                ship->ship_seek_distance = distance;
                limit = distance;
                if (distance <= 0x384) {
                    ship->ship_seek =
                        (unsigned char)(ship->ship_seek | 0xC0);
                    if (distance <= 0x190)
                        nudge_impulse(ship, distance);
                }
                store_desired_heading(ship,
                    (unsigned short)(((packed >> 8) & 0x0F) << 8));
            }
        }
        target++;
        count--;
    } while (count != 0);
}

static void seek_marked_ships(SHIP *ship)
{
    SHIP *target;
    unsigned short count;
    unsigned short limit;
    unsigned short distance;
    unsigned short packed;
    unsigned char heading;
    unsigned char add;

    target = game.ships;
    count = 16;
    limit = 0x1770;
    do {
        if (target->ship_team != ship->ship_team &&
            (target->ship_flags & 0x80) != 0 &&
            (ship->ship_energy > 0x9C40 ||
             (target->ship_shot & 0xF0) != 0 ||
             (target->ship_flags & 0x10) == 0)) {
            packed = 0;
            distance = range_heading((POS *)ship, (POS *)target, &packed);
            if (distance <= limit) {
                ship->ship_seek_distance = distance;
                limit = distance;
                add = (unsigned char)(((ship->ship_x >> 8) & 7) + 4);
                heading = (unsigned char)((packed >> 8) + add);
                store_desired_heading(ship,
                    (unsigned short)((heading & 0x0F) << 8));
            }
        }
        target++;
        count--;
    } while (count != 0);
}

static void pace_owned_planets(SHIP *ship, unsigned char team_tag)
{
    PLANET *planet;
    unsigned short count;
    unsigned short limit;
    unsigned char raw;
    unsigned char nibble;

    limit = 0x3E80;
    planet = planet_array_for_level(ship->ship_plane);
    count = game.objects_per_level;
    do {
        if ((planet->planet_type & team_tag) != 0 &&
            planet_team_flag(ship, planet) == 0) {
            raw = (unsigned char)(planet->planet_type & 0x0F);
            if (raw >= 0x0A) {
                nibble = (unsigned char)(raw - 0x0A);
                if (nibble <= 3 &&
                    (ship->ship_fire_control == ship->ship_own_side ||
                     nibble == ship->ship_fire_control) &&
                    game.bases[nibble].base_energy != 0)
                    limit = paced_seek(ship, (POS *)planet, limit);
            }
        }
        planet++;
        count--;
    } while (count != 0);
}

static void seek_homing(SHIP *ship, unsigned short bx, unsigned short cx)
{
    unsigned short packed;
    unsigned short distance;
    unsigned short probe;

    packed = cx;
    distance = range_heading((POS *)ship,
        (POS *)&ship->ship_pad_2c, &packed);
    if (distance == 0xFFFF)
        probe = bx;
    else
        probe = scratch_abs_x();
    if (probe > 0xFFF0) {
        ship->ship_seek = 0x80;
        return;
    }
    ship->ship_seek_distance = distance;
    store_desired_heading(ship, packed);
    if (distance <= 0x28) {
        ship->ship_impulse = 0;
        ship->ship_seek = 0x80;
    }
}

static void share_resources(SHIP *from, SHIP *to)
{
    SHIP *hold;
    unsigned short gap;
    unsigned char byte_gap;

    if (from->ship_energy <= to->ship_energy) {
        hold = from;
        from = to;
        to = hold;
    }
    gap = (unsigned short)(from->ship_energy - to->ship_energy);
    gap = (unsigned short)(gap >> 4);
    from->ship_energy = (unsigned short)(from->ship_energy - gap);
    to->ship_energy = (unsigned short)(to->ship_energy + gap);
    if (from->ship_torpedoes <= to->ship_torpedoes) {
        hold = from;
        from = to;
        to = hold;
    }
    byte_gap = (unsigned char)(from->ship_torpedoes - to->ship_torpedoes);
    if (byte_gap >= 2) {
        from->ship_torpedoes--;
        to->ship_torpedoes++;
    }
    if (from->ship_invisibility <= to->ship_invisibility) {
        hold = from;
        from = to;
        to = hold;
    }
    byte_gap = (unsigned char)
        (from->ship_invisibility - to->ship_invisibility);
    byte_gap = (unsigned char)(byte_gap >> 1);
    from->ship_invisibility =
        (unsigned char)(from->ship_invisibility - byte_gap);
    to->ship_invisibility =
        (unsigned char)(to->ship_invisibility + byte_gap);
}

static void join_ship(SHIP *ship, unsigned short cx)
{
    unsigned char side;
    unsigned char slot;
    SHIP *target;
    SHIP *link;
    unsigned short packed;
    unsigned short distance;
    unsigned char heading;
    unsigned char adjust;

    side = (unsigned char)(game.current_side & 3);
    slot = (unsigned char)(ship->ship_seek & 3);
    target = &game.ships[(side << 2) + slot];
    if ((target->ship_flags & 0x80) == 0) {
        ship->ship_seek = 0x80;
        return;
    }
    packed = cx;
    distance = range_heading((POS *)ship, (POS *)target, &packed);
    ship->ship_seek_distance = distance;
    store_desired_heading(ship, packed);
    if (distance > 0xFA)
        return;
    ship->ship_byte_34 = 1;
    target->ship_byte_34 = 1;
    heading = target->ship_heading;
    ship->ship_x = target->ship_x;
    ship->ship_y = target->ship_y;
    ship->ship_warp = target->ship_warp;
    ship->ship_heading = target->ship_heading;
    ship->ship_impulse = target->ship_impulse;
    adjust = 4;
    link = target;
    if (link->ship_formation != 0) {
        link = ship_from_offset(link->ship_formation);
        adjust = (unsigned char)(adjust + 8);
        if (link->ship_formation != 0) {
            link = ship_from_offset(link->ship_formation);
            adjust = (unsigned char)(adjust - 4);
        }
    }
    link->ship_formation = ship_offset(ship);
    ship->ship_formation = 0;
    heading = (unsigned char)(heading + adjust);
    step_position((POS *)ship, (unsigned short)(heading | 0x0B00));
    share_resources(target, ship);
}

void cdecl dispatch_seek(SHIP *ship, unsigned short ax,
                         unsigned short bx, unsigned short cx)
{
    unsigned char kind;
    unsigned char team_tag;

    kind = (unsigned char)ax;
    team_tag = (unsigned char)(ax >> 8);
    ship->ship_seek_distance = 0xFFFF;
    if (kind == 1) {
        seek_untagged_planet(ship, team_tag);
        return;
    }
    if (kind == 2) {
        pace_matching_planets(ship, team_tag, 2, 0x3E80);
        return;
    }
    if (kind == 3) {
        pace_matching_planets(ship, team_tag, 3, 0x3E80);
        return;
    }
    if (kind == 4) {
        seek_base_and_planets(ship, team_tag);
        return;
    }
    if (kind == 5) {
        pace_matching_planets(ship, team_tag, 1, 0x3E80);
        return;
    }
    if (kind == 6) {
        seek_enemy_bases(ship);
        return;
    }
    if (kind == 7) {
        seek_enemy_ships(ship);
        return;
    }
    if (kind == 8) {
        seek_marked_ships(ship);
        return;
    }
    if (kind == 9) {
        pace_matching_planets(ship, team_tag, 5, 0x3E80);
        return;
    }
    if (kind == 0x0A) {
        pace_matching_planets(ship, team_tag, 6, 0x3E80);
        return;
    }
    if (kind == 0x0B) {
        if (ship->ship_energy <= 0x0BB8)
            pace_matching_planets(ship, team_tag, 7, 0x4E20);
        return;
    }
    if (kind == 0x0C) {
        pace_owned_planets(ship, team_tag);
        return;
    }
    if (kind == 0x0D) {
        seek_homing(ship, bx, cx);
        return;
    }
    if (kind == 0x0E) {
        pace_matching_planets(ship, team_tag, 0x0E, 0x4E20);
        return;
    }
    if ((kind & 0x10) == 0)
        return;
    join_ship(ship, cx);
}

void cdecl steer_side_ships(unsigned short ax, unsigned short bx,
                            unsigned short cx)
{
    unsigned char slot;
    SHIP *ship;
    unsigned char shot;
    unsigned char kind;

    game.current_side = (unsigned char)ax;
    slot = 0;
    do {
        ship = ship_ptr_from_al(slot);
        shot = ship->ship_shot;
        if (shot >= 4 && shot < 0x80)
            steer_shot(ship);
        kind = (unsigned char)(ship->ship_seek & 0x1F);
        if (kind != 0)
            dispatch_seek(ship,
                (unsigned short)((ax & 0xFF00) | kind), bx, cx);
        slot++;
    } while (slot < 4);
}

void cdecl steer_every_side(unsigned short bx, unsigned short cx)
{
    steer_side_ships(0x8000, bx, cx);
    steer_side_ships(0x4001, bx, cx);
    steer_side_ships(0x2002, bx, cx);
    steer_side_ships(0x1003, bx, cx);
}
