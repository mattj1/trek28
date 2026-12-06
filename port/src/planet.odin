package trek

import "base:intrinsics"

// 1000:437a mix_rng.
// The notes call this the RNG. It mixes the low byte of frame_count into
// rng_seed and stores the word back. AX on return is that new seed.
// XOR clears carry. Even parity of the mixed byte leaves carry clear.
// Odd parity sets DL to 2 and sets carry. Four rotates through carry
// then fold the bytes into the new seed.

// @proc 1000:437a
// status: tested
// Odin: mix_rng
// 1000:437a  FUN_1000_437a:
// 1000:437a      a0 d2 89                 MOV AL,[0x89d2]
// 1000:437d      34 a5                    XOR AL,0xa5
// 1000:437f      52                       PUSH DX
// 1000:4380      53                       PUSH BX
// 1000:4381      8b 1e d0 89              MOV BX,word ptr [0x89d0]
// 1000:4385      33 d2                    XOR DX,DX
// 1000:4387      32 c7                    XOR AL,BH
// 1000:4389      7a 03                    JP 0x1000:438e
// 1000:438b      b2 02                    MOV DL,0x2
// 1000:438d      f9                       STC
// 1000:438e  LAB_1000_438e:
// 1000:438e      d0 d8                    RCR AL,0x1
// 1000:4390      8a f0                    MOV DH,AL
// 1000:4392      d0 da                    RCR DL,0x1
// 1000:4394      8a e2                    MOV AH,DL
// 1000:4396      d0 d8                    RCR AL,0x1
// 1000:4398      d0 da                    RCR DL,0x1
// 1000:439a      32 c6                    XOR AL,DH
// 1000:439c      8a f0                    MOV DH,AL
// 1000:439e      8a c2                    MOV AL,DL
// 1000:43a0      32 c4                    XOR AL,AH
// 1000:43a2      32 c3                    XOR AL,BL
// 1000:43a4      8a f8                    MOV BH,AL
// 1000:43a6      8a de                    MOV BL,DH
// 1000:43a8      89 1e d0 89              MOV word ptr [0x89d0],BX
// 1000:43ac      8b c3                    MOV AX,BX
// 1000:43ae      5b                       POP BX
// 1000:43af      5a                       POP DX
// 1000:43b0      c3                       RET

mix_rng :: proc(ds: ^DS_Segment) -> u16 {
	al := u8(ds.frame_count) ~ 0xA5
	bl := u8(ds.rng_seed)
	bh := u8(ds.rng_seed >> 8)
	al ~= bh
	dl: u8 = 0
	carry := false
	if !parity_even(al) {
		dl = 2
		carry = true
	}
	al, carry = rcr8(al, carry)
	dh := al
	dl, carry = rcr8(dl, carry)
	ah := dl
	al, carry = rcr8(al, carry)
	dl, carry = rcr8(dl, carry)
	al ~= dh
	dh = al
	al = dl
	al ~= ah
	al ~= bl
	bh = al
	bl = dh
	ds.rng_seed = u16(bh) << 8 | u16(bl)
	return ds.rng_seed
}

// 1000:428a random_base_coord.
// The name is inferred. mix_rng runs until the low 14 bits sit in
// [0x5DC, 0x3A24]. Both ends are accepted.

// @proc 1000:428a
// status: tested
// Odin: random_base_coord
// 1000:428a  FUN_1000_428a:
// 1000:428a      e8 ed 00                 CALL 0x1000:437a
// 1000:428d      25 ff 3f                 AND AX,0x3fff
// 1000:4290      3d dc 05                 CMP AX,0x5dc
// 1000:4293      72 f5                    JC 0x1000:428a
// 1000:4295      3d 24 3a                 CMP AX,0x3a24
// 1000:4298      77 f0                    JA 0x1000:428a
// 1000:429a      c3                       RET

random_base_coord :: proc(ds: ^DS_Segment) -> u16 {
	for {
		ax := mix_rng(ds) & 0x3FFF
		if ax >= 0x5DC && ax <= 0x3A24 {
			return ax
		}
	}
}

// 1000:429b random_planet_coord.
// The name is inferred. Same draw as random_base_coord, with the
// accepted window [0x1F4, 0x3E0C]. Both ends are kept.

// @proc 1000:429b
// status: tested
// Odin: random_planet_coord
// 1000:429b  FUN_1000_429b:
// 1000:429b      e8 dc 00                 CALL 0x1000:437a
// 1000:429e      25 ff 3f                 AND AX,0x3fff
// 1000:42a1      3d f4 01                 CMP AX,0x1f4
// 1000:42a4      72 f5                    JC 0x1000:429b
// 1000:42a6      3d 0c 3e                 CMP AX,0x3e0c
// 1000:42a9      77 f0                    JA 0x1000:429b
// 1000:42ab      c3                       RET

random_planet_coord :: proc(ds: ^DS_Segment) -> u16 {
	for {
		ax := mix_rng(ds) & 0x3FFF
		if ax >= 0x1F4 && ax <= 0x3E0C {
			return ax
		}
	}
}

// 1000:42ac random_planet_type.
// The name is inferred. The low 5 bits of mix_rng index the 32-byte
// type table at CS:42BD. AH is clear, so the word result is that byte.

// @proc 1000:42ac
// status: tested
// Odin: random_planet_type
// 1000:42ac  FUN_1000_42ac:
// 1000:42ac      e8 cb 00                 CALL 0x1000:437a
// 1000:42af      53                       PUSH BX
// 1000:42b0      25 1f 00                 AND AX,0x1f
// 1000:42b3      bb bd 42                 MOV BX,0x42bd
// 1000:42b6      03 d8                    ADD BX,AX
// 1000:42b8      2e 8a 07                 MOV AL,byte ptr CS:[BX]
// 1000:42bb      5b                       POP BX
// 1000:42bc      c3                       RET

random_planet_type :: proc(m: ^Machine) -> u8 {
	ds := transmute(^DS_Segment)&m.ds
	ax := mix_rng(ds) & 0x1F
	return m.cs[0x42BD + int(ax)]
}

// 1000:22a2 walk_planets.
// The name is inferred. AL starts at 0 and the body runs, then AL
// increments while it is still below galaxy_levels. A galaxy_levels of
// 0 still walks level 0 once. Levels 3 and above share planets[3], so
// a higher count walks that array again.
//
// CL during a record is the remaining count, including the current one.
// 8086 LOOP with CX=0 repeats 65536 times. The count is objects_per_level,
// and a zero count walks nothing here.
//
// A low nibble of 0 clears byte_a280. On a frame whose low 7 bits are
// 0 it decrements a nonzero lifetime, and a lifetime that hits 0 sets
// byte_a280 and falls into the scatter below. A nibble of 1..0x0A takes
// that same scatter while byte_a280 is 1. Anything else, including a
// nibble above 0x0A, steps the orbit when (frame_count + CL) & 7 is 0
// and then decrements a nonzero lifetime. The scatter calls mix_rng.
// A low nibble of 0 relocates the planet. Any other nibble ORs the
// type with 0x0F.

