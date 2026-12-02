package trek

import "core:testing"

@(test)
test_add_pending_charge :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.flags = 0xAB
	ship.impulse = 0x11
	ship.invisibility = 0xCD

	add_pending_charge(&ship, 0)
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.damage, u8(0))

	add_pending_charge(&ship, 50)
	testing.expect_value(t, ship.pending_charge, u16(50))
	testing.expect_value(t, ship.damage, u8(0))

	// 0x3FF shifted twice is 0xFF, so AH is still 0.
	clear_charge(&ship)
	add_pending_charge(&ship, 0x3FF)
	testing.expect_value(t, ship.pending_charge, u16(0x3FF))
	testing.expect_value(t, ship.damage, u8(0))

	// 0x400 shifted twice is 0x100. Damage increases by 1.
	clear_charge(&ship)
	add_pending_charge(&ship, 0x400)
	testing.expect_value(t, ship.pending_charge, u16(0x400))
	testing.expect_value(t, ship.damage, u8(1))

	// 0x7FF still has AH == 1. 0x800 has AH == 2.
	clear_charge(&ship)
	add_pending_charge(&ship, 0x7FF)
	testing.expect_value(t, ship.damage, u8(1))
	clear_charge(&ship)
	add_pending_charge(&ship, 0x800)
	testing.expect_value(t, ship.pending_charge, u16(0x800))
	testing.expect_value(t, ship.damage, u8(2))

	// A full AX stores 0xFFFF and adds 0x3F to damage.
	clear_charge(&ship)
	add_pending_charge(&ship, 0xFFFF)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x3F))

	// Carry replaces the wrapped sum with 0xFFFF. Damage still follows AX.
	clear_charge(&ship)
	ship.pending_charge = 0xFFFF
	ship.damage = 5
	add_pending_charge(&ship, 1)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(5))

	clear_charge(&ship)
	ship.pending_charge = 0xFFFF
	ship.damage = 5
	add_pending_charge(&ship, 0x400)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(6))

	// 0xC000 + 0x5000 carries. 0x5000 >> 10 is 0x14.
	clear_charge(&ship)
	ship.pending_charge = 0xC000
	add_pending_charge(&ship, 0x5000)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x14))

	// 0x200 >> 10 is 0, so a saturating add leaves damage alone.
	clear_charge(&ship)
	ship.pending_charge = 0xFF00
	ship.damage = 9
	add_pending_charge(&ship, 0x200)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(9))

	// The damage byte wraps. 0xFF + 1 becomes 0. 0xE0 + 0x3F becomes 0x1F.
	clear_charge(&ship)
	ship.damage = 0xFF
	add_pending_charge(&ship, 0x400)
	testing.expect_value(t, ship.damage, u8(0))

	clear_charge(&ship)
	ship.pending_charge = 0xFFFF
	ship.damage = 0xE0
	add_pending_charge(&ship, 0xFFFF)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x1F))

	testing.expect_value(t, ship.flags, u8(0xAB))
	testing.expect_value(t, ship.impulse, u8(0x11))
	testing.expect_value(t, ship.invisibility, u8(0xCD))
}

@(test)
test_add_pending_charge_on_ds_ship :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship := &ds.ships[2][3]
	ship.flags = 0x80
	ship.impulse = 0x11
	add_pending_charge(ship, 0x400)
	testing.expect_value(t, ship.pending_charge, u16(0x400))
	testing.expect_value(t, ship.damage, u8(1))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.impulse, u8(0x11))
	testing.expect_value(t, ds.ships[2][2].pending_charge, u16(0))
	testing.expect_value(t, ds.extra_records[0].pending_charge, u16(0))
}

@(test)
test_slew_heading :: proc(t: ^testing.T) {
	Case :: struct {
		heading:  u8,
		seek:     u8,
		distance: u16,
		want:     u8,
	}
	cases := []Case{
		{0x33, 0x00, 0, 0x33},
		{0x10, 0x00, 0, 0x11},
		{0x40, 0x00, 0, 0x41},
		{0x50, 0x00, 0, 0x52},
		{0x80, 0x00, 0, 0x82},
		{0x90, 0x00, 0, 0x9E},
		{0xB0, 0x00, 0, 0xBE},
		{0xC0, 0x00, 0, 0xCF},
		{0xF0, 0x00, 0, 0xFF},
		{0x0F, 0x00, 0, 0x00},
		{0x1F, 0x00, 0, 0x10},
		{0xA1, 0x00, 0, 0xAF},
		{0xFF, 0x00, 0, 0xFF},
		{0x50, 0x01, 0x0000, 0x55},
		{0x50, 0x01, 0x00FA, 0x55},
		{0x50, 0x1F, 0x00FA, 0x55},
		{0x5A, 0x03, 100, 0x55},
		{0x50, 0x01, 0x00FB, 0x52},
		{0x50, 0x01, 0xFFFF, 0x52},
		{0x50, 0xE0, 0, 0x52},
		{0x10, 0x01, 0xFFFF, 0x11},
	}
	for c in cases {
		ship: Ship_Record
		ship.heading = c.heading
		ship.seek = c.seek
		ship.seek_distance = c.distance
		ship.flags = 0x80
		ship.energy = 0x1234
		slew_heading(&ship)
		testing.expect_value(t, ship.heading, c.want)
		testing.expect_value(t, ship.flags, u8(0x80))
		testing.expect_value(t, ship.energy, u16(0x1234))
		testing.expect_value(t, ship.seek, c.seek)
		testing.expect_value(t, ship.seek_distance, c.distance)
	}
}

@(test)
test_step_impulse :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.impulse_wait = 5
	ship.pending_charge = 9
	got := step_impulse(&ship, 0x33)
	testing.expect_value(t, got, u8(3))
	testing.expect_value(t, ship.impulse_wait, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(9))

	// Desired 5, actual 0. The first call only arms the wait at ((12-5) >> 2) + 1.
	ship = {}
	got = step_impulse(&ship, 0x50)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.impulse_wait, u8(2))
	testing.expect_value(t, ship.pending_charge, u16(0))

	got = step_impulse(&ship, 0x50)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.impulse_wait, u8(1))
	testing.expect_value(t, ship.pending_charge, u16(0))

	// The call that reaches zero steps actual to 1 and charges 2 * 5.
	got = step_impulse(&ship, 0x50)
	testing.expect_value(t, got, u8(1))
	testing.expect_value(t, ship.pending_charge, u16(10))
	testing.expect_value(t, ship.impulse_wait, u8(4))
	testing.expect_value(t, ship.damage, u8(0))

	// Desired 1, actual 5. Wait 1 steps the actual nibble down and charges 8.
	ship = {}
	ship.impulse_wait = 1
	got = step_impulse(&ship, 0x15)
	testing.expect_value(t, got, u8(4))
	testing.expect_value(t, ship.pending_charge, u16(8))
	testing.expect_value(t, ship.impulse_wait, u8(5))

	// A long wait is pulled down when 12 - gap still covers it. Gap 1: (11 >> 1) + 1 = 6.
	ship = {}
	ship.impulse_wait = 20
	got = step_impulse(&ship, 0x10)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.impulse_wait, u8(6))
	testing.expect_value(t, ship.pending_charge, u16(0))

	// A wait already below 12 - gap only decrements.
	ship.impulse_wait = 10
	got = step_impulse(&ship, 0x10)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.impulse_wait, u8(9))

	// Gap 13 wraps 12 - gap. The armed wait is (0xFF >> 2) + 1.
	ship = {}
	got = step_impulse(&ship, 0xD0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.impulse_wait, u8(0x40))

	// Gap 15 steps down. 0xFFFE + 30 carries, so the charge saturates.
	ship = {}
	ship.impulse_wait = 1
	ship.pending_charge = 0xFFFE
	got = step_impulse(&ship, 0x0F)
	testing.expect_value(t, got, u8(14))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.impulse_wait, u8(0x7F))
	testing.expect_value(t, ship.damage, u8(0))
}

@(test)
test_slew_impulse :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.heading = 0x10
	slew_impulse(&ship)
	testing.expect_value(t, ship.heading, u8(0x11))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.impulse_wait, u8(0))

	// Warp is 0 and the desired nibble is 11, so it becomes 10 before the arm.
	ship = {}
	ship.impulse = 0xB3
	slew_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xA3))
	testing.expect_value(t, ship.impulse_wait, u8(2))

	// A running warp timer leaves desired 11 in place. Gap 8 arms a wait of 2.
	ship = {}
	ship.warp = 5
	ship.impulse = 0xB3
	slew_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB3))
	testing.expect_value(t, ship.impulse_wait, u8(2))
	testing.expect_value(t, ship.warp, u8(5))

	// Desired 10 is below the pull. The byte stays, and the wait arms for gap 5.
	ship = {}
	ship.impulse = 0xAF
	slew_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xAF))
	testing.expect_value(t, ship.impulse_wait, u8(2))

	// Wait 1 steps actual from 0 to 1 and keeps desired 5. Charge is 10.
	ship = {}
	ship.impulse = 0x50
	ship.impulse_wait = 1
	ship.flags = 0x80
	slew_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x51))
	testing.expect_value(t, ship.pending_charge, u16(10))
	testing.expect_value(t, ship.impulse_wait, u8(4))
	testing.expect_value(t, ship.flags, u8(0x80))

	// The pull to desired 10 happens before the step. Gap 10 charges 20.
	ship = {}
	ship.impulse = 0xB0
	ship.impulse_wait = 1
	slew_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xA1))
	testing.expect_value(t, ship.pending_charge, u16(20))
	testing.expect_value(t, ship.impulse_wait, u8(2))

	// Heading gap 2 steps by 1 in the same call that arms impulse gap 1.
	ship = {}
	ship.heading = 0x20
	ship.impulse = 0x10
	slew_impulse(&ship)
	testing.expect_value(t, ship.heading, u8(0x21))
	testing.expect_value(t, ship.impulse, u8(0x10))
	testing.expect_value(t, ship.impulse_wait, u8(3))
}

@(test)
test_apply_damage_thresholds :: proc(t: ^testing.T) {
	Case :: struct {
		damage:        u8,
		flags:         u8,
		want_flags:    u8,
		seek:          u8,
		want_seek:     u8,
		cooldown:      u8,
		want_cooldown: u8,
		byte_2a:       u8,
		want_2a:       u8,
		get_mine:      u8,
		want_mine:     u8,
	}
	cases := []Case{
		{0x00, 0xFF, 0xFF, 0x1A, 0x1A, 0x05, 0x05, 0x08, 0x08, 0x01, 0x01},
		{0x07, 0xB4, 0xB4, 0x1A, 0x1A, 0x05, 0x05, 0x08, 0x08, 0x01, 0x01},
		{0x08, 0xFF, 0xCF, 0x1A, 0x1A, 0x05, 0x05, 0x08, 0x08, 0x01, 0x01},
		{0x0B, 0xB0, 0x80, 0x1F, 0x1F, 0x00, 0x00, 0xFF, 0xFF, 0x03, 0x03},
		{0x0C, 0xFF, 0xCF, 0x1A, 0x00, 0x05, 0x05, 0x08, 0x08, 0x01, 0x01},
		{0x0F, 0xF5, 0xC5, 0xFF, 0x00, 0x01, 0x01, 0x08, 0x08, 0x01, 0x01},
		{0x10, 0xFF, 0xCF, 0x1A, 0x00, 0x01, 0x18, 0x08, 0x08, 0x01, 0x01},
		{0x13, 0x80, 0x80, 0x02, 0x00, 0xFF, 0x18, 0x08, 0x08, 0x01, 0x01},
		{0x14, 0xFF, 0xCF, 0x1A, 0x00, 0x00, 0x18, 0xFF, 0x00, 0xFF, 0x00},
		{0xFF, 0xB5, 0x85, 0x11, 0x00, 0x18, 0x18, 0x04, 0x00, 0x01, 0x00},
	}
	for c in cases {
		ship: Ship_Record
		ship.damage = c.damage
		ship.flags = c.flags
		ship.seek = c.seek
		ship.seek_distance = 0x00FA
		ship.weapons_cooldown = c.cooldown
		ship.byte_2a = c.byte_2a
		ship.get_mine = c.get_mine
		ship.invisibility = 0x63
		ship.energy = 0x1234
		ship.heading = 0x21
		apply_damage_thresholds(&ship)
		testing.expect_value(t, ship.damage, c.damage)
		testing.expect_value(t, ship.flags, c.want_flags)
		testing.expect_value(t, ship.seek, c.want_seek)
		testing.expect_value(t, ship.seek_distance, u16(0x00FA))
		testing.expect_value(t, ship.weapons_cooldown, c.want_cooldown)
		testing.expect_value(t, ship.byte_2a, c.want_2a)
		testing.expect_value(t, ship.get_mine, c.want_mine)
		testing.expect_value(t, ship.invisibility, u8(0x63))
		testing.expect_value(t, ship.energy, u16(0x1234))
		testing.expect_value(t, ship.heading, u8(0x21))
	}

	// Damage that stays at 0x10 stores 0x18 again on the next call.
	ship: Ship_Record
	ship.damage = 0x10
	ship.flags = 0x80
	ship.weapons_cooldown = 0x18
	apply_damage_thresholds(&ship)
	ship.weapons_cooldown = 0x99
	apply_damage_thresholds(&ship)
	testing.expect_value(t, ship.weapons_cooldown, u8(0x18))
	testing.expect_value(t, ship.flags, u8(0x80))
}

@(test)
test_charge_impulse_and_heal :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.ships[2][2].energy = 0x1111

	// A side byte of exactly 1 zeros energy and leaves the rest of the record.
	ds.current_side = 0
	ds.side_89d8[0] = 1
	ds.frame_count = 0
	ship := &ds.ships[0][0]
	ship.energy = 0x1000
	ship.weapons_cooldown = 5
	ship.warp = 3
	ship.pending_charge = 9
	ship.damage = 4
	ship.impulse = 0x58
	ship.flags = 0xA0
	ship.heading = 0x21
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.energy, u16(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(5))
	testing.expect_value(t, ship.warp, u8(3))
	testing.expect_value(t, ship.pending_charge, u16(9))
	testing.expect_value(t, ship.damage, u8(4))
	testing.expect_value(t, ship.impulse, u8(0x58))
	testing.expect_value(t, ship.flags, u8(0xA0))
	testing.expect_value(t, ship.heading, u8(0x21))

	// current_side selects the byte. Side 1 is 1, so this ship is zeroed.
	ds.side_89d8 = {0, 1, 0, 0}
	ds.current_side = 1
	ship = &ds.ships[1][2]
	ship.energy = 50
	ship.weapons_cooldown = 2
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.energy, u16(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(2))

	// Side 0 is 0. Frame 1 still ticks the cooldown and clears warp at 0x7D0.
	ds.current_side = 0
	ds.frame_count = 1
	ship = &ds.ships[0][1]
	ship.energy = 0x07D0
	ship.warp = 9
	ship.weapons_cooldown = 1
	ship.impulse = 0x4F
	ship.pending_charge = 11
	ship.damage = 6
	ship.flags = 0x80
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.energy, u16(0x07D0))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(11))
	testing.expect_value(t, ship.damage, u8(6))

	// Energy 0x7D1 keeps warp. A zero cooldown stays 0. Frame 3 skips the charge.
	ds.frame_count = 3
	ship.energy = 0x07D1
	ship.warp = 4
	ship.weapons_cooldown = 0
	ship.pending_charge = 11
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.warp, u8(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(11))
	testing.expect_value(t, ship.energy, u16(0x07D1))

	// A side byte of 0x81 is not 1. The high byte of the frame word is ignored.
	ds.side_89d8[0] = 0x81
	ds.frame_count = 0x0101
	ship.energy = 0x2000
	ship.warp = 6
	ship.weapons_cooldown = 8
	ship.pending_charge = 3
	ship.damage = 2
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.energy, u16(0x2000))
	testing.expect_value(t, ship.warp, u8(6))
	testing.expect_value(t, ship.weapons_cooldown, u8(7))
	testing.expect_value(t, ship.pending_charge, u16(3))
	testing.expect_value(t, ship.damage, u8(2))

	// Energy above both thresholds. Frame 0 charges the actual nibble and does
	// not heal while damage is 0.
	ds.side_89d8[0] = 0
	ds.frame_count = 0
	costs := []u16{0, 5, 5, 5, 10, 10, 10, 10, 15, 15, 15, 10, 10, 10, 10, 10}
	for nibble in 0 ..< 16 {
		ship.energy = 0x2000
		ship.warp = 6
		ship.weapons_cooldown = 0
		ship.flags = 0x80
		ship.impulse = 0xA0 | u8(nibble)
		ship.pending_charge = 0
		ship.damage = 0
		charge_impulse_and_heal(ds, ship)
		testing.expectf(t, ship.pending_charge == costs[nibble], "nibble %d charge %d", nibble, ship.pending_charge)
		testing.expectf(t, ship.damage == 0, "nibble %d damage %d", nibble, ship.damage)
		testing.expectf(t, ship.warp == 6, "nibble %d warp %d", nibble, ship.warp)
		testing.expectf(t, ship.impulse == 0xA0 | u8(nibble), "nibble %d impulse %d", nibble, ship.impulse)
	}

	// 0x3E8 halves the cost. 0x3E9 keeps it. Nibble 8 costs 15, so the halves are 7 and 15.
	ship.energy = 0x03E8
	ship.impulse = 0x08
	ship.pending_charge = 0
	ship.damage = 0
	ship.flags = 0x80
	ship.warp = 2
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(7))
	testing.expect_value(t, ship.warp, u8(0))

	ship.energy = 0x03E9
	ship.pending_charge = 0
	ship.warp = 2
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(15))
	testing.expect_value(t, ship.warp, u8(0))

	// Flag bit 0x20 adds energy / 0x4B to the unhalved cost. 3000 / 75 + 10 = 50.
	ship.energy = 3000
	ship.flags = 0xA0
	ship.impulse = 0x14
	ship.pending_charge = 0
	ship.damage = 4
	ship.warp = 5
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(50))
	testing.expect_value(t, ship.damage, u8(4))
	testing.expect_value(t, ship.warp, u8(5))
	testing.expect_value(t, ship.flags, u8(0xA0))

	// The same energy without the flag charges only the nibble cost.
	ship.flags = 0x80
	ship.pending_charge = 20
	ship.damage = 4
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(30))
	testing.expect_value(t, ship.damage, u8(4))

	// Low energy halves before the division is added. 150 / 75 + (15 >> 1) = 9.
	ship.energy = 150
	ship.flags = 0xA0
	ship.impulse = 0x08
	ship.pending_charge = 0
	ship.damage = 0
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(9))

	// 0xFFFF / 75 + 10 = 883. That stays below the damage bump at 0x400.
	ship.energy = 0xFFFF
	ship.flags = 0xA0
	ship.impulse = 0x0F
	ship.pending_charge = 0
	ship.damage = 9
	ship.warp = 1
	ds.frame_count = 8
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(883))
	testing.expect_value(t, ship.damage, u8(9))
	testing.expect_value(t, ship.warp, u8(1))

	// Frame 0 heals when the actual nibble is at most 2, and leaves higher nibbles.
	ds.frame_count = 0
	ship.energy = 0x2000
	ship.flags = 0x80
	ship.impulse = 0x02
	ship.pending_charge = 0
	ship.damage = 4
	ship.warp = 6
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(5))
	testing.expect_value(t, ship.damage, u8(3))

	ship.impulse = 0x03
	ship.pending_charge = 0
	ship.damage = 4
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(5))
	testing.expect_value(t, ship.damage, u8(4))

	ship.impulse = 0x00
	ship.pending_charge = 0
	ship.damage = 0
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.damage, u8(0))

	// Frame 4 has bit 2 set, so nibble 15 heals too. 0x0104 uses the same low byte.
	ds.frame_count = 0x0104
	ship.impulse = 0x0F
	ship.pending_charge = 0
	ship.damage = 1
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(10))
	testing.expect_value(t, ship.damage, u8(0))

	// A charge already at 0xFFFE saturates. The added 5 does not bump damage.
	ds.frame_count = 0
	ship.energy = 0x2000
	ship.impulse = 0x01
	ship.pending_charge = 0xFFFE
	ship.damage = 0
	charge_impulse_and_heal(ds, ship)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0))

	testing.expect_value(t, ds.frame_count, u16(0))
	testing.expect_value(t, ds.ships[2][2].energy, u16(0x1111))
	testing.expect_value(t, ds.ships[2][2].pending_charge, u16(0))
}

@(test)
test_add_scaled_charge :: proc(t: ^testing.T) {
	Case :: struct {
		ax:          u16,
		byte_34:     u8,
		flags:       u8,
		shot:        u8,
		charge:      u16,
		damage:      u8,
		want_charge: u16,
		want_damage: u8,
		want_ax:     u16,
	}
	cases := []Case{
		{0x0400, 0x00, 0x00, 0x00, 0x0000, 0x00, 0x0400, 0x01, 0x0400},
		{0x1000, 0x01, 0x00, 0x00, 0x0000, 0x00, 0x0400, 0x01, 0x0400},
		{0x0FFF, 0xFF, 0x00, 0x00, 0x0000, 0x00, 0x03FF, 0x00, 0x03FF},
		{10, 0x00, 0x20, 0x00, 0x0000, 0x00, 3, 0x00, 3},
		{10, 0x00, 0x20, 0x80, 0x0000, 0x00, 10, 0x00, 10},
		{8, 0x00, 0x20, 0x26, 0x0000, 0x00, 2, 0x00, 2},
		{5, 0x00, 0xA0, 0x00, 0x0000, 0x00, 1, 0x00, 1},
		{5, 0x00, 0x00, 0x00, 0x0000, 0x00, 5, 0x00, 5},
		{0xFFFF, 0x01, 0x20, 0x00, 0x0000, 0x00, 5461, 0x05, 5461},
		{0xFFFF, 0x00, 0x20, 0x00, 0x0000, 0x00, 0x5555, 21, 0x5555},
		{0xFFFF, 0x01, 0x00, 0x00, 0x0000, 0x00, 0x3FFF, 15, 0x3FFF},
		{0x0200, 0x00, 0x00, 0x00, 0xFF00, 0x00, 0xFFFF, 0x00, 0x0200},
		{0, 0x00, 0x20, 0x00, 0xFFFF, 0x04, 0xFFFF, 0x04, 0},
		{2, 0x00, 0x20, 0x7F, 0x0000, 0x00, 0, 0x00, 0},
		{0x1000, 0x01, 0x20, 0x80, 0x0000, 0x00, 0x0400, 0x01, 0x0400},
		{0x0400, 0x00, 0x00, 0x00, 0x0000, 0xFF, 0x0400, 0x00, 0x0400},
		{0xFFFF, 0x00, 0x20, 0x00, 0xFF00, 0xF0, 0xFFFF, 0x05, 0x5555},
		{100, 0x00, 0x20, 0x00, 0x0000, 0x00, 33, 0x00, 33},
		{0x1388, 0x01, 0x20, 0x00, 0x0000, 0x00, 416, 0x00, 416},
		{1, 0x00, 0x20, 0x00, 7, 0x00, 7, 0x00, 0},
	}
	for c in cases {
		ship: Ship_Record
		ship.byte_34 = c.byte_34
		ship.flags = c.flags
		ship.shot = c.shot
		ship.pending_charge = c.charge
		ship.damage = c.damage
		ship.energy = 0x1234
		ship.heading = 0x21
		got := add_scaled_charge(&ship, c.ax)
		testing.expect_value(t, got, c.want_ax)
		testing.expect_value(t, ship.pending_charge, c.want_charge)
		testing.expect_value(t, ship.damage, c.want_damage)
		testing.expect_value(t, ship.byte_34, c.byte_34)
		testing.expect_value(t, ship.flags, c.flags)
		testing.expect_value(t, ship.shot, c.shot)
		testing.expect_value(t, ship.energy, u16(0x1234))
		testing.expect_value(t, ship.heading, u8(0x21))
	}
}

@(test)
test_read_handicap :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.ids[0][3] = 9
	ds.ids[0][4] = 2
	ds.ids[1][4] = 7
	ds.ids[2][4] = 0
	ds.ids[3][4] = 0xFF

	ds.current_side = 0
	testing.expect_value(t, read_handicap(ds), u8(2))
	ds.current_side = 1
	testing.expect_value(t, read_handicap(ds), u8(7))
	ds.current_side = 2
	testing.expect_value(t, read_handicap(ds), u8(0))
	ds.current_side = 3
	testing.expect_value(t, read_handicap(ds), u8(0xFF))
	// 1000:1ece masks the side with 3. 5 selects the same record as 1.
	ds.current_side = 5
	testing.expect_value(t, read_handicap(ds), u8(7))
	testing.expect_value(t, ds.ids[0][3], u8(9))
	testing.expect_value(t, ds.ids[1][4], u8(7))
}

@(test)
test_drain_invisibility :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.current_side = 0
	ds.ids[0][4] = 0

	// Odd frames return before any of the ship tests.
	ds.frame_count = 1
	ship := &ds.ships[0][0]
	ship.flags = 0x90
	ship.invisibility = 5
	ship.shot = 0
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(5))
	testing.expect_value(t, ship.flags, u8(0x90))

	// A shot in flight, a clear invisible bit, or flag bits 0x44 return.
	ds.frame_count = 0
	ship.shot = 0x26
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(5))
	ship.shot = 0
	ship.flags = 0x80
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(5))
	testing.expect_value(t, ship.flags, u8(0x80))
	ship.flags = 0x14
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.flags, u8(0x14))
	ship.flags = 0x50
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.flags, u8(0x50))

	// An invisibility byte of 0 clears bit 0x10 and does not read the handicap.
	ds.ids[0][4] = 9
	ship.flags = 0xB1
	ship.invisibility = 0
	ship.energy = 0x1234
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.flags, u8(0xA1))
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ds.ids[0][4], u8(9))
	testing.expect_value(t, ship.energy, u16(0x1234))

	// Handicap below 4 decrements on every even frame, including frame 0.
	ds.ids[0][4] = 3
	ship.flags = 0x90
	ship.invisibility = 3
	ds.frame_count = 0
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(2))
	testing.expect_value(t, ship.flags, u8(0x90))

	// The decrement that reaches zero clears the invisible bit.
	ship.invisibility = 1
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))

	// Handicap 4 skips a frame whose low two bits are clear, and decrements
	// when they are 2. The high byte of the frame word is not read.
	ds.ids[0][4] = 4
	ship.flags = 0x90
	ship.invisibility = 5
	ds.frame_count = 0x0100
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(5))
	testing.expect_value(t, ship.flags, u8(0x90))
	ds.frame_count = 0x0102
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(4))
	testing.expect_value(t, ship.flags, u8(0x90))

	// current_side selects the handicap byte. Side 1 is below 4.
	ds.current_side = 1
	ds.ids[1][4] = 1
	ds.frame_count = 4
	ship = &ds.ships[1][0]
	ship.flags = 0x10
	ship.invisibility = 2
	drain_invisibility(ds, ship)
	testing.expect_value(t, ship.invisibility, u8(1))
	testing.expect_value(t, ship.flags, u8(0x10))
}

@(test)
test_spawn_debris :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship := &ds.ships[0][0]
	ship.x = 0x1234
	ship.y = 0xABCD
	ship.plane = 2
	ship.team = 7
	ship.flags = 0x08

	spawn_debris(ds, ship)
	testing.expect_value(t, ds.debris[0][0], u8(0xC8))
	testing.expect_value(t, ds.debris[0][1], u8(0x34))
	testing.expect_value(t, ds.debris[0][2], u8(0x12))
	testing.expect_value(t, ds.debris[0][3], u8(0xCD))
	testing.expect_value(t, ds.debris[0][4], u8(0xAB))
	testing.expect_value(t, ds.debris[0][5], u8(2))
	testing.expect_value(t, ds.debris[0][6], u8(7))
	testing.expect_value(t, ds.debris[1][0], u8(0))
	testing.expect_value(t, ship.flags, u8(0x08))
	testing.expect_value(t, ship.x, u16(0x1234))

	// The next free slot is used, and junk in that slot is overwritten.
	ds.debris[1][1] = 0xEE
	ds.debris[1][4] = 0xEE
	ship.x = 1
	ship.y = 2
	ship.plane = 0
	ship.team = 3
	spawn_debris(ds, ship)
	testing.expect_value(t, ds.debris[0][0], u8(0xC8))
	testing.expect_value(t, ds.debris[1][0], u8(0xC8))
	testing.expect_value(t, ds.debris[1][1], u8(1))
	testing.expect_value(t, ds.debris[1][2], u8(0))
	testing.expect_value(t, ds.debris[1][3], u8(2))
	testing.expect_value(t, ds.debris[1][4], u8(0))
	testing.expect_value(t, ds.debris[1][5], u8(0))
	testing.expect_value(t, ds.debris[1][6], u8(3))
	testing.expect_value(t, ds.debris[2][0], u8(0))

	for &slot in ds.debris {
		slot[0] = 1
	}
	spawn_debris(ds, ship)
	for slot in ds.debris {
		testing.expect_value(t, slot[0], u8(1))
	}
	testing.expect_value(t, ship.x, u16(1))
}

@(test)
test_age_debris :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	// Frames whose low 3 bits are not 4 leave every lifetime alone.
	ds.debris[0][0] = 2
	ds.debris[0][1] = 0x11
	ds.debris[47][0] = 1
	ds.debris[47][6] = 0x22
	ds.debris[1][0] = 0
	ds.debris[1][3] = 0xEE
	frames := [4]u16{0, 3, 5, 0x0103}
	for frame in frames {
		ds.frame_count = frame
		age_debris(ds)
		testing.expect_value(t, ds.debris[0][0], u8(2))
		testing.expect_value(t, ds.debris[47][0], u8(1))
		testing.expect_value(t, ds.debris[1][3], u8(0xEE))
	}

	// Frame 4 counts every live slot. A lifetime of 1 hits zero and the
	// other bytes stay. An empty slot stays empty. The walk continues.
	ds.frame_count = 4
	age_debris(ds)
	testing.expect_value(t, ds.debris[0][0], u8(1))
	testing.expect_value(t, ds.debris[0][1], u8(0x11))
	testing.expect_value(t, ds.debris[47][0], u8(0))
	testing.expect_value(t, ds.debris[47][6], u8(0x22))
	testing.expect_value(t, ds.debris[1][0], u8(0))
	testing.expect_value(t, ds.debris[1][3], u8(0xEE))

	// The high byte is not part of the test. 0x0C and 0xFF04 also match.
	ds.frame_count = 0x0104
	age_debris(ds)
	testing.expect_value(t, ds.debris[0][0], u8(0))
	testing.expect_value(t, ds.debris[0][1], u8(0x11))
	ds.debris[2][0] = 3
	ds.frame_count = 0x0C
	age_debris(ds)
	testing.expect_value(t, ds.debris[2][0], u8(2))
	ds.frame_count = 0xFF04
	age_debris(ds)
	testing.expect_value(t, ds.debris[2][0], u8(1))
}

@(test)
test_tick_mine_lifetimes :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.bases[0][6] = 20
	ds.bases[0][0] = 0x80
	ds.bases[1][6] = 0xFF
	ds.mines[0][0][0] = 0
	ds.mines[0][0][1] = 0x11
	ds.mines[0][1][0] = 1
	ds.mines[0][1][3] = 0x22
	ds.mines[0][2][0] = 2
	ds.mines[0][3][0] = 3
	ds.mines[0][4][0] = 0x10
	ds.mines[1][0][0] = 1
	ds.mines[1][1][0] = 1
	ds.mines[3][19][0] = 4
	ds.frame_count = 1

	tick_mine_lifetimes(ds)
	testing.expect_value(t, ds.mines[0][0][0], u8(0))
	testing.expect_value(t, ds.mines[0][0][1], u8(0x11))
	testing.expect_value(t, ds.mines[0][1][0], u8(0))
	testing.expect_value(t, ds.mines[0][1][3], u8(0x22))
	testing.expect_value(t, ds.mines[0][2][0], u8(1))
	testing.expect_value(t, ds.mines[0][3][0], u8(3))
	testing.expect_value(t, ds.mines[0][4][0], u8(0x10))
	testing.expect_value(t, ds.bases[0][6], u8(21))
	testing.expect_value(t, ds.bases[0][0], u8(0x80))
	// Two expirations on side 1 wrap the stock byte.
	testing.expect_value(t, ds.mines[1][0][0], u8(0))
	testing.expect_value(t, ds.mines[1][1][0], u8(0))
	testing.expect_value(t, ds.bases[1][6], u8(1))
	testing.expect_value(t, ds.mines[3][19][0], u8(4))

	// Frame low byte 0 decrements lifetimes above 2. The high byte is ignored.
	ds.frame_count = 0x0100
	ds.mines[0][2][0] = 2
	tick_mine_lifetimes(ds)
	testing.expect_value(t, ds.mines[0][2][0], u8(1))
	testing.expect_value(t, ds.mines[0][3][0], u8(2))
	testing.expect_value(t, ds.mines[0][4][0], u8(0x0F))
	testing.expect_value(t, ds.mines[3][19][0], u8(3))
	testing.expect_value(t, ds.bases[0][6], u8(21))
}

@(test)
test_update_pause :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.pause_delay = 5
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0))
	testing.expect_value(t, ds.pause_delay, u8(0))

	ds.pause_mask = 0x01
	ds.pause_delay = 0
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0x8F))

	ds.pause_mask = 0x10
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0x9F))

	ds.pause_mask = 0x05
	ds.pause_delay = 3
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0x05))
	testing.expect_value(t, ds.pause_delay, u8(2))

	for side in 0 ..< 4 {
		ds.ids[side][0] = 'm'
		ds.side_end[side] = 0
	}
	ds.pause_mask = 0x8F
	ds.pause_delay = 9
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0x8F))
	testing.expect_value(t, ds.pause_delay, u8(9))

	ds.side_end[1] = 1
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0x8D))
	testing.expect_value(t, ds.side_end[1], u8(1))

	ds.side_end[1] = 0
	ds.ids[2][0] = 'x'
	ds.pause_mask = 0xFF
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0xFB))
	testing.expect_value(t, ds.ids[2][0], u8('x'))

	for side in 0 ..< 4 {
		ds.side_end[side] = 1
	}
	ds.pause_mask = 0x8F
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0))

	ds.pause_mask = 0x80
	for side in 0 ..< 4 {
		ds.side_end[side] = 0
		ds.ids[side][0] = 'm'
	}
	update_pause(ds)
	testing.expect_value(t, ds.pause_mask, u8(0))
}

@(test)
test_drain_key_ring :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.clock_enable = 1
	ds.key_read = 0x00E5
	ds.key_write = 0x00E9
	ds.key_ring[0] = 0x41
	ds.key_ring[1] = 0x42
	ds.key_ring[2] = 0x43
	ds.key_ring[3] = 0x44
	for &b in ds.key_packet {
		b = 0xFF
	}
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0x41))
	testing.expect_value(t, ds.key_packet[1], u8(0x42))
	testing.expect_value(t, ds.key_packet[2], u8(0x43))
	testing.expect_value(t, ds.key_packet[3], u8(0x44))
	testing.expect_value(t, ds.key_read, u16(0x00E9))
	testing.expect_value(t, ds.key_write, u16(0x00E9))

	ds.key_packet = {0xFF, 0xFF, 0xFF, 0xFF}
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0))
	testing.expect_value(t, ds.key_packet[1], u8(0))
	testing.expect_value(t, ds.key_packet[2], u8(0))
	testing.expect_value(t, ds.key_packet[3], u8(0))
	testing.expect_value(t, ds.key_read, u16(0x00E9))

	ds.clock_enable = 0
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0x86))
	testing.expect_value(t, ds.key_packet[3], u8(0x86))

	ds.clock_enable = 1
	ds.key_read = 0x00E5
	ds.key_write = 0x00E7
	ds.key_ring[0] = 0x11
	ds.key_ring[1] = 0x22
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0x11))
	testing.expect_value(t, ds.key_packet[1], u8(0x22))
	testing.expect_value(t, ds.key_packet[2], u8(0))
	testing.expect_value(t, ds.key_packet[3], u8(0))
	testing.expect_value(t, ds.key_read, u16(0x00E7))

	// A zero key is consumed, and the bytes after it stay in the ring.
	ds.key_read = 0x00E5
	ds.key_write = 0x00E8
	ds.key_ring[0] = 0x41
	ds.key_ring[1] = 0
	ds.key_ring[2] = 0x42
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0x41))
	testing.expect_value(t, ds.key_packet[1], u8(0))
	testing.expect_value(t, ds.key_packet[2], u8(0))
	testing.expect_value(t, ds.key_packet[3], u8(0))
	testing.expect_value(t, ds.key_read, u16(0x00E7))
	testing.expect_value(t, ds.key_ring[2], u8(0x42))

	ds.clock_enable = 0
	ds.key_read = 0x00E5
	ds.key_write = 0x00E8
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0x41))
	testing.expect_value(t, ds.key_packet[1], u8(0x86))
	testing.expect_value(t, ds.key_packet[2], u8(0x86))
	testing.expect_value(t, ds.key_packet[3], u8(0x86))

	// The read pointer wraps from 00ED to 00E5.
	ds.clock_enable = 1
	ds.key_read = 0x00EC
	ds.key_write = 0x00E6
	ds.key_ring[7] = 0x11
	ds.key_ring[0] = 0x22
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(0x11))
	testing.expect_value(t, ds.key_packet[1], u8(0x22))
	testing.expect_value(t, ds.key_packet[2], u8(0))
	testing.expect_value(t, ds.key_packet[3], u8(0))
	testing.expect_value(t, ds.key_read, u16(0x00E6))
	testing.expect_value(t, ds.key_write, u16(0x00E6))

	ds.key_read = 0x00EA
	ds.key_write = 0x00E8
	ds.key_ring[5] = 1
	ds.key_ring[6] = 2
	ds.key_ring[7] = 3
	ds.key_ring[0] = 4
	ds.key_ring[1] = 5
	ds.key_ring[2] = 6
	drain_key_ring(ds)
	testing.expect_value(t, ds.key_packet[0], u8(1))
	testing.expect_value(t, ds.key_packet[1], u8(2))
	testing.expect_value(t, ds.key_packet[2], u8(3))
	testing.expect_value(t, ds.key_packet[3], u8(4))
	testing.expect_value(t, ds.key_read, u16(0x00E6))
	testing.expect_value(t, ds.key_write, u16(0x00E8))
	testing.expect_value(t, ds.key_ring[1], u8(5))
}

@(test)
test_step_position :: proc(t: ^testing.T) {
	x, y: u16
	step_position(&x, &y, 1, 0)
	testing.expect_value(t, x, u16(0))
	testing.expect_value(t, y, u16(5))

	x, y = 0, 0
	step_position(&x, &y, 1, 1)
	testing.expect_value(t, x, u16(2))
	testing.expect_value(t, y, u16(4))

	x, y = 0, 0
	step_position(&x, &y, 1, 2)
	testing.expect_value(t, x, u16(3))
	testing.expect_value(t, y, u16(3))

	x, y = 0, 0
	step_position(&x, &y, 1, 3)
	testing.expect_value(t, x, u16(4))
	testing.expect_value(t, y, u16(2))

	x, y = 0, 0
	step_position(&x, &y, 1, 4)
	testing.expect_value(t, x, u16(5))
	testing.expect_value(t, y, u16(0))

	x, y = 0, 0
	step_position(&x, &y, 1, 8)
	testing.expect_value(t, x, u16(0))
	testing.expect_value(t, y, u16(0x3FFB))

	x, y = 0, 0
	step_position(&x, &y, 1, 0x0C)
	testing.expect_value(t, x, u16(0x3FFB))
	testing.expect_value(t, y, u16(0))

	// Bit 4 is outside the quadrant field, so this matches heading 0.
	x, y = 0, 0
	step_position(&x, &y, 1, 0x10)
	testing.expect_value(t, x, u16(0))
	testing.expect_value(t, y, u16(5))

	// Heading 5 takes the second vector of speed 1 and rotates it once.
	x, y = 0, 0
	step_position(&x, &y, 1, 5)
	testing.expect_value(t, x, u16(4))
	testing.expect_value(t, y, u16(0x3FFE))

	x, y = 0, 0
	step_position(&x, &y, 1, 9)
	testing.expect_value(t, x, u16(0x3FFE))
	testing.expect_value(t, y, u16(0x3FFC))

	x, y = 0, 0
	step_position(&x, &y, 1, 0x0D)
	testing.expect_value(t, x, u16(0x3FFC))
	testing.expect_value(t, y, u16(2))

	x, y = 0, 0
	step_position(&x, &y, 1, 0xF5)
	testing.expect_value(t, x, u16(4))
	testing.expect_value(t, y, u16(0x3FFE))

	x, y = 0, 0
	step_position(&x, &y, 2, 0)
	testing.expect_value(t, x, u16(0))
	testing.expect_value(t, y, u16(9))

	x, y = 0, 0
	step_position(&x, &y, 31, 0)
	testing.expect_value(t, x, u16(0))
	testing.expect_value(t, y, u16(0x8C))

	x, y = 0, 0
	step_position(&x, &y, 31, 1)
	testing.expect_value(t, x, u16(0x36))
	testing.expect_value(t, y, u16(0x82))

	x, y = 0, 0
	step_position(&x, &y, 31, 0x0C)
	testing.expect_value(t, x, u16(0x3F74))
	testing.expect_value(t, y, u16(0))

	x, y = 0x3FFE, 0x3FFC
	step_position(&x, &y, 1, 4)
	testing.expect_value(t, x, u16(3))
	testing.expect_value(t, y, u16(0x3FFC))

	x, y = 10, 2
	step_position(&x, &y, 1, 8)
	testing.expect_value(t, x, u16(10))
	testing.expect_value(t, y, u16(0x3FFD))

	// DEC of speed 0 indexes CS:4074, whose first word is bytes A2 C6.
	x, y = 0, 0
	step_position(&x, &y, 0, 0)
	testing.expect_value(t, x, u16(0xA2))
	testing.expect_value(t, y, u16(0xC6))

	ship: Ship_Record
	step_position(&ship.x, &ship.y, 1, 0)
	testing.expect_value(t, ship.x, u16(0))
	testing.expect_value(t, ship.y, u16(5))
	ship.shot_x = 100
	ship.shot_y = 100
	step_position(&ship.shot_x, &ship.shot_y, 1, 4)
	testing.expect_value(t, ship.shot_x, u16(105))
	testing.expect_value(t, ship.shot_y, u16(100))
	testing.expect_value(t, ship.x, u16(0))
	testing.expect_value(t, ship.y, u16(5))
}

@(test)
test_fill_mine_slot :: proc(t: ^testing.T) {
	slots: [20][8]u8
	ship: Ship_Record
	ship.x = 0x1234
	ship.y = 0xABCD
	ship.plane = 2
	ship.own_side = 1
	ship.team = 7
	ship.mines = 3
	fill_mine_slot(&slots, &ship)
	testing.expect_value(t, slots[0][0], u8(0xFA))
	testing.expect_value(t, slots[0][1], u8(0x34))
	testing.expect_value(t, slots[0][2], u8(0x12))
	testing.expect_value(t, slots[0][3], u8(0xCD))
	testing.expect_value(t, slots[0][4], u8(0xAB))
	testing.expect_value(t, slots[0][5], u8(2))
	testing.expect_value(t, slots[0][6], u8(1))
	testing.expect_value(t, slots[0][7], u8(7))
	testing.expect_value(t, ship.mines, u8(2))
	testing.expect_value(t, slots[1][0], u8(0))

	slots[0][0] = 1
	slots[1][1] = 0xEE
	fill_mine_slot(&slots, &ship)
	testing.expect_value(t, slots[0][0], u8(1))
	testing.expect_value(t, slots[0][1], u8(0x34))
	testing.expect_value(t, slots[1][0], u8(0xFA))
	testing.expect_value(t, slots[1][1], u8(0x34))
	testing.expect_value(t, ship.mines, u8(1))
	testing.expect_value(t, slots[2][0], u8(0))

	ship.mines = 0
	fill_mine_slot(&slots, &ship)
	testing.expect_value(t, ship.mines, u8(0xFF))
	testing.expect_value(t, slots[2][0], u8(0xFA))
	testing.expect_value(t, slots[2][6], u8(1))

	full: [20][8]u8
	for &slot in full {
		slot[0] = 1
		slot[7] = 0x5A
	}
	ship.mines = 4
	ship.x = 0x1111
	fill_mine_slot(&full, &ship)
	testing.expect_value(t, ship.mines, u8(4))
	testing.expect_value(t, ship.x, u16(0x1111))
	testing.expect_value(t, full[0][1], u8(0))
	testing.expect_value(t, full[19][0], u8(1))
	testing.expect_value(t, full[19][7], u8(0x5A))
}

@(test)
test_apply_energy_charge :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record
	ship.flags = 0x90
	ship.energy = 1000
	ship.pending_charge = 100
	ds.frame_count = 0
	ds.ids[0][4] = 2
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(910))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.flags, u8(0x90))

	ship.flags = 0x90
	ship.energy = 210
	ship.pending_charge = 10
	ds.frame_count = 1
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(200))
	testing.expect_value(t, ship.flags, u8(0x80))

	ship.flags = 0x90
	ship.energy = 211
	ship.pending_charge = 10
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(201))
	testing.expect_value(t, ship.flags, u8(0x90))

	ship.flags = 0x80
	ship.energy = 1000
	ship.pending_charge = 200
	ds.ids[0][4] = 3
	ds.frame_count = 1
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(900))

	ship.energy = 1000
	ship.pending_charge = 200
	ds.ids[0][4] = 2
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(800))

	ship.flags = 0x84
	ship.energy = 0x270F
	ship.pending_charge = 0x1000
	ds.ids[0][4] = 0
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(0x270F))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.flags, u8(0x84))

	ship.flags = 0x84
	ship.energy = 0x2710
	ship.pending_charge = 0x1000
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(0x2710))
	testing.expect_value(t, ship.flags, u8(0x84))

	ship.flags = 0x40
	ship.energy = 20000
	ship.pending_charge = 0x8000
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(0x4620))
	testing.expect_value(t, ship.flags, u8(0x40))

	ship.flags = 0x80
	ship.energy = 0x88B8
	ship.pending_charge = 0
	ds.frame_count = 0x0100
	ds.ids[0][4] = 0
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(0x88C2))

	ship.energy = 0x88B9
	ship.pending_charge = 0
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(0x88B9))

	ship.flags = 0x90
	ship.energy = 5
	ship.pending_charge = 15
	ship.mines = 0
	ds.frame_count = 0
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(5))
	testing.expect_value(t, ship.flags, u8(8))
	testing.expect_value(t, ship.pending_charge, u16(0))

	ship.flags = 0xB1
	ship.energy = 100
	ship.pending_charge = 0xC34F
	ship.mines = 0
	ship.x = 0x1234
	ship.y = 0x00AB
	ship.plane = 3
	ship.own_side = 2
	ship.team = 9
	ds.frame_count = 1
	ds.current_side = 5
	ds.ids[1][4] = 0
	ds.mines[1][0][0] = 1
	ds.mines[1][0][1] = 0x11
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.energy, u16(100))
	testing.expect_value(t, ship.flags, u8(8))
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ds.mines[1][0][0], u8(1))
	testing.expect_value(t, ds.mines[1][0][1], u8(0x11))
	testing.expect_value(t, ds.mines[0][1][0], u8(0))

	ship.flags = 0xB1
	ship.energy = 100
	ship.pending_charge = 0xC350
	ship.mines = 2
	ds.current_side = 5
	apply_energy_charge(ds, &ship)
	testing.expect_value(t, ship.flags, u8(12))
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ship.energy, u16(100))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.mines[1][1][0], u8(0xFA))
	testing.expect_value(t, ds.mines[1][1][1], u8(0x34))
	testing.expect_value(t, ds.mines[1][1][2], u8(0x12))
	testing.expect_value(t, ds.mines[1][1][3], u8(0xAB))
	testing.expect_value(t, ds.mines[1][1][5], u8(3))
	testing.expect_value(t, ds.mines[1][1][6], u8(2))
	testing.expect_value(t, ds.mines[1][1][7], u8(9))
	testing.expect_value(t, ds.mines[1][2][0], u8(0xFA))
	testing.expect_value(t, ds.mines[1][3][0], u8(0))
	testing.expect_value(t, ds.ids[1][4], u8(0))
}

@(test)
test_move_ships_and_shots :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.extra_records[0].flags = 0x80
	ds.extra_records[0].impulse = 1
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[0].x, u16(0))
	testing.expect_value(t, ds.extra_records[0].y, u16(5))

	ds.extra_records[1].flags = 0
	ds.extra_records[1].impulse = 1
	ds.extra_records[1].x = 50
	ds.extra_records[1].y = 50
	ds.extra_records[1].shot = 0x0A
	ds.extra_records[1].shot_heading = 0x0100
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[1].x, u16(50))
	testing.expect_value(t, ds.extra_records[1].y, u16(50))
	testing.expect_value(t, ds.extra_records[1].shot_y, u16(5))
	testing.expect_value(t, ds.extra_records[1].shot, u8(9))
	testing.expect_value(t, ds.extra_records[0].y, u16(10))

	ds.extra_records[2].flags = 0x80
	ds.extra_records[2].impulse = 0x0B
	ds.extra_records[2].warp = 5
	ds.extra_records[2].energy = 0x07D0
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[2].y, u16(0x5A))
	testing.expect_value(t, ds.extra_records[2].warp, u8(4))
	testing.expect_value(t, ds.extra_records[2].pending_charge, u16(0x64))
	testing.expect_value(t, ds.extra_records[2].damage, u8(0))

	ds.extra_records[3].flags = 0x80
	ds.extra_records[3].impulse = 0x0B
	ds.extra_records[3].warp = 5
	ds.extra_records[3].energy = 0x07CF
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[3].y, u16(0x32))
	testing.expect_value(t, ds.extra_records[3].warp, u8(5))
	testing.expect_value(t, ds.extra_records[3].pending_charge, u16(0))

	ds.extra_records[4].flags = 0x80
	ds.extra_records[4].impulse = 0x0B
	ds.extra_records[4].warp = 0
	ds.extra_records[4].energy = 0x2000
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[4].y, u16(0x32))
	testing.expect_value(t, ds.extra_records[4].warp, u8(0))

	ds.extra_records[5].flags = 0x80
	ds.extra_records[5].heading = 0x10
	ds.extra_records[5].x = 1
	ds.extra_records[5].y = 1
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[5].x, u16(1))
	testing.expect_value(t, ds.extra_records[5].y, u16(1))

	ds.extra_records[6].flags = 0x80
	ds.extra_records[6].impulse = 1
	ds.extra_records[6].heading = 0x14
	ds.extra_records[6].x = 0x3FFE
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[6].x, u16(3))
	testing.expect_value(t, ds.extra_records[6].y, u16(0))

	ds.extra_records[7].flags = 0x80
	ds.extra_records[7].impulse = 0x0F
	ds.extra_records[7].warp = 1
	ds.extra_records[7].energy = 3000
	move_ships_and_shots(ds)
	testing.expect_value(t, ds.extra_records[7].y, u16(0x6C))
	testing.expect_value(t, ds.extra_records[7].warp, u8(0))
	testing.expect_value(t, ds.extra_records[7].pending_charge, u16(0x64))

	ship := &ds.ships[1][2]
	ship.flags = 0x80
	ship.shot = 2
	ship.shot_heading = 0xFF00
	move_ships_and_shots(ds)
	testing.expect_value(t, ship.shot_heading, u16(0x0800))
	testing.expect_value(t, ship.shot_y, u16(0x24))
	testing.expect_value(t, ship.shot, u8(1))
	testing.expect_value(t, ship.x, u16(0))
	testing.expect_value(t, ship.y, u16(0))

	phaser := &ds.ships[0][0]
	phaser.shot = 0x81
	phaser.shot_heading = 0x0100
	phaser.shot_x = 10
	move_ships_and_shots(ds)
	testing.expect_value(t, phaser.shot_x, u16(10))
	testing.expect_value(t, phaser.shot_y, u16(5))
	testing.expect_value(t, phaser.shot, u8(0))

	aft := &ds.ships[0][1]
	aft.shot = 0xC1
	aft.shot_heading = 0
	move_ships_and_shots(ds)
	testing.expect_value(t, aft.shot, u8(0))
	testing.expect_value(t, aft.shot_x, u16(0))
	testing.expect_value(t, aft.shot_y, u16(0))

	held := &ds.ships[0][2]
	held.shot = 5
	held.shot_heading = 0x0003
	move_ships_and_shots(ds)
	testing.expect_value(t, held.shot, u8(4))
	testing.expect_value(t, held.shot_heading, u16(0x0003))
	testing.expect_value(t, held.shot_x, u16(0))

	last := &ds.ships[3][3]
	last.flags = 0x80
	last.impulse = 1
	last.y = 7
	move_ships_and_shots(ds)
	testing.expect_value(t, last.y, u16(12))
	testing.expect_value(t, ds.ships[2][0].y, u16(0))
}

@(test)
test_update_side_ships :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	blank :: proc(ds: ^DS_Segment) {
		ds.ships = {}
		ds.bases = {}
		ds.debris = {}
		ds.side_end = {}
		ds.side_89d8 = {}
		ds.side_89dc = {}
		ds.side_score = {}
		ds.ids = {}
		ds.byte_a295 = 0
		ds.frame_count = 1
		ds.current_side = 0
		ds.mode_bits = 0
	}

	// One alive ship and three empty slots. The base has no ships left.
	blank(ds)
	alive := &ds.ships[0][0]
	alive.flags = 0x80
	alive.energy = 5000
	alive.formation = 7
	for index in 1 ..< 4 {
		ds.ships[0][index].formation = 9
		ds.ships[0][index].byte_34 = 4
		ds.ships[0][index].seek = 2
	}
	ds.bases[0][0x0A] = 0
	set_base_energy(&ds.bases[0], 1000)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.byte_a295, u8(1))
	testing.expect_value(t, ds.side_89dc[0], u8(1))
	testing.expect_value(t, ds.side_end[0], u8(0))
	testing.expect_value(t, alive.flags, u8(0x80))
	testing.expect_value(t, alive.energy, u16(5000))
	testing.expect_value(t, alive.formation, u16(7))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(1000))
	for index in 1 ..< 4 {
		testing.expect_value(t, ds.ships[0][index].flags, u8(0))
		testing.expect_value(t, ds.ships[0][index].formation, u16(0))
		testing.expect_value(t, ds.ships[0][index].byte_34, u8(0))
		testing.expect_value(t, ds.ships[0][index].seek, u8(0))
	}

	// Two ships spawn. The last two slots refuse once the stock is gone.
	blank(ds)
	ds.bases[0][0x0A] = 2
	set_base_energy(&ds.bases[0], 5000)
	ds.bases[0][6] = 0x14
	ds.ids[0][0] = 1
	ds.ids[0][4] = 0
	ds.ships[0][2].formation = 3
	ds.ships[0][3].formation = 3
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].heading, u8(0x00))
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x03E8))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x11))
	testing.expect_value(t, ds.ships[0][0].torpedoes, u8(0))
	testing.expect_value(t, ds.ships[0][1].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][1].heading, u8(0x44))
	testing.expect_value(t, ds.ships[0][2].flags, u8(0))
	testing.expect_value(t, ds.ships[0][2].formation, u16(0))
	testing.expect_value(t, ds.ships[0][3].flags, u8(0))
	testing.expect_value(t, ds.ships[0][3].formation, u16(0))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(4800))
	testing.expect_value(t, ds.bases[0][6], u8(0x14))
	testing.expect_value(t, ds.ids[0][0], u8(1))
	testing.expect_value(t, ds.ids[0][4], u8(0))
	testing.expect_value(t, ds.byte_a295, u8(2))
	testing.expect_value(t, ds.side_89dc[0], u8(2))
	testing.expect_value(t, ds.side_end[0], u8(0))

	// Slot 2 is the one that spawns. Its heading is index times 68.
	blank(ds)
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 5000
	ds.ships[0][1].flags = 0x80
	ds.ships[0][1].energy = 5000
	ds.ships[0][3].formation = 8
	ds.bases[0][0x0A] = 1
	set_base_energy(&ds.bases[0], 1000)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].energy, u16(5000))
	testing.expect_value(t, ds.ships[0][0].heading, u8(0))
	testing.expect_value(t, ds.ships[0][1].energy, u16(5000))
	testing.expect_value(t, ds.ships[0][2].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][2].heading, u8(0x88))
	testing.expect_value(t, ds.ships[0][2].energy, u16(0x03E8))
	testing.expect_value(t, ds.ships[0][3].flags, u8(0))
	testing.expect_value(t, ds.ships[0][3].formation, u16(0))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(900))
	testing.expect_value(t, ds.byte_a295, u8(3))
	testing.expect_value(t, ds.side_89dc[0], u8(3))
	testing.expect_value(t, ds.side_end[0], u8(0))

	// A flag of 1 reaches zero and copies the wreck. A flag of 5 counts down.
	blank(ds)
	ds.ships[0][0].flags = 1
	ds.ships[0][0].x = 0x1234
	ds.ships[0][0].y = 0x00AB
	ds.ships[0][0].plane = 4
	ds.ships[0][0].team = 6
	ds.ships[0][1].flags = 5
	ds.ships[0][2].flags = 3
	ds.ships[0][3].flags = 3
	ds.bases[0][0x0A] = 1
	set_base_energy(&ds.bases[0], 1000)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	testing.expect_value(t, ds.ships[0][1].flags, u8(4))
	testing.expect_value(t, ds.ships[0][2].flags, u8(2))
	testing.expect_value(t, ds.ships[0][3].flags, u8(2))
	testing.expect_value(t, ds.debris[0][0], u8(0xC8))
	testing.expect_value(t, ds.debris[0][1], u8(0x34))
	testing.expect_value(t, ds.debris[0][2], u8(0x12))
	testing.expect_value(t, ds.debris[0][3], u8(0xAB))
	testing.expect_value(t, ds.debris[0][4], u8(0x00))
	testing.expect_value(t, ds.debris[0][5], u8(4))
	testing.expect_value(t, ds.debris[0][6], u8(6))
	testing.expect_value(t, ds.debris[1][0], u8(0))
	testing.expect_value(t, ds.bases[0][0x0A], u8(1))
	testing.expect_value(t, ds.byte_a295, u8(0))
	testing.expect_value(t, ds.side_89dc[0], u8(1))
	testing.expect_value(t, ds.side_end[0], u8(0))

	// Energy death stores flag 8, and this walk immediately decrements it to 7.
	blank(ds)
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 50
	ds.ships[0][0].pending_charge = 100
	ds.ships[0][1].flags = 2
	ds.ships[0][2].flags = 2
	ds.ships[0][3].flags = 2
	ds.bases[0][0x0A] = 1
	set_base_energy(&ds.bases[0], 1000)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(7))
	testing.expect_value(t, ds.ships[0][0].energy, u16(50))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].mines, u8(0))
	testing.expect_value(t, ds.debris[0][0], u8(0))
	testing.expect_value(t, ds.ships[0][1].flags, u8(1))
	testing.expect_value(t, ds.bases[0][0x0A], u8(1))
	testing.expect_value(t, ds.byte_a295, u8(0))
	testing.expect_value(t, ds.side_89dc[0], u8(1))
	testing.expect_value(t, ds.side_end[0], u8(0))

	// A charge of at least 0xC350 stores flag 12, then this walk decrements it to 11.
	blank(ds)
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 50
	ds.ships[0][0].pending_charge = 0xC350
	ds.ships[0][1].flags = 2
	ds.ships[0][2].flags = 2
	ds.ships[0][3].flags = 2
	ds.bases[0][0x0A] = 1
	set_base_energy(&ds.bases[0], 1000)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(11))
	testing.expect_value(t, ds.ships[0][0].energy, u16(50))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.debris[0][0], u8(0))
	testing.expect_value(t, ds.side_end[0], u8(0))
	testing.expect_value(t, ds.bases[0][0x0A], u8(1))

	// A side that is already out still updates ships, then returns. The empty slots spawn.
	blank(ds)
	ds.side_end[0] = 2
	ds.side_89dc[0] = 9
	ds.side_score[0] = 40
	ds.ids[0][5] = 6
	ds.ships[0][0].flags = 1
	ds.ships[0][0].x = 0x0007
	ds.ships[0][0].y = 0x0008
	ds.ships[0][0].plane = 1
	ds.ships[0][0].team = 2
	ds.bases[0][0x0A] = 3
	set_base_energy(&ds.bases[0], 2000)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	testing.expect_value(t, ds.debris[0][0], u8(0xC8))
	testing.expect_value(t, ds.ships[0][1].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][1].heading, u8(0x44))
	testing.expect_value(t, ds.ships[0][2].heading, u8(0x88))
	testing.expect_value(t, ds.ships[0][3].heading, u8(0xCC))
	testing.expect_value(t, ds.byte_a295, u8(3))
	testing.expect_value(t, ds.side_end[0], u8(2))
	testing.expect_value(t, ds.side_89dc[0], u8(9))
	testing.expect_value(t, ds.side_score[0], u16(40))
	testing.expect_value(t, ds.ids[0][5], u8(6))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(1700))

	// side_89d8 of 1 stores end code 3. The ship survives the zeroed energy, then the wipe clears it.
	blank(ds)
	ds.frame_count = 0
	ds.side_89d8[0] = 1
	ds.side_89dc[0] = 9
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 5000
	ds.ships[0][1].flags = 2
	ds.ships[0][2].flags = 2
	ds.ships[0][3].flags = 2
	ds.bases[0][0x0A] = 4
	ds.bases[0][0x0D] = 4
	set_base_energy(&ds.bases[0], 1000)
	ds.ids[0][0] = 0x42
	ds.ids[0][4] = 2
	ds.ids[0][5] = 7
	ds.side_score[0] = 30
	ds.side_score[1] = 50
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	testing.expect_value(t, ds.ships[0][0].energy, u16(10))
	testing.expect_value(t, ds.ships[0][1].flags, u8(1))
	testing.expect_value(t, ds.ships[0][2].flags, u8(1))
	testing.expect_value(t, ds.ships[0][3].flags, u8(1))
	testing.expect_value(t, ds.side_end[0], u8(3))
	testing.expect_value(t, ds.side_89dc[0], u8(9))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0))
	testing.expect_value(t, ds.bases[0][0x0D], u8(0))
	testing.expect_value(t, ds.ids[0][5], u8(0))
	testing.expect_value(t, ds.ids[0][4], u8(2))
	testing.expect_value(t, ds.ids[0][0], u8(0x42))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(50))

	// Base energy 0 clears the ship stock and decrements +0D. A living ship keeps the end code at 0.
	blank(ds)
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 5000
	ds.ships[0][1].flags = 2
	ds.ships[0][2].flags = 2
	ds.ships[0][3].flags = 2
	ds.bases[0][0x0A] = 5
	ds.bases[0][0x0D] = 4
	set_base_energy(&ds.bases[0], 0)
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].energy, u16(5000))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, ds.bases[0][0x0D], u8(3))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0))
	testing.expect_value(t, ds.byte_a295, u8(1))
	testing.expect_value(t, ds.side_89dc[0], u8(1))
	testing.expect_value(t, ds.side_end[0], u8(0))

	// One living ship plus a remaining count of 0xFF wraps the sum and wipes the side.
	blank(ds)
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 5000
	ds.ships[0][1].flags = 2
	ds.ships[0][2].flags = 2
	ds.ships[0][3].flags = 2
	ds.bases[0][0x0A] = 0xFF
	ds.bases[0][0x0D] = 4
	set_base_energy(&ds.bases[0], 1000)
	ds.side_score[0] = 12
	ds.ids[0][5] = 3
	update_side_ships(ds, &ds.ships[0])
	testing.expect_value(t, ds.byte_a295, u8(1))
	testing.expect_value(t, ds.side_89dc[0], u8(0))
	testing.expect_value(t, ds.side_end[0], u8(1))
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	testing.expect_value(t, ds.ships[0][0].energy, u16(5000))
	testing.expect_value(t, ds.ships[0][1].flags, u8(1))
	testing.expect_value(t, ds.ships[0][2].flags, u8(1))
	testing.expect_value(t, ds.ships[0][3].flags, u8(1))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0))
	testing.expect_value(t, ds.bases[0][0x0D], u8(0))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.ids[0][5], u8(0))

	// Side 1's walk leaves side 0 alone.
	blank(ds)
	ds.current_side = 1
	ds.ships[1][0].flags = 0x80
	ds.ships[1][0].energy = 5000
	ds.ships[1][1].formation = 9
	ds.bases[1][0x0A] = 0
	set_base_energy(&ds.bases[1], 1000)
	ds.bases[0][0x0A] = 9
	set_base_energy(&ds.bases[0], 0x1111)
	ds.side_89dc[0] = 8
	ds.side_score[0] = 77
	ds.ids[0][5] = 4
	ds.ids[0][4] = 1
	update_side_ships(ds, &ds.ships[1])
	testing.expect_value(t, ds.byte_a295, u8(1))
	testing.expect_value(t, ds.side_89dc[1], u8(1))
	testing.expect_value(t, ds.side_end[1], u8(0))
	testing.expect_value(t, ds.ships[1][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[1][0].energy, u16(5000))
	testing.expect_value(t, ds.ships[1][1].flags, u8(0))
	testing.expect_value(t, ds.ships[1][1].formation, u16(0))
	testing.expect_value(t, ds.bases[1][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[1]), u16(1000))
	testing.expect_value(t, ds.bases[0][0x0A], u8(9))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1111))
	testing.expect_value(t, ds.side_89dc[0], u8(8))
	testing.expect_value(t, ds.side_end[0], u8(0))
	testing.expect_value(t, ds.side_score[0], u16(77))
	testing.expect_value(t, ds.ids[0][5], u8(4))
	testing.expect_value(t, ds.ids[0][4], u8(1))

	// The wipe clears the side's own records, including ones this call did not walk.
	blank(ds)
	local: [4]Ship_Record
	local[0].formation = 4
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 400
	ds.ships[0][1].flags = 2
	ds.ships[1][0].flags = 0x80
	ds.bases[0][0x0A] = 0
	ds.bases[0][0x0D] = 4
	set_base_energy(&ds.bases[0], 1000)
	ds.side_score[0] = 15
	ds.side_score[1] = 60
	ds.ids[0][0] = 0x41
	ds.ids[0][5] = 3
	ds.ids[1][5] = 8
	update_side_ships(ds, &local)
	testing.expect_value(t, local[0].flags, u8(0))
	testing.expect_value(t, local[0].formation, u16(0))
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	testing.expect_value(t, ds.ships[0][0].energy, u16(400))
	testing.expect_value(t, ds.ships[0][1].flags, u8(2))
	testing.expect_value(t, ds.ships[1][0].flags, u8(0x80))
	testing.expect_value(t, ds.side_end[0], u8(1))
	testing.expect_value(t, ds.side_89dc[0], u8(0))
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0))
	testing.expect_value(t, ds.bases[0][0x0D], u8(0))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(60))
	testing.expect_value(t, ds.ids[0][0], u8(0x41))
	testing.expect_value(t, ds.ids[0][5], u8(0))
	testing.expect_value(t, ds.ids[1][5], u8(8))
}

@(test)
test_spawn_ship :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record

	// No ships left. Carry, base untouched, only the three fields cleared.
	ship.flags = 0x80
	ship.x = 9
	ship.formation = 1
	ship.byte_34 = 2
	ship.seek = 3
	ship.damage = 4
	ds.current_side = 0
	ds.bases[0][0x0A] = 0
	set_base_energy(&ds.bases[0], 5000)
	ds.bases[0][6] = 0x14
	refused := spawn_ship(ds, &ship, 0)
	testing.expect(t, refused)
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(5000))
	testing.expect_value(t, ds.bases[0][6], u8(0x14))
	testing.expect_value(t, ship.formation, u16(0))
	testing.expect_value(t, ship.byte_34, u8(0))
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.x, u16(9))
	testing.expect_value(t, ship.damage, u8(4))

	// Energy exactly 200 refuses and does not spend a ship.
	ship.formation = 5
	ship.byte_34 = 6
	ship.seek = 7
	ship.flags = 0x11
	ds.bases[0][0x0A] = 3
	set_base_energy(&ds.bases[0], 0xC8)
	refused = spawn_ship(ds, &ship, 1)
	testing.expect(t, refused)
	testing.expect_value(t, ds.bases[0][0x0A], u8(3))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0xC8))
	testing.expect_value(t, ship.formation, u16(0))
	testing.expect_value(t, ship.byte_34, u8(0))
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ship.flags, u8(0x11))

	// Energy 201 spends one ship and 100 energy, then fills the record.
	ship.flags = 0xFF
	ship.damage = 9
	ship.shot = 4
	ship.word_24 = 0xABCD
	ship.formation = 1
	ds.bases[0][0x0A] = 3
	set_base_energy(&ds.bases[0], 0xC9)
	ds.bases[0][1] = 0x34
	ds.bases[0][2] = 0x12
	ds.bases[0][3] = 0xCD
	ds.bases[0][4] = 0xAB
	ds.bases[0][5] = 2
	ds.bases[0][6] = 0x14
	ds.bases[0][7] = 0x7D
	ds.bases[0][0x0B] = 3
	ds.bases[0][0x0C] = 7
	ds.ids[0][0] = 0x41
	ds.ids[0][4] = 4
	ds.mode_bits = 0
	refused = spawn_ship(ds, &ship, 1)
	testing.expect(t, !refused)
	testing.expect_value(t, ds.bases[0][0x0A], u8(2))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x65))
	testing.expect_value(t, ds.bases[0][6], u8(0x14))
	testing.expect_value(t, ds.bases[0][7], u8(0x7D))
	testing.expect_value(t, ds.ids[0][4], u8(4))
	testing.expect_value(t, ds.ids[0][0], u8(0x41))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.x, u16(0x1234))
	testing.expect_value(t, ship.y, u16(0xABCD))
	testing.expect_value(t, ship.homing_x, u16(0x1234))
	testing.expect_value(t, ship.homing_y, u16(0xABCD))
	testing.expect_value(t, ship.plane, u8(2))
	testing.expect_value(t, ship.homing_level, u8(2))
	testing.expect_value(t, ship.own_side, u8(3))
	testing.expect_value(t, ship.fire_control, u8(3))
	testing.expect_value(t, ship.team, u8(7))
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ship.byte_2a, u8(0))
	testing.expect_value(t, ship.pad_2c[0], u8(0))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.shot, u8(0))
	testing.expect_value(t, ship.word_24, u16(0))
	testing.expect_value(t, ship.formation, u16(0))
	testing.expect_value(t, ship.byte_34, u8(0))
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ship.torpedoes, u8(5))
	testing.expect_value(t, ship.energy, u16(0x1D4C))
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ship.heading, u8(0x44))
	testing.expect_value(t, ship.impulse, u8(0x11))
	testing.expect_value(t, ship.byte_29, u8(1))

	// current_side 5 uses bases[1] and ids[1]. bases[0] stays.
	ds.current_side = 5
	ds.bases[0][0x0A] = 9
	set_base_energy(&ds.bases[0], 0x1111)
	ds.bases[0][1] = 0x01
	ds.bases[0][2] = 0x00
	ds.bases[1][0x0A] = 3
	set_base_energy(&ds.bases[1], 0xC9)
	ds.bases[1][1] = 0x34
	ds.bases[1][2] = 0x12
	ds.bases[1][3] = 0xCD
	ds.bases[1][4] = 0xAB
	ds.bases[1][5] = 2
	ds.bases[1][6] = 0x14
	ds.bases[1][0x0B] = 3
	ds.bases[1][0x0C] = 7
	ds.ids[0][4] = 9
	ds.ids[1][4] = 4
	ds.mode_bits = 0
	refused = spawn_ship(ds, &ship, 0)
	testing.expect(t, !refused)
	testing.expect_value(t, ds.bases[0][0x0A], u8(9))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1111))
	testing.expect_value(t, ds.bases[0][1], u8(0x01))
	testing.expect_value(t, ds.bases[1][0x0A], u8(2))
	testing.expect_value(t, base_energy(&ds.bases[1]), u16(0x65))
	testing.expect_value(t, ds.ids[0][4], u8(9))
	testing.expect_value(t, ds.ids[1][4], u8(4))
	testing.expect_value(t, ship.x, u16(0x1234))
	testing.expect_value(t, ship.own_side, u8(3))
	testing.expect_value(t, ship.team, u8(7))
	testing.expect_value(t, ship.fire_control, u8(3))
	testing.expect_value(t, ship.plane, u8(2))
	testing.expect_value(t, ship.homing_level, u8(2))
	testing.expect_value(t, ship.torpedoes, u8(5))
	testing.expect_value(t, ds.bases[1][6], u8(0x14))

	// Timed bit keeps the high loadout when the handicap is not 4.
	ds.current_side = 0
	ds.mode_bits = 1
	ds.ids[0][4] = 0
	ds.bases[0][0x0A] = 2
	set_base_energy(&ds.bases[0], 1000)
	refused = spawn_ship(ds, &ship, 0)
	testing.expect(t, !refused)
	testing.expect_value(t, ship.torpedoes, u8(5))
	testing.expect_value(t, ship.energy, u16(0x1D4C))
	testing.expect_value(t, ship.invisibility, u8(0x63))

	ds.mode_bits = 3
	ds.ids[0][4] = 2
	ds.bases[0][0x0A] = 2
	set_base_energy(&ds.bases[0], 1000)
	refused = spawn_ship(ds, &ship, 0)
	testing.expect(t, !refused)
	testing.expect_value(t, ship.torpedoes, u8(5))
	testing.expect_value(t, ship.energy, u16(0x1D4C))
	testing.expect_value(t, ship.invisibility, u8(0x63))

	// Handicap 3, timed bit clear.
	ds.mode_bits = 0
	ds.ids[0][4] = 3
	ds.bases[0][0x0A] = 2
	set_base_energy(&ds.bases[0], 1000)
	refused = spawn_ship(ds, &ship, 0)
	testing.expect(t, !refused)
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.energy, u16(0x0BB8))
	testing.expect_value(t, ship.invisibility, u8(0x32))

	// Handicap 2 and 5 both take the low loadout. 5 is not the beginner case.
	ds.ids[0][4] = 2
	ds.bases[0][0x0A] = 2
	set_base_energy(&ds.bases[0], 1000)
	refused = spawn_ship(ds, &ship, 0)
	testing.expect(t, !refused)
	testing.expect_value(t, ship.torpedoes, u8(0))
	testing.expect_value(t, ship.energy, u16(0x03E8))
	testing.expect_value(t, ship.invisibility, u8(0x14))

	ds.ids[0][4] = 5
	ds.bases[0][0x0A] = 2
	set_base_energy(&ds.bases[0], 1000)
	refused = spawn_ship(ds, &ship, 0)
	testing.expect(t, !refused)
	testing.expect_value(t, ship.torpedoes, u8(0))
	testing.expect_value(t, ship.energy, u16(0x03E8))
	testing.expect_value(t, ship.invisibility, u8(0x14))
	testing.expect_value(t, ds.ids[0][4], u8(5))

	// Headings for indexes 0..3, and the wrap at index 4.
	want := [5]u8{0x00, 0x44, 0x88, 0xCC, 0x10}
	ds.ids[0][4] = 4
	ds.mode_bits = 0
	ds.bases[0][0x0A] = 5
	set_base_energy(&ds.bases[0], 5000)
	for index in 0 ..< 5 {
		refused = spawn_ship(ds, &ship, u8(index))
		testing.expect(t, !refused)
		testing.expect_value(t, ship.heading, want[index])
	}
	testing.expect_value(t, ds.bases[0][0x0A], u8(0))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(4500))
}

@(test)
test_planet_array_for_level :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.objects_per_level = 0x50
	ds.planets[0][0][0] = 0x07
	ds.planets[1][0][0] = 0x0E
	ds.planets[2][1][5] = 0x22
	ds.planets[3][0x4F][10] = 0xFF

	array, count := planet_array_for_level(ds, 0)
	testing.expect_value(t, count, u16(0x50))
	testing.expect_value(t, array[0][0], u8(0x07))
	array[0][1] = 0x11
	testing.expect_value(t, ds.planets[0][0][1], u8(0x11))
	testing.expect_value(t, ds.planets[1][0][1], u8(0))

	array, count = planet_array_for_level(ds, 1)
	testing.expect_value(t, count, u16(0x50))
	testing.expect_value(t, array[0][0], u8(0x0E))
	testing.expect_value(t, array[0][1], u8(0))

	array, _ = planet_array_for_level(ds, 2)
	testing.expect_value(t, array[1][5], u8(0x22))
	testing.expect_value(t, array[0][0], u8(0))

	array, _ = planet_array_for_level(ds, 3)
	testing.expect_value(t, array[0x4F][10], u8(0xFF))
	array, _ = planet_array_for_level(ds, 4)
	testing.expect_value(t, array[0x4F][10], u8(0xFF))
	array, _ = planet_array_for_level(ds, 0xFF)
	testing.expect_value(t, array[0x4F][10], u8(0xFF))
	testing.expect_value(t, ds.planets[2][0x4F][10], u8(0))

	ds.objects_per_level = 0
	_, count = planet_array_for_level(ds, 0)
	testing.expect_value(t, count, u16(0))

	ds.objects_per_level = 0xFF
	_, count = planet_array_for_level(ds, 2)
	testing.expect_value(t, count, u16(0xFF))
}

@(test)
test_decay_impulse :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.seek = 0
	ship.byte_16 = 0x04
	ship.byte_2a = 3
	ship.impulse = 0x17
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x16))

	ship.impulse = 0x07
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x06))

	ship.impulse = 0x16
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x16))

	ship.impulse = 0x27
	ship.byte_2a = 2
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x27))
	ship.byte_2a = 3

	ship.byte_16 = 0
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x27))
	ship.byte_16 = 0x04

	ship.seek = 0x01
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x27))
	ship.seek = 0xE0
	decay_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x26))
}

@(test)
test_set_invisible_bit :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.flags = 0x80
	ship.invisibility = 0
	set_invisible_bit(&ship)
	testing.expect_value(t, ship.flags, u8(0x80))
	ship.invisibility = 1
	set_invisible_bit(&ship)
	testing.expect_value(t, ship.flags, u8(0x90))
	ship.invisibility = 0
	set_invisible_bit(&ship)
	testing.expect_value(t, ship.flags, u8(0x90))
	ship.flags = 0x0F
	ship.invisibility = 0xFF
	set_invisible_bit(&ship)
	testing.expect_value(t, ship.flags, u8(0x1F))
}

@(test)
test_cap_weapons_cooldown :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.weapons_cooldown = 0
	cap_weapons_cooldown(&ship)
	testing.expect_value(t, ship.weapons_cooldown, u8(0))
	ship.weapons_cooldown = 0x0C
	cap_weapons_cooldown(&ship)
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	ship.weapons_cooldown = 0x0D
	cap_weapons_cooldown(&ship)
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	ship.weapons_cooldown = 0xFF
	cap_weapons_cooldown(&ship)
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
}

@(test)
test_short_delta :: proc(t: ^testing.T) {
	testing.expect_value(t, short_delta(0), u16(0))
	testing.expect_value(t, short_delta(0x1FFF), u16(0x1FFF))
	testing.expect_value(t, short_delta(0x2000), u16(0xE000))
	testing.expect_value(t, short_delta(0x3FFF), u16(0xFFFF))
	testing.expect_value(t, short_delta(0x4000), u16(0))
	testing.expect_value(t, short_delta(0x7FFF), u16(0x3FFF))
	testing.expect_value(t, short_delta(0x8000), u16(0xC000))
	testing.expect_value(t, short_delta(0x8001), u16(0xC001))
	testing.expect_value(t, short_delta(0xC000), u16(0))
	testing.expect_value(t, short_delta(0xD000), u16(0x1000))
	testing.expect_value(t, short_delta(0xE000), u16(0x2000))
	testing.expect_value(t, short_delta(0xF000), u16(0xF000))
	testing.expect_value(t, short_delta(0xFFFF), u16(0xFFFF))
}

@(test)
test_abs_word :: proc(t: ^testing.T) {
	testing.expect_value(t, abs_word(0), u16(0))
	testing.expect_value(t, abs_word(1), u16(1))
	testing.expect_value(t, abs_word(0x7FFF), u16(0x7FFF))
	testing.expect_value(t, abs_word(0x8000), u16(0x8000))
	testing.expect_value(t, abs_word(0x8001), u16(0x7FFF))
	testing.expect_value(t, abs_word(0xFFFF), u16(1))
}

@(test)
test_cycle_computer_count :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.mode_bits = 0
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0x04))
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0x0C))
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0))

	ds.mode_bits = 0x08
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0))

	ds.mode_bits = 0xF1
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0xF5))
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0xFD))
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0xF1))
	ds.mode_bits = 0xF9
	cycle_computer_count(ds)
	testing.expect_value(t, ds.mode_bits, u8(0xF1))
}

@(test)
test_toggle_player_count :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.player_count = 1
	toggle_player_count(ds)
	testing.expect_value(t, ds.player_count, u8(2))
	toggle_player_count(ds)
	testing.expect_value(t, ds.player_count, u8(1))
	ds.player_count = 0
	toggle_player_count(ds)
	testing.expect_value(t, ds.player_count, u8(1))
	ds.player_count = 5
	toggle_player_count(ds)
	testing.expect_value(t, ds.player_count, u8(1))
}

@(test)
test_key_is_up :: proc(t: ^testing.T) {
	testing.expect_value(t, key_is_up('-'), true)
	testing.expect_value(t, key_is_up(0xC8), true)
	testing.expect_value(t, key_is_up('+'), false)
	testing.expect_value(t, key_is_up(0xD0), false)
	testing.expect_value(t, key_is_up(0), false)
	testing.expect_value(t, key_is_up('A'), false)
}

@(test)
test_key_is_down :: proc(t: ^testing.T) {
	testing.expect_value(t, key_is_down('+'), true)
	testing.expect_value(t, key_is_down(0xD0), true)
	testing.expect_value(t, key_is_down('-'), false)
	testing.expect_value(t, key_is_down(0xC8), false)
	testing.expect_value(t, key_is_down(0), false)
	testing.expect_value(t, key_is_down('A'), false)
}

@(test)
test_to_upper :: proc(t: ^testing.T) {
	testing.expect_value(t, to_upper('a'), u8('A'))
	testing.expect_value(t, to_upper('z'), u8('Z'))
	testing.expect_value(t, to_upper('m'), u8('M'))
	testing.expect_value(t, to_upper('A'), u8('A'))
	testing.expect_value(t, to_upper('`'), u8('`'))
	testing.expect_value(t, to_upper('{'), u8('{'))
	testing.expect_value(t, to_upper(0), u8(0))
	testing.expect_value(t, to_upper(0xFF), u8(0xFF))
}

@(test)
test_store_desired_heading :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.heading = 0x0A
	store_desired_heading(&ship, 0x01)
	testing.expect_value(t, ship.heading, u8(0x1A))

	ship.heading = 0x0A
	store_desired_heading(&ship, 0x12)
	testing.expect_value(t, ship.heading, u8(0x2A))

	ship.heading = 0xAB
	store_desired_heading(&ship, 0x10)
	testing.expect_value(t, ship.heading, u8(0x0B))

	ship.heading = 0x0F
	store_desired_heading(&ship, 0x0F)
	testing.expect_value(t, ship.heading, u8(0xFF))

	ship.heading = 0xFF
	store_desired_heading(&ship, 0)
	testing.expect_value(t, ship.heading, u8(0x0F))

	ship.heading = 0x34
	store_desired_heading(&ship, 0x01)
	testing.expect_value(t, ship.heading, u8(0x14))
}

@(test)
test_planet_team_flag :: proc(t: ^testing.T) {
	ship: Ship_Record
	planet: [11]u8
	ship.team = 5
	planet[6] = 1
	planet[0x0A] = 0xFF
	testing.expect_value(t, planet_team_flag(&ship, &planet), false)

	planet[6] = 0
	testing.expect_value(t, planet_team_flag(&ship, &planet), true)

	planet[0x0A] = 5
	testing.expect_value(t, planet_team_flag(&ship, &planet), true)

	planet[0x0A] = 6
	testing.expect_value(t, planet_team_flag(&ship, &planet), false)

	planet[0x0A] = 0
	ship.team = 0
	testing.expect_value(t, planet_team_flag(&ship, &planet), true)

	planet[6] = 0xFF
	testing.expect_value(t, planet_team_flag(&ship, &planet), false)
}

@(test)
test_cancel_close_shots :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	a := &ds.ships[0][0]
	b := &ds.ships[0][1]
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0x3B)

	a.energy = 40
	a.shot_x = 100
	a.shot_y = 200
	a.shot_level = 1
	a.shot = 4
	b.shot_x = 100
	b.shot_y = 200
	b.shot_level = 1
	b.shot = 0x7F
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(3))
	testing.expect_value(t, b.shot, u8(3))
	testing.expect_value(t, a.energy, u16(40))

	a.shot = 3
	b.shot = 4
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(3))
	testing.expect_value(t, b.shot, u8(3))

	a.shot = 3
	b.shot = 3
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(3))
	testing.expect_value(t, b.shot, u8(3))

	a.shot = 2
	b.shot = 4
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(2))
	testing.expect_value(t, b.shot, u8(4))

	a.shot = 0x80
	b.shot = 4
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(0x80))
	testing.expect_value(t, b.shot, u8(4))

	a.shot = 0
	b.shot = 0x7F
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(0))
	testing.expect_value(t, b.shot, u8(0x7F))

	// A Y gap of 0x10 at shift 1 is still inside 0x5A.
	a.shot = 4
	b.shot = 5
	b.shot_y = 200 + 0x10
	ax, _ := distance_if_same_plane(m, add16(si, 0x19), add16(di, 0x19), 1)
	testing.expect_value(t, ax <= 0x5A, true)
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(3))
	testing.expect_value(t, b.shot, u8(3))

	// A Y gap of 0x200 does not fit in a byte after the shift.
	a.shot = 4
	b.shot = 5
	b.shot_y = 200 + 0x200
	ax, _ = distance_if_same_plane(m, add16(si, 0x19), add16(di, 0x19), 1)
	testing.expect_value(t, ax, u16(0xFFFF))
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(4))
	testing.expect_value(t, b.shot, u8(5))

	a.shot = 4
	b.shot = 5
	b.shot_y = 200
	b.shot_level = 2
	ax, _ = distance_if_same_plane(m, add16(si, 0x19), add16(di, 0x19), 1)
	testing.expect_value(t, ax, u16(0xFFFE))
	cancel_close_shots(m, si, di)
	testing.expect_value(t, a.shot, u8(4))
	testing.expect_value(t, b.shot, u8(5))
}

@(test)
test_clear_frame_scratch :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	alive := &ds.ships[0][0]
	alive.flags = 0xFF
	alive.byte_16 = 1
	alive.byte_28 = 2
	alive.formation = 0xFFFF
	alive.byte_34 = 4
	alive.energy = 50

	dead := &ds.ships[0][1]
	dead.flags = 0x03
	dead.byte_16 = 9
	dead.byte_28 = 9
	dead.formation = 9
	dead.byte_34 = 9

	last := &ds.ships[3][3]
	last.flags = 0x83
	last.byte_16 = 6
	last.formation = 6
	last.byte_34 = 6

	extra := &ds.extra_records[0]
	extra.flags = 0xFF
	extra.byte_16 = 5
	extra.byte_28 = 5
	extra.formation = 5
	extra.byte_34 = 5

	ds.bases[0][0] = 0xFF
	ds.bases[0][1] = 0x11
	ds.bases[1][0] = 0x07
	ds.bases[2][0] = 0xF8
	ds.bases[3][0] = 0x05

	clear_frame_scratch(ds)

	testing.expect_value(t, alive.flags, u8(0xFC))
	testing.expect_value(t, alive.byte_16, u8(0))
	testing.expect_value(t, alive.byte_28, u8(0))
	testing.expect_value(t, alive.formation, u16(0))
	testing.expect_value(t, alive.byte_34, u8(0))
	testing.expect_value(t, alive.energy, u16(50))

	testing.expect_value(t, dead.flags, u8(0x03))
	testing.expect_value(t, dead.byte_16, u8(0))
	testing.expect_value(t, dead.byte_28, u8(0))
	testing.expect_value(t, dead.formation, u16(0))
	testing.expect_value(t, dead.byte_34, u8(0))

	testing.expect_value(t, last.flags, u8(0x80))
	testing.expect_value(t, last.byte_16, u8(0))
	testing.expect_value(t, last.formation, u16(0))
	testing.expect_value(t, last.byte_34, u8(0))

	testing.expect_value(t, extra.flags, u8(0xFF))
	testing.expect_value(t, extra.byte_16, u8(5))
	testing.expect_value(t, extra.byte_28, u8(5))
	testing.expect_value(t, extra.formation, u16(5))
	testing.expect_value(t, extra.byte_34, u8(5))

	testing.expect_value(t, ds.bases[0][0], u8(0xF8))
	testing.expect_value(t, ds.bases[0][1], u8(0x11))
	testing.expect_value(t, ds.bases[1][0], u8(0))
	testing.expect_value(t, ds.bases[2][0], u8(0xF8))
	testing.expect_value(t, ds.bases[3][0], u8(0))
}

@(test)
test_scroll_message_queue :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.byte_a29c = 0xEE
	ds.setup_cursor = 0x42
	for line in 0 ..< 4 {
		for i in 0 ..< 0x28 {
			ds.message_queue[line][i] = u8(line + 1)
		}
		ds.message_queue[line][0x27] = 0xA0 + u8(line)
	}
	scroll_message_queue(ds)
	for i in 0 ..< 0x27 {
		testing.expect_value(t, ds.message_queue[0][i], u8(2))
		testing.expect_value(t, ds.message_queue[1][i], u8(3))
		testing.expect_value(t, ds.message_queue[2][i], u8(4))
		testing.expect_value(t, ds.message_queue[3][i], u8(0))
	}
	testing.expect_value(t, ds.message_queue[0][0x27], u8(0xA1))
	testing.expect_value(t, ds.message_queue[1][0x27], u8(0xA2))
	testing.expect_value(t, ds.message_queue[2][0x27], u8(0xA3))
	testing.expect_value(t, ds.message_queue[3][0x27], u8(0))
	testing.expect_value(t, ds.byte_a29c, u8(0xEE))
	testing.expect_value(t, ds.setup_cursor, u8(0x42))

	scroll_message_queue(ds)
	testing.expect_value(t, ds.message_queue[0][0], u8(3))
	testing.expect_value(t, ds.message_queue[1][0x27], u8(0xA3))
	testing.expect_value(t, ds.message_queue[2][0], u8(0))
	testing.expect_value(t, ds.message_queue[3][5], u8(0))
}

@(test)
test_end_two_player_sides :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.player_count = 1
	ds.side_end[0] = 1
	ds.side_end[2] = 7
	ds.side_end[3] = 8
	end_two_player_sides(ds)
	testing.expect_value(t, ds.side_end[0], u8(1))
	testing.expect_value(t, ds.side_end[1], u8(0))
	testing.expect_value(t, ds.side_end[2], u8(7))
	testing.expect_value(t, ds.side_end[3], u8(8))

	ds.player_count = 2
	ds.side_end[0] = 0
	end_two_player_sides(ds)
	testing.expect_value(t, ds.side_end[2], u8(7))
	testing.expect_value(t, ds.side_end[3], u8(8))

	ds.side_end[0] = 1
	end_two_player_sides(ds)
	testing.expect_value(t, ds.side_end[0], u8(1))
	testing.expect_value(t, ds.side_end[1], u8(0))
	testing.expect_value(t, ds.side_end[2], u8(3))
	testing.expect_value(t, ds.side_end[3], u8(3))

	ds.side_end[0] = 0
	ds.side_end[1] = 0x80
	ds.side_end[2] = 1
	ds.side_end[3] = 2
	end_two_player_sides(ds)
	testing.expect_value(t, ds.side_end[0], u8(0))
	testing.expect_value(t, ds.side_end[1], u8(0x80))
	testing.expect_value(t, ds.side_end[2], u8(3))
	testing.expect_value(t, ds.side_end[3], u8(3))

	ds.player_count = 0
	ds.side_end[2] = 0
	ds.side_end[3] = 0
	end_two_player_sides(ds)
	testing.expect_value(t, ds.side_end[2], u8(0))
	testing.expect_value(t, ds.side_end[3], u8(0))
}

@(test)
test_add_energy_score :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].energy = 49
	set_base_energy(&ds.bases[0], 4)
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(0))

	ds.ships[0][0].energy = 50
	set_base_energy(&ds.bases[0], 0)
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	ds.ships[0][0].energy = 99
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	ds.ships[0][0].energy = 100
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	ds.ships[0][0].energy = 149
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	ds.ships[0][0].energy = 150
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(2))

	// A dead ship and an extra record do not contribute.
	ds.side_score = {}
	ds.ships[0][0].flags = 0
	ds.ships[0][0].energy = 10000
	ds.extra_records[0].flags = 0x80
	ds.extra_records[0].energy = 10000
	set_base_energy(&ds.bases[0], 5)
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	set_base_energy(&ds.bases[0], 10)
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	set_base_energy(&ds.bases[0], 14)
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(1))

	ds.side_score[0] = 0
	set_base_energy(&ds.bases[0], 15)
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(2))

	// Four living ships on side 1, plus that base. Side 0 stays at its score.
	ds.side_score[0] = 7
	for slot in 0 ..< 4 {
		ds.ships[1][slot].flags = 0x80
		ds.ships[1][slot].energy = 150
	}
	set_base_energy(&ds.bases[1], 15)
	ds.side_score[1] = 0xFFFF
	add_energy_score(ds)
	testing.expect_value(t, ds.side_score[0], u16(9))
	// 4 * 2 + 2 = 10, and 0xFFFF + 10 wraps to 9.
	testing.expect_value(t, ds.side_score[1], u16(9))
	testing.expect_value(t, ds.side_score[2], u16(0))
	testing.expect_value(t, ds.side_score[3], u16(0))
}

@(test)
test_emergency_stop :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.impulse = 0
	ship.warp = 5
	ship.pending_charge = 0
	ship.seek = 0x11
	emergency_stop(&ship)
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.seek, u8(0x11))

	ship.impulse = 1
	ship.warp = 9
	emergency_stop(&ship)
	testing.expect_value(t, ship.pending_charge, u16(0x20))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.warp, u8(0))

	ship.impulse = 0x4A
	ship.pending_charge = 100
	emergency_stop(&ship)
	testing.expect_value(t, ship.pending_charge, u16(100 + 0x140))
	testing.expect_value(t, ship.impulse, u8(0))

	ship.impulse = 0x0B
	ship.pending_charge = 0
	emergency_stop(&ship)
	testing.expect_value(t, ship.pending_charge, u16(0x280))
	testing.expect_value(t, ship.damage, u8(0))

	ship.impulse = 0xBF
	ship.pending_charge = 0
	emergency_stop(&ship)
	testing.expect_value(t, ship.pending_charge, u16(0x280))

	ship.impulse = 1
	ship.pending_charge = 0xFFFF
	emergency_stop(&ship)
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
}

@(test)
test_apply_warp :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.flags = 0
	ship.impulse = 0x03
	ship.warp = 0
	ship.seek = 0xFF
	ship.energy = 0x1111
	apply_warp(&ship)
	testing.expect_value(t, ship.seek, u8(0x7F))
	testing.expect_value(t, ship.impulse, u8(0xB3))
	testing.expect_value(t, ship.warp, u8(10))
	testing.expect_value(t, ship.energy, u16(0x1111))

	ship.seek = 0x1F
	ship.impulse = 0x07
	ship.warp = 0x50
	apply_warp(&ship)
	testing.expect_value(t, ship.seek, u8(0x1F))
	testing.expect_value(t, ship.impulse, u8(0xB7))
	testing.expect_value(t, ship.warp, u8(0x5A))

	ship.warp = 0x5A
	ship.impulse = 0x01
	apply_warp(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB1))
	testing.expect_value(t, ship.warp, u8(0x64))

	ship.flags = 0
	ship.warp = 0x5B
	ship.impulse = 0x02
	apply_warp(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB2))
	testing.expect_value(t, ship.warp, u8(0x64))

	ship.warp = 0xFF
	ship.impulse = 0
	apply_warp(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB0))
	testing.expect_value(t, ship.warp, u8(0x64))

	ship.flags = 0x04
	ship.impulse = 0x01
	ship.warp = 0
	ship.seek = 0x80
	apply_warp(&ship)
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ship.impulse, u8(0xBB))
	testing.expect_value(t, ship.warp, u8(10))
	testing.expect_value(t, ship.flags, u8(0x04))

	ship.flags = 0x40
	ship.impulse = 0x0F
	ship.warp = 9
	apply_warp(&ship)
	testing.expect_value(t, ship.impulse, u8(0xBB))
	testing.expect_value(t, ship.warp, u8(19))

	ship.flags = 0x01
	ship.impulse = 0x05
	ship.warp = 1
	apply_warp(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB5))
	testing.expect_value(t, ship.warp, u8(11))
}

@(test)
test_add_score_div100 :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	add_score_div100(ds, 0, 49)
	testing.expect_value(t, ds.side_score[0], u16(0))
	add_score_div100(ds, 0, 50)
	testing.expect_value(t, ds.side_score[0], u16(1))
	add_score_div100(ds, 1, 99)
	testing.expect_value(t, ds.side_score[1], u16(1))
	add_score_div100(ds, 1, 100)
	testing.expect_value(t, ds.side_score[1], u16(2))
	add_score_div100(ds, 2, 149)
	testing.expect_value(t, ds.side_score[2], u16(1))
	add_score_div100(ds, 2, 150)
	testing.expect_value(t, ds.side_score[2], u16(3))
	add_score_div100(ds, 3, 0)
	testing.expect_value(t, ds.side_score[3], u16(0))

	ds.side_score[0] = 10
	add_score_div100(ds, 0, 150)
	testing.expect_value(t, ds.side_score[0], u16(12))

	ds.side_score[3] = 0xFFFF
	add_score_div100(ds, 3, 50)
	testing.expect_value(t, ds.side_score[3], u16(0))

	before := ds.side_score
	add_score_div100(ds, 4, 150)
	add_score_div100(ds, 0xFF, 500)
	testing.expect_value(t, ds.side_score, before)
}

@(test)
test_ship_ptr_from_al :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	raw := transmute(^[DS_SIZE]u8)ds

	ds.current_side = 0
	ds.ships[0][0].flags = 0x80
	ship, alive := ship_ptr_from_al(ds, 0)
	testing.expect_value(t, ship, &ds.ships[0][0])
	testing.expect_value(t, alive, true)

	ds.ships[0][3].flags = 0
	ship, alive = ship_ptr_from_al(ds, 7)
	testing.expect_value(t, ship, &ds.ships[0][3])
	testing.expect_value(t, alive, false)

	ds.current_side = 1
	ds.ships[1][2].flags = 0x8F
	ship, alive = ship_ptr_from_al(ds, 2)
	testing.expect_value(t, ship, &ds.ships[1][2])
	testing.expect_value(t, alive, true)

	ds.current_side = 3
	ds.ships[3][1].flags = 0x01
	ship, alive = ship_ptr_from_al(ds, 0xFD)
	testing.expect_value(t, ship, &ds.ships[3][1])
	testing.expect_value(t, alive, false)

	// Side 0x40 shifts to 0. The low 6 bits fall off.
	ds.current_side = 0x40
	ds.ships[0][1].flags = 0x80
	ship, alive = ship_ptr_from_al(ds, 1)
	testing.expect_value(t, ship, &ds.ships[0][1])
	testing.expect_value(t, alive, true)

	// Side 4 is index 16, the first base byte. The ship pointer is nil.
	ds.current_side = 4
	ds.bases[0][0] = 0x80
	ship, alive = ship_ptr_from_al(ds, 0)
	testing.expect_value(t, ship, nil)
	testing.expect_value(t, alive, true)
	ds.bases[0][0] = 0x7F
	ship, alive = ship_ptr_from_al(ds, 0)
	testing.expect_value(t, ship, nil)
	testing.expect_value(t, alive, false)

	// Side 5 is index 20, not ships[1].
	ds.current_side = 5
	ds.ships[1][0].flags = 0
	raw[0x9100] = 0x80
	ship, alive = ship_ptr_from_al(ds, 0)
	testing.expect_value(t, ship, nil)
	testing.expect_value(t, alive, true)

	// Index 255 stays inside the segment.
	ds.current_side = 0xFF
	raw[0xC729] = 0x80
	ship, alive = ship_ptr_from_al(ds, 3)
	testing.expect_value(t, ship, nil)
	testing.expect_value(t, alive, true)
	raw[0xC729] = 0
	_, alive = ship_ptr_from_al(ds, 3)
	testing.expect_value(t, alive, false)
}

@(test)
test_ship_flag_ptr :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ds.current_side = 0
	testing.expect_value(t, ship_flag_ptr(ds), &ds.side_flags[0])
	ds.current_side = 3
	testing.expect_value(t, ship_flag_ptr(ds), &ds.side_flags[3])
	ds.current_side = 4
	testing.expect_value(t, ship_flag_ptr(ds), &ds.side_flags[0])
	ds.current_side = 5
	p := ship_flag_ptr(ds)
	testing.expect_value(t, p, &ds.side_flags[1])
	p^ = 0x10
	testing.expect_value(t, ds.side_flags[1], u8(0x10))
	testing.expect_value(t, ds.side_flags[0], u8(0))
	testing.expect_value(t, ds.side_flags[2], u8(0))
	testing.expect_value(t, ds.side_flags[3], u8(0))
}

@(test)
test_store_if_local_ship :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	raw := transmute(^[DS_SIZE]u8)ds

	ds.current_side = 0
	ds.local_side = 0
	ds.side_score[1] = 0x1111
	store_if_local_ship(ds, u16(offset_of(DS_Segment, side_score)) + 2, 0x1234)
	testing.expect_value(t, ds.side_score[1], u16(0x1234))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Side 4 matches side 0. Side 5 matches side 1.
	ds.current_side = 4
	ds.local_side = 0
	store_if_local_ship(ds, 0xFFFF, 0xABCD)
	testing.expect_value(t, raw[0xFFFF], u8(0xCD))
	testing.expect_value(t, raw[0], u8(0xAB))

	ds.current_side = 5
	ds.local_side = 1
	ds.side_score[2] = 0
	store_if_local_ship(ds, u16(offset_of(DS_Segment, side_score)) + 4, 0x55AA)
	testing.expect_value(t, ds.side_score[2], u16(0x55AA))

	// A mismatch leaves the word alone, including a side pair that differs in the low 2 bits.
	ds.current_side = 1
	ds.local_side = 0
	store_if_local_ship(ds, u16(offset_of(DS_Segment, side_score)) + 4, 0x0001)
	testing.expect_value(t, ds.side_score[2], u16(0x55AA))

	ds.current_side = 0
	ds.local_side = 2
	store_if_local_ship(ds, 0xFFFF, 0x0102)
	testing.expect_value(t, raw[0xFFFF], u8(0xCD))
	testing.expect_value(t, raw[0], u8(0xAB))
}

@(test)
test_edit_message_line :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	line := u16(offset_of(DS_Segment, message_line))

	// Below space and above 0x7E set carry and leave the buffer.
	ds.message_line[0][0] = 0xFF
	ds.message_line[0][1] = 0
	ds.message_char = 0x1F
	di, carry := edit_message_line(ds, line)
	testing.expect_value(t, carry, true)
	testing.expect_value(t, di, line)
	testing.expect_value(t, ds.message_line[0][0], u8(0xFF))
	ds.message_char = 0x7F
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, true)
	testing.expect_value(t, di, line)

	// Space and 0x7E are stored. The length grows and a 0 follows the text.
	ds.message_char = 0x20
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, line)
	testing.expect_value(t, ds.message_line[0][1], u8(1))
	testing.expect_value(t, ds.message_line[0][2], u8(0x20))
	testing.expect_value(t, ds.message_line[0][3], u8(0))
	ds.message_char = 0x7E
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, di, line)
	testing.expect_value(t, ds.message_line[0][1], u8(2))
	testing.expect_value(t, ds.message_line[0][3], u8(0x7E))
	testing.expect_value(t, ds.message_line[0][4], u8(0))

	// Backspace clears the byte after the last character and returns DI+1.
	ds.message_line[0][4] = 0x99
	ds.message_char = 0x08
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, add16(line, 1))
	testing.expect_value(t, ds.message_line[0][1], u8(1))
	testing.expect_value(t, ds.message_line[0][2], u8(0x20))
	testing.expect_value(t, ds.message_line[0][3], u8(0x7E))
	testing.expect_value(t, ds.message_line[0][4], u8(0))

	// The next key enters with the original DI. Length 1 clears the leftover.
	ds.message_char = 0x08
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, add16(line, 1))
	testing.expect_value(t, ds.message_line[0][1], u8(0))
	testing.expect_value(t, ds.message_line[0][2], u8(0x20))
	testing.expect_value(t, ds.message_line[0][3], u8(0))

	// Empty backspace only advances DI.
	ds.message_char = 0x08
	ds.message_line[1][1] = 0
	di, carry = edit_message_line(ds, add16(line, 0x28))
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, add16(line, 0x29))
	testing.expect_value(t, ds.message_line[1][1], u8(0))

	// CR on an empty line clears the buffer and does not arm the countdown.
	ds.countdown_00e0 = 0
	ds.message_line[0][0] = 0xFF
	ds.message_line[0][1] = 0
	ds.message_line[1][0] = 0xAB
	ds.message_char = 0x0D
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, add16(line, 0x28))
	testing.expect_value(t, ds.message_line[0][0], u8(0))
	testing.expect_value(t, ds.message_line[1][0], u8(0xAB))
	testing.expect_value(t, ds.message_queue[0][0], u8(0))
	testing.expect_value(t, ds.countdown_00e0, u8(0))

	// The same side, and no colon, clears the line without enqueueing.
	ds.current_side = 0
	ds.local_side = 0
	ds.message_line[0][0] = 1
	ds.message_line[0][1] = 2
	ds.message_line[0][2] = 'H'
	ds.message_line[0][3] = 'I'
	ds.message_char = 0x0D
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, ds.message_queue[0][0], u8(0))
	testing.expect_value(t, ds.message_line[0][2], u8(0))
	testing.expect_value(t, ds.countdown_00e0, u8(0))

	// A different side enqueues the text and arms a zero countdown.
	ds.current_side = 1
	ds.local_side = 0
	ds.message_line[0][1] = 2
	ds.message_line[0][2] = 'H'
	ds.message_line[0][3] = 'i'
	ds.message_line[0][4] = 0x99
	ds.message_char = 0x0D
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, add16(line, 0x28))
	testing.expect_value(t, ds.message_queue[0][0], u8(1))
	testing.expect_value(t, ds.message_queue[0][1], u8('H'))
	testing.expect_value(t, ds.message_queue[0][2], u8('i'))
	testing.expect_value(t, ds.message_queue[0][3], u8(0))
	testing.expect_value(t, ds.message_queue[0][4], u8(0))
	testing.expect_value(t, ds.countdown_00e0, u8(0x14))
	testing.expect_value(t, ds.message_line[0][0], u8(0))
	testing.expect_value(t, ds.message_line[1][0], u8(0xAB))

	// A later line fills the next empty slot. A live countdown stays.
	ds.countdown_00e0 = 5
	ds.message_line[0][1] = 1
	ds.message_line[0][2] = 'Z'
	ds.message_char = 0x0D
	_, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, ds.message_queue[1][0], u8(1))
	testing.expect_value(t, ds.message_queue[1][1], u8('Z'))
	testing.expect_value(t, ds.message_queue[1][2], u8(0))
	testing.expect_value(t, ds.message_queue[0][1], u8('H'))
	testing.expect_value(t, ds.countdown_00e0, u8(5))

	// "A:" names local side 0 and is stripped. Length 2 is refused.
	ds.local_side = 0
	ds.current_side = 0
	ds.message_line[0][1] = 2
	ds.message_line[0][2] = 'A'
	ds.message_line[0][3] = ':'
	ds.message_char = 0x0D
	_, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, ds.message_queue[2][0], u8(0))
	testing.expect_value(t, ds.countdown_00e0, u8(5))

	ds.message_line[0][1] = 3
	ds.message_line[0][2] = 'A'
	ds.message_line[0][3] = ':'
	ds.message_line[0][4] = 'Q'
	_, carry = edit_message_line(ds, line)
	testing.expect_value(t, ds.message_queue[2][0], u8(1))
	testing.expect_value(t, ds.message_queue[2][1], u8('Q'))
	testing.expect_value(t, ds.message_queue[2][2], u8(0))

	// A prefix for another side is cleared and not queued.
	ds.message_line[0][1] = 3
	ds.message_line[0][2] = 'B'
	ds.message_line[0][3] = ':'
	ds.message_line[0][4] = 'Q'
	_, carry = edit_message_line(ds, line)
	testing.expect_value(t, ds.message_queue[3][0], u8(0))
	testing.expect_value(t, ds.message_line[0][2], u8(0))

	// player_count above 2 appends the side letter. 2 does not.
	ds.player_count = 3
	ds.current_side = 2
	ds.local_side = 0
	ds.message_line[0][1] = 1
	ds.message_line[0][2] = 'M'
	ds.message_queue[3][0] = 0
	ds.message_char = 0x0D
	_, _ = edit_message_line(ds, line)
	testing.expect_value(t, ds.message_queue[3][0], u8(1))
	testing.expect_value(t, ds.message_queue[3][1], u8('M'))
	testing.expect_value(t, ds.message_queue[3][2], u8(','))
	testing.expect_value(t, ds.message_queue[3][3], u8('C'))
	testing.expect_value(t, ds.message_queue[3][4], u8(0))

	// A full queue scrolls, and the new line lands on the cleared row.
	ds.player_count = 2
	ds.current_side = 1
	for row in 0 ..< 4 {
		ds.message_queue[row][0] = 1
		ds.message_queue[row][1] = u8(row + 1)
	}
	ds.message_line[0][1] = 1
	ds.message_line[0][2] = 'N'
	ds.message_char = 0x0D
	_, _ = edit_message_line(ds, line)
	testing.expect_value(t, ds.message_queue[0][1], u8(2))
	testing.expect_value(t, ds.message_queue[1][1], u8(3))
	testing.expect_value(t, ds.message_queue[2][1], u8(4))
	testing.expect_value(t, ds.message_queue[3][0], u8(1))
	testing.expect_value(t, ds.message_queue[3][1], u8('N'))
	testing.expect_value(t, ds.message_queue[3][2], u8(0))

	// The 0x16th character commits. Twenty-one 'A's and a 'B'.
	ds.player_count = 1
	ds.current_side = 3
	ds.local_side = 0
	for row in 0 ..< 4 {
		ds.message_queue[row][0] = 0
	}
	ds.message_line[0][1] = 0x15
	for i in 0 ..< 0x15 {
		ds.message_line[0][2 + i] = 'A'
	}
	ds.message_char = 'B'
	di, carry = edit_message_line(ds, line)
	testing.expect_value(t, carry, false)
	testing.expect_value(t, di, add16(line, 0x28))
	testing.expect_value(t, ds.message_queue[0][0], u8(1))
	testing.expect_value(t, ds.message_queue[0][1], u8('A'))
	testing.expect_value(t, ds.message_queue[0][0x15], u8('A'))
	testing.expect_value(t, ds.message_queue[0][0x16], u8('B'))
	testing.expect_value(t, ds.message_queue[0][0x17], u8(0))
	testing.expect_value(t, ds.message_line[0][1], u8(0))
}

@(test)
test_mark_planet_contact :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ship := Ship_Record{}
	planet: [11]u8

	table := [16]u8{0x00, 0x04, 0x01, 0x08, 0x80, 0x02, 0x40, 0x20, 0, 0, 0, 0, 0, 0, 0, 0}
	for i in 0 ..< 16 {
		testing.expect_value(t, m.cs[0x330B + i], table[i])
	}

	ship.byte_28 = 0x01
	ship.energy = 40
	planet[0] = 0x16
	ds.team_tag = 0x01
	mark_planet_contact(m, &ship, &planet, 0x0FA1)
	testing.expect_value(t, ship.byte_28, u8(0x01))
	testing.expect_value(t, ship.energy, u16(40))
	testing.expect_value(t, planet[0], u8(0x16))

	// No overlapping bits sets 0x10 and does not read the table.
	mark_planet_contact(m, &ship, &planet, 0x0FA0)
	testing.expect_value(t, ship.byte_28, u8(0x11))

	// Overlap, but AX above 0x0BB8, leaves the byte alone.
	ds.team_tag = 0x06
	mark_planet_contact(m, &ship, &planet, 0x0BB9)
	testing.expect_value(t, ship.byte_28, u8(0x11))

	// 0x0BB8 indexes nibble 6, whose table byte is 0x40.
	mark_planet_contact(m, &ship, &planet, 0x0BB8)
	testing.expect_value(t, ship.byte_28, u8(0x51))

	planet[0] = 0x04
	ship.byte_28 = 0
	mark_planet_contact(m, &ship, &planet, 0)
	testing.expect_value(t, ship.byte_28, u8(0x80))

	// Nibble 0 and nibbles 8..15 contribute nothing. The tag must overlap
	// or the procedure takes the bit 0x10 path instead of the table.
	ds.team_tag = 0x18
	planet[0] = 0x18
	ship.byte_28 = 0x02
	mark_planet_contact(m, &ship, &planet, 0)
	testing.expect_value(t, ship.byte_28, u8(0x02))
	planet[0] = 0x0F
	ds.team_tag = 0x01
	mark_planet_contact(m, &ship, &planet, 0x0FA0)
	testing.expect_value(t, ship.byte_28, u8(0x02))

	// A type of 0 shares no bits with any tag, so the near path is not taken.
	planet[0] = 0
	ds.team_tag = 0xFF
	ship.byte_28 = 0
	mark_planet_contact(m, &ship, &planet, 0)
	testing.expect_value(t, ship.byte_28, u8(0x10))
}

@(test)
test_cancel_shots_between_sides :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	arm_shot :: proc(ship: ^Ship_Record, shot: u8, y: u16) {
		ship.shot = shot
		ship.shot_x = 100
		ship.shot_y = y
		ship.shot_level = 1
	}
	clear_shots :: proc(ds: ^DS_Segment) {
		for side in 0 ..< 4 {
			for index in 0 ..< 4 {
				ds.ships[side][index].shot = 0
			}
		}
		for index in 0 ..< 8 {
			ds.extra_records[index].shot = 0
		}
	}

	// Two ships of one side are never paired.
	clear_shots(ds)
	arm_shot(&ds.ships[0][0], 5, 200)
	arm_shot(&ds.ships[0][1], 6, 200)
	cancel_shots_between_sides(m)
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))
	testing.expect_value(t, ds.ships[0][1].shot, u8(6))

	// Side 0 against side 3, and a shot below 4 on the same spot, stay distinct.
	clear_shots(ds)
	arm_shot(&ds.ships[0][0], 4, 200)
	arm_shot(&ds.ships[0][1], 2, 200)
	arm_shot(&ds.ships[3][3], 6, 200)
	cancel_shots_between_sides(m)
	testing.expect_value(t, ds.ships[0][0].shot, u8(3))
	testing.expect_value(t, ds.ships[0][1].shot, u8(2))
	testing.expect_value(t, ds.ships[3][3].shot, u8(3))

	// The last group is side 2 against side 3.
	clear_shots(ds)
	arm_shot(&ds.ships[2][1], 4, 200)
	arm_shot(&ds.ships[3][0], 0x7F, 200)
	cancel_shots_between_sides(m)
	testing.expect_value(t, ds.ships[2][1].shot, u8(3))
	testing.expect_value(t, ds.ships[3][0].shot, u8(3))

	// A Y gap of 0x200 is too far, so those shots stay.
	clear_shots(ds)
	arm_shot(&ds.ships[1][0], 4, 200)
	arm_shot(&ds.ships[2][0], 5, 200 + 0x200)
	cancel_shots_between_sides(m)
	testing.expect_value(t, ds.ships[1][0].shot, u8(4))
	testing.expect_value(t, ds.ships[2][0].shot, u8(5))

	// Extra records are outside the walk.
	clear_shots(ds)
	arm_shot(&ds.extra_records[0], 5, 200)
	arm_shot(&ds.ships[0][0], 5, 200)
	cancel_shots_between_sides(m)
	testing.expect_value(t, ds.extra_records[0].shot, u8(5))
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))
}

@(test)
test_hit_base :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	base := &ds.bases[0]
	ship := Ship_Record{}

	base[0] = 0x01
	base[0x0B] = 0
	set_base_energy(base, 0x1000)
	ship.shot = 4
	ship.own_side = 1
	ds.local_side = 0
	ds.sound_list = 0x1111
	hit_base(ds, base, &ship, 0xA1)
	testing.expect_value(t, base[0], u8(0x01))
	testing.expect_value(t, ship.shot, u8(4))
	testing.expect_value(t, base_energy(base), u16(0x1000))
	testing.expect_value(t, ds.sound_list, u16(0x1111))
	testing.expect_value(t, ds.side_score[1], u16(0))

	// 0xA0 hits. A shot below 4 only sets the flag bit.
	ship.shot = 3
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base[0], u8(0x81))
	testing.expect_value(t, ship.shot, u8(3))
	testing.expect_value(t, base_energy(base), u16(0x1000))
	testing.expect_value(t, ds.sound_list, u16(0x1111))

	// Shot 4 scores 50, becomes 3, and the local base arms the sound list.
	ship.shot = 4
	hit_base(ds, base, &ship, 0)
	testing.expect_value(t, ship.shot, u8(3))
	testing.expect_value(t, ds.side_score[1], u16(50))
	testing.expect_value(t, ds.sound_list, u16(0x00EE))
	testing.expect_value(t, base_energy(base), u16(0x1000 - 0x1F4))
	testing.expect_value(t, base[0x0B], u8(0))

	// A different base side leaves the sound pointer alone.
	ds.sound_list = 0x1111
	base[0x0B] = 1
	ship.shot = 0x7F
	ship.own_side = 4
	set_base_energy(base, 0x4E20)
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, ds.sound_list, u16(0x1111))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(50))
	testing.expect_value(t, ship.shot, u8(3))
	testing.expect_value(t, base_energy(base), u16(0x4E20 - 0x1F4))

	// The sign bit floors the energy. 0x8000 - 0x1F4 stays positive.
	set_base_energy(base, 0x8000)
	ship.shot = 4
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base_energy(base), u16(0x7E0C))

	set_base_energy(base, 0x81F3)
	ship.shot = 4
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base_energy(base), u16(0x7FFF))

	set_base_energy(base, 0x81F4)
	ship.shot = 4
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base_energy(base), u16(0))

	set_base_energy(base, 0x1F4)
	ship.shot = 4
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base_energy(base), u16(0))

	set_base_energy(base, 0x1F3)
	ship.shot = 4
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base_energy(base), u16(0))

	set_base_energy(base, 0)
	ship.shot = 4
	hit_base(ds, base, &ship, 0xA0)
	testing.expect_value(t, base_energy(base), u16(0))
}

@(test)
test_discount_seek_distance :: proc(t: ^testing.T) {
	ship := Ship_Record{}

	// Above the first threshold, and the high bit, leave AX alone.
	ship.energy = 0x61A9
	testing.expect_value(t, discount_seek_distance(&ship, 0x1000), u16(0x1000))
	ship.energy = 0xFFFF
	testing.expect_value(t, discount_seek_distance(&ship, 0x12C), u16(0x12C))
	ship.energy = 0x8000
	testing.expect_value(t, discount_seek_distance(&ship, 0), u16(0))

	// Equal to a threshold is not above it. 0x61A8 clears one step, then
	// it is above 0x4E20.
	ship.energy = 0x61A8
	testing.expect_value(t, discount_seek_distance(&ship, 0x12C), u16(0))
	testing.expect_value(t, discount_seek_distance(&ship, 0x12B), u16(0x12B))
	testing.expect_value(t, discount_seek_distance(&ship, 0x258), u16(0x12C))

	// 0x4E21 stops after one step. 0x4E20 takes two.
	ship.energy = 0x4E21
	testing.expect_value(t, discount_seek_distance(&ship, 0x1000), u16(0x1000 - 0x12C))
	ship.energy = 0x4E20
	testing.expect_value(t, discount_seek_distance(&ship, 0x1000), u16(0x1000 - 2 * 0x12C))

	// 0x0FA1 stops before the last step. 0x0FA0 and 0 take all six.
	ship.energy = 0x0FA1
	testing.expect_value(t, discount_seek_distance(&ship, 0x1000), u16(0x1000 - 5 * 0x12C))
	ship.energy = 0x0FA0
	testing.expect_value(t, discount_seek_distance(&ship, 0x1000), u16(0x1000 - 6 * 0x12C))
	ship.energy = 0
	testing.expect_value(t, discount_seek_distance(&ship, 6 * 0x12C), u16(0))
	testing.expect_value(t, discount_seek_distance(&ship, 2 * 0x12C), u16(0))
	testing.expect_value(t, discount_seek_distance(&ship, 0x12C + 1), u16(1))
	testing.expect_value(t, ship.energy, u16(0))
}

@(test)
test_tick_message_countdown :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.countdown_00e0 = 0
	ds.message_queue[0][0] = 0x41
	tick_message_countdown(ds)
	testing.expect_value(t, ds.countdown_00e0, u8(0))
	testing.expect_value(t, ds.message_queue[0][0], u8(0x41))

	ds.countdown_00e0 = 5
	tick_message_countdown(ds)
	testing.expect_value(t, ds.countdown_00e0, u8(4))
	testing.expect_value(t, ds.message_queue[0][0], u8(0x41))

	// Hitting zero with an empty next line leaves the countdown at 0.
	ds.countdown_00e0 = 1
	ds.message_queue[0][0] = 0x41
	ds.message_queue[1][0] = 0
	tick_message_countdown(ds)
	testing.expect_value(t, ds.countdown_00e0, u8(0))
	testing.expect_value(t, ds.message_queue[0][0], u8(0))

	// A nonempty line after the scroll reloads 0x14.
	ds.countdown_00e0 = 1
	ds.message_queue[0][0] = 0x42
	ds.message_queue[1][0] = 0x43
	ds.message_queue[1][1] = 0x44
	tick_message_countdown(ds)
	testing.expect_value(t, ds.countdown_00e0, u8(0x14))
	testing.expect_value(t, ds.message_queue[0][0], u8(0x43))
	testing.expect_value(t, ds.message_queue[0][1], u8(0x44))
	testing.expect_value(t, ds.message_queue[1][0], u8(0))
}

@(test)
test_set_base_view :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.current_side = 0
	ds.side_flags[0] = 0x03
	set_base_view(ds)
	testing.expect_value(t, ds.side_flags[0], u8(0x13))
	testing.expect_value(t, ds.side_flags[1], u8(0))

	set_base_view(ds)
	testing.expect_value(t, ds.side_flags[0], u8(0x13))

	ds.current_side = 3
	ds.side_flags[3] = 0xE8
	set_base_view(ds)
	testing.expect_value(t, ds.side_flags[3], u8(0xF8))

	// Side 5 selects side_flags[1].
	ds.current_side = 5
	ds.side_flags[1] = 0x50
	set_base_view(ds)
	testing.expect_value(t, ds.side_flags[1], u8(0x50 | 0x10))
	testing.expect_value(t, ds.side_flags[0], u8(0x13))
	testing.expect_value(t, ds.side_flags[2], u8(0))
}

@(test)
test_beep :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)

	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0006
	ds.sound_mid = 0x1111
	beep(ds)
	testing.expect_value(t, ds.sound_beep, u16(1))
	testing.expect_value(t, ds.sound_mid, u16(0x1111))

	// Side 4 matches side 0.
	ds.current_side = 4
	ds.sound_beep = 0
	beep(ds)
	testing.expect_value(t, ds.sound_beep, u16(1))

	ds.current_side = 1
	ds.local_side = 0
	ds.sound_beep = 0x0004
	beep(ds)
	testing.expect_value(t, ds.sound_beep, u16(0x0004))

	ds.current_side = 2
	ds.local_side = 2
	beep(ds)
	testing.expect_value(t, ds.sound_beep, u16(1))
}

@(test)
test_transfer_base_stock :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record
	base := &ds.bases[0]

	ship.flags = 0x80
	ship.own_side = 0x11
	base[0] = 0x7F
	base[0x0A] = 0xBC
	base[0x0D] = 4
	ds.bases[1][8] = 0x11
	ds.bases[1][9] = 0x22

	// A frame whose low 3 bits are set only ORs bit 2. The high byte is ignored.
	ds.frame_count = 1
	ds.byte_a29c = 0x01
	ship.energy = 0x2710
	ship.torpedoes = 0
	ship.mines = 0
	base[6] = 3
	base[7] = 5
	set_base_energy(base, 0x65)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, ds.byte_a29c, u8(0x05))
	testing.expect_value(t, ship.energy, u16(0x2710))
	testing.expect_value(t, ship.torpedoes, u8(0))
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, base_energy(base), u16(0x65))
	testing.expect_value(t, base[6], u8(3))
	testing.expect_value(t, base[7], u8(5))

	ds.frame_count = 7
	ds.byte_a29c = 0x01
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, ds.byte_a29c, u8(0x05))
	testing.expect_value(t, ship.energy, u16(0x2710))

	ds.frame_count = 0xFF01
	ds.byte_a29c = 0x01
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, ds.byte_a29c, u8(0x05))
	testing.expect_value(t, base_energy(base), u16(0x65))
	testing.expect_value(t, base[6], u8(3))
	testing.expect_value(t, base[7], u8(5))

	// Frame 0 moves 0x32 of base energy into 0x1F4 of ship energy.
	// Ten torpedoes and five mines stay put, so bits 1 and 2 are set.
	ds.frame_count = 0xFF00
	ds.byte_a29c = 0xFF
	ship.energy = 0x2710
	ship.torpedoes = 0x0A
	ship.mines = 5
	base[6] = 3
	base[7] = 5
	set_base_energy(base, 0x65)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x33))
	testing.expect_value(t, ship.energy, u16(0x2904))
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, base[7], u8(5))
	testing.expect_value(t, base[6], u8(3))
	testing.expect_value(t, ds.byte_a29c, u8(6))

	// Base energy of 0x64 does not feed the ship. 0x2710 is below the return path.
	ds.frame_count = 0
	ds.byte_a29c = 0xFF
	ship.energy = 0x2710
	set_base_energy(base, 0x64)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x64))
	testing.expect_value(t, ship.energy, u16(0x2710))
	testing.expect_value(t, base[7], u8(5))
	testing.expect_value(t, ds.byte_a29c, u8(7))

	// 0x2711 misses the first move and is still below 0x3A98.
	ds.byte_a29c = 0
	ship.energy = 0x2711
	set_base_energy(base, 0x1000)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x1000))
	testing.expect_value(t, ship.energy, u16(0x2711))
	testing.expect_value(t, ds.byte_a29c, u8(7))

	// Ship at 0x3A98 returns 0x3E8. Base 0x19 accepts it and gains 0x64.
	// A torpedo stock of 0x64 is not incremented. Ten torpedoes do not move.
	ds.byte_a29c = 0xFF
	ship.energy = 0x3A98
	ship.torpedoes = 0x0A
	ship.mines = 5
	base[7] = 0x64
	base[6] = 0
	set_base_energy(base, 0x19)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x7D))
	testing.expect_value(t, ship.energy, u16(0x36B0))
	testing.expect_value(t, base[7], u8(0x64))
	testing.expect_value(t, ds.byte_a29c, u8(7))

	// Base 0x18, base 0x4E20, and ship 0x3A97 each refuse the return.
	ship.energy = 0x3A98
	set_base_energy(base, 0x18)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x18))
	testing.expect_value(t, ship.energy, u16(0x3A98))
	testing.expect_value(t, base[7], u8(0x64))
	testing.expect_value(t, ds.byte_a29c, u8(7))

	set_base_energy(base, 0x4E20)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x4E20))
	testing.expect_value(t, ship.energy, u16(0x3A98))

	ship.energy = 0x3A97
	set_base_energy(base, 0x19)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x19))
	testing.expect_value(t, ship.energy, u16(0x3A97))
	testing.expect_value(t, base[7], u8(0x64))

	// Base 0x4E1F accepts the return and becomes 0x4E83.
	ship.energy = 0x3A98
	set_base_energy(base, 0x4E1F)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x4E83))
	testing.expect_value(t, ship.energy, u16(0x36B0))
	testing.expect_value(t, base[7], u8(0x64))

	// The return increments a stock of 0x63 to 0x64. Ten torpedoes leave it there.
	ds.byte_a29c = 0
	ship.energy = 0x3A98
	ship.torpedoes = 0x0A
	ship.mines = 5
	base[7] = 0x63
	base[6] = 1
	set_base_energy(base, 0x19)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x7D))
	testing.expect_value(t, ship.energy, u16(0x36B0))
	testing.expect_value(t, base[7], u8(0x64))
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, base[6], u8(1))
	testing.expect_value(t, ds.byte_a29c, u8(7))

	// A stock of 0x64 is not incremented, then a ship under 10 takes one.
	ship.energy = 0x3A98
	ship.torpedoes = 9
	base[7] = 0x64
	set_base_energy(base, 0x19)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x7D))
	testing.expect_value(t, ship.energy, u16(0x36B0))
	testing.expect_value(t, base[7], u8(0x63))
	testing.expect_value(t, ship.torpedoes, u8(10))
	testing.expect_value(t, ds.byte_a29c, u8(5))

	// The increment of an empty stock is the torpedo the ship then takes.
	// Four mines take the one mine on the base. Only bit 0 remains.
	ds.byte_a29c = 0xFF
	ship.energy = 0x3A98
	ship.torpedoes = 9
	ship.mines = 4
	base[7] = 0
	base[6] = 1
	set_base_energy(base, 0x19)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x7D))
	testing.expect_value(t, ship.energy, u16(0x36B0))
	testing.expect_value(t, ship.torpedoes, u8(10))
	testing.expect_value(t, base[7], u8(0))
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, base[6], u8(0))
	testing.expect_value(t, ds.byte_a29c, u8(1))

	// Nine torpedoes take one. Five mines, or an empty mine stock, set bit 2.
	ds.byte_a29c = 0xFF
	ship.energy = 0x2710
	ship.torpedoes = 9
	ship.mines = 4
	base[7] = 1
	base[6] = 1
	set_base_energy(base, 0x65)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x33))
	testing.expect_value(t, ship.energy, u16(0x2904))
	testing.expect_value(t, ship.torpedoes, u8(10))
	testing.expect_value(t, base[7], u8(0))
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, base[6], u8(0))
	testing.expect_value(t, ds.byte_a29c, u8(0))

	ship.energy = 0x2710
	ship.torpedoes = 9
	ship.mines = 4
	base[7] = 0
	base[6] = 0
	set_base_energy(base, 0x65)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, ship.torpedoes, u8(9))
	testing.expect_value(t, ship.mines, u8(4))
	testing.expect_value(t, base[7], u8(0))
	testing.expect_value(t, base[6], u8(0))
	testing.expect_value(t, ds.byte_a29c, u8(6))

	ship.mines = 5
	base[6] = 3
	base[7] = 2
	ship.torpedoes = 9
	ship.energy = 0x2710
	set_base_energy(base, 0x65)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, base[6], u8(3))
	testing.expect_value(t, ship.torpedoes, u8(10))
	testing.expect_value(t, base[7], u8(1))
	testing.expect_value(t, ds.byte_a29c, u8(4))

	// Frame bit 3 recharges and moves a torpedo, and leaves the mines alone.
	ds.frame_count = 8
	ds.byte_a29c = 0xFF
	ship.energy = 0x2710
	ship.torpedoes = 9
	ship.mines = 4
	base[7] = 1
	base[6] = 3
	set_base_energy(base, 0x65)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x33))
	testing.expect_value(t, ship.energy, u16(0x2904))
	testing.expect_value(t, ship.torpedoes, u8(10))
	testing.expect_value(t, base[7], u8(0))
	testing.expect_value(t, ship.mines, u8(4))
	testing.expect_value(t, base[6], u8(3))
	testing.expect_value(t, ds.byte_a29c, u8(0))

	// Frame 16 is a multiple of 8 with bit 3 clear, so the mine moves.
	ds.frame_count = 16
	ds.byte_a29c = 0xFF
	ship.energy = 0x3000
	ship.torpedoes = 0x0A
	ship.mines = 4
	base[7] = 0
	base[6] = 1
	set_base_energy(base, 0x1000)
	transfer_base_stock(ds, base, &ship)
	testing.expect_value(t, base_energy(base), u16(0x1000))
	testing.expect_value(t, ship.energy, u16(0x3000))
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, base[6], u8(0))
	testing.expect_value(t, ds.byte_a29c, u8(3))

	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.own_side, u8(0x11))
	testing.expect_value(t, base[0], u8(0x7F))
	testing.expect_value(t, base[0x0A], u8(0xBC))
	testing.expect_value(t, base[0x0D], u8(4))
	testing.expect_value(t, ds.bases[1][8], u8(0x11))
	testing.expect_value(t, ds.bases[1][9], u8(0x22))
}

@(test)
test_close_on_base :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record
	base := &ds.bases[0]

	// AX at 0x7D0 returns with carry clear and changes nothing.
	ship.flags = 0x80
	ship.byte_16 = 0x10
	ship.weapons_cooldown = 3
	ship.pending_charge = 9
	ship.own_side = 0
	base[0] = 0x80
	base[7] = 0x11
	base[0x0D] = 4
	set_base_energy(base, 0x1000)
	testing.expect_value(t, close_on_base(ds, base, &ship, 0x7D0), false)
	testing.expect_value(t, base_energy(base), u16(0x1000))
	testing.expect_value(t, base[0], u8(0x80))
	testing.expect_value(t, ship.byte_16, u8(0x10))
	testing.expect_value(t, ship.pending_charge, u16(9))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Flag byte 0x0C drains (12 - 2) << 3 = 0x50 while AX is below 0x12C.
	ship.flags = 0x0C
	set_base_energy(base, 0x100)
	testing.expect_value(t, close_on_base(ds, base, &ship, 0x100), true)
	testing.expect_value(t, base_energy(base), u16(0xB0))
	testing.expect_value(t, base[0], u8(0x80))
	testing.expect_value(t, ship.byte_16, u8(0x10))

	// The same drain from a small word sets bit 15 and stores 0.
	set_base_energy(base, 0x10)
	close_on_base(ds, base, &ship, 0x12B)
	testing.expect_value(t, base_energy(base), u16(0))

	// 0x8000 - 0x50 stays positive.
	set_base_energy(base, 0x8000)
	close_on_base(ds, base, &ship, 0)
	testing.expect_value(t, base_energy(base), u16(0x7FB0))

	// AX at 0x12C halves the drain. AX at 0x1F4 halves it again.
	set_base_energy(base, 0x100)
	close_on_base(ds, base, &ship, 0x12C)
	testing.expect_value(t, base_energy(base), u16(0x100 - 0x28))
	set_base_energy(base, 0x100)
	close_on_base(ds, base, &ship, 0x1F3)
	testing.expect_value(t, base_energy(base), u16(0x100 - 0x28))
	set_base_energy(base, 0x100)
	close_on_base(ds, base, &ship, 0x1F4)
	testing.expect_value(t, base_energy(base), u16(0x100 - 0x14))
	set_base_energy(base, 0x100)
	close_on_base(ds, base, &ship, 0x3E8)
	testing.expect_value(t, base_energy(base), u16(0x100 - 0x14))

	// AX above 0x3E8, and a flag byte below 2, leave the energy alone.
	set_base_energy(base, 0x100)
	testing.expect_value(t, close_on_base(ds, base, &ship, 0x3E9), true)
	testing.expect_value(t, base_energy(base), u16(0x100))
	ship.flags = 1
	close_on_base(ds, base, &ship, 0)
	ship.flags = 0
	close_on_base(ds, base, &ship, 0)
	ship.flags = 2
	close_on_base(ds, base, &ship, 0)
	testing.expect_value(t, base_energy(base), u16(0x100))

	// A living ship sets color bits as it closes, and stops before the charge.
	ship.flags = 0x80
	ship.byte_16 = 0
	base[0] = 0x80
	set_base_energy(base, 0x1000)
	testing.expect_value(t, close_on_base(ds, base, &ship, 0x5DD), true)
	testing.expect_value(t, base[0], u8(0x81))
	testing.expect_value(t, ship.byte_16, u8(1))
	testing.expect_value(t, base_energy(base), u16(0x1000))

	base[0] = 0x80
	close_on_base(ds, base, &ship, 0x5DC)
	testing.expect_value(t, base[0], u8(0x83))
	base[0] = 0x80
	close_on_base(ds, base, &ship, 0x2EF)
	testing.expect_value(t, base[0], u8(0x83))
	base[0] = 0x80
	ship.pending_charge = 0
	ship.weapons_cooldown = 3
	close_on_base(ds, base, &ship, 0xFA)
	testing.expect_value(t, base[0], u8(0x87))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(3))
	testing.expect_value(t, base_energy(base), u16(0x1000))

	// State 4 at AX 0xF9 charges 2 * (0x12C - 0xF9) = 0x66 and does not score.
	base[0] = 0x80
	base[0x0D] = 4
	ship.pending_charge = 0
	ship.weapons_cooldown = 3
	close_on_base(ds, base, &ship, 0xF9)
	testing.expect_value(t, ship.pending_charge, u16(0x66))
	testing.expect_value(t, ship.weapons_cooldown, u8(3))
	testing.expect_value(t, base_energy(base), u16(0x1000))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// AX 0xE2 is still the small charge. AX 0xE1 reaches 0x96 and scores.
	ship.pending_charge = 0
	base[0] = 0x80
	close_on_base(ds, base, &ship, 0xE2)
	testing.expect_value(t, ship.pending_charge, u16(0x94))
	testing.expect_value(t, ds.side_score[0], u16(0))

	ship.pending_charge = 0
	ship.weapons_cooldown = 1
	base[0] = 0x80
	set_base_energy(base, 0x1000)
	close_on_base(ds, base, &ship, 0xE1)
	testing.expect_value(t, ship.pending_charge, u16(0x1F4))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x10))
	testing.expect_value(t, base_energy(base), u16(0x1000 - 0x64))
	testing.expect_value(t, ds.side_score[0], u16(10))
	testing.expect_value(t, base[0], u8(0x87))
	testing.expect_value(t, base[7], u8(0x11))

	// A base state other than 4 shifts the charge once more, so 0xF9 scores.
	base[0x0D] = 0
	base[0] = 0x80
	ship.pending_charge = 0
	set_base_energy(base, 0x40)
	close_on_base(ds, base, &ship, 0xF9)
	testing.expect_value(t, ship.pending_charge, u16(0x1F4))
	testing.expect_value(t, base_energy(base), u16(0))
	testing.expect_value(t, ds.side_score[0], u16(20))

	// 0x8000 - 0x64 stays 0x7F9C. Side 4 scores nothing.
	set_base_energy(base, 0x8000)
	ship.own_side = 4
	ship.pending_charge = 0
	score := ds.side_score[0]
	close_on_base(ds, base, &ship, 0)
	testing.expect_value(t, base_energy(base), u16(0x7F9C))
	testing.expect_value(t, ship.pending_charge, u16(0x1F4))
	testing.expect_value(t, ds.side_score[0], score)
	testing.expect_value(t, ds.side_score[1], u16(0))
}

@(test)
test_reach_base :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record
	base := &ds.bases[0]

	ship.flags = 0x00
	ship.pending_charge = 1
	ship.damage = 4
	base[0] = 0xFF
	base[0x0D] = 4
	ds.byte_a29c = 0xFF
	testing.expect_value(t, reach_base(ds, base, &ship, 0), false)
	testing.expect_value(t, ship.pending_charge, u16(1))
	testing.expect_value(t, ship.damage, u8(4))
	testing.expect_value(t, base[0], u8(0xFF))
	testing.expect_value(t, ds.byte_a29c, u8(0xFF))

	// A base that is not in state 4 stores the destruct charge when AX is at most 0xFA.
	ship.flags = 0x80
	base[0x0D] = 3
	testing.expect_value(t, reach_base(ds, base, &ship, 0xFB), false)
	testing.expect_value(t, ship.pending_charge, u16(1))
	testing.expect_value(t, reach_base(ds, base, &ship, 0xFA), false)
	testing.expect_value(t, ship.pending_charge, u16(0xC350))
	testing.expect_value(t, ship.damage, u8(4))
	testing.expect_value(t, base[0], u8(0xFF))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ds.byte_a29c, u8(0xFF))

	// State 4 refuses above 0xA0, and a formation link refuses above 0x5F.
	base[0x0D] = 4
	ship.formation = 0
	testing.expect_value(t, reach_base(ds, base, &ship, 0xA1), false)
	testing.expect_value(t, ship.flags, u8(0x80))
	ship.formation = 1
	testing.expect_value(t, reach_base(ds, base, &ship, 0x60), false)
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ds.byte_a29c, u8(0xFF))

	// AX 0x5F with a formation link docks. A frame that is not a multiple of 8
	// only ORs bit 2 into byte_a29c.
	ds.frame_count = 1
	ds.byte_a29c = 0x01
	ship.energy = 0x2710
	ship.torpedoes = 0
	ship.mines = 0
	ship.seek = 0x11
	ship.impulse = 0x22
	ship.damage = 9
	ship.own_side = 2
	ship.fire_control = 0
	base[0] = 0xFF
	base[6] = 3
	base[7] = 5
	set_base_energy(base, 0x65)
	testing.expect_value(t, reach_base(ds, base, &ship, 0x5F), true)
	testing.expect_value(t, ship.flags, u8(0x80 | 0x40 | 0x04))
	testing.expect_value(t, ship.seek, u8(0x11))
	testing.expect_value(t, ship.impulse, u8(0x22))
	testing.expect_value(t, ship.fire_control, u8(0))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, base[0], u8(0x7F))
	testing.expect_value(t, ship.energy, u16(0x2710))
	testing.expect_value(t, base_energy(base), u16(0x65))
	testing.expect_value(t, ds.byte_a29c, u8(0x05))

	// No formation, AX 0xA0, seek nibble 0: bit 6, impulse cleared, seek 7.
	ship.formation = 0
	ship.flags = 0x80
	ship.seek = 0x20
	ship.impulse = 0x22
	ship.damage = 3
	ship.own_side = 2
	base[0] = 0x80
	ds.frame_count = 1
	ds.byte_a29c = 0
	testing.expect_value(t, reach_base(ds, base, &ship, 0xA0), true)
	testing.expect_value(t, ship.flags, u8(0xC4))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.seek, u8(7))
	testing.expect_value(t, ship.fire_control, u8(2))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, base[0], u8(0))

	// Seek nibble 4 is cleared before that rewrite, so the same path stores 7.
	ship.flags = 0x80
	ship.seek = 0x04
	ship.impulse = 9
	testing.expect_value(t, reach_base(ds, base, &ship, 0x3C), true)
	testing.expect_value(t, ship.seek, u8(7))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.flags, u8(0xC4))

	// Below 0x3C the nibble-4 seek stays 0x80, and a zero impulse becomes 0x11.
	ship.flags = 0x80
	ship.seek = 0x04
	ship.impulse = 0
	ship.fire_control = 0
	testing.expect_value(t, reach_base(ds, base, &ship, 0x3B), true)
	testing.expect_value(t, ship.flags, u8(0x84))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, ship.impulse, u8(0x11))
	testing.expect_value(t, ship.fire_control, u8(0))

	// A nonzero impulse below 0x3C stays. A nonzero nibble at 0x3C sets bit 6 only.
	ship.flags = 0x80
	ship.seek = 0x01
	ship.impulse = 5
	testing.expect_value(t, reach_base(ds, base, &ship, 0x3B), true)
	testing.expect_value(t, ship.impulse, u8(5))
	testing.expect_value(t, ship.seek, u8(0x01))
	testing.expect_value(t, ship.flags, u8(0x84))
	ship.flags = 0x80
	ship.seek = 0x01
	ship.impulse = 5
	testing.expect_value(t, reach_base(ds, base, &ship, 0x3C), true)
	testing.expect_value(t, ship.flags, u8(0xC4))
	testing.expect_value(t, ship.seek, u8(0x01))
	testing.expect_value(t, ship.impulse, u8(5))

	// Bit 6 already set keeps a nibble-4 seek at 0x80.
	ship.flags = 0xC0
	ship.seek = 4
	ship.impulse = 6
	testing.expect_value(t, reach_base(ds, base, &ship, 0x50), true)
	testing.expect_value(t, ship.flags, u8(0xC4))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, ship.impulse, u8(6))

	// Frame 0 runs the stock transfer. Base energy 0x65 feeds the ship.
	ds.frame_count = 0
	ds.byte_a29c = 0xFF
	ship.flags = 0x80
	ship.seek = 1
	ship.energy = 0x2710
	ship.torpedoes = 0x0A
	ship.mines = 5
	base[0] = 0x8F
	base[6] = 3
	base[7] = 5
	set_base_energy(base, 0x65)
	testing.expect_value(t, reach_base(ds, base, &ship, 0x10), true)
	testing.expect_value(t, ship.energy, u16(0x2904))
	testing.expect_value(t, base_energy(base), u16(0x33))
	testing.expect_value(t, base[6], u8(3))
	testing.expect_value(t, base[7], u8(5))
	testing.expect_value(t, ds.byte_a29c, u8(6))
	testing.expect_value(t, base[0], u8(0x0F))
	testing.expect_value(t, ship.damage, u8(0))
}

@(test)
test_scale_hit_charge :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	source, target: Ship_Record

	words := []u16{0x1F40, 0x1770, 0x1194, 0x09C4, 0x05DC, 0x03E8, 0x01F4, 0x00FA, 0x007D, 0x0032, 0x0019, 0x000F, 0}
	for i in 0 ..< 13 {
		lo := m.cs[0x30D2 + i * 2]
		hi := m.cs[0x30D2 + i * 2 + 1]
		testing.expect_value(t, u16(lo) | u16(hi) << 8, words[i])
	}

	// A living flag byte and countdown 12 do not charge.
	source.flags = 0x80
	source.own_side = 0
	target.pending_charge = 7
	scale_hit_charge(m, &source, &target, 0x64)
	testing.expect_value(t, target.pending_charge, u16(7))
	testing.expect_value(t, ds.side_score[0], u16(0))
	source.flags = 0x0D
	scale_hit_charge(m, &source, &target, 0x64)
	source.flags = 0x0C
	scale_hit_charge(m, &source, &target, 0x64)
	testing.expect_value(t, target.pending_charge, u16(7))
	testing.expect_value(t, source.pending_charge, u16(0))

	// Flag 1, AX 0x64: isqrt(5000) is 71, times 0x1770, divided by 0x64, is 0x10A4.
	source.flags = 1
	target.pending_charge = 0
	target.damage = 0
	scale_hit_charge(m, &source, &target, 0x64)
	testing.expect_value(t, target.pending_charge, u16(0x10A4))
	testing.expect_value(t, target.damage, u8(4))
	testing.expect_value(t, ds.side_score[0], u16(43))
	testing.expect_value(t, source.pending_charge, u16(0))

	// Flag 11 charges 0x12, which rounds to no score.
	source.flags = 11
	target.pending_charge = 0
	target.damage = 0
	ds.side_score[0] = 0
	scale_hit_charge(m, &source, &target, 0x20)
	testing.expect_value(t, target.pending_charge, u16(0x12))
	testing.expect_value(t, target.damage, u8(0))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Flag 0, AX 0x100 charges 0xDCB and scores 35.
	source.flags = 0
	target.pending_charge = 0
	target.damage = 0
	scale_hit_charge(m, &source, &target, 0x100)
	testing.expect_value(t, target.pending_charge, u16(0x0DCB))
	testing.expect_value(t, target.damage, u8(3))
	testing.expect_value(t, ds.side_score[0], u16(35))

	// byte_34 shifts the charge before it is stored, and the score uses that shift.
	source.flags = 1
	target.byte_34 = 1
	target.pending_charge = 0
	target.damage = 0
	ds.side_score[0] = 0
	scale_hit_charge(m, &source, &target, 0x64)
	testing.expect_value(t, target.pending_charge, u16(0x429))
	testing.expect_value(t, target.damage, u8(1))
	testing.expect_value(t, ds.side_score[0], u16(11))

	// Side 4 is not a score slot. The charge still lands.
	source.own_side = 4
	target.byte_34 = 0
	target.pending_charge = 0
	target.damage = 0
	scale_hit_charge(m, &source, &target, 0x64)
	testing.expect_value(t, target.pending_charge, u16(0x10A4))
	testing.expect_value(t, ds.side_score[0], u16(11))
	testing.expect_value(t, ds.side_score[1], u16(0))
	testing.expect_value(t, source.flags, u8(1))
	testing.expect_value(t, target.flags, u8(0))
}

@(test)
test_resolve_shot_hit :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0x3B)
	shooter := &ds.ships[0][0]
	target := &ds.ships[0][1]

	place :: proc(shooter, target: ^Ship_Record, shot: u8, gap: u16) {
		shooter.shot = shot
		shooter.shot_x = 0x1000
		shooter.shot_y = 0x1000
		shooter.shot_level = 1
		shooter.pending_charge = 0
		shooter.team = 1
		shooter.own_side = 0
		target.x = 0x1000
		target.y = add16(0x1000, gap)
		target.plane = 1
		target.pending_charge = 0
		target.damage = 0
		target.byte_16 = 0
		target.team = 2
		target.flags = 0x80
	}

	// Matching team and flag bits 0x44 return before the distance.
	place(shooter, target, 5, 0)
	target.flags = 0xC4
	target.team = 1
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, shooter.shot, u8(5))
	testing.expect_value(t, target.pending_charge, u16(0))
	testing.expect_value(t, target.byte_16, u8(0))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// A different plane is 0xFFFE, past every range.
	place(shooter, target, 5, 0)
	target.plane = 2
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, shooter.shot, u8(5))
	testing.expect_value(t, target.byte_16, u8(0))
	testing.expect_value(t, target.pending_charge, u16(0))

	// Y gap 0x25C is distance 0x25C, above 0x258.
	place(shooter, target, 5, 0x25C)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(0))
	testing.expect_value(t, shooter.shot, u8(5))

	// 0x258 sets the team bit and stops before the charge. 0x90 does too.
	place(shooter, target, 5, 0x258)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(2))
	testing.expect_value(t, target.pending_charge, u16(0))
	testing.expect_value(t, shooter.shot, u8(5))
	place(shooter, target, 5, 0x90)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(2))
	testing.expect_value(t, shooter.shot, u8(5))

	// 0x8C is inside. Shot 5 becomes 3 and multiplies by 0x41.
	place(shooter, target, 5, 0x8C)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, shooter.shot, u8(3))
	testing.expect_value(t, target.byte_16, u8(2))
	testing.expect_value(t, target.pending_charge, u16(5 * 0x41))
	testing.expect_value(t, ds.side_score[0], u16(3))

	// The same spot with shot 2 keeps the shot and uses 8 * 0xC8 + 0x96.
	place(shooter, target, 2, 0)
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, shooter.shot, u8(2))
	testing.expect_value(t, target.pending_charge, u16(2 * 0x6D6))
	testing.expect_value(t, ds.side_score[0], u16(35))
	testing.expect_value(t, shooter.pending_charge, u16(0))

	// Same team does not set bit 1, and still charges.
	place(shooter, target, 2, 0)
	target.team = 1
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(0))
	testing.expect_value(t, target.pending_charge, u16(2 * 0x6D6))

	// Flag bits 0x44 on another team block a shot of at least 4 after the bit is set.
	place(shooter, target, 5, 0)
	target.flags = 0xC4
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(2))
	testing.expect_value(t, shooter.shot, u8(5))
	testing.expect_value(t, target.pending_charge, u16(0))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// A shot below 4 still charges through those flag bits.
	place(shooter, target, 3, 0)
	target.flags = 0xC4
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, shooter.shot, u8(3))
	testing.expect_value(t, target.pending_charge, u16(3 * 0x6D6))
	testing.expect_value(t, ds.side_score[0], u16(53))

	// Bit 7 at 0x258 sets bit 5 and does not charge. 0x1C4 does the same.
	place(shooter, target, 0x84, 0x258)
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(0x20))
	testing.expect_value(t, target.pending_charge, u16(0))
	testing.expect_value(t, shooter.shot, u8(0x84))
	place(shooter, target, 0x84, 0x1C4)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(0x20))
	testing.expect_value(t, target.pending_charge, u16(0))

	// 0x1C0 charges 5 * (0x1EA - 0x1C0). Nibble 3 sets the bit and stops.
	place(shooter, target, 0x84, 0x1C0)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.pending_charge, u16(5 * 0x2A))
	testing.expect_value(t, ds.side_score[0], u16(2))
	place(shooter, target, 0x83, 0)
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(0x20))
	testing.expect_value(t, target.pending_charge, u16(0))
	testing.expect_value(t, shooter.shot, u8(0x83))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// The same spot with nibble 4 charges 5 * 0x1EA. Bit 6 adds two more gaps and 0x19.
	place(shooter, target, 0x84, 0)
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.pending_charge, u16(5 * 0x1EA))
	testing.expect_value(t, shooter.shot, u8(0x84))
	testing.expect_value(t, ds.side_score[0], u16(25))
	place(shooter, target, 0xC4, 0)
	ds.side_score[0] = 0
	resolve_shot_hit(m, si, di)
	testing.expect_value(t, target.byte_16, u8(0x20))
	testing.expect_value(t, target.pending_charge, u16(7 * 0x1EA + 0x19))
	testing.expect_value(t, shooter.shot, u8(0xC4))
	testing.expect_value(t, ds.side_score[0], u16(35))
	testing.expect_value(t, shooter.pending_charge, u16(0))
}

@(test)
test_sweep_mines :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	di := u16(offset_of(DS_Segment, ships))
	ship := &ds.ships[0][0]

	set_mine :: proc(mine: ^[8]u8, life: u8, gap: u16, plane, owner, team: u8) {
		y := add16(0x1000, gap)
		mine[0] = life
		mine[1] = 0x00
		mine[2] = 0x10
		mine[3] = u8(y)
		mine[4] = u8(y >> 8)
		mine[5] = plane
		mine[6] = owner
		mine[7] = team
	}

	reset :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
		ds.mines = {}
		ds.side_score = {}
		ds.team_tag = 0xFF
		ship^ = {}
		ship.flags = 0x80
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 1
		ship.seek = 1
		ship.team = 1
		ship.own_side = 0
		ship.get_mine = 1
		ship.byte_2a = 1
	}

	// Empty slots still call decay_impulse. Nibble 15 falls to 6.
	reset(ds, ship)
	ship.seek = 0
	ship.byte_16 = 4
	ship.byte_2a = 3
	ship.impulse = 0x0F
	sweep_mines(m, di)
	testing.expect_value(t, ship.impulse, u8(6))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.team_tag, u8(4))

	// Every same-team slot fails get-mine and skips decay, so nibble 15 stays.
	reset(ds, ship)
	ship.seek = 0
	ship.byte_16 = 4
	ship.byte_2a = 3
	ship.impulse = 0x0F
	ship.get_mine = 0
	for &side in ds.mines {
		for &mine in side {
			set_mine(&mine, 1, 0, 1, 0, 1)
		}
	}
	sweep_mines(m, di)
	testing.expect_value(t, ship.impulse, u8(0x0F))
	testing.expect_value(t, ship.byte_2a, u8(3))
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ds.mines[3][19][0], u8(1))
	testing.expect_value(t, ds.team_tag, u8(4))

	// A dead ship never reads the mine. A close enemy mine does not charge.
	reset(ds, ship)
	ship.flags = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ds.mines[0][0][0], u8(1))
	testing.expect_value(t, ship.byte_16, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.side_score[2], u16(0))

	// Gap 0x64 is picked up. Gap 0x68 is the same team and is left alone.
	reset(ds, ship)
	ship.mines = 2
	ship.byte_2a = 1
	set_mine(&ds.mines[1][3], 4, 0x64, 1, 0, 1)
	sweep_mines(m, di)
	testing.expect_value(t, ds.mines[1][3][0], u8(0))
	testing.expect_value(t, ship.mines, u8(3))
	testing.expect_value(t, ship.get_mine, u8(1))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.byte_16, u8(0))

	reset(ds, ship)
	ship.mines = 2
	ship.seek = 0
	ship.byte_16 = 4
	ship.byte_2a = 3
	ship.impulse = 7
	for &side in ds.mines {
		for &mine in side {
			set_mine(&mine, 4, 0, 1, 2, 1)
		}
	}
	set_mine(&ds.mines[1][3], 4, 0x68, 1, 0, 1)
	sweep_mines(m, di)
	testing.expect_value(t, ds.mines[1][3][0], u8(4))
	testing.expect_value(t, ship.mines, u8(2))
	testing.expect_value(t, ship.impulse, u8(7))

	// Owner, byte 0x2A, and get-mine each refuse the pickup and skip decay.
	reset(ds, ship)
	ship.seek = 0
	ship.byte_16 = 4
	ship.byte_2a = 3
	ship.impulse = 7
	for &side in ds.mines {
		for &mine in side {
			set_mine(&mine, 1, 0, 1, 2, 1)
		}
	}
	sweep_mines(m, di)
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ship.impulse, u8(7))
	testing.expect_value(t, ds.mines[0][0][0], u8(1))

	reset(ds, ship)
	ship.byte_2a = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 0, 1)
	sweep_mines(m, di)
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(1))

	reset(ds, ship)
	ship.get_mine = 0x02
	set_mine(&ds.mines[0][0], 1, 0, 1, 0, 1)
	sweep_mines(m, di)
	testing.expect_value(t, ship.mines, u8(0))
	testing.expect_value(t, ship.get_mine, u8(0x02))

	// Holding 5 clears get-mine. Two free slots fill, and the third clears it.
	reset(ds, ship)
	ship.mines = 5
	ship.get_mine = 0x05
	set_mine(&ds.mines[0][0], 1, 0, 1, 0, 1)
	set_mine(&ds.mines[0][1], 1, 0, 1, 0, 1)
	sweep_mines(m, di)
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, ship.get_mine, u8(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(1))
	testing.expect_value(t, ds.mines[0][1][0], u8(1))

	reset(ds, ship)
	ship.mines = 3
	ship.get_mine = 0x05
	set_mine(&ds.mines[0][0], 1, 0, 1, 0, 1)
	set_mine(&ds.mines[0][1], 1, 0, 1, 0, 1)
	set_mine(&ds.mines[0][2], 1, 0, 1, 0, 1)
	sweep_mines(m, di)
	testing.expect_value(t, ship.mines, u8(5))
	testing.expect_value(t, ship.get_mine, u8(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(0))
	testing.expect_value(t, ds.mines[0][1][0], u8(0))
	testing.expect_value(t, ds.mines[0][2][0], u8(1))

	// A different plane and gap 0x258 stay outside. Gap 0x254 sets bit 2 only.
	reset(ds, ship)
	set_mine(&ds.mines[0][0], 5, 0, 2, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_16, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(5))

	reset(ds, ship)
	set_mine(&ds.mines[0][0], 5, 0x258, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_16, u8(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(5))

	reset(ds, ship)
	ship.seek = 1
	set_mine(&ds.mines[0][0], 5, 0x254, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_16, u8(4))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(5))
	testing.expect_value(t, ds.side_score[2], u16(0))

	// 0x108 sets the bit and decays. 0x104 clamps lifetime 3 to 2 and charges 0xC8.
	reset(ds, ship)
	ship.seek = 0
	ship.byte_2a = 3
	ship.impulse = 7
	set_mine(&ds.mines[0][0], 5, 0x108, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_16, u8(4))
	testing.expect_value(t, ship.impulse, u8(6))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(5))

	reset(ds, ship)
	ship.impulse = 0
	set_mine(&ds.mines[0][4], 3, 0x104, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ds.mines[0][4][0], u8(2))
	testing.expect_value(t, ship.byte_2a, u8(1))
	testing.expect_value(t, ship.pending_charge, u16(0xC8))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ds.side_score[2], u16(2))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Nibble 10 scores 8. Nibble 11 and 15 both use 0x14 and score 15.
	reset(ds, ship)
	ship.impulse = 0xA0 | 10
	set_mine(&ds.mines[2][0], 3, 0, 1, 1, 0)
	sweep_mines(m, di)
	testing.expect_value(t, ship.pending_charge, u16(0x348))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ds.side_score[1], u16(8))
	testing.expect_value(t, ds.mines[2][0][0], u8(2))

	reset(ds, ship)
	ship.impulse = 11
	set_mine(&ds.mines[2][0], 3, 0, 1, 1, 0)
	sweep_mines(m, di)
	testing.expect_value(t, ship.pending_charge, u16(0x5C8))
	testing.expect_value(t, ship.damage, u8(1))
	testing.expect_value(t, ds.side_score[1], u16(15))

	reset(ds, ship)
	ship.impulse = 0x1F
	set_mine(&ds.mines[2][0], 4, 0, 1, 1, 0)
	sweep_mines(m, di)
	testing.expect_value(t, ship.pending_charge, u16(0x5C8))
	testing.expect_value(t, ds.mines[2][0][0], u8(2))
	testing.expect_value(t, ds.side_score[1], u16(15))

	// Lifetime 1 decrements byte 0x2A. Bit 7 of that result also charges 0x1388.
	reset(ds, ship)
	ship.byte_2a = 1
	ship.impulse = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_2a, u8(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(1))
	testing.expect_value(t, ship.pending_charge, u16(0xC8))
	testing.expect_value(t, ds.side_score[2], u16(2))

	reset(ds, ship)
	ship.byte_2a = 0
	ship.impulse = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_2a, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(0x1388 + 0xC8))
	testing.expect_value(t, ship.damage, u8(4))
	testing.expect_value(t, ds.side_score[2], u16(52))
	testing.expect_value(t, ds.side_score[0], u16(0))

	reset(ds, ship)
	ship.byte_2a = 0x80
	ship.impulse = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_2a, u8(0x7F))
	testing.expect_value(t, ship.pending_charge, u16(0xC8))
	testing.expect_value(t, ds.side_score[2], u16(2))

	reset(ds, ship)
	ship.byte_2a = 0x81
	ship.impulse = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 2, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.byte_2a, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(0x1388 + 0xC8))
	testing.expect_value(t, ds.side_score[2], u16(52))

	// Flag bits 0x44 skip only the byte 0x2A charge. An owner of 4 does not score.
	reset(ds, ship)
	ship.flags = 0xC4
	ship.byte_2a = 5
	ship.impulse = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 4, 3)
	sweep_mines(m, di)
	testing.expect_value(t, ship.flags, u8(0xC4))
	testing.expect_value(t, ship.byte_2a, u8(5))
	testing.expect_value(t, ship.byte_16, u8(4))
	testing.expect_value(t, ship.pending_charge, u16(0xC8))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.mines[0][0][0], u8(1))

	// byte_34 shrinks both charges, and the score uses those stored amounts.
	reset(ds, ship)
	ship.byte_2a = 0
	ship.byte_34 = 1
	ship.impulse = 0
	set_mine(&ds.mines[0][0], 1, 0, 1, 3, 9)
	sweep_mines(m, di)
	testing.expect_value(t, ship.pending_charge, u16(0x4E2 + 0x32))
	testing.expect_value(t, ship.damage, u8(1))
	testing.expect_value(t, ds.side_score[3], u16(14))
}

@(test)
test_range_heading :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0x3B)
	from := &ds.ships[0][0]
	to := &ds.ships[0][1]

	place :: proc(from, to: ^Ship_Record, fx, fy, tx, ty: u16, plane: u8) {
		from^ = {}
		to^ = {}
		from.x = fx
		from.y = fy
		from.plane = plane
		to.x = tx
		to.y = ty
		to.plane = plane
	}

	check :: proc(t: ^testing.T, m: ^Machine, ds: ^DS_Segment, si, di: u16, ch, cl: u8) {
		ax, cx := range_heading(m, si, di)
		dist, _ := distance_if_same_plane(m, si, di, cl)
		testing.expect_value(t, ax, dist)
		testing.expect_value(t, cx, u16(ch) << 8 | u16(cl))
		testing.expect_value(t, dist == 0xFFFF, false)
	}

	// Different planes return 0xFFFF and do not write the scratch words.
	place(from, to, 0x1000, 0x1000, 0x1000, 0x1040, 1)
	to.plane = 2
	ds.delta_x = 0x1111
	ds.delta_y = 0x2222
	ds.abs_delta_x = 0x3333
	ds.abs_delta_y = 0x4444
	ax, cx := range_heading(m, si, di)
	testing.expect_value(t, ax, u16(0xFFFF))
	testing.expect_value(t, cx, u16(0))
	testing.expect_value(t, ds.delta_x, u16(0x1111))
	testing.expect_value(t, ds.delta_y, u16(0x2222))
	testing.expect_value(t, ds.abs_delta_x, u16(0x3333))
	testing.expect_value(t, ds.abs_delta_y, u16(0x4444))

	// The same point is heading 8 at shift 0. Distance is 0.
	place(from, to, 0x1000, 0x1000, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 8, 0)
	testing.expect_value(t, ds.delta_x, u16(0))
	testing.expect_value(t, ds.delta_y, u16(0))
	testing.expect_value(t, ds.abs_delta_x, u16(0))
	testing.expect_value(t, ds.abs_delta_y, u16(0))

	// Pure axes. A positive Y is 8. A negative Y is 0. X alone is 0xC or 4.
	place(from, to, 0x1000, 0x1040, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 8, 0)
	testing.expect_value(t, ds.delta_y, u16(0x40))
	testing.expect_value(t, ds.abs_delta_y, u16(0x40))
	place(from, to, 0x1000, 0x0FC0, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0, 0)
	testing.expect_value(t, ds.delta_y, u16(0xFFC0))
	testing.expect_value(t, ds.abs_delta_y, u16(0x40))
	place(from, to, 0x1040, 0x1000, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0C, 0)
	testing.expect_value(t, ds.delta_x, u16(0x40))
	place(from, to, 0x0FC0, 0x1000, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 4, 0)
	testing.expect_value(t, ds.delta_x, u16(0xFFC0))
	testing.expect_value(t, ds.abs_delta_x, u16(0x40))

	// Y gap 0x100 needs one shift. Heading stays 8.
	place(from, to, 0x1000, 0x1100, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 8, 1)
	testing.expect_value(t, ds.abs_delta_y, u16(0x100))

	// A raw X of +0x3000 folds to a negative short delta of 0x1000.
	place(from, to, 0x4000, 0x1000, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 4, 5)
	testing.expect_value(t, ds.delta_x, u16(0xF000))
	testing.expect_value(t, ds.abs_delta_x, u16(0x1000))
	testing.expect_value(t, ds.delta_y, u16(0))

	// Quotient 2 uses only the X sign. Quotient 3 uses both signs.
	place(from, to, 0x1000 + 10, 0x1000 + 2, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0C, 0)
	place(from, to, 0x1000 + 10, 0x1000 + 3, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0B, 0)
	place(from, to, 0x1000 + 10, 0x1000 - 3, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0D, 0)
	place(from, to, 0x1000 - 10, 0x1000 + 3, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x05, 0)
	place(from, to, 0x1000 - 10, 0x1000 - 3, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x03, 0)
	testing.expect_value(t, ds.delta_x, u16(0xFFF6))
	testing.expect_value(t, ds.delta_y, u16(0xFFFD))
	testing.expect_value(t, ds.abs_delta_x, u16(10))
	testing.expect_value(t, ds.abs_delta_y, u16(3))

	// The other bands change at 7, 8, 15, 16, 49, and 50. X and Y are positive.
	place(from, to, 0x1000 + 10, 0x1000 + 7, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0B, 0)
	place(from, to, 0x1000 + 10, 0x1000 + 8, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0A, 0)
	place(from, to, 0x1000 + 10, 0x1000 + 15, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0A, 0)
	place(from, to, 0x1000 + 10, 0x1000 + 16, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x09, 0)
	place(from, to, 0x1000 + 10, 0x1000 + 49, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x09, 0)
	place(from, to, 0x1000 + 10, 0x1000 + 50, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 8, 0)

	// Quotient 50 with a negative Y is heading 0. The X sign is not used.
	place(from, to, 0x1000 - 10, 0x1000 - 50, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0, 0)
	testing.expect_value(t, ds.delta_x & 0x8000, u16(0x8000))
	testing.expect_value(t, ds.delta_y & 0x8000, u16(0x8000))

	// One opposite-sign sample from the 8..15 and 16..49 bands.
	place(from, to, 0x1000 - 10, 0x1000 + 15, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x06, 0)
	place(from, to, 0x1000 + 10, 0x1000 - 16, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0F, 0)
	place(from, to, 0x1000 - 10, 0x1000 - 16, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x01, 0)

	// 10 * 0x199A does not fit in 16 bits, and abs X is below 10, so this
	// stays on the Y-sign heading instead of dividing.
	place(from, to, 0x1000 + 1, 0x1000 + 0x199A, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 8, 5)
	testing.expect_value(t, ds.abs_delta_x, u16(1))
	testing.expect_value(t, ds.abs_delta_y, u16(0x199A))

	// Both axes are 0x1FF. Shift 1 overflows the sum of squares, so CL becomes 2.
	place(from, to, 0x1000 + 0x1FF, 0x1000 + 0x1FF, 0x1000, 0x1000, 1)
	check(t, m, ds, si, di, 0x0A, 2)
	testing.expect_value(t, ds.abs_delta_x, u16(0x1FF))
	testing.expect_value(t, ds.abs_delta_y, u16(0x1FF))
}

@(test)
test_seek_in_range :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0x3B)
	from := &ds.ships[0][0]
	to := &ds.ships[0][1]

	place :: proc(from, to: ^Ship_Record, fx, fy, tx, ty: u16, plane: u8) {
		from^ = {}
		to^ = {}
		from.x = fx
		from.y = fy
		from.plane = plane
		to.x = tx
		to.y = ty
		to.plane = plane
		from.heading = 0x5A
		from.seek_distance = 0x1111
		from.warp = 0x22
		from.impulse = 0x33
	}

	// A Y gap of 0x40 is distance 0x40 and heading 8. AX above BX writes
	// neither the seek distance nor the heading. The scratch words still move.
	place(from, to, 0x1000, 0x1040, 0x1000, 0x1000, 1)
	ds.delta_y = 0
	seek_in_range(m, si, di, 0x3F)
	testing.expect_value(t, from.seek_distance, u16(0x1111))
	testing.expect_value(t, from.heading, u8(0x5A))
	testing.expect_value(t, from.warp, u8(0x22))
	testing.expect_value(t, from.impulse, u8(0x33))
	testing.expect_value(t, ds.delta_y, u16(0x40))
	testing.expect_value(t, ds.abs_delta_y, u16(0x40))

	// Equal stores the distance and the heading nibble. The low nibble stays.
	place(from, to, 0x1000, 0x1040, 0x1000, 0x1000, 1)
	seek_in_range(m, si, di, 0x40)
	testing.expect_value(t, from.seek_distance, u16(0x40))
	testing.expect_value(t, from.heading, u8(0x8A))
	testing.expect_value(t, from.warp, u8(0x22))
	testing.expect_value(t, from.impulse, u8(0x33))

	// Below the limit stores the same way.
	place(from, to, 0x1000, 0x1040, 0x1000, 0x1000, 1)
	seek_in_range(m, si, di, 0x41)
	testing.expect_value(t, from.seek_distance, u16(0x40))
	testing.expect_value(t, from.heading, u8(0x8A))

	// The same point has distance 0, so equal also stores heading 8.
	place(from, to, 0x1000, 0x1000, 0x1000, 0x1000, 1)
	seek_in_range(m, si, di, 0)
	testing.expect_value(t, from.seek_distance, u16(0))
	testing.expect_value(t, from.heading, u8(0x8A))

	// An X gap of 0x40 is heading 0xC. The high nibble replaces 5.
	place(from, to, 0x1040, 0x1000, 0x1000, 0x1000, 1)
	seek_in_range(m, si, di, 0x40)
	testing.expect_value(t, from.seek_distance, u16(0x40))
	testing.expect_value(t, from.heading, u8(0xCA))

	// Different planes return AX 0xFFFF. A smaller limit writes nothing.
	place(from, to, 0x1000, 0x1040, 0x1000, 0x1000, 1)
	to.plane = 2
	ds.delta_x = 0x1111
	ds.delta_y = 0x2222
	ds.abs_delta_x = 0x3333
	ds.abs_delta_y = 0x4444
	seek_in_range(m, si, di, 0xFFFE)
	testing.expect_value(t, from.seek_distance, u16(0x1111))
	testing.expect_value(t, from.heading, u8(0x5A))
	testing.expect_value(t, ds.delta_x, u16(0x1111))
	testing.expect_value(t, ds.delta_y, u16(0x2222))
	testing.expect_value(t, ds.abs_delta_x, u16(0x3333))
	testing.expect_value(t, ds.abs_delta_y, u16(0x4444))

	// BX 0xFFFF does store. This port passes CH 0 from the early return.
	place(from, to, 0x1000, 0x1040, 0x1000, 0x1000, 1)
	to.plane = 2
	ds.delta_x = 0x1111
	seek_in_range(m, si, di, 0xFFFF)
	testing.expect_value(t, from.seek_distance, u16(0xFFFF))
	testing.expect_value(t, from.heading, u8(0x0A))
	testing.expect_value(t, ds.delta_x, u16(0x1111))
}

@(test)
test_paced_seek :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0x3B)
	from := &ds.ships[0][0]
	to := &ds.ships[0][1]

	place :: proc(from, to: ^Ship_Record, fy: u16) {
		from^ = {}
		to^ = {}
		from.x = 0x1000
		from.y = fy
		from.plane = 1
		to.x = 0x1000
		to.y = 0x1000
		to.plane = 1
		from.heading = 0x5A
		from.seek_distance = 0x1111
		from.warp = 0x22
		from.impulse = 0xAF
	}

	// A pure Y gap of these sizes is that distance at shift 0. The nibble
	// steps at 0x96, 0x6E, 0x55, 0x3C, and 0x28, and an equal value steps too.
	// Distances 0 and 0x0A leave the heading alone.
	for step in ([]struct {
		gap:     u16,
		nibble:  u8,
		heading: bool,
	}{
		{0x0000, 0, false},
		{0x000A, 0, false},
		{0x000B, 0, true},
		{0x0028, 0, true},
		{0x0029, 1, true},
		{0x003C, 1, true},
		{0x003D, 2, true},
		{0x0055, 2, true},
		{0x0056, 3, true},
		{0x006E, 3, true},
		{0x006F, 4, true},
		{0x0096, 4, true},
		{0x0097, 5, true},
		{0x00C8, 5, true},
	}) {
		place(from, to, 0x1000 + step.gap)
		testing.expect_value(t, paced_seek(m, si, di, 0xFFFF), step.gap)
		testing.expect_value(t, from.seek_distance, step.gap)
		testing.expect_value(t, from.warp, u8(0))
		testing.expect_value(t, from.impulse, 0xA0 | step.nibble)
		want_heading: u8 = 0x5A
		if step.heading {
			want_heading = 0x8A
		}
		testing.expect_value(t, from.heading, want_heading)
	}

	// 0xC9 is above 0xC8, so warp and impulse stay. The heading is stored.
	place(from, to, 0x1000 + 0xC9)
	_ = paced_seek(m, si, di, 0xFFFF)
	testing.expect_value(t, from.seek_distance, u16(0xC9))
	testing.expect_value(t, from.warp, u8(0x22))
	testing.expect_value(t, from.impulse, u8(0xAF))
	testing.expect_value(t, from.heading, u8(0x8A))

	// A negative Y of 11 stores heading 0 and impulse nibble 0.
	place(from, to, 0x1000 - 0x0B)
	_ = paced_seek(m, si, di, 0xFFFF)
	testing.expect_value(t, from.seek_distance, u16(0x0B))
	testing.expect_value(t, from.warp, u8(0))
	testing.expect_value(t, from.impulse, u8(0xA0))
	testing.expect_value(t, from.heading, u8(0x0A))
	testing.expect_value(t, ds.delta_y & 0x8000, u16(0x8000))

	// Equal returns with no writes. JA in 3fb3 would have stored this.
	// BX stays the limit. A hit returns the distance instead.
	place(from, to, 0x1000 + 0x40)
	ds.delta_y = 0
	testing.expect_value(t, paced_seek(m, si, di, 0x40), u16(0x40))
	testing.expect_value(t, from.seek_distance, u16(0x1111))
	testing.expect_value(t, from.heading, u8(0x5A))
	testing.expect_value(t, from.warp, u8(0x22))
	testing.expect_value(t, from.impulse, u8(0xAF))
	testing.expect_value(t, ds.delta_y, u16(0x40))

	// Above the limit returns the same way, and BX stays 0x3F.
	place(from, to, 0x1000 + 0x40)
	testing.expect_value(t, paced_seek(m, si, di, 0x3F), u16(0x3F))
	testing.expect_value(t, from.seek_distance, u16(0x1111))
	testing.expect_value(t, from.heading, u8(0x5A))
	testing.expect_value(t, from.warp, u8(0x22))
	testing.expect_value(t, from.impulse, u8(0xAF))

	// A different plane returns AX 0xFFFF, which is never below BX.
	place(from, to, 0x1000 + 0x40)
	to.plane = 2
	ds.delta_x = 0x1111
	ds.delta_y = 0x2222
	ds.abs_delta_x = 0x3333
	ds.abs_delta_y = 0x4444
	_ = paced_seek(m, si, di, 0xFFFF)
	testing.expect_value(t, from.seek_distance, u16(0x1111))
	testing.expect_value(t, from.heading, u8(0x5A))
	testing.expect_value(t, from.warp, u8(0x22))
	testing.expect_value(t, from.impulse, u8(0xAF))
	testing.expect_value(t, ds.delta_x, u16(0x1111))
	testing.expect_value(t, ds.delta_y, u16(0x2222))
	testing.expect_value(t, ds.abs_delta_x, u16(0x3333))
	testing.expect_value(t, ds.abs_delta_y, u16(0x4444))
}

@(test)
test_sweep_ship_mines :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	prime := proc(ship: ^Ship_Record, flags: u8) {
		ship^ = {}
		ship.flags = flags
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 1
		ship.seek = 0
		ship.byte_16 = 4
		ship.byte_2a = 3
		ship.impulse = 0x0F
		ship.team = 1
		ship.own_side = 0
		ship.get_mine = 1
	}

	// Flag bit 7 clear skips the ship. Empty mines would have decayed it.
	ds.ships = {}
	ds.mines = {}
	ds.team_tag = 0xAB
	prime(&ds.ships[0][0], 0x7F)
	prime(&ds.ships[3][3], 0)
	sweep_ship_mines(m)
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[3][3].impulse, u8(0x0F))
	testing.expect_value(t, ds.team_tag, u8(0xAB))

	// The first slot and the last slot both decay. Nibble 15 falls to 6.
	ds.ships = {}
	ds.mines = {}
	prime(&ds.ships[0][0], 0x80)
	prime(&ds.ships[2][1], 0x81)
	prime(&ds.ships[3][3], 0xC0)
	prime(&ds.ships[1][3], 0x7F)
	sweep_ship_mines(m)
	testing.expect_value(t, ds.ships[0][0].impulse, u8(6))
	testing.expect_value(t, ds.ships[2][1].impulse, u8(6))
	testing.expect_value(t, ds.ships[3][3].impulse, u8(6))
	testing.expect_value(t, ds.ships[1][3].impulse, u8(0x0F))
	testing.expect_value(t, ds.team_tag, u8(4))

	// The first ship is dead at the mine. The last ship is alive there and
	// picks it up. The other empty slots still decay that ship to nibble 6.
	ds.ships = {}
	ds.mines = {}
	prime(&ds.ships[0][0], 0)
	prime(&ds.ships[3][3], 0x80)
	ds.ships[0][0].mines = 0
	ds.ships[3][3].mines = 2
	y := u16(0x1000 + 0x64)
	mine := &ds.mines[1][3]
	mine[0] = 4
	mine[1] = 0x00
	mine[2] = 0x10
	mine[3] = u8(y)
	mine[4] = u8(y >> 8)
	mine[5] = 1
	mine[6] = 0
	mine[7] = 1
	sweep_ship_mines(m)
	testing.expect_value(t, ds.ships[0][0].mines, u8(0))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[3][3].mines, u8(3))
	testing.expect_value(t, ds.ships[3][3].impulse, u8(6))
	testing.expect_value(t, mine[0], u8(0))
}

@(test)
test_walk_shots :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	arm :: proc(ship: ^Ship_Record, flags, shot, team, mark: u8) {
		ship^ = {}
		ship.flags = flags
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 1
		ship.shot = shot
		ship.shot_x = 0x1000
		ship.shot_y = 0x1000
		ship.shot_level = 1
		ship.team = team
		ship.byte_34 = mark
		ship.own_side = 0
	}

	// A shot of 0 does nothing. Flag bit 7 clear on the target does nothing.
	// The shooter itself is skipped, so its own charge stays 0.
	ds.ships = {}
	ds.side_score = {}
	arm(&ds.ships[0][0], 0x80, 0, 1, 0)
	arm(&ds.ships[0][1], 0x80, 0, 2, 0)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(0))

	ds.ships = {}
	arm(&ds.ships[0][0], 0x80, 5, 1, 0)
	arm(&ds.ships[0][1], 0, 0, 2, 0)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(0))

	// A dead shooter still hits. Flag bit 7 on the target is what matters.
	// Shot 5 on top of the target becomes 3 and charges 5 * 0x41.
	ds.ships = {}
	ds.side_score = {}
	arm(&ds.ships[0][0], 0, 5, 1, 0)
	arm(&ds.ships[0][1], 0x40, 0, 2, 0)
	arm(&ds.ships[0][2], 0x80, 0, 2, 0)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][1].byte_16, u8(0))
	testing.expect_value(t, ds.ships[0][2].pending_charge, u16(5 * 0x41))
	testing.expect_value(t, ds.ships[0][2].byte_16, u8(2))
	testing.expect_value(t, ds.ships[0][0].shot, u8(3))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.side_score[0], u16(3))

	// Nonzero byte 0x34 skips a same-team target and still hits a later one.
	ds.ships = {}
	ds.side_score = {}
	arm(&ds.ships[0][0], 0x80, 5, 1, 0)
	arm(&ds.ships[0][1], 0x80, 0, 1, 1)
	arm(&ds.ships[0][2], 0x80, 0, 2, 1)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][1].byte_16, u8(0))
	testing.expect_value(t, ds.ships[0][0].shot, u8(3))
	// byte 0x34 on the target quarters the 5 * 0x41 charge.
	testing.expect_value(t, ds.ships[0][2].pending_charge, u16(81))
	testing.expect_value(t, ds.ships[0][2].byte_16, u8(2))

	// byte 0x34 clear does not skip a same-team target. Bit 1 stays clear.
	ds.ships = {}
	ds.side_score = {}
	arm(&ds.ships[0][0], 0x80, 5, 1, 0)
	arm(&ds.ships[0][1], 0x80, 0, 1, 0)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][1].byte_16, u8(0))
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(5 * 0x41))
	testing.expect_value(t, ds.ships[0][0].shot, u8(3))

	// The first hit stores shot 3. The next target is charged as shot 3.
	ds.ships = {}
	ds.side_score = {}
	arm(&ds.ships[0][0], 0x80, 5, 1, 0)
	arm(&ds.ships[0][1], 0x80, 0, 2, 0)
	arm(&ds.ships[1][0], 0x80, 0, 2, 0)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(5 * 0x41))
	testing.expect_value(t, ds.ships[1][0].pending_charge, u16(3 * 0x6D6))
	testing.expect_value(t, ds.ships[0][0].shot, u8(3))
	testing.expect_value(t, ds.side_score[0], u16(56))

	// The last slot is reached, and it can hit the first slot.
	ds.ships = {}
	ds.side_score = {}
	arm(&ds.ships[0][0], 0x80, 0, 2, 0)
	arm(&ds.ships[3][3], 0, 5, 1, 0)
	walk_shots(m)
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(5 * 0x41))
	testing.expect_value(t, ds.ships[3][3].shot, u8(3))
	testing.expect_value(t, ds.side_score[0], u16(3))
}

@(test)
test_walk_base_shots :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	arm_ship :: proc(ship: ^Ship_Record, flags, shot, team: u8, shot_y: u16) {
		ship^ = {}
		ship.flags = flags
		ship.plane = 1
		ship.shot = shot
		ship.shot_x = 0x1000
		ship.shot_y = shot_y
		ship.shot_level = 1
		ship.team = team
		ship.own_side = 0
	}

	arm_base :: proc(base: ^[0x0E]u8, team, state: u8, energy: u16) {
		base^ = {}
		base[1] = 0x00
		base[2] = 0x10
		base[3] = 0x00
		base[4] = 0x10
		base[5] = 1
		base[0x0B] = 1
		base[0x0C] = team
		base[0x0D] = state
		set_base_energy(base, energy)
	}

	// A dead ship, a shot of 0, a matching team, and a base state of 0
	// each leave the base flag clear.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	ds.local_side = 0
	ds.sound_list = 0xABCD
	arm_ship(&ds.ships[0][0], 0, 5, 1, 0x1000)
	arm_base(&ds.bases[0], 2, 1, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0))
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))

	ds.ships = {}
	ds.bases = {}
	arm_ship(&ds.ships[0][0], 0x80, 0, 1, 0x1000)
	arm_base(&ds.bases[0], 2, 1, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0))

	ds.ships = {}
	ds.bases = {}
	arm_ship(&ds.ships[0][0], 0x80, 5, 2, 0x1000)
	arm_base(&ds.bases[0], 2, 1, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0))
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))

	ds.ships = {}
	ds.bases = {}
	arm_ship(&ds.ships[0][0], 0x80, 5, 1, 0x1000)
	arm_base(&ds.bases[0], 2, 0, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0))
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1000))

	// Shot 1 is inside 0xA0, so the flag is set, and the shot stays below 4.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	arm_ship(&ds.ships[0][0], 0x80, 1, 1, 0x1000)
	arm_base(&ds.bases[0], 2, 1, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0x80))
	testing.expect_value(t, ds.ships[0][0].shot, u8(1))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1000))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.sound_list, u16(0xABCD))

	// A Y gap of 0x400 is past 0xA0 at shift 1. The flag stays clear.
	ds.ships = {}
	ds.bases = {}
	arm_ship(&ds.ships[0][0], 0x80, 5, 1, 0x1400)
	arm_base(&ds.bases[0], 2, 1, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0))
	testing.expect_value(t, ds.ships[0][0].shot, u8(5))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1000))

	// Two live bases share the shot. The first scores and loses 0x1F4.
	// The shot is then 3, so the second base only takes the flag.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	arm_ship(&ds.ships[0][0], 0x80, 5, 1, 0x1000)
	arm_base(&ds.bases[0], 2, 1, 0x1000)
	arm_base(&ds.bases[1], 2, 1, 0x1000)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[0][0], u8(0x80))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0xE0C))
	testing.expect_value(t, ds.bases[1][0], u8(0x80))
	testing.expect_value(t, base_energy(&ds.bases[1]), u16(0x1000))
	testing.expect_value(t, ds.ships[0][0].shot, u8(3))
	testing.expect_value(t, ds.side_score[0], u16(50))
	testing.expect_value(t, ds.sound_list, u16(0xABCD))

	// The last ship reaches the last base.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	arm_ship(&ds.ships[3][3], 0xC0, 5, 1, 0x1000)
	arm_base(&ds.bases[3], 2, 4, 0x200)
	walk_base_shots(m)
	testing.expect_value(t, ds.bases[3][0], u8(0x80))
	testing.expect_value(t, base_energy(&ds.bases[3]), u16(0x0C))
	testing.expect_value(t, ds.ships[3][3].shot, u8(3))
	testing.expect_value(t, ds.side_score[0], u16(50))
	testing.expect_value(t, ds.bases[0][0], u8(0))
}

@(test)
test_approach_bases :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	place_ship :: proc(ship: ^Ship_Record, flags, team: u8, y: u16) {
		ship^ = {}
		ship.flags = flags
		ship.team = team
		ship.x = 0x1000
		ship.y = y
		ship.plane = 1
		ship.own_side = 0
		ship.damage = 5
	}

	place_base :: proc(base: ^[0x0E]u8, team, state: u8, y: u16) {
		base^ = {}
		base[0] = 0x80
		base[1] = 0x00
		base[2] = 0x10
		base[3] = u8(y)
		base[4] = u8(y >> 8)
		base[5] = 1
		base[0x0C] = team
		base[0x0D] = state
		set_base_energy(base, 0x1000)
	}

	// A flag byte of 0 is not touched. Flags 0x44 have no alive bit, so
	// the same-point base does not dock, and bits 2 and 6 both end clear.
	ds.ships = {}
	ds.bases = {}
	ds.frame_count = 1
	ds.byte_a29c = 0
	ds.ships[0][0].pending_charge = 0x1111
	place_ship(&ds.ships[3][3], 0x44, 1, 0x1000)
	place_base(&ds.bases[0], 1, 4, 0x1000)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0x1111))
	testing.expect_value(t, ds.ships[3][3].flags, u8(0))
	testing.expect_value(t, ds.ships[3][3].damage, u8(5))
	testing.expect_value(t, ds.byte_a29c, u8(0))
	testing.expect_value(t, ds.bases[0][0], u8(0x80))

	// State 0 is skipped, so bits 2 and 6 clear and nothing is charged.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	place_ship(&ds.ships[0][0], 0xC4, 1, 0x1000)
	place_base(&ds.bases[0], 1, 0, 0x1000)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].damage, u8(5))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Same team, state 4, same point. Shift 0 distance 0 docks. Bit 6 was
	// clear, and distance 0 is below 0x3C, so a zero impulse becomes 0x11.
	// Frame 1 keeps transfer_base_stock to one bit.
	ds.ships = {}
	ds.bases = {}
	ds.byte_a29c = 0
	place_ship(&ds.ships[0][0], 0x80, 1, 0x1000)
	place_base(&ds.bases[0], 1, 4, 0x1000)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x84))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x11))
	testing.expect_value(t, ds.ships[0][0].damage, u8(0))
	testing.expect_value(t, ds.bases[0][0], u8(0))
	testing.expect_value(t, ds.byte_a29c, u8(4))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1000))

	// Bit 6 was already set, so the dock leaves the impulse alone and
	// keeps bit 6 because bit 2 was set again.
	ds.ships = {}
	ds.bases = {}
	ds.byte_a29c = 0
	place_ship(&ds.ships[0][0], 0xC0, 1, 0x1000)
	ds.ships[0][0].impulse = 0x22
	place_base(&ds.bases[0], 1, 4, 0x1000)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0xC4))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x22))
	testing.expect_value(t, ds.ships[0][0].damage, u8(0))

	// Same team, state 1, same point stores 0xC350 and does not set bit 2,
	// so bit 6 is cleared.
	ds.ships = {}
	ds.bases = {}
	ds.byte_a29c = 0
	place_ship(&ds.ships[0][0], 0xC4, 1, 0x1000)
	place_base(&ds.bases[0], 1, 1, 0x1000)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0xC350))
	testing.expect_value(t, ds.ships[0][0].damage, u8(5))
	testing.expect_value(t, ds.byte_a29c, u8(0))
	testing.expect_value(t, ds.bases[0][0], u8(0x80))

	// A Y gap of 0x100 is 0xFFFF at shift 0 and 0x100 at shift 4. The
	// different team takes the shift-4 path, sets the near bits, and stops
	// before the charge because 0x100 is at least 0xFA.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	place_ship(&ds.ships[0][0], 0xC0, 1, 0x1000)
	place_base(&ds.bases[0], 2, 1, 0x1100)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(1))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(0))
	testing.expect_value(t, ds.bases[0][0], u8(0x87))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0x1000))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// The same point on a different team charges 0x1F4 and scores 10.
	ds.ships = {}
	ds.bases = {}
	ds.side_score = {}
	place_ship(&ds.ships[0][0], 0xC0, 1, 0x1000)
	place_base(&ds.bases[0], 2, 1, 0x1000)
	approach_bases(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(1))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0x1F4))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(0x10))
	testing.expect_value(t, ds.bases[0][0], u8(0x87))
	testing.expect_value(t, base_energy(&ds.bases[0]), u16(0xF9C))
	testing.expect_value(t, ds.side_score[0], u16(10))
}

@(test)
test_bump_close_ships :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	// AX+2 above 0x9C4 returns before either charge.
	ds.side_score = {}
	si := Ship_Record{}
	di := Ship_Record{}
	si.flags = 0
	di.flags = 0
	si.weapons_cooldown = 5
	di.weapons_cooldown = 6
	si.energy = 0x400
	di.energy = 0x2000
	si.own_side = 0
	di.own_side = 1
	bump_close_ships(m, &si, &di, 0x9C3)
	testing.expect_value(t, si.pending_charge, u16(0))
	testing.expect_value(t, di.pending_charge, u16(0))
	testing.expect_value(t, si.weapons_cooldown, u8(5))
	testing.expect_value(t, di.weapons_cooldown, u8(6))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(0))

	// AX+2 equal to 0x9C4 scale-charges both ways and stops before the
	// weapon bytes. Flag 0 indexes table word 0x1F40. Each side scores 8.
	ds.side_score = {}
	si = {}
	di = {}
	si.own_side = 0
	di.own_side = 1
	si.weapons_cooldown = 5
	di.weapons_cooldown = 6
	bump_close_ships(m, &si, &di, 0x9C2)
	testing.expect_value(t, si.pending_charge, u16(0x30C))
	testing.expect_value(t, di.pending_charge, u16(0x30C))
	testing.expect_value(t, si.weapons_cooldown, u8(5))
	testing.expect_value(t, di.weapons_cooldown, u8(6))
	testing.expect_value(t, si.energy, u16(0))
	testing.expect_value(t, ds.side_score[0], u16(8))
	testing.expect_value(t, ds.side_score[1], u16(8))

	// Flag bytes above 0x0C make the scale calls do nothing. AX+2 above
	// 0x78 then returns before the weapon bytes and the energy drain.
	ds.side_score = {}
	si = {}
	di = {}
	si.flags = 0x80
	di.flags = 0x80
	si.weapons_cooldown = 5
	di.weapons_cooldown = 6
	si.energy = 0x400
	di.energy = 0x2000
	bump_close_ships(m, &si, &di, 0x77)
	testing.expect_value(t, si.pending_charge, u16(0))
	testing.expect_value(t, di.pending_charge, u16(0))
	testing.expect_value(t, si.weapons_cooldown, u8(5))
	testing.expect_value(t, di.weapons_cooldown, u8(6))
	testing.expect_value(t, si.damage, u8(0))
	testing.expect_value(t, di.damage, u8(0))

	// AX+2 equal to 0x78 still adds 2 to both weapon bytes. Each ship is
	// charged its own energy shifted right 3. 0x400 adds 0x80. 0x2000 adds
	// 0x400 and one damage. The weapon byte wraps.
	si = {}
	di = {}
	si.flags = 0x80
	di.flags = 0x80
	si.weapons_cooldown = 0xFE
	di.weapons_cooldown = 0xFF
	si.energy = 0x400
	di.energy = 0x2000
	bump_close_ships(m, &si, &di, 0x76)
	testing.expect_value(t, si.weapons_cooldown, u8(0))
	testing.expect_value(t, di.weapons_cooldown, u8(1))
	testing.expect_value(t, si.pending_charge, u16(0x80))
	testing.expect_value(t, si.damage, u8(0))
	testing.expect_value(t, di.pending_charge, u16(0x400))
	testing.expect_value(t, di.damage, u8(1))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Flag 0 at the same distance also scale-charges. The stored amount is
	// 5133, and the zero energy adds nothing further. Each side scores 51.
	ds.side_score = {}
	si = {}
	di = {}
	si.own_side = 0
	di.own_side = 1
	si.weapons_cooldown = 1
	di.weapons_cooldown = 2
	bump_close_ships(m, &si, &di, 0x76)
	testing.expect_value(t, si.pending_charge, u16(5133))
	testing.expect_value(t, di.pending_charge, u16(5133))
	testing.expect_value(t, si.weapons_cooldown, u8(3))
	testing.expect_value(t, di.weapons_cooldown, u8(4))
	testing.expect_value(t, ds.side_score[0], u16(51))
	testing.expect_value(t, ds.side_score[1], u16(51))

	// Flag 0x0C still indexes the table. That word is 0, so there is no
	// scale charge. The weapon add and the energy drain still run.
	ds.side_score = {}
	si = {}
	di = {}
	si.flags = 0x0C
	di.flags = 0x0C
	si.energy = 0x18
	di.energy = 0x20
	si.weapons_cooldown = 1
	di.weapons_cooldown = 2
	si.own_side = 0
	di.own_side = 1
	bump_close_ships(m, &si, &di, 0x10)
	testing.expect_value(t, si.pending_charge, u16(3))
	testing.expect_value(t, di.pending_charge, u16(4))
	testing.expect_value(t, si.weapons_cooldown, u8(3))
	testing.expect_value(t, di.weapons_cooldown, u8(4))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(0))

	// AX 0xFFFE plus 2 wraps to 0. A living flag skips the divide. The
	// weapon add and the drain still run.
	si = {}
	di = {}
	si.flags = 0x80
	di.flags = 0x80
	si.energy = 8
	di.energy = 8
	si.weapons_cooldown = 1
	di.weapons_cooldown = 1
	bump_close_ships(m, &si, &di, 0xFFFE)
	testing.expect_value(t, si.pending_charge, u16(1))
	testing.expect_value(t, di.pending_charge, u16(1))
	testing.expect_value(t, si.weapons_cooldown, u8(3))
	testing.expect_value(t, di.weapons_cooldown, u8(3))
}

clear_charge :: proc(ship: ^Ship_Record) {
	ship.pending_charge = 0
	ship.damage = 0
}
set_base_energy :: proc(base: ^[0x0E]u8, energy: u16) {
	base[8] = u8(energy)
	base[9] = u8(energy >> 8)
}

base_energy :: proc(base: ^[0x0E]u8) -> u16 {
	return u16(base[8]) | u16(base[9]) << 8
}

@(test)
test_meet_ships :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0x3B)
	a := &ds.ships[0][0]
	b := &ds.ships[0][1]

	// Pure Y gaps whose shift-3 distance is the gap itself, from the COM
	// isqrt. 0x800 is past the byte after the shift and comes back 0xFFFF.
	place :: proc(ship: ^Ship_Record, flags, team: u8, y: u16) {
		ship^ = {}
		ship.flags = flags
		ship.team = team
		ship.x = 0x1000
		ship.y = y
		ship.plane = 1
		ship.weapons_cooldown = 9
		ship.impulse = 0x16
		ship.energy = 0x18
	}

	gap := proc(m: ^Machine, si, di: u16) -> u16 {
		dist, _ := distance_if_same_plane(m, si, di, 3)
		return dist
	}

	// A zero flag byte returns before the distance. The overlap would
	// otherwise rewrite both ships.
	ds.side_score = {}
	place(a, 0, 1, 0x1000)
	place(b, 0x80, 2, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0))
	testing.expect_value(t, b.flags, u8(0x80))
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, b.weapons_cooldown, u8(9))
	testing.expect_value(t, a.pending_charge, u16(0))
	testing.expect_value(t, b.byte_16, u8(0))

	// A different plane is 0xFFFE, which is above 0x7D0.
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x1000)
	b.plane = 2
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x80))
	testing.expect_value(t, b.flags, u8(0x80))
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, a.byte_16, u8(0))

	// 0x800 and 0x7D8 are both above 0x7D0.
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x1800)
	testing.expect_value(t, gap(m, si, di), u16(0xFFFF))
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x80))
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, a.byte_16, u8(0))
	place(b, 0x80, 2, 0x17D8)
	testing.expect_value(t, gap(m, si, di), u16(0x7D8))
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x80))
	testing.expect_value(t, b.flags, u8(0x80))
	testing.expect_value(t, a.byte_16, u8(0))
	testing.expect_value(t, b.weapons_cooldown, u8(9))

	// The same team returns above 0x12C, and below that unless the team
	// is 0x20. DI's flag bits 0x44 also return. SI's bits do not.
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 1, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, b.weapons_cooldown, u8(9))
	testing.expect_value(t, a.flags, u8(0x80))
	testing.expect_value(t, a.pending_charge, u16(0))

	place(a, 0x80, 0x20, 0x1000)
	place(b, 0x44, 0x20, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, b.weapons_cooldown, u8(9))
	testing.expect_value(t, b.impulse, u8(0x16))

	place(a, 0x80, 0x20, 0x1000)
	place(b, 0x04, 0x20, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	place(b, 0x40, 0x20, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, b.weapons_cooldown, u8(9))
	testing.expect_value(t, a.flags, u8(0x80))

	// Nibble 6 sets both weapon bytes and leaves the impulse. The high
	// nibble stays. Energy 0x18 would become pending 3 if this called bump.
	place(a, 0x80, 0x20, 0x1000)
	place(b, 0x80, 0x20, 0x1000)
	a.impulse = 0xAF
	b.impulse = 0xA6
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(2))
	testing.expect_value(t, b.weapons_cooldown, u8(2))
	testing.expect_value(t, a.impulse, u8(0xAF))
	testing.expect_value(t, b.impulse, u8(0xA6))
	testing.expect_value(t, a.pending_charge, u16(0))
	testing.expect_value(t, b.pending_charge, u16(0))
	testing.expect_value(t, a.flags, u8(0x80))
	testing.expect_value(t, a.byte_16, u8(0))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// Nibble 7 is decremented twice, on DI only.
	place(a, 0xC4, 0x20, 0x1000)
	place(b, 0x80, 0x20, 0x1000)
	a.impulse = 0x17
	b.impulse = 0x17
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(2))
	testing.expect_value(t, b.weapons_cooldown, u8(2))
	testing.expect_value(t, a.impulse, u8(0x17))
	testing.expect_value(t, b.impulse, u8(0x15))
	testing.expect_value(t, a.flags, u8(0xC4))
	testing.expect_value(t, b.flags, u8(0x80))

	// 0x130 is above 0x12C. 0x128 is not, so the weapon bytes are stored
	// and the nibble falls twice.
	place(a, 0x80, 0x20, 0x1000)
	place(b, 0x80, 0x20, 0x1130)
	testing.expect_value(t, gap(m, si, di), u16(0x130))
	b.impulse = 0x0F
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, b.impulse, u8(0x0F))
	place(b, 0x80, 0x20, 0x1128)
	testing.expect_value(t, gap(m, si, di), u16(0x128))
	b.impulse = 0x0F
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(2))
	testing.expect_value(t, b.weapons_cooldown, u8(2))
	testing.expect_value(t, b.impulse, u8(0x0D))

	// Different teams at the same point. Flags 0x80 make the scale a
	// no-op. The sum is inside 0x78, so weapons add 2 and each ship is
	// charged its own energy shifted right 3. Low bits become 3.
	ds.side_score = {}
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x1000)
	a.weapons_cooldown = 1
	b.weapons_cooldown = 1
	a.own_side = 0
	b.own_side = 1
	meet_ships(m, si, di)
	testing.expect_value(t, a.weapons_cooldown, u8(3))
	testing.expect_value(t, b.weapons_cooldown, u8(3))
	testing.expect_value(t, a.pending_charge, u16(3))
	testing.expect_value(t, b.pending_charge, u16(3))
	testing.expect_value(t, a.damage, u8(0))
	testing.expect_value(t, a.flags, u8(0x83))
	testing.expect_value(t, b.flags, u8(0x83))
	testing.expect_value(t, a.byte_16, u8(0x40))
	testing.expect_value(t, b.byte_16, u8(0x40))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(0))

	// Flags already at 0x83 stay there. Byte 0x16 is still set.
	place(a, 0x83, 1, 0x1000)
	place(b, 0x83, 2, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x83))
	testing.expect_value(t, b.flags, u8(0x83))
	testing.expect_value(t, a.byte_16, u8(0x40))
	testing.expect_value(t, b.byte_16, u8(0x40))

	// Bit 7 clear sets byte 0x16 and leaves the flag byte. 0x40 is above
	// 0x0C, so the scale calls do nothing, and the weapon bytes still add 2.
	place(a, 0x40, 1, 0x1000)
	place(b, 0x40, 2, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x40))
	testing.expect_value(t, b.flags, u8(0x40))
	testing.expect_value(t, a.byte_16, u8(0x40))
	testing.expect_value(t, b.byte_16, u8(0x40))
	testing.expect_value(t, a.weapons_cooldown, u8(11))
	testing.expect_value(t, b.pending_charge, u16(3))

	// Bit 2 is outside the mask, so 0x84 becomes 0x87 rather than 0x83.
	place(a, 0x84, 1, 0x1000)
	place(b, 0x84, 2, 0x1000)
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x87))
	testing.expect_value(t, b.flags, u8(0x87))

	// A Y gap of 0x400 is low bits 1 on the full limit, and the sum is
	// above 0x78 so the weapon bytes stay. Energy above 0x9C40 does not
	// shrink the limit.
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x1400)
	a.energy = 0x9C41
	b.energy = 0x9C41
	testing.expect_value(t, gap(m, si, di), u16(0x400))
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x81))
	testing.expect_value(t, b.flags, u8(0x81))
	testing.expect_value(t, a.byte_16, u8(0x40))
	testing.expect_value(t, b.byte_16, u8(0x40))
	testing.expect_value(t, a.weapons_cooldown, u8(9))
	testing.expect_value(t, a.pending_charge, u16(0))

	// Flags that are already higher than the candidate do not fall.
	place(a, 0x83, 1, 0x1000)
	place(b, 0x83, 2, 0x1400)
	a.energy = 0x9C41
	b.energy = 0x9C41
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x83))
	testing.expect_value(t, b.flags, u8(0x83))
	testing.expect_value(t, a.byte_16, u8(0x40))

	// 0x200 is low bits 2. 0x100 is low bits 3. 0x7D0 is still inside
	// and is low bits 1.
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x1200)
	a.energy = 0x9C41
	b.energy = 0x9C41
	testing.expect_value(t, gap(m, si, di), u16(0x200))
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x82))
	testing.expect_value(t, b.flags, u8(0x82))
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x1100)
	a.energy = 0x9C41
	b.energy = 0x9C41
	testing.expect_value(t, gap(m, si, di), u16(0x100))
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x83))
	testing.expect_value(t, b.flags, u8(0x83))
	place(a, 0x80, 1, 0x1000)
	place(b, 0x80, 2, 0x17D0)
	a.energy = 0x9C41
	b.energy = 0x9C41
	testing.expect_value(t, gap(m, si, di), u16(0x7D0))
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x81))
	testing.expect_value(t, b.flags, u8(0x81))
	testing.expect_value(t, a.byte_16, u8(0x40))
	testing.expect_value(t, a.weapons_cooldown, u8(9))

	// SI can shrink DI and still be too far to touch it. SI's own energy
	// is above 0x9C40, so SI uses the full limit and becomes 0x91.
	place(a, 0x90, 1, 0x1000)
	place(b, 0x80, 2, 0x1400)
	a.energy = 0x9C41
	b.energy = 0x1000
	a.shot = 0
	b.shot = 0
	meet_ships(m, si, di)
	testing.expect_value(t, b.flags, u8(0x80))
	testing.expect_value(t, b.byte_16, u8(0))
	testing.expect_value(t, b.weapons_cooldown, u8(9))
	testing.expect_value(t, a.flags, u8(0x91))
	testing.expect_value(t, a.byte_16, u8(0x40))

	// Energy equal to 0x9C40 still shrinks. 0x400 is then outside 0x3E8,
	// so neither ship is touched. One above that energy uses the full limit.
	place(a, 0x90, 1, 0x1000)
	place(b, 0x90, 2, 0x1400)
	a.energy = 0x9C40
	b.energy = 0x9C40
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x90))
	testing.expect_value(t, b.flags, u8(0x90))
	testing.expect_value(t, a.byte_16, u8(0))
	testing.expect_value(t, b.byte_16, u8(0))
	a.energy = 0x9C41
	b.energy = 0x9C41
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x91))
	testing.expect_value(t, b.flags, u8(0x91))
	testing.expect_value(t, a.byte_16, u8(0x40))

	// Both ships shrink at 0x100. The second touch still sees bit 4, so
	// both land on low bits 2 rather than the full limit's 3.
	place(a, 0x90, 1, 0x1000)
	place(b, 0x90, 2, 0x1100)
	a.energy = 0x1000
	b.energy = 0x1000
	meet_ships(m, si, di)
	testing.expect_value(t, a.flags, u8(0x92))
	testing.expect_value(t, b.flags, u8(0x92))
	testing.expect_value(t, a.byte_16, u8(0x40))
	testing.expect_value(t, b.byte_16, u8(0x40))

	// A shot high nibble blocks the shrink. DI then takes the full limit
	// at 0x400 and becomes 0x81. Without the block it would be left alone.
	place(a, 0x90, 1, 0x1000)
	place(b, 0x80, 2, 0x1400)
	a.energy = 0x1000
	b.energy = 0x1000
	a.shot = 0x10
	b.shot = 0
	meet_ships(m, si, di)
	testing.expect_value(t, b.flags, u8(0x81))
	testing.expect_value(t, b.byte_16, u8(0x40))
	testing.expect_value(t, a.flags, u8(0x91))
	testing.expect_value(t, a.byte_16, u8(0x40))
}

@(test)
test_meet_ships_between_sides :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	clear :: proc(ds: ^DS_Segment) {
		ds.ships = {}
		ds.extra_records = {}
		ds.side_score = {}
	}

	arm :: proc(ship: ^Ship_Record, flags, team: u8) {
		ship^ = {}
		ship.flags = flags
		ship.team = team
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 1
		ship.weapons_cooldown = 9
		ship.impulse = 0x0F
		ship.energy = 0x18
	}

	// Two ships of one side overlap and are not compared. An extra record
	// at the same point is outside the walk.
	clear(ds)
	arm(&ds.ships[0][0], 0x80, 0x20)
	arm(&ds.ships[0][1], 0x80, 0x20)
	arm(&ds.extra_records[0], 0x80, 0x20)
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(9))
	testing.expect_value(t, ds.ships[0][1].weapons_cooldown, u8(9))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[0][1].impulse, u8(0x0F))
	testing.expect_value(t, ds.extra_records[0].weapons_cooldown, u8(9))
	testing.expect_value(t, ds.extra_records[0].impulse, u8(0x0F))
	testing.expect_value(t, ds.extra_records[0].flags, u8(0x80))

	// A zero flag byte skips that later ship. The next ship of the side
	// is DI, so only its impulse falls. The earlier ship is SI.
	clear(ds)
	arm(&ds.ships[0][0], 0x80, 0x20)
	arm(&ds.ships[1][0], 0, 0x20)
	arm(&ds.ships[1][1], 0x80, 0x20)
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[1][0].weapons_cooldown, u8(9))
	testing.expect_value(t, ds.ships[1][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[1][1].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[1][1].impulse, u8(0x0D))
	testing.expect_value(t, ds.ships[1][1].flags, u8(0x80))

	// DI flag bits 0x44 still refuse the meeting.
	clear(ds)
	arm(&ds.ships[0][0], 0x80, 0x20)
	arm(&ds.ships[1][0], 0x44, 0x20)
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(9))
	testing.expect_value(t, ds.ships[1][0].weapons_cooldown, u8(9))
	testing.expect_value(t, ds.ships[1][0].impulse, u8(0x0F))

	// Side 0 reaches the last ship of side 3. One meeting drops the
	// impulse from 0x0F to 0x0D.
	clear(ds)
	arm(&ds.ships[0][0], 0x80, 0x20)
	arm(&ds.ships[3][3], 0x80, 0x20)
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[3][3].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[3][3].impulse, u8(0x0D))
	testing.expect_value(t, ds.ships[3][3].flags, u8(0x80))

	// Side 1 against side 2 is the second pass. Side 0 is dead, so the
	// first pass does not write.
	clear(ds)
	arm(&ds.ships[1][0], 0x80, 0x20)
	arm(&ds.ships[2][3], 0x80, 0x20)
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[1][0].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[1][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[1][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[2][3].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[2][3].impulse, u8(0x0D))
	testing.expect_value(t, ds.ships[2][3].flags, u8(0x80))

	// Side 2 against side 3 is the third pass.
	clear(ds)
	arm(&ds.ships[2][0], 0x80, 0x20)
	arm(&ds.ships[3][0], 0x80, 0x20)
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[2][0].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[2][0].impulse, u8(0x0F))
	testing.expect_value(t, ds.ships[2][0].flags, u8(0x80))
	testing.expect_value(t, ds.ships[3][0].weapons_cooldown, u8(2))
	testing.expect_value(t, ds.ships[3][0].impulse, u8(0x0D))
	testing.expect_value(t, ds.ships[3][0].flags, u8(0x80))

	// Different teams at the same point still bump, including side 0
	// against the last ship of side 3. The scale calls do nothing.
	clear(ds)
	arm(&ds.ships[0][0], 0x80, 1)
	arm(&ds.ships[3][3], 0x80, 2)
	ds.ships[0][0].weapons_cooldown = 1
	ds.ships[3][3].weapons_cooldown = 1
	ds.ships[0][0].own_side = 0
	ds.ships[3][3].own_side = 1
	meet_ships_between_sides(m)
	testing.expect_value(t, ds.ships[0][0].flags, u8(0x83))
	testing.expect_value(t, ds.ships[3][3].flags, u8(0x83))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x40))
	testing.expect_value(t, ds.ships[3][3].byte_16, u8(0x40))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(3))
	testing.expect_value(t, ds.ships[3][3].weapons_cooldown, u8(3))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(3))
	testing.expect_value(t, ds.ships[3][3].pending_charge, u16(3))
	testing.expect_value(t, ds.side_score[0], u16(0))
	testing.expect_value(t, ds.side_score[1], u16(0))
	testing.expect_value(t, ds.ships[0][1].flags, u8(0))
	testing.expect_value(t, ds.ships[3][2].flags, u8(0))
}

@(test)
test_tend_extra_records :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	// The image count is 6. Every case sets the count itself. The first
	// ship sits on the extra record. Kind is the low two bits of flags.
	reset :: proc(ds: ^DS_Segment) {
		ds.extra_records = {}
		ds.ships = {}
		ds.side_score = {}
		ds.extra_record_count = 1
		ds.mode_bits = 0
		rec := &ds.extra_records[0]
		rec.flags = 0x80
		rec.x = 0x1000
		rec.y = 0x1000
		rec.plane = 1
		rec.energy = 6
		rec.seek_distance = 0x1111
		ds.extra_records[1].energy = 0x2222
		ds.extra_records[1].heading = 0x22
		ship := &ds.ships[0][0]
		ship.flags = 0x80
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 1
		ship.energy = 0x258
		ship.own_side = 0
	}

	// A count of 0 does not decrement and does not slew.
	reset(ds)
	ds.extra_record_count = 0
	ds.extra_records[0].energy = 5
	ds.extra_records[0].heading = 0x10
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))
	testing.expect_value(t, ds.extra_records[0].heading, u8(0x10))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))

	// Energy 0 wraps to 0xFFFF and does not refill. The ship is dead, so
	// the wrapped record does not engage. Heading 0x10 still slews to 0x11.
	reset(ds)
	ds.extra_records[0].energy = 0
	ds.extra_records[0].flags = 0
	ds.extra_records[0].heading = 0x10
	ds.ships[0][0].flags = 0
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(0xFFFF))
	testing.expect_value(t, ds.extra_records[0].flags, u8(0))
	testing.expect_value(t, ds.extra_records[0].heading, u8(0x11))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	testing.expect_value(t, ds.extra_records[1].energy, u16(0x2222))

	// Energy 1 refills. Mode bit 1 is clear, so the plane draw is skipped.
	// Ships are dead, so the new record does not engage.
	reset(ds)
	ds.extra_records[0].energy = 1
	ds.ships[0][0].flags = 0
	tend_extra_records(m)
	filled := ds.extra_records[0].flags
	testing.expect_value(t, filled == 0x80 || filled == 0x81 || filled == 0x82, true)
	testing.expect_value(t, ds.extra_records[0].energy >= 0x64, true)
	testing.expect_value(t, ds.extra_records[1].energy, u16(0x2222))
	testing.expect_value(t, ds.extra_records[1].heading, u8(0x22))

	// Two counted records both decrement and slew. The third stays.
	reset(ds)
	ds.extra_record_count = 2
	ds.ships = {}
	ds.extra_records[0].energy = 10
	ds.extra_records[0].heading = 0x10
	ds.extra_records[1].energy = 10
	ds.extra_records[1].heading = 0x10
	ds.extra_records[2].energy = 0x3333
	ds.extra_records[2].heading = 0x44
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(9))
	testing.expect_value(t, ds.extra_records[1].energy, u16(9))
	testing.expect_value(t, ds.extra_records[0].heading, u8(0x11))
	testing.expect_value(t, ds.extra_records[1].heading, u8(0x11))
	testing.expect_value(t, ds.extra_records[2].energy, u16(0x3333))
	testing.expect_value(t, ds.extra_records[2].heading, u8(0x44))

	// A dead ship and flag bits 0x44 never engage. The seek word stays.
	reset(ds)
	ds.ships[0][0].flags = 0
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))
	reset(ds)
	ds.ships[0][0].flags = 0xC4
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))

	// Kind 0 at the same point. 0x258 / 0x3C is 10. Energy 6 becomes 5,
	// then loses 3. Desired heading 8 slews its actual nibble from 0 to 2.
	reset(ds)
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0))
	testing.expect_value(t, ds.extra_records[0].heading, u8(0x82))
	testing.expect_value(t, ds.extra_records[0].energy, u16(2))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(10))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x10))
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x258))
	testing.expect_value(t, ds.side_score[0], u16(0))

	// A nonzero byte 0x34 quarters that charge. 10 becomes 2.
	reset(ds)
	ds.ships[0][0].byte_34 = 1
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(2))
	testing.expect_value(t, ds.extra_records[0].energy, u16(2))

	// Shot bit 7 with energy still at least 0x15 subtracts 0x14, then the
	// charge and the loss of 3. Start 0x20, after the decrement 0x1F.
	reset(ds)
	ds.extra_records[0].energy = 0x20
	ds.ships[0][0].shot = 0x80
	ds.ships[0][0].energy = 0
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(0x08))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x10))

	// Below 0x15 the same bit stores 1 and skips the charge.
	reset(ds)
	ds.extra_records[0].energy = 0x10
	ds.ships[0][0].shot = 0x80
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(1))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x10))

	// A Y gap of 0x100 is inside 0x15E and above 0x64, so byte 0x16 is set
	// and the charge is skipped. 0x200 is above 0x15E: the seek is stored
	// and the ship is left alone.
	reset(ds)
	ds.ships[0][0].y = 0x1100
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x100))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x10))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))
	reset(ds)
	ds.ships[0][0].y = 0x1200
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x200))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x258))
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))

	// Flag bit 4 with a clear shot high nibble does not engage. A shot
	// high nibble engages anyway.
	reset(ds)
	ds.ships[0][0].flags = 0x90
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))
	reset(ds)
	ds.ships[0][0].flags = 0x90
	ds.ships[0][0].shot = 0x10
	ds.ships[0][0].energy = 0x3C
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(1))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x10))
	testing.expect_value(t, ds.extra_records[0].energy, u16(2))

	// A different plane is 0xFFFF, so nothing is stored and the ship is
	// not charged. The heading still slews.
	reset(ds)
	ds.extra_records[0].heading = 0x10
	ds.ships[0][0].plane = 2
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	testing.expect_value(t, ds.extra_records[0].heading, u8(0x11))
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))

	// Kind 1 at the same point adds 2 to the weapon byte, including a wrap.
	// 0x56 sets the bit and does not add. 0x55 still adds.
	reset(ds)
	ds.extra_records[0].flags = 0x81
	ds.ships[0][0].weapons_cooldown = 0xFF
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(1))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x08))
	testing.expect_value(t, ds.extra_records[0].energy, u16(2))
	reset(ds)
	ds.extra_records[0].flags = 0x81
	ds.ships[0][0].y = 0x1056
	ds.ships[0][0].weapons_cooldown = 5
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x56))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(5))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x08))
	testing.expect_value(t, ds.extra_records[0].energy, u16(5))
	reset(ds)
	ds.extra_records[0].flags = 0x81
	ds.ships[0][0].y = 0x1055
	ds.ships[0][0].weapons_cooldown = 5
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x55))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(7))
	testing.expect_value(t, ds.extra_records[0].energy, u16(2))

	// Kind 2 repairs at the same point. Energy 0xBB8 qualifies. Damage
	// below 9 with energy above that does not. Damage 9 does. A gap of
	// 0x100 stores the seek and does not repair.
	reset(ds)
	ds.extra_records[0].flags = 0x82
	ds.extra_records[0].energy = 50
	ds.ships[0][0].energy = 0xBB8
	ds.ships[0][0].damage = 5
	ds.ships[0][0].weapons_cooldown = 0x20
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x88B8))
	testing.expect_value(t, ds.ships[0][0].torpedoes, u8(0x14))
	testing.expect_value(t, ds.ships[0][0].invisibility, u8(0x63))
	testing.expect_value(t, ds.ships[0][0].byte_2a, u8(8))
	testing.expect_value(t, ds.ships[0][0].damage, u8(0))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(0x0C))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))
	testing.expect_value(t, ds.extra_records[0].energy, u16(1))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0))
	reset(ds)
	ds.extra_records[0].flags = 0x82
	ds.extra_records[0].energy = 50
	ds.ships[0][0].energy = 0xBB9
	ds.ships[0][0].damage = 8
	ds.ships[0][0].weapons_cooldown = 0x20
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].energy, u16(0xBB9))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(0x20))
	testing.expect_value(t, ds.extra_records[0].energy, u16(49))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	reset(ds)
	ds.extra_records[0].flags = 0x82
	ds.extra_records[0].energy = 50
	ds.ships[0][0].energy = 0xBB9
	ds.ships[0][0].damage = 9
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x88B8))
	testing.expect_value(t, ds.ships[0][0].damage, u8(0))
	testing.expect_value(t, ds.extra_records[0].energy, u16(1))
	reset(ds)
	ds.extra_records[0].flags = 0x82
	ds.extra_records[0].energy = 50
	ds.ships[0][0].energy = 0xBB8
	ds.ships[0][0].y = 0x1100
	ds.ships[0][0].torpedoes = 3
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x100))
	testing.expect_value(t, ds.ships[0][0].energy, u16(0xBB8))
	testing.expect_value(t, ds.ships[0][0].torpedoes, u8(3))
	testing.expect_value(t, ds.extra_records[0].energy, u16(49))

	// Kind 3 repairs when flag bit 4 is clear. Bit 4 alone skips it. A
	// shot high nibble engages past that bit.
	reset(ds)
	ds.extra_records[0].flags = 0x83
	ds.extra_records[0].energy = 40
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x88B8))
	testing.expect_value(t, ds.ships[0][0].torpedoes, u8(0x14))
	testing.expect_value(t, ds.extra_records[0].energy, u16(1))
	reset(ds)
	ds.extra_records[0].flags = 0x83
	ds.ships[0][0].flags = 0x90
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x258))
	testing.expect_value(t, ds.extra_records[0].seek_distance, u16(0x1111))
	reset(ds)
	ds.extra_records[0].flags = 0x83
	ds.ships[0][0].flags = 0x90
	ds.ships[0][0].shot = 0x20
	tend_extra_records(m)
	testing.expect_value(t, ds.ships[0][0].energy, u16(0x88B8))
	testing.expect_value(t, ds.extra_records[0].energy, u16(1))

	// Both ships share the extra energy. 8 becomes 7, the first loss of 3
	// leaves 4, and 4 does not lose another 3.
	reset(ds)
	ds.extra_records[0].energy = 8
	ds.ships[0][0].energy = 0
	ds.ships[0][1].flags = 0x80
	ds.ships[0][1].x = 0x1000
	ds.ships[0][1].y = 0x1000
	ds.ships[0][1].plane = 1
	tend_extra_records(m)
	testing.expect_value(t, ds.extra_records[0].energy, u16(4))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0x10))
	testing.expect_value(t, ds.ships[0][1].byte_16, u8(0x10))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))

	// The sixteenth ship is reached. The first ship is dead.
	reset(ds)
	ds.extra_records[0].flags = 0x81
	ds.ships[0][0].flags = 0
	last := &ds.ships[3][3]
	last.flags = 0x80
	last.x = 0x1000
	last.y = 0x1000
	last.plane = 1
	last.weapons_cooldown = 4
	tend_extra_records(m)
	testing.expect_value(t, last.weapons_cooldown, u8(6))
	testing.expect_value(t, last.byte_16, u8(0x08))
	testing.expect_value(t, ds.ships[0][0].weapons_cooldown, u8(0))
	testing.expect_value(t, ds.ships[0][0].byte_16, u8(0))
}

@(test)
test_ignore_planet_kind :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	testing.expect_value(t, m.cs[0x333B], u8(0xC3))

	// Nibble order. Nibbles 4 and 5 are not in address order.
	table := [16]u16{
		0x333C, 0x3352, 0x3387, 0x33F4,
		0x344A, 0x341C, 0x347B, 0x3583,
		0x333B, 0x333B, 0x35D4, 0x35D8,
		0x35DC, 0x35E0, 0x35FD, 0x3685,
	}
	for i in 0 ..< 16 {
		lo := m.cs[0x331B + i * 2]
		hi := m.cs[0x331B + i * 2 + 1]
		testing.expect_value(t, u16(lo) | u16(hi) << 8, table[i])
	}
	ignore_planet_kind()
}

@(test)
test_charge_planet_distance :: proc(t: ^testing.T) {
	ship: Ship_Record
	ship.energy = 0x1111
	ship.pending_charge = 0
	ship.damage = 0

	charge_planet_distance(&ship, 0x65)
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.energy, u16(0x1111))

	// (0x8C - 0x64) * 2 + 0x32 = 0x82.
	charge_planet_distance(&ship, 0x64)
	testing.expect_value(t, ship.pending_charge, u16(0x82))
	testing.expect_value(t, ship.damage, u8(0))

	ship.pending_charge = 0
	charge_planet_distance(&ship, 0)
	testing.expect_value(t, ship.pending_charge, u16(0x14A))

	ship.pending_charge = 0
	ship.byte_34 = 1
	charge_planet_distance(&ship, 0)
	testing.expect_value(t, ship.pending_charge, u16(0x52))

	ship.pending_charge = 0
	ship.byte_34 = 0
	ship.flags = 0x20
	ship.shot = 0
	charge_planet_distance(&ship, 0)
	testing.expect_value(t, ship.pending_charge, u16(0x6E))
	testing.expect_value(t, ship.energy, u16(0x1111))
}

@(test)
test_charge_invisibility :: proc(t: ^testing.T) {
	ship: Ship_Record
	planet: [11]u8

	ship.impulse = 0x12
	ship.invisibility = 1
	planet[6] = 0x22
	planet[9] = 3
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(1))
	testing.expect_value(t, planet[9], u8(3))
	testing.expect_value(t, planet[6], u8(0x22))

	ship.impulse = 0x01
	ship.seek = 0x10
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(1))
	testing.expect_value(t, ship.seek, u8(0x10))

	ship.seek = 0x0F
	ship.invisibility = 0
	planet[9] = 0
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(0x14))
	testing.expect_value(t, planet[9], u8(1))
	testing.expect_value(t, planet[6], u8(0x22))
	testing.expect_value(t, ship.seek, u8(0x0F))

	// 0x4F + 0x14 is 0x63, so the cap path runs and byte 9 is not incremented.
	ship.invisibility = 0x4F
	planet[9] = 4
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(0x14))
	testing.expect_value(t, ship.seek, u8(0x80))

	ship.seek = 0
	ship.invisibility = 0x50
	planet[9] = 7
	planet[6] = 1
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(0x14))

	// 0x4E + 0x14 is 0x62. Byte 9 reaches 0x0A and the tail still runs.
	ship.seek = 0x01
	ship.invisibility = 0x4E
	planet[9] = 9
	planet[6] = 1
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(0x62))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(0x14))
	testing.expect_value(t, ship.seek, u8(0x80))

	// The add wraps. 0x04 is below 0x63. Byte 9 wraps to 0 and that is
	// still below 0x0A, so the tail does not run.
	ship.seek = 2
	ship.invisibility = 0xF0
	planet[9] = 0xFF
	planet[6] = 9
	charge_invisibility(&ship, &planet)
	testing.expect_value(t, ship.invisibility, u8(0x04))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(9))
	testing.expect_value(t, ship.seek, u8(2))
}

@(test)
test_stock_torpedoes :: proc(t: ^testing.T) {
	ship: Ship_Record
	planet: [11]u8

	ship.impulse = 0x13
	ship.torpedoes = 1
	ship.seek = 0x22
	planet[6] = 4
	planet[9] = 2
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(1))
	testing.expect_value(t, ship.seek, u8(0x22))
	testing.expect_value(t, planet[9], u8(2))
	testing.expect_value(t, planet[6], u8(4))

	ship.impulse = 0x02
	ship.seek = 0x10
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(1))
	testing.expect_value(t, ship.seek, u8(0x10))

	ship.seek = 0
	ship.torpedoes = 9
	planet[9] = 0
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, planet[9], u8(1))
	testing.expect_value(t, planet[6], u8(4))
	testing.expect_value(t, ship.seek, u8(0))

	ship.torpedoes = 9
	planet[9] = 0x0E
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(0x1E))
	testing.expect_value(t, ship.seek, u8(0x80))

	ship.seek = 1
	ship.torpedoes = 0x0A
	planet[9] = 3
	planet[6] = 1
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(0x1E))
	testing.expect_value(t, ship.seek, u8(0x80))

	ship.seek = 0
	ship.torpedoes = 0x0B
	planet[9] = 0xFF
	planet[6] = 2
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(0x0B))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(0x1E))

	// Below 0x0A, a wrapped byte 9 is still below 0x0F.
	ship.seek = 4
	ship.torpedoes = 2
	planet[9] = 0xFF
	planet[6] = 8
	stock_torpedoes(&ship, &planet)
	testing.expect_value(t, ship.torpedoes, u8(3))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(8))
	testing.expect_value(t, ship.seek, u8(4))
}

@(test)
test_raise_byte_2a :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	planet: [11]u8
	base := u16(offset_of(DS_Segment, ships))
	first := &ds.ships[0][0]
	second := &ds.ships[0][1]
	third := &ds.ships[0][2]

	first.impulse = 4
	first.byte_2a = 1
	first.seek = 0x11
	planet[6] = 2
	raise_byte_2a(m, first, &planet)
	testing.expect_value(t, first.byte_2a, u8(1))
	testing.expect_value(t, first.seek, u8(0x11))
	testing.expect_value(t, planet[6], u8(2))

	first.impulse = 0x13
	first.byte_2a = 7
	first.seek = 0
	second.byte_2a = 1
	second.seek = 0x22
	first.formation = base + 0x3B
	raise_byte_2a(m, first, &planet)
	testing.expect_value(t, first.byte_2a, u8(8))
	testing.expect_value(t, first.seek, u8(0x80))
	testing.expect_value(t, second.byte_2a, u8(1))
	testing.expect_value(t, second.seek, u8(0x22))
	testing.expect_value(t, planet[6], u8(0x21))

	first.byte_2a = 8
	first.seek = 0
	second.byte_2a = 9
	second.formation = base + 0x76
	third.byte_2a = 0
	third.seek = 5
	planet[6] = 1
	raise_byte_2a(m, first, &planet)
	testing.expect_value(t, first.byte_2a, u8(8))
	testing.expect_value(t, second.byte_2a, u8(9))
	testing.expect_value(t, third.byte_2a, u8(8))
	testing.expect_value(t, third.seek, u8(5))
	testing.expect_value(t, first.seek, u8(0x80))
	testing.expect_value(t, planet[6], u8(0x21))

	first.byte_2a = 9
	first.formation = 0
	first.seek = 0
	planet[6] = 0
	raise_byte_2a(m, first, &planet)
	testing.expect_value(t, first.byte_2a, u8(9))
	testing.expect_value(t, first.seek, u8(0x80))
	testing.expect_value(t, planet[6], u8(0x21))
}

@(test)
test_copy_base_position :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	planet: [11]u8
	base := &ds.bases[0]
	base[1] = 0x34
	base[2] = 0x12
	base[3] = 0x78
	base[4] = 0x56
	base[5] = 3
	planet[1] = 0x11
	planet[3] = 0x22
	planet[6] = 1
	ship := &ds.ships[0][0]
	next := &ds.ships[0][1]
	other := &ds.ships[0][2]
	ship.x = 1
	ship.y = 2
	ship.plane = 9
	next.x = 4
	next.y = 5
	next.plane = 6
	other.x = 7
	other.y = 8
	other.plane = 9

	ship.seek = 0x01
	copy_base_position(m, ship, &planet, base)
	testing.expect_value(t, ship.x, u16(1))
	testing.expect_value(t, planet[6], u8(1))

	ship.seek = 0x10
	copy_base_position(m, ship, &planet, base)
	testing.expect_value(t, ship.x, u16(1))
	testing.expect_value(t, planet[6], u8(1))

	ship.seek = 0x04
	ship.formation = u16(offset_of(DS_Segment, ships)) + 0x3B
	next.seek = 0x1B
	next.formation = 0
	copy_base_position(m, ship, &planet, base)
	testing.expect_value(t, ship.x, u16(0x1234))
	testing.expect_value(t, ship.y, u16(0x5678))
	testing.expect_value(t, ship.plane, u8(3))
	testing.expect_value(t, ship.seek, u8(0x04))
	testing.expect_value(t, next.x, u16(0x1234))
	testing.expect_value(t, next.y, u16(0x5678))
	testing.expect_value(t, next.plane, u8(3))
	testing.expect_value(t, next.seek, u8(0x1B))
	testing.expect_value(t, other.x, u16(7))
	testing.expect_value(t, planet[6], u8(0x0F))
	testing.expect_value(t, planet[1], u8(0x11))
}

@(test)
test_set_linked_plane :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	planet: [11]u8
	ship := &ds.ships[0][0]
	next := &ds.ships[0][1]
	other := &ds.ships[0][2]
	ship.formation = u16(offset_of(DS_Segment, ships)) + 0x3B
	next.formation = 0
	ship.plane = 9
	next.plane = 8
	next.seek = 0x22
	other.plane = 7
	planet[6] = 1

	ship.seek = 0x10
	set_linked_plane_0(m, ship, &planet)
	testing.expect_value(t, ship.plane, u8(9))
	testing.expect_value(t, ship.seek, u8(0x10))
	testing.expect_value(t, next.plane, u8(8))
	testing.expect_value(t, planet[6], u8(1))

	ship.seek = 0
	set_linked_plane_0(m, ship, &planet)
	testing.expect_value(t, ship.plane, u8(0))
	testing.expect_value(t, next.plane, u8(0))
	testing.expect_value(t, other.plane, u8(7))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, next.seek, u8(0x22))
	testing.expect_value(t, planet[6], u8(5))

	ship.seek = 0
	ship.plane = 9
	next.plane = 8
	set_linked_plane_1(m, ship, &planet)
	testing.expect_value(t, ship.plane, u8(1))
	testing.expect_value(t, next.plane, u8(1))

	ship.seek = 0
	set_linked_plane_2(m, ship, &planet)
	testing.expect_value(t, ship.plane, u8(2))
	testing.expect_value(t, next.plane, u8(2))

	ship.seek = 0
	set_linked_plane_3(m, ship, &planet)
	testing.expect_value(t, ship.plane, u8(3))
	testing.expect_value(t, next.plane, u8(3))
	testing.expect_value(t, other.plane, u8(7))
}

@(test)
test_charge_planet_scatter :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	planet: [11]u8
	planet[1] = 0x11
	planet[2] = 0x11
	planet[3] = 0x22
	planet[4] = 0x22
	ship := &ds.ships[0][0]
	next := &ds.ships[0][1]
	ship.x = 1
	ship.y = 2
	next.x = 3
	next.y = 4
	ship.formation = u16(offset_of(DS_Segment, ships)) + 0x3B

	charge_planet_scatter(m, ship, &planet, 0x51)
	testing.expect_value(t, ship.pending_charge, u16(0x184))
	testing.expect_value(t, ship.x, u16(1))
	testing.expect_value(t, ship.y, u16(2))
	testing.expect_value(t, next.x, u16(3))

	ship.pending_charge = 0
	charge_planet_scatter(m, ship, &planet, 0x50)
	testing.expect_value(t, ship.pending_charge, u16(0x186))
	testing.expect_value(t, ship.y, u16(0x3333))
	testing.expect_value(t, ship.x, u16(0x2071))
	testing.expect_value(t, next.y, u16(0x3333))
	testing.expect_value(t, next.x, u16(0x2071))
	testing.expect_value(t, planet[1], u8(0x11))
	testing.expect_value(t, planet[3], u8(0x22))

	ship.pending_charge = 0
	ship.x = 1
	charge_planet_scatter(m, ship, &planet, 0x0100)
	testing.expect_value(t, ship.pending_charge, u16(0x226))
	testing.expect_value(t, ship.x, u16(1))

	ship.pending_charge = 0
	charge_planet_scatter(m, ship, &planet, 0x00FF)
	testing.expect_value(t, ship.pending_charge, u16(0x228))
	testing.expect_value(t, ship.x, u16(1))

	ship.pending_charge = 0
	ship.byte_34 = 1
	charge_planet_scatter(m, ship, &planet, 0x50)
	testing.expect_value(t, ship.pending_charge, u16(0x61))
}

@(test)
test_grant_planet_energy :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ship := &ds.ships[0][0]
	planet: [11]u8

	ship.impulse = 4
	ship.energy = 10
	planet[9] = 3
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(10))
	testing.expect_value(t, planet[9], u8(3))

	ship.impulse = 0
	ship.seek = 0x10
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(10))
	testing.expect_value(t, planet[9], u8(3))

	ship.seek = 0
	ship.energy = 0
	ship.damage = 2
	planet[9] = 0
	planet[6] = 1
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x3E8))
	testing.expect_value(t, ship.damage, u8(2))
	testing.expect_value(t, planet[9], u8(1))
	testing.expect_value(t, planet[6], u8(1))
	testing.expect_value(t, ds.rng_seed, u16(0))

	ship.energy = 0
	ship.formation = 1
	ship.damage = 5
	planet[9] = 0
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x6D6))
	testing.expect_value(t, ship.damage, u8(2))

	ship.formation = 0
	ship.energy = 0xFFFF
	ship.damage = 3
	planet[9] = 0
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x03E7))
	testing.expect_value(t, ship.damage, u8(0))

	ship.energy = 0x7148
	planet[9] = 0
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x7468))

	ship.energy = 0x7147
	planet[9] = 0
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x752F))

	ship.energy = 0xC2BA
	planet[9] = 0
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0xC350))

	ship.energy = 0
	ship.seek = 0x01
	planet[9] = 0x13
	planet[6] = 4
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x3E8))
	testing.expect_value(t, planet[9], u8(4))
	testing.expect_value(t, planet[6], u8(0x1E))
	testing.expect_value(t, ship.seek, u8(0x81))
	testing.expect_value(t, ds.rng_seed, u16(0xC07B))

	ds.rng_seed = 0
	ship.seek = 0
	ship.energy = 0
	planet[9] = 0xFF
	planet[6] = 6
	grant_planet_energy(m, ship, &planet)
	testing.expect_value(t, ship.energy, u16(0x3E8))
	testing.expect_value(t, planet[9], u8(0))
	testing.expect_value(t, planet[6], u8(6))
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ds.rng_seed, u16(0))
}

@(test)
test_balance_planet_energy :: proc(t: ^testing.T) {
	ship: Ship_Record
	planet: [11]u8
	base: [0x0E]u8

	ship.impulse = 2
	ship.energy = 1
	planet[9] = 4
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(1))
	testing.expect_value(t, planet[9], u8(4))

	ship.impulse = 0
	ship.seek = 0x10
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(1))
	testing.expect_value(t, planet[9], u8(4))

	ship.seek = 0
	ship.energy = 0x2710
	planet[9] = 0
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x2710))
	testing.expect_value(t, planet[9], u8(0))

	ship.energy = 0
	planet[9] = 5
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x3E8))
	testing.expect_value(t, planet[9], u8(4))
	testing.expect_value(t, base[0x0D], u8(0))

	// Above 0x2710 the low path is reached only through get-mine bit 0.
	// Equal 0xAFC8 still adds. One above skips the add.
	ship.get_mine = 1
	ship.energy = 0xAFC8
	planet[9] = 5
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0xB3B0))
	testing.expect_value(t, planet[9], u8(4))

	ship.energy = 0xAFC9
	planet[9] = 5
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0xAFC9))
	testing.expect_value(t, planet[9], u8(5))

	ship.get_mine = 0
	ship.energy = 0x2710
	planet[9] = 1
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x2AF8))
	testing.expect_value(t, planet[9], u8(0))

	ship.energy = 0x5000
	ship.get_mine = 1
	planet[9] = 3
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x53E8))
	testing.expect_value(t, planet[9], u8(2))

	ship.get_mine = 0
	ship.energy = 0x2EDF
	planet[9] = 6
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x2EDF))
	testing.expect_value(t, planet[9], u8(6))

	ship.energy = 0x2EE0
	planet[9] = 1
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x2AF8))
	testing.expect_value(t, planet[9], u8(2))

	ship.energy = 0x2EE0
	planet[9] = 0xFA
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x2EE0))
	testing.expect_value(t, planet[9], u8(0xFA))
	testing.expect_value(t, base[0x0D], u8(4))
	testing.expect_value(t, base[7], u8(0x7D))
	testing.expect_value(t, base[8], u8(0xA8))
	testing.expect_value(t, base[9], u8(0x61))

	// 0xFA * 0x64 = 0x62D4, and the state is now 4, so a second call
	// with a fresh base isolates the 0x7D boundary.
	base = {}
	planet[0] = 0xA0
	planet[1] = 0x11
	planet[2] = 0x11
	planet[3] = 0x22
	planet[4] = 0x22
	planet[9] = 0x7D
	base[1] = 0x33
	base[2] = 0x33
	base[3] = 0x44
	base[4] = 0x44
	ship.energy = 0x2711
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, ship.energy, u16(0x2711))
	testing.expect_value(t, planet[9], u8(0x7D))
	testing.expect_value(t, planet[0], u8(0xAF))
	testing.expect_value(t, planet[1], u8(0x33))
	testing.expect_value(t, planet[2], u8(0x33))
	testing.expect_value(t, planet[3], u8(0x44))
	testing.expect_value(t, planet[4], u8(0x44))
	testing.expect_value(t, base[1], u8(0x11))
	testing.expect_value(t, base[2], u8(0x11))
	testing.expect_value(t, base[3], u8(0x22))
	testing.expect_value(t, base[4], u8(0x22))
	testing.expect_value(t, base[8], u8(0xD4))
	testing.expect_value(t, base[9], u8(0x30))
	testing.expect_value(t, base[7], u8(0x3E))
	testing.expect_value(t, base[0x0D], u8(4))

	base = {}
	planet[9] = 0x7C
	planet[0] = 0
	ship.energy = 0x2711
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, planet[9], u8(0x7C))
	testing.expect_value(t, planet[0], u8(0))
	testing.expect_value(t, base[0x0D], u8(0))

	base[0x0D] = 1
	planet[9] = 0x7D
	balance_planet_energy(&ship, &planet, &base)
	testing.expect_value(t, base[0x0D], u8(1))
	testing.expect_value(t, base[8], u8(0))
	testing.expect_value(t, planet[0], u8(0))
}

@(test)
test_renew_ship :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ds.mode_bits = 0
	si := u16(offset_of(DS_Segment, planets))
	planet := &ds.planets[0][0]
	ship := &ds.ships[0][0]

	ship.impulse = 3
	ship.energy = 1
	ship.invisibility = 1
	renew_ship(m, ship, si)
	testing.expect_value(t, ship.invisibility, u8(1))
	testing.expect_value(t, ship.energy, u16(1))

	ship.impulse = 0
	ship.seek = 0x10
	renew_ship(m, ship, si)
	testing.expect_value(t, ship.invisibility, u8(1))

	ship.seek = 0
	ship.energy = 0x7D1
	renew_ship(m, ship, si)
	testing.expect_value(t, ship.energy, u16(0x7D1))
	testing.expect_value(t, ship.invisibility, u8(1))

	// Frame 0, seed 0 draws 0xC07B. The low 2 bits are nonzero, so the
	// planet is not replaced.
	ship.energy = 0x7D0
	ship.damage = 4
	ship.torpedoes = 1
	ship.byte_2a = 1
	ship.weapons_cooldown = 0x20
	ship.invisibility = 0
	planet[1] = 0x11
	planet[2] = 0x11
	planet[6] = 1
	planet[8] = 0x22
	planet[0x0A] = 0x33
	renew_ship(m, ship, si)
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ship.energy, u16(0x7530))
	testing.expect_value(t, ship.torpedoes, u8(0x0A))
	testing.expect_value(t, ship.byte_2a, u8(9))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	testing.expect_value(t, planet[6], u8(0x3C))
	testing.expect_value(t, planet[8], u8(0x22))
	testing.expect_value(t, planet[0x0A], u8(0x33))
	testing.expect_value(t, planet[1], u8(0x11))
	testing.expect_value(t, ds.rng_seed, u16(0xC07B))

	// Seed 0x400 draws 0xC1B8. The low 2 bits are zero, so the planet
	// is placed again and then marked empty of a team.
	ds.rng_seed = 0x400
	ds.frame_count = 0
	ship.energy = 0
	ship.seek = 0
	ship.impulse = 0
	ship.weapons_cooldown = 0
	planet[1] = 1
	planet[2] = 0
	renew_ship(m, ship, si)
	px := u16(planet[1]) | u16(planet[2]) << 8
	py := u16(planet[3]) | u16(planet[4]) << 8
	testing.expect(t, px >= 0x1F4 && px <= 0x3E0C)
	testing.expect(t, py >= 0x1F4 && py <= 0x3E0C)
	testing.expect_value(t, planet[6], u8(0x0A))
	testing.expect_value(t, planet[8], u8(0))
	testing.expect_value(t, planet[0x0A], u8(0xFF))
	testing.expect_value(t, ship.energy, u16(0x7530))
}

@(test)
test_dispatch_planet_kind :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ds.frame_count = 0
	si := u16(offset_of(DS_Segment, planets))
	planet := &ds.planets[0][0]
	ship := &ds.ships[0][0]
	next := &ds.ships[0][1]
	other := &ds.ships[0][2]
	base := &ds.bases[0]
	form := u16(offset_of(DS_Segment, ships)) + 0x3B
	next.formation = 0
	other.x = 7
	other.y = 8
	other.byte_29 = 0x55

	// Impulse 3, seek bit 4, and any other low 5 bits return before
	// the draw. Seed 0x1800 would add energy if the gate failed.
	ship.impulse = 3
	ship.seek = 0
	ship.energy = 0x1111
	planet[6] = 7
	ds.rng_seed = 0x1800
	m.ds[add16(si, 0x0E)] = 0xCD
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x1111))
	testing.expect_value(t, planet[6], u8(7))
	testing.expect_value(t, ds.rng_seed, u16(0x1800))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0xCD))

	ship.impulse = 0
	ship.seek = 0x10
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x1111))
	testing.expect_value(t, ds.rng_seed, u16(0x1800))

	ship.seek = 0x0B
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.seek, u8(0x0B))
	testing.expect_value(t, ds.rng_seed, u16(0x1800))

	// Nibble 1. Energy 0 adds to 0x2710. That sum is at most 0x2EE0
	// and its bit 4 is set, so the ship is repaired. SI+0x0E, the
	// next packed record's Y low byte, is cleared first.
	ship.seek = 0
	ship.energy = 0
	ship.invisibility = 4
	ship.torpedoes = 2
	ship.byte_2a = 3
	ship.byte_29 = 2
	ship.damage = 5
	ship.weapons_cooldown = 0x20
	ship.formation = 0
	planet[6] = 1
	m.ds[add16(si, 0x0E)] = 0xCD
	m.ds[add16(si, 0x0F)] = 0xAB
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x88B8))
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ship.torpedoes, u8(0x0F))
	testing.expect_value(t, ship.byte_2a, u8(8))
	testing.expect_value(t, ship.byte_29, u8(1))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, planet[6], u8(0x19))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0))
	testing.expect_value(t, m.ds[add16(si, 0x0F)], u8(0xAB))
	testing.expect_value(t, ds.rng_seed, u16(0xC071))

	// 0x10 + 0x2710 = 0x2720. Bit 4 is clear, so the added energy stays.
	ship.seek = 0
	ship.energy = 0x10
	ship.invisibility = 4
	ship.torpedoes = 2
	ship.byte_2a = 3
	ship.byte_29 = 2
	ship.damage = 5
	ship.weapons_cooldown = 0x20
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x2720))
	testing.expect_value(t, ship.invisibility, u8(4))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.byte_2a, u8(3))
	testing.expect_value(t, ship.byte_29, u8(2))
	testing.expect_value(t, ship.damage, u8(5))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x20))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0))

	// 0x7CF + 0x2710 = 0x2EDF. That is at most 0x2EE0 and bit 4 is
	// set, so the ship is repaired and weapons are capped.
	ship.seek = 0
	ship.energy = 0x7CF
	ship.invisibility = 4
	ship.torpedoes = 2
	ship.byte_2a = 3
	ship.byte_29 = 0x22
	ship.damage = 5
	ship.weapons_cooldown = 0x20
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x88B8))
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ship.torpedoes, u8(0x0F))
	testing.expect_value(t, ship.byte_2a, u8(8))
	testing.expect_value(t, ship.byte_29, u8(1))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0))

	// 0x7D0 lands on 0x2EE0. Equal is not above, and bit 4 is clear.
	ship.seek = 0x0A
	ship.energy = 0x7D0
	ship.invisibility = 4
	ship.weapons_cooldown = 0x20
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x2EE0))
	testing.expect_value(t, ship.invisibility, u8(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x20))
	testing.expect_value(t, ship.seek, u8(0x80))

	// 0x7D1 lands on 0x2EE1, which stays.
	ship.seek = 0
	ship.energy = 0x7D1
	ship.invisibility = 4
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x2EE1))
	testing.expect_value(t, ship.invisibility, u8(4))

	// 0x9C3F lands on 0xC34F, just below the clamp.
	ship.seek = 0
	ship.energy = 0x9C3F
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0xC34F))

	// 0xA000 lands on 0xC710 and clamps. The repair stores do not run.
	ship.seek = 0
	ship.energy = 0xA000
	ship.invisibility = 4
	ship.weapons_cooldown = 0x20
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0xC350))
	testing.expect_value(t, ship.invisibility, u8(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x20))

	// 0xD900 + 0x2710 wraps to 0x0010, and bit 4 repairs.
	ship.seek = 0
	ship.energy = 0xD900
	ship.invisibility = 1
	ship.damage = 9
	ship.weapons_cooldown = 0x20
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x88B8))
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ship.damage, u8(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))

	// 0xD910 + 0x2710 wraps to 0x0020. Bit 4 is clear, so it stays.
	ship.seek = 0
	ship.energy = 0xD910
	ship.invisibility = 4
	ship.weapons_cooldown = 0x20
	ds.rng_seed = 0x1800
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x0020))
	testing.expect_value(t, ship.invisibility, u8(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x20))

	// Nibble 5. Torpedoes of 0x0A become 0x14. Seek 0x8A is allowed
	// and the tail replaces it. SI+0x0E is left alone.
	ship.seek = 0x8A
	ship.impulse = 2
	ship.energy = 5
	ship.torpedoes = 0x0A
	planet[6] = 1
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x1600
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.torpedoes, u8(0x14))
	testing.expect_value(t, ship.energy, u16(5))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, planet[6], u8(0x19))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0xCD))
	testing.expect_value(t, ds.rng_seed, u16(0x41B5))

	// Torpedoes above 0x0A fall into the energy add. 0x10 keeps the
	// sum, so the torpedo count is not replaced by the repair.
	ship.seek = 0
	ship.energy = 0x10
	ship.torpedoes = 0x0B
	ship.invisibility = 4
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x1600
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.torpedoes, u8(0x0B))
	testing.expect_value(t, ship.energy, u16(0x2720))
	testing.expect_value(t, ship.invisibility, u8(4))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0))

	// Nibble 9. Invisibility of 0x5A becomes 0x63.
	ship.seek = 0
	ship.energy = 7
	ship.invisibility = 0x5A
	planet[6] = 1
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x0600
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ship.energy, u16(7))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0xCD))
	testing.expect_value(t, planet[6], u8(0x19))
	testing.expect_value(t, ds.rng_seed, u16(0x4079))

	// Invisibility above 0x5A falls into the energy add.
	ship.seek = 0
	ship.energy = 0x10
	ship.invisibility = 0x5B
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x0600
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.invisibility, u8(0x5B))
	testing.expect_value(t, ship.energy, u16(0x2720))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0))

	// Nibble 0. A base state other than 4 takes the energy path and
	// does not stock ships or retune the sound list.
	ship.seek = 0
	ship.energy = 0x10
	base[0x0D] = 0
	base[0x0A] = 5
	base[0x0B] = 0
	ds.local_side = 0
	ds.sound_list = 0x1111
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x1A00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.energy, u16(0x2720))
	testing.expect_value(t, base[0x0A], u8(5))
	testing.expect_value(t, base[0x0D], u8(0))
	testing.expect_value(t, ds.sound_list, u16(0x1111))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0))
	testing.expect_value(t, ds.rng_seed, u16(0x41B0))

	// State 4 increments ships and, on a matching side, stores 0x00F8.
	// Energy and SI+0x0E stay.
	ship.seek = 0
	ship.energy = 3
	base[0x0D] = 4
	base[0x0A] = 5
	base[0x0B] = 1
	ds.local_side = 1
	ds.sound_list = 0x1111
	planet[6] = 1
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x1A00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, base[0x0A], u8(6))
	testing.expect_value(t, ds.sound_list, u16(0x00F8))
	testing.expect_value(t, ship.energy, u16(3))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, planet[6], u8(0x19))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0xCD))

	// The ship count wraps, and a different side leaves the sound list.
	ship.seek = 0
	ship.energy = 3
	base[0x0A] = 0xFF
	base[0x0B] = 1
	ds.local_side = 0
	ds.sound_list = 0x2222
	ds.rng_seed = 0x1A00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, base[0x0A], u8(0))
	testing.expect_value(t, ds.sound_list, u16(0x2222))
	testing.expect_value(t, ship.energy, u16(3))

	// Nibble 8 with seek 0 tail-jumps into copy_base_position. Lifetime
	// becomes 0x0F there, and seek is not rewritten.
	ship.seek = 0
	ship.energy = 9
	ship.x = 1
	ship.y = 2
	ship.plane = 9
	ship.formation = form
	next.x = 4
	next.y = 5
	next.plane = 6
	next.seek = 0x22
	base[1] = 0x34
	base[2] = 0x12
	base[3] = 0x78
	base[4] = 0x56
	base[5] = 3
	planet[6] = 1
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x0400
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.x, u16(0x1234))
	testing.expect_value(t, ship.y, u16(0x5678))
	testing.expect_value(t, ship.plane, u8(3))
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ship.energy, u16(9))
	testing.expect_value(t, next.x, u16(0x1234))
	testing.expect_value(t, next.y, u16(0x5678))
	testing.expect_value(t, next.plane, u8(3))
	testing.expect_value(t, next.seek, u8(0x22))
	testing.expect_value(t, other.x, u16(7))
	testing.expect_value(t, planet[6], u8(0x0F))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0xCD))
	testing.expect_value(t, ds.rng_seed, u16(0xC1B8))

	// Seek 0x0A is allowed in, and copy_base_position then returns
	// because 0x0A is inside the 0x1B mask. The dispatch tail does not
	// run either.
	ship.seek = 0x0A
	ship.x = 1
	ship.y = 2
	ship.plane = 9
	next.x = 4
	next.y = 5
	next.plane = 6
	planet[6] = 1
	ds.rng_seed = 0x0400
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.x, u16(1))
	testing.expect_value(t, ship.y, u16(2))
	testing.expect_value(t, ship.plane, u8(9))
	testing.expect_value(t, ship.seek, u8(0x0A))
	testing.expect_value(t, next.x, u16(4))
	testing.expect_value(t, next.plane, u8(6))
	testing.expect_value(t, planet[6], u8(1))

	// Nibble 0x0A. Frame 0 seed 0x0200 draws X 0x3A4B and Y 0x0AC8.
	// Both flag draws are nonzero, so byte 0x29 stays. The follower's
	// seek stays. The chain stops before the third ship.
	ship.seek = 0
	ship.formation = form
	ship.x = 1
	ship.y = 2
	ship.byte_29 = 0x02
	next.x = 4
	next.y = 5
	next.byte_29 = 0x04
	next.seek = 0x22
	other.x = 7
	planet[6] = 1
	ds.rng_seed = 0x0200
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.x, u16(0x3A4B))
	testing.expect_value(t, ship.y, u16(0x0AC8))
	testing.expect_value(t, next.x, u16(0x3A4B))
	testing.expect_value(t, next.y, u16(0x0AC8))
	testing.expect_value(t, ship.byte_29, u8(0x02))
	testing.expect_value(t, next.byte_29, u8(0x04))
	testing.expect_value(t, next.seek, u8(0x22))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, other.x, u16(7))
	testing.expect_value(t, other.byte_29, u8(0x55))
	testing.expect_value(t, planet[6], u8(0x19))
	testing.expect_value(t, ds.rng_seed, u16(0xBC1D))

	// Seed 0x0815 draws flags of 0 for both ships. Bit 0 already set
	// keeps the caller's byte. The follower's clear bit stores 1.
	ship.seek = 0
	ship.byte_29 = 0x03
	next.byte_29 = 0
	next.seek = 0x22
	ds.rng_seed = 0x0815
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.x, u16(0x3D24))
	testing.expect_value(t, ship.y, u16(0x245A))
	testing.expect_value(t, next.x, u16(0x3D24))
	testing.expect_value(t, next.y, u16(0x245A))
	testing.expect_value(t, ship.byte_29, u8(0x03))
	testing.expect_value(t, next.byte_29, u8(1))
	testing.expect_value(t, next.seek, u8(0x22))
	testing.expect_value(t, ds.rng_seed, u16(0x2010))

	// Nibble 0x0E. Byte 0x2A above 2 becomes 0. Get-mine clears.
	// Impulse nibble 2 is allowed through.
	ship.formation = 0
	ship.seek = 0
	ship.impulse = 2
	ship.energy = 9
	ship.byte_2a = 3
	ship.get_mine = 0xFF
	planet[6] = 1
	m.ds[add16(si, 0x0E)] = 0xCD
	ds.rng_seed = 0x0C00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.byte_2a, u8(0))
	testing.expect_value(t, ship.get_mine, u8(0))
	testing.expect_value(t, ship.energy, u16(9))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, planet[6], u8(0x19))
	testing.expect_value(t, m.ds[add16(si, 0x0E)], u8(0xCD))
	testing.expect_value(t, ds.rng_seed, u16(0xC07E))

	// Byte 0x2A of 2 and of 0 both become 0x0A.
	ship.seek = 0
	ship.byte_2a = 2
	ship.get_mine = 5
	ds.rng_seed = 0x0C00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.byte_2a, u8(0x0A))
	testing.expect_value(t, ship.get_mine, u8(0))

	ship.seek = 0
	ship.byte_2a = 0
	ship.get_mine = 1
	ds.rng_seed = 0x0C00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.byte_2a, u8(0x0A))
	testing.expect_value(t, ship.get_mine, u8(0))

	// Nibble 0x0F takes the same rewrite.
	ship.seek = 0
	ship.byte_2a = 9
	ship.get_mine = 0x7F
	ds.rng_seed = 0x0E00
	dispatch_planet_kind(m, ship, si, base)
	testing.expect_value(t, ship.byte_2a, u8(0))
	testing.expect_value(t, ship.get_mine, u8(0))
	testing.expect_value(t, ds.rng_seed, u16(0x41BF))
}

@(test)
test_scan_near_planets :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ship_di := u16(offset_of(DS_Segment, ships))
	base_bp := u16(offset_of(DS_Segment, bases))
	ship := &ds.ships[0][0]
	base := &ds.bases[0]
	ship.x = 0x2000
	ship.y = 0x2000
	ship.plane = 0
	ship.formation = 0
	ship.flags = 0
	ship.shot = 0
	ship.byte_34 = 0

	// A halved count of 0 visits nothing. One and zero both halve to 0.
	ds.objects_per_level = 1
	ds.frame_count = 0
	ds.team_tag = 0x80
	ds.planets[0][1][0] = 0x01
	ds.planets[0][1][1] = 0x00
	ds.planets[0][1][2] = 0x20
	ds.planets[0][1][3] = 0x00
	ds.planets[0][1][4] = 0x20
	ds.planets[0][1][5] = 0
	ship.pending_charge = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x01))
	testing.expect_value(t, ship.pending_charge, u16(0))

	ds.objects_per_level = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x01))

	// Even frame, one visit: the second record. A different plane is
	// 0xFFFE, so there is no tag and the contact mark does not fire.
	ds.objects_per_level = 2
	ds.frame_count = 0
	ds.planets[0][0][0] = 0x22
	ds.planets[0][1][5] = 1
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x01))
	testing.expect_value(t, ds.planets[0][0][0], u8(0x22))
	testing.expect_value(t, ship.byte_28, u8(0))

	// dx 0x1A0 is above 0x190. No tag. Lifetime 0 still marks, and a
	// tag of 0 takes the bit 0x10 path. The kind handler does not run.
	ds.planets[0][1][5] = 0
	ds.planets[0][1][1] = 0xA0
	ds.planets[0][1][2] = 0x21
	ds.planets[0][1][6] = 0
	ds.planets[0][1][0x0A] = 0xFF
	ds.team_tag = 0
	ship.invisibility = 0
	ship.seek = 0
	ship.impulse = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x01))
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ship.byte_28, u8(0x10))

	// dx 0x100 is above 0xFA and at most 0x190. The tag is applied and
	// the handler is skipped. The mark ORs the nibble 1 table byte.
	ds.planets[0][1][1] = 0x00
	ds.planets[0][1][2] = 0x21
	ds.team_tag = 0x80
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x81))
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ship.byte_28, u8(0x04))

	// dx 0x50 is above 0x46 and at most 0x64. Nibble 0 still charges.
	// Seek 1 and a live planet would have blocked any other nibble.
	ds.planets[0][1][0] = 0
	ds.planets[0][1][1] = 0x50
	ds.planets[0][1][2] = 0x20
	ds.planets[0][1][6] = 5
	ship.seek = 1
	ship.pending_charge = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.pending_charge, u16(0xAA))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x80))
	testing.expect_value(t, ship.byte_28, u8(0))
	testing.expect_value(t, ship.seek, u8(1))

	// The same distance blocks nibble 1.
	ds.planets[0][1][0] = 1
	ship.pending_charge = 0
	ship.invisibility = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x81))

	// dx 0x40 is at most 0x46. Nibble 1 charges invisibility. Lifetime
	// stays 0, so the mark still ORs 0x04.
	ds.planets[0][1][0] = 1
	ds.planets[0][1][1] = 0x40
	ds.planets[0][1][6] = 0
	ds.planets[0][1][9] = 0
	ds.planets[0][1][0x0A] = 0xFF
	ship.seek = 0
	ship.invisibility = 0
	ship.byte_28 = 0
	ship.byte_29 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.invisibility, u8(0x14))
	testing.expect_value(t, ds.planets[0][1][9], u8(1))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x81))
	testing.expect_value(t, ship.byte_28, u8(0x04))
	testing.expect_value(t, ship.seek, u8(0))

	// Seek low bits of 1 skip the handler. The mark still runs.
	ds.planets[0][1][0] = 1
	ds.planets[0][1][9] = 0
	ship.seek = 1
	ship.invisibility = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ds.planets[0][1][9], u8(0))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x81))
	testing.expect_value(t, ship.byte_28, u8(0x04))

	// A different team skips the handler and the mark.
	ds.planets[0][1][0] = 1
	ds.planets[0][1][0x0A] = 2
	ship.seek = 0
	ship.team = 1
	ship.invisibility = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.invisibility, u8(0))
	testing.expect_value(t, ds.planets[0][1][0x0A], u8(2))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x81))
	testing.expect_value(t, ship.byte_28, u8(0))

	// Byte 0x29 of 3, nibble below 0x0A, stores the ship team first.
	ds.planets[0][1][0] = 1
	ds.planets[0][1][0x0A] = 0xFF
	ds.planets[0][1][9] = 0
	ship.team = 0x44
	ship.byte_29 = 3
	ship.invisibility = 0
	ship.seek = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.byte_29, u8(0))
	testing.expect_value(t, ds.planets[0][1][0x0A], u8(0x44))
	testing.expect_value(t, ship.invisibility, u8(0x14))

	// Nibbles 0x0A through 0x0D do not store the team. The plane
	// handler still runs and then the mark sees the new lifetime.
	ds.planets[0][1][0] = 0x0A
	ds.planets[0][1][0x0A] = 0xFF
	ds.planets[0][1][6] = 0
	ship.byte_29 = 3
	ship.seek = 0
	ship.plane = 0
	ds.planets[0][1][5] = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.byte_29, u8(3))
	testing.expect_value(t, ds.planets[0][1][0x0A], u8(0xFF))
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, ship.plane, u8(0))
	testing.expect_value(t, ds.planets[0][1][6], u8(5))
	testing.expect_value(t, ship.byte_28, u8(0))

	// Nibble 0x0E stores the team only when the base plane matches.
	// Seek bit 4 makes the balance handler return before it changes
	// energy. A tag of 0 lets the mark show up as bit 0x10.
	ship.plane = 0
	ship.seek = 0x10
	ship.energy = 9
	ship.team = 0x44
	ship.byte_29 = 3
	ship.byte_28 = 0
	ds.team_tag = 0
	ds.planets[0][1][0] = 0x0E
	ds.planets[0][1][5] = 0
	ds.planets[0][1][6] = 0
	ds.planets[0][1][0x0A] = 0xFF
	ds.planets[0][1][1] = 0x40
	ds.planets[0][1][2] = 0x20
	base[5] = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.byte_29, u8(0))
	testing.expect_value(t, ds.planets[0][1][0x0A], u8(0x44))
	testing.expect_value(t, ship.energy, u16(9))
	testing.expect_value(t, ship.seek, u8(0x10))
	testing.expect_value(t, ship.byte_28, u8(0x10))

	ship.byte_29 = 3
	ship.byte_28 = 0
	ship.energy = 9
	ds.planets[0][1][0] = 0x0E
	ds.planets[0][1][0x0A] = 0xFF
	ds.planets[0][1][6] = 0
	base[5] = 1
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.byte_29, u8(3))
	testing.expect_value(t, ds.planets[0][1][0x0A], u8(0xFF))
	testing.expect_value(t, ship.energy, u16(9))
	testing.expect_value(t, ship.byte_28, u8(0x10))

	// Nibble 15 at dx 0x60 still scatters, and the charge does not move
	// the ship. Seek 1 and a live planet would have blocked nibble 1.
	ds.team_tag = 0x80
	ds.planets[0][1][0] = 0x0F
	ds.planets[0][1][1] = 0x60
	ds.planets[0][1][2] = 0x20
	ds.planets[0][1][6] = 5
	ship.seek = 1
	ship.x = 0x2000
	ship.pending_charge = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.pending_charge, u16(0x166))
	testing.expect_value(t, ship.x, u16(0x2000))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x8F))
	testing.expect_value(t, ship.byte_28, u8(0))

	// A team_tag low bit is ORed before the nibble is read, so a type
	// of 0 becomes nibble 1.
	ds.team_tag = 0x01
	ds.planets[0][1][0] = 0
	ds.planets[0][1][1] = 0x40
	ds.planets[0][1][6] = 0
	ds.planets[0][1][9] = 0
	ds.planets[0][1][0x0A] = 0xFF
	ship.seek = 0
	ship.impulse = 0
	ship.invisibility = 0
	ship.pending_charge = 0
	ship.byte_29 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x01))
	testing.expect_value(t, ship.invisibility, u8(0x14))
	testing.expect_value(t, ship.pending_charge, u16(0))
	testing.expect_value(t, ds.planets[0][1][9], u8(1))

	// Nibble 5 stocks one torpedo. The mark ORs the nibble 5 byte.
	ds.team_tag = 0x80
	ds.planets[0][1][0] = 5
	ds.planets[0][1][9] = 0
	ds.planets[0][1][6] = 0
	ship.torpedoes = 0
	ship.seek = 0
	ship.invisibility = 0
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.torpedoes, u8(1))
	testing.expect_value(t, ds.planets[0][1][9], u8(1))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x85))
	testing.expect_value(t, ship.byte_28, u8(0x02))
	testing.expect_value(t, ship.seek, u8(0))

	// Nibble 7 refills the ship. The new lifetime blocks the mark.
	ds.planets[0][1][0] = 7
	ds.planets[0][1][6] = 0
	ds.planets[0][1][8] = 0x22
	ds.planets[0][1][0x0A] = 0xFF
	ds.rng_seed = 0
	ds.frame_count = 0
	ship.energy = 0
	ship.seek = 0
	ship.impulse = 0
	ship.damage = 4
	ship.byte_28 = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ship.energy, u16(0x7530))
	testing.expect_value(t, ship.invisibility, u8(0x63))
	testing.expect_value(t, ds.planets[0][1][6], u8(0x3C))
	testing.expect_value(t, ds.planets[0][1][8], u8(0x22))
	testing.expect_value(t, ship.byte_28, u8(0))

	// An odd frame visits the first record and leaves the second.
	ds.objects_per_level = 2
	ds.frame_count = 1
	ds.team_tag = 0x80
	ds.planets[0][0][0] = 0
	ds.planets[0][0][1] = 0x40
	ds.planets[0][0][2] = 0x20
	ds.planets[0][0][3] = 0x00
	ds.planets[0][0][4] = 0x20
	ds.planets[0][0][5] = 0
	ds.planets[0][0][6] = 5
	ds.planets[0][1][0] = 0x22
	ship.pending_charge = 0
	ship.seek = 1
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][0][0], u8(0x80))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x22))
	testing.expect_value(t, ship.pending_charge, u16(0xCA))

	// Two visits, stride 0x16: records 1 and 3. Both are nibble 0 at
	// the same point, so the charge runs twice. Records 0 and 2 stay.
	ds.frame_count = 0
	ds.objects_per_level = 4
	ds.planets[0][0][0] = 0x22
	ds.planets[0][2][0] = 0x33
	ds.planets[0][1][0] = 0
	ds.planets[0][3][0] = 0
	ds.planets[0][1][1] = 0x00
	ds.planets[0][1][2] = 0x20
	ds.planets[0][1][3] = 0x00
	ds.planets[0][1][4] = 0x20
	ds.planets[0][1][5] = 0
	ds.planets[0][1][6] = 5
	ds.planets[0][3][1] = 0x00
	ds.planets[0][3][2] = 0x20
	ds.planets[0][3][3] = 0x00
	ds.planets[0][3][4] = 0x20
	ds.planets[0][3][5] = 0
	ds.planets[0][3][6] = 5
	ship.x = 0x2000
	ship.y = 0x2000
	ship.plane = 0
	ship.pending_charge = 0
	ship.seek = 1
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x80))
	testing.expect_value(t, ds.planets[0][3][0], u8(0x80))
	testing.expect_value(t, ds.planets[0][0][0], u8(0x22))
	testing.expect_value(t, ds.planets[0][2][0], u8(0x33))
	testing.expect_value(t, ship.pending_charge, u16(0x294))

	// Plane 1 reads the second array.
	ship.plane = 1
	ds.objects_per_level = 2
	ds.frame_count = 0
	ds.planets[0][1][0] = 0x22
	ds.planets[1][1][0] = 0x01
	ds.planets[1][1][1] = 0x00
	ds.planets[1][1][2] = 0x20
	ds.planets[1][1][3] = 0x00
	ds.planets[1][1][4] = 0x20
	ds.planets[1][1][5] = 1
	ds.planets[1][1][6] = 5
	ship.pending_charge = 0
	scan_near_planets(m, ship_di, base_bp)
	testing.expect_value(t, ds.planets[1][1][0], u8(0x81))
	testing.expect_value(t, ds.planets[0][1][0], u8(0x22))
	testing.expect_value(t, ship.pending_charge, u16(0))
}

@(test)
test_scan_side_planets :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ds.objects_per_level = 2
	ds.frame_count = 0
	ds.current_side = 9
	ds.team_tag = 0xFF
	for side in 0 ..< 4 {
		for index in 0 ..< 4 {
			ds.ships[side][index].flags = 0
			ds.ships[side][index].x = 0x2000
			ds.ships[side][index].y = 0x2000
			ds.ships[side][index].pending_charge = 0
			ds.ships[side][index].flags = 0
		}
	}
	// No living ship. The side counters still finish at side 4 and tag 0x08.
	ds.planets[0][1][0] = 0x22
	scan_side_planets(m)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x22))
	testing.expect_value(t, ds.current_side, u8(4))
	testing.expect_value(t, ds.team_tag, u8(0x08))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0))

	// Sides 0, 1, and 3 are alive, on three planes. The tags during
	// those sides are 0x80, 0x40, and 0x10. Side 2 shifts with no ship.
	// The second ship of side 0 has bit 7 clear and is not charged.
	place :: proc(planet: ^[11]u8, plane: u8) {
		planet[0] = 0
		planet[1] = 0x00
		planet[2] = 0x20
		planet[3] = 0x00
		planet[4] = 0x20
		planet[5] = plane
		planet[6] = 5
	}
	place(&ds.planets[0][1], 0)
	place(&ds.planets[1][1], 1)
	place(&ds.planets[2][1], 2)
	ds.ships[0][0].flags = 0x80
	ds.ships[0][0].plane = 0
	ds.ships[0][1].flags = 0x7F
	ds.ships[0][1].plane = 0
	ds.ships[1][0].flags = 0x80
	ds.ships[1][0].plane = 1
	ds.ships[3][0].flags = 0x80
	ds.ships[3][0].plane = 2
	scan_side_planets(m)
	testing.expect_value(t, ds.planets[0][1][0], u8(0x80))
	testing.expect_value(t, ds.planets[1][1][0], u8(0x40))
	testing.expect_value(t, ds.planets[2][1][0], u8(0x10))
	testing.expect_value(t, ds.ships[0][0].pending_charge, u16(0x14A))
	testing.expect_value(t, ds.ships[0][1].pending_charge, u16(0))
	testing.expect_value(t, ds.ships[1][0].pending_charge, u16(0x14A))
	testing.expect_value(t, ds.ships[3][0].pending_charge, u16(0x14A))
	testing.expect_value(t, ds.ships[2][0].pending_charge, u16(0))
	testing.expect_value(t, ds.current_side, u8(4))
	testing.expect_value(t, ds.team_tag, u8(0x08))
}

@(test)
test_step_frame :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ds.objects_per_level = 0
	ds.ships[0][0].flags = 0x04
	ds.extra_record_count = 1
	ds.extra_records[0].energy = 5
	step_frame(m)
	// approach_bases clears bit 2, then bit 6. The later calls leave it.
	testing.expect_value(t, ds.ships[0][0].flags, u8(0))
	// tend_extra_records is last and decrements the extra energy.
	testing.expect_value(t, ds.extra_records[0].energy, u16(4))
	// scan_side_planets finishes at side 4 and tag 0x08, and that survives.
	testing.expect_value(t, ds.current_side, u8(4))
	testing.expect_value(t, ds.team_tag, u8(0x08))
}

@(test)
test_steer_shot :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, ships))
	ship := &ds.ships[0][0]
	other := &ds.ships[1][0]

	reset :: proc(ds: ^DS_Segment, ship, other: ^Ship_Record) {
		ship^ = {}
		other^ = {}
		ds.ships[0][1] = {}
		ds.bases[0] = {}
		ds.bases[1] = {}
		ds.bases[2] = {}
		ds.bases[3] = {}
		ds.frame_count = 0
		ds.byte_a281 = 0xFF
	}

	arm :: proc(ship: ^Ship_Record, heading: u16, shot: u8) {
		ship.team = 1
		ship.own_side = 0
		ship.fire_control = 0
		ship.shot_x = 0x1000
		ship.shot_y = 0x1000
		ship.shot_level = 1
		ship.shot_heading = heading
		ship.shot = shot
		ship.flags = 0x80
	}

	place_base :: proc(base: ^[0x0E]u8, x, y: u16, plane, side, team: u8, energy: u16) {
		base[1] = u8(x)
		base[2] = u8(x >> 8)
		base[3] = u8(y)
		base[4] = u8(y >> 8)
		base[5] = plane
		base[0x0B] = side
		base[0x0C] = team
		base[8] = u8(energy)
		base[9] = u8(energy >> 8)
	}

	place_ship :: proc(target: ^Ship_Record, x, y: u16, plane, side, team, flags: u8) {
		target.x = x
		target.y = y
		target.plane = plane
		target.own_side = side
		target.team = team
		target.flags = flags
	}

	// Positive Y from the shot is heading 8. Positive X is heading 0x0C.
	// A gap of 0x40 snaps. A gap of 0x200 is inside 0x0BB8 and past 0x190.
	north := u16(0x0FC0)
	east := u16(0x0FC0)
	far_north := u16(0x0E00)
	too_far := u16(0xF800)

	// Same-team base, a dead enemy, a different plane, and an empty base
	// leave a clean nibble alone. byte_a281 keeps that nibble.
	reset(ds, ship, other)
	arm(ship, 0xAB05, 4)
	place_base(&ds.bases[0], 0x1000, north, 1, 0, 1, 1)
	place_base(&ds.bases[1], 0x1000, north, 1, 0, 2, 0)
	place_ship(&ds.ships[0][1], 0x1000, north, 2, 0, 2, 0x80)
	place_ship(other, 0x1000, north, 1, 0, 2, 0x7F)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB05))
	testing.expect_value(t, ds.byte_a281, u8(0x05))
	testing.expect_value(t, ship.shot, u8(4))

	// No target, and the heading byte is 0x15. The high bits make a gap
	// of 0x10, so the low nibble steps to 4. byte_a281 stays 0x15.
	reset(ds, ship, other)
	arm(ship, 0xAB15, 4)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB04))
	testing.expect_value(t, ds.byte_a281, u8(0x15))

	// Enemy base, energy only in the high byte, due north. Snap to 8.
	reset(ds, ship, other)
	arm(ship, 0xAB03, 4)
	place_base(&ds.bases[0], 0x1000, north, 1, 0, 2, 0x0100)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))

	// The same base on this ship's team is ignored.
	reset(ds, ship, other)
	arm(ship, 0xAB03, 4)
	place_base(&ds.bases[0], 0x1000, north, 1, 0, 1, 0x0100)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB03))
	testing.expect_value(t, ds.byte_a281, u8(0x03))

	// Fire control 2 ignores a base whose side is 0, then takes side 2.
	reset(ds, ship, other)
	arm(ship, 0xAB03, 4)
	ship.own_side = 1
	ship.fire_control = 2
	place_base(&ds.bases[0], 0x1000, north, 1, 0, 2, 1)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB03))
	testing.expect_value(t, ds.byte_a281, u8(0x03))
	ds.bases[0][0x0B] = 2
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))

	// Flag bit 4 hides a living enemy on an odd frame, including 0x101.
	// Frame 0x100 is even in the low byte and the ship is taken.
	reset(ds, ship, other)
	arm(ship, 0xAB03, 4)
	place_ship(other, 0x1000, north, 1, 0, 2, 0x90)
	ds.frame_count = 1
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB03))
	testing.expect_value(t, ds.byte_a281, u8(0x03))
	ds.frame_count = 0x101
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB03))
	ds.frame_count = 0x100
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))

	// Fire control 2 ignores a ship of side 0 and takes a ship of side 2.
	reset(ds, ship, other)
	arm(ship, 0xAB03, 4)
	ship.own_side = 1
	ship.fire_control = 2
	place_ship(other, 0x1000, north, 1, 0, 2, 0x80)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB03))
	other.own_side = 2
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))

	// Equal distances: the base is heading 0x0C and the later ship is 8.
	reset(ds, ship, other)
	arm(ship, 0xAB00, 4)
	place_base(&ds.bases[0], east, 0x1000, 1, 0, 2, 1)
	place_ship(other, 0x1000, north, 1, 0, 2, 0x80)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))

	// The nearer base stays. Shot 1 does not quarter, so the farther ship
	// would slew toward 8 instead of leaving heading 0x0C.
	reset(ds, ship, other)
	arm(ship, 0xAB00, 1)
	place_base(&ds.bases[0], east, 0x1000, 1, 0, 2, 1)
	place_ship(other, 0x1000, far_north, 1, 0, 2, 0x80)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB0C))
	testing.expect_value(t, ds.byte_a281, u8(0x0C))

	// Shot 1 leaves the 0x200 distance intact, past 0x190, so heading 0
	// steps twice toward 8. Shot 0x20 is outside the quarter mask. Shot
	// 0x04 and shot 0x40 quarter 0x200 down to 0x80 and snap.
	reset(ds, ship, other)
	arm(ship, 0xAB00, 1)
	place_ship(other, 0x1000, far_north, 1, 0, 2, 0x80)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB02))
	testing.expect_value(t, ds.byte_a281, u8(8))
	ship.shot_heading = 0xAB00
	ship.shot = 0x20
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB02))
	testing.expect_value(t, ds.byte_a281, u8(8))
	ship.shot_heading = 0xAB00
	ship.shot = 0x04
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))
	ship.shot_heading = 0xAB00
	ship.shot = 0x40
	ds.byte_a281 = 0xFF
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB08))
	testing.expect_value(t, ds.byte_a281, u8(8))

	// Past 0x0BB8 the target is not stored, and the nibble stays.
	reset(ds, ship, other)
	arm(ship, 0xAB05, 4)
	place_ship(other, 0x1000, too_far, 1, 0, 2, 0x80)
	place_base(&ds.bases[0], 0x1000, too_far, 1, 0, 2, 1)
	_ = steer_shot(m, si)
	testing.expect_value(t, ship.shot_heading, u16(0xAB05))
	testing.expect_value(t, ds.byte_a281, u8(0x05))
}

@(test)
test_dispatch_seek :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds
	ship_base := u16(offset_of(DS_Segment, ships))
	si := ship_base
	ship := &ds.ships[0][0]

	ship_at :: proc(side, index: u16) -> u16 {
		return u16(offset_of(DS_Segment, ships)) + side * 0xEC + index * 0x3B
	}

	reset :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
		for side in 0 ..< 4 {
			for index in 0 ..< 4 {
				ds.ships[side][index] = {}
			}
		}
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 0
		ship.heading = 0x03
		ship.impulse = 0xAB
		ship.warp = 5
		ship.team = 1
		ship.own_side = 0
		ship.fire_control = 0
		ship.flags = 0x80
		ship.energy = 0xFFFF
		ship.seek = 0
		ds.objects_per_level = 0
		ds.current_side = 0
		ds.planets[0][0] = {}
		ds.planets[0][1] = {}
		ds.bases[0] = {}
		ds.bases[1] = {}
		ds.bases[2] = {}
		ds.bases[3] = {}
	}

	place_planet :: proc(planet: ^[11]u8, kind: u8, x, y: u16, plane: u8) {
		planet^ = {}
		planet[0] = kind
		planet[1] = u8(x)
		planet[2] = u8(x >> 8)
		planet[3] = u8(y)
		planet[4] = u8(y >> 8)
		planet[5] = plane
		planet[0x0A] = 0xFF
	}

	place_base :: proc(base: ^[0x0E]u8, x, y: u16, plane, side, team: u8, energy: u16) {
		base^ = {}
		base[1] = u8(x)
		base[2] = u8(x >> 8)
		base[3] = u8(y)
		base[4] = u8(y >> 8)
		base[5] = plane
		base[0x0B] = side
		base[0x0C] = team
		base[8] = u8(energy)
		base[9] = u8(energy >> 8)
	}

	arm :: proc(target: ^Ship_Record, x, y: u16, plane, team, flags: u8) {
		target.x = x
		target.y = y
		target.plane = plane
		target.team = team
		target.flags = flags
		target.own_side = 0
	}

	expect_idle :: proc(t: ^testing.T, ship: ^Ship_Record, seek: u8) {
		testing.expect_value(t, ship.seek, seek)
		testing.expect_value(t, ship.seek_distance, u16(0xFFFF))
		testing.expect_value(t, ship.heading, u8(0x03))
		testing.expect_value(t, ship.warp, u8(5))
		testing.expect_value(t, ship.impulse, u8(0xAB))
	}

	expect_paced :: proc(t: ^testing.T, ship: ^Ship_Record) {
		testing.expect_value(t, ship.seek_distance, u16(0))
		testing.expect_value(t, ship.warp, u8(0))
		testing.expect_value(t, ship.impulse, u8(0xA0))
		testing.expect_value(t, ship.heading, u8(0x03))
	}

	// Kind 1. No planet leaves the sentinel, so seek becomes 0x80.
	reset(ds, ship)
	ship.seek = 0x01
	_ = dispatch_seek(m, si, 1, 0x80, 0)
	expect_idle(t, ship, 0x80)

	// A tagged planet is not a candidate, so the sentinel stays.
	reset(ds, ship)
	ship.seek = 0x01
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x80, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 1, 0x80, 0)
	expect_idle(t, ship, 0x80)

	// An untagged planet on another plane drops the sentinel and stores nothing.
	reset(ds, ship)
	ship.seek = 0x01
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x01, 0x1000, 0x1000, 1)
	_ = dispatch_seek(m, si, 1, 0x80, 0)
	expect_idle(t, ship, 0x01)

	// The same point is distance 0 and heading 8. Seek is left alone.
	reset(ds, ship)
	ship.seek = 0x01
	ds.objects_per_level = 2
	place_planet(&ds.planets[0][0], 0x01, 0x1000, 0x1000, 1)
	place_planet(&ds.planets[0][1], 0x01, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 1, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0x01))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0x83))

	// Kind 2 paces a tagged nibble 2. Distance 0 clears warp and the
	// actual impulse nibble, and it does not store a heading.
	reset(ds, ship)
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x82, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 2, 0x80, 0)
	expect_paced(t, ship)

	// A missing tag, the wrong tag, the wrong nibble, or a blocked team
	// flag leaves the ship alone.
	reset(ds, ship)
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x02, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 2, 0x80, 0)
	expect_idle(t, ship, 0)
	place_planet(&ds.planets[0][0], 0x82, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 2, 0x40, 0)
	expect_idle(t, ship, 0)
	place_planet(&ds.planets[0][0], 0x83, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 2, 0x80, 0)
	expect_idle(t, ship, 0)
	place_planet(&ds.planets[0][0], 0x82, 0x1000, 0x1000, 0)
	ds.planets[0][0][6] = 1
	_ = dispatch_seek(m, si, 2, 0x80, 0)
	expect_idle(t, ship, 0)

	// The later planet replaces the earlier one. A Y gap of 0x200 is
	// distance 0x200 and heading 8. The same point then wins.
	reset(ds, ship)
	ds.objects_per_level = 2
	place_planet(&ds.planets[0][0], 0x82, 0x1000, 0x0E00, 0)
	place_planet(&ds.planets[0][1], 0x82, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 2, 0x80, 0)
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.impulse, u8(0xA0))
	testing.expect_value(t, ship.heading, u8(0x83))

	// Kinds 3, 5, 9, 0x0A, and 0x0E each require one nibble.
	paced := [?][2]u8{{3, 3}, {5, 1}, {9, 5}, {0x0A, 6}, {0x0E, 0x0E}}
	for pair in paced {
		reset(ds, ship)
		ds.objects_per_level = 1
		place_planet(&ds.planets[0][0], 0x80 | pair[1], 0x1000, 0x1000, 0)
		_ = dispatch_seek(m, si, pair[0], 0x80, 0)
		expect_paced(t, ship)
	}

	// Kind 0x0B returns before the walk when energy is above 0x0BB8.
	reset(ds, ship)
	ship.energy = 0x0BB9
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x87, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 0x0B, 0x80, 0)
	testing.expect_value(t, ship.seek_distance, u16(0xFFFF))
	testing.expect_value(t, ship.warp, u8(5))
	testing.expect_value(t, ship.impulse, u8(0xAB))
	ship.energy = 0x0BB8
	_ = dispatch_seek(m, si, 0x0B, 0x80, 0)
	expect_paced(t, ship)

	// Kind 4. A base with no energy stores seek 0x80 and does not walk.
	reset(ds, ship)
	ship.seek = 0x04
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x84, 0x1000, 0x1000, 0)
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 0)
	_ = dispatch_seek(m, si, 4, 0x80, 0)
	expect_idle(t, ship, 0x80)

	// current_side 5 reads bases[1]. An empty bases[0] must not abort it.
	reset(ds, ship)
	ds.current_side = 5
	place_base(&ds.bases[1], 0x1000, 0x1000, 0, 0, 2, 1)
	_ = dispatch_seek(m, si, 4, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0x83))
	testing.expect_value(t, ship.warp, u8(5))

	// The base distance is the planet limit. A nearer planet replaces it
	// and a same-point base leaves a farther planet alone. A different
	// plane stores 0xFFFF and still walks, because that limit accepts
	// any same-plane planet.
	reset(ds, ship)
	ds.objects_per_level = 1
	place_base(&ds.bases[0], 0x1000, 0x0E00, 0, 0, 2, 1)
	place_planet(&ds.planets[0][0], 0x84, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 4, 0x80, 0)
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.impulse, u8(0xA0))
	testing.expect_value(t, ship.heading, u8(0x83))

	reset(ds, ship)
	ds.objects_per_level = 1
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 1)
	place_planet(&ds.planets[0][0], 0x84, 0x1000, 0x0E00, 0)
	_ = dispatch_seek(m, si, 4, 0x80, 0)
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0x83))
	testing.expect_value(t, ship.warp, u8(5))
	testing.expect_value(t, ship.impulse, u8(0xAB))

	reset(ds, ship)
	ds.objects_per_level = 1
	place_base(&ds.bases[0], 0x1000, 0x1000, 1, 0, 2, 0x0100)
	place_planet(&ds.planets[0][0], 0x84, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 4, 0x80, 0)
	expect_paced(t, ship)

	// Kind 6. Same point, energy above 0x61A8, so the discount is a
	// no-op. Heading 8 gains 4, 2, and 1. Seek 0x46 becomes 0xC6.
	reset(ds, ship)
	ship.seek = 0x46
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 1)
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0xC6))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0xF3))

	// Same team, empty energy, or a fire-control miss only clears bits 0xC0.
	reset(ds, ship)
	ship.seek = 0x46
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 1, 1)
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	expect_idle(t, ship, 0x06)
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 0)
	ship.seek = 0x46
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	expect_idle(t, ship, 0x06)
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 1)
	ship.own_side = 1
	ship.fire_control = 2
	ship.seek = 0x46
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	expect_idle(t, ship, 0x06)
	ds.bases[0][0x0B] = 2
	ship.seek = 0x46
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0xC6))
	testing.expect_value(t, ship.heading, u8(0xF3))

	// Distance 0x200 stays in the seek word. High energy adds only 4.
	// Energy 1 discounts 0x200 to 0xD4, which takes every add.
	reset(ds, ship)
	ship.seek = 0x46
	place_base(&ds.bases[0], 0x1000, 0x0E00, 0, 0, 2, 1)
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	testing.expect_value(t, ship.seek_distance, u16(0x200))
	testing.expect_value(t, ship.heading, u8(0xC3))
	testing.expect_value(t, ship.seek, u8(0xC6))
	ship.energy = 1
	ship.heading = 0x03
	ship.seek = 0x46
	_ = dispatch_seek(m, si, 6, 0x80, 0)
	testing.expect_value(t, ship.seek_distance, u16(0x200))
	testing.expect_value(t, ship.heading, u8(0xF3))
	testing.expect_value(t, ship.seek, u8(0xC6))

	// Kind 7. Distance 0 and impulse 0x11 leave actual nibble 0.
	// Warp is not cleared. Impulse 0xF0 loses eight steps and lands on 7.
	reset(ds, ship)
	ship.seek = 0x07
	ship.impulse = 0x11
	ship.warp = 3
	arm(&ds.ships[1][0], 0x1000, 0x1000, 0, 2, 0x80)
	_ = dispatch_seek(m, si, 7, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0xC7))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.impulse, u8(0x10))
	testing.expect_value(t, ship.heading, u8(0x83))
	testing.expect_value(t, ship.warp, u8(3))
	ship.impulse = 0xF0
	ship.heading = 0x03
	ship.seek = 0x07
	_ = dispatch_seek(m, si, 7, 0x80, 0)
	testing.expect_value(t, ship.impulse, u8(0xF7))
	testing.expect_value(t, ship.heading, u8(0x83))

	// Flag bits 0x44 skip. Low energy plus flag bit 4 and a clear shot
	// high nibble skips. Energy above 0x9C40 does not.
	reset(ds, ship)
	ship.seek = 0x07
	ship.energy = 0x9C40
	arm(&ds.ships[1][0], 0x1000, 0x1000, 0, 2, 0xC4)
	_ = dispatch_seek(m, si, 7, 0x80, 0)
	expect_idle(t, ship, 0x07)
	arm(&ds.ships[1][0], 0x1000, 0x1000, 0, 2, 0x90)
	ship.seek = 0x07
	_ = dispatch_seek(m, si, 7, 0x80, 0)
	expect_idle(t, ship, 0x07)
	ship.energy = 0x9C41
	ship.seek = 0x07
	ship.impulse = 0x11
	_ = dispatch_seek(m, si, 7, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0xC7))
	testing.expect_value(t, ship.impulse, u8(0x10))

	// Kind 8. X 0x1000 biases heading 8 by 4. Seek is not masked.
	reset(ds, ship)
	ship.seek = 0x48
	arm(&ds.ships[1][0], 0x1000, 0x1000, 0, 2, 0x80)
	_ = dispatch_seek(m, si, 8, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0x48))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0xC3))
	testing.expect_value(t, ship.warp, u8(5))

	// X high byte 7 biases by 11, and the nibble wraps to 3.
	reset(ds, ship)
	ship.x = 0x0700
	ship.seek = 0x08
	arm(&ds.ships[1][0], 0x0700, 0x1000, 0, 2, 0x80)
	_ = dispatch_seek(m, si, 8, 0x80, 0)
	testing.expect_value(t, ship.heading, u8(0x33))
	testing.expect_value(t, ship.seek_distance, u16(0))

	// Hidden when energy is at most 0x9C40, the shot high nibble is
	// clear, and flag bit 4 is set. A shot high nibble publishes it.
	reset(ds, ship)
	ship.energy = 0x9C40
	ship.seek = 0x08
	arm(&ds.ships[1][0], 0x1000, 0x1000, 0, 2, 0x90)
	_ = dispatch_seek(m, si, 8, 0x80, 0)
	expect_idle(t, ship, 0x08)
	ds.ships[1][0].shot = 0x10
	_ = dispatch_seek(m, si, 8, 0x80, 0)
	testing.expect_value(t, ship.heading, u8(0xC3))
	testing.expect_value(t, ship.seek_distance, u16(0))

	// Kind 0x0C. Fire control equal to own side reads the base selected
	// by the nibble. current_side is restored. Energy 0 does not pace.
	reset(ds, ship)
	ds.current_side = 3
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x8A, 0x1000, 0x1000, 0)
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 1)
	_ = dispatch_seek(m, si, 0x0C, 0x80, 0)
	expect_paced(t, ship)
	testing.expect_value(t, ds.current_side, u8(3))

	reset(ds, ship)
	ds.current_side = 3
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x8A, 0x1000, 0x1000, 0)
	_ = dispatch_seek(m, si, 0x0C, 0x80, 0)
	expect_idle(t, ship, 0)
	testing.expect_value(t, ds.current_side, u8(3))

	// Own-side fire still reads bases[3] for nibble 0x0D. A nibble below
	// 0x0A is visited and must not wrap the subtract. Nibble 0x0E is
	// outside the band.
	reset(ds, ship)
	ds.current_side = 7
	ds.objects_per_level = 2
	place_planet(&ds.planets[0][0], 0x01, 0x1000, 0x1000, 0)
	place_planet(&ds.planets[0][1], 0x8D, 0x1000, 0x1000, 0)
	place_base(&ds.bases[3], 0x1000, 0x1000, 0, 3, 2, 1)
	_ = dispatch_seek(m, si, 0x0C, 0x80, 0)
	expect_paced(t, ship)
	testing.expect_value(t, ds.current_side, u8(7))

	reset(ds, ship)
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x8E, 0x1000, 0x1000, 0)
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 1)
	_ = dispatch_seek(m, si, 0x0C, 0x80, 0)
	expect_idle(t, ship, 0)

	// Fire control 3 matches nibble 0x0D and not 0x0A.
	reset(ds, ship)
	ship.own_side = 1
	ship.fire_control = 3
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x8A, 0x1000, 0x1000, 0)
	place_base(&ds.bases[0], 0x1000, 0x1000, 0, 0, 2, 1)
	_ = dispatch_seek(m, si, 0x0C, 0x80, 0)
	expect_idle(t, ship, 0)
	place_planet(&ds.planets[0][0], 0x8D, 0x1000, 0x1000, 0)
	place_base(&ds.bases[3], 0x1000, 0x1000, 0, 3, 2, 1)
	_ = dispatch_seek(m, si, 0x0C, 0x80, 0)
	expect_paced(t, ship)

	// Kind 0x0D. Incoming BX above 0xFFF0 stores seek 0x80. 0xFFF0 itself
	// stores the heading. Distance above 0x28 keeps impulse and seek.
	reset(ds, ship)
	ship.seek = 0x0D
	ship.homing_x = 0x1000
	ship.homing_y = 0x1000
	ship.homing_level = 0
	_ = dispatch_seek(m, si, 0x0D, 0x80, 0xFFF1)
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, ship.seek_distance, u16(0xFFFF))
	testing.expect_value(t, ship.heading, u8(0x03))
	testing.expect_value(t, ship.impulse, u8(0xAB))

	reset(ds, ship)
	ship.seek = 0x0D
	ship.homing_x = 0x1000
	ship.homing_y = 0x1000
	ship.homing_level = 0
	_ = dispatch_seek(m, si, 0x0D, 0x80, 0)
	testing.expect_value(t, ship.seek, u8(0x80))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0x83))
	testing.expect_value(t, ship.impulse, u8(0))

	reset(ds, ship)
	ship.seek = 0x0D
	ship.homing_x = 0x1000
	ship.homing_y = 0x0E00
	ship.homing_level = 0
	_ = dispatch_seek(m, si, 0x0D, 0x80, 0xFFF0)
	testing.expect_value(t, ship.seek, u8(0x0D))
	testing.expect_value(t, ship.seek_distance, u16(0x200))
	testing.expect_value(t, ship.heading, u8(0x83))
	testing.expect_value(t, ship.impulse, u8(0xAB))

	// Kinds 0 and 0x0F only clear the distance.
	reset(ds, ship)
	ship.seek = 0x20
	_ = dispatch_seek(m, si, 0, 0x80, 0)
	expect_idle(t, ship, 0x20)
	ship.seek = 0x0F
	_ = dispatch_seek(m, si, 0x0F, 0x80, 0)
	expect_idle(t, ship, 0x0F)

	// Kind 0x11 joins ships[0][1]. Heading 0x30 plus CL 4 steps X by 50.
	// Warp 7 must not be the step heading. The target's greater energy
	// moves 0x100, and torpedoes and invisibility meet in the middle.
	reset(ds, ship)
	seeker := &ds.ships[1][0]
	seeker_off := ship_at(1, 0)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	seeker.heading = 0x03
	seeker.impulse = 0x99
	seeker.warp = 5
	seeker.energy = 0x1000
	seeker.torpedoes = 1
	seeker.invisibility = 2
	seeker.formation = 0x1111
	seeker.seek = 0x11
	target := &ds.ships[0][1]
	arm(target, 0x1000, 0x1000, 0, 1, 0x80)
	target.heading = 0x30
	target.impulse = 0x21
	target.warp = 7
	target.energy = 0x2000
	target.torpedoes = 5
	target.invisibility = 10
	_ = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, seeker.byte_34, u8(1))
	testing.expect_value(t, target.byte_34, u8(1))
	testing.expect_value(t, seeker.heading, u8(0x30))
	testing.expect_value(t, seeker.impulse, u8(0x21))
	testing.expect_value(t, seeker.warp, u8(7))
	testing.expect_value(t, seeker.x, u16(0x1032))
	testing.expect_value(t, seeker.y, u16(0x1000))
	testing.expect_value(t, seeker.seek_distance, u16(0))
	testing.expect_value(t, target.formation, seeker_off)
	testing.expect_value(t, seeker.formation, u16(0))
	testing.expect_value(t, target.energy, u16(0x1F00))
	testing.expect_value(t, seeker.energy, u16(0x1100))
	testing.expect_value(t, target.torpedoes, u8(4))
	testing.expect_value(t, seeker.torpedoes, u8(2))
	testing.expect_value(t, target.invisibility, u8(6))
	testing.expect_value(t, seeker.invisibility, u8(6))

	// The seeker is the richer ship, so the energy share runs the other way.
	reset(ds, ship)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	seeker.energy = 0x3000
	seeker.torpedoes = 1
	arm(target, 0x1000, 0x1000, 0, 1, 0x80)
	target.heading = 0x30
	target.energy = 0x1000
	target.torpedoes = 5
	_ = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, seeker.energy, u16(0x2E00))
	testing.expect_value(t, target.energy, u16(0x1200))
	testing.expect_value(t, target.torpedoes, u8(4))
	testing.expect_value(t, seeker.torpedoes, u8(2))

	// Farther than 0xFA stores heading 8 and does not copy or link.
	reset(ds, ship)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	seeker.heading = 0x03
	seeker.seek = 0x11
	seeker.warp = 5
	arm(target, 0x1000, 0x0E00, 0, 1, 0x80)
	target.heading = 0x55
	_ = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, seeker.seek_distance, u16(0x200))
	testing.expect_value(t, seeker.heading, u8(0x83))
	testing.expect_value(t, seeker.byte_34, u8(0))
	testing.expect_value(t, target.byte_34, u8(0))
	testing.expect_value(t, seeker.x, u16(0x1000))
	testing.expect_value(t, seeker.y, u16(0x1000))
	testing.expect_value(t, seeker.warp, u8(5))
	testing.expect_value(t, seeker.seek, u8(0x11))
	testing.expect_value(t, target.formation, u16(0))

	// A dead target stores seek 0x80.
	reset(ds, ship)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	seeker.heading = 0x03
	seeker.seek = 0x11
	_ = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, seeker.seek, u8(0x80))
	testing.expect_value(t, seeker.seek_distance, u16(0xFFFF))
	testing.expect_value(t, seeker.heading, u8(0x03))

	// One hop adds 8 to CL. Heading 0x3C steps X by -50. The middle
	// record receives the joiner, and the target's link stays.
	reset(ds, ship)
	middle := &ds.ships[2][0]
	middle_off := ship_at(2, 0)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	arm(target, 0x1000, 0x1000, 0, 1, 0x80)
	target.heading = 0x30
	target.formation = middle_off
	_ = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, seeker.x, u16(0x0FCE))
	testing.expect_value(t, seeker.y, u16(0x1000))
	testing.expect_value(t, target.formation, middle_off)
	testing.expect_value(t, middle.formation, seeker_off)
	testing.expect_value(t, seeker.formation, u16(0))

	// Two hops leave CL at 8. Heading 0x38 steps Y by -50. The second
	// link is overwritten with the joiner.
	reset(ds, ship)
	tail := &ds.ships[3][0]
	tail_off := ship_at(3, 0)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	arm(target, 0x1000, 0x1000, 0, 1, 0x80)
	target.heading = 0x30
	target.formation = middle_off
	middle.formation = tail_off
	tail.formation = 0xABCD
	_ = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, seeker.x, u16(0x1000))
	testing.expect_value(t, seeker.y, u16(0x0FCE))
	testing.expect_value(t, target.formation, middle_off)
	testing.expect_value(t, middle.formation, tail_off)
	testing.expect_value(t, tail.formation, seeker_off)

	// Kind 0x10 is slot 0 of this side. Side 1 is ships[1][0].
	reset(ds, ship)
	arm(ship, 0x1000, 0x1000, 0, 1, 0x80)
	ship.heading = 0x03
	ds.current_side = 1
	arm(&ds.ships[1][0], 0x1000, 0x1000, 0, 1, 0x80)
	ds.ships[1][0].heading = 0x30
	_ = dispatch_seek(m, si, 0x10, 0x80, 0)
	testing.expect_value(t, ship.heading, u8(0x30))
	testing.expect_value(t, ship.x, u16(0x1032))
	testing.expect_value(t, ds.ships[1][0].formation, si)

	// A nearer planet shrinks BX. The farther one is then above the limit,
	// so the heading stored by the first hit stays absent and the distance
	// stays 0. The returned word is that distance.
	reset(ds, ship)
	ds.objects_per_level = 2
	place_planet(&ds.planets[0][0], 0x82, 0x1000, 0x1000, 0)
	place_planet(&ds.planets[0][1], 0x82, 0x1000, 0x0E00, 0)
	left := dispatch_seek(m, si, 2, 0x80, 0x1111)
	testing.expect_value(t, left, u16(0))
	testing.expect_value(t, ship.seek_distance, u16(0))
	testing.expect_value(t, ship.heading, u8(0x03))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.impulse, u8(0xA0))

	// No tagged planet leaves the opening limit. Kind 1 with nothing to
	// see leaves the sentinel. An untagged other plane decrements it once.
	reset(ds, ship)
	left = dispatch_seek(m, si, 2, 0x80, 0)
	testing.expect_value(t, left, u16(0x3E80))
	reset(ds, ship)
	left = dispatch_seek(m, si, 1, 0x80, 0)
	testing.expect_value(t, left, u16(0x9C40))
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x01, 0x1000, 0x1000, 1)
	left = dispatch_seek(m, si, 1, 0x80, 0)
	testing.expect_value(t, left, u16(0x9C3F))

	// Kind 4 with no energy leaves the base offset. Side 5 is bases[1].
	reset(ds, ship)
	left = dispatch_seek(m, si, 4, 0x80, 0)
	testing.expect_value(t, left, u16(0x9014))
	ds.current_side = 5
	ship.seek = 0x04
	left = dispatch_seek(m, si, 4, 0x80, 0)
	testing.expect_value(t, left, u16(0x9022))

	// Kind 0x0B stores 0x4E20 before the energy test, including the return.
	reset(ds, ship)
	ship.energy = 0x0BB9
	left = dispatch_seek(m, si, 0x0B, 0x80, 0x1111)
	testing.expect_value(t, left, u16(0x4E20))

	// Kind 0x0D above 0xFFF0 keeps BX. A stored distance replaces it.
	// Kind 0 keeps the incoming word.
	reset(ds, ship)
	ship.homing_x = 0x1000
	ship.homing_y = 0x1000
	ship.homing_level = 0
	left = dispatch_seek(m, si, 0x0D, 0x80, 0xFFF1)
	testing.expect_value(t, left, u16(0xFFF1))
	ship.seek = 0x0D
	ship.impulse = 0xAB
	ship.heading = 0x03
	left = dispatch_seek(m, si, 0x0D, 0x80, 0)
	testing.expect_value(t, left, u16(0))
	left = dispatch_seek(m, si, 0, 0x80, 0x1111)
	testing.expect_value(t, left, u16(0x1111))

	// A dead join leaves the target offset. A far join leaves the distance.
	// A close join leaves the step-table word for heading low bits 0.
	reset(ds, ship)
	arm(seeker, 0x1000, 0x1000, 0, 1, 0x80)
	left = dispatch_seek(m, seeker_off, 0x11, 0x80, 0x1111)
	testing.expect_value(t, left, ship_at(0, 1))
	arm(target, 0x1000, 0x0E00, 0, 1, 0x80)
	left = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, left, u16(0x200))
	target.y = 0x1000
	target.heading = 0x30
	target.flags = 0x80
	left = dispatch_seek(m, seeker_off, 0x11, 0x80, 0)
	testing.expect_value(t, left, u16(0x38CC))
}

@(test)
test_steer_side_ships :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	reset :: proc(ds: ^DS_Segment) {
		for side in 0 ..< 4 {
			for index in 0 ..< 4 {
				ds.ships[side][index] = {}
			}
		}
		ds.objects_per_level = 0
		ds.current_side = 0xAA
		ds.team_tag = 0xFF
		ds.byte_a281 = 0xFF
		ds.planets[0][0] = {}
		ds.bases[0] = {}
		ds.bases[1] = {}
		ds.bases[2] = {}
		ds.bases[3] = {}
	}

	arm :: proc(ship: ^Ship_Record) {
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 0
		ship.heading = 0x03
		ship.impulse = 0xAB
		ship.warp = 5
		ship.team = 1
		ship.own_side = 0
		ship.fire_control = 0
		ship.flags = 0x80
		ship.energy = 0xFFFF
	}

	place_planet :: proc(planet: ^[11]u8, kind: u8) {
		planet^ = {}
		planet[0] = kind
		planet[1] = 0x00
		planet[2] = 0x10
		planet[3] = 0x00
		planet[4] = 0x10
		planet[5] = 0
		planet[0x0A] = 0xFF
	}

	// No seek and no shot stores the side and leaves BX alone.
	reset(ds)
	left := steer_side_ships(m, 2, 0x20, 0x1234)
	testing.expect_value(t, left, u16(0x1234))
	testing.expect_value(t, ds.current_side, u8(2))
	testing.expect_value(t, ds.team_tag, u8(0xFF))
	testing.expect_value(t, ds.byte_a281, u8(0xFF))

	// Side 1 uses tag 0x40. Kind 2 paces the tagged planet. Kind 1 on a
	// later slot sees that tag and stores seek 0x80. Side 0 is not visited.
	reset(ds)
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x42)
	arm(&ds.ships[1][0])
	ds.ships[1][0].seek = 0x02
	arm(&ds.ships[1][2])
	ds.ships[1][2].seek = 0x01
	ds.ships[0][0].seek = 0x02
	left = steer_side_ships(m, 1, 0x40, 0)
	testing.expect_value(t, ds.current_side, u8(1))
	testing.expect_value(t, ds.ships[1][0].seek_distance, u16(0))
	testing.expect_value(t, ds.ships[1][0].warp, u8(0))
	testing.expect_value(t, ds.ships[1][0].impulse, u8(0xA0))
	testing.expect_value(t, ds.ships[1][0].heading, u8(0x03))
	testing.expect_value(t, ds.ships[1][2].seek, u8(0x80))
	testing.expect_value(t, ds.ships[1][2].seek_distance, u16(0xFFFF))
	testing.expect_value(t, ds.ships[0][0].seek, u8(0x02))
	testing.expect_value(t, ds.team_tag, u8(0xFF))

	// The wrong tag does not pace that planet.
	reset(ds)
	ds.objects_per_level = 1
	place_planet(&ds.planets[0][0], 0x42)
	arm(&ds.ships[1][0])
	ds.ships[1][0].seek = 0x02
	left = steer_side_ships(m, 1, 0x80, 0)
	testing.expect_value(t, ds.ships[1][0].seek_distance, u16(0xFFFF))
	testing.expect_value(t, ds.ships[1][0].warp, u8(5))
	testing.expect_value(t, left, u16(0x3E80))

	// Shot 3 and shot 0x80 are not steered. Shot 4 and shot 0x7F are.
	// A same-point enemy snaps the low nibble to 8 and leaves BX 0.
	reset(ds)
	arm(&ds.ships[0][0])
	ds.ships[0][0].shot = 3
	ds.ships[0][0].shot_x = 0x1000
	ds.ships[0][0].shot_y = 0x1000
	ds.ships[0][0].shot_heading = 0x0005
	arm(&ds.ships[1][0])
	ds.ships[1][0].team = 2
	left = steer_side_ships(m, 0, 0x80, 0x1111)
	testing.expect_value(t, ds.byte_a281, u8(0xFF))
	testing.expect_value(t, ds.ships[0][0].shot_heading, u16(0x0005))
	testing.expect_value(t, left, u16(0x1111))

	ds.ships[0][0].shot = 4
	left = steer_side_ships(m, 0, 0x80, 0x1111)
	testing.expect_value(t, ds.byte_a281, u8(8))
	testing.expect_value(t, ds.ships[0][0].shot_heading, u16(0x0008))
	testing.expect_value(t, left, u16(0))

	ds.byte_a281 = 0xFF
	ds.ships[0][0].shot = 0x80
	ds.ships[0][0].shot_heading = 0x0005
	left = steer_side_ships(m, 0, 0x80, 0x1111)
	testing.expect_value(t, ds.byte_a281, u8(0xFF))
	testing.expect_value(t, ds.ships[0][0].shot_heading, u16(0x0005))

	ds.ships[0][0].shot = 0x7F
	left = steer_side_ships(m, 0, 0x80, 0x1111)
	testing.expect_value(t, ds.byte_a281, u8(8))
	testing.expect_value(t, ds.ships[0][0].shot_heading, u16(0x0008))
	testing.expect_value(t, left, u16(0))

	// Kind 2 with no planet leaves BX at 0x3E80. The next ship's homing
	// seek sees that word, not the 0xFFF1 this call was entered with.
	reset(ds)
	arm(&ds.ships[0][0])
	ds.ships[0][0].seek = 0x02
	arm(&ds.ships[0][1])
	ds.ships[0][1].seek = 0x0D
	ds.ships[0][1].homing_x = 0x1000
	ds.ships[0][1].homing_y = 0x1000
	ds.ships[0][1].homing_level = 0
	left = steer_side_ships(m, 0, 0x80, 0xFFF1)
	testing.expect_value(t, ds.ships[0][0].seek, u8(0x02))
	testing.expect_value(t, ds.ships[0][0].seek_distance, u16(0xFFFF))
	testing.expect_value(t, ds.ships[0][1].seek, u8(0x80))
	testing.expect_value(t, ds.ships[0][1].seek_distance, u16(0))
	testing.expect_value(t, ds.ships[0][1].heading, u8(0x83))
	testing.expect_value(t, ds.ships[0][1].impulse, u8(0))
	testing.expect_value(t, left, u16(0))

	// No steer on the first ship, so 0xFFF1 still reaches the homing seek.
	reset(ds)
	arm(&ds.ships[0][0])
	ds.ships[0][0].shot = 3
	arm(&ds.ships[0][1])
	ds.ships[0][1].seek = 0x0D
	ds.ships[0][1].homing_x = 0x1000
	ds.ships[0][1].homing_y = 0x1000
	ds.ships[0][1].homing_level = 0
	left = steer_side_ships(m, 0, 0x80, 0xFFF1)
	testing.expect_value(t, ds.ships[0][1].seek, u8(0x80))
	testing.expect_value(t, ds.ships[0][1].heading, u8(0x03))
	testing.expect_value(t, ds.ships[0][1].impulse, u8(0xAB))
	testing.expect_value(t, ds.ships[0][1].seek_distance, u16(0xFFFF))
	testing.expect_value(t, left, u16(0xFFF1))

	// A steered shot with no target leaves BX at 0x0BB8, which is below
	// 0xFFF0, so the next homing seek stores instead of bailing out.
	reset(ds)
	arm(&ds.ships[0][0])
	ds.ships[0][0].shot = 4
	ds.ships[0][0].shot_x = 0x1000
	ds.ships[0][0].shot_y = 0x1000
	ds.ships[0][0].shot_heading = 0x0005
	arm(&ds.ships[0][1])
	ds.ships[0][1].seek = 0x0D
	ds.ships[0][1].homing_x = 0x1000
	ds.ships[0][1].homing_y = 0x1000
	ds.ships[0][1].homing_level = 0
	left = steer_side_ships(m, 0, 0x80, 0xFFF1)
	testing.expect_value(t, ds.byte_a281, u8(0x05))
	testing.expect_value(t, ds.ships[0][0].shot_heading, u16(0x0005))
	testing.expect_value(t, ds.ships[0][1].heading, u8(0x83))
	testing.expect_value(t, ds.ships[0][1].impulse, u8(0))
	testing.expect_value(t, ds.ships[0][1].seek, u8(0x80))
	testing.expect_value(t, left, u16(0))

	// Seek 0xE0 has low 5 bits clear. Seek 0x21 is kind 1.
	reset(ds)
	arm(&ds.ships[0][0])
	ds.ships[0][0].seek = 0xE0
	ds.ships[0][0].seek_distance = 0x1111
	left = steer_side_ships(m, 0, 0x80, 0x2222)
	testing.expect_value(t, ds.ships[0][0].seek, u8(0xE0))
	testing.expect_value(t, ds.ships[0][0].seek_distance, u16(0x1111))
	testing.expect_value(t, left, u16(0x2222))
	ds.ships[0][3].seek = 0x21
	arm(&ds.ships[0][3])
	ds.ships[0][3].seek = 0x21
	left = steer_side_ships(m, 0, 0x80, 0)
	testing.expect_value(t, ds.ships[0][3].seek, u8(0x80))
	testing.expect_value(t, left, u16(0x9C40))

	// Side 3 slot 3 is the last record. Side 0 slot 3 stays put.
	reset(ds)
	ds.ships[3][3].seek = 0x01
	ds.ships[0][3].seek = 0x01
	left = steer_side_ships(m, 3, 0x10, 0)
	testing.expect_value(t, ds.current_side, u8(3))
	testing.expect_value(t, ds.ships[3][3].seek, u8(0x80))
	testing.expect_value(t, ds.ships[0][3].seek, u8(0x01))
	testing.expect_value(t, left, u16(0x9C40))
}

@(test)
test_steer_every_side :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	reset :: proc(ds: ^DS_Segment) {
		for side in 0 ..< 4 {
			for index in 0 ..< 4 {
				ds.ships[side][index] = {}
			}
		}
		ds.objects_per_level = 0
		ds.current_side = 0xAA
		ds.team_tag = 0xFF
		ds.byte_a281 = 0xFF
		for index in 0 ..< 4 {
			ds.planets[0][index] = {}
			ds.bases[index] = {}
		}
	}

	arm :: proc(ship: ^Ship_Record) {
		ship.x = 0x1000
		ship.y = 0x1000
		ship.plane = 0
		ship.heading = 0x03
		ship.impulse = 0xAB
		ship.warp = 5
		ship.team = 1
		ship.own_side = 0
		ship.fire_control = 0
		ship.flags = 0x80
		ship.energy = 0xFFFF
	}

	place_planet :: proc(planet: ^[11]u8, kind: u8, x, y: u16) {
		planet^ = {}
		planet[0] = kind
		planet[1] = u8(x)
		planet[2] = u8(x >> 8)
		planet[3] = u8(y)
		planet[4] = u8(y >> 8)
		planet[5] = 0
		planet[0x0A] = 0xFF
	}

	// Each side's tag matches one planet. A shared tag of 0x80 would
	// pace the same-point planet and clear every warp. Side 1's gap of
	// 0x200 keeps warp 5 and stores heading 8. Side 2's negative X is
	// heading 4. Side 3's positive X is heading 0x0C.
	reset(ds)
	ds.objects_per_level = 4
	place_planet(&ds.planets[0][0], 0x82, 0x1000, 0x1000)
	place_planet(&ds.planets[0][1], 0x42, 0x1000, 0x0E00)
	place_planet(&ds.planets[0][2], 0x22, 0x1200, 0x1000)
	place_planet(&ds.planets[0][3], 0x12, 0x0E00, 0x1000)
	for side in 0 ..< 4 {
		arm(&ds.ships[side][0])
		ds.ships[side][0].seek = 0x02
	}
	left := steer_every_side(m, 0xFFF1)
	testing.expect_value(t, ds.current_side, u8(3))
	testing.expect_value(t, ds.team_tag, u8(0xFF))
	testing.expect_value(t, ds.ships[0][0].seek, u8(0x02))
	testing.expect_value(t, ds.ships[0][0].seek_distance, u16(0))
	testing.expect_value(t, ds.ships[0][0].warp, u8(0))
	testing.expect_value(t, ds.ships[0][0].impulse, u8(0xA0))
	testing.expect_value(t, ds.ships[0][0].heading, u8(0x03))
	testing.expect_value(t, ds.ships[1][0].seek, u8(0x02))
	testing.expect_value(t, ds.ships[1][0].seek_distance, u16(0x200))
	testing.expect_value(t, ds.ships[1][0].warp, u8(5))
	testing.expect_value(t, ds.ships[1][0].impulse, u8(0xAB))
	testing.expect_value(t, ds.ships[1][0].heading, u8(0x83))
	testing.expect_value(t, ds.ships[2][0].seek_distance, u16(0x200))
	testing.expect_value(t, ds.ships[2][0].warp, u8(5))
	testing.expect_value(t, ds.ships[2][0].heading, u8(0x43))
	testing.expect_value(t, ds.ships[3][0].seek_distance, u16(0x200))
	testing.expect_value(t, ds.ships[3][0].warp, u8(5))
	testing.expect_value(t, ds.ships[3][0].heading, u8(0xC3))
	testing.expect_value(t, left, u16(0x200))

	// A shot of 4 with no enemy replaces BX. Side 3's homing seek was
	// entered from 0xFFF1, and the replaced word is what makes it store.
	reset(ds)
	arm(&ds.ships[0][0])
	ds.ships[0][0].shot = 4
	ds.ships[0][0].shot_x = 0x1000
	ds.ships[0][0].shot_y = 0x1000
	ds.ships[0][0].shot_heading = 0x0005
	arm(&ds.ships[3][0])
	ds.ships[3][0].seek = 0x0D
	ds.ships[3][0].homing_x = 0x1000
	ds.ships[3][0].homing_y = 0x1000
	ds.ships[3][0].homing_level = 0
	left = steer_every_side(m, 0xFFF1)
	testing.expect_value(t, ds.byte_a281, u8(0x05))
	testing.expect_value(t, ds.ships[0][0].shot_heading, u16(0x0005))
	testing.expect_value(t, ds.ships[3][0].seek, u8(0x80))
	testing.expect_value(t, ds.ships[3][0].seek_distance, u16(0))
	testing.expect_value(t, ds.ships[3][0].heading, u8(0x83))
	testing.expect_value(t, ds.ships[3][0].impulse, u8(0))
	testing.expect_value(t, ds.current_side, u8(3))
	testing.expect_value(t, left, u16(0))

	// No shot and no seek returns the incoming word. Side 3 still runs.
	reset(ds)
	left = steer_every_side(m, 0x1234)
	testing.expect_value(t, left, u16(0x1234))
	testing.expect_value(t, ds.current_side, u8(3))
	testing.expect_value(t, ds.team_tag, u8(0xFF))
	testing.expect_value(t, ds.byte_a281, u8(0xFF))
}

@(test)
test_store_warp_impulse :: proc(t: ^testing.T) {
	ship: Ship_Record

	// Warp is AL. The desired impulse nibble becomes 0xB.
	ship.impulse = 0x21
	ship.energy = 0x1111
	store_warp_impulse(&ship, 5)
	testing.expect_value(t, ship.warp, u8(5))
	testing.expect_value(t, ship.impulse, u8(0xB1))
	testing.expect_value(t, ship.energy, u16(0x1111))

	ship.impulse = 0x0F
	store_warp_impulse(&ship, 0x0A)
	testing.expect_value(t, ship.warp, u8(0x0A))
	testing.expect_value(t, ship.impulse, u8(0xBF))

	ship.impulse = 0xAB
	store_warp_impulse(&ship, 0)
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.impulse, u8(0xBB))
}

@(test)
test_drop_impulse :: proc(t: ^testing.T) {
	ship: Ship_Record

	// Bit 2 clear leaves the impulse alone.
	ship.byte_16 = 0
	ship.byte_2a = 0
	ship.impulse = 0xB5
	ship.warp = 7
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB5))
	testing.expect_value(t, ship.warp, u8(7))

	// Byte 0x2A above 3 returns. 3 itself is still in range.
	ship.byte_16 = 0x04
	ship.byte_2a = 4
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB5))
	ship.byte_2a = 3
	ship.impulse = 0xB3
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB3))

	// A nibble above 3 decrements. The high nibble stays.
	ship.impulse = 0xB4
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0xB3))
	ship.byte_2a = 0
	ship.impulse = 0x0F
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x0E))
	ship.byte_16 = 0xFF
	ship.byte_2a = 3
	ship.impulse = 0x45
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x44))
	ship.byte_16 = 0x04
	ship.byte_2a = 0
	ship.impulse = 0x04
	drop_impulse(&ship)
	testing.expect_value(t, ship.impulse, u8(0x03))
}

@(test)
test_raise_ship_flags :: proc(t: ^testing.T) {
	ship: Ship_Record

	// Invisibility 0 skips bit 4. Energy at or below 0x7530 sets bit 5.
	ship.flags = 0x80
	ship.invisibility = 0
	raise_ship_flags(&ship, 0)
	testing.expect_value(t, ship.flags, u8(0xA0))

	ship.flags = 0
	ship.invisibility = 1
	raise_ship_flags(&ship, 0x7530)
	testing.expect_value(t, ship.flags, u8(0x30))

	// Energy above 0x7530 leaves bit 5 clear. Bit 4 still sticks.
	ship.flags = 0x01
	ship.invisibility = 1
	raise_ship_flags(&ship, 0x7531)
	testing.expect_value(t, ship.flags, u8(0x11))

	ship.flags = 0x80
	ship.invisibility = 0
	raise_ship_flags(&ship, 0x7531)
	testing.expect_value(t, ship.flags, u8(0x80))

	ship.flags = 0xC0
	ship.invisibility = 0xFF
	raise_ship_flags(&ship, 0)
	testing.expect_value(t, ship.flags, u8(0xF0))
}

@(test)
test_checksum_a800 :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)

	// The stub returns and writes nothing. The original would subtract
	// these words from AX and reset unless the 16-bit sum is 0.
	ds_byte := m.ds[0]
	cs_byte := m.cs[0xA800]
	checksum_a800()
	testing.expect_value(t, m.ds[0], ds_byte)
	testing.expect_value(t, m.cs[0xA800], cs_byte)

	sum: u32 = 0
	for i in 0 ..< 0x233 {
		off := 0xA800 + i * 2
		sum += u32(m.cs[off]) | u32(m.cs[off + 1]) << 8
	}
	testing.expect_value(t, u16(sum), u16(0))
}

@(test)
test_update_all_ships :: proc(t: ^testing.T) {
	m := new(Machine)
	defer free(m)
	load_embedded(m)
	ds := transmute(^DS_Segment)&m.ds

	// galaxy_levels 0 still enters level 0. Count 0 visits no planet,
	// and that entry clears byte_a280.
	ds.galaxy_levels = 0
	ds.objects_per_level = 0
	ds.byte_a280 = 0xFF
	ds.planets[0][0][0] = 0x5A
	ds.planets[0][0][6] = 0x3C

	// Frame 4 ages debris. A lifetime of 2 becomes 1. A lifetime of 1
	// becomes 0. An empty slot stays empty.
	ds.frame_count = 4
	ds.debris[0][0] = 2
	ds.debris[0][1] = 0x11
	ds.debris[47][0] = 1
	ds.debris[47][6] = 0x22
	ds.debris[1][0] = 0
	ds.debris[1][3] = 0xEE

	// A lifetime of 2 decrements on every call. Stock does not move,
	// and the side-end tail does not wipe the base or the score.
	for side in 0 ..< 4 {
		for &mine in ds.mines[side] {
			mine[0] = 0
		}
	}
	ds.mines[0][0][0] = 2
	ds.mines[0][0][1] = 0x44
	ds.bases[0][6] = 9
	ds.bases[0][8] = 0x34
	ds.bases[0][9] = 0x12
	ds.side_score[0] = 0x1234

	// A nonzero side_end returns after the ship walk. Flag 0x04 is
	// dead and nonzero, so each side decrements it once.
	ds.current_side = 0xAA
	ds.byte_a295 = 0xFF
	for side in 0 ..< 4 {
		ds.side_end[side] = 1
		for ship in 0 ..< 4 {
			ds.ships[side][ship].flags = 0x04
		}
	}
	ds.ships[1][2].flags = 0x05
	ds.ships[2][3].flags = 0x11
	ds.ships[3][1].flags = 0x02
	ds.ships[3][3].flags = 0x06

	update_all_ships(m)

	testing.expect_value(t, ds.byte_a280, u8(0))
	testing.expect_value(t, ds.planets[0][0][0], u8(0x5A))
	testing.expect_value(t, ds.planets[0][0][6], u8(0x3C))

	testing.expect_value(t, ds.debris[0][0], u8(1))
	testing.expect_value(t, ds.debris[0][1], u8(0x11))
	testing.expect_value(t, ds.debris[47][0], u8(0))
	testing.expect_value(t, ds.debris[47][6], u8(0x22))
	testing.expect_value(t, ds.debris[1][0], u8(0))
	testing.expect_value(t, ds.debris[1][3], u8(0xEE))

	testing.expect_value(t, ds.mines[0][0][0], u8(1))
	testing.expect_value(t, ds.mines[0][0][1], u8(0x44))
	testing.expect_value(t, ds.bases[0][6], u8(9))
	testing.expect_value(t, ds.bases[0][8], u8(0x34))
	testing.expect_value(t, ds.bases[0][9], u8(0x12))
	testing.expect_value(t, ds.side_score[0], u16(0x1234))

	for side in 0 ..< 4 {
		testing.expect_value(t, ds.side_end[side], u8(1))
		for ship in 0 ..< 4 {
			if side == 1 && ship == 2 do continue
			if side == 2 && ship == 3 do continue
			if side == 3 && (ship == 1 || ship == 3) do continue
			testing.expect_value(t, ds.ships[side][ship].flags, u8(0x03))
		}
	}
	testing.expect_value(t, ds.ships[1][2].flags, u8(0x04))
	testing.expect_value(t, ds.ships[2][3].flags, u8(0x10))
	testing.expect_value(t, ds.ships[3][1].flags, u8(0x01))
	testing.expect_value(t, ds.ships[3][3].flags, u8(0x05))
	testing.expect_value(t, ds.current_side, u8(3))
	testing.expect_value(t, ds.byte_a295, u8(0))
}

@(test)
test_pick_ship_command :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record

	// Bit 6 and energy at 0x1F4 returns destruct and skips the tail.
	ship.flags = 0x80
	ship.byte_16 = 0x40
	ship.energy = 0x1F4
	ship.torpedoes = 5
	ship.seek = 2
	ship.seek_distance = 0
	ship.invisibility = 0xFF
	ship.byte_29 = 0x01
	ship.warp = 9
	ds.frame_count = 0
	got := pick_ship_command(ds, &ship, 0)
	testing.expect_value(t, got, u8(0x5A))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.byte_29, u8(0x01))
	testing.expect_value(t, ship.torpedoes, u8(5))
	testing.expect_value(t, ship.energy, u16(0x1F4))
	testing.expect_value(t, ship.warp, u8(9))

	// 0x1F5 is above the destruct test and still at or below 0x1B58,
	// so the torpedo stock is not consulted.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0x40
	ship.energy = 0x1F5
	ship.torpedoes = 5
	ship.weapons_cooldown = 0
	ship.invisibility = 0
	ship.byte_29 = 0xF0
	got = pick_ship_command(ds, &ship, 0x7531)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.byte_29, u8(0xF0))
	testing.expect_value(t, ship.torpedoes, u8(5))

	// 0x1B58 itself still takes that early raise. Bit 4 and bit 5 stick.
	ship.energy = 0x1B58
	ship.flags = 0x01
	ship.invisibility = 1
	ship.byte_29 = 0xF0
	got = pick_ship_command(ds, &ship, 0x7530)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0x31))

	// Above 0x1B58 the torpedo path runs. Bit 6 is inside the 0x63 mask.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0x40
	ship.energy = 0x1B59
	ship.torpedoes = 1
	ship.invisibility = 0
	ship.byte_29 = 0xF0
	got = pick_ship_command(ds, &ship, 0xFFFF)
	testing.expect_value(t, got, u8(0x20))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.torpedoes, u8(1))
	testing.expect_value(t, ship.byte_29, u8(0xF0))

	// Bit 1 alone at low energy raises flags and does not fire.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0x02
	ship.energy = 0
	ship.torpedoes = 9
	ship.invisibility = 0
	got = pick_ship_command(ds, &ship, 0x7531)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.torpedoes, u8(9))

	// No 0x42 bit: byte 0x16 bit 0 still arms a torpedo.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0x01
	ship.energy = 0
	ship.torpedoes = 1
	ship.invisibility = 1
	got = pick_ship_command(ds, &ship, 0)
	testing.expect_value(t, got, u8(0x20))
	testing.expect_value(t, ship.flags, u8(0xB0))

	// A shot already out raises flags and leaves BL clear.
	ship.shot = 1
	ship.flags = 0x80
	ship.invisibility = 0
	ship.byte_29 = 0xF0
	got = pick_ship_command(ds, &ship, 0x7531)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.shot, u8(1))

	// Cooldown blocks the torpedo. Seek 2 then fills BL from the tail.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0x01
	ship.torpedoes = 1
	ship.weapons_cooldown = 1
	ship.seek = 2
	ship.seek_distance = 0
	ship.invisibility = 0
	ship.byte_29 = 0x01
	ds.frame_count = 0
	got = pick_ship_command(ds, &ship, 0x7531)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.byte_29, u8(0x03))
	testing.expect_value(t, ship.weapons_cooldown, u8(1))

	// Seek low 5 bits of 6 inside 0x0FA0 fires even when byte 0x16 is 0.
	// The tail compares the whole seek byte, so 0x26 does not become a mine.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0
	ship.torpedoes = 1
	ship.seek = 0x26
	ship.seek_distance = 0
	ship.byte_29 = 0xF2
	ship.invisibility = 0
	got = pick_ship_command(ds, &ship, 0xFFFF)
	testing.expect_value(t, got, u8(0x20))
	testing.expect_value(t, ship.byte_29, u8(0xF0))

	// Distance 0x0FA0 does not take that skip. It is also above the
	// mine limit 0xFA, so BL stays 0 and the flags lose bits 4 and 5.
	ship = {}
	ship.flags = 0xF0
	ship.torpedoes = 1
	ship.seek = 6
	ship.seek_distance = 0x0FA0
	ship.invisibility = 0xFF
	ship.byte_29 = 0xF2
	ds.frame_count = 0
	got = pick_ship_command(ds, &ship, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0xC0))
	testing.expect_value(t, ship.byte_29, u8(0xF0))

	// One below 0x0FA0 fires the torpedo, and that BL blocks the mine.
	ship.flags = 0x80
	ship.seek_distance = 0x0F9F
	ship.invisibility = 0
	ship.byte_29 = 0xF2
	got = pick_ship_command(ds, &ship, 0xFFFF)
	testing.expect_value(t, got, u8(0x20))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.byte_29, u8(0xF0))

	// Phasers skip raise_ship_flags. A seek of 2 would be a mine, and
	// the torpedo byte already in BL wins.
	ship = {}
	ship.flags = 0xF0
	ship.byte_16 = 0x10
	ship.torpedoes = 0
	ship.seek = 2
	ship.seek_distance = 0
	ship.invisibility = 0xFF
	ship.byte_29 = 0x01
	ds.frame_count = 0
	got = pick_ship_command(ds, &ship, 0)
	testing.expect_value(t, got, u8(0x50))
	testing.expect_value(t, ship.flags, u8(0xF0))
	testing.expect_value(t, ship.byte_29, u8(0x03))

	// Cooldown on that path raises flags instead of storing 0x50.
	ship.weapons_cooldown = 1
	ship.flags = 0x80
	ship.invisibility = 1
	ship.seek = 0
	ship.byte_29 = 0xF0
	got = pick_ship_command(ds, &ship, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0xB0))

	// A shot in flight also raises instead of storing 0x50.
	ship = {}
	ship.flags = 0x80
	ship.byte_16 = 0x10
	ship.shot = 4
	ship.invisibility = 0
	ship.byte_29 = 0xF0
	got = pick_ship_command(ds, &ship, 0x7531)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.shot, u8(4))

	// Nothing armed clears flag bits 4 and 5. Invisibility does not
	// put bit 4 back, because raise_ship_flags does not run.
	ship = {}
	ship.flags = 0xFF
	ship.invisibility = 0xFF
	ship.byte_29 = 0xF3
	got = pick_ship_command(ds, &ship, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.flags, u8(0xCF))
	testing.expect_value(t, ship.byte_29, u8(0xF1))

	// Mine commands. Bit 1 and energy 0 reach the tail with BL clear
	// and leave the other flag bits alone.
	mine :: proc(ds: ^DS_Segment, ship: ^Ship_Record, seek: u8, distance: u16, frame: u16) -> u8 {
		ship^ = {}
		ship.flags = 0x80
		ship.byte_16 = 0x02
		ship.energy = 0
		ship.seek = seek
		ship.seek_distance = distance
		ship.byte_29 = 0xF0
		ship.invisibility = 0
		ds.frame_count = frame
		return pick_ship_command(ds, ship, 0x7531)
	}
	got = mine(ds, &ship, 2, 0x50, 0)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.byte_29, u8(0xF2))
	got = mine(ds, &ship, 3, 0, 0)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.byte_29, u8(0xF2))
	got = mine(ds, &ship, 0x0A, 0x50, 0)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.byte_29, u8(0xF2))
	got = mine(ds, &ship, 0x0B, 0, 4)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.byte_29, u8(0xF2))

	// Frame low bits 0 and 1 block mask 0x03. The high byte is not read.
	got = mine(ds, &ship, 2, 0, 1)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.byte_29, u8(0xF2))
	got = mine(ds, &ship, 2, 0, 0x0104)
	testing.expect_value(t, got, u8(0x4D))
	got = mine(ds, &ship, 2, 0x51, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.byte_29, u8(0xF2))

	// Seek 9 uses the same limit and clears bit 1.
	got = mine(ds, &ship, 9, 0x50, 0)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.byte_29, u8(0xF0))

	// Seek 6 uses limit 0xFA and mask 0x0F, and clears bit 1.
	got = mine(ds, &ship, 6, 0xFA, 0)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.byte_29, u8(0xF0))
	got = mine(ds, &ship, 6, 0xFB, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.byte_29, u8(0xF0))
	got = mine(ds, &ship, 6, 0, 1)
	testing.expect_value(t, got, u8(0))
	got = mine(ds, &ship, 6, 0, 0x10)
	testing.expect_value(t, got, u8(0x4D))
	got = mine(ds, &ship, 6, 0, 0x0110)
	testing.expect_value(t, got, u8(0x4D))
	testing.expect_value(t, ship.byte_29, u8(0xF0))

	// Any other whole seek byte clears bit 1 and stores nothing.
	got = mine(ds, &ship, 1, 0, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.byte_29, u8(0xF0))
	got = mine(ds, &ship, 0x82, 0, 0)
	testing.expect_value(t, got, u8(0))
	testing.expect_value(t, ship.byte_29, u8(0xF0))
}

@(test)
test_count_tagged_planets :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record
	ship.flags = 0x80
	ship.plane = 0
	ds.current_side = 0
	ds.objects_per_level = 0
	ds.planets[0][0][0] = 0x80
	ds.planets[0][0][1] = 0xEE

	// A zero count visits nothing.
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))
	testing.expect_value(t, ds.planets[0][0][0], u8(0x80))
	testing.expect_value(t, ds.planets[0][0][1], u8(0xEE))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.plane, u8(0))

	ds.objects_per_level = 1
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ds.planets[0][0][0] = 0x7F
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))
	ds.planets[0][0][0] = 0xFF
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))

	// Sides 1 through 3 are the team tags. Side 4 is 0x08. Side 7 is 0x01.
	ds.current_side = 1
	ds.planets[0][0][0] = 0x40
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ds.planets[0][0][0] = 0x80
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))
	ds.current_side = 2
	ds.planets[0][0][0] = 0x20
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ds.current_side = 3
	ds.planets[0][0][0] = 0x10
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ds.current_side = 4
	ds.planets[0][0][0] = 0x08
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ds.planets[0][0][0] = 0x80
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))
	ds.current_side = 7
	ds.planets[0][0][0] = 0x01
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))

	// A byte shift of 8 or more yields 0, so every type misses.
	ds.current_side = 8
	ds.planets[0][0][0] = 0xFF
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))
	ds.current_side = 0xFF
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))

	// Only the type byte is tested. Two of three records match side 0.
	ds.current_side = 0
	ds.objects_per_level = 3
	ds.planets[0][0][0] = 0x80
	ds.planets[0][1][0] = 0
	ds.planets[0][1][1] = 0x80
	ds.planets[0][2][0] = 0xC0
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(2))
	testing.expect_value(t, ds.planets[0][1][1], u8(0x80))

	// Plane 1 is the second array. Planes 3 and above share the fourth.
	ship.plane = 1
	ds.objects_per_level = 1
	ds.planets[1][0][0] = 0
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))
	ds.planets[1][0][0] = 0x80
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ship.plane = 2
	ds.planets[2][0][0] = 0x80
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ship.plane = 3
	ds.planets[3][0][0] = 0x80
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ship.plane = 4
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	ship.plane = 0xFF
	ds.planets[3][0][0] = 0
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(0))

	// Count 0x51 on level 0 includes the first record of level 1.
	ship.plane = 0
	ds.objects_per_level = 0x51
	for i in 0 ..< 0x50 {
		ds.planets[0][i][0] = 0
	}
	ds.planets[1][0][0] = 0x80
	testing.expect_value(t, count_tagged_planets(ds, &ship), u8(1))
	testing.expect_value(t, ship.plane, u8(0))
}

@(test)
test_fire_torpedo :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record

	// A cooldown beeps and leaves the shot fields. Shot 0x11 stays.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.weapons_cooldown = 1
	ship.shot = 0x11
	ship.torpedoes = 2
	ship.heading = 0xA3
	ship.impulse = 0x0A
	ship.flags = 0x80
	ship.warp = 1
	ship.x = 0x1111
	ship.y = 0x2222
	ship.plane = 3
	ship.shot_heading = 0xABCD
	ship.shot_x = 0x0102
	ship.shot_y = 0x0304
	ship.shot_level = 9
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(1))
	testing.expect_value(t, ship.shot, u8(0x11))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))
	testing.expect_value(t, ship.shot_x, u16(0x0102))
	testing.expect_value(t, ship.shot_y, u16(0x0304))
	testing.expect_value(t, ship.shot_level, u8(9))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0x0A))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.x, u16(0x1111))
	testing.expect_value(t, ship.y, u16(0x2222))
	testing.expect_value(t, ship.plane, u8(3))

	// Any nonzero shot beeps, including bit 7 alone. Cooldown 0 is not the cause.
	ship.weapons_cooldown = 0
	ship.shot = 0x80
	ds.sound_beep = 0x0007
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0x80))
	testing.expect_value(t, ship.weapons_cooldown, u8(0))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))
	testing.expect_value(t, ship.shot_x, u16(0x0102))

	// Side 4 matches side 0. A mismatch leaves the preloaded beep.
	ds.current_side = 4
	ds.local_side = 0
	ds.sound_beep = 0
	ship.shot = 1
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(1))

	ds.current_side = 1
	ds.local_side = 0
	ds.sound_beep = 0x0007
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(0x0007))
	testing.expect_value(t, ship.shot, u8(1))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))

	// Zero torpedoes store the heading, then beep. Shot and position stay.
	// Heading 0xA3 and impulse 0 yield 0x0903. Warp is ignored below 0x13.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.shot = 0
	ship.weapons_cooldown = 0
	ship.torpedoes = 0
	ship.heading = 0xA3
	ship.impulse = 0
	ship.flags = 0x80
	ship.warp = 0xFF
	ship.shot_heading = 0xABCD
	ship.shot_x = 0x0102
	ship.shot_y = 0x0304
	ship.shot_level = 9
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x0903))
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0))
	testing.expect_value(t, ship.weapons_cooldown, u8(0))
	testing.expect_value(t, ship.torpedoes, u8(0))
	testing.expect_value(t, ship.shot_x, u16(0x0102))
	testing.expect_value(t, ship.shot_y, u16(0x0304))
	testing.expect_value(t, ship.shot_level, u8(9))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.warp, u8(0xFF))
	testing.expect_value(t, ship.flags, u8(0x80))

	// Impulse nibble 0x09 plus 9 is 0x12. The high nibble is masked. Warp does not add.
	ship.impulse = 0xF9
	ship.warp = 1
	ds.sound_beep = 0
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1203))
	testing.expect_value(t, ship.impulse, u8(0xF9))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.torpedoes, u8(0))
	testing.expect_value(t, ds.sound_beep, u16(4))

	// Nibble 0x0A plus 9 is 0x13. That value does not skip the warp test.
	ship.impulse = 0x1A
	ship.warp = 0
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1303))
	testing.expect_value(t, ship.impulse, u8(0x1A))
	testing.expect_value(t, ship.warp, u8(0))

	ship.warp = 1
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1A03))
	testing.expect_value(t, ship.warp, u8(1))

	// Nibble 0x0F plus 9 is 0x18, then warp adds 7.
	ship.impulse = 0x0F
	ship.warp = 0xFF
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1F03))
	testing.expect_value(t, ship.impulse, u8(0x0F))

	// Flag bit 2 forces AH 0x18 and ignores impulse and warp. AL stays the heading nibble.
	ship.flags = 0x84
	ship.impulse = 0x0F
	ship.warp = 1
	ship.heading = 0xA3
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1803))
	testing.expect_value(t, ship.flags, u8(0x84))
	testing.expect_value(t, ship.impulse, u8(0x0F))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.shot, u8(0))
	testing.expect_value(t, ship.torpedoes, u8(0))

	// Two torpedoes fire once. Heading and impulse stay. The beep stays.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.flags = 0x80
	ship.torpedoes = 2
	ship.shot = 0
	ship.weapons_cooldown = 0
	ship.heading = 0xA3
	ship.impulse = 0
	ship.warp = 0
	ship.x = 0x1234
	ship.y = 0x5678
	ship.plane = 2
	ship.shot_x = 0
	ship.shot_y = 0
	ship.shot_level = 0
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.torpedoes, u8(1))
	testing.expect_value(t, ship.shot, u8(0x26))
	testing.expect_value(t, ship.weapons_cooldown, u8(6))
	testing.expect_value(t, ship.shot_x, u16(0x1234))
	testing.expect_value(t, ship.shot_y, u16(0x5678))
	testing.expect_value(t, ship.shot_level, u8(2))
	testing.expect_value(t, ship.shot_heading, u16(0x0903))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.x, u16(0x1234))
	testing.expect_value(t, ship.y, u16(0x5678))
	testing.expect_value(t, ship.plane, u8(2))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.flags, u8(0x80))
	testing.expect_value(t, ds.sound_beep, u16(0x0007))

	// Flag bit 2 still fires. Side 4 does not beep. The position words are copied whole.
	ds.current_side = 4
	ds.local_side = 0
	ship.flags = 0x04
	ship.torpedoes = 1
	ship.shot = 0
	ship.weapons_cooldown = 0
	ship.impulse = 0x0F
	ship.warp = 1
	ship.x = 0xFFFF
	ship.y = 0x0001
	ship.plane = 0xFF
	fire_torpedo(ds, &ship)
	testing.expect_value(t, ship.torpedoes, u8(0))
	testing.expect_value(t, ship.shot, u8(0x26))
	testing.expect_value(t, ship.weapons_cooldown, u8(6))
	testing.expect_value(t, ship.shot_heading, u16(0x1803))
	testing.expect_value(t, ship.shot_x, u16(0xFFFF))
	testing.expect_value(t, ship.shot_y, u16(0x0001))
	testing.expect_value(t, ship.shot_level, u8(0xFF))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0x0F))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.flags, u8(0x04))
	testing.expect_value(t, ship.x, u16(0xFFFF))
	testing.expect_value(t, ship.y, u16(0x0001))
	testing.expect_value(t, ship.plane, u8(0xFF))
	testing.expect_value(t, ds.sound_beep, u16(0x0007))
}

@(test)
test_fire_forward_phasers :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record

	// A cooldown beeps. Shot 0x11 has bit 7 clear, and the charge stays.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.weapons_cooldown = 1
	ship.shot = 0x11
	ship.torpedoes = 2
	ship.heading = 0xA3
	ship.impulse = 0x0A
	ship.flags = 0x84
	ship.warp = 1
	ship.x = 0x1111
	ship.y = 0x2222
	ship.plane = 3
	ship.shot_heading = 0xABCD
	ship.shot_x = 0x0102
	ship.shot_y = 0x0304
	ship.shot_level = 9
	ship.pending_charge = 0x1111
	ship.damage = 0x05
	ship.energy = 0x2222
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(1))
	testing.expect_value(t, ship.shot, u8(0x11))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))
	testing.expect_value(t, ship.shot_x, u16(0x0102))
	testing.expect_value(t, ship.shot_y, u16(0x0304))
	testing.expect_value(t, ship.shot_level, u8(9))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.energy, u16(0x2222))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0x0A))
	testing.expect_value(t, ship.flags, u8(0x84))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.x, u16(0x1111))
	testing.expect_value(t, ship.y, u16(0x2222))
	testing.expect_value(t, ship.plane, u8(3))

	// Shot bit 7 beeps. 0x80, 0x8C, and 0xFF all refuse.
	ship.weapons_cooldown = 0
	ship.shot = 0x80
	ds.sound_beep = 0x0007
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0x80))
	testing.expect_value(t, ship.weapons_cooldown, u8(0))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))
	testing.expect_value(t, ship.damage, u8(0x05))

	ship.shot = 0x8C
	ds.sound_beep = 0x0007
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0x8C))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))

	ship.shot = 0xFF
	ds.sound_beep = 0
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0xFF))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))

	// Side 4 matches side 0. A mismatch leaves the preloaded beep.
	ds.current_side = 4
	ds.local_side = 0
	ds.sound_beep = 0
	ship.shot = 0x80
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0x80))

	ds.current_side = 1
	ds.local_side = 0
	ds.sound_beep = 0x0007
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(0x0007))
	testing.expect_value(t, ship.shot, u8(0x80))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))

	// A torpedo in flight has bit 7 clear, so it is replaced. Charge adds
	// 0xC8 and does not bump damage. Flag bit 2 does not force 0x18.
	// Heading 0xA3 and impulse 0 yield 0x0903. Warp is ignored below 0x13.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.weapons_cooldown = 0
	ship.shot = 0x26
	ship.torpedoes = 2
	ship.heading = 0xA3
	ship.impulse = 0
	ship.flags = 0x84
	ship.warp = 0xFF
	ship.pending_charge = 0x0010
	ship.damage = 0x05
	ship.x = 0x1234
	ship.y = 0x5678
	ship.plane = 2
	ship.shot_x = 0
	ship.shot_y = 0
	ship.shot_level = 0
	ship.energy = 0x2222
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ship.shot, u8(0x8C))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	testing.expect_value(t, ship.shot_heading, u16(0x0903))
	testing.expect_value(t, ship.pending_charge, u16(0x00D8))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.shot_x, u16(0x1234))
	testing.expect_value(t, ship.shot_y, u16(0x5678))
	testing.expect_value(t, ship.shot_level, u8(2))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.warp, u8(0xFF))
	testing.expect_value(t, ship.flags, u8(0x84))
	testing.expect_value(t, ship.energy, u16(0x2222))
	testing.expect_value(t, ship.x, u16(0x1234))
	testing.expect_value(t, ship.y, u16(0x5678))
	testing.expect_value(t, ship.plane, u8(2))
	testing.expect_value(t, ds.sound_beep, u16(0x0007))

	// Impulse nibble 0x09 plus 9 is 0x12. The high nibble is masked. Warp does not add.
	// Shot 0x7F still fires.
	ship.weapons_cooldown = 0
	ship.shot = 0x7F
	ship.impulse = 0xF9
	ship.warp = 1
	ship.pending_charge = 0
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1203))
	testing.expect_value(t, ship.shot, u8(0x8C))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	testing.expect_value(t, ship.impulse, u8(0xF9))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.pending_charge, u16(0x00C8))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.flags, u8(0x84))

	// Nibble 0x0A plus 9 is 0x13. That value does not skip the warp test.
	// 0xFF37 plus 0xC8 is 0xFFFF with no carry.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.impulse = 0x1A
	ship.warp = 0
	ship.pending_charge = 0xFF37
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1303))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.impulse, u8(0x1A))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.shot, u8(0x8C))

	// 0xFF38 plus 0xC8 carries and saturates.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.warp = 1
	ship.pending_charge = 0xFF38
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1A03))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.damage, u8(0x05))

	// Nibble 0x0F plus 9 is 0x18, then warp adds 7. Flag bit 2 does not override.
	// A charge already at 0xFFFF stays there. Side 4 does not beep.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.impulse = 0x0F
	ship.warp = 0xFF
	ship.flags = 0x04
	ship.pending_charge = 0xFFFF
	ship.x = 0xFFFF
	ship.y = 0x0001
	ship.plane = 0xFF
	ds.current_side = 4
	ds.local_side = 0
	ds.sound_beep = 0x0007
	fire_forward_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x1F03))
	testing.expect_value(t, ship.shot, u8(0x8C))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0C))
	testing.expect_value(t, ship.shot_x, u16(0xFFFF))
	testing.expect_value(t, ship.shot_y, u16(0x0001))
	testing.expect_value(t, ship.shot_level, u8(0xFF))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.flags, u8(0x04))
	testing.expect_value(t, ship.impulse, u8(0x0F))
	testing.expect_value(t, ship.warp, u8(0xFF))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.energy, u16(0x2222))
	testing.expect_value(t, ship.x, u16(0xFFFF))
	testing.expect_value(t, ship.y, u16(0x0001))
	testing.expect_value(t, ship.plane, u8(0xFF))
	testing.expect_value(t, ds.sound_beep, u16(0x0007))
}

@(test)
test_fire_aft_phasers :: proc(t: ^testing.T) {
	ds := new(DS_Segment)
	defer free(ds)
	ship: Ship_Record

	// A cooldown beeps. Shot 0x11 has bit 7 clear, and the charge stays.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.weapons_cooldown = 1
	ship.shot = 0x11
	ship.torpedoes = 2
	ship.heading = 0xA3
	ship.impulse = 0
	ship.flags = 0x84
	ship.warp = 0xFF
	ship.x = 0x1111
	ship.y = 0x2222
	ship.plane = 3
	ship.shot_heading = 0xABCD
	ship.shot_x = 0x0102
	ship.shot_y = 0x0304
	ship.shot_level = 9
	ship.pending_charge = 0x1111
	ship.damage = 0x05
	ship.energy = 0x2222
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.weapons_cooldown, u8(1))
	testing.expect_value(t, ship.shot, u8(0x11))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))
	testing.expect_value(t, ship.shot_x, u16(0x0102))
	testing.expect_value(t, ship.shot_y, u16(0x0304))
	testing.expect_value(t, ship.shot_level, u8(9))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.energy, u16(0x2222))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.flags, u8(0x84))
	testing.expect_value(t, ship.warp, u8(0xFF))

	// Shot bit 7 beeps. A forward phaser, an aft phaser, and 0x80 all refuse.
	ship.weapons_cooldown = 0
	ship.shot = 0x80
	ds.sound_beep = 0x0007
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0x80))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))
	testing.expect_value(t, ship.weapons_cooldown, u8(0))

	ship.shot = 0x8C
	ds.sound_beep = 0x0007
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0x8C))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))

	ship.shot = 0xCA
	ds.sound_beep = 0
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0xCA))
	testing.expect_value(t, ship.pending_charge, u16(0x1111))

	ship.shot = 0xFF
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))
	testing.expect_value(t, ship.shot, u8(0xFF))

	// Side 4 matches side 0. A mismatch leaves the preloaded beep.
	ds.current_side = 4
	ds.local_side = 0
	ds.sound_beep = 0
	ship.shot = 0x80
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(4))

	ds.current_side = 1
	ds.local_side = 0
	ds.sound_beep = 0x0007
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ds.sound_beep, u16(0x0007))
	testing.expect_value(t, ship.shot, u8(0x80))
	testing.expect_value(t, ship.shot_heading, u16(0xABCD))

	// Impulse 0 reverses. Heading 0xA3 becomes nibble 0x0B and AH is 9.
	// Warp and flag bit 2 do not change that. A torpedo in flight is replaced.
	// Charge adds 0x64 and does not bump damage.
	ds.current_side = 0
	ds.local_side = 0
	ds.sound_beep = 0x0007
	ship.weapons_cooldown = 0
	ship.shot = 0x26
	ship.torpedoes = 2
	ship.heading = 0xA3
	ship.impulse = 0
	ship.flags = 0x84
	ship.warp = 0xFF
	ship.pending_charge = 0x0010
	ship.damage = 0x05
	ship.x = 0x1234
	ship.y = 0x5678
	ship.plane = 2
	ship.shot_x = 0
	ship.shot_y = 0
	ship.shot_level = 0
	ship.energy = 0x2222
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ship.shot, u8(0xCA))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0A))
	testing.expect_value(t, ship.shot_heading, u16(0x090B))
	testing.expect_value(t, ship.pending_charge, u16(0x0074))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.shot_x, u16(0x1234))
	testing.expect_value(t, ship.shot_y, u16(0x5678))
	testing.expect_value(t, ship.shot_level, u8(2))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.impulse, u8(0))
	testing.expect_value(t, ship.warp, u8(0xFF))
	testing.expect_value(t, ship.flags, u8(0x84))
	testing.expect_value(t, ship.energy, u16(0x2222))
	testing.expect_value(t, ds.sound_beep, u16(0x0007))

	// Heading 0x08 with a reverse clears the low nibble. Shot 0x7F still fires.
	ship.weapons_cooldown = 0
	ship.shot = 0x7F
	ship.heading = 0x08
	ship.impulse = 0
	ship.pending_charge = 0
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x0900))
	testing.expect_value(t, ship.shot, u8(0xCA))
	testing.expect_value(t, ship.heading, u8(0x08))
	testing.expect_value(t, ship.pending_charge, u16(0x0064))
	testing.expect_value(t, ship.damage, u8(0x05))

	// Nibble 8 is the last reverse. Heading 0x0F flips to 0x07 and AH is 1.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.heading = 0x0F
	ship.impulse = 0xF8
	ship.warp = 1
	ship.pending_charge = 0
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x0107))
	testing.expect_value(t, ship.impulse, u8(0xF8))
	testing.expect_value(t, ship.warp, u8(1))
	testing.expect_value(t, ship.heading, u8(0x0F))

	// Nibble 9 does not reverse. AH is 0 and the heading nibble stays.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.heading = 0xA3
	ship.impulse = 0x09
	ship.warp = 1
	ship.pending_charge = 0xFF9B
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x0003))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.impulse, u8(0x09))
	testing.expect_value(t, ship.warp, u8(1))

	// Nibble 0x0A stores 1 and does not flip. 0xFF9C plus 0x64 saturates.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.impulse = 0x1A
	ship.warp = 0
	ship.pending_charge = 0xFF9C
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x0103))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.warp, u8(0))
	testing.expect_value(t, ship.impulse, u8(0x1A))

	// Nibble 0x0F stores 6. Warp does not add 7, and flag bit 2 does not force 0x18.
	// A charge already at 0xFFFF stays there. Side 4 does not beep.
	ship.weapons_cooldown = 0
	ship.shot = 0
	ship.impulse = 0x0F
	ship.warp = 0xFF
	ship.flags = 0x04
	ship.heading = 0xA3
	ship.pending_charge = 0xFFFF
	ship.x = 0xFFFF
	ship.y = 0x0001
	ship.plane = 0xFF
	ds.current_side = 4
	ds.local_side = 0
	ds.sound_beep = 0x0007
	fire_aft_phasers(ds, &ship)
	testing.expect_value(t, ship.shot_heading, u16(0x0603))
	testing.expect_value(t, ship.shot, u8(0xCA))
	testing.expect_value(t, ship.weapons_cooldown, u8(0x0A))
	testing.expect_value(t, ship.shot_x, u16(0xFFFF))
	testing.expect_value(t, ship.shot_y, u16(0x0001))
	testing.expect_value(t, ship.shot_level, u8(0xFF))
	testing.expect_value(t, ship.pending_charge, u16(0xFFFF))
	testing.expect_value(t, ship.damage, u8(0x05))
	testing.expect_value(t, ship.flags, u8(0x04))
	testing.expect_value(t, ship.impulse, u8(0x0F))
	testing.expect_value(t, ship.warp, u8(0xFF))
	testing.expect_value(t, ship.heading, u8(0xA3))
	testing.expect_value(t, ship.torpedoes, u8(2))
	testing.expect_value(t, ship.energy, u16(0x2222))
	testing.expect_value(t, ship.x, u16(0xFFFF))
	testing.expect_value(t, ship.y, u16(0x0001))
	testing.expect_value(t, ship.plane, u8(0xFF))
	testing.expect_value(t, ds.sound_beep, u16(0x0007))
}