// @proc 1000:22a2
// status: tested
// Odin: walk_planets
// 1000:22a2  FUN_1000_22a2:
// 1000:22a2      b0 00                    MOV AL,0x0
// 1000:22a4  LAB_1000_22a4:
// 1000:22a4      50                       PUSH AX
// 1000:22a5      e8 80 0f                 CALL 0x1000:3228
// 1000:22a8      c6 06 80 a2 00           MOV byte ptr [0xa280],0x0
// 1000:22ad  LAB_1000_22ad:
// 1000:22ad      8a 05                    MOV AL,byte ptr [DI]
// 1000:22af      24 0f                    AND AL,0xf
// 1000:22b1      74 23                    JZ 0x1000:22d6
// 1000:22b3      3c 0a                    CMP AL,0xa
// 1000:22b5      77 07                    JA 0x1000:22be
// 1000:22b7      80 3e 80 a2 01           CMP byte ptr [0xa280],0x1
// 1000:22bc      74 34                    JZ 0x1000:22f2
// 1000:22be  LAB_1000_22be:
// 1000:22be      a0 d2 89                 MOV AL,[0x89d2]
// 1000:22c1      02 c1                    ADD AL,CL
// 1000:22c3      24 07                    AND AL,0x7
// 1000:22c5      75 3a                    JNZ 0x1000:2301
// 1000:22c7      e8 e7 20                 CALL 0x1000:43b1
// 1000:22ca      f6 45 06 ff              TEST byte ptr [DI + 0x6],0xff
// 1000:22ce      74 31                    JZ 0x1000:2301
// 1000:22d0      fe 4d 06                 DEC byte ptr [DI + 0x6]
// 1000:22d3      eb 2c                    JMP 0x1000:2301
// 1000:22d6  LAB_1000_22d6:
// 1000:22d6      c6 06 80 a2 00           MOV byte ptr [0xa280],0x0
// 1000:22db      a0 d2 89                 MOV AL,[0x89d2]
// 1000:22de      24 7f                    AND AL,0x7f
// 1000:22e0      75 1f                    JNZ 0x1000:2301
// 1000:22e2      f6 45 06 ff              TEST byte ptr [DI + 0x6],0xff
// 1000:22e6      74 19                    JZ 0x1000:2301
// 1000:22e8      fe 4d 06                 DEC byte ptr [DI + 0x6]
// 1000:22eb      75 14                    JNZ 0x1000:2301
// 1000:22ed      c6 06 80 a2 01           MOV byte ptr [0xa280],0x1
// 1000:22f2  LAB_1000_22f2:
// 1000:22f2      e8 85 20                 CALL 0x1000:437a
// 1000:22f5      24 0f                    AND AL,0xf
// 1000:22f7      75 05                    JNZ 0x1000:22fe
// 1000:22f9      e8 14 00                 CALL 0x1000:2310
// 1000:22fc      eb 03                    JMP 0x1000:2301
// 1000:22fe  LAB_1000_22fe:
// 1000:22fe      80 0d 0f                 OR byte ptr [DI],0xf
// 1000:2301  LAB_1000_2301:
// 1000:2301      83 c7 0b                 ADD DI,0xb
// 1000:2304      e2 a7                    LOOP 0x1000:22ad
// 1000:2306      58                       POP AX
// 1000:2307      fe c0                    INC AL
// 1000:2309      3a 06 02 00              CMP AL,byte ptr [0x2]
// 1000:230d      72 95                    JC 0x1000:22a4
// 1000:230f      c3                       RET

walk_planets :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	level: u8 = 0
	for {
		array, count := planet_array_for_level(ds, level)
		ds.byte_a280 = 0
		base := planet_array_offset(ds, array)
		for i in 0 ..< count {
			// CL is the LOOP count before this iteration's decrement.
			remaining := u8(count - i)
			di := add16(base, u16(i) * 0x0B)
			nibble := read_u8(&m.ds, di) & 0x0F
			if nibble == 0 {
				ds.byte_a280 = 0
				if u8(ds.frame_count) & 0x7F == 0 {
					life := read_u8(&m.ds, add16(di, 6))
					if life != 0 {
						next, _ := intrinsics.overflow_sub(life, 1)
						write_u8(&m.ds, add16(di, 6), next)
						if next == 0 {
							ds.byte_a280 = 1
							scatter_planet(m, di)
						}
					}
				}
			} else if nibble <= 0x0A && ds.byte_a280 == 1 {
				scatter_planet(m, di)
			} else {
				sum, _ := intrinsics.overflow_add(u8(ds.frame_count), remaining)
				if sum & 7 == 0 {
					step_orbit(m, di)
					life := read_u8(&m.ds, add16(di, 6))
					if life != 0 {
						next, _ := intrinsics.overflow_sub(life, 1)
						write_u8(&m.ds, add16(di, 6), next)
					}
				}
			}
		}
		next, _ := intrinsics.overflow_add(level, 1)
		level = next
		if level >= ds.galaxy_levels {
			break
		}
	}
}

// 1000:22f2. A zero low nibble relocates. Any other nibble marks the type.
@(private)
scatter_planet :: proc(m: ^Machine, di: u16) {
	ds := transmute(^DS_Segment)&m.ds
	if u8(mix_rng(ds)) & 0x0F == 0 {
		relocate_planet(m, di)
		return
	}
	write_u8(&m.ds, di, read_u8(&m.ds, di) | 0x0F)
}

// 1000:2310 relocate_planet.
// The name is inferred. DI is the planet. The 8086 exchanges SI with DI,
// so the caller's SI is left pointing at that planet. The only caller
// does not read SI afterwards.
// Two planet coordinates are stored, then reject_near_base with BP 0x3E8
// and DX 0x1B58. Carry sends it back for a new pair. The type is 0x0E
// passed through timed_type. Phase, orbit kind, and lifetime are cleared,
// and the team byte at +0A becomes 0xFF.

// @proc 1000:2310
// status: tested
// Odin: relocate_planet
// 1000:2310  FUN_1000_2310:
// 1000:2310      57                       PUSH DI
// 1000:2311      87 fe                    XCHG SI,DI
// 1000:2313  LAB_1000_2313:
// 1000:2313      e8 85 1f                 CALL 0x1000:429b
// 1000:2316      89 44 01                 MOV word ptr [SI + 0x1],AX
// 1000:2319      e8 7f 1f                 CALL 0x1000:429b
// 1000:231c      89 44 03                 MOV word ptr [SI + 0x3],AX
// 1000:231f      bd e8 03                 MOV BP,0x3e8
// 1000:2322      ba 58 1b                 MOV DX,0x1b58
// 1000:2325      e8 ef 1e                 CALL 0x1000:4217
// 1000:2328      72 e9                    JC 0x1000:2313
// 1000:232a      b0 0e                    MOV AL,0xe
// 1000:232c      e8 c1 1e                 CALL 0x1000:41f0
// 1000:232f      88 04                    MOV byte ptr [SI],AL
// 1000:2331      c6 44 07 00              MOV byte ptr [SI + 0x7],0x0
// 1000:2335      c6 44 08 00              MOV byte ptr [SI + 0x8],0x0
// 1000:2339      c6 44 06 00              MOV byte ptr [SI + 0x6],0x0
// 1000:233d      c6 44 0a ff              MOV byte ptr [SI + 0xa],0xff
// 1000:2341      5f                       POP DI
// 1000:2342      c3                       RET

relocate_planet :: proc(m: ^Machine, di: u16) {
	ds := transmute(^DS_Segment)&m.ds
	si := di
	for {
		write_u16(&m.ds, add16(si, 1), random_planet_coord(ds))
		write_u16(&m.ds, add16(si, 3), random_planet_coord(ds))
		if !reject_near_base(m, si, 0x3E8, 0x1B58) {
			break
		}
	}
	write_u8(&m.ds, si, timed_type(ds, 0x0E))
	write_u8(&m.ds, add16(si, 7), 0)
	write_u8(&m.ds, add16(si, 8), 0)
	write_u8(&m.ds, add16(si, 6), 0)
	write_u8(&m.ds, add16(si, 0x0A), 0xFF)
}

// 1000:43b1 step_orbit.
// The notes already use this name. DI is one 11-byte planet.
// Kind 0 at +08 returns with the phase and the position unchanged.
// Kind 1 reads the 32-byte table at CS:43F9 and masks the phase with 0x1F.
// Any other kind reads the 64-byte table at CS:4419 and masks with 0x3F.
// The phase byte increments, wrapping through 0xFF. The table byte is
// sign-extended and added to X, then the phase plus 8 or 16 indexes Y.
// The position add is not masked with 0x3FFF.

// @proc 1000:43b1
// status: tested
// Odin: step_orbit
// 1000:43b1  FUN_1000_43b1:
// 1000:43b1      56                       PUSH SI
// 1000:43b2      53                       PUSH BX
// 1000:43b3      51                       PUSH CX
// 1000:43b4      52                       PUSH DX
// 1000:43b5      8a 45 08                 MOV AL,byte ptr [DI + 0x8]
// 1000:43b8      22 c0                    AND AL,AL
// 1000:43ba      74 38                    JZ 0x1000:43f4
// 1000:43bc      bb f9 43                 MOV BX,0x43f9
// 1000:43bf      b2 08                    MOV DL,0x8
// 1000:43c1      b1 1f                    MOV CL,0x1f
// 1000:43c3      fe c8                    DEC AL
// 1000:43c5      74 07                    JZ 0x1000:43ce
// 1000:43c7      bb 19 44                 MOV BX,0x4419
// 1000:43ca      b2 10                    MOV DL,0x10
// 1000:43cc      b1 3f                    MOV CL,0x3f
// 1000:43ce  LAB_1000_43ce:
// 1000:43ce      8a 45 07                 MOV AL,byte ptr [DI + 0x7]
// 1000:43d1      fe 45 07                 INC byte ptr [DI + 0x7]
// 1000:43d4      8a e8                    MOV CH,AL
// 1000:43d6      22 c1                    AND AL,CL
// 1000:43d8      32 e4                    XOR AH,AH
// 1000:43da      8b f0                    MOV SI,AX
// 1000:43dc      2e 8a 00                 MOV AL,byte ptr CS:[BX + SI]
// 1000:43df      98                       CBW
// 1000:43e0      01 45 01                 ADD word ptr [DI + 0x1],AX
// 1000:43e3      8a c5                    MOV AL,CH
// 1000:43e5      02 c2                    ADD AL,DL
// 1000:43e7      22 c1                    AND AL,CL
// 1000:43e9      32 e4                    XOR AH,AH
// 1000:43eb      8b f0                    MOV SI,AX
// 1000:43ed      2e 8a 00                 MOV AL,byte ptr CS:[BX + SI]
// 1000:43f0      98                       CBW
// 1000:43f1      01 45 03                 ADD word ptr [DI + 0x3],AX
// 1000:43f4  LAB_1000_43f4:
// 1000:43f4      5a                       POP DX
// 1000:43f5      59                       POP CX
// 1000:43f6      5b                       POP BX
// 1000:43f7      5e                       POP SI
// 1000:43f8      c3                       RET

step_orbit :: proc(m: ^Machine, di: u16) {
	kind := read_u8(&m.ds, add16(di, 8))
	if kind == 0 {
		return
	}
	table := u16(0x43F9)
	y_bias: u8 = 8
	mask: u8 = 0x1F
	if kind != 1 {
		table = 0x4419
		y_bias = 0x10
		mask = 0x3F
	}
	phase := read_u8(&m.ds, add16(di, 7))
	next, _ := intrinsics.overflow_add(phase, 1)
	write_u8(&m.ds, add16(di, 7), next)
	dx := cbw(m.cs[int(table) + int(phase & mask)])
	x := read_u16(&m.ds, add16(di, 1))
	write_u16(&m.ds, add16(di, 1), add16(x, dx))
	y_phase, _ := intrinsics.overflow_add(phase, y_bias)
	dy := cbw(m.cs[int(table) + int(y_phase & mask)])
	y := read_u16(&m.ds, add16(di, 3))
	write_u16(&m.ds, add16(di, 3), add16(y, dy))
}

// 1000:3225 planet_array_for_record.
// The name is inferred. This entry falls into planet_array_for_level.
// AL is the level byte at SI+5. A word offset near the top of the
// segment wraps onto DS:0000.

// @proc 1000:3225
// status: tested
// Odin: planet_array_for_record
// 1000:3225  FUN_1000_3225:
// 1000:3225      8a 44 05                 MOV AL,byte ptr [SI + 0x5]

planet_array_for_record :: proc(ds: ^DS_Segment, si: u16) -> (array: ^[0x50][11]u8, count: u16) {
	raw := transmute(^[DS_SIZE]u8)ds
	return planet_array_for_level(ds, raw[add16(si, 5)])
}

// 1000:425b reject_near_planet.
// The name is inferred. Carry set means another occupied planet on
// this level is closer than 0x28A. SI is the record being placed.
// The level byte at SI+5 selects the array. A record with X word 0 is
// empty, and SI itself is skipped. distance_if_same_plane uses shift 2.
// 0xFFFF and 0xFFFE are not below 0x28A, so a different plane or a
// distance that does not fit does not reject.
// 8086 LOOP with CX=0 repeats 65536 times. The count is objects_per_level,
// and a zero count walks nothing here.

// @proc 1000:425b
// status: tested
// Odin: reject_near_planet
// 1000:425b  FUN_1000_425b:
// 1000:425b      51                       PUSH CX
// 1000:425c      e8 c6 ef                 CALL 0x1000:3225
// 1000:425f  LAB_1000_425f:
// 1000:425f      83 7d 01 00              CMP word ptr [DI + 0x1],0x0
// 1000:4263      74 10                    JZ 0x1000:4275
// 1000:4265      3b f7                    CMP SI,DI
// 1000:4267      74 0c                    JZ 0x1000:4275
// 1000:4269      51                       PUSH CX
// 1000:426a      b1 02                    MOV CL,0x2
// 1000:426c      e8 55 e1                 CALL 0x1000:23c4
// 1000:426f      59                       POP CX
// 1000:4270      3d 8a 02                 CMP AX,0x28a
// 1000:4273      72 06                    JC 0x1000:427b
// 1000:4275  LAB_1000_4275:
// 1000:4275      83 c7 0b                 ADD DI,0xb
// 1000:4278      e2 e5                    LOOP 0x1000:425f
// 1000:427a      f8                       CLC
// 1000:427b  LAB_1000_427b:
// 1000:427b      59                       POP CX
// 1000:427c      c3                       RET

reject_near_planet :: proc(m: ^Machine, si: u16) -> bool {
	ds := transmute(^DS_Segment)&m.ds
	array, count := planet_array_for_record(ds, si)
	base := planet_array_offset(ds, array)
	for i in 0 ..< count {
		di := add16(base, u16(i) * 0x0B)
		if read_u16(&m.ds, add16(di, 1)) == 0 {
			continue
		}
		if si == di {
			continue
		}
		ax, _ := distance_if_same_plane(m, si, di, 2)
		if ax < 0x28A {
			return true
		}
	}
	return false
}

// The four planet arrays are contiguous. A count above 0x50 walks
// out of the selected array into whatever follows it.
@(private)
planet_array_offset :: proc(ds: ^DS_Segment, array: ^[0x50][11]u8) -> u16 {
	base := u16(offset_of(DS_Segment, planets))
	if array == &ds.planets[0] {
		return base
	}
	if array == &ds.planets[1] {
		return add16(base, 0x370)
	}
	if array == &ds.planets[2] {
		return add16(base, 0x6E0)
	}
	return add16(base, 0xA50)
}

// 1000:41f0 timed_type.
// The name is inferred. When mode bit 0 is set, the type byte in AL
// is ORed with 0xF0. Otherwise AL is unchanged.

// @proc 1000:41f0
// status: tested
// Odin: timed_type
// 1000:41f0  FUN_1000_41f0:
// 1000:41f0      f6 06 12 00 01           TEST byte ptr [0x12],0x1
// 1000:41f5      74 02                    JZ 0x1000:41f9
// 1000:41f7      0c f0                    OR AL,0xf0
// 1000:41f9  LAB_1000_41f9:
// 1000:41f9      c3                       RET

timed_type :: proc(ds: ^DS_Segment, al: u8) -> u8 {
	if ds.mode_bits & 1 != 0 {
		return al | 0xF0
	}
	return al
}

// 1000:4217 reject_near_base.
// The name is inferred. Carry set means the position is rejected.
// SI is the record being placed. DX is the multi-plane radius.
// BP is the base radius, and a local copy shrinks from 0x157C to 0x1F4.
// That copy does not escape to the caller.
//
// Mode bit 1 compares SI with the record at DS:0100, shift 5.
// Distance >= DX rejects immediately. The distance carry is ignored.
// Then each of the four bases at 9014 is checked, stride 0x0E, shift 4.
// A base is skipped when SI is that base or its energy word at +08 is 0.
// Distance < BP rejects. 0xFFFF is not below BP.

// @proc 1000:4217
// status: tested
// Odin: reject_near_base
// 1000:4217  FUN_1000_4217:
// 1000:4217      51                       PUSH CX
// 1000:4218      f6 06 12 00 02           TEST byte ptr [0x12],0x2
// 1000:421d      74 19                    JZ 0x1000:4238
// 1000:421f      bf 00 01                 MOV DI,0x100
// 1000:4222      b1 05                    MOV CL,0x5
// 1000:4224      52                       PUSH DX
// 1000:4225      e8 a4 e1                 CALL 0x1000:23cc
// 1000:4228      5a                       POP DX
// 1000:4229      3b c2                    CMP AX,DX
// 1000:422b      f5                       CMC
// 1000:422c      72 2b                    JC 0x1000:4259
// 1000:422e      81 fd 7c 15              CMP BP,0x157c
// 1000:4232      f8                       CLC
// 1000:4233      75 03                    JNZ 0x1000:4238
// 1000:4235      bd f4 01                 MOV BP,0x1f4
// 1000:4238  LAB_1000_4238:
// 1000:4238      bf 14 90                 MOV DI,0x9014
// 1000:423b      b9 04 00                 MOV CX,0x4
// 1000:423e  LAB_1000_423e:
// 1000:423e      3b f7                    CMP SI,DI
// 1000:4240      74 11                    JZ 0x1000:4253
// 1000:4242      83 7d 08 00              CMP word ptr [DI + 0x8],0x0
// 1000:4246      74 0b                    JZ 0x1000:4253
// 1000:4248      51                       PUSH CX
// 1000:4249      b1 04                    MOV CL,0x4
// 1000:424b      e8 7e e1                 CALL 0x1000:23cc
// 1000:424e      59                       POP CX
// 1000:424f      3b c5                    CMP AX,BP
// 1000:4251      72 06                    JC 0x1000:4259
// 1000:4253  LAB_1000_4253:
// 1000:4253      83 c7 0e                 ADD DI,0xe
// 1000:4256      e2 e6                    LOOP 0x1000:423e
// 1000:4258      f8                       CLC
// 1000:4259  LAB_1000_4259:
// 1000:4259      59                       POP CX
// 1000:425a      c3                       RET

reject_near_base :: proc(m: ^Machine, si, bp, dx: u16) -> bool {
	ds := transmute(^DS_Segment)&m.ds
	radius := bp
	if ds.mode_bits & 2 != 0 {
		ax, _ := toroidal_distance(m, si, 0x0100, 5)
		// CMP AX, DX / CMC / JC. Carry is set when AX >= DX.
		if ax >= dx {
			return true
		}
		if radius == 0x157C {
			radius = 0x1F4
		}
	}
	di := u16(0x9014)
	for _ in 0 ..< 4 {
		if si != di {
			energy := read_u16(&m.ds, add16(di, 8))
			if energy != 0 {
				ax, _ := toroidal_distance(m, si, di, 4)
				if ax < radius {
					return true
				}
			}
		}
		di = add16(di, 0x0E)
	}
	return false
}

// CBW. A byte at or above 0x80 becomes a negative word.
@(private)
cbw :: proc(v: u8) -> u16 {
	if v & 0x80 != 0 {
		return 0xFF00 | u16(v)
	}
	return u16(v)
}

@(private)
parity_even :: proc(v: u8) -> bool {
	bits: u8 = 0
	n := v
	for _ in 0 ..< 8 {
		bits += n & 1
		n >>= 1
	}
	return bits & 1 == 0
}

// 1000:42dd satellite_level.
// The name is inferred. CX loses 3. A result of 6 or more returns with
// carry clear. The 8086 left AL as the caller had it. This port returns
// 0 on that path.
// Otherwise the index is ((CX & 6) << 1) plus the level byte at SI+5
// masked with 3. CX 3..4 reads table bytes 0..3, CX 5..6 reads 4..7,
// and CX 7..8 reads 8..11. AL is CS:4306 plus that index. The bytes at
// 4312 are the next procedure and are not read. AL below galaxy_levels
// gains 10 and sets carry.

// @proc 1000:42dd
// status: tested
// Odin: satellite_level
// 1000:42dd  FUN_1000_42dd:
// 1000:42dd      83 e9 03                 SUB CX,0x3
// 1000:42e0      8b d9                    MOV BX,CX
// 1000:42e2      83 fb 06                 CMP BX,0x6
// 1000:42e5      73 1d                    JNC 0x1000:4304
// 1000:42e7      81 e3 06 00              AND BX,0x6
// 1000:42eb      d1 e3                    SHL BX,0x1
// 1000:42ed      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:42f0      25 03 00                 AND AX,0x3
// 1000:42f3      03 d8                    ADD BX,AX
// 1000:42f5      2e 8a 87 06 43           MOV AL,byte ptr CS:[BX + 0x4306]
// 1000:42fa      3a 06 02 00              CMP AL,byte ptr [0x2]
// 1000:42fe      73 04                    JNC 0x1000:4304
// 1000:4300      04 0a                    ADD AL,0xa
// 1000:4302      f9                       STC
// 1000:4303      c3                       RET
// 1000:4304  LAB_1000_4304:
// 1000:4304      f8                       CLC
// 1000:4305      c3                       RET

satellite_level :: proc(m: ^Machine, si: u16, cx: u16) -> (al: u8, carry: bool) {
	adjusted := sub16(cx, 3)
	if adjusted >= 6 {
		return 0, false
	}
	ds := transmute(^DS_Segment)&m.ds
	index := ((adjusted & 6) << 1) + u16(read_u8(&m.ds, add16(si, 5)) & 3)
	al = m.cs[0x4306 + int(index)]
	if al >= ds.galaxy_levels {
		return al, false
	}
	sum, _ := intrinsics.overflow_add(al, 10)
	return sum, true
}

// 1000:427d place_base_coords.
// The name is inferred. Universe build calls this with SI on a base.
// Two draws from random_base_coord land in the X and Y words.

// @proc 1000:427d
// status: tested
// Odin: place_base_coords
// 1000:427d  FUN_1000_427d:
// 1000:427d      e8 0a 00                 CALL 0x1000:428a
// 1000:4280      89 44 01                 MOV word ptr [SI + 0x1],AX
// 1000:4283      e8 04 00                 CALL 0x1000:428a
// 1000:4286      89 44 03                 MOV word ptr [SI + 0x3],AX
// 1000:4289      c3                       RET

place_base_coords :: proc(ds: ^DS_Segment, si: u16) {
	raw := transmute(^[DS_SIZE]u8)ds
	write_u16(raw, add16(si, 1), random_base_coord(ds))
	write_u16(raw, add16(si, 3), random_base_coord(ds))
}

// 1000:41fa place_planet_coords.
// The name is inferred. Universe build calls this with SI on a planet
// whose level byte is already stored. A pair from random_planet_coord
// is kept only when reject_near_planet and reject_near_base both accept
// it. The base test uses BP 0x3E8 and DX 0x1770. Carry from either
// check draws a new pair.

// @proc 1000:41fa
// status: tested
// Odin: place_planet_coords
// 1000:41fa  FUN_1000_41fa:
// 1000:41fa      e8 9e 00                 CALL 0x1000:429b
// 1000:41fd      89 44 01                 MOV word ptr [SI + 0x1],AX
// 1000:4200      e8 98 00                 CALL 0x1000:429b
// 1000:4203      89 44 03                 MOV word ptr [SI + 0x3],AX
// 1000:4206      e8 52 00                 CALL 0x1000:425b
// 1000:4209      72 ef                    JC 0x1000:41fa
// 1000:420b      bd e8 03                 MOV BP,0x3e8
// 1000:420e      ba 70 17                 MOV DX,0x1770
// 1000:4211      e8 03 00                 CALL 0x1000:4217
// 1000:4214      72 e4                    JC 0x1000:41fa
// 1000:4216      c3                       RET

place_planet_coords :: proc(m: ^Machine, si: u16) {
	ds := transmute(^DS_Segment)&m.ds
	for {
		write_u16(&m.ds, add16(si, 1), random_planet_coord(ds))
		write_u16(&m.ds, add16(si, 3), random_planet_coord(ds))
		if reject_near_planet(m, si) {
			continue
		}
		if !reject_near_base(m, si, 0x3E8, 0x1770) {
			break
		}
	}
}

// 1000:4312 fill_extra_record.
// The name is inferred. Universe build calls this once per extra record,
// with SI on that 0x3B record.
//
// AND AL,7 then MOV AL,2 leaves the zero flag from the AND. Low 3 bits
// of 0 store 0x82. Any other value draws again and stores 0x80 or 0x81.
// X and Y are redrawn while reject_near_base, with BP 0x32 and DX 0x1388,
// sets carry. Byte 0x0A is the next low byte. Byte 0x0B is the next low
// 3 bits plus 5, and another 5 when the flag byte is 0x82. The energy
// word is the next low byte plus 0x64.
// Multi-plane (mode_bits bit 1) stores a low 2 bits at byte 0x05 once it
// is below galaxy_levels. galaxy_levels 0 with that bit set does not return.

// @proc 1000:4312
// status: tested
// Odin: fill_extra_record
// 1000:4312  FUN_1000_4312:
// 1000:4312      e8 65 00                 CALL 0x1000:437a
// 1000:4315      24 07                    AND AL,0x7
// 1000:4317      b0 02                    MOV AL,0x2
// 1000:4319      74 05                    JZ 0x1000:4320
// 1000:431b      e8 5c 00                 CALL 0x1000:437a
// 1000:431e      24 01                    AND AL,0x1
// 1000:4320  LAB_1000_4320:
// 1000:4320      0c 80                    OR AL,0x80
// 1000:4322      88 04                    MOV byte ptr [SI],AL
// 1000:4324  LAB_1000_4324:
// 1000:4324      e8 53 00                 CALL 0x1000:437a
// 1000:4327      25 ff 3f                 AND AX,0x3fff
// 1000:432a      89 44 01                 MOV word ptr [SI + 0x1],AX
// 1000:432d      e8 4a 00                 CALL 0x1000:437a
// 1000:4330      25 ff 3f                 AND AX,0x3fff
// 1000:4333      89 44 03                 MOV word ptr [SI + 0x3],AX
// 1000:4336      bd 32 00                 MOV BP,0x32
// 1000:4339      ba 88 13                 MOV DX,0x1388
// 1000:433c      e8 d8 fe                 CALL 0x1000:4217
// 1000:433f      72 e3                    JC 0x1000:4324
// 1000:4341      e8 36 00                 CALL 0x1000:437a
// 1000:4344      88 44 0a                 MOV byte ptr [SI + 0xa],AL
// 1000:4347      e8 30 00                 CALL 0x1000:437a
// 1000:434a      24 07                    AND AL,0x7
// 1000:434c      04 05                    ADD AL,0x5
// 1000:434e      80 3c 82                 CMP byte ptr [SI],0x82
// 1000:4351      75 02                    JNZ 0x1000:4355
// 1000:4353      04 05                    ADD AL,0x5
// 1000:4355  LAB_1000_4355:
// 1000:4355      88 44 0b                 MOV byte ptr [SI + 0xb],AL
// 1000:4358      e8 1f 00                 CALL 0x1000:437a
// 1000:435b      25 ff 00                 AND AX,0xff
// 1000:435e      05 64 00                 ADD AX,0x64
// 1000:4361      89 44 08                 MOV word ptr [SI + 0x8],AX
// 1000:4364      f6 06 12 00 02           TEST byte ptr [0x12],0x2
// 1000:4369      74 0e                    JZ 0x1000:4379
// 1000:436b  LAB_1000_436b:
// 1000:436b      e8 0c 00                 CALL 0x1000:437a
// 1000:436e      24 03                    AND AL,0x3
// 1000:4370      3a 06 02 00              CMP AL,byte ptr [0x2]
// 1000:4374      73 f5                    JNC 0x1000:436b
// 1000:4376      88 44 05                 MOV byte ptr [SI + 0x5],AL
// 1000:4379  LAB_1000_4379:
// 1000:4379      c3                       RET

fill_extra_record :: proc(m: ^Machine, si: u16) {
	ds := transmute(^DS_Segment)&m.ds
	rec := transmute(^Ship_Record)&m.ds[si]
	roll := mix_rng(ds)
	if u8(roll) & 7 == 0 {
		rec.flags = 0x82
	} else {
		rec.flags = 0x80 | (u8(mix_rng(ds)) & 1)
	}
	for {
		rec.x = mix_rng(ds) & 0x3FFF
		rec.y = mix_rng(ds) & 0x3FFF
		if !reject_near_base(m, si, 0x32, 0x1388) {
			break
		}
	}
	rec.heading = u8(mix_rng(ds))
	impulse := (u8(mix_rng(ds)) & 7) + 5
	if rec.flags == 0x82 {
		impulse += 5
	}
	rec.impulse = impulse
	rec.energy = (mix_rng(ds) & 0xFF) + 0x64
	if ds.mode_bits & 2 != 0 {
		for {
			level := u8(mix_rng(ds)) & 3
			if level < ds.galaxy_levels {
				rec.plane = level
				break
			}
		}
	}
}

// The accepting reject_near_base inside place_planet_coords leaves AX
// as its last measurement. place_planet_coords does not return that
// word. Multi-plane always measures DS:0100 at shift 5 before the
// bases, so the entry AX is gone. BP at that call is 0x3E8, and the
// 0x157C shrink does not apply. The last live base, shift 4, replaces
// AX. With no live base, the DS:0100 distance remains.
@(private)
accepted_place_distance :: proc(m: ^Machine, si: u16) -> u16 {
	ax, _ := toroidal_distance(m, si, 0x0100, 5)
	di := u16(0x9014)
	for _ in 0 ..< 4 {
		if si != di && read_u16(&m.ds, add16(di, 8)) != 0 {
			ax, _ = toroidal_distance(m, si, di, 4)
		}
		di = add16(di, 0x0E)
	}
	return ax
}

// 1000:3fd1 build_universe.
// Save rng_seed, clear clear_length bytes at that address, and store
// the seed back. ES is DS, as startup set it. A clear_length of 0
// stores nothing.
//
// Each side reads its id and its base through the tables pick_ptr
// would use. Those four call sites are inlined. A nonzero id places
// the base and, while reject_near_base carries, places it again. The
// low byte of frame_count counts every try. Handicap below 3 stores
// energy 0x4E20 and torpedo stock 0x7D. Handicap 3 and above store
// 0x61A8 and 0xAF. Mine stock is 0x14. Ships remaining is the handicap
// shifted left one, plus 4, in a byte. Every side, including an empty
// id, stores the team tag, the side, and 4. Multi-plane stores the
// side as the base plane. Twenty mine slots store lifetime 0, the
// side, and the team tag. The other mine bytes stay.
// After the side, an id byte of 0x6D on the next side stores team tag
// 0x20. Otherwise the tag becomes that next side. Side 0 keeps the
// initial tag of 0. After side 3, current_side is 4 and the tag stays.
//
// demo_flag of exactly 1 returns before planets. The placement count
// stays in the low byte of frame_count.
//
// Levels run while the level is below galaxy_levels. Zero does not
// enter. Record 0 is type 0x07. Records 1 and 2 are type 0x0E. A later
// record calls satellite_level when multi-plane is set, and a carry
// uses that type. Otherwise a mix_rng low 5 bits of 0x0F stays 0x0F,
// a value whose low 2 bits are 0 stays 0, and any other value comes
// from random_planet_type. timed_type runs on every type. A low nibble
// of 0 stores a lifetime in [0x28, 0xFA] and may append one or two
// satellites. A satellite that would pass objects_per_level is not
// written, and the level ends. The index compare is a byte, so a count
// of 0 walks until that byte wraps.
// Multi-plane calls place_planet_coords again while the AX above is at
// most 0x0BB8 and the record index is below 6. 0x0BB8 itself retries.
//
// extra_record_count of 0 visits nothing. Four side_flags bytes are
// the next mix_rng low 2 bits ORed with 0x50. The low byte of
// frame_count becomes 0. The high byte stays.

// @proc 1000:3fd1
// status: tested
// Odin: build_universe
// 1000:3fd1  FUN_1000_3fd1:
// 1000:3fd1      ff 36 d0 89              PUSH word ptr [0x89d0]
// 1000:3fd5      bf d0 89                 MOV DI,0x89d0
// 1000:3fd8      8b 0e d1 00              MOV CX,word ptr [0xd1]
// 1000:3fdc      b0 00                    MOV AL,0x0
// 1000:3fde      f3 aa                    STOSB.REP ES:DI
// 1000:3fe0      8f 06 d0 89              POP word ptr [0x89d0]
// 1000:3fe4      c6 06 74 a2 00           MOV byte ptr [0xa274],0x0
// 1000:3fe9      c6 06 82 a2 00           MOV byte ptr [0xa282],0x0
// 1000:3fee  LAB_1000_3fee:
// 1000:3fee      e8 dd de                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:3ff9  [ptr] 1000:a226 1000:a231 1000:a23c 1000:a247
// 1000:3ff9  LAB_1000_3ff9:
// 1000:3ff9      8a 07                    MOV AL,byte ptr [BX]
// 1000:3ffb      50                       PUSH AX
// 1000:3ffc      e8 cf de                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:4007  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
// 1000:4007  LAB_1000_4007:
// 1000:4007      8b f3                    MOV SI,BX
// 1000:4009      58                       POP AX
// 1000:400a      22 c0                    AND AL,AL
// 1000:400c      74 36                    JZ 0x1000:4044
// 1000:400e      e8 6c 02                 CALL 0x1000:427d
// 1000:4011      fe 06 d2 89              INC byte ptr [0x89d2]
// 1000:4015      bd 7c 15                 MOV BP,0x157c
// 1000:4018      ba d0 07                 MOV DX,0x7d0
// 1000:401b      e8 f9 01                 CALL 0x1000:4217
// 1000:401e      72 ce                    JC 0x1000:3fee
// 1000:4020      e8 90 e3                 CALL 0x1000:23b3
// 1000:4023      c7 44 08 a8 61           MOV word ptr [SI + 0x8],0x61a8
// 1000:4028      c6 44 07 af              MOV byte ptr [SI + 0x7],0xaf
// 1000:402c      3c 03                    CMP AL,0x3
// 1000:402e      73 09                    JNC 0x1000:4039
// 1000:4030      c7 44 08 20 4e           MOV word ptr [SI + 0x8],0x4e20
// 1000:4035      c6 44 07 7d              MOV byte ptr [SI + 0x7],0x7d
// 1000:4039  LAB_1000_4039:
// 1000:4039      c6 44 06 14              MOV byte ptr [SI + 0x6],0x14
// 1000:403d      d0 e0                    SHL AL,0x1
// 1000:403f      04 04                    ADD AL,0x4
// 1000:4041      88 44 0a                 MOV byte ptr [SI + 0xa],AL
// 1000:4044  LAB_1000_4044:
// 1000:4044      a0 82 a2                 MOV AL,[0xa282]
// 1000:4047      88 44 0c                 MOV byte ptr [SI + 0xc],AL
// 1000:404a      a0 74 a2                 MOV AL,[0xa274]
// 1000:404d      88 44 0b                 MOV byte ptr [SI + 0xb],AL
// 1000:4050      c6 44 0d 04              MOV byte ptr [SI + 0xd],0x4
// 1000:4054      f6 06 12 00 02           TEST byte ptr [0x12],0x2
// 1000:4059      74 03                    JZ 0x1000:405e
// 1000:405b      88 44 05                 MOV byte ptr [SI + 0x5],AL
// 1000:405e  LAB_1000_405e:
// 1000:405e      e8 6d de                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:4069  [ptr] 1000:904c 1000:90ec 1000:918c 1000:922c
// 1000:4069  LAB_1000_4069:
// 1000:4069      8b fb                    MOV DI,BX
// 1000:406b      b9 14 00                 MOV CX,0x14
// 1000:406e      a0 82 a2                 MOV AL,[0xa282]
// 1000:4071      8a 26 74 a2              MOV AH,byte ptr [0xa274]
// 1000:4075  LAB_1000_4075:
// 1000:4075      c6 05 00                 MOV byte ptr [DI],0x0
// 1000:4078      88 65 06                 MOV byte ptr [DI + 0x6],AH
// 1000:407b      88 45 07                 MOV byte ptr [DI + 0x7],AL
// 1000:407e      83 c7 08                 ADD DI,0x8
// 1000:4081      e2 f2                    LOOP 0x1000:4075
// 1000:4083      fe 06 74 a2              INC byte ptr [0xa274]
// 1000:4087      80 3e 74 a2 04           CMP byte ptr [0xa274],0x4
// 1000:408c      73 1e                    JNC 0x1000:40ac
// 1000:408e      e8 3d de                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:4099  [ptr] 1000:a226 1000:a231 1000:a23c 1000:a247
// 1000:4099  LAB_1000_4099:
// 1000:4099      8a 26 74 a2              MOV AH,byte ptr [0xa274]
// 1000:409d      8a 07                    MOV AL,byte ptr [BX]
// 1000:409f      3c 6d                    CMP AL,0x6d
// 1000:40a1      75 02                    JNZ 0x1000:40a5
// 1000:40a3      b4 20                    MOV AH,0x20
// 1000:40a5  LAB_1000_40a5:
// 1000:40a5      88 26 82 a2              MOV byte ptr [0xa282],AH
// 1000:40a9      e9 42 ff                 JMP 0x1000:3fee
// 1000:40ac  LAB_1000_40ac:
// 1000:40ac      80 3e 71 a2 01           CMP byte ptr [0xa271],0x1
// 1000:40b1      75 01                    JNZ 0x1000:40b4
// 1000:40b3      c3                       RET
// 1000:40b4  LAB_1000_40b4:
// 1000:40b4      b0 00                    MOV AL,0x0
// 1000:40b6  LAB_1000_40b6:
// 1000:40b6      50                       PUSH AX
// 1000:40b7      e8 6e f1                 CALL 0x1000:3228
// 1000:40ba      8b f7                    MOV SI,DI
// 1000:40bc      b9 00 00                 MOV CX,0x0
// 1000:40bf  LAB_1000_40bf:
// 1000:40bf      58                       POP AX
// 1000:40c0      50                       PUSH AX
// 1000:40c1      88 44 05                 MOV byte ptr [SI + 0x5],AL
// 1000:40c4      51                       PUSH CX
// 1000:40c5  LAB_1000_40c5:
// 1000:40c5      e8 32 01                 CALL 0x1000:41fa
// 1000:40c8      f6 06 12 00 02           TEST byte ptr [0x12],0x2
// 1000:40cd      74 0c                    JZ 0x1000:40db
// 1000:40cf      3d b8 0b                 CMP AX,0xbb8
// 1000:40d2      77 07                    JA 0x1000:40db
// 1000:40d4      59                       POP CX
// 1000:40d5      51                       PUSH CX
// 1000:40d6      83 f9 06                 CMP CX,0x6
// 1000:40d9      72 ea                    JC 0x1000:40c5
// 1000:40db  LAB_1000_40db:
// 1000:40db      59                       POP CX
// 1000:40dc      51                       PUSH CX
// 1000:40dd      b0 07                    MOV AL,0x7
// 1000:40df      e3 27                    JCXZ 0x1000:4108
// 1000:40e1      b0 0e                    MOV AL,0xe
// 1000:40e3      83 f9 02                 CMP CX,0x2
// 1000:40e6      76 20                    JBE 0x1000:4108
// 1000:40e8      f6 06 12 00 02           TEST byte ptr [0x12],0x2
// 1000:40ed      74 05                    JZ 0x1000:40f4
// 1000:40ef      e8 eb 01                 CALL 0x1000:42dd
// 1000:40f2      72 14                    JC 0x1000:4108
// 1000:40f4  LAB_1000_40f4:
// 1000:40f4      e8 83 02                 CALL 0x1000:437a
// 1000:40f7      24 1f                    AND AL,0x1f
// 1000:40f9      3c 0f                    CMP AL,0xf
// 1000:40fb      8a d0                    MOV DL,AL
// 1000:40fd      74 09                    JZ 0x1000:4108
// 1000:40ff      b2 00                    MOV DL,0x0
// 1000:4101      24 03                    AND AL,0x3
// 1000:4103      74 03                    JZ 0x1000:4108
// 1000:4105      e8 a4 01                 CALL 0x1000:42ac
// 1000:4108  LAB_1000_4108:
// 1000:4108      e8 e5 00                 CALL 0x1000:41f0
// 1000:410b      88 04                    MOV byte ptr [SI],AL
// 1000:410d      c6 44 07 00              MOV byte ptr [SI + 0x7],0x0
// 1000:4111      c6 44 08 00              MOV byte ptr [SI + 0x8],0x0
// 1000:4115      c6 44 06 00              MOV byte ptr [SI + 0x6],0x0
// 1000:4119      c6 44 0a ff              MOV byte ptr [SI + 0xa],0xff
// 1000:411d      24 0f                    AND AL,0xf
// 1000:411f      74 03                    JZ 0x1000:4124
// 1000:4121      e9 89 00                 JMP 0x1000:41ad
// 1000:4124  LAB_1000_4124:
// 1000:4124      8b fe                    MOV DI,SI
// 1000:4126      e8 51 02                 CALL 0x1000:437a
// 1000:4129      25 03 00                 AND AX,0x3
// 1000:412c      ba 00 00                 MOV DX,0x0
// 1000:412f      74 0f                    JZ 0x1000:4140
// 1000:4131      b2 01                    MOV DL,0x1
// 1000:4133      fe c8                    DEC AL
// 1000:4135      74 09                    JZ 0x1000:4140
// 1000:4137      b2 02                    MOV DL,0x2
// 1000:4139      fe c8                    DEC AL
// 1000:413b      74 03                    JZ 0x1000:4140
// 1000:413d      ba 01 02                 MOV DX,0x201
// 1000:4140  LAB_1000_4140:
// 1000:4140      e8 37 02                 CALL 0x1000:437a
// 1000:4143      3c fa                    CMP AL,0xfa
// 1000:4145      77 f9                    JA 0x1000:4140
// 1000:4147      3c 28                    CMP AL,0x28
// 1000:4149      72 f5                    JC 0x1000:4140
// 1000:414b      88 44 06                 MOV byte ptr [SI + 0x6],AL
// 1000:414e  LAB_1000_414e:
// 1000:414e      59                       POP CX
// 1000:414f      80 fa 00                 CMP DL,0x0
// 1000:4152      74 56                    JZ 0x1000:41aa
// 1000:4154      41                       INC CX
// 1000:4155      3a 0e 00 00              CMP CL,byte ptr [0x0]
// 1000:4159      74 60                    JZ 0x1000:41bb
// 1000:415b      51                       PUSH CX
// 1000:415c      83 c7 0b                 ADD DI,0xb
// 1000:415f      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:4162      88 45 05                 MOV byte ptr [DI + 0x5],AL
// 1000:4165      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:4168      89 45 01                 MOV word ptr [DI + 0x1],AX
// 1000:416b      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:416e      05 c8 00                 ADD AX,0xc8
// 1000:4171      80 fa 01                 CMP DL,0x1
// 1000:4174      74 03                    JZ 0x1000:4179
// 1000:4176      05 c8 00                 ADD AX,0xc8
// 1000:4179  LAB_1000_4179:
// 1000:4179      89 45 03                 MOV word ptr [DI + 0x3],AX
// 1000:417c      c6 45 06 00              MOV byte ptr [DI + 0x6],0x0
// 1000:4180      c6 45 07 00              MOV byte ptr [DI + 0x7],0x0
// 1000:4184      88 55 08                 MOV byte ptr [DI + 0x8],DL
// 1000:4187      c6 45 0a ff              MOV byte ptr [DI + 0xa],0xff
// 1000:418b  LAB_1000_418b:
// 1000:418b      e8 1e 01                 CALL 0x1000:42ac
// 1000:418e      3c 0e                    CMP AL,0xe
// 1000:4190      74 f9                    JZ 0x1000:418b
// 1000:4192      e8 5b 00                 CALL 0x1000:41f0
// 1000:4195      88 05                    MOV byte ptr [DI],AL
// 1000:4197      e8 e0 01                 CALL 0x1000:437a
// 1000:419a      25 3f 00                 AND AX,0x3f
// 1000:419d      8b c8                    MOV CX,AX
// 1000:419f  LAB_1000_419f:
// 1000:419f      e8 0f 02                 CALL 0x1000:43b1
// 1000:41a2      e2 fb                    LOOP 0x1000:419f
// 1000:41a4      8a d6                    MOV DL,DH
// 1000:41a6      b6 00                    MOV DH,0x0
// 1000:41a8      eb a4                    JMP 0x1000:414e
// 1000:41aa  LAB_1000_41aa:
// 1000:41aa      51                       PUSH CX
// 1000:41ab      8b f7                    MOV SI,DI
// 1000:41ad  LAB_1000_41ad:
// 1000:41ad      59                       POP CX
// 1000:41ae      83 c6 0b                 ADD SI,0xb
// 1000:41b1      41                       INC CX
// 1000:41b2      3a 0e 00 00              CMP CL,byte ptr [0x0]
// 1000:41b6      74 03                    JZ 0x1000:41bb
// 1000:41b8      e9 04 ff                 JMP 0x1000:40bf
// 1000:41bb  LAB_1000_41bb:
// 1000:41bb      58                       POP AX
// 1000:41bc      fe c0                    INC AL
// 1000:41be      3a 06 02 00              CMP AL,byte ptr [0x2]
// 1000:41c2      73 03                    JNC 0x1000:41c7
// 1000:41c4      e9 ef fe                 JMP 0x1000:40b6
// 1000:41c7  LAB_1000_41c7:
// 1000:41c7      be 8c 8a                 MOV SI,0x8a8c
// 1000:41ca      8a 0e 01 00              MOV CL,byte ptr [0x1]
// 1000:41ce      32 ed                    XOR CH,CH
// 1000:41d0  LAB_1000_41d0:
// 1000:41d0      e8 3f 01                 CALL 0x1000:4312
// 1000:41d3      83 c6 3b                 ADD SI,0x3b
// 1000:41d6      e2 f8                    LOOP 0x1000:41d0
// 1000:41d8      bb d4 89                 MOV BX,0x89d4
// 1000:41db      b9 04 00                 MOV CX,0x4
// 1000:41de  LAB_1000_41de:
// 1000:41de      e8 99 01                 CALL 0x1000:437a
// 1000:41e1      24 03                    AND AL,0x3
// 1000:41e3      0c 50                    OR AL,0x50
// 1000:41e5      88 07                    MOV byte ptr [BX],AL
// 1000:41e7      43                       INC BX
// 1000:41e8      e2 f4                    LOOP 0x1000:41de
// 1000:41ea      c6 06 d2 89 00           MOV byte ptr [0x89d2],0x0
// 1000:41ef      c3                       RET

build_universe :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	seed := ds.rng_seed
	di := u16(0x89D0)
	for _ in 0 ..< ds.clear_length {
		write_u8(&m.ds, di, 0)
		di = add16(di, 1)
	}
	ds.rng_seed = seed
	ds.current_side = 0
	ds.team_tag = 0

	for {
		side := ds.current_side & 3
		id_byte := ds.ids[side][0]
		base := u16(offset_of(DS_Segment, bases)) + u16(side) * 0x0E
		if id_byte != 0 {
			place_base_coords(ds, base)
			low, _ := intrinsics.overflow_add(u8(ds.frame_count), 1)
			ds.frame_count = ds.frame_count & 0xFF00 | u16(low)
			if reject_near_base(m, base, 0x157C, 0x07D0) {
				continue
			}
			handicap := read_handicap(ds)
			energy: u16 = 0x61A8
			torpedoes: u8 = 0xAF
			if handicap < 3 {
				energy = 0x4E20
				torpedoes = 0x7D
			}
			write_u16(&m.ds, add16(base, 8), energy)
			write_u8(&m.ds, add16(base, 7), torpedoes)
			write_u8(&m.ds, add16(base, 6), 0x14)
			ships, _ := intrinsics.overflow_add(handicap << 1, 4)
			write_u8(&m.ds, add16(base, 0x0A), ships)
		}
		write_u8(&m.ds, add16(base, 0x0C), ds.team_tag)
		write_u8(&m.ds, add16(base, 0x0B), ds.current_side)
		write_u8(&m.ds, add16(base, 0x0D), 4)
		if ds.mode_bits & 2 != 0 {
			write_u8(&m.ds, add16(base, 5), ds.current_side)
		}
		tag := ds.team_tag
		owner := ds.current_side
		for slot in 0 ..< 20 {
			mine := &ds.mines[side][slot]
			mine[0] = 0
			mine[6] = owner
			mine[7] = tag
		}
		next_side, _ := intrinsics.overflow_add(ds.current_side, 1)
		ds.current_side = next_side
		if ds.current_side >= 4 {
			break
		}
		if ds.ids[ds.current_side & 3][0] == 0x6D {
			ds.team_tag = 0x20
		} else {
			ds.team_tag = ds.current_side
		}
	}

	if ds.demo_flag == 1 {
		return
	}

	level: u8 = 0
	for level < ds.galaxy_levels {
		array, _ := planet_array_for_level(ds, level)
		si := planet_array_offset(ds, array)
		cx: u16 = 0
		done_level := false
		for !done_level {
			write_u8(&m.ds, add16(si, 5), level)
			for {
				place_planet_coords(m, si)
				if ds.mode_bits & 2 == 0 {
					break
				}
				ax := accepted_place_distance(m, si)
				if ax > 0x0BB8 || cx >= 6 {
					break
				}
			}
			al: u8 = 0
			if cx == 0 {
				al = 0x07
			} else if cx <= 2 {
				al = 0x0E
			} else {
				carried := false
				if ds.mode_bits & 2 != 0 {
					sat_al, sat_carry := satellite_level(m, si, cx)
					if sat_carry {
						al = sat_al
						carried = true
					}
				}
				if !carried {
					roll := u8(mix_rng(ds)) & 0x1F
					if roll == 0x0F {
						al = 0x0F
					} else {
						al = roll & 3
						if al != 0 {
							al = random_planet_type(m)
						}
					}
				}
			}
			al = timed_type(ds, al)
			write_u8(&m.ds, si, al)
			write_u8(&m.ds, add16(si, 7), 0)
			write_u8(&m.ds, add16(si, 8), 0)
			write_u8(&m.ds, add16(si, 6), 0)
			write_u8(&m.ds, add16(si, 0x0A), 0xFF)
			if al & 0x0F != 0 {
				si = add16(si, 0x0B)
				cx += 1
				if u8(cx) == ds.objects_per_level {
					done_level = true
				}
				continue
			}
			di = si
			kind := mix_rng(ds) & 3
			dl: u8 = 0
			dh: u8 = 0
			if kind == 1 {
				dl = 1
			} else if kind == 2 {
				dl = 2
			} else if kind == 3 {
				dl = 1
				dh = 2
			}
			for {
				life := u8(mix_rng(ds))
				if life >= 0x28 && life <= 0xFA {
					write_u8(&m.ds, add16(si, 6), life)
					break
				}
			}
			for {
				if dl == 0 {
					si = add16(di, 0x0B)
					cx += 1
					if u8(cx) == ds.objects_per_level {
						done_level = true
					}
					break
				}
				cx += 1
				if u8(cx) == ds.objects_per_level {
					done_level = true
					break
				}
				di = add16(di, 0x0B)
				write_u8(&m.ds, add16(di, 5), read_u8(&m.ds, add16(si, 5)))
				write_u16(&m.ds, add16(di, 1), read_u16(&m.ds, add16(si, 1)))
				y := add16(read_u16(&m.ds, add16(si, 3)), 0xC8)
				if dl != 1 {
					y = add16(y, 0xC8)
				}
				write_u16(&m.ds, add16(di, 3), y)
				write_u8(&m.ds, add16(di, 6), 0)
				write_u8(&m.ds, add16(di, 7), 0)
				write_u8(&m.ds, add16(di, 8), dl)
				write_u8(&m.ds, add16(di, 0x0A), 0xFF)
				sat_type := random_planet_type(m)
				for sat_type == 0x0E {
					sat_type = random_planet_type(m)
				}
				sat_type = timed_type(ds, sat_type)
				write_u8(&m.ds, di, sat_type)
				steps := mix_rng(ds) & 0x3F
				for _ in 0 ..< steps {
					step_orbit(m, di)
				}
				dl = dh
				dh = 0
			}
		}
		level += 1
	}

	si := u16(offset_of(DS_Segment, extra_records))
	for _ in 0 ..< ds.extra_record_count {
		fill_extra_record(m, si)
		si = add16(si, 0x3B)
	}
	for i in 0 ..< 4 {
		ds.side_flags[i] = (u8(mix_rng(ds)) & 3) | 0x50
	}
	ds.frame_count &= 0xFF00
}

@(private)
rcr8 :: proc(v: u8, carry: bool) -> (u8, bool) {
	out_carry := v & 1 == 1
	next := v >> 1
	if carry {
		next |= 0x80
	}
	return next, out_carry
}
