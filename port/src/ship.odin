package trek

import "base:intrinsics"

// 1000:239b add_pending_charge.
// DI is one ship record. AX is the amount to add.
//
// ADD word ptr [DI+0C], AX saturates at 0xFFFF when the add carries.
// The original AX is kept. SHR AX, 1 twice, and if AH is nonzero that
// byte is added to damage at [DI+0E]. The byte add wraps.
// AX of 0x400 is the smallest value that bumps damage, by 1.
// 1000:237b add_scaled_charge falls into this entry after it may shrink AX.

// @proc 1000:239b
// status: tested
// Odin: add_pending_charge
// 1000:239b  FUN_1000_239b:
// 1000:239b      01 45 0c                 ADD word ptr [DI + 0xc],AX
// 1000:239e      73 05                    JNC 0x1000:23a5
// 1000:23a0      c7 45 0c ff ff           MOV word ptr [DI + 0xc],0xffff
// 1000:23a5  LAB_1000_23a5:
// 1000:23a5      50                       PUSH AX
// 1000:23a6      d1 e8                    SHR AX,0x1
// 1000:23a8      d1 e8                    SHR AX,0x1
// 1000:23aa      22 e4                    AND AH,AH
// 1000:23ac      74 03                    JZ 0x1000:23b1
// 1000:23ae      00 65 0e                 ADD byte ptr [DI + 0xe],AH
// 1000:23b1  LAB_1000_23b1:
// 1000:23b1      58                       POP AX
// 1000:23b2      c3                       RET

add_pending_charge :: proc(ship: ^Ship_Record, ax: u16) {
	sum, carry := intrinsics.overflow_add(ship.pending_charge, ax)
	if carry {
		sum = 0xFFFF
	}
	ship.pending_charge = sum

	// SHR AX, 1 / SHR AX, 1. AH is then bits 15..10 of the original AX.
	bumped := ax >> 2
	ah := u8(bumped >> 8)
	if ah != 0 {
		damage, _ := intrinsics.overflow_add(ship.damage, ah)
		ship.damage = damage
	}
}

// 1000:237b add_scaled_charge.
// The name is inferred. DI is one ship and AX is the incoming amount.
// A nonzero byte_34 shifts AX right twice. Flag bit 0x20 set and shot bit 7
// clear divides that AX by 3. The division is unsigned, DX and CX are saved,
// and the remainder is discarded. Execution then falls into add_pending_charge.
// 1000:239b returns the AX it was given, and 1000:2ed4 scores that value.

// @proc 1000:237b
// status: tested
// Odin: add_scaled_charge
// 1000:237b  FUN_1000_237b:
// 1000:237b      80 7d 34 00              CMP byte ptr [DI + 0x34],0x0
// 1000:237f      74 04                    JZ 0x1000:2385
// 1000:2381      d1 e8                    SHR AX,0x1
// 1000:2383      d1 e8                    SHR AX,0x1
// 1000:2385  LAB_1000_2385:
// 1000:2385      f6 05 20                 TEST byte ptr [DI],0x20
// 1000:2388      74 11                    JZ 0x1000:239b
// 1000:238a      f6 45 19 80              TEST byte ptr [DI + 0x19],0x80
// 1000:238e      75 0b                    JNZ 0x1000:239b
// 1000:2390      52                       PUSH DX
// 1000:2391      33 d2                    XOR DX,DX
// 1000:2393      51                       PUSH CX
// 1000:2394      b9 03 00                 MOV CX,0x3
// 1000:2397      f7 f1                    DIV CX
// 1000:2399      59                       POP CX
// 1000:239a      5a                       POP DX
// Falls into 1000:239b.

add_scaled_charge :: proc(ship: ^Ship_Record, ax: u16) -> u16 {
	amount := ax
	if ship.byte_34 != 0 {
		amount >>= 2
	}
	if ship.flags & 0x20 != 0 && ship.shot & 0x80 == 0 {
		amount /= 3
	}
	add_pending_charge(ship, amount)
	return amount
}

// 1000:221e slew_heading.
// The heading byte is two nibbles. The high nibble is desired and the low
// nibble is actual. Actual steps toward desired around a 16-step circle:
// a gap of 1..4 steps forward by 1, 5..8 by 2, 9..11 back by 2, and 12..15
// back by 1. When seek has any of its low 5 bits set and seek distance is
// at most 0xFA, actual is copied from desired in this same call.

// @proc 1000:221e
// status: tested
// Odin: slew_heading
// 1000:221e  FUN_1000_221e:
// 1000:221e      8a 45 0a                 MOV AL,byte ptr [DI + 0xa]
// 1000:2221      d0 e8                    SHR AL,0x1
// 1000:2223      d0 e8                    SHR AL,0x1
// 1000:2225      d0 e8                    SHR AL,0x1
// 1000:2227      d0 e8                    SHR AL,0x1
// 1000:2229      8a e8                    MOV CH,AL
// 1000:222b      8a 4d 0a                 MOV CL,byte ptr [DI + 0xa]
// 1000:222e      80 65 0a f0              AND byte ptr [DI + 0xa],0xf0
// 1000:2232      80 e1 0f                 AND CL,0xf
// 1000:2235      f6 45 11 1f              TEST byte ptr [DI + 0x11],0x1f
// 1000:2239      74 09                    JZ 0x1000:2244
// 1000:223b      81 7d 12 fa 00           CMP word ptr [DI + 0x12],0xfa
// 1000:2240      77 02                    JA 0x1000:2244
// 1000:2242      8a cd                    MOV CL,CH
// 1000:2244  LAB_1000_2244:
// 1000:2244      2a e9                    SUB CH,CL
// 1000:2246      74 1d                    JZ 0x1000:2265
// 1000:2248      79 03                    JNS 0x1000:224d
// 1000:224a      80 c5 10                 ADD CH,0x10
// 1000:224d  LAB_1000_224d:
// 1000:224d      fe c1                    INC CL
// 1000:224f      80 fd 04                 CMP CH,0x4
// 1000:2252      76 11                    JBE 0x1000:2265
// 1000:2254      fe c1                    INC CL
// 1000:2256      80 fd 08                 CMP CH,0x8
// 1000:2259      76 0a                    JBE 0x1000:2265
// 1000:225b      80 e9 04                 SUB CL,0x4
// 1000:225e      80 fd 0b                 CMP CH,0xb
// 1000:2261      76 02                    JBE 0x1000:2265
// 1000:2263      fe c1                    INC CL
// 1000:2265  LAB_1000_2265:
// 1000:2265      80 e1 0f                 AND CL,0xf
// 1000:2268      08 4d 0a                 OR byte ptr [DI + 0xa],CL
// 1000:226b      c3                       RET

slew_heading :: proc(ship: ^Ship_Record) {
	desired := ship.heading >> 4
	actual := ship.heading & 0x0F
	ship.heading &= 0xF0
	if (ship.seek & 0x1F) != 0 && ship.seek_distance <= 0xFA {
		actual = desired
	}

	// SUB of the two nibbles. A wrapped result has bit 7 set, and adding
	// 0x10 brings the gap back into 1..15.
	gap, _ := intrinsics.overflow_sub(desired, actual)
	if gap != 0 {
		if gap >= 0x80 {
			gap, _ = intrinsics.overflow_add(gap, 0x10)
		}
		actual, _ = intrinsics.overflow_add(actual, 1)
		if gap > 4 {
			actual, _ = intrinsics.overflow_add(actual, 1)
			if gap > 8 {
				actual, _ = intrinsics.overflow_sub(actual, 4)
				if gap > 0x0B {
					actual, _ = intrinsics.overflow_add(actual, 1)
				}
			}
		}
	}
	ship.heading |= actual & 0x0F
}

// 1000:218b slew_impulse.
// Slews the heading, then the impulse byte. While the warp timer is 0, a
// desired nibble of 11 or more is pulled down by one before the step.
// 1000:21af returns the new actual nibble in BL. This procedure ORs that
// nibble with the desired nibble it saved in BH and stores the byte.

// @proc 1000:218b
// status: tested
// Odin: slew_impulse
// 1000:218b  FUN_1000_218b:
// 1000:218b      e8 90 00                 CALL 0x1000:221e
// 1000:218e      80 7d 14 00              CMP byte ptr [DI + 0x14],0x0
// 1000:2192      75 0a                    JNZ 0x1000:219e
// 1000:2194      80 7d 0b b0              CMP byte ptr [DI + 0xb],0xb0
// 1000:2198      72 04                    JC 0x1000:219e
// 1000:219a      80 6d 0b 10              SUB byte ptr [DI + 0xb],0x10
// 1000:219e  LAB_1000_219e:
// 1000:219e      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:21a1      8a f8                    MOV BH,AL
// 1000:21a3      80 e7 f0                 AND BH,0xf0
// 1000:21a6      e8 06 00                 CALL 0x1000:21af
// 1000:21a9      0a df                    OR BL,BH
// 1000:21ab      88 5d 0b                 MOV byte ptr [DI + 0xb],BL
// 1000:21ae      c3                       RET

slew_impulse :: proc(ship: ^Ship_Record) {
	slew_heading(ship)
	if ship.warp == 0 && ship.impulse >= 0xB0 {
		pulled, _ := intrinsics.overflow_sub(ship.impulse, 0x10)
		ship.impulse = pulled
	}
	desired := ship.impulse & 0xF0
	ship.impulse = step_impulse(ship, ship.impulse) | desired
}

// 1000:21af step_impulse.
// AL is the impulse byte. The high nibble is desired and the low nibble is
// actual. BL returns the actual nibble. The caller keeps the desired nibble.
//
// A matching pair clears impulse_wait. A mismatch with a zero wait only arms
// the wait: ((12 - gap) >> 2) + 1. Each later call decrements the wait. The
// nibble steps by one, toward the desired nibble, on the call that reaches
// zero, and add_pending_charge runs with AX = 2 * gap. The gap is the plain
// difference of the nibbles before that step. The wait stored after a step
// is ((12 - gap) >> 1) + 1. A countdown that has not finished can be pulled
// down to that same one-shift value when 12 - gap is still within the
// remaining wait. 12 - gap wraps in a byte when the gap is above 12.

// @proc 1000:21af
// status: tested
// Odin: step_impulse
// 1000:21af  FUN_1000_21af:
// 1000:21af      8a e0                    MOV AH,AL
// 1000:21b1      80 e4 0f                 AND AH,0xf
// 1000:21b4      8a dc                    MOV BL,AH
// 1000:21b6      d0 e8                    SHR AL,0x1
// 1000:21b8      d0 e8                    SHR AL,0x1
// 1000:21ba      d0 e8                    SHR AL,0x1
// 1000:21bc      d0 e8                    SHR AL,0x1
// 1000:21be      24 0f                    AND AL,0xf
// 1000:21c0      3a c4                    CMP AL,AH
// 1000:21c2      75 05                    JNZ 0x1000:21c9
// 1000:21c4      c6 45 10 00              MOV byte ptr [DI + 0x10],0x0
// 1000:21c8      c3                       RET
// 1000:21c9  LAB_1000_21c9:
// 1000:21c9      f6 45 10 ff              TEST byte ptr [DI + 0x10],0xff
// 1000:21cd      74 3b                    JZ 0x1000:220a
// 1000:21cf      fe 4d 10                 DEC byte ptr [DI + 0x10]
// 1000:21d2      74 17                    JZ 0x1000:21eb
// 1000:21d4      2a c4                    SUB AL,AH
// 1000:21d6      79 02                    JNS 0x1000:21da
// 1000:21d8      f6 d8                    NEG AL
// 1000:21da  LAB_1000_21da:
// 1000:21da      b4 0c                    MOV AH,0xc
// 1000:21dc      2a e0                    SUB AH,AL
// 1000:21de      3a 65 10                 CMP AH,byte ptr [DI + 0x10]
// 1000:21e1      77 07                    JA 0x1000:21ea
// 1000:21e3      d0 ec                    SHR AH,0x1
// 1000:21e5      fe c4                    INC AH
// 1000:21e7      88 65 10                 MOV byte ptr [DI + 0x10],AH
// 1000:21ea  LAB_1000_21ea:
// 1000:21ea      c3                       RET
// 1000:21eb  LAB_1000_21eb:
// 1000:21eb      2a c4                    SUB AL,AH
// 1000:21ed      78 04                    JS 0x1000:21f3
// 1000:21ef      fe c3                    INC BL
// 1000:21f1      eb 04                    JMP 0x1000:21f7
// 1000:21f3  LAB_1000_21f3:
// 1000:21f3      fe cb                    DEC BL
// 1000:21f5      f6 d8                    NEG AL
// 1000:21f7  LAB_1000_21f7:
// 1000:21f7      b4 0c                    MOV AH,0xc
// 1000:21f9      2a e0                    SUB AH,AL
// 1000:21fb      d0 ec                    SHR AH,0x1
// 1000:21fd      fe c4                    INC AH
// 1000:21ff      88 65 10                 MOV byte ptr [DI + 0x10],AH
// 1000:2202      02 c0                    ADD AL,AL
// 1000:2204      b4 00                    MOV AH,0x0
// 1000:2206      e8 92 01                 CALL 0x1000:239b
// 1000:2209      c3                       RET
// 1000:220a  LAB_1000_220a:
// 1000:220a      2a c4                    SUB AL,AH
// 1000:220c      79 02                    JNS 0x1000:2210
// 1000:220e      f6 d8                    NEG AL
// 1000:2210  LAB_1000_2210:
// 1000:2210      b4 0c                    MOV AH,0xc
// 1000:2212      2a e0                    SUB AH,AL
// 1000:2214      d0 ec                    SHR AH,0x1
// 1000:2216      d0 ec                    SHR AH,0x1
// 1000:2218      fe c4                    INC AH
// 1000:221a      88 65 10                 MOV byte ptr [DI + 0x10],AH
// 1000:221d      c3                       RET

step_impulse :: proc(ship: ^Ship_Record, impulse: u8) -> (actual: u8) {
	// 220a shifts the (12 - gap) byte twice. 21e3 and 21fb shift it once.
	reload :: proc(gap: u8, shifts: int) -> u8 {
		raw, _ := intrinsics.overflow_sub(u8(0x0C), gap)
		for _ in 0 ..< shifts {
			raw >>= 1
		}
		raw, _ = intrinsics.overflow_add(raw, 1)
		return raw
	}

	desired := impulse >> 4
	actual = impulse & 0x0F
	if desired == actual {
		ship.impulse_wait = 0
		return
	}

	// SUB / JNS / NEG. Both nibbles are 0..15, so the absolute gap fits in a byte.
	gap, _ := intrinsics.overflow_sub(desired, actual)
	if gap >= 0x80 {
		gap, _ = intrinsics.overflow_sub(0, gap)
	}

	if ship.impulse_wait == 0 {
		ship.impulse_wait = reload(gap, 2)
		return
	}
	wait, _ := intrinsics.overflow_sub(ship.impulse_wait, 1)
	ship.impulse_wait = wait
	if wait != 0 {
		// JA keeps the decremented wait when 12 - gap is still above it.
		raw, _ := intrinsics.overflow_sub(u8(0x0C), gap)
		if raw > wait {
			return
		}
		ship.impulse_wait = reload(gap, 1)
		return
	}

	if desired < actual {
		actual, _ = intrinsics.overflow_sub(actual, 1)
	} else {
		actual, _ = intrinsics.overflow_add(actual, 1)
	}
	ship.impulse_wait = reload(gap, 1)
	add_pending_charge(ship, u16(gap) * 2)
	return
}

// 1000:20e3 apply_damage_thresholds.
// The name is inferred from the four comparisons. DI is one ship record.
// Damage below 8 leaves the record alone. From 8, flag bits 4 and 5 are
// cleared. From 0x0C, seek is stored as 0. From 0x10, weapons_cooldown is
// stored as 0x18 on every call. From 0x14, byte_2a and get_mine are stored
// as 0. Each threshold includes the effects of the ones below it.

// @proc 1000:20e3
// status: tested
// Odin: apply_damage_thresholds
// 1000:20e3  FUN_1000_20e3:
// 1000:20e3      8a 45 0e                 MOV AL,byte ptr [DI + 0xe]
// 1000:20e6      3c 08                    CMP AL,0x8
// 1000:20e8      72 1f                    JC 0x1000:2109
// 1000:20ea      80 25 cf                 AND byte ptr [DI],0xcf
// 1000:20ed      3c 0c                    CMP AL,0xc
// 1000:20ef      72 18                    JC 0x1000:2109
// 1000:20f1      c6 45 11 00              MOV byte ptr [DI + 0x11],0x0
// 1000:20f5      3c 10                    CMP AL,0x10
// 1000:20f7      72 10                    JC 0x1000:2109
// 1000:20f9      c6 45 15 18              MOV byte ptr [DI + 0x15],0x18
// 1000:20fd      3c 14                    CMP AL,0x14
// 1000:20ff      72 08                    JC 0x1000:2109
// 1000:2101      c6 45 2a 00              MOV byte ptr [DI + 0x2a],0x0
// 1000:2105      c6 45 22 00              MOV byte ptr [DI + 0x22],0x0
// 1000:2109  LAB_1000_2109:
// 1000:2109      c3                       RET

apply_damage_thresholds :: proc(ship: ^Ship_Record) {
	damage := ship.damage
	if damage < 8 {
		return
	}
	ship.flags &= 0xCF
	if damage < 0x0C {
		return
	}
	ship.seek = 0
	if damage < 0x10 {
		return
	}
	ship.weapons_cooldown = 0x18
	if damage < 0x14 {
		return
	}
	ship.byte_2a = 0
	ship.get_mine = 0
}

// 1000:2055 charge_impulse_and_heal.
// The notes already use this name. DI is one ship. The side byte is
// side_89d8 indexed by current_side, and the frame tests read the low byte
// of frame_count.
//
// A side byte of exactly 1 stores energy 0 and returns. Otherwise a nonzero
// weapons cooldown decrements, and energy at or below 0x7D0 stores warp 0.
// The impulse charge and the heal run when the frame byte's low two bits are
// clear. The actual impulse nibble costs 0, 5, 10, 15, or 10. Energy at or
// below 0x3E8 halves that cost. Flag bit 0x20 adds energy / 0x4B, an
// unsigned division. The sum goes through add_pending_charge. Damage then
// decrements when it is nonzero, on every such frame if bit 2 of the frame
// byte is set, and otherwise only when the actual nibble is at most 2.

// @proc 1000:2055
// status: tested
// Odin: charge_impulse_and_heal
// 1000:2055  FUN_1000_2055:
// 1000:2055      8a 1e 74 a2              MOV BL,byte ptr [0xa274]
// 1000:2059      b7 00                    MOV BH,0x0
// 1000:205b      80 bf d8 89 01           CMP byte ptr [BX + 0x89d8],0x1
// 1000:2060      75 06                    JNZ 0x1000:2068
// 1000:2062      c7 45 08 00 00           MOV word ptr [DI + 0x8],0x0
// 1000:2067      c3                       RET
// 1000:2068  LAB_1000_2068:
// 1000:2068      f6 45 15 ff              TEST byte ptr [DI + 0x15],0xff
// 1000:206c      74 03                    JZ 0x1000:2071
// 1000:206e      fe 4d 15                 DEC byte ptr [DI + 0x15]
// 1000:2071  LAB_1000_2071:
// 1000:2071      81 7d 08 d0 07           CMP word ptr [DI + 0x8],0x7d0
// 1000:2076      77 04                    JA 0x1000:207c
// 1000:2078      c6 45 14 00              MOV byte ptr [DI + 0x14],0x0
// 1000:207c  LAB_1000_207c:
// 1000:207c      f6 06 d2 89 03           TEST byte ptr [0x89d2],0x3
// 1000:2081      75 5f                    JNZ 0x1000:20e2
// 1000:2083      ba 00 00                 MOV DX,0x0
// 1000:2086      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:2089      24 0f                    AND AL,0xf
// 1000:208b      74 14                    JZ 0x1000:20a1
// 1000:208d      b2 05                    MOV DL,0x5
// 1000:208f      3c 04                    CMP AL,0x4
// 1000:2091      72 0e                    JC 0x1000:20a1
// 1000:2093      b2 0a                    MOV DL,0xa
// 1000:2095      3c 08                    CMP AL,0x8
// 1000:2097      72 08                    JC 0x1000:20a1
// 1000:2099      b2 0f                    MOV DL,0xf
// 1000:209b      3c 0b                    CMP AL,0xb
// 1000:209d      72 02                    JC 0x1000:20a1
// 1000:209f      b2 0a                    MOV DL,0xa
// 1000:20a1  LAB_1000_20a1:
// 1000:20a1      81 7d 08 e8 03           CMP word ptr [DI + 0x8],0x3e8
// 1000:20a6      77 02                    JA 0x1000:20aa
// 1000:20a8      d1 ea                    SHR DX,0x1
// 1000:20aa  LAB_1000_20aa:
// 1000:20aa      8b c2                    MOV AX,DX
// 1000:20ac      f6 05 20                 TEST byte ptr [DI],0x20
// 1000:20af      74 0e                    JZ 0x1000:20bf
// 1000:20b1      52                       PUSH DX
// 1000:20b2      b9 4b 00                 MOV CX,0x4b
// 1000:20b5      8b 45 08                 MOV AX,word ptr [DI + 0x8]
// 1000:20b8      33 d2                    XOR DX,DX
// 1000:20ba      f7 f1                    DIV CX
// 1000:20bc      5a                       POP DX
// 1000:20bd      03 c2                    ADD AX,DX
// 1000:20bf  LAB_1000_20bf:
// 1000:20bf      e8 d9 02                 CALL 0x1000:239b
// 1000:20c2      f6 06 d2 89 03           TEST byte ptr [0x89d2],0x3
// 1000:20c7      75 19                    JNZ 0x1000:20e2
// 1000:20c9      f6 06 d2 89 04           TEST byte ptr [0x89d2],0x4
// 1000:20ce      75 09                    JNZ 0x1000:20d9
// 1000:20d0      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:20d3      24 0f                    AND AL,0xf
// 1000:20d5      3c 02                    CMP AL,0x2
// 1000:20d7      77 09                    JA 0x1000:20e2
// 1000:20d9  LAB_1000_20d9:
// 1000:20d9      f6 45 0e ff              TEST byte ptr [DI + 0xe],0xff
// 1000:20dd      74 03                    JZ 0x1000:20e2
// 1000:20df      fe 4d 0e                 DEC byte ptr [DI + 0xe]
// 1000:20e2  LAB_1000_20e2:
// 1000:20e2      c3                       RET

charge_impulse_and_heal :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	// Actual nibble. 0 costs nothing. 1..3 cost 5, 4..7 cost 10, 8..10 cost
	// 15, and 11..15 cost 10. The comparisons are unsigned, matching JC.
	impulse_cost :: proc(nibble: u8) -> u16 {
		if nibble == 0 {
			return 0
		}
		if nibble < 4 {
			return 5
		}
		if nibble < 8 {
			return 10
		}
		if nibble < 0x0B {
			return 15
		}
		return 10
	}

	if ds.side_89d8[ds.current_side] == 1 {
		ship.energy = 0
		return
	}
	if ship.weapons_cooldown != 0 {
		ship.weapons_cooldown -= 1
	}
	if ship.energy <= 0x07D0 {
		ship.warp = 0
	}
	// TEST byte ptr [frame_count], 3. The high byte of the word is not read.
	frame := u8(ds.frame_count)
	if frame & 3 != 0 {
		return
	}

	cost := impulse_cost(ship.impulse & 0x0F)
	if ship.energy <= 0x03E8 {
		cost >>= 1
	}
	ax := cost
	if ship.flags & 0x20 != 0 {
		// Unsigned DIV of the energy word by 0x4B. The quotient is added to
		// the cost. The add wraps; these inputs stay inside a word.
		ax, _ = intrinsics.overflow_add(ship.energy / 0x4B, cost)
	}
	add_pending_charge(ship, ax)

	// 1000:20c2 repeats the test at 2081. The charge call does not write the
	// frame count, so both tests see the same byte.
	if frame & 3 != 0 {
		return
	}
	if frame & 4 == 0 && (ship.impulse & 0x0F) > 2 {
		return
	}
	if ship.damage != 0 {
		ship.damage -= 1
	}
}

// 1000:23b3 read_handicap.
// The notes already use this name. 1000:1ece pops the return address and
// reads the pointer table that follows this call. That table is the four id
// records at A226, stride 0x0B. The returned byte is ids[current_side & 3][4].

// @proc 1000:23b3
// status: tested
// Odin: read_handicap
// 1000:23b3  FUN_1000_23b3:
// 1000:23b3      53                       PUSH BX
// 1000:23b4      e8 17 fb                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:23bf  [ptr] 1000:a226 1000:a231 1000:a23c 1000:a247
// 1000:23bf  LAB_1000_23bf:
// 1000:23bf      8a 47 04                 MOV AL,byte ptr [BX + 0x4]
// 1000:23c2      5b                       POP BX
// 1000:23c3      c3                       RET

read_handicap :: proc(ds: ^DS_Segment) -> u8 {
	return ds.ids[ds.current_side & 3][4]
}

// 1000:226c drain_invisibility.
// The notes already use this name. DI is one ship. The frame tests read the
// low byte of frame_count. An odd frame returns. A shot in flight, flag bit
// 0x10 clear, or flag bits 0x44 set also return. An invisibility byte of 0
// clears flag bit 0x10. Otherwise the byte decrements. A handicap of 4 or
// more skips that decrement when the frame byte's low two bits are clear.
// Reaching zero clears flag bit 0x10.

// @proc 1000:226c
// status: tested
// Odin: drain_invisibility
// 1000:226c  FUN_1000_226c:
// 1000:226c      a0 d2 89                 MOV AL,[0x89d2]
// 1000:226f      24 01                    AND AL,0x1
// 1000:2271      75 2e                    JNZ 0x1000:22a1
// 1000:2273      f6 45 19 ff              TEST byte ptr [DI + 0x19],0xff
// 1000:2277      75 28                    JNZ 0x1000:22a1
// 1000:2279      f6 05 10                 TEST byte ptr [DI],0x10
// 1000:227c      74 23                    JZ 0x1000:22a1
// 1000:227e      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:2281      75 1e                    JNZ 0x1000:22a1
// 1000:2283      8a 45 0f                 MOV AL,byte ptr [DI + 0xf]
// 1000:2286      22 c0                    AND AL,AL
// 1000:2288      74 13                    JZ 0x1000:229d
// 1000:228a      e8 26 01                 CALL 0x1000:23b3
// 1000:228d      3c 04                    CMP AL,0x4
// 1000:228f      72 07                    JC 0x1000:2298
// 1000:2291      f6 06 d2 89 03           TEST byte ptr [0x89d2],0x3
// 1000:2296      74 09                    JZ 0x1000:22a1
// 1000:2298  LAB_1000_2298:
// 1000:2298      fe 4d 0f                 DEC byte ptr [DI + 0xf]
// 1000:229b      75 04                    JNZ 0x1000:22a1
// 1000:229d  LAB_1000_229d:
// 1000:229d      80 25 ef                 AND byte ptr [DI],0xef
// 1000:22a0      c3                       RET
// 1000:22a1  LAB_1000_22a1:
// 1000:22a1      c3                       RET

drain_invisibility :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	frame := u8(ds.frame_count)
	if frame & 1 != 0 {
		return
	}
	if ship.shot != 0 {
		return
	}
	if ship.flags & 0x10 == 0 {
		return
	}
	if ship.flags & 0x44 != 0 {
		return
	}
	if ship.invisibility != 0 {
		handicap := read_handicap(ds)
		if handicap >= 4 && frame & 3 == 0 {
			return
		}
		ship.invisibility -= 1
		if ship.invisibility != 0 {
			return
		}
	}
	ship.flags &= 0xEF
}

// 1000:2002 spawn_debris.
// The notes already use this name. DI is the ship. The first of the 48
// debris slots whose lifetime byte is 0 receives lifetime 0xC8, the ship's
// X and Y, its plane, and its team. A full list leaves the ship untouched.

// @proc 1000:2002
// status: tested
// Odin: spawn_debris
// 1000:2002  FUN_1000_2002:
// 1000:2002      be 8c a0                 MOV SI,0xa08c
// 1000:2005      b9 30 00                 MOV CX,0x30
// 1000:2008  LAB_1000_2008:
// 1000:2008      80 3c 00                 CMP byte ptr [SI],0x0
// 1000:200b      74 06                    JZ 0x1000:2013
// 1000:200d      83 c6 07                 ADD SI,0x7
// 1000:2010      e2 f6                    LOOP 0x1000:2008
// 1000:2012      c3                       RET
// 1000:2013  LAB_1000_2013:
// 1000:2013      c6 04 c8                 MOV byte ptr [SI],0xc8
// 1000:2016      8b 45 01                 MOV AX,word ptr [DI + 0x1]
// 1000:2019      89 44 01                 MOV word ptr [SI + 0x1],AX
// 1000:201c      8b 45 03                 MOV AX,word ptr [DI + 0x3]
// 1000:201f      89 44 03                 MOV word ptr [SI + 0x3],AX
// 1000:2022      8a 45 18                 MOV AL,byte ptr [DI + 0x18]
// 1000:2025      88 44 06                 MOV byte ptr [SI + 0x6],AL
// 1000:2028      8a 45 05                 MOV AL,byte ptr [DI + 0x5]
// 1000:202b      88 44 05                 MOV byte ptr [SI + 0x5],AL
// 1000:202e      c3                       RET

spawn_debris :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	for &slot in ds.debris {
		if slot[0] != 0 {
			continue
		}
		slot[0] = 0xC8
		slot[1] = u8(ship.x)
		slot[2] = u8(ship.x >> 8)
		slot[3] = u8(ship.y)
		slot[4] = u8(ship.y >> 8)
		slot[5] = ship.plane
		slot[6] = ship.team
		return
	}
}

// 1000:202f age_debris.
// The notes already use this name. The low byte of frame_count must
// have its low 3 bits equal to 4. Each of the 48 slots whose lifetime
// is nonzero counts down. A lifetime that hits zero calls checksum_a800,
// which returns. The other six bytes of the slot stay.

// @proc 1000:202f
// status: tested
// Odin: age_debris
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

age_debris :: proc(ds: ^DS_Segment) {
	if u8(ds.frame_count) & 7 != 4 {
		return
	}
	for &slot in ds.debris {
		if slot[0] == 0 {
			continue
		}
		slot[0] -= 1
		if slot[0] == 0 {
			checksum_a800()
		}
	}
}

// 1000:2343 tick_mine_lifetimes.
// The name is inferred from the lifetime byte. Four bases, 20 mines each.
// A lifetime of 0 stays. A lifetime of 1 is cleared and the base stock at
// +06 increments, wrapping in the byte. A lifetime of 2 decrements on every
// call. A lifetime above 2 decrements when the low byte of frame_count has
// its low three bits clear.

// @proc 1000:2343
// status: tested
// Odin: tick_mine_lifetimes
// 1000:2343  FUN_1000_2343:
// 1000:2343      be 14 90                 MOV SI,0x9014
// 1000:2346      bf 4c 90                 MOV DI,0x904c
// 1000:2349      b9 04 00                 MOV CX,0x4
// 1000:234c  LAB_1000_234c:
// 1000:234c      51                       PUSH CX
// 1000:234d      b9 14 00                 MOV CX,0x14
// 1000:2350  LAB_1000_2350:
// 1000:2350      8a 05                    MOV AL,byte ptr [DI]
// 1000:2352      22 c0                    AND AL,AL
// 1000:2354      74 19                    JZ 0x1000:236f
// 1000:2356      fe c8                    DEC AL
// 1000:2358      74 0f                    JZ 0x1000:2369
// 1000:235a      fe c8                    DEC AL
// 1000:235c      74 07                    JZ 0x1000:2365
// 1000:235e      f6 06 d2 89 07           TEST byte ptr [0x89d2],0x7
// 1000:2363      75 0a                    JNZ 0x1000:236f
// 1000:2365  LAB_1000_2365:
// 1000:2365      fe 0d                    DEC byte ptr [DI]
// 1000:2367      eb 06                    JMP 0x1000:236f
// 1000:2369  LAB_1000_2369:
// 1000:2369      c6 05 00                 MOV byte ptr [DI],0x0
// 1000:236c      fe 44 06                 INC byte ptr [SI + 0x6]
// 1000:236f  LAB_1000_236f:
// 1000:236f      83 c7 08                 ADD DI,0x8
// 1000:2372      e2 dc                    LOOP 0x1000:2350
// 1000:2374      59                       POP CX
// 1000:2375      83 c6 0e                 ADD SI,0xe
// 1000:2378      e2 d2                    LOOP 0x1000:234c
// 1000:237a      c3                       RET

tick_mine_lifetimes :: proc(ds: ^DS_Segment) {
	frame := u8(ds.frame_count)
	for side in 0 ..< 4 {
		for &mine in ds.mines[side] {
			life := mine[0]
			if life == 0 {
				continue
			}
			if life == 1 {
				mine[0] = 0
				stock, _ := intrinsics.overflow_add(ds.bases[side][6], 1)
				ds.bases[side][6] = stock
				continue
			}
			if life == 2 || frame & 7 == 0 {
				mine[0] = life - 1
			}
		}
	}
}

// 1000:16fe update_pause.
// The notes already use this name. A zero mask clears the delay. While bit 7
// is clear, a zero delay ORs 0x8F into the mask and a nonzero delay
// decrements. While bit 7 is set, a side whose end byte is nonzero, or whose
// id does not start with 'm', loses its low bit. A zero low nibble then
// clears the whole mask.

// @proc 1000:16fe
// status: tested
// Odin: update_pause
// 1000:16fe  FUN_1000_16fe:
// 1000:16fe      f6 06 6c a2 ff           TEST byte ptr [0xa26c],0xff
// 1000:1703      75 06                    JNZ 0x1000:170b
// 1000:1705      c6 06 6d a2 00           MOV byte ptr [0xa26d],0x0
// 1000:170a      c3                       RET
// 1000:170b  LAB_1000_170b:
// 1000:170b      f6 06 6c a2 80           TEST byte ptr [0xa26c],0x80
// 1000:1710      75 12                    JNZ 0x1000:1724
// 1000:1712      80 3e 6d a2 00           CMP byte ptr [0xa26d],0x0
// 1000:1717      75 06                    JNZ 0x1000:171f
// 1000:1719      80 0e 6c a2 8f           OR byte ptr [0xa26c],0x8f
// 1000:171e      c3                       RET
// 1000:171f  LAB_1000_171f:
// 1000:171f      fe 0e 6d a2              DEC byte ptr [0xa26d]
// 1000:1723      c3                       RET
// 1000:1724  LAB_1000_1724:
// 1000:1724      bb e0 89                 MOV BX,0x89e0
// 1000:1727      bf 26 a2                 MOV DI,0xa226
// 1000:172a      b9 00 00                 MOV CX,0x0
// 1000:172d  LAB_1000_172d:
// 1000:172d      80 3f 00                 CMP byte ptr [BX],0x0
// 1000:1730      75 05                    JNZ 0x1000:1737
// 1000:1732      80 3d 6d                 CMP byte ptr [DI],0x6d
// 1000:1735      75 0a                    JNZ 0x1000:1741
// 1000:1737  LAB_1000_1737:
// 1000:1737      b0 01                    MOV AL,0x1
// 1000:1739      d2 e0                    SHL AL,CL
// 1000:173b      f6 d0                    NOT AL
// 1000:173d      20 06 6c a2              AND byte ptr [0xa26c],AL
// 1000:1741  LAB_1000_1741:
// 1000:1741      fe c1                    INC CL
// 1000:1743      43                       INC BX
// 1000:1744      83 c7 0b                 ADD DI,0xb
// 1000:1747      80 f9 04                 CMP CL,0x4
// 1000:174a      72 e1                    JC 0x1000:172d
// 1000:174c      f6 06 6c a2 0f           TEST byte ptr [0xa26c],0xf
// 1000:1751      75 05                    JNZ 0x1000:1758
// 1000:1753      c6 06 6c a2 00           MOV byte ptr [0xa26c],0x0
// 1000:1758  LAB_1000_1758:
// 1000:1758      c3                       RET

update_pause :: proc(ds: ^DS_Segment) {
	if ds.pause_mask == 0 {
		ds.pause_delay = 0
		return
	}
	if ds.pause_mask & 0x80 == 0 {
		if ds.pause_delay == 0 {
			ds.pause_mask |= 0x8F
		} else {
			ds.pause_delay -= 1
		}
		return
	}
	for side in 0 ..< 4 {
		if ds.side_end[side] != 0 || ds.ids[side][0] != 'm' {
			bit := u8(1) << uint(side)
			ds.pause_mask &= ~bit
		}
	}
	if ds.pause_mask & 0x0F == 0 {
		ds.pause_mask = 0
	}
}

// 1000:1759 drain_key_ring.
// The notes already use this name. Up to four bytes are copied from the ring
// at 00E5 into key_packet. The read pointer wraps from 00ED back to 00E5.
// An empty ring or a zero key fills the packet's remaining bytes with 0, or
// with 0x86 when clock_enable is 0. A zero key is consumed before the fill.

// @proc 1000:1759
// status: tested
// Odin: drain_key_ring
// 1000:1759  FUN_1000_1759:
// 1000:1759      bf 0d a2                 MOV DI,0xa20d
// 1000:175c      b9 04 00                 MOV CX,0x4
// 1000:175f  LAB_1000_175f:
// 1000:175f      8b 1e e1 00              MOV BX,word ptr [0xe1]
// 1000:1763      3b 1e e3 00              CMP BX,word ptr [0xe3]
// 1000:1767      b0 00                    MOV AL,0x0
// 1000:1769      74 18                    JZ 0x1000:1783
// 1000:176b      8a 07                    MOV AL,byte ptr [BX]
// 1000:176d      43                       INC BX
// 1000:176e      81 fb ed 00              CMP BX,0xed
// 1000:1772      75 03                    JNZ 0x1000:1777
// 1000:1774      bb e5 00                 MOV BX,0xe5
// 1000:1777  LAB_1000_1777:
// 1000:1777      89 1e e1 00              MOV word ptr [0xe1],BX
// 1000:177b      22 c0                    AND AL,AL
// 1000:177d      74 04                    JZ 0x1000:1783
// 1000:177f      aa                       STOSB ES:DI
// 1000:1780      e2 dd                    LOOP 0x1000:175f
// 1000:1782      c3                       RET
// 1000:1783  LAB_1000_1783:
// 1000:1783      80 3e 03 a2 00           CMP byte ptr [0xa203],0x0
// 1000:1788      75 02                    JNZ 0x1000:178c
// 1000:178a      b0 86                    MOV AL,0x86
// 1000:178c  LAB_1000_178c:
// 1000:178c      f3 aa                    STOSB.REP ES:DI
// 1000:178e      c3                       RET

drain_key_ring :: proc(ds: ^DS_Segment) {
	// REP STOSB writes the slots still counted, including the one being filled.
	fill :: proc(ds: ^DS_Segment, at, count: int) {
		al := u8(0)
		if ds.clock_enable == 0 {
			al = 0x86
		}
		for i in 0 ..< count {
			ds.key_packet[at + i] = al
		}
	}

	at := 0
	left := 4
	for {
		if ds.key_read == ds.key_write {
			fill(ds, at, left)
			return
		}
		key := ds.key_ring[ds.key_read - 0x00E5]
		next := ds.key_read + 1
		if next == 0x00ED {
			next = 0x00E5
		}
		ds.key_read = next
		if key == 0 {
			fill(ds, at, left)
			return
		}
		ds.key_packet[at] = key
		at += 1
		left -= 1
		if left == 0 {
			return
		}
	}
}

// 1000:382a step_position.
// The notes already use this name. Speed is AH before the decrement and
// heading is AL. The word table at CS:387C holds eight bytes per speed and
// two bytes per heading low nibble. The low byte is the X step and the high
// byte is the Y step. Heading bits 2–3 rotate that vector, and both axes
// are masked with 0x3FFF. A ship caller aims DI at the record. A shot caller
// adds 0x19 to DI first, so the adds land on the shot position. DEC of a
// zero speed wraps the row index into the bytes after the 31-row table.
// The ship caller skips that zero.

// @proc 1000:382a
// status: tested
// Odin: step_position
// 1000:382a  FUN_1000_382a:
// 1000:382a      52                       PUSH DX
// 1000:382b      51                       PUSH CX
// 1000:382c      fe cc                    DEC AH
// 1000:382e      8a dc                    MOV BL,AH
// 1000:3830      32 ff                    XOR BH,BH
// 1000:3832      03 db                    ADD BX,BX
// 1000:3834      03 db                    ADD BX,BX
// 1000:3836      03 db                    ADD BX,BX
// 1000:3838      81 c3 7c 38              ADD BX,0x387c
// 1000:383c      8a d0                    MOV DL,AL
// 1000:383e      81 e2 03 00              AND DX,0x3
// 1000:3842      03 d2                    ADD DX,DX
// 1000:3844      03 da                    ADD BX,DX
// 1000:3846      8a d0                    MOV DL,AL
// 1000:3848      2e 8b 07                 MOV AX,word ptr CS:[BX]
// 1000:384b      8a cc                    MOV CL,AH
// 1000:384d      32 e4                    XOR AH,AH
// 1000:384f      32 ed                    XOR CH,CH
// 1000:3851      80 e2 0c                 AND DL,0xc
// 1000:3854      74 13                    JZ 0x1000:3869
// 1000:3856      91                       XCHG AX,CX
// 1000:3857      f7 d9                    NEG CX
// 1000:3859      80 fa 04                 CMP DL,0x4
// 1000:385c      74 0b                    JZ 0x1000:3869
// 1000:385e      91                       XCHG AX,CX
// 1000:385f      f7 d9                    NEG CX
// 1000:3861      80 fa 08                 CMP DL,0x8
// 1000:3864      74 03                    JZ 0x1000:3869
// 1000:3866      91                       XCHG AX,CX
// 1000:3867      f7 d9                    NEG CX
// 1000:3869  LAB_1000_3869:
// 1000:3869      01 45 01                 ADD word ptr [DI + 0x1],AX
// 1000:386c      81 65 01 ff 3f           AND word ptr [DI + 0x1],0x3fff
// 1000:3871      01 4d 03                 ADD word ptr [DI + 0x3],CX
// 1000:3874      81 65 03 ff 3f           AND word ptr [DI + 0x3],0x3fff
// 1000:3879      59                       POP CX
// 1000:387a      5a                       POP DX
// 1000:387b      c3                       RET

@(private)
STEP_COM :: #load("../../TREK28.COM")

step_position :: proc(x, y: ^u16, speed, heading: u8) {
	image := string(STEP_COM)
	row, _ := intrinsics.overflow_sub(speed, 1)
	off := 0x387C + int(row) * 8 + int(heading & 3) * 2
	dx := u16(image[off])
	dy := u16(image[off + 1])
	quad := heading & 0x0C
	if quad != 0 {
		dx, dy = dy, dx
		dy = neg16(dy)
		if quad != 4 {
			dx, dy = dy, dx
			dy = neg16(dy)
			if quad != 8 {
				dx, dy = dy, dx
				dy = neg16(dy)
			}
		}
	}
	x^ = add16(x^, dx) & 0x3FFF
	y^ = add16(y^, dy) & 0x3FFF
}

// 1000:1d64 fill_mine_slot.
// The name is inferred. The notes describe this filler, used by the mine
// command and by energy death, and they do not name the procedure.
// SI is one side's 20 mine slots. The first zero lifetime receives 0xFA,
// the ship's X, Y, and plane, side +17, and team +18. The mine count
// decrements, and that byte wraps. A full side returns with the ship
// untouched.

// @proc 1000:1d64
// status: tested
// Odin: fill_mine_slot
// 1000:1d64  FUN_1000_1d64:
// 1000:1d64      b9 14 00                 MOV CX,0x14
// 1000:1d67  LAB_1000_1d67:
// 1000:1d67      80 3c 00                 CMP byte ptr [SI],0x0
// 1000:1d6a      74 06                    JZ 0x1000:1d72
// 1000:1d6c      83 c6 08                 ADD SI,0x8
// 1000:1d6f      e2 f6                    LOOP 0x1000:1d67
// 1000:1d71      c3                       RET
// 1000:1d72  LAB_1000_1d72:
// 1000:1d72      fe 4d 06                 DEC byte ptr [DI + 0x6]
// 1000:1d75      c6 04 fa                 MOV byte ptr [SI],0xfa
// 1000:1d78      8b 45 01                 MOV AX,word ptr [DI + 0x1]
// 1000:1d7b      89 44 01                 MOV word ptr [SI + 0x1],AX
// 1000:1d7e      8b 45 03                 MOV AX,word ptr [DI + 0x3]
// 1000:1d81      89 44 03                 MOV word ptr [SI + 0x3],AX
// 1000:1d84      8a 45 05                 MOV AL,byte ptr [DI + 0x5]
// 1000:1d87      88 44 05                 MOV byte ptr [SI + 0x5],AL
// 1000:1d8a      8a 45 18                 MOV AL,byte ptr [DI + 0x18]
// 1000:1d8d      88 44 07                 MOV byte ptr [SI + 0x7],AL
// 1000:1d90      8a 45 17                 MOV AL,byte ptr [DI + 0x17]
// 1000:1d93      88 44 06                 MOV byte ptr [SI + 0x6],AL
// 1000:1d96      c3                       RET

fill_mine_slot :: proc(slots: ^[20][8]u8, ship: ^Ship_Record) {
	for &slot in slots {
		if slot[0] != 0 {
			continue
		}
		mines, _ := intrinsics.overflow_sub(ship.mines, 1)
		ship.mines = mines
		slot[0] = 0xFA
		slot[1] = u8(ship.x)
		slot[2] = u8(ship.x >> 8)
		slot[3] = u8(ship.y)
		slot[4] = u8(ship.y >> 8)
		slot[5] = ship.plane
		slot[6] = ship.own_side
		slot[7] = ship.team
		return
	}
}

// 1000:210a apply_energy_charge.
// The notes already use this name. A handicap of 3 or more halves the
// pending charge. Flag bits 0x44 shift that charge twice more, and again
// when it is still at least 0x1F40. Energy below 0x2710 is left alone on
// that path. Energy at or above 0x2710 is reduced and then floored at
// 0x2710. The other path adds 10 when the frame's low two bits are clear
// and energy is at most 0x88B8, then subtracts the charge. A zero result
// or a borrow dumps one mine per mine still carried and replaces the flag
// byte with 8, or with 12 when the original charge word is at least
// 0xC350. A full mine list does not decrement the count, so that dump
// repeats. Energy at or below 0xC8 clears flag bit 4. The charge word is
// stored as 0 on every path.

// @proc 1000:210a
// status: tested
// Odin: apply_energy_charge
// 1000:210a  FUN_1000_210a:
// 1000:210a      e8 a6 02                 CALL 0x1000:23b3
// 1000:210d      3c 03                    CMP AL,0x3
// 1000:210f      8b 45 0c                 MOV AX,word ptr [DI + 0xc]
// 1000:2112      72 02                    JC 0x1000:2116
// 1000:2114      d1 e8                    SHR AX,0x1
// 1000:2116  LAB_1000_2116:
// 1000:2116      8b 5d 08                 MOV BX,word ptr [DI + 0x8]
// 1000:2119      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:211c      74 20                    JZ 0x1000:213e
// 1000:211e      d1 e8                    SHR AX,0x1
// 1000:2120      d1 e8                    SHR AX,0x1
// 1000:2122      3d 40 1f                 CMP AX,0x1f40
// 1000:2125      72 04                    JC 0x1000:212b
// 1000:2127      d1 e8                    SHR AX,0x1
// 1000:2129      d1 e8                    SHR AX,0x1
// 1000:212b  LAB_1000_212b:
// 1000:212b      81 fb 10 27              CMP BX,0x2710
// 1000:212f      72 54                    JC 0x1000:2185
// 1000:2131      2b d8                    SUB BX,AX
// 1000:2133      81 fb 10 27              CMP BX,0x2710
// 1000:2137      77 19                    JA 0x1000:2152
// 1000:2139      bb 10 27                 MOV BX,0x2710
// 1000:213c      eb 14                    JMP 0x1000:2152
// 1000:213e  LAB_1000_213e:
// 1000:213e      f6 06 d2 89 03           TEST byte ptr [0x89d2],0x3
// 1000:2143      75 09                    JNZ 0x1000:214e
// 1000:2145      81 fb b8 88              CMP BX,0x88b8
// 1000:2149      77 03                    JA 0x1000:214e
// 1000:214b      83 c3 0a                 ADD BX,0xa
// 1000:214e  LAB_1000_214e:
// 1000:214e      2b d8                    SUB BX,AX
// 1000:2150      76 0e                    JBE 0x1000:2160
// 1000:2152  LAB_1000_2152:
// 1000:2152      89 5d 08                 MOV word ptr [DI + 0x8],BX
// 1000:2155      81 fb c8 00              CMP BX,0xc8
// 1000:2159      77 2a                    JA 0x1000:2185
// 1000:215b      80 25 ef                 AND byte ptr [DI],0xef
// 1000:215e      eb 25                    JMP 0x1000:2185
// 1000:2160  LAB_1000_2160:
// 1000:2160      e8 6b fd                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:216b  [ptr] 1000:904c 1000:90ec 1000:918c 1000:922c
// 1000:216b  LAB_1000_216b:
// 1000:216b      8b f3                    MOV SI,BX
// 1000:216d      f6 45 06 ff              TEST byte ptr [DI + 0x6],0xff
// 1000:2171      74 05                    JZ 0x1000:2178
// 1000:2173      e8 ee fb                 CALL 0x1000:1d64
// 1000:2176      eb e8                    JMP 0x1000:2160
// 1000:2178  LAB_1000_2178:
// 1000:2178      81 7d 0c 50 c3           CMP word ptr [DI + 0xc],0xc350
// 1000:217d      b0 08                    MOV AL,0x8
// 1000:217f      72 02                    JC 0x1000:2183
// 1000:2181      b0 0c                    MOV AL,0xc
// 1000:2183  LAB_1000_2183:
// 1000:2183      88 05                    MOV byte ptr [DI],AL
// 1000:2185  LAB_1000_2185:
// 1000:2185      c7 45 0c 00 00           MOV word ptr [DI + 0xc],0x0
// 1000:218a      c3                       RET

apply_energy_charge :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	// 2152 stores the surviving energy and clears invisibility at or below 0xC8.
	store_energy :: proc(ship: ^Ship_Record, energy: u16) {
		ship.energy = energy
		if energy <= 0xC8 {
			ship.flags &= 0xEF
		}
	}

	charge := ship.pending_charge
	if read_handicap(ds) >= 3 {
		charge >>= 1
	}
	energy := ship.energy
	if ship.flags & 0x44 != 0 {
		charge >>= 2
		if charge >= 0x1F40 {
			charge >>= 2
		}
		if energy >= 0x2710 {
			energy = sub16(energy, charge)
			if energy <= 0x2710 {
				energy = 0x2710
			}
			store_energy(ship, energy)
		}
	} else {
		if u8(ds.frame_count) & 3 == 0 && energy <= 0x88B8 {
			energy = add16(energy, 10)
		}
		result, borrow := intrinsics.overflow_sub(energy, charge)
		if borrow || result == 0 {
			for ship.mines != 0 {
				fill_mine_slot(&ds.mines[ds.current_side & 3], ship)
			}
			ship.flags = 8
			if ship.pending_charge >= 0xC350 {
				ship.flags = 12
			}
		} else {
			store_energy(ship, result)
		}
	}
	ship.pending_charge = 0
}

// 1000:37ac move_ships_and_shots.
// The notes already use this name. It walks the 8 records at 8A8C and then
// the 16 ships. An alive record whose actual impulse nibble is nonzero takes
// one step. Actual impulse of 11 or more, a nonzero warp timer, and energy
// of at least 2000 decrements the timer, charges 0x64, and adds 9 to the
// speed. A shot in flight steps from the word at +1F. Below 4, that word's
// high byte is replaced with the shot byte times 4. The shot byte then
// counts down, and a result of 0x80 or 0xC0 is stored as 0.

// @proc 1000:37ac
// status: tested
// Odin: move_ships_and_shots
// 1000:37ac  FUN_1000_37ac:
// 1000:37ac      bf 8c 8a                 MOV DI,0x8a8c
// 1000:37af      b1 08                    MOV CL,0x8
// 1000:37b1      80 c1 10                 ADD CL,0x10
// 1000:37b4      32 ed                    XOR CH,CH
// 1000:37b6  LAB_1000_37b6:
// 1000:37b6      51                       PUSH CX
// 1000:37b7      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:37ba      74 30                    JZ 0x1000:37ec
// 1000:37bc      8b 45 0a                 MOV AX,word ptr [DI + 0xa]
// 1000:37bf      80 e4 0f                 AND AH,0xf
// 1000:37c2      80 fc 0b                 CMP AH,0xb
// 1000:37c5      72 1b                    JC 0x1000:37e2
// 1000:37c7      f6 45 14 ff              TEST byte ptr [DI + 0x14],0xff
// 1000:37cb      74 15                    JZ 0x1000:37e2
// 1000:37cd      81 7d 08 d0 07           CMP word ptr [DI + 0x8],0x7d0
// 1000:37d2      72 0e                    JC 0x1000:37e2
// 1000:37d4      fe 4d 14                 DEC byte ptr [DI + 0x14]
// 1000:37d7      50                       PUSH AX
// 1000:37d8      b8 64 00                 MOV AX,0x64
// 1000:37db      e8 bd eb                 CALL 0x1000:239b
// 1000:37de      58                       POP AX
// 1000:37df      80 c4 09                 ADD AH,0x9
// 1000:37e2  LAB_1000_37e2:
// 1000:37e2      80 e4 1f                 AND AH,0x1f
// 1000:37e5      74 05                    JZ 0x1000:37ec
// 1000:37e7      24 0f                    AND AL,0xf
// 1000:37e9      e8 3e 00                 CALL 0x1000:382a
// 1000:37ec  LAB_1000_37ec:
// 1000:37ec      8a 45 19                 MOV AL,byte ptr [DI + 0x19]
// 1000:37ef      a8 ff                    TEST AL,0xff
// 1000:37f1      74 30                    JZ 0x1000:3823
// 1000:37f3      3c 04                    CMP AL,0x4
// 1000:37f5      73 07                    JNC 0x1000:37fe
// 1000:37f7      02 c0                    ADD AL,AL
// 1000:37f9      02 c0                    ADD AL,AL
// 1000:37fb      88 45 20                 MOV byte ptr [DI + 0x20],AL
// 1000:37fe  LAB_1000_37fe:
// 1000:37fe      8b 45 1f                 MOV AX,word ptr [DI + 0x1f]
// 1000:3801      25 0f 1f                 AND AX,0x1f0f
// 1000:3804      80 fc 00                 CMP AH,0x0
// 1000:3807      74 08                    JZ 0x1000:3811
// 1000:3809      57                       PUSH DI
// 1000:380a      83 c7 19                 ADD DI,0x19
// 1000:380d      e8 1a 00                 CALL 0x1000:382a
// 1000:3810      5f                       POP DI
// 1000:3811  LAB_1000_3811:
// 1000:3811      fe 4d 19                 DEC byte ptr [DI + 0x19]
// 1000:3814      8a 45 19                 MOV AL,byte ptr [DI + 0x19]
// 1000:3817      3c 80                    CMP AL,0x80
// 1000:3819      74 04                    JZ 0x1000:381f
// 1000:381b      3c c0                    CMP AL,0xc0
// 1000:381d      75 04                    JNZ 0x1000:3823
// 1000:381f  LAB_1000_381f:
// 1000:381f      c6 45 19 00              MOV byte ptr [DI + 0x19],0x0
// 1000:3823  LAB_1000_3823:
// 1000:3823      83 c7 3b                 ADD DI,0x3b
// 1000:3826      59                       POP CX
// 1000:3827      e2 8d                    LOOP 0x1000:37b6
// 1000:3829      c3                       RET

move_ships_and_shots :: proc(ds: ^DS_Segment) {
	record_at :: proc(ds: ^DS_Segment, index: int) -> ^Ship_Record {
		if index < 8 {
			return &ds.extra_records[index]
		}
		n := index - 8
		return &ds.ships[n / 4][n % 4]
	}

	for index in 0 ..< 24 {
		ship := record_at(ds, index)
		if ship.flags & 0x80 != 0 {
			speed := ship.impulse & 0x0F
			if speed >= 0x0B && ship.warp != 0 && ship.energy >= 0x07D0 {
				ship.warp -= 1
				add_pending_charge(ship, 0x64)
				speed += 9
			}
			speed &= 0x1F
			if speed != 0 {
				step_position(&ship.x, &ship.y, speed, ship.heading & 0x0F)
			}
		}
		if ship.shot != 0 {
			if ship.shot < 4 {
				ship.shot_heading = (ship.shot_heading & 0x00FF) | (u16(ship.shot << 2) << 8)
			}
			shot_speed := u8(ship.shot_heading >> 8) & 0x1F
			shot_heading := u8(ship.shot_heading) & 0x0F
			if shot_speed != 0 {
				step_position(&ship.shot_x, &ship.shot_y, shot_speed, shot_heading)
			}
			ship.shot -= 1
			if ship.shot == 0x80 || ship.shot == 0xC0 {
				ship.shot = 0
			}
		}
	}
}

// 1000:4459 spawn_ship.
// The notes already use this name. DI is the ship and CL is its index in
// the side, 0..3. Carry set means the base refused the spawn.
//
// Formation, byte 34, and seek are cleared before either check. No ships
// left, or base energy at or below 200, returns carry and leaves the rest
// of the record and the base alone. Otherwise the base spends one ship and
// 100 energy. The repeat store then zeroes the 0x3B record at DI, which
// wipes those three stores. The fill copies the base's side byte to +17
// and +2B, the team, and the plane to +05 and +31, then the base position
// into the ship and the homing words. Flags become 0x80 and impulse 0x11.
// Handicap 4, or mode bit 0, keeps 5 torpedoes, energy 0x1D4C, and
// invisibility 0x63. Handicap 3 steps down to 2, 0x0BB8, and 0x32. Any
// other handicap stores 0, 0x03E8, and 0x14. The heading byte is the index
// times 68, computed with 8-bit adds, so an index of 4 wraps to 0x10.
// 1000:1ece's base table is bases[current_side & 3].

// @proc 1000:4459
// status: tested
// Odin: spawn_ship
// 1000:4459  FUN_1000_4459:
// 1000:4459      c7 45 32 00 00           MOV word ptr [DI + 0x32],0x0
// 1000:445e      c6 45 34 00              MOV byte ptr [DI + 0x34],0x0
// 1000:4462      c6 45 11 00              MOV byte ptr [DI + 0x11],0x0
// 1000:4466      e8 65 da                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:4471  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
// 1000:4471  LAB_1000_4471:
// 1000:4471      8b f3                    MOV SI,BX
// 1000:4473      80 7c 0a 00              CMP byte ptr [SI + 0xa],0x0
// 1000:4477      75 02                    JNZ 0x1000:447b
// 1000:4479      f9                       STC
// 1000:447a      c3                       RET
// 1000:447b  LAB_1000_447b:
// 1000:447b      81 7c 08 c8 00           CMP word ptr [SI + 0x8],0xc8
// 1000:4480      77 02                    JA 0x1000:4484
// 1000:4482      f9                       STC
// 1000:4483      c3                       RET
// 1000:4484  LAB_1000_4484:
// 1000:4484      fe 4c 0a                 DEC byte ptr [SI + 0xa]
// 1000:4487      83 6c 08 64              SUB word ptr [SI + 0x8],0x64
// 1000:448b      57                       PUSH DI
// 1000:448c      51                       PUSH CX
// 1000:448d      32 c0                    XOR AL,AL
// 1000:448f      b9 3b 00                 MOV CX,0x3b
// 1000:4492      f3 aa                    STOSB.REP ES:DI
// 1000:4494      59                       POP CX
// 1000:4495      5f                       POP DI
// 1000:4496      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:4499      88 45 17                 MOV byte ptr [DI + 0x17],AL
// 1000:449c      88 45 2b                 MOV byte ptr [DI + 0x2b],AL
// 1000:449f      8a 44 0c                 MOV AL,byte ptr [SI + 0xc]
// 1000:44a2      88 45 18                 MOV byte ptr [DI + 0x18],AL
// 1000:44a5      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:44a8      88 45 05                 MOV byte ptr [DI + 0x5],AL
// 1000:44ab      88 45 31                 MOV byte ptr [DI + 0x31],AL
// 1000:44ae      c6 05 80                 MOV byte ptr [DI],0x80
// 1000:44b1      c6 45 2c 00              MOV byte ptr [DI + 0x2c],0x0
// 1000:44b5      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:44b8      89 45 01                 MOV word ptr [DI + 0x1],AX
// 1000:44bb      89 45 2d                 MOV word ptr [DI + 0x2d],AX
// 1000:44be      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:44c1      89 45 03                 MOV word ptr [DI + 0x3],AX
// 1000:44c4      89 45 2f                 MOV word ptr [DI + 0x2f],AX
// 1000:44c7      c6 45 06 00              MOV byte ptr [DI + 0x6],0x0
// 1000:44cb      c6 45 2a 00              MOV byte ptr [DI + 0x2a],0x0
// 1000:44cf      e8 e1 de                 CALL 0x1000:23b3
// 1000:44d2      c6 45 07 05              MOV byte ptr [DI + 0x7],0x5
// 1000:44d6      c7 45 08 4c 1d           MOV word ptr [DI + 0x8],0x1d4c
// 1000:44db      c6 45 0f 63              MOV byte ptr [DI + 0xf],0x63
// 1000:44df      3c 04                    CMP AL,0x4
// 1000:44e1      74 25                    JZ 0x1000:4508
// 1000:44e3      f6 06 12 00 01           TEST byte ptr [0x12],0x1
// 1000:44e8      75 1e                    JNZ 0x1000:4508
// 1000:44ea      c6 45 07 02              MOV byte ptr [DI + 0x7],0x2
// 1000:44ee      c7 45 08 b8 0b           MOV word ptr [DI + 0x8],0xbb8
// 1000:44f3      c6 45 0f 32              MOV byte ptr [DI + 0xf],0x32
// 1000:44f7      3c 03                    CMP AL,0x3
// 1000:44f9      74 0d                    JZ 0x1000:4508
// 1000:44fb      c6 45 07 00              MOV byte ptr [DI + 0x7],0x0
// 1000:44ff      c7 45 08 e8 03           MOV word ptr [DI + 0x8],0x3e8
// 1000:4504      c6 45 0f 14              MOV byte ptr [DI + 0xf],0x14
// 1000:4508  LAB_1000_4508:
// 1000:4508      8a c1                    MOV AL,CL
// 1000:450a      02 c0                    ADD AL,AL
// 1000:450c      02 c0                    ADD AL,AL
// 1000:450e      02 c0                    ADD AL,AL
// 1000:4510      02 c0                    ADD AL,AL
// 1000:4512      02 c1                    ADD AL,CL
// 1000:4514      02 c0                    ADD AL,AL
// 1000:4516      02 c0                    ADD AL,AL
// 1000:4518      88 45 0a                 MOV byte ptr [DI + 0xa],AL
// 1000:451b      c6 45 0b 11              MOV byte ptr [DI + 0xb],0x11
// 1000:451f      c6 45 29 01              MOV byte ptr [DI + 0x29],0x1
// 1000:4523      f8                       CLC
// 1000:4524      c3                       RET

spawn_ship :: proc(ds: ^DS_Segment, ship: ^Ship_Record, index: u8) -> bool {
	ship.formation = 0
	ship.byte_34 = 0
	ship.seek = 0

	base := &ds.bases[ds.current_side & 3]
	if base[0x0A] == 0 {
		return true
	}
	energy := u16(base[8]) | u16(base[9]) << 8
	if energy <= 0xC8 {
		return true
	}
	base[0x0A] -= 1
	energy = sub16(energy, 0x64)
	base[8] = u8(energy)
	base[9] = u8(energy >> 8)

	ship^ = {}
	ship.own_side = base[0x0B]
	ship.fire_control = base[0x0B]
	ship.team = base[0x0C]
	ship.plane = base[5]
	ship.homing_level = base[5]
	ship.flags = 0x80
	ship.pad_2c[0] = 0
	bx := u16(base[1]) | u16(base[2]) << 8
	by := u16(base[3]) | u16(base[4]) << 8
	ship.x = bx
	ship.homing_x = bx
	ship.y = by
	ship.homing_y = by
	ship.mines = 0
	ship.byte_2a = 0

	handicap := read_handicap(ds)
	ship.torpedoes = 5
	ship.energy = 0x1D4C
	ship.invisibility = 0x63
	if handicap != 4 && ds.mode_bits & 1 == 0 {
		ship.torpedoes = 2
		ship.energy = 0x0BB8
		ship.invisibility = 0x32
		if handicap != 3 {
			ship.torpedoes = 0
			ship.energy = 0x03E8
			ship.invisibility = 0x14
		}
	}

	// AL = CL; four adds double it, one adds CL, two more double it.
	heading := index
	heading, _ = intrinsics.overflow_add(heading, heading)
	heading, _ = intrinsics.overflow_add(heading, heading)
	heading, _ = intrinsics.overflow_add(heading, heading)
	heading, _ = intrinsics.overflow_add(heading, heading)
	heading, _ = intrinsics.overflow_add(heading, index)
	heading, _ = intrinsics.overflow_add(heading, heading)
	heading, _ = intrinsics.overflow_add(heading, heading)
	ship.heading = heading
	ship.impulse = 0x11
	ship.byte_29 = 1
	return false
}

// 1000:1ee6 update_all_ships.
// The notes already use this name. It calls walk_planets, age_debris,
// and tick_mine_lifetimes, then update_side_ships for sides 0 through 3.
// current_side is stored before each side. DI is that side's four ships:
// 0x8C64, 0x8D50, 0x8E3C, and 0x8F28.

// @proc 1000:1ee6
// status: tested
// Odin: update_all_ships
// 1000:1ee6  FUN_1000_1ee6:
// 1000:1ee6      e8 b9 03                 CALL 0x1000:22a2
// 1000:1ee9      e8 43 01                 CALL 0x1000:202f
// 1000:1eec      e8 54 04                 CALL 0x1000:2343
// 1000:1eef      bf 64 8c                 MOV DI,0x8c64
// 1000:1ef2      c6 06 74 a2 00           MOV byte ptr [0xa274],0x0
// 1000:1ef7      e8 22 00                 CALL 0x1000:1f1c
// 1000:1efa      bf 50 8d                 MOV DI,0x8d50
// 1000:1efd      c6 06 74 a2 01           MOV byte ptr [0xa274],0x1
// 1000:1f02      e8 17 00                 CALL 0x1000:1f1c
// 1000:1f05      bf 3c 8e                 MOV DI,0x8e3c
// 1000:1f08      c6 06 74 a2 02           MOV byte ptr [0xa274],0x2
// 1000:1f0d      e8 0c 00                 CALL 0x1000:1f1c
// 1000:1f10      bf 28 8f                 MOV DI,0x8f28
// 1000:1f13      c6 06 74 a2 03           MOV byte ptr [0xa274],0x3
// 1000:1f18      e8 01 00                 CALL 0x1000:1f1c
// 1000:1f1b      c3                       RET

update_all_ships :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	walk_planets(m)
	age_debris(ds)
	tick_mine_lifetimes(ds)
	for side in 0 ..< 4 {
		ds.current_side = u8(side)
		update_side_ships(ds, &ds.ships[side])
	}
}

// 1000:1f1c update_side_ships.
// The notes already use this name. DI is the four ship records of one side.
// 1000:1ee6 stores current_side as 0..3 and points DI at that side.
//
// byte_a295 counts records that are still alive at the end of the walk.
// Bit 7 runs charge_impulse_and_heal, slew_impulse, drain_invisibility,
// apply_damage_thresholds, and apply_energy_charge. If bit 7 is clear
// after that, the walk falls through into the dead path, so a death flag
// of 8 or 12 is decremented on this same call. A zero flag byte calls
// spawn_ship with the slot index. Carry set leaves the count down. Any
// other flag byte counts down, and reaching zero calls spawn_debris.
//
// A nonzero side_end returns after the walk. side_89d8 equal to 1 stores
// end code 3 and leaves side_89dc alone. Otherwise a base energy of 0
// clears ships remaining and decrements +0D when that byte is nonzero.
// side_89dc receives the wrapping sum of the alive count and ships
// remaining. A zero sum stores end code 1. A nonzero end code then clears
// ships remaining, base energy, and +0D, clears flag bytes whose bit 7
// is set on the side's own four records, stores 0 in id byte 5, and
// zeroes the score. side_end, side_89d8, side_89dc, and side_score use
// current_side directly. Bases, the wiped ships, and ids are masked
// with 3, matching 1000:1ece.

// @proc 1000:1f1c
// status: tested
// Odin: update_side_ships
// 1000:1f1c  FUN_1000_1f1c:
// 1000:1f1c      b1 00                    MOV CL,0x0
// 1000:1f1e      c6 06 95 a2 00           MOV byte ptr [0xa295],0x0
// 1000:1f23  LAB_1000_1f23:
// 1000:1f23      fe 06 95 a2              INC byte ptr [0xa295]
// 1000:1f27      51                       PUSH CX
// 1000:1f28      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:1f2b      74 14                    JZ 0x1000:1f41
// 1000:1f2d      e8 25 01                 CALL 0x1000:2055
// 1000:1f30      e8 58 02                 CALL 0x1000:218b
// 1000:1f33      e8 36 03                 CALL 0x1000:226c
// 1000:1f36      e8 aa 01                 CALL 0x1000:20e3
// 1000:1f39      e8 ce 01                 CALL 0x1000:210a
// 1000:1f3c      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:1f3f      75 1d                    JNZ 0x1000:1f5e
// 1000:1f41  LAB_1000_1f41:
// 1000:1f41      fe 0e 95 a2              DEC byte ptr [0xa295]
// 1000:1f45      f6 05 ff                 TEST byte ptr [DI],0xff
// 1000:1f48      75 0d                    JNZ 0x1000:1f57
// 1000:1f4a      59                       POP CX
// 1000:1f4b      51                       PUSH CX
// 1000:1f4c      e8 0a 25                 CALL 0x1000:4459
// 1000:1f4f      72 0d                    JC 0x1000:1f5e
// 1000:1f51      fe 06 95 a2              INC byte ptr [0xa295]
// 1000:1f55      eb 07                    JMP 0x1000:1f5e
// 1000:1f57  LAB_1000_1f57:
// 1000:1f57      fe 0d                    DEC byte ptr [DI]
// 1000:1f59      75 03                    JNZ 0x1000:1f5e
// 1000:1f5b      e8 a4 00                 CALL 0x1000:2002
// 1000:1f5e  LAB_1000_1f5e:
// 1000:1f5e      83 c7 3b                 ADD DI,0x3b
// 1000:1f61      59                       POP CX
// 1000:1f62      fe c1                    INC CL
// 1000:1f64      80 f9 04                 CMP CL,0x4
// 1000:1f67      72 ba                    JC 0x1000:1f23
// 1000:1f69      e8 62 ff                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:1f74  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
// 1000:1f74  LAB_1000_1f74:
// 1000:1f74      8b f3                    MOV SI,BX
// 1000:1f76      8a 1e 74 a2              MOV BL,byte ptr [0xa274]
// 1000:1f7a      b7 00                    MOV BH,0x0
// 1000:1f7c      80 bf e0 89 00           CMP byte ptr [BX + 0x89e0],0x0
// 1000:1f81      75 7e                    JNZ 0x1000:2001
// 1000:1f83      80 bf d8 89 01           CMP byte ptr [BX + 0x89d8],0x1
// 1000:1f88      75 05                    JNZ 0x1000:1f8f
// 1000:1f8a      b0 03                    MOV AL,0x3
// 1000:1f8c      eb 26                    JMP 0x1000:1fb4
// 1000:1f8f  LAB_1000_1f8f:
// 1000:1f8f      83 7c 08 00              CMP word ptr [SI + 0x8],0x0
// 1000:1f93      75 0d                    JNZ 0x1000:1fa2
// 1000:1f95      c6 44 0a 00              MOV byte ptr [SI + 0xa],0x0
// 1000:1f99      80 7c 0d 00              CMP byte ptr [SI + 0xd],0x0
// 1000:1f9d      74 03                    JZ 0x1000:1fa2
// 1000:1f9f      fe 4c 0d                 DEC byte ptr [SI + 0xd]
// 1000:1fa2  LAB_1000_1fa2:
// 1000:1fa2      a0 95 a2                 MOV AL,[0xa295]
// 1000:1fa5      02 44 0a                 ADD AL,byte ptr [SI + 0xa]
// 1000:1fa8      88 87 dc 89              MOV byte ptr [BX + 0x89dc],AL
// 1000:1fac      3c 00                    CMP AL,0x0
// 1000:1fae      b0 01                    MOV AL,0x1
// 1000:1fb0      74 02                    JZ 0x1000:1fb4
// 1000:1fb2      b0 00                    MOV AL,0x0
// 1000:1fb4  LAB_1000_1fb4:
// 1000:1fb4      88 87 e0 89              MOV byte ptr [BX + 0x89e0],AL
// 1000:1fb8      3c 00                    CMP AL,0x0
// 1000:1fba      74 45                    JZ 0x1000:2001
// 1000:1fbc      c6 44 0a 00              MOV byte ptr [SI + 0xa],0x0
// 1000:1fc0      c7 44 08 00 00           MOV word ptr [SI + 0x8],0x0
// 1000:1fc5      c6 44 0d 00              MOV byte ptr [SI + 0xd],0x0
// 1000:1fc9      e8 02 ff                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:1fd4  [ptr] 1000:8c64 1000:8d50 1000:8e3c 1000:8f28
// 1000:1fd4  LAB_1000_1fd4:
// 1000:1fd4      b9 04 00                 MOV CX,0x4
// 1000:1fd7  LAB_1000_1fd7:
// 1000:1fd7      f6 07 80                 TEST byte ptr [BX],0x80
// 1000:1fda      74 03                    JZ 0x1000:1fdf
// 1000:1fdc      c6 07 00                 MOV byte ptr [BX],0x0
// 1000:1fdf  LAB_1000_1fdf:
// 1000:1fdf      83 c3 3b                 ADD BX,0x3b
// 1000:1fe2      e2 f3                    LOOP 0x1000:1fd7
// 1000:1fe4      e8 e7 fe                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:1fef  [ptr] 1000:a226 1000:a231 1000:a23c 1000:a247
// 1000:1fef  LAB_1000_1fef:
// 1000:1fef      c6 47 05 00              MOV byte ptr [BX + 0x5],0x0
// 1000:1ff3      8a 1e 74 a2              MOV BL,byte ptr [0xa274]
// 1000:1ff7      32 ff                    XOR BH,BH
// 1000:1ff9      d1 e3                    SHL BX,0x1
// 1000:1ffb      c7 87 e4 89 00 00        MOV word ptr [BX + 0x89e4],0x0
// 1000:2001  LAB_1000_2001:
// 1000:2001      c3                       RET

update_side_ships :: proc(ds: ^DS_Segment, ships: ^[4]Ship_Record) {
	ds.byte_a295 = 0
	for index in 0 ..< 4 {
		ds.byte_a295 += 1
		ship := &ships[index]
		if ship.flags & 0x80 != 0 {
			charge_impulse_and_heal(ds, ship)
			slew_impulse(ship)
			drain_invisibility(ds, ship)
			apply_damage_thresholds(ship)
			apply_energy_charge(ds, ship)
			if ship.flags & 0x80 != 0 {
				continue
			}
		}
		ds.byte_a295 -= 1
		if ship.flags == 0 {
			if !spawn_ship(ds, ship, u8(index)) {
				ds.byte_a295 += 1
			}
		} else {
			ship.flags -= 1
			if ship.flags == 0 {
				spawn_debris(ds, ship)
			}
		}
	}

	side := ds.current_side
	if ds.side_end[side] != 0 {
		return
	}

	base := &ds.bases[side & 3]
	end_code: u8 = 0
	if ds.side_89d8[side] == 1 {
		end_code = 3
	} else {
		energy := u16(base[8]) | u16(base[9]) << 8
		if energy == 0 {
			base[0x0A] = 0
			if base[0x0D] != 0 {
				base[0x0D] -= 1
			}
		}
		sum, _ := intrinsics.overflow_add(ds.byte_a295, base[0x0A])
		ds.side_89dc[side] = sum
		if sum == 0 {
			end_code = 1
		}
	}
	ds.side_end[side] = end_code
	if end_code == 0 {
		return
	}

	base[0x0A] = 0
	base[8] = 0
	base[9] = 0
	base[0x0D] = 0
	side_ships := &ds.ships[side & 3]
	for &slot in side_ships {
		if slot.flags & 0x80 != 0 {
			slot.flags = 0
		}
	}
	ds.ids[side & 3][5] = 0
	ds.side_score[side] = 0
}

// 1000:3228 planet_array_for_level.
// The notes already use this name. AL selects one of the four 11-byte
// planet arrays. 0, 1, and 2 are 92CC, 963C, and 99AC. Any other byte,
// including 3 and above, is 9D1C. The level is not masked with 3.
// CX is objects_per_level at DS:0000, zero-extended, and it is not
// clamped to the 0x50 records in the array. 1000:3225 loads AL from
// the record at SI+5 and falls into this entry. That wrapper is
// planet_array_for_record.

// @proc 1000:3228
// status: tested
// Odin: planet_array_for_level
// 1000:3228  FUN_1000_3228:
// 1000:3228      bf cc 92                 MOV DI,0x92cc
// 1000:322b      22 c0                    AND AL,AL
// 1000:322d      74 11                    JZ 0x1000:3240
// 1000:322f      bf 3c 96                 MOV DI,0x963c
// 1000:3232      fe c8                    DEC AL
// 1000:3234      74 0a                    JZ 0x1000:3240
// 1000:3236      bf ac 99                 MOV DI,0x99ac
// 1000:3239      fe c8                    DEC AL
// 1000:323b      74 03                    JZ 0x1000:3240
// 1000:323d      bf 1c 9d                 MOV DI,0x9d1c
// 1000:3240  LAB_1000_3240:
// 1000:3240      8a 0e 00 00              MOV CL,byte ptr [0x0]
// 1000:3244      32 ed                    XOR CH,CH
// 1000:3246      c3                       RET

planet_array_for_level :: proc(ds: ^DS_Segment, level: u8) -> (array: ^[0x50][11]u8, count: u16) {
	index := 3
	if level == 0 {
		index = 0
	} else if level == 1 {
		index = 1
	} else if level == 2 {
		index = 2
	}
	return &ds.planets[index], u16(ds.objects_per_level)
}

// 1000:1970 to_upper.
// The notes already use this name. A byte from 'a' through 'z' loses
// bit 5. Anything outside that range is unchanged.

// @proc 1000:1970
// status: tested
// Odin: to_upper
// 1000:1970  FUN_1000_1970:
// 1000:1970      3c 61                    CMP AL,0x61
// 1000:1972      72 06                    JC 0x1000:197a
// 1000:1974      3c 7a                    CMP AL,0x7a
// 1000:1976      77 02                    JA 0x1000:197a
// 1000:1978      24 5f                    AND AL,0x5f
// 1000:197a  LAB_1000_197a:
// 1000:197a      c3                       RET

to_upper :: proc(al: u8) -> u8 {
	if al >= 'a' && al <= 'z' {
		return al & 0x5F
	}
	return al
}

// 1000:0b07 key_is_down.
// The notes already use this name. ZF is set when AL is '+' or 0xD0.
// The bool is that flag: true means the key is down.

// @proc 1000:0b07
// status: tested
// Odin: key_is_down
// 1000:0b07  FUN_1000_0b07:
// 1000:0b07      3c 2b                    CMP AL,0x2b
// 1000:0b09      74 02                    JZ 0x1000:0b0d
// 1000:0b0b      3c d0                    CMP AL,0xd0
// 1000:0b0d  LAB_1000_0b0d:
// 1000:0b0d      c3                       RET

key_is_down :: proc(al: u8) -> bool {
	return al == '+' || al == 0xD0
}

// 1000:0b0e key_is_up.
// The notes already use this name. ZF is set when AL is '-' or 0xC8.

// @proc 1000:0b0e
// status: tested
// Odin: key_is_up
// 1000:0b0e  FUN_1000_0b0e:
// 1000:0b0e      3c 2d                    CMP AL,0x2d
// 1000:0b10      74 02                    JZ 0x1000:0b14
// 1000:0b12      3c c8                    CMP AL,0xc8
// 1000:0b14  LAB_1000_0b14:
// 1000:0b14      c3                       RET

key_is_up :: proc(al: u8) -> bool {
	return al == '-' || al == 0xC8
}

// 1000:0b15 toggle_player_count.
// The notes already use this name. A player count of 1 becomes 2.
// Every other value, including 0, becomes 1.

// @proc 1000:0b15
// status: tested
// Odin: toggle_player_count
// 1000:0b15  FUN_1000_0b15:
// 1000:0b15      80 3e 0a 00 01           CMP byte ptr [0xa],0x1
// 1000:0b1a      74 06                    JZ 0x1000:0b22
// 1000:0b1c      c6 06 0a 00 01           MOV byte ptr [0xa],0x1
// 1000:0b21      c3                       RET
// 1000:0b22  LAB_1000_0b22:
// 1000:0b22      c6 06 0a 00 02           MOV byte ptr [0xa],0x2
// 1000:0b27      c3                       RET

toggle_player_count :: proc(ds: ^DS_Segment) {
	if ds.player_count == 1 {
		ds.player_count = 2
		return
	}
	ds.player_count = 1
}

// 1000:0b28 cycle_computer_count.
// The notes already use this name. Bits 2–3 of mode_bits cycle
// 00, then 04, then 0C, then back to 00. Every other bit stays.

// @proc 1000:0b28
// status: tested
// Odin: cycle_computer_count
// 1000:0b28  FUN_1000_0b28:
// 1000:0b28      a0 12 00                 MOV AL,[0x12]
// 1000:0b2b      24 0c                    AND AL,0xc
// 1000:0b2d      75 06                    JNZ 0x1000:0b35
// 1000:0b2f      80 0e 12 00 04           OR byte ptr [0x12],0x4
// 1000:0b34      c3                       RET
// 1000:0b35  LAB_1000_0b35:
// 1000:0b35      3c 04                    CMP AL,0x4
// 1000:0b37      75 06                    JNZ 0x1000:0b3f
// 1000:0b39      80 0e 12 00 08           OR byte ptr [0x12],0x8
// 1000:0b3e      c3                       RET
// 1000:0b3f  LAB_1000_0b3f:
// 1000:0b3f      80 26 12 00 f3           AND byte ptr [0x12],0xf3
// 1000:0b44      c3                       RET

cycle_computer_count :: proc(ds: ^DS_Segment) {
	masked := ds.mode_bits & 0x0C
	if masked == 0 {
		ds.mode_bits |= 0x04
		return
	}
	if masked == 0x04 {
		ds.mode_bits |= 0x08
		return
	}
	ds.mode_bits &= 0xF3
}

// 1000:2b52 abs_word.
// The name is inferred. Bit 15 selects NEG. NEG of 0x8000 stays 0x8000.

// @proc 1000:2b52
// status: tested
// Odin: abs_word
// 1000:2b52  FUN_1000_2b52:
// 1000:2b52      f7 c3 00 80              TEST BX,0x8000
// 1000:2b56      74 02                    JZ 0x1000:2b5a
// 1000:2b58      f7 db                    NEG BX
// 1000:2b5a  LAB_1000_2b5a:
// 1000:2b5a      c3                       RET

abs_word :: proc(bx: u16) -> u16 {
	if bx & 0x8000 != 0 {
		return neg16(bx)
	}
	return bx
}

// 1000:2b36 short_delta.
// The name is inferred. Both callers subtract a word into BX and then
// call here, so the sign flag is bit 15 of BX. A positive value below
// 0x2000 is unchanged. A positive value at or above 0x2000 loses 0x4000
// and is returned still negative. A negative value is negated, and if
// that absolute value is below 0x2000 it is negated back. Otherwise
// 0x4000 is subtracted before the second negate. NEG of 0x8000 stays
// 0x8000, so that input returns 0xC000.

// @proc 1000:2b36
// status: tested
// Odin: short_delta
// 1000:2b36  FUN_1000_2b36:
// 1000:2b36      78 0b                    JS 0x1000:2b43
// 1000:2b38      81 fb 00 20              CMP BX,0x2000
// 1000:2b3c      72 13                    JC 0x1000:2b51
// 1000:2b3e      81 eb 00 40              SUB BX,0x4000
// 1000:2b42      c3                       RET
// 1000:2b43  LAB_1000_2b43:
// 1000:2b43      f7 db                    NEG BX
// 1000:2b45      81 fb 00 20              CMP BX,0x2000
// 1000:2b49      72 04                    JC 0x1000:2b4f
// 1000:2b4b      81 eb 00 40              SUB BX,0x4000
// 1000:2b4f  LAB_1000_2b4f:
// 1000:2b4f      f7 db                    NEG BX
// 1000:2b51  LAB_1000_2b51:
// 1000:2b51      c3                       RET

short_delta :: proc(bx: u16) -> u16 {
	if bx & 0x8000 == 0 {
		if bx < 0x2000 {
			return bx
		}
		return sub16(bx, 0x4000)
	}
	abs := neg16(bx)
	if abs >= 0x2000 {
		abs = sub16(abs, 0x4000)
	}
	return neg16(abs)
}

// 1000:37a1 cap_weapons_cooldown.
// The name is inferred. A weapons cooldown above 0x0C is stored as 0x0C.
// 0x0C itself stays.

// @proc 1000:37a1
// status: tested
// Odin: cap_weapons_cooldown
// 1000:37a1  FUN_1000_37a1:
// 1000:37a1      80 7d 15 0c              CMP byte ptr [DI + 0x15],0xc
// 1000:37a5      76 04                    JBE 0x1000:37ab
// 1000:37a7      c6 45 15 0c              MOV byte ptr [DI + 0x15],0xc
// 1000:37ab  LAB_1000_37ab:
// 1000:37ab      c3                       RET

cap_weapons_cooldown :: proc(ship: ^Ship_Record) {
	if ship.weapons_cooldown > 0x0C {
		ship.weapons_cooldown = 0x0C
	}
}

// 1000:1cc3 set_invisible_bit.
// The name is inferred. An invisibility charge of at least 1 ORs flag
// bit 0x10. A charge of 0 leaves the flags alone, including that bit.
// 1000:1ccd is a command loop in the same listing. This entry returns
// before it, and that loop stays unread.

// @proc 1000:1cc3
// status: tested
// Odin: set_invisible_bit
// 1000:1cc3  FUN_1000_1cc3:
// 1000:1cc3      80 7c 0f 01              CMP byte ptr [SI + 0xf],0x1
// 1000:1cc7      72 03                    JC 0x1000:1ccc
// 1000:1cc9      80 0c 10                 OR byte ptr [SI],0x10
// 1000:1ccc  LAB_1000_1ccc:
// 1000:1ccc      c3                       RET
// 1000:1ccd  LAB_1000_1ccd:
// 1000:1ccd      e8 c2 01                 CALL 0x1000:1e92
// 1000:1cd0      e8 08 00                 CALL 0x1000:1cdb
// 1000:1cd3      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1cd6      23 f6                    AND SI,SI
// 1000:1cd8      75 f3                    JNZ 0x1000:1ccd
// 1000:1cda      c3                       RET

set_invisible_bit :: proc(ship: ^Ship_Record) {
	if ship.invisibility >= 1 {
		ship.flags |= 0x10
	}
}

// 1000:31d1 decay_impulse.
// The name is inferred. The whole impulse byte decrements when seek's
// low 5 bits are 0, byte 0x16 has bit 2 set, byte 0x2A is above 2, and
// the actual impulse nibble is above 6. That nibble check means the
// decrement does not borrow into the desired nibble.

// @proc 1000:31d1
// status: tested
// Odin: decay_impulse
// 1000:31d1  FUN_1000_31d1:
// 1000:31d1      f6 45 11 1f              TEST byte ptr [DI + 0x11],0x1f
// 1000:31d5      75 18                    JNZ 0x1000:31ef
// 1000:31d7      f6 45 16 04              TEST byte ptr [DI + 0x16],0x4
// 1000:31db      74 12                    JZ 0x1000:31ef
// 1000:31dd      80 7d 2a 02              CMP byte ptr [DI + 0x2a],0x2
// 1000:31e1      76 0c                    JBE 0x1000:31ef
// 1000:31e3      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:31e6      24 0f                    AND AL,0xf
// 1000:31e8      3c 06                    CMP AL,0x6
// 1000:31ea      76 03                    JBE 0x1000:31ef
// 1000:31ec      fe 4d 0b                 DEC byte ptr [DI + 0xb]
// 1000:31ef  LAB_1000_31ef:
// 1000:31ef      c3                       RET

decay_impulse :: proc(ship: ^Ship_Record) {
	if ship.seek & 0x1F != 0 {
		return
	}
	if ship.byte_16 & 0x04 == 0 {
		return
	}
	if ship.byte_2a <= 2 {
		return
	}
	if ship.impulse & 0x0F <= 6 {
		return
	}
	next, _ := intrinsics.overflow_sub(ship.impulse, 1)
	ship.impulse = next
}

// 1000:1a97 store_if_local_ship.
// AX is written at DS:BX when (current_side XOR local_side) & 3 is 0.
// A word stored at FFFF wraps the high byte onto 0000.
// The entry returns at 1aa6. The bytes from 1aa7 through 1b77 are the
// rest of this listing and stay unread.

// @proc 1000:1a97
// status: tested
// Odin: store_if_local_ship
// 1000:1a97  FUN_1000_1a97:
// 1000:1a97      50                       PUSH AX
// 1000:1a98      a0 74 a2                 MOV AL,[0xa274]
// 1000:1a9b      32 06 6f a2              XOR AL,byte ptr [0xa26f]
// 1000:1a9f      24 03                    AND AL,0x3
// 1000:1aa1      58                       POP AX
// 1000:1aa2      75 02                    JNZ 0x1000:1aa6
// 1000:1aa4      89 07                    MOV word ptr [BX],AX
// 1000:1aa6  LAB_1000_1aa6:
// 1000:1aa6      c3                       RET
// 1000:1aa7      b0 01                    MOV AL,0x1
// 1000:1aa9      8a 0e 74 a2              MOV CL,byte ptr [0xa274]
// 1000:1aad      d2 e0                    SHL AL,CL
// 1000:1aaf      84 06 6c a2              TEST byte ptr [0xa26c],AL
// 1000:1ab3      74 0c                    JZ 0x1000:1ac1
// 1000:1ab5      f6 06 6c a2 80           TEST byte ptr [0xa26c],0x80
// 1000:1aba      74 1c                    JZ 0x1000:1ad8
// 1000:1abc      30 06 6c a2              XOR byte ptr [0xa26c],AL
// 1000:1ac0      c3                       RET
// 1000:1ac1  LAB_1000_1ac1:
// 1000:1ac1      f6 06 6c a2 80           TEST byte ptr [0xa26c],0x80
// 1000:1ac6      75 10                    JNZ 0x1000:1ad8
// 1000:1ac8      30 06 6c a2              XOR byte ptr [0xa26c],AL
// 1000:1acc      80 3e 6d a2 00           CMP byte ptr [0xa26d],0x0
// 1000:1ad1      75 05                    JNZ 0x1000:1ad8
// 1000:1ad3      c6 06 6d a2 07           MOV byte ptr [0xa26d],0x7
// 1000:1ad8  LAB_1000_1ad8:
// 1000:1ad8      c3                       RET
// 1000:1ad9      b0 00                    MOV AL,0x0
// 1000:1adb      eb 0a                    JMP 0x1000:1ae7
// 1000:1add  LAB_1000_1add:
// 1000:1add      b0 01                    MOV AL,0x1
// 1000:1adf      eb 06                    JMP 0x1000:1ae7
// 1000:1ae1      b0 02                    MOV AL,0x2
// 1000:1ae3      eb 02                    JMP 0x1000:1ae7
// 1000:1ae5      b0 03                    MOV AL,0x3
// 1000:1ae7  LAB_1000_1ae7:
// 1000:1ae7      50                       PUSH AX
// 1000:1ae8      e8 21 0f                 CALL 0x1000:2a0c
// 1000:1aeb      74 0e                    JZ 0x1000:1afb
// 1000:1aed      89 36 50 a3              MOV word ptr [0xa350],SI
// 1000:1af1      e8 cd 03                 CALL 0x1000:1ec1
// 1000:1af4      80 27 e8                 AND byte ptr [BX],0xe8
// 1000:1af7      58                       POP AX
// 1000:1af8      08 07                    OR byte ptr [BX],AL
// 1000:1afa      c3                       RET
// 1000:1afb  LAB_1000_1afb:
// 1000:1afb      58                       POP AX
// 1000:1afc      c3                       RET
// 1000:1afd      b0 00                    MOV AL,0x0
// 1000:1aff      eb 46                    JMP 0x1000:1b47
// 1000:1b01      b0 01                    MOV AL,0x1
// 1000:1b03      eb 42                    JMP 0x1000:1b47
// 1000:1b05      b0 02                    MOV AL,0x2
// 1000:1b07      eb 3e                    JMP 0x1000:1b47
// 1000:1b09      b0 03                    MOV AL,0x3
// 1000:1b0b      eb 3a                    JMP 0x1000:1b47
// 1000:1b0d      b0 04                    MOV AL,0x4
// 1000:1b0f      eb 36                    JMP 0x1000:1b47
// 1000:1b11      b0 05                    MOV AL,0x5
// 1000:1b13      eb 32                    JMP 0x1000:1b47
// 1000:1b15      b0 06                    MOV AL,0x6
// 1000:1b17      eb 2e                    JMP 0x1000:1b47
// 1000:1b19      b0 07                    MOV AL,0x7
// 1000:1b1b      eb 2a                    JMP 0x1000:1b47
// 1000:1b1d      b0 08                    MOV AL,0x8
// 1000:1b1f      eb 26                    JMP 0x1000:1b47
// 1000:1b21      b0 09                    MOV AL,0x9
// 1000:1b23      eb 22                    JMP 0x1000:1b47
// 1000:1b25      b0 0a                    MOV AL,0xa
// 1000:1b27      eb 1e                    JMP 0x1000:1b47
// 1000:1b29      b0 0b                    MOV AL,0xb
// 1000:1b2b      eb 1a                    JMP 0x1000:1b47
// 1000:1b2d      b0 0c                    MOV AL,0xc
// 1000:1b2f      eb 16                    JMP 0x1000:1b47
// 1000:1b31      b0 0d                    MOV AL,0xd
// 1000:1b33      eb 12                    JMP 0x1000:1b47
// 1000:1b35      b0 0e                    MOV AL,0xe
// 1000:1b37      eb 0e                    JMP 0x1000:1b47
// 1000:1b39      b0 10                    MOV AL,0x10
// 1000:1b3b      eb 0a                    JMP 0x1000:1b47
// 1000:1b3d      b0 11                    MOV AL,0x11
// 1000:1b3f      eb 06                    JMP 0x1000:1b47
// 1000:1b41      b0 12                    MOV AL,0x12
// 1000:1b43      eb 02                    JMP 0x1000:1b47
// 1000:1b45      b0 13                    MOV AL,0x13
// 1000:1b47  LAB_1000_1b47:
// 1000:1b47      e8 48 03                 CALL 0x1000:1e92
// 1000:1b4a      88 44 11                 MOV byte ptr [SI + 0x11],AL
// 1000:1b4d      a8 10                    TEST AL,0x10
// 1000:1b4f      74 18                    JZ 0x1000:1b69
// 1000:1b51      b9 05 00                 MOV CX,0x5
// 1000:1b54  LAB_1000_1b54:
// 1000:1b54      56                       PUSH SI
// 1000:1b55      e8 b4 0e                 CALL 0x1000:2a0c
// 1000:1b58      8a 44 11                 MOV AL,byte ptr [SI + 0x11]
// 1000:1b5b      5e                       POP SI
// 1000:1b5c      a8 10                    TEST AL,0x10
// 1000:1b5e      74 09                    JZ 0x1000:1b69
// 1000:1b60      e2 f2                    LOOP 0x1000:1b54
// 1000:1b62      c6 44 11 00              MOV byte ptr [SI + 0x11],0x0
// 1000:1b66      e9 ff fe                 JMP 0x1000:1a68
// 1000:1b69  LAB_1000_1b69:
// 1000:1b69      80 7c 0b 50              CMP byte ptr [SI + 0xb],0x50
// 1000:1b6d      77 08                    JA 0x1000:1b77
// 1000:1b6f      80 64 0b 0f              AND byte ptr [SI + 0xb],0xf
// 1000:1b73      80 4c 0b 50              OR byte ptr [SI + 0xb],0x50
// 1000:1b77  LAB_1000_1b77:
// 1000:1b77      c3                       RET

store_if_local_ship :: proc(ds: ^DS_Segment, bx, ax: u16) {
	if (ds.current_side ~ ds.local_side) & 3 != 0 {
		return
	}
	raw := transmute(^[DS_SIZE]u8)ds
	write_u16(raw, bx, ax)
}

// 1000:1c41 fire_torpedo.
// The name is inferred. The notes name the Space key 1000:1c33. That
// label calls command_gate, calls this body, and walks the formation.
// This entry is one ship.
//
// A nonzero weapons cooldown or a shot already in flight beeps and
// stores nothing else. Otherwise the heading low nibble and the impulse
// low nibble, plus 9, become the shot heading word. AH below 0x13 skips
// the warp add. AH of 0x13 with warp nonzero adds 7. Flag bit 2 replaces
// AH with 0x18 and ignores impulse and warp. The heading word is stored
// before the torpedo check. Zero torpedoes then beep. A carried torpedo
// decrements, stores shot 0x26 and cooldown 6, and copies X, Y, and
// plane. A successful fire does not beep. The bytes from 1c9f stay unread.

// @proc 1000:1c41
// status: tested
// Odin: fire_torpedo
// 1000:1c41  FUN_1000_1c41:
// 1000:1c41      f6 44 15 ff              TEST byte ptr [SI + 0x15],0xff
// 1000:1c45      75 4e                    JNZ 0x1000:1c95
// 1000:1c47      8a 44 19                 MOV AL,byte ptr [SI + 0x19]
// 1000:1c4a      22 c0                    AND AL,AL
// 1000:1c4c      75 47                    JNZ 0x1000:1c95
// 1000:1c4e      8b 44 0a                 MOV AX,word ptr [SI + 0xa]
// 1000:1c51      25 0f 0f                 AND AX,0xf0f
// 1000:1c54      f6 04 04                 TEST byte ptr [SI],0x4
// 1000:1c57      74 04                    JZ 0x1000:1c5d
// 1000:1c59      b4 18                    MOV AH,0x18
// 1000:1c5b      eb 11                    JMP 0x1000:1c6e
// 1000:1c5d  LAB_1000_1c5d:
// 1000:1c5d      80 c4 09                 ADD AH,0x9
// 1000:1c60      80 fc 13                 CMP AH,0x13
// 1000:1c63      72 09                    JC 0x1000:1c6e
// 1000:1c65      f6 44 14 ff              TEST byte ptr [SI + 0x14],0xff
// 1000:1c69      74 03                    JZ 0x1000:1c6e
// 1000:1c6b      80 c4 07                 ADD AH,0x7
// 1000:1c6e  LAB_1000_1c6e:
// 1000:1c6e      89 44 1f                 MOV word ptr [SI + 0x1f],AX
// 1000:1c71      f6 44 07 ff              TEST byte ptr [SI + 0x7],0xff
// 1000:1c75      74 1e                    JZ 0x1000:1c95
// 1000:1c77      fe 4c 07                 DEC byte ptr [SI + 0x7]
// 1000:1c7a      c6 44 19 26              MOV byte ptr [SI + 0x19],0x26
// 1000:1c7e      c6 44 15 06              MOV byte ptr [SI + 0x15],0x6
// 1000:1c82      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:1c85      89 44 1a                 MOV word ptr [SI + 0x1a],AX
// 1000:1c88      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:1c8b      89 44 1c                 MOV word ptr [SI + 0x1c],AX
// 1000:1c8e      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:1c91      88 44 1e                 MOV byte ptr [SI + 0x1e],AL
// 1000:1c94      c3                       RET
// 1000:1c95  LAB_1000_1c95:
// 1000:1c95      b8 04 00                 MOV AX,0x4
// 1000:1c98      bb 5a a2                 MOV BX,0xa25a
// 1000:1c9b      e8 f9 fd                 CALL 0x1000:1a97
// 1000:1c9e      c3                       RET

fire_torpedo :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	if ship.weapons_cooldown != 0 || ship.shot != 0 {
		store_if_local_ship(ds, u16(offset_of(DS_Segment, sound_beep)), 4)
		return
	}
	al := ship.heading & 0x0F
	ah := ship.impulse & 0x0F
	if ship.flags & 0x04 != 0 {
		ah = 0x18
	} else {
		ah += 9
		if ah >= 0x13 && ship.warp != 0 {
			ah += 7
		}
	}
	ship.shot_heading = u16(al) | u16(ah) << 8
	if ship.torpedoes == 0 {
		store_if_local_ship(ds, u16(offset_of(DS_Segment, sound_beep)), 4)
		return
	}
	ship.torpedoes -= 1
	ship.shot = 0x26
	ship.weapons_cooldown = 6
	ship.shot_x = ship.x
	ship.shot_y = ship.y
	ship.shot_level = ship.plane
}

// 1000:1da5 fire_forward_phasers.
// The name is inferred. The notes name the P key 1000:1d97. That label
// calls command_gate, calls this body, and walks the formation. This
// entry is one ship.
//
// A nonzero weapons cooldown, or shot bit 7, beeps and stores nothing
// else. A shot with bit 7 clear, including a torpedo already in flight,
// still fires. add_pending_charge receives 0xC8. That amount does not
// bump damage. The heading low nibble and the impulse low nibble, plus
// 9, become the shot heading word. AH below 0x13 skips the warp add.
// AH of 0x13 with warp nonzero adds 7. Flag bit 2 does not replace AH.
// Shot becomes 0x8C and cooldown 0x0C, and X, Y, and plane are copied.
// Torpedoes stay. A successful fire does not beep.

// @proc 1000:1da5
// status: tested
// Odin: fire_forward_phasers
// 1000:1da5  FUN_1000_1da5:
// 1000:1da5      f6 44 15 ff              TEST byte ptr [SI + 0x15],0xff
// 1000:1da9      75 43                    JNZ 0x1000:1dee
// 1000:1dab      f6 44 19 80              TEST byte ptr [SI + 0x19],0x80
// 1000:1daf      75 3d                    JNZ 0x1000:1dee
// 1000:1db1      b8 c8 00                 MOV AX,0xc8
// 1000:1db4      8b fe                    MOV DI,SI
// 1000:1db6      e8 e2 05                 CALL 0x1000:239b
// 1000:1db9      8b 44 0a                 MOV AX,word ptr [SI + 0xa]
// 1000:1dbc      25 0f 0f                 AND AX,0xf0f
// 1000:1dbf      80 c4 09                 ADD AH,0x9
// 1000:1dc2      80 fc 13                 CMP AH,0x13
// 1000:1dc5      72 09                    JC 0x1000:1dd0
// 1000:1dc7      f6 44 14 ff              TEST byte ptr [SI + 0x14],0xff
// 1000:1dcb      74 03                    JZ 0x1000:1dd0
// 1000:1dcd      80 c4 07                 ADD AH,0x7
// 1000:1dd0  LAB_1000_1dd0:
// 1000:1dd0      89 44 1f                 MOV word ptr [SI + 0x1f],AX
// 1000:1dd3      c6 44 19 8c              MOV byte ptr [SI + 0x19],0x8c
// 1000:1dd7      c6 44 15 0c              MOV byte ptr [SI + 0x15],0xc
// 1000:1ddb      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:1dde      89 44 1a                 MOV word ptr [SI + 0x1a],AX
// 1000:1de1      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:1de4      89 44 1c                 MOV word ptr [SI + 0x1c],AX
// 1000:1de7      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:1dea      88 44 1e                 MOV byte ptr [SI + 0x1e],AL
// 1000:1ded      c3                       RET
// 1000:1dee  LAB_1000_1dee:
// 1000:1dee      b8 04 00                 MOV AX,0x4
// 1000:1df1      bb 5a a2                 MOV BX,0xa25a
// 1000:1df4      e8 a0 fc                 CALL 0x1000:1a97
// 1000:1df7      c3                       RET

fire_forward_phasers :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	if ship.weapons_cooldown != 0 || ship.shot & 0x80 != 0 {
		store_if_local_ship(ds, u16(offset_of(DS_Segment, sound_beep)), 4)
		return
	}
	add_pending_charge(ship, 0x00C8)
	al := ship.heading & 0x0F
	ah := ship.impulse & 0x0F
	ah += 9
	if ah >= 0x13 && ship.warp != 0 {
		ah += 7
	}
	ship.shot_heading = u16(al) | u16(ah) << 8
	ship.shot = 0x8C
	ship.weapons_cooldown = 0x0C
	ship.shot_x = ship.x
	ship.shot_y = ship.y
	ship.shot_level = ship.plane
}

// 1000:1e06 fire_aft_phasers.
// The name is inferred. The notes name the A key 1000:1df8. That label
// calls command_gate, calls this body, and walks the formation. This
// entry is one ship.
//
// A nonzero weapons cooldown, or shot bit 7, beeps and stores nothing
// else. A shot with bit 7 clear, including a torpedo already in flight,
// still fires. A forward phaser has bit 7 set, so it blocks this shot.
// add_pending_charge receives 0x64. That amount does not bump damage.
// The impulse low nibble minus 9 is the shot high byte when that nibble
// is at least 9, and the heading nibble stays. A smaller nibble uses
// 9 minus the nibble and flips heading bit 3. The final AND keeps both
// nibbles. There is no warp add, and flag bit 2 does not replace AH.
// Shot becomes 0xCA and cooldown 0x0A, and X, Y, and plane are copied.
// Torpedoes stay. A successful fire does not beep.

// @proc 1000:1e06
// status: tested
// Odin: fire_aft_phasers
// 1000:1e06  FUN_1000_1e06:
// 1000:1e06      f6 44 15 ff              TEST byte ptr [SI + 0x15],0xff
// 1000:1e0a      75 3e                    JNZ 0x1000:1e4a
// 1000:1e0c      f6 44 19 80              TEST byte ptr [SI + 0x19],0x80
// 1000:1e10      75 38                    JNZ 0x1000:1e4a
// 1000:1e12      b8 64 00                 MOV AX,0x64
// 1000:1e15      8b fe                    MOV DI,SI
// 1000:1e17      e8 81 05                 CALL 0x1000:239b
// 1000:1e1a      8b 44 0a                 MOV AX,word ptr [SI + 0xa]
// 1000:1e1d      80 e4 0f                 AND AH,0xf
// 1000:1e20      80 ec 09                 SUB AH,0x9
// 1000:1e23      79 04                    JNS 0x1000:1e29
// 1000:1e25      f6 dc                    NEG AH
// 1000:1e27      34 08                    XOR AL,0x8
// 1000:1e29  LAB_1000_1e29:
// 1000:1e29      25 0f 0f                 AND AX,0xf0f
// 1000:1e2c      89 44 1f                 MOV word ptr [SI + 0x1f],AX
// 1000:1e2f      c6 44 19 ca              MOV byte ptr [SI + 0x19],0xca
// 1000:1e33      c6 44 15 0a              MOV byte ptr [SI + 0x15],0xa
// 1000:1e37      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:1e3a      89 44 1a                 MOV word ptr [SI + 0x1a],AX
// 1000:1e3d      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:1e40      89 44 1c                 MOV word ptr [SI + 0x1c],AX
// 1000:1e43      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:1e46      88 44 1e                 MOV byte ptr [SI + 0x1e],AL
// 1000:1e49      c3                       RET
// 1000:1e4a  LAB_1000_1e4a:
// 1000:1e4a      b8 04 00                 MOV AX,0x4
// 1000:1e4d      bb 5a a2                 MOV BX,0xa25a
// 1000:1e50      e8 44 fc                 CALL 0x1000:1a97
// 1000:1e53      c3                       RET

fire_aft_phasers :: proc(ds: ^DS_Segment, ship: ^Ship_Record) {
	if ship.weapons_cooldown != 0 || ship.shot & 0x80 != 0 {
		store_if_local_ship(ds, u16(offset_of(DS_Segment, sound_beep)), 4)
		return
	}
	add_pending_charge(ship, 0x0064)
	al := ship.heading
	nibble := ship.impulse & 0x0F
	ah: u8
	if nibble >= 9 {
		ah = nibble - 9
	} else {
		ah = 9 - nibble
		al ~= 8
	}
	al &= 0x0F
	ah &= 0x0F
	ship.shot_heading = u16(al) | u16(ah) << 8
	ship.shot = 0xCA
	ship.weapons_cooldown = 0x0A
	ship.shot_x = ship.x
	ship.shot_y = ship.y
	ship.shot_level = ship.plane
}

// 1000:1ec1 ship_flag_ptr.
// BX is side_flags indexed by current_side masked with 3. Side 5
// selects the second byte.

// @proc 1000:1ec1
// status: tested
// Odin: ship_flag_ptr
// 1000:1ec1  FUN_1000_1ec1:
// 1000:1ec1      8a 1e 74 a2              MOV BL,byte ptr [0xa274]
// 1000:1ec5      81 e3 03 00              AND BX,0x3
// 1000:1ec9      81 c3 d4 89              ADD BX,0x89d4
// 1000:1ecd      c3                       RET

ship_flag_ptr :: proc(ds: ^DS_Segment) -> ^u8 {
	return &ds.side_flags[ds.current_side & 3]
}

// 1000:2a0c ship_ptr_from_al.
// AL keeps its low 2 bits. current_side is shifted left twice as a byte,
// so bits above the low 6 fall off, and that byte is ORed in. The record
// is 0x8C64 plus the index times 0x3B. Bit 7 of the first byte is the
// alive flag. An index of 16 or more is past the 16 ship records: side 4
// addresses the first base, and the pointer is nil. The alive bit is
// still read from that byte.

// @proc 1000:2a0c
// status: tested
// Odin: ship_ptr_from_al
// 1000:2a0c  FUN_1000_2a0c:
// 1000:2a0c      24 03                    AND AL,0x3
// 1000:2a0e      8a 26 74 a2              MOV AH,byte ptr [0xa274]
// 1000:2a12      d0 e4                    SHL AH,0x1
// 1000:2a14      d0 e4                    SHL AH,0x1
// 1000:2a16      0a c4                    OR AL,AH
// 1000:2a18      b4 3b                    MOV AH,0x3b
// 1000:2a1a      f6 e4                    MUL AH
// 1000:2a1c      be 64 8c                 MOV SI,0x8c64
// 1000:2a1f      03 f0                    ADD SI,AX
// 1000:2a21      8a 04                    MOV AL,byte ptr [SI]
// 1000:2a23      24 80                    AND AL,0x80
// 1000:2a25      c3                       RET

ship_ptr_from_al :: proc(ds: ^DS_Segment, al: u8) -> (ship: ^Ship_Record, alive: bool) {
	index := (al & 3) | u8(u16(ds.current_side) << 2)
	off := add16(u16(offset_of(DS_Segment, ships)), u16(index) * 0x3B)
	raw := transmute(^[DS_SIZE]u8)ds
	alive = raw[off] & 0x80 != 0
	if index < 16 {
		ship = &ds.ships[index >> 2][index & 3]
	}
	return
}

// 1000:2ed4 add_score_div100.
// BH is cleared, so only BL selects the side. BL of 4 or more returns.
// AX is divided by 100. A remainder of 0x32 or more increments the
// quotient, and that word is added to side_score[BL]. The add wraps.

// @proc 1000:2ed4
// status: tested
// Odin: add_score_div100
// 1000:2ed4  FUN_1000_2ed4:
// 1000:2ed4      32 ff                    XOR BH,BH
// 1000:2ed6      83 fb 04                 CMP BX,0x4
// 1000:2ed9      73 17                    JNC 0x1000:2ef2
// 1000:2edb      d1 e3                    SHL BX,0x1
// 1000:2edd      52                       PUSH DX
// 1000:2ede      53                       PUSH BX
// 1000:2edf      33 d2                    XOR DX,DX
// 1000:2ee1      bb 64 00                 MOV BX,0x64
// 1000:2ee4      f7 f3                    DIV BX
// 1000:2ee6      83 fa 32                 CMP DX,0x32
// 1000:2ee9      72 01                    JC 0x1000:2eec
// 1000:2eeb      40                       INC AX
// 1000:2eec  LAB_1000_2eec:
// 1000:2eec      5b                       POP BX
// 1000:2eed      5a                       POP DX
// 1000:2eee      01 87 e4 89              ADD word ptr [BX + 0x89e4],AX
// 1000:2ef2  LAB_1000_2ef2:
// 1000:2ef2      c3                       RET

add_score_div100 :: proc(ds: ^DS_Segment, bl: u8, ax: u16) {
	if bl >= 4 {
		return
	}
	quot := ax / 100
	if ax % 100 >= 0x32 {
		quot += 1
	}
	sum, _ := intrinsics.overflow_add(ds.side_score[bl], quot)
	ds.side_score[bl] = sum
}

// 1000:1cdb apply_warp.
// The name is inferred. Seek bit 7 is cleared. Flag bits 0x44 force
// the actual impulse nibble to 11. The impulse byte is then stored
// with desired nibble 11. Warp above 0x5A becomes 0x64. Otherwise it
// gains 10. The entry returns at 1cfb or 1d00. The bytes from 1d01
// are a command loop in this listing and stay unread.

// @proc 1000:1cdb
// status: tested
// Odin: apply_warp
// 1000:1cdb  FUN_1000_1cdb:
// 1000:1cdb      80 64 11 7f              AND byte ptr [SI + 0x11],0x7f
// 1000:1cdf      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:1ce2      24 0f                    AND AL,0xf
// 1000:1ce4      f6 04 44                 TEST byte ptr [SI],0x44
// 1000:1ce7      74 02                    JZ 0x1000:1ceb
// 1000:1ce9      b0 0b                    MOV AL,0xb
// 1000:1ceb  LAB_1000_1ceb:
// 1000:1ceb      0c b0                    OR AL,0xb0
// 1000:1ced      88 44 0b                 MOV byte ptr [SI + 0xb],AL
// 1000:1cf0      8a 44 14                 MOV AL,byte ptr [SI + 0x14]
// 1000:1cf3      3c 5a                    CMP AL,0x5a
// 1000:1cf5      77 05                    JA 0x1000:1cfc
// 1000:1cf7      80 44 14 0a              ADD byte ptr [SI + 0x14],0xa
// 1000:1cfb      c3                       RET
// 1000:1cfc  LAB_1000_1cfc:
// 1000:1cfc      c6 44 14 64              MOV byte ptr [SI + 0x14],0x64
// 1000:1d00      c3                       RET
// 1000:1d01  LAB_1000_1d01:
// 1000:1d01      e8 8e 01                 CALL 0x1000:1e92
// 1000:1d04      e8 08 00                 CALL 0x1000:1d0f
// 1000:1d07      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1d0a      23 f6                    AND SI,SI
// 1000:1d0c      75 f3                    JNZ 0x1000:1d01
// 1000:1d0e      c3                       RET

apply_warp :: proc(ship: ^Ship_Record) {
	ship.seek &= 0x7F
	nibble := ship.impulse & 0x0F
	if ship.flags & 0x44 != 0 {
		nibble = 0x0B
	}
	ship.impulse = nibble | 0xB0
	if ship.warp > 0x5A {
		ship.warp = 0x64
	} else {
		ship.warp += 0x0A
	}
}

// 1000:1d0f emergency_stop.
// The name is inferred. AX is the actual impulse nibble. A nibble above
// 10 is replaced with 0x14, then AX is shifted left 5 and passed to
// add_pending_charge. Warp and the whole impulse byte are cleared.
// The entry returns at 1d2e. The bytes from 1d2f are a command loop in
// this listing and stay unread. That loop calls 1000:1ece.

// @proc 1000:1d0f
// status: tested
// Odin: emergency_stop
// 1000:1d0f  FUN_1000_1d0f:
// 1000:1d0f      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:1d12      25 0f 00                 AND AX,0xf
// 1000:1d15      3d 0a 00                 CMP AX,0xa
// 1000:1d18      76 03                    JBE 0x1000:1d1d
// 1000:1d1a      b8 14 00                 MOV AX,0x14
// 1000:1d1d  LAB_1000_1d1d:
// 1000:1d1d      b1 05                    MOV CL,0x5
// 1000:1d1f      d3 e0                    SHL AX,CL
// 1000:1d21      c6 44 14 00              MOV byte ptr [SI + 0x14],0x0
// 1000:1d25      c6 44 0b 00              MOV byte ptr [SI + 0xb],0x0
// 1000:1d29      8b fe                    MOV DI,SI
// 1000:1d2b      e8 6d 06                 CALL 0x1000:239b
// 1000:1d2e      c3                       RET
// 1000:1d2f  LAB_1000_1d2f:
// 1000:1d2f      e8 60 01                 CALL 0x1000:1e92
// 1000:1d32      c6 44 22 00              MOV byte ptr [SI + 0x22],0x0
// 1000:1d36      80 7c 15 14              CMP byte ptr [SI + 0x15],0x14
// 1000:1d3a      77 17                    JA 0x1000:1d53
// 1000:1d3c      e8 8f 01                 CALL 0x1000:1ece
// 1000:1d47  LAB_1000_1d47:
// 1000:1d47      8b fb                    MOV DI,BX
// 1000:1d49      87 fe                    XCHG SI,DI
// 1000:1d4b      80 7d 06 00              CMP byte ptr [DI + 0x6],0x0
// 1000:1d4f      75 13                    JNZ 0x1000:1d64
// 1000:1d51      87 fe                    XCHG SI,DI
// 1000:1d53  LAB_1000_1d53:
// 1000:1d53      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1d56      23 f6                    AND SI,SI
// 1000:1d58      75 d5                    JNZ 0x1000:1d2f
// 1000:1d5a      b8 04 00                 MOV AX,0x4
// 1000:1d5d      bb 5a a2                 MOV BX,0xa25a
// 1000:1d60      e8 34 fd                 CALL 0x1000:1a97
// 1000:1d63      c3                       RET

emergency_stop :: proc(ship: ^Ship_Record) {
	ax := u16(ship.impulse & 0x0F)
	if ax > 10 {
		ax = 0x14
	}
	ax = shl_word(ax, 5)
	ship.warp = 0
	ship.impulse = 0
	add_pending_charge(ship, ax)
}

// 1000:1696 add_energy_score.
// The name is inferred. For each of the four sides, sum round(energy / 100)
// over that side's four living ships and round(base energy / 10), then
// add the word into side_score. A remainder of 0x32 or more rounds a ship
// up. A remainder of 5 or more rounds a base up. A dead ship adds nothing.
// The eight extra records are not visited. The score add wraps.

// @proc 1000:1696
// status: tested
// Odin: add_energy_score
// 1000:1696  FUN_1000_1696:
// 1000:1696      be 64 8c                 MOV SI,0x8c64
// 1000:1699      bf 14 90                 MOV DI,0x9014
// 1000:169c      bb e4 89                 MOV BX,0x89e4
// 1000:169f      b9 04 00                 MOV CX,0x4
// 1000:16a2  LAB_1000_16a2:
// 1000:16a2      51                       PUSH CX
// 1000:16a3      b9 04 00                 MOV CX,0x4
// 1000:16a6      ba 00 00                 MOV DX,0x0
// 1000:16a9  LAB_1000_16a9:
// 1000:16a9      f6 04 80                 TEST byte ptr [SI],0x80
// 1000:16ac      74 16                    JZ 0x1000:16c4
// 1000:16ae      51                       PUSH CX
// 1000:16af      52                       PUSH DX
// 1000:16b0      b9 64 00                 MOV CX,0x64
// 1000:16b3      8b 44 08                 MOV AX,word ptr [SI + 0x8]
// 1000:16b6      33 d2                    XOR DX,DX
// 1000:16b8      f7 f1                    DIV CX
// 1000:16ba      83 fa 32                 CMP DX,0x32
// 1000:16bd      72 01                    JC 0x1000:16c0
// 1000:16bf      40                       INC AX
// 1000:16c0  LAB_1000_16c0:
// 1000:16c0      5a                       POP DX
// 1000:16c1      59                       POP CX
// 1000:16c2      03 d0                    ADD DX,AX
// 1000:16c4  LAB_1000_16c4:
// 1000:16c4      83 c6 3b                 ADD SI,0x3b
// 1000:16c7      e2 e0                    LOOP 0x1000:16a9
// 1000:16c9      8b 45 08                 MOV AX,word ptr [DI + 0x8]
// 1000:16cc      52                       PUSH DX
// 1000:16cd      33 d2                    XOR DX,DX
// 1000:16cf      b9 0a 00                 MOV CX,0xa
// 1000:16d2      f7 f1                    DIV CX
// 1000:16d4      83 fa 05                 CMP DX,0x5
// 1000:16d7      5a                       POP DX
// 1000:16d8      72 01                    JC 0x1000:16db
// 1000:16da      40                       INC AX
// 1000:16db  LAB_1000_16db:
// 1000:16db      03 c2                    ADD AX,DX
// 1000:16dd      01 07                    ADD word ptr [BX],AX
// 1000:16df      83 c3 02                 ADD BX,0x2
// 1000:16e2      83 c7 0e                 ADD DI,0xe
// 1000:16e5      59                       POP CX
// 1000:16e6      e2 ba                    LOOP 0x1000:16a2
// 1000:16e8      c3                       RET

add_energy_score :: proc(ds: ^DS_Segment) {
	for side in 0 ..< 4 {
		sum: u16
		for slot in 0 ..< 4 {
			ship := &ds.ships[side][slot]
			if ship.flags & 0x80 == 0 {
				continue
			}
			part := ship.energy / 100
			if ship.energy % 100 >= 0x32 {
				part += 1
			}
			sum, _ = intrinsics.overflow_add(sum, part)
		}
		base := &ds.bases[side]
		energy := u16(base[8]) | u16(base[9]) << 8
		part := energy / 10
		if energy % 10 >= 5 {
			part += 1
		}
		sum, _ = intrinsics.overflow_add(sum, part)
		total, _ := intrinsics.overflow_add(ds.side_score[side], sum)
		ds.side_score[side] = total
	}
}

// 1000:16e9 end_two_player_sides.
// The name is inferred. When player_count is 2 and the word at 89E0
// (side_end[0] and side_end[1]) is nonzero, side_end[2] and side_end[3]
// become 3. The first two bytes stay as they were.

// @proc 1000:16e9
// status: tested
// Odin: end_two_player_sides
// 1000:16e9  FUN_1000_16e9:
// 1000:16e9      80 3e 0a 00 02           CMP byte ptr [0xa],0x2
// 1000:16ee      75 0d                    JNZ 0x1000:16fd
// 1000:16f0      83 3e e0 89 00           CMP word ptr [0x89e0],0x0
// 1000:16f5      74 06                    JZ 0x1000:16fd
// 1000:16f7      c7 06 e2 89 03 03        MOV word ptr [0x89e2],0x303
// 1000:16fd  LAB_1000_16fd:
// 1000:16fd      c3                       RET

end_two_player_sides :: proc(ds: ^DS_Segment) {
	if ds.player_count != 2 {
		return
	}
	word := u16(ds.side_end[0]) | u16(ds.side_end[1]) << 8
	if word == 0 {
		return
	}
	ds.side_end[2] = 3
	ds.side_end[3] = 3
}

// 1000:1a4d scroll_message_queue.
// The name is inferred. REP MOVSB copies 0x78 bytes from the second
// message line onto the first, then REP STOSB clears the last line.
// Lines 1, 2, and 3 become lines 0, 1, and 2.

// @proc 1000:1a4d
// status: tested
// Odin: scroll_message_queue
// 1000:1a4d  FUN_1000_1a4d:
// 1000:1a4d      57                       PUSH DI
// 1000:1a4e      56                       PUSH SI
// 1000:1a4f      51                       PUSH CX
// 1000:1a50      bf 9e a2                 MOV DI,0xa29e
// 1000:1a53      8b f7                    MOV SI,DI
// 1000:1a55      83 c6 28                 ADD SI,0x28
// 1000:1a58      b9 78 00                 MOV CX,0x78
// 1000:1a5b      f3 a4                    MOVSB.REP ES:DI,SI
// 1000:1a5d      b9 28 00                 MOV CX,0x28
// 1000:1a60      b0 00                    MOV AL,0x0
// 1000:1a62      f3 aa                    STOSB.REP ES:DI
// 1000:1a64      59                       POP CX
// 1000:1a65      5e                       POP SI
// 1000:1a66      5f                       POP DI
// 1000:1a67      c3                       RET

scroll_message_queue :: proc(ds: ^DS_Segment) {
	ds.message_queue[0] = ds.message_queue[1]
	ds.message_queue[1] = ds.message_queue[2]
	ds.message_queue[2] = ds.message_queue[3]
	ds.message_queue[3] = {}
}

// 1000:2b74 clear_frame_scratch.
// The name is inferred. The 16 ships at 8C64, not the extra records,
// lose byte 0x16, byte 0x28, the formation word, and byte 0x34.
// An alive ship also loses flag bits 0 and 1. A dead ship keeps its
// flag byte. Each of the four bases loses the low 3 bits of byte 0.

// @proc 1000:2b74
// status: tested
// Odin: clear_frame_scratch
// 1000:2b74  FUN_1000_2b74:
// 1000:2b74      b9 10 00                 MOV CX,0x10
// 1000:2b77      be 64 8c                 MOV SI,0x8c64
// 1000:2b7a  LAB_1000_2b7a:
// 1000:2b7a      c6 44 16 00              MOV byte ptr [SI + 0x16],0x0
// 1000:2b7e      c6 44 28 00              MOV byte ptr [SI + 0x28],0x0
// 1000:2b82      c7 44 32 00 00           MOV word ptr [SI + 0x32],0x0
// 1000:2b87      c6 44 34 00              MOV byte ptr [SI + 0x34],0x0
// 1000:2b8b      f6 04 80                 TEST byte ptr [SI],0x80
// 1000:2b8e      74 03                    JZ 0x1000:2b93
// 1000:2b90      80 24 fc                 AND byte ptr [SI],0xfc
// 1000:2b93  LAB_1000_2b93:
// 1000:2b93      83 c6 3b                 ADD SI,0x3b
// 1000:2b96      e2 e2                    LOOP 0x1000:2b7a
// 1000:2b98      b9 04 00                 MOV CX,0x4
// 1000:2b9b      be 14 90                 MOV SI,0x9014
// 1000:2b9e  LAB_1000_2b9e:
// 1000:2b9e      80 24 f8                 AND byte ptr [SI],0xf8
// 1000:2ba1      83 c6 0e                 ADD SI,0xe
// 1000:2ba4      e2 f8                    LOOP 0x1000:2b9e
// 1000:2ba6      c3                       RET

clear_frame_scratch :: proc(ds: ^DS_Segment) {
	for side in 0 ..< 4 {
		for slot in 0 ..< 4 {
			ship := &ds.ships[side][slot]
			ship.byte_16 = 0
			ship.byte_28 = 0
			ship.formation = 0
			ship.byte_34 = 0
			if ship.flags & 0x80 != 0 {
				ship.flags &= 0xFC
			}
		}
	}
	for side in 0 ..< 4 {
		ds.bases[side][0] &= 0xF8
	}
}

// 1000:2f24 cancel_close_shots.
// The name is inferred. Both shot bytes must be in 3..0x7F. The shot
// records, 0x19 bytes into each ship, are passed to
// distance_if_same_plane with shift 1. AX above 0x5A leaves both shots.
// Otherwise a shot of 4 or more is stored as 3. A shot of 3 stays 3.
// 0xFFFE and 0xFFFF are above 0x5A.

// @proc 1000:2f24
// status: tested
// Odin: cancel_close_shots
// 1000:2f24  FUN_1000_2f24:
// 1000:2f24      8a 44 19                 MOV AL,byte ptr [SI + 0x19]
// 1000:2f27      3c 03                    CMP AL,0x3
// 1000:2f29      72 39                    JC 0x1000:2f64
// 1000:2f2b      3c 80                    CMP AL,0x80
// 1000:2f2d      73 35                    JNC 0x1000:2f64
// 1000:2f2f      8a 45 19                 MOV AL,byte ptr [DI + 0x19]
// 1000:2f32      3c 03                    CMP AL,0x3
// 1000:2f34      72 2e                    JC 0x1000:2f64
// 1000:2f36      3c 80                    CMP AL,0x80
// 1000:2f38      73 2a                    JNC 0x1000:2f64
// 1000:2f3a      51                       PUSH CX
// 1000:2f3b      56                       PUSH SI
// 1000:2f3c      57                       PUSH DI
// 1000:2f3d      83 c6 19                 ADD SI,0x19
// 1000:2f40      83 c7 19                 ADD DI,0x19
// 1000:2f43      b1 01                    MOV CL,0x1
// 1000:2f45      e8 7c f4                 CALL 0x1000:23c4
// 1000:2f48      5f                       POP DI
// 1000:2f49      5e                       POP SI
// 1000:2f4a      59                       POP CX
// 1000:2f4b      3d 5a 00                 CMP AX,0x5a
// 1000:2f4e      77 14                    JA 0x1000:2f64
// 1000:2f50      80 7c 19 04              CMP byte ptr [SI + 0x19],0x4
// 1000:2f54      72 04                    JC 0x1000:2f5a
// 1000:2f56      c6 44 19 03              MOV byte ptr [SI + 0x19],0x3
// 1000:2f5a  LAB_1000_2f5a:
// 1000:2f5a      80 7d 19 04              CMP byte ptr [DI + 0x19],0x4
// 1000:2f5e      72 04                    JC 0x1000:2f64
// 1000:2f60      c6 45 19 03              MOV byte ptr [DI + 0x19],0x3
// 1000:2f64  LAB_1000_2f64:
// 1000:2f64      c3                       RET

cancel_close_shots :: proc(m: ^Machine, si, di: u16) {
	a := read_u8(&m.ds, add16(si, 0x19))
	if a < 3 || a >= 0x80 {
		return
	}
	b := read_u8(&m.ds, add16(di, 0x19))
	if b < 3 || b >= 0x80 {
		return
	}
	ax, _ := distance_if_same_plane(m, add16(si, 0x19), add16(di, 0x19), 1)
	if ax > 0x5A {
		return
	}
	if a >= 4 {
		write_u8(&m.ds, add16(si, 0x19), 3)
	}
	if b >= 4 {
		write_u8(&m.ds, add16(di, 0x19), 3)
	}
}

// 1000:3f57 planet_team_flag.
// The name is inferred. The caller at 1000:3298 uses JNZ, so the
// returned bool is ZF set. A nonzero byte at planet+6 clears ZF.
// An owner byte of 0xFF sets ZF. Otherwise ZF is whether ship.team
// equals the owner.

// @proc 1000:3f57
// status: tested
// Odin: planet_team_flag
// 1000:3f57  FUN_1000_3f57:
// 1000:3f57      f6 45 06 ff              TEST byte ptr [DI + 0x6],0xff
// 1000:3f5b      75 0c                    JNZ 0x1000:3f69
// 1000:3f5d      80 7d 0a ff              CMP byte ptr [DI + 0xa],0xff
// 1000:3f61      74 06                    JZ 0x1000:3f69
// 1000:3f63      8a 44 18                 MOV AL,byte ptr [SI + 0x18]
// 1000:3f66      3a 45 0a                 CMP AL,byte ptr [DI + 0xa]
// 1000:3f69  LAB_1000_3f69:
// 1000:3f69      c3                       RET

planet_team_flag :: proc(ship: ^Ship_Record, planet: ^[11]u8) -> bool {
	if planet[6] != 0 {
		return false
	}
	if planet[0x0A] == 0xFF {
		return true
	}
	return ship.team == planet[0x0A]
}

// 1000:3fc1 store_desired_heading.
// The name is inferred. CH is doubled four times as a byte, so bits
// above the low nibble fall off. That value replaces the desired
// heading nibble. The actual nibble stays. 1000:3fb3 falls through
// into this entry after it stores the seek distance.

// @proc 1000:3fc1
// status: tested
// Odin: store_desired_heading
// 1000:3fc1  FUN_1000_3fc1:
// 1000:3fc1      02 ed                    ADD CH,CH
// 1000:3fc3      02 ed                    ADD CH,CH
// 1000:3fc5      02 ed                    ADD CH,CH
// 1000:3fc7      02 ed                    ADD CH,CH
// 1000:3fc9      80 64 0a 0f              AND byte ptr [SI + 0xa],0xf
// 1000:3fcd      08 6c 0a                 OR byte ptr [SI + 0xa],CH
// 1000:3fd0  LAB_1000_3fd0:
// 1000:3fd0      c3                       RET

store_desired_heading :: proc(ship: ^Ship_Record, ch: u8) {
	shifted := u8(u16(ch) << 4)
	ship.heading = (ship.heading & 0x0F) | shifted
}

// 1000:1a68 beep.
// The name is inferred. AX is 1 and BX is sound_beep, then control
// jumps to store_if_local_ship. An unmatched key and a failed formation
// both enter here. The bytes from 1a71 through 1a96 stay unread.

// @proc 1000:1a68
// status: tested
// Odin: beep
// 1000:1a68  FUN_1000_1a68:
// 1000:1a68      b8 01 00                 MOV AX,0x1
// 1000:1a6b      bb 5a a2                 MOV BX,0xa25a
// 1000:1a6e      eb 27                    JMP 0x1000:1a97
// 1000:1a71      80 25 01                 AND byte ptr [DI],0x1
// 1000:1a74      80 35 01                 XOR byte ptr [DI],0x1
// 1000:1a77      c3                       RET
// 1000:1a78      b0 02                    MOV AL,0x2
// 1000:1a7a      eb 0a                    JMP 0x1000:1a86
// 1000:1a7c      b0 04                    MOV AL,0x4
// 1000:1a7e      eb 06                    JMP 0x1000:1a86
// 1000:1a80      b0 06                    MOV AL,0x6
// 1000:1a82      eb 02                    JMP 0x1000:1a86
// 1000:1a84      b0 07                    MOV AL,0x7
// 1000:1a86  LAB_1000_1a86:
// 1000:1a86      8a 26 74 a2              MOV AH,byte ptr [0xa274]
// 1000:1a8a      32 26 6f a2              XOR AH,byte ptr [0xa26f]
// 1000:1a8e      80 e4 03                 AND AH,0x3
// 1000:1a91      75 03                    JNZ 0x1000:1a96
// 1000:1a93      a2 70 a2                 MOV [0xa270],AL
// 1000:1a96  LAB_1000_1a96:
// 1000:1a96      c3                       RET

beep :: proc(ds: ^DS_Segment) {
	store_if_local_ship(ds, u16(offset_of(DS_Segment, sound_beep)), 1)
}

// 1000:1b78 set_base_view.
// The name is inferred. F9 calls ship_flag_ptr and ORs bit 0x10, the
// base-view bit. The bytes from 1b7f through 1c40 stay unread. They call
// 1e92 and 1ece.

// @proc 1000:1b78
// status: tested
// Odin: set_base_view
// 1000:1b78  FUN_1000_1b78:
// 1000:1b78      e8 46 03                 CALL 0x1000:1ec1
// 1000:1b7b      80 0f 10                 OR byte ptr [BX],0x10
// 1000:1b7e      c3                       RET
// 1000:1b7f      e8 10 03                 CALL 0x1000:1e92
// 1000:1b82      e8 49 03                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:1b8d  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
// 1000:1b8d  LAB_1000_1b8d:
// 1000:1b8d      8a 47 05                 MOV AL,byte ptr [BX + 0x5]
// 1000:1b90      3a 44 17                 CMP AL,byte ptr [SI + 0x17]
// 1000:1b93      75 0f                    JNZ 0x1000:1ba4
// 1000:1b95      88 44 31                 MOV byte ptr [SI + 0x31],AL
// 1000:1b98      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:1b9b      89 44 2d                 MOV word ptr [SI + 0x2d],AX
// 1000:1b9e      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:1ba1      89 44 2f                 MOV word ptr [SI + 0x2f],AX
// 1000:1ba4  LAB_1000_1ba4:
// 1000:1ba4      c3                       RET
// 1000:1ba5      e8 ea 02                 CALL 0x1000:1e92
// 1000:1ba8      fe 44 2b                 INC byte ptr [SI + 0x2b]
// 1000:1bab      80 64 2b 03              AND byte ptr [SI + 0x2b],0x3
// 1000:1baf      c3                       RET
// 1000:1bb0      e8 0e 03                 CALL 0x1000:1ec1
// 1000:1bb3      80 07 40                 ADD byte ptr [BX],0x40
// 1000:1bb6      c3                       RET
// 1000:1bb7  LAB_1000_1bb7:
// 1000:1bb7      e8 d8 02                 CALL 0x1000:1e92
// 1000:1bba      80 0c 20                 OR byte ptr [SI],0x20
// 1000:1bbd      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1bc0      23 f6                    AND SI,SI
// 1000:1bc2      75 f3                    JNZ 0x1000:1bb7
// 1000:1bc4      c3                       RET
// 1000:1bc5  LAB_1000_1bc5:
// 1000:1bc5      e8 ca 02                 CALL 0x1000:1e92
// 1000:1bc8      80 24 df                 AND byte ptr [SI],0xdf
// 1000:1bcb      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1bce      23 f6                    AND SI,SI
// 1000:1bd0      75 f3                    JNZ 0x1000:1bc5
// 1000:1bd2      c3                       RET
// 1000:1bd3      e8 bc 02                 CALL 0x1000:1e92
// 1000:1bd6      c6 44 11 00              MOV byte ptr [SI + 0x11],0x0
// 1000:1bda      80 44 0a 10              ADD byte ptr [SI + 0xa],0x10
// 1000:1bde      c3                       RET
// 1000:1bdf      e8 b0 02                 CALL 0x1000:1e92
// 1000:1be2      c6 44 11 00              MOV byte ptr [SI + 0x11],0x0
// 1000:1be6      80 6c 0a 10              SUB byte ptr [SI + 0xa],0x10
// 1000:1bea      c3                       RET
// 1000:1beb      e8 a4 02                 CALL 0x1000:1e92
// 1000:1bee      80 64 11 7f              AND byte ptr [SI + 0x11],0x7f
// 1000:1bf2      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:1bf5      24 f0                    AND AL,0xf0
// 1000:1bf7      3c a0                    CMP AL,0xa0
// 1000:1bf9      73 04                    JNC 0x1000:1bff
// 1000:1bfb      80 44 0b 10              ADD byte ptr [SI + 0xb],0x10
// 1000:1bff  LAB_1000_1bff:
// 1000:1bff      c3                       RET
// 1000:1c00      e8 8f 02                 CALL 0x1000:1e92
// 1000:1c03      80 64 11 7f              AND byte ptr [SI + 0x11],0x7f
// 1000:1c07      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:1c0a      24 f0                    AND AL,0xf0
// 1000:1c0c      74 08                    JZ 0x1000:1c16
// 1000:1c0e      80 6c 0b 10              SUB byte ptr [SI + 0xb],0x10
// 1000:1c12      c6 44 14 00              MOV byte ptr [SI + 0x14],0x0
// 1000:1c16  LAB_1000_1c16:
// 1000:1c16      c3                       RET
// 1000:1c17  LAB_1000_1c17:
// 1000:1c17      e8 78 02                 CALL 0x1000:1e92
// 1000:1c1a      8a 44 19                 MOV AL,byte ptr [SI + 0x19]
// 1000:1c1d      22 c0                    AND AL,AL
// 1000:1c1f      78 0a                    JS 0x1000:1c2b
// 1000:1c21      74 08                    JZ 0x1000:1c2b
// 1000:1c23      3c 04                    CMP AL,0x4
// 1000:1c25      72 04                    JC 0x1000:1c2b
// 1000:1c27      c6 44 19 03              MOV byte ptr [SI + 0x19],0x3
// 1000:1c2b  LAB_1000_1c2b:
// 1000:1c2b      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1c2e      23 f6                    AND SI,SI
// 1000:1c30      75 e5                    JNZ 0x1000:1c17
// 1000:1c32      c3                       RET
// 1000:1c33  LAB_1000_1c33:
// 1000:1c33      e8 5c 02                 CALL 0x1000:1e92
// 1000:1c36      e8 08 00                 CALL 0x1000:1c41
// 1000:1c39      8b 74 32                 MOV SI,word ptr [SI + 0x32]
// 1000:1c3c      23 f6                    AND SI,SI
// 1000:1c3e      75 f3                    JNZ 0x1000:1c33
// 1000:1c40      c3                       RET

set_base_view :: proc(ds: ^DS_Segment) {
	flag := ship_flag_ptr(ds)
	flag^ |= 0x10
}

// 1000:197b tick_message_countdown.
// The name is inferred. A zero countdown returns. Otherwise it
// decrements. At zero it scrolls the message queue, and a nonempty
// first line stores 0x14 back into the countdown.

// @proc 1000:197b
// status: tested
// Odin: tick_message_countdown
// 1000:197b  FUN_1000_197b:
// 1000:197b      80 3e e0 00 00           CMP byte ptr [0xe0],0x0
// 1000:1980      74 15                    JZ 0x1000:1997
// 1000:1982      fe 0e e0 00              DEC byte ptr [0xe0]
// 1000:1986      75 0f                    JNZ 0x1000:1997
// 1000:1988      e8 c2 00                 CALL 0x1000:1a4d
// 1000:198b      80 3e 9e a2 00           CMP byte ptr [0xa29e],0x0
// 1000:1990      74 05                    JZ 0x1000:1997
// 1000:1992      c6 06 e0 00 14           MOV byte ptr [0xe0],0x14
// 1000:1997  LAB_1000_1997:
// 1000:1997      c3                       RET

tick_message_countdown :: proc(ds: ^DS_Segment) {
	if ds.countdown_00e0 == 0 {
		return
	}
	ds.countdown_00e0 -= 1
	if ds.countdown_00e0 != 0 {
		return
	}
	scroll_message_queue(ds)
	if ds.message_queue[0][0] != 0 {
		ds.countdown_00e0 = 0x14
	}
}

// 1000:3e2a discount_seek_distance.
// The name is inferred. The caller has just stored AX as seek_distance.
// Six unsigned energy thresholds, descending. Energy above a threshold
// returns AX as it stands. Otherwise AX below 0x12C returns, and AX at
// or above 0x12C loses 0x12C before the next threshold. Energy above
// 0x61A8 subtracts nothing. Energy at or below 0x0FA0 can subtract six
// times.

// @proc 1000:3e2a
// status: tested
// Odin: discount_seek_distance
// 1000:3e2a  FUN_1000_3e2a:
// 1000:3e2a      81 7c 08 a8 61           CMP word ptr [SI + 0x8],0x61a8
// 1000:3e2f      77 53                    JA 0x1000:3e84
// 1000:3e31      3d 2c 01                 CMP AX,0x12c
// 1000:3e34      72 4e                    JC 0x1000:3e84
// 1000:3e36      2d 2c 01                 SUB AX,0x12c
// 1000:3e39      81 7c 08 20 4e           CMP word ptr [SI + 0x8],0x4e20
// 1000:3e3e      77 44                    JA 0x1000:3e84
// 1000:3e40      3d 2c 01                 CMP AX,0x12c
// 1000:3e43      72 3f                    JC 0x1000:3e84
// 1000:3e45      2d 2c 01                 SUB AX,0x12c
// 1000:3e48      81 7c 08 98 3a           CMP word ptr [SI + 0x8],0x3a98
// 1000:3e4d      77 35                    JA 0x1000:3e84
// 1000:3e4f      3d 2c 01                 CMP AX,0x12c
// 1000:3e52      72 30                    JC 0x1000:3e84
// 1000:3e54      2d 2c 01                 SUB AX,0x12c
// 1000:3e57      81 7c 08 10 27           CMP word ptr [SI + 0x8],0x2710
// 1000:3e5c      77 26                    JA 0x1000:3e84
// 1000:3e5e      3d 2c 01                 CMP AX,0x12c
// 1000:3e61      72 21                    JC 0x1000:3e84
// 1000:3e63      2d 2c 01                 SUB AX,0x12c
// 1000:3e66      81 7c 08 4c 1d           CMP word ptr [SI + 0x8],0x1d4c
// 1000:3e6b      77 17                    JA 0x1000:3e84
// 1000:3e6d      3d 2c 01                 CMP AX,0x12c
// 1000:3e70      72 12                    JC 0x1000:3e84
// 1000:3e72      2d 2c 01                 SUB AX,0x12c
// 1000:3e75      81 7c 08 a0 0f           CMP word ptr [SI + 0x8],0xfa0
// 1000:3e7a      77 08                    JA 0x1000:3e84
// 1000:3e7c      3d 2c 01                 CMP AX,0x12c
// 1000:3e7f      72 03                    JC 0x1000:3e84
// 1000:3e81      2d 2c 01                 SUB AX,0x12c
// 1000:3e84  LAB_1000_3e84:
// 1000:3e84      c3                       RET

discount_seek_distance :: proc(ship: ^Ship_Record, ax: u16) -> u16 {
	value := ax
	thresholds := [6]u16{0x61A8, 0x4E20, 0x3A98, 0x2710, 0x1D4C, 0x0FA0}
	for threshold in thresholds {
		if ship.energy > threshold {
			return value
		}
		if value < 0x12C {
			return value
		}
		value -= 0x12C
	}
	return value
}

// 1000:2be8 hit_base.
// The name is inferred. AX above 0xA0 returns. Otherwise bit 7 of the
// base flag is set. A shot below 4 returns. A base side equal to
// local_side points sound_list at sound_divisors (0x00EE). The ship's
// own side scores 0x1388 through add_score_div100, the shot becomes 3,
// and the base energy loses 0x1F4. JNS keeps a result whose sign bit
// is clear, including 0x8000 - 0x1F4. A set sign bit stores 0.

// @proc 1000:2be8
// status: tested
// Odin: hit_base
// 1000:2be8  FUN_1000_2be8:
// 1000:2be8      3d a0 00                 CMP AX,0xa0
// 1000:2beb      77 30                    JA 0x1000:2c1d
// 1000:2bed      80 0c 80                 OR byte ptr [SI],0x80
// 1000:2bf0      80 7d 19 04              CMP byte ptr [DI + 0x19],0x4
// 1000:2bf4      72 27                    JC 0x1000:2c1d
// 1000:2bf6      a0 6f a2                 MOV AL,[0xa26f]
// 1000:2bf9      3a 44 0b                 CMP AL,byte ptr [SI + 0xb]
// 1000:2bfc      75 06                    JNZ 0x1000:2c04
// 1000:2bfe      c7 06 62 a2 ee 00        MOV word ptr [0xa262],0xee
// 1000:2c04  LAB_1000_2c04:
// 1000:2c04      8a 5d 17                 MOV BL,byte ptr [DI + 0x17]
// 1000:2c07      b8 88 13                 MOV AX,0x1388
// 1000:2c0a      e8 c7 02                 CALL 0x1000:2ed4
// 1000:2c0d      c6 45 19 03              MOV byte ptr [DI + 0x19],0x3
// 1000:2c11      81 6c 08 f4 01           SUB word ptr [SI + 0x8],0x1f4
// 1000:2c16      79 05                    JNS 0x1000:2c1d
// 1000:2c18      c7 44 08 00 00           MOV word ptr [SI + 0x8],0x0
// 1000:2c1d  LAB_1000_2c1d:
// 1000:2c1d      c3                       RET

hit_base :: proc(ds: ^DS_Segment, base: ^[0x0E]u8, ship: ^Ship_Record, ax: u16) {
	if ax > 0xA0 {
		return
	}
	base[0] |= 0x80
	if ship.shot < 4 {
		return
	}
	if ds.local_side == base[0x0B] {
		ds.sound_list = 0x00EE
	}
	add_score_div100(ds, ship.own_side, 0x1388)
	ship.shot = 3
	energy := u16(base[8]) | u16(base[9]) << 8
	next, _ := intrinsics.overflow_sub(energy, u16(0x1F4))
	if next & 0x8000 != 0 {
		next = 0
	}
	base[8] = u8(next)
	base[9] = u8(next >> 8)
}

// 1000:2ef3 cancel_shots_between_sides.
// The name is inferred. SI starts at ships[0][0] and DI at ships[1][0].
// The outer count is 12, then 8, then 4. Each step compares one side's
// four ships with each ship of every later side: side 0 against sides
// 1..3, side 1 against sides 2..3, and side 2 against side 3. Extra
// records are not included. The inner counts are never zero.

// @proc 1000:2ef3
// status: tested
// Odin: cancel_shots_between_sides
// 1000:2ef3  FUN_1000_2ef3:
// 1000:2ef3      be 64 8c                 MOV SI,0x8c64
// 1000:2ef6      bf 50 8d                 MOV DI,0x8d50
// 1000:2ef9      b9 0c 00                 MOV CX,0xc
// 1000:2efc  LAB_1000_2efc:
// 1000:2efc      51                       PUSH CX
// 1000:2efd      57                       PUSH DI
// 1000:2efe      56                       PUSH SI
// 1000:2eff  LAB_1000_2eff:
// 1000:2eff      51                       PUSH CX
// 1000:2f00      56                       PUSH SI
// 1000:2f01      b9 04 00                 MOV CX,0x4
// 1000:2f04  LAB_1000_2f04:
// 1000:2f04      e8 1d 00                 CALL 0x1000:2f24
// 1000:2f07      83 c6 3b                 ADD SI,0x3b
// 1000:2f0a      e2 f8                    LOOP 0x1000:2f04
// 1000:2f0c      5e                       POP SI
// 1000:2f0d      59                       POP CX
// 1000:2f0e      83 c7 3b                 ADD DI,0x3b
// 1000:2f11      e2 ec                    LOOP 0x1000:2eff
// 1000:2f13      5e                       POP SI
// 1000:2f14      5f                       POP DI
// 1000:2f15      59                       POP CX
// 1000:2f16      81 c6 ec 00              ADD SI,0xec
// 1000:2f1a      81 c7 ec 00              ADD DI,0xec
// 1000:2f1e      83 e9 04                 SUB CX,0x4
// 1000:2f21      75 d9                    JNZ 0x1000:2efc
// 1000:2f23      c3                       RET

cancel_shots_between_sides :: proc(m: ^Machine) {
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0xEC)
	cx: u16 = 12
	for cx != 0 {
		side := si
		next_di := di
		for _ in 0 ..< int(cx) {
			ship := side
			for _ in 0 ..< 4 {
				cancel_close_shots(m, ship, di)
				ship = add16(ship, 0x3B)
			}
			di = add16(di, 0x3B)
		}
		si = add16(side, 0xEC)
		di = add16(next_di, 0xEC)
		cx -= 4
	}
}

// 1000:32e5 mark_planet_contact.
// The name is inferred. The caller reaches here when planet_team_flag
// sets ZF. AX above 0x0FA0 returns. Otherwise team_tag AND the planet's
// first byte, when zero, ORs bit 0x10 into ship byte 0x28 and returns.
// AX above 0x0BB8 returns. Otherwise the planet byte's low nibble
// indexes the 16 bytes at CS:330B, and that byte is ORed into byte 0x28.
// The bytes at 331B are a jump table for 1000:3247 and are not read.

// @proc 1000:32e5
// status: tested
// Odin: mark_planet_contact
// 1000:32e5  FUN_1000_32e5:
// 1000:32e5      3d a0 0f                 CMP AX,0xfa0
// 1000:32e8      77 20                    JA 0x1000:330a
// 1000:32ea      8a 1e 82 a2              MOV BL,byte ptr [0xa282]
// 1000:32ee      22 1c                    AND BL,byte ptr [SI]
// 1000:32f0      75 05                    JNZ 0x1000:32f7
// 1000:32f2      80 4d 28 10              OR byte ptr [DI + 0x28],0x10
// 1000:32f6      c3                       RET
// 1000:32f7  LAB_1000_32f7:
// 1000:32f7      3d b8 0b                 CMP AX,0xbb8
// 1000:32fa      77 0e                    JA 0x1000:330a
// 1000:32fc      8a 1c                    MOV BL,byte ptr [SI]
// 1000:32fe      81 e3 0f 00              AND BX,0xf
// 1000:3302      2e 8a 87 0b 33           MOV AL,byte ptr CS:[BX + 0x330b]
// 1000:3307      08 45 28                 OR byte ptr [DI + 0x28],AL
// 1000:330a  LAB_1000_330a:
// 1000:330a      c3                       RET

mark_planet_contact :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, ax: u16) {
	if ax > 0x0FA0 {
		return
	}
	ds := transmute(^DS_Segment)&m.ds
	if ds.team_tag & planet[0] == 0 {
		ship.byte_28 |= 0x10
		return
	}
	if ax > 0x0BB8 {
		return
	}
	al := m.cs[0x330B + int(planet[0] & 0x0F)]
	ship.byte_28 |= al
}

// 1000:1998 edit_message_line.
// The name is inferred. message_char is CR, BS, or a byte in
// 0x20..0x7E. Anything else returns carry. DI is the edit buffer:
// byte 1 is the length and the text starts at byte 2. A stored
// character writes a 0 after itself. Length 0x16, or CR, commits.
//
// A second byte of ':' keeps the line only when the first byte minus
// 'A' equals local_side and the length is at least 3. The two-byte
// prefix is not copied. Any other second byte is kept only when
// current_side differs from local_side. The copy is a leading 1, the
// text, and a 0. player_count above 2 inserts ',' and
// current_side + 'A' before the 0. An empty queue slot receives it.
// A full queue is scrolled once and the search repeats. A zero
// countdown becomes 0x14.
//
// Commit, including a rejected line, clears 0x28 bytes at the original
// DI and returns DI advanced by 0x28. Carry is clear. Backspace
// returns DI+1. It clears the byte after the last character and
// decrements a nonzero length. A stored character or a rejected key
// returns DI unchanged.

// @proc 1000:1998
// status: tested
// Odin: edit_message_line
// 1000:1998  FUN_1000_1998:
// 1000:1998      a0 11 a2                 MOV AL,[0xa211]
// 1000:199b      3c 0d                    CMP AL,0xd
// 1000:199d      74 37                    JZ 0x1000:19d6
// 1000:199f      3c 08                    CMP AL,0x8
// 1000:19a1      74 21                    JZ 0x1000:19c4
// 1000:19a3      3c 20                    CMP AL,0x20
// 1000:19a5      72 1b                    JC 0x1000:19c2
// 1000:19a7      3c 7e                    CMP AL,0x7e
// 1000:19a9      77 17                    JA 0x1000:19c2
// 1000:19ab      8a 5d 01                 MOV BL,byte ptr [DI + 0x1]
// 1000:19ae      32 ff                    XOR BH,BH
// 1000:19b0      88 41 02                 MOV byte ptr [BX + DI + 0x2],AL
// 1000:19b3      c6 41 03 00              MOV byte ptr [BX + DI + 0x3],0x0
// 1000:19b7      fe 45 01                 INC byte ptr [DI + 0x1]
// 1000:19ba      80 7d 01 16              CMP byte ptr [DI + 0x1],0x16
// 1000:19be      73 16                    JNC 0x1000:19d6
// 1000:19c0      f8                       CLC
// 1000:19c1      c3                       RET
// 1000:19c2  LAB_1000_19c2:
// 1000:19c2      f9                       STC
// 1000:19c3      c3                       RET
// 1000:19c4  LAB_1000_19c4:
// 1000:19c4      47                       INC DI
// 1000:19c5      8a 1d                    MOV BL,byte ptr [DI]
// 1000:19c7      32 ff                    XOR BH,BH
// 1000:19c9      80 3d 00                 CMP byte ptr [DI],0x0
// 1000:19cc      74 06                    JZ 0x1000:19d4
// 1000:19ce      c6 41 01 00              MOV byte ptr [BX + DI + 0x1],0x0
// 1000:19d2      fe 0d                    DEC byte ptr [DI]
// 1000:19d4  LAB_1000_19d4:
// 1000:19d4      f8                       CLC
// 1000:19d5      c3                       RET
// 1000:19d6  LAB_1000_19d6:
// 1000:19d6      57                       PUSH DI
// 1000:19d7      47                       INC DI
// 1000:19d8      8a 0d                    MOV CL,byte ptr [DI]
// 1000:19da      81 e1 ff 00              AND CX,0xff
// 1000:19de      74 63                    JZ 0x1000:1a43
// 1000:19e0      8a 45 02                 MOV AL,byte ptr [DI + 0x2]
// 1000:19e3      3c 3a                    CMP AL,0x3a
// 1000:19e5      75 16                    JNZ 0x1000:19fd
// 1000:19e7      8a 45 01                 MOV AL,byte ptr [DI + 0x1]
// 1000:19ea      2c 41                    SUB AL,0x41
// 1000:19ec      3a 06 6f a2              CMP AL,byte ptr [0xa26f]
// 1000:19f0      75 51                    JNZ 0x1000:1a43
// 1000:19f2      83 e9 02                 SUB CX,0x2
// 1000:19f5      76 4c                    JBE 0x1000:1a43
// 1000:19f7      83 c7 02                 ADD DI,0x2
// 1000:19fa      eb 0a                    JMP 0x1000:1a06
// 1000:19fd  LAB_1000_19fd:
// 1000:19fd      a0 74 a2                 MOV AL,[0xa274]
// 1000:1a00      3a 06 6f a2              CMP AL,byte ptr [0xa26f]
// 1000:1a04      74 3d                    JZ 0x1000:1a43
// 1000:1a06  LAB_1000_1a06:
// 1000:1a06      be 9e a2                 MOV SI,0xa29e
// 1000:1a09      b0 04                    MOV AL,0x4
// 1000:1a0b  LAB_1000_1a0b:
// 1000:1a0b      80 3c 00                 CMP byte ptr [SI],0x0
// 1000:1a0e      74 0c                    JZ 0x1000:1a1c
// 1000:1a10      83 c6 28                 ADD SI,0x28
// 1000:1a13      fe c8                    DEC AL
// 1000:1a15      75 f4                    JNZ 0x1000:1a0b
// 1000:1a17      e8 33 00                 CALL 0x1000:1a4d
// 1000:1a1a      eb ea                    JMP 0x1000:1a06
// 1000:1a1c  LAB_1000_1a1c:
// 1000:1a1c      47                       INC DI
// 1000:1a1d      87 f7                    XCHG DI,SI
// 1000:1a1f      b0 01                    MOV AL,0x1
// 1000:1a21      aa                       STOSB ES:DI
// 1000:1a22      f3 a4                    MOVSB.REP ES:DI,SI
// 1000:1a24      80 3e 0a 00 02           CMP byte ptr [0xa],0x2
// 1000:1a29      76 09                    JBE 0x1000:1a34
// 1000:1a2b      b0 2c                    MOV AL,0x2c
// 1000:1a2d      aa                       STOSB ES:DI
// 1000:1a2e      a0 74 a2                 MOV AL,[0xa274]
// 1000:1a31      04 41                    ADD AL,0x41
// 1000:1a33      aa                       STOSB ES:DI
// 1000:1a34  LAB_1000_1a34:
// 1000:1a34      b0 00                    MOV AL,0x0
// 1000:1a36      aa                       STOSB ES:DI
// 1000:1a37      80 3e e0 00 00           CMP byte ptr [0xe0],0x0
// 1000:1a3c      75 05                    JNZ 0x1000:1a43
// 1000:1a3e      c6 06 e0 00 14           MOV byte ptr [0xe0],0x14
// 1000:1a43  LAB_1000_1a43:
// 1000:1a43      5f                       POP DI
// 1000:1a44      b0 00                    MOV AL,0x0
// 1000:1a46      b9 28 00                 MOV CX,0x28
// 1000:1a49      f3 aa                    STOSB.REP ES:DI
// 1000:1a4b      f8                       CLC
// 1000:1a4c      c3                       RET

edit_message_line :: proc(ds: ^DS_Segment, di_in: u16) -> (di: u16, carry: bool) {
	di = di_in
	raw := transmute(^[DS_SIZE]u8)ds
	al := ds.message_char
	if al == 0x0D {
		return commit_message_line(ds, di), false
	}
	if al == 0x08 {
		di = add16(di, 1)
		length := read_u8(raw, di)
		if length != 0 {
			write_u8(raw, add16(di, u16(length) + 1), 0)
			write_u8(raw, di, length - 1)
		}
		return di, false
	}
	if al < 0x20 || al > 0x7E {
		return di, true
	}
	length := read_u8(raw, add16(di, 1))
	write_u8(raw, add16(di, u16(length) + 2), al)
	write_u8(raw, add16(di, u16(length) + 3), 0)
	length, _ = intrinsics.overflow_add(length, 1)
	write_u8(raw, add16(di, 1), length)
	if length >= 0x16 {
		di = commit_message_line(ds, di)
	}
	return di, false
}

// Commit, including a line the side check refuses. ES is DS.
@(private)
commit_message_line :: proc(ds: ^DS_Segment, di: u16) -> u16 {
	raw := transmute(^[DS_SIZE]u8)ds
	cursor := add16(di, 1)
	length := read_u8(raw, cursor)
	if length != 0 {
		count := u16(length)
		second := read_u8(raw, add16(cursor, 2))
		accept := false
		if second == 0x3A {
			first := read_u8(raw, add16(cursor, 1))
			adjusted, _ := intrinsics.overflow_sub(first, u8(0x41))
			if adjusted == ds.local_side && count > 2 {
				count -= 2
				cursor = add16(cursor, 2)
				accept = true
			}
		} else if ds.current_side != ds.local_side {
			accept = true
		}
		if accept {
			cursor = add16(cursor, 1)
			slot := u16(offset_of(DS_Segment, message_queue))
			for {
				found := false
				at := slot
				for _ in 0 ..< 4 {
					if read_u8(raw, at) == 0 {
						slot = at
						found = true
						break
					}
					at = add16(at, 0x28)
				}
				if found {
					break
				}
				scroll_message_queue(ds)
			}
			write_u8(raw, slot, 1)
			dest := add16(slot, 1)
			for _ in 0 ..< int(count) {
				write_u8(raw, dest, read_u8(raw, cursor))
				dest = add16(dest, 1)
				cursor = add16(cursor, 1)
			}
			if ds.player_count > 2 {
				write_u8(raw, dest, 0x2C)
				dest = add16(dest, 1)
				letter, _ := intrinsics.overflow_add(ds.current_side, u8(0x41))
				write_u8(raw, dest, letter)
				dest = add16(dest, 1)
			}
			write_u8(raw, dest, 0)
			if ds.countdown_00e0 == 0 {
				ds.countdown_00e0 = 0x14
			}
		}
	}
	for i in 0 ..< 0x28 {
		write_u8(raw, add16(di, u16(i)), 0)
	}
	return add16(di, 0x28)
}

// 1000:2d70 transfer_base_stock.
// The name is inferred. The caller leaves DI on the ship and SI on the
// base. Unless the low 3 bits of the frame are 0, this only ORs bit 2
// into byte_a29c and returns.
//
// On a multiple of 8, byte_a29c is cleared. Ship energy at or below
// 0x2710 with base energy above 0x64 takes 0x32 from the base and adds
// 0x1F4 to the ship, and bit 0 stays clear. Otherwise bit 0 is set. In
// that case, ship energy at or above 0x3A98 and base energy in
// [0x19, 0x4E20) moves 0x64 onto the base, takes 0x3E8 from the ship,
// and increments a base torpedo stock at or below 0x63.
//
// A ship with fewer than 10 torpedoes takes one from a nonzero base
// stock. Otherwise bit 1 is set. That transfer sees the torpedo stock
// after the energy move.
//
// Frame bit 3 skips the mines and leaves bit 2 clear. Otherwise a ship
// with fewer than 5 mines takes one from a nonzero base stock, or bit
// 2 is set. The compare of byte_a29c with 7 falls through to the return.

// @proc 1000:2d70
// status: tested
// Odin: transfer_base_stock
// 1000:2d70  FUN_1000_2d70:
// 1000:2d70      a0 d2 89                 MOV AL,[0x89d2]
// 1000:2d73      24 07                    AND AL,0x7
// 1000:2d75      75 7e                    JNZ 0x1000:2df5
// 1000:2d77      c6 06 9c a2 00           MOV byte ptr [0xa29c],0x0
// 1000:2d7c      81 7d 08 10 27           CMP word ptr [DI + 0x8],0x2710
// 1000:2d81      77 11                    JA 0x1000:2d94
// 1000:2d83      83 7c 08 64              CMP word ptr [SI + 0x8],0x64
// 1000:2d87      76 0b                    JBE 0x1000:2d94
// 1000:2d89      83 6c 08 32              SUB word ptr [SI + 0x8],0x32
// 1000:2d8d      81 45 08 f4 01           ADD word ptr [DI + 0x8],0x1f4
// 1000:2d92      eb 2b                    JMP 0x1000:2dbf
// 1000:2d94  LAB_1000_2d94:
// 1000:2d94      81 7d 08 98 3a           CMP word ptr [DI + 0x8],0x3a98
// 1000:2d99      72 1f                    JC 0x1000:2dba
// 1000:2d9b      81 7c 08 20 4e           CMP word ptr [SI + 0x8],0x4e20
// 1000:2da0      73 18                    JNC 0x1000:2dba
// 1000:2da2      83 7c 08 19              CMP word ptr [SI + 0x8],0x19
// 1000:2da6      72 12                    JC 0x1000:2dba
// 1000:2da8      83 44 08 64              ADD word ptr [SI + 0x8],0x64
// 1000:2dac      81 6d 08 e8 03           SUB word ptr [DI + 0x8],0x3e8
// 1000:2db1      80 7c 07 63              CMP byte ptr [SI + 0x7],0x63
// 1000:2db5      77 03                    JA 0x1000:2dba
// 1000:2db7      fe 44 07                 INC byte ptr [SI + 0x7]
// 1000:2dba  LAB_1000_2dba:
// 1000:2dba      80 0e 9c a2 01           OR byte ptr [0xa29c],0x1
// 1000:2dbf  LAB_1000_2dbf:
// 1000:2dbf      80 7d 07 0a              CMP byte ptr [DI + 0x7],0xa
// 1000:2dc3      73 0f                    JNC 0x1000:2dd4
// 1000:2dc5      f6 44 07 ff              TEST byte ptr [SI + 0x7],0xff
// 1000:2dc9      74 09                    JZ 0x1000:2dd4
// 1000:2dcb      fe 4c 07                 DEC byte ptr [SI + 0x7]
// 1000:2dce      fe 45 07                 INC byte ptr [DI + 0x7]
// 1000:2dd1      eb 06                    JMP 0x1000:2dd9
// 1000:2dd4  LAB_1000_2dd4:
// 1000:2dd4      80 0e 9c a2 02           OR byte ptr [0xa29c],0x2
// 1000:2dd9  LAB_1000_2dd9:
// 1000:2dd9      f6 06 d2 89 08           TEST byte ptr [0x89d2],0x8
// 1000:2dde      75 1a                    JNZ 0x1000:2dfa
// 1000:2de0      80 7d 06 05              CMP byte ptr [DI + 0x6],0x5
// 1000:2de4      73 0f                    JNC 0x1000:2df5
// 1000:2de6      80 7c 06 00              CMP byte ptr [SI + 0x6],0x0
// 1000:2dea      74 09                    JZ 0x1000:2df5
// 1000:2dec      fe 4c 06                 DEC byte ptr [SI + 0x6]
// 1000:2def      fe 45 06                 INC byte ptr [DI + 0x6]
// 1000:2df2      eb 06                    JMP 0x1000:2dfa
// 1000:2df5  LAB_1000_2df5:
// 1000:2df5      80 0e 9c a2 04           OR byte ptr [0xa29c],0x4
// 1000:2dfa  LAB_1000_2dfa:
// 1000:2dfa      80 3e 9c a2 07           CMP byte ptr [0xa29c],0x7
// 1000:2dff      75 00                    JNZ 0x1000:2e01
// 1000:2e01  LAB_1000_2e01:
// 1000:2e01      c3                       RET

transfer_base_stock :: proc(ds: ^DS_Segment, base: ^[0x0E]u8, ship: ^Ship_Record) {
	frame := u8(ds.frame_count)
	if frame & 7 != 0 {
		ds.byte_a29c |= 4
		return
	}
	ds.byte_a29c = 0
	base_energy := u16(base[8]) | u16(base[9]) << 8
	if ship.energy <= 0x2710 && base_energy > 0x64 {
		base_energy, _ = intrinsics.overflow_sub(base_energy, u16(0x32))
		ship.energy, _ = intrinsics.overflow_add(ship.energy, u16(0x1F4))
	} else {
		if ship.energy >= 0x3A98 && base_energy < 0x4E20 && base_energy >= 0x19 {
			base_energy, _ = intrinsics.overflow_add(base_energy, u16(0x64))
			ship.energy, _ = intrinsics.overflow_sub(ship.energy, u16(0x3E8))
			if base[7] <= 0x63 {
				base[7] += 1
			}
		}
		ds.byte_a29c |= 1
	}
	base[8] = u8(base_energy)
	base[9] = u8(base_energy >> 8)

	if ship.torpedoes < 0x0A && base[7] != 0 {
		base[7] -= 1
		ship.torpedoes += 1
	} else {
		ds.byte_a29c |= 2
	}

	if frame & 8 == 0 {
		if ship.mines < 5 && base[6] != 0 {
			base[6] -= 1
			ship.mines += 1
		} else {
			ds.byte_a29c |= 4
		}
	}
}

// 1000:2c6d close_on_base.
// The name is inferred. The caller has DI on a ship, SI on a base of
// another team, and AX from a distance with shift 4. AX at or above
// 0x7D0 returns with carry clear and changes nothing.
//
// A flag byte at or below 0x0C drains base energy when AX is at most
// 0x3E8 and the flag byte is at least 2. The drain is (flags - 2)
// shifted left 3, then right once when AX is at least 0x12C and again
// at 0x1F4. A result with bit 15 set is stored as 0.
//
// A flag byte above 0x0C ORs bit 0 into ship byte 0x16 and into the
// base flag. AX at most 0x5DC also ORs bit 1. AX at most 0x2EE also
// ORs bit 2. AX below 0xFA then charges the ship. The charge is
// (0x12C - AX) shifted left once, and once more when the base state
// byte is not 4. A charge below 0x96 is stored as that amount.
// Otherwise the weapons cooldown becomes 0x10, the ship's side scores
// 0x3E8, base energy loses 0x64, and the charge is 0x1F4. Every path
// except the far return sets carry.

// @proc 1000:2c6d
// status: tested
// Odin: close_on_base
// 1000:2c6d  FUN_1000_2c6d:
// 1000:2c6d      3d d0 07                 CMP AX,0x7d0
// 1000:2c70      72 02                    JC 0x1000:2c74
// 1000:2c72      f8                       CLC
// 1000:2c73      c3                       RET
// 1000:2c74  LAB_1000_2c74:
// 1000:2c74      80 3d 0c                 CMP byte ptr [DI],0xc
// 1000:2c77      77 2f                    JA 0x1000:2ca8
// 1000:2c79      3d e8 03                 CMP AX,0x3e8
// 1000:2c7c      77 7a                    JA 0x1000:2cf8
// 1000:2c7e      8a 1d                    MOV BL,byte ptr [DI]
// 1000:2c80      32 ff                    XOR BH,BH
// 1000:2c82      83 eb 02                 SUB BX,0x2
// 1000:2c85      72 71                    JC 0x1000:2cf8
// 1000:2c87      d1 e3                    SHL BX,0x1
// 1000:2c89      d1 e3                    SHL BX,0x1
// 1000:2c8b      d1 e3                    SHL BX,0x1
// 1000:2c8d      3d 2c 01                 CMP AX,0x12c
// 1000:2c90      72 09                    JC 0x1000:2c9b
// 1000:2c92      d1 eb                    SHR BX,0x1
// 1000:2c94      3d f4 01                 CMP AX,0x1f4
// 1000:2c97      72 02                    JC 0x1000:2c9b
// 1000:2c99      d1 eb                    SHR BX,0x1
// 1000:2c9b  LAB_1000_2c9b:
// 1000:2c9b      29 5c 08                 SUB word ptr [SI + 0x8],BX
// 1000:2c9e      79 58                    JNS 0x1000:2cf8
// 1000:2ca0      c7 44 08 00 00           MOV word ptr [SI + 0x8],0x0
// 1000:2ca5      eb 51                    JMP 0x1000:2cf8
// 1000:2ca8  LAB_1000_2ca8:
// 1000:2ca8      80 4d 16 01              OR byte ptr [DI + 0x16],0x1
// 1000:2cac      80 0c 01                 OR byte ptr [SI],0x1
// 1000:2caf      3d dc 05                 CMP AX,0x5dc
// 1000:2cb2      77 44                    JA 0x1000:2cf8
// 1000:2cb4      80 0c 02                 OR byte ptr [SI],0x2
// 1000:2cb7      3d ee 02                 CMP AX,0x2ee
// 1000:2cba      77 3c                    JA 0x1000:2cf8
// 1000:2cbc      80 0c 04                 OR byte ptr [SI],0x4
// 1000:2cbf      3d fa 00                 CMP AX,0xfa
// 1000:2cc2      73 34                    JNC 0x1000:2cf8
// 1000:2cc4      bb 2c 01                 MOV BX,0x12c
// 1000:2cc7      2b d8                    SUB BX,AX
// 1000:2cc9      8b c3                    MOV AX,BX
// 1000:2ccb      d1 e0                    SHL AX,0x1
// 1000:2ccd      80 7c 0d 04              CMP byte ptr [SI + 0xd],0x4
// 1000:2cd1      74 02                    JZ 0x1000:2cd5
// 1000:2cd3      d1 e0                    SHL AX,0x1
// 1000:2cd5  LAB_1000_2cd5:
// 1000:2cd5      3d 96 00                 CMP AX,0x96
// 1000:2cd8      72 1b                    JC 0x1000:2cf5
// 1000:2cda      c6 45 15 10              MOV byte ptr [DI + 0x15],0x10
// 1000:2cde      8a 5d 17                 MOV BL,byte ptr [DI + 0x17]
// 1000:2ce1      b8 e8 03                 MOV AX,0x3e8
// 1000:2ce4      e8 ed 01                 CALL 0x1000:2ed4
// 1000:2ce7      b8 f4 01                 MOV AX,0x1f4
// 1000:2cea      83 6c 08 64              SUB word ptr [SI + 0x8],0x64
// 1000:2cee      79 05                    JNS 0x1000:2cf5
// 1000:2cf0      c7 44 08 00 00           MOV word ptr [SI + 0x8],0x0
// 1000:2cf5  LAB_1000_2cf5:
// 1000:2cf5      e8 83 f6                 CALL 0x1000:237b
// 1000:2cf8  LAB_1000_2cf8:
// 1000:2cf8      f9                       STC
// 1000:2cf9      c3                       RET

close_on_base :: proc(ds: ^DS_Segment, base: ^[0x0E]u8, ship: ^Ship_Record, ax: u16) -> bool {
	sub_energy :: proc(base: ^[0x0E]u8, amount: u16) {
		energy := u16(base[8]) | u16(base[9]) << 8
		next, _ := intrinsics.overflow_sub(energy, amount)
		if next & 0x8000 != 0 {
			next = 0
		}
		base[8] = u8(next)
		base[9] = u8(next >> 8)
	}

	if ax >= 0x7D0 {
		return false
	}
	if ship.flags <= 0x0C {
		if ax > 0x3E8 || ship.flags < 2 {
			return true
		}
		drain := shl_word(u16(ship.flags) - 2, 3)
		if ax >= 0x12C {
			drain = shr_word(drain, 1)
			if ax >= 0x1F4 {
				drain = shr_word(drain, 1)
			}
		}
		sub_energy(base, drain)
		return true
	}

	ship.byte_16 |= 1
	base[0] |= 1
	if ax > 0x5DC {
		return true
	}
	base[0] |= 2
	if ax > 0x2EE {
		return true
	}
	base[0] |= 4
	if ax >= 0xFA {
		return true
	}
	amount := shl_word(sub16(0x12C, ax), 1)
	if base[0x0D] != 4 {
		amount = shl_word(amount, 1)
	}
	if amount >= 0x96 {
		ship.weapons_cooldown = 0x10
		add_score_div100(ds, ship.own_side, 0x3E8)
		amount = 0x1F4
		sub_energy(base, 0x64)
	}
	add_scaled_charge(ship, amount)
	return true
}

// 1000:2cfa reach_base.
// The name is inferred. The caller has DI on a ship, SI on a base of
// the same team, and AX from a distance with shift 0. A ship whose
// alive bit is clear returns with carry clear.
//
// A base whose state byte is not 4 writes 0xC350 into the pending
// charge when AX is at most 0xFA, and returns with carry clear.
// A base in state 4 returns with carry clear when AX is above 0xA0,
// or when the formation word is nonzero and AX is above 0x5F.
//
// Otherwise flag bit 2 is set. A seek nibble of 4 becomes seek 0x80
// and counts as nibble 0 for the rest of this call. While flag bit 6
// is clear, AX below 0x3C stores impulse 0x11 when the impulse byte
// is 0. AX at or above 0x3C sets bit 6, and a seek nibble of 0 clears
// the impulse, stores seek 7, and copies own_side into fire_control.
// The success path then clears damage, clears bit 7 of the base flag,
// calls transfer_base_stock, and returns with carry set.

// @proc 1000:2cfa
// status: tested
// Odin: reach_base
// 1000:2cfa  FUN_1000_2cfa:
// 1000:2cfa      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:2cfd      74 6f                    JZ 0x1000:2d6e
// 1000:2cff      80 7c 0d 04              CMP byte ptr [SI + 0xd],0x4
// 1000:2d03      74 0d                    JZ 0x1000:2d12
// 1000:2d05      3d fa 00                 CMP AX,0xfa
// 1000:2d08      77 64                    JA 0x1000:2d6e
// 1000:2d0a      c7 45 0c 50 c3           MOV word ptr [DI + 0xc],0xc350
// 1000:2d0f      eb 5d                    JMP 0x1000:2d6e
// 1000:2d12  LAB_1000_2d12:
// 1000:2d12      3d a0 00                 CMP AX,0xa0
// 1000:2d15      77 57                    JA 0x1000:2d6e
// 1000:2d17      83 7d 32 00              CMP word ptr [DI + 0x32],0x0
// 1000:2d1b      74 05                    JZ 0x1000:2d22
// 1000:2d1d      3d 5f 00                 CMP AX,0x5f
// 1000:2d20      77 4c                    JA 0x1000:2d6e
// 1000:2d22  LAB_1000_2d22:
// 1000:2d22      80 0d 04                 OR byte ptr [DI],0x4
// 1000:2d25      8a 55 11                 MOV DL,byte ptr [DI + 0x11]
// 1000:2d28      80 e2 1f                 AND DL,0x1f
// 1000:2d2b      80 fa 04                 CMP DL,0x4
// 1000:2d2e      75 06                    JNZ 0x1000:2d36
// 1000:2d30      b2 00                    MOV DL,0x0
// 1000:2d32      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:2d36  LAB_1000_2d36:
// 1000:2d36      f6 05 40                 TEST byte ptr [DI],0x40
// 1000:2d39      75 27                    JNZ 0x1000:2d62
// 1000:2d3b      3d 3c 00                 CMP AX,0x3c
// 1000:2d3e      72 18                    JC 0x1000:2d58
// 1000:2d40      80 0d 40                 OR byte ptr [DI],0x40
// 1000:2d43      22 d2                    AND DL,DL
// 1000:2d45      75 1b                    JNZ 0x1000:2d62
// 1000:2d47      c6 45 0b 00              MOV byte ptr [DI + 0xb],0x0
// 1000:2d4b      c6 45 11 07              MOV byte ptr [DI + 0x11],0x7
// 1000:2d4f      8a 45 17                 MOV AL,byte ptr [DI + 0x17]
// 1000:2d52      88 45 2b                 MOV byte ptr [DI + 0x2b],AL
// 1000:2d55      eb 0b                    JMP 0x1000:2d62
// 1000:2d58  LAB_1000_2d58:
// 1000:2d58      f6 45 0b ff              TEST byte ptr [DI + 0xb],0xff
// 1000:2d5c      75 04                    JNZ 0x1000:2d62
// 1000:2d5e      c6 45 0b 11              MOV byte ptr [DI + 0xb],0x11
// 1000:2d62  LAB_1000_2d62:
// 1000:2d62      c6 45 0e 00              MOV byte ptr [DI + 0xe],0x0
// 1000:2d66      80 24 7f                 AND byte ptr [SI],0x7f
// 1000:2d69      e8 04 00                 CALL 0x1000:2d70
// 1000:2d6c      f9                       STC
// 1000:2d6d      c3                       RET
// 1000:2d6e  LAB_1000_2d6e:
// 1000:2d6e      f8                       CLC
// 1000:2d6f      c3                       RET

reach_base :: proc(ds: ^DS_Segment, base: ^[0x0E]u8, ship: ^Ship_Record, ax: u16) -> bool {
	if ship.flags & 0x80 == 0 {
		return false
	}
	if base[0x0D] != 4 {
		if ax > 0xFA {
			return false
		}
		ship.pending_charge = 0xC350
		return false
	}
	if ax > 0xA0 {
		return false
	}
	if ship.formation != 0 && ax > 0x5F {
		return false
	}
	ship.flags |= 4
	nibble := ship.seek & 0x1F
	if nibble == 4 {
		nibble = 0
		ship.seek = 0x80
	}
	if ship.flags & 0x40 == 0 {
		if ax < 0x3C {
			if ship.impulse == 0 {
				ship.impulse = 0x11
			}
		} else {
			ship.flags |= 0x40
			if nibble == 0 {
				ship.impulse = 0
				ship.seek = 7
				ship.fire_control = ship.own_side
			}
		}
	}
	ship.damage = 0
	base[0] &= 0x7F
	transfer_base_stock(ds, base, ship)
	return true
}

// 1000:30a4 scale_hit_charge.
// The name is inferred. SI is the ship whose flag byte indexes the
// 13 words at CS:30D2 and whose side is scored. DI receives the
// charge. The caller swaps the two ships and calls this twice.
//
// A flag byte above 0x0C returns. A zero table word returns. Otherwise
// the charge is isqrt of the low 16 bits of AX * 0x32, times that
// word, divided by AX. The high half of the first multiply is ignored.
// add_scaled_charge may shrink the amount, and the score uses the
// amount that was stored. AX of 0 reaches the divide, which faults on
// an 8086.

// @proc 1000:30a4
// status: tested
// Odin: scale_hit_charge
// 1000:30a4  FUN_1000_30a4:
// 1000:30a4      8a 1c                    MOV BL,byte ptr [SI]
// 1000:30a6      80 fb 0c                 CMP BL,0xc
// 1000:30a9      77 26                    JA 0x1000:30d1
// 1000:30ab      32 ff                    XOR BH,BH
// 1000:30ad      d1 e3                    SHL BX,0x1
// 1000:30af      2e 8b 8f d2 30           MOV CX,word ptr CS:[BX + 0x30d2]
// 1000:30b4      e3 1b                    JCXZ 0x1000:30d1
// 1000:30b6      52                       PUSH DX
// 1000:30b7      50                       PUSH AX
// 1000:30b8      50                       PUSH AX
// 1000:30b9      bb 32 00                 MOV BX,0x32
// 1000:30bc      f7 e3                    MUL BX
// 1000:30be      e8 af f3                 CALL 0x1000:2470
// 1000:30c1      f7 e1                    MUL CX
// 1000:30c3      5b                       POP BX
// 1000:30c4      f7 f3                    DIV BX
// 1000:30c6      e8 b2 f2                 CALL 0x1000:237b
// 1000:30c9      8a 5c 17                 MOV BL,byte ptr [SI + 0x17]
// 1000:30cc      e8 05 fe                 CALL 0x1000:2ed4
// 1000:30cf      58                       POP AX
// 1000:30d0      5a                       POP DX
// 1000:30d1  LAB_1000_30d1:
// 1000:30d1      c3                       RET

scale_hit_charge :: proc(m: ^Machine, source, target: ^Ship_Record, ax: u16) {
	if source.flags > 0x0C {
		return
	}
	at := 0x30D2 + int(source.flags) * 2
	cx := u16(m.cs[at]) | u16(m.cs[at + 1]) << 8
	if cx == 0 {
		return
	}
	low := u16(u32(ax) * 0x32)
	root := isqrt_xlat(m.cs[:m.cs_len], low)
	quot := u16((u32(root) * u32(cx)) / u32(ax))
	scored := add_scaled_charge(target, quot)
	ds := transmute(^DS_Segment)&m.ds
	add_score_div100(ds, source.own_side, scored)
}

// 1000:2e3d resolve_shot_hit.
// The name is inferred. SI is the ship that owns the shot and DI is
// the ship under it. The caller walks the 16 ships. When DI has flag
// bits 0x44 and the teams match, this returns before measuring.
//
// The distance is from the shot at SI+19 to DI, shift 2. A shot with
// bit 7 sets byte 0x16 bit 5 when that distance is at most 0x258.
// At most 0x1C2, the charge is 5 * (0x1EA - AX), or 7 times that gap
// plus 0x19 when shot bit 6 is set. A shot nibble below 4 then returns
// without charging.
//
// Any other shot sets byte 0x16 bit 1 when the teams differ and the
// distance is at most 0x258. At most 0x8C, the charge is the shot byte
// times 8 * (0xC8 - AX) + 0x96. A shot of at least 4 with flag bits
// 0x44 still set returns first. Otherwise that shot becomes 3 and the
// multiplier is 0x41. The score uses the amount add_scaled_charge stored.

// @proc 1000:2e3d
// status: tested
// Odin: resolve_shot_hit
// 1000:2e3d  FUN_1000_2e3d:
// 1000:2e3d      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:2e40      74 09                    JZ 0x1000:2e4b
// 1000:2e42      8a 45 18                 MOV AL,byte ptr [DI + 0x18]
// 1000:2e45      3a 44 18                 CMP AL,byte ptr [SI + 0x18]
// 1000:2e48      75 01                    JNZ 0x1000:2e4b
// 1000:2e4a      c3                       RET
// 1000:2e4b  LAB_1000_2e4b:
// 1000:2e4b      56                       PUSH SI
// 1000:2e4c      83 c6 19                 ADD SI,0x19
// 1000:2e4f      b1 02                    MOV CL,0x2
// 1000:2e51      e8 70 f5                 CALL 0x1000:23c4
// 1000:2e54      5e                       POP SI
// 1000:2e55      f6 44 19 80              TEST byte ptr [SI + 0x19],0x80
// 1000:2e59      74 31                    JZ 0x1000:2e8c
// 1000:2e5b      3d 58 02                 CMP AX,0x258
// 1000:2e5e      77 73                    JA 0x1000:2ed3
// 1000:2e60      80 4d 16 20              OR byte ptr [DI + 0x16],0x20
// 1000:2e64      3d c2 01                 CMP AX,0x1c2
// 1000:2e67      77 6a                    JA 0x1000:2ed3
// 1000:2e69      ba ea 01                 MOV DX,0x1ea
// 1000:2e6c      2b d0                    SUB DX,AX
// 1000:2e6e      8b c2                    MOV AX,DX
// 1000:2e70      d1 e0                    SHL AX,0x1
// 1000:2e72      03 d0                    ADD DX,AX
// 1000:2e74      03 d0                    ADD DX,AX
// 1000:2e76      f6 44 19 40              TEST byte ptr [SI + 0x19],0x40
// 1000:2e7a      74 05                    JZ 0x1000:2e81
// 1000:2e7c      03 d0                    ADD DX,AX
// 1000:2e7e      83 c2 19                 ADD DX,0x19
// 1000:2e81  LAB_1000_2e81:
// 1000:2e81      8a 44 19                 MOV AL,byte ptr [SI + 0x19]
// 1000:2e84      24 0f                    AND AL,0xf
// 1000:2e86      2c 04                    SUB AL,0x4
// 1000:2e88      78 49                    JS 0x1000:2ed3
// 1000:2e8a      eb 3c                    JMP 0x1000:2ec8
// 1000:2e8c  LAB_1000_2e8c:
// 1000:2e8c      3d 58 02                 CMP AX,0x258
// 1000:2e8f      77 42                    JA 0x1000:2ed3
// 1000:2e91      8a 55 18                 MOV DL,byte ptr [DI + 0x18]
// 1000:2e94      3a 54 18                 CMP DL,byte ptr [SI + 0x18]
// 1000:2e97      74 04                    JZ 0x1000:2e9d
// 1000:2e99      80 4d 16 02              OR byte ptr [DI + 0x16],0x2
// 1000:2e9d  LAB_1000_2e9d:
// 1000:2e9d      3d 8c 00                 CMP AX,0x8c
// 1000:2ea0      77 31                    JA 0x1000:2ed3
// 1000:2ea2      ba c8 00                 MOV DX,0xc8
// 1000:2ea5      2b d0                    SUB DX,AX
// 1000:2ea7      d1 e2                    SHL DX,0x1
// 1000:2ea9      d1 e2                    SHL DX,0x1
// 1000:2eab      d1 e2                    SHL DX,0x1
// 1000:2ead      81 c2 96 00              ADD DX,0x96
// 1000:2eb1      8a 44 19                 MOV AL,byte ptr [SI + 0x19]
// 1000:2eb4      3c 04                    CMP AL,0x4
// 1000:2eb6      72 0c                    JC 0x1000:2ec4
// 1000:2eb8      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:2ebb      75 16                    JNZ 0x1000:2ed3
// 1000:2ebd      c6 44 19 03              MOV byte ptr [SI + 0x19],0x3
// 1000:2ec1      ba 41 00                 MOV DX,0x41
// 1000:2ec4  LAB_1000_2ec4:
// 1000:2ec4      f7 e2                    MUL DX
// 1000:2ec6      8b d0                    MOV DX,AX
// 1000:2ec8  LAB_1000_2ec8:
// 1000:2ec8      8b c2                    MOV AX,DX
// 1000:2eca      e8 ae f4                 CALL 0x1000:237b
// 1000:2ecd      8a 5c 17                 MOV BL,byte ptr [SI + 0x17]
// 1000:2ed0      e8 01 00                 CALL 0x1000:2ed4
// 1000:2ed3  LAB_1000_2ed3:
// 1000:2ed3      c3                       RET

resolve_shot_hit :: proc(m: ^Machine, si, di: u16) {
	charge_and_score :: proc(ds: ^DS_Segment, shooter, target: ^Ship_Record, amount: u16) {
		scored := add_scaled_charge(target, amount)
		add_score_div100(ds, shooter.own_side, scored)
	}

	shooter := transmute(^Ship_Record)&m.ds[si]
	target := transmute(^Ship_Record)&m.ds[di]
	if target.flags & 0x44 != 0 && target.team == shooter.team {
		return
	}
	ax, _ := distance_if_same_plane(m, add16(si, 0x19), di, 2)
	ds := transmute(^DS_Segment)&m.ds
	if shooter.shot & 0x80 != 0 {
		if ax > 0x258 {
			return
		}
		target.byte_16 |= 0x20
		if ax > 0x1C2 {
			return
		}
		gap := sub16(0x1EA, ax)
		doubled := shl_word(gap, 1)
		damage := add16(add16(gap, doubled), doubled)
		if shooter.shot & 0x40 != 0 {
			damage = add16(add16(damage, doubled), 0x19)
		}
		if shooter.shot & 0x0F < 4 {
			return
		}
		charge_and_score(ds, shooter, target, damage)
		return
	}

	if ax > 0x258 {
		return
	}
	if target.team != shooter.team {
		target.byte_16 |= 2
	}
	if ax > 0x8C {
		return
	}
	gap := sub16(0xC8, ax)
	damage := add16(shl_word(gap, 3), 0x96)
	shot := shooter.shot
	if shot >= 4 {
		if target.flags & 0x44 != 0 {
			return
		}
		shooter.shot = 3
		damage = 0x41
	}
	product := u16(u32(shot) * u32(damage))
	charge_and_score(ds, shooter, target, product)
}

// 1000:3109 sweep_mines.
// The name is inferred. DI is one ship. team_tag starts at 0, and each
// of the four mine sides advances it. A side has 20 slots of 8 bytes
// at DS:904C.
//
// An empty slot, a dead ship, or a distance of at least 0x258 calls
// decay_impulse and moves on. A same-team mine at most 0x64 can be
// picked up when the owner side matches, byte 0x2A is nonzero, get-mine
// bit 0 is set, and the ship holds fewer than 5. Holding 5 clears
// get-mine. Those paths skip decay_impulse.
//
// A different team sets byte 0x16 bit 2. At most 0x104 the lifetime is
// clamped to 2. Lifetime 1 with flag bits 0x44 clear decrements byte
// 0x2A, and a result with bit 7 set stores 0 and charges 0x1388. The
// impulse nibble, or 0x14 when that nibble is above 10, is shifted left
// 6 and added to 0xC8. That amount is charged too. Both scores use the
// mine's owner side and the amount add_scaled_charge stored. Then
// decay_impulse runs.

// @proc 1000:3109
// status: tested
// Odin: sweep_mines
// 1000:3109  FUN_1000_3109:
// 1000:3109      c6 06 82 a2 00           MOV byte ptr [0xa282],0x0
// 1000:310e      be 4c 90                 MOV SI,0x904c
// 1000:3111  LAB_1000_3111:
// 1000:3111      56                       PUSH SI
// 1000:3112      b9 14 00                 MOV CX,0x14
// 1000:3115  LAB_1000_3115:
// 1000:3115      51                       PUSH CX
// 1000:3116      80 3c 00                 CMP byte ptr [SI],0x0
// 1000:3119      74 0f                    JZ 0x1000:312a
// 1000:311b      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:311e      74 0a                    JZ 0x1000:312a
// 1000:3120      b1 02                    MOV CL,0x2
// 1000:3122      e8 9f f2                 CALL 0x1000:23c4
// 1000:3125      3d 58 02                 CMP AX,0x258
// 1000:3128      72 03                    JC 0x1000:312d
// 1000:312a  LAB_1000_312a:
// 1000:312a      e9 83 00                 JMP 0x1000:31b0
// 1000:312d  LAB_1000_312d:
// 1000:312d      8a 5c 07                 MOV BL,byte ptr [SI + 0x7]
// 1000:3130      3a 5d 18                 CMP BL,byte ptr [DI + 0x18]
// 1000:3133      75 2d                    JNZ 0x1000:3162
// 1000:3135      3d 64 00                 CMP AX,0x64
// 1000:3138      77 79                    JA 0x1000:31b3
// 1000:313a      8a 5c 06                 MOV BL,byte ptr [SI + 0x6]
// 1000:313d      3a 5d 17                 CMP BL,byte ptr [DI + 0x17]
// 1000:3140      75 71                    JNZ 0x1000:31b3
// 1000:3142      80 7d 2a 00              CMP byte ptr [DI + 0x2a],0x0
// 1000:3146      74 6b                    JZ 0x1000:31b3
// 1000:3148      f6 45 22 01              TEST byte ptr [DI + 0x22],0x1
// 1000:314c      74 65                    JZ 0x1000:31b3
// 1000:314e      80 7d 06 05              CMP byte ptr [DI + 0x6],0x5
// 1000:3152      72 06                    JC 0x1000:315a
// 1000:3154      c6 45 22 00              MOV byte ptr [DI + 0x22],0x0
// 1000:3158      eb 59                    JMP 0x1000:31b3
// 1000:315a  LAB_1000_315a:
// 1000:315a      c6 04 00                 MOV byte ptr [SI],0x0
// 1000:315d      fe 45 06                 INC byte ptr [DI + 0x6]
// 1000:3160      eb 51                    JMP 0x1000:31b3
// 1000:3162  LAB_1000_3162:
// 1000:3162      80 4d 16 04              OR byte ptr [DI + 0x16],0x4
// 1000:3166      3d 04 01                 CMP AX,0x104
// 1000:3169      77 45                    JA 0x1000:31b0
// 1000:316b      80 3c 02                 CMP byte ptr [SI],0x2
// 1000:316e      76 03                    JBE 0x1000:3173
// 1000:3170      c6 04 02                 MOV byte ptr [SI],0x2
// 1000:3173  LAB_1000_3173:
// 1000:3173      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:3176      75 1a                    JNZ 0x1000:3192
// 1000:3178      80 3c 01                 CMP byte ptr [SI],0x1
// 1000:317b      75 15                    JNZ 0x1000:3192
// 1000:317d      fe 4d 2a                 DEC byte ptr [DI + 0x2a]
// 1000:3180      79 10                    JNS 0x1000:3192
// 1000:3182      c6 45 2a 00              MOV byte ptr [DI + 0x2a],0x0
// 1000:3186      b8 88 13                 MOV AX,0x1388
// 1000:3189      e8 ef f1                 CALL 0x1000:237b
// 1000:318c      8a 5c 06                 MOV BL,byte ptr [SI + 0x6]
// 1000:318f      e8 42 fd                 CALL 0x1000:2ed4
// 1000:3192  LAB_1000_3192:
// 1000:3192      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:3195      25 0f 00                 AND AX,0xf
// 1000:3198      3d 0a 00                 CMP AX,0xa
// 1000:319b      76 03                    JBE 0x1000:31a0
// 1000:319d      b8 14 00                 MOV AX,0x14
// 1000:31a0  LAB_1000_31a0:
// 1000:31a0      b1 06                    MOV CL,0x6
// 1000:31a2      d3 e0                    SHL AX,CL
// 1000:31a4      05 c8 00                 ADD AX,0xc8
// 1000:31a7      e8 d1 f1                 CALL 0x1000:237b
// 1000:31aa      8a 5c 06                 MOV BL,byte ptr [SI + 0x6]
// 1000:31ad      e8 24 fd                 CALL 0x1000:2ed4
// 1000:31b0  LAB_1000_31b0:
// 1000:31b0      e8 1e 00                 CALL 0x1000:31d1
// 1000:31b3  LAB_1000_31b3:
// 1000:31b3      83 c6 08                 ADD SI,0x8
// 1000:31b6      59                       POP CX
// 1000:31b7      49                       DEC CX
// 1000:31b8      74 03                    JZ 0x1000:31bd
// 1000:31ba      e9 58 ff                 JMP 0x1000:3115
// 1000:31bd  LAB_1000_31bd:
// 1000:31bd      5e                       POP SI
// 1000:31be      81 c6 a0 00              ADD SI,0xa0
// 1000:31c2      fe 06 82 a2              INC byte ptr [0xa282]
// 1000:31c6      80 3e 82 a2 04           CMP byte ptr [0xa282],0x4
// 1000:31cb      73 03                    JNC 0x1000:31d0
// 1000:31cd      e9 41 ff                 JMP 0x1000:3111
// 1000:31d0  LAB_1000_31d0:
// 1000:31d0      c3                       RET

sweep_mines :: proc(m: ^Machine, di: u16) {
	charge_owner :: proc(ds: ^DS_Segment, ship: ^Ship_Record, owner: u8, amount: u16) {
		scored := add_scaled_charge(ship, amount)
		add_score_div100(ds, owner, scored)
	}

	ds := transmute(^DS_Segment)&m.ds
	ship := transmute(^Ship_Record)&m.ds[di]
	ds.team_tag = 0
	mines_base := int(offset_of(DS_Segment, mines))
	for side in 0 ..< 4 {
		for slot in 0 ..< 20 {
			mine := &ds.mines[side][slot]
			if mine[0] == 0 || ship.flags & 0x80 == 0 {
				decay_impulse(ship)
				continue
			}
			mine_at := u16(mines_base + side * 0xA0 + slot * 8)
			ax, _ := distance_if_same_plane(m, mine_at, di, 2)
			if ax >= 0x258 {
				decay_impulse(ship)
				continue
			}
			if mine[7] == ship.team {
				if ax <= 0x64 && mine[6] == ship.own_side && ship.byte_2a != 0 && ship.get_mine & 1 != 0 {
					if ship.mines >= 5 {
						ship.get_mine = 0
					} else {
						mine[0] = 0
						ship.mines += 1
					}
				}
				continue
			}
			ship.byte_16 |= 4
			if ax > 0x104 {
				decay_impulse(ship)
				continue
			}
			if mine[0] > 2 {
				mine[0] = 2
			}
			if ship.flags & 0x44 == 0 && mine[0] == 1 {
				next, _ := intrinsics.overflow_sub(ship.byte_2a, 1)
				ship.byte_2a = next
				if next & 0x80 != 0 {
					ship.byte_2a = 0
					charge_owner(ds, ship, mine[6], 0x1388)
				}
			}
			nibble := u16(ship.impulse & 0x0F)
			if nibble > 10 {
				nibble = 0x14
			}
			amount := add16(shl_word(nibble, 6), 0xC8)
			charge_owner(ds, ship, mine[6], amount)
			decay_impulse(ship)
		}
		ds.team_tag += 1
	}
}

// 1000:2a26 range_heading.
// The name is inferred. SI and DI are two records with the usual X, Y,
// and plane bytes. Different planes return AX 0xFFFF and leave the
// scratch words alone. The 8086 also leaves CX alone on that path; this
// port returns CX 0.
//
// Otherwise the short X and Y deltas land in delta_x and delta_y, and
// their absolute values in abs_delta_x and abs_delta_y. The heading
// nibble in CH comes from (10 * abs_delta_y) / abs_delta_x and from the
// sign bits of the short deltas. Abs X of 0, a quotient of at least
// 0x32, or a product that does not fit in 16 bits while abs X is below
// 10, uses only the Y sign: 8 when that sign is clear and 0 when it is
// set. CL counts how far the larger absolute delta is shifted until its
// high byte is 0. distance_if_same_plane then runs at that shift, and
// CL gains one each time the distance is 0xFFFF. AX is the distance
// that fit. CX is CH in the high byte and CL in the low byte.

// @proc 1000:2a26
// status: tested
// Odin: range_heading
// 1000:2a26  FUN_1000_2a26:
// 1000:2a26      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:2a29      3a 45 05                 CMP AL,byte ptr [DI + 0x5]
// 1000:2a2c      74 04                    JZ 0x1000:2a32
// 1000:2a2e      b8 ff ff                 MOV AX,0xffff
// 1000:2a31      c3                       RET
// 1000:2a32  LAB_1000_2a32:
// 1000:2a32      8b 5c 01                 MOV BX,word ptr [SI + 0x1]
// 1000:2a35      2b 5d 01                 SUB BX,word ptr [DI + 0x1]
// 1000:2a38      e8 fb 00                 CALL 0x1000:2b36
// 1000:2a3b      89 1e 83 a2              MOV word ptr [0xa283],BX
// 1000:2a3f      8b 5c 03                 MOV BX,word ptr [SI + 0x3]
// 1000:2a42      2b 5d 03                 SUB BX,word ptr [DI + 0x3]
// 1000:2a45      e8 ee 00                 CALL 0x1000:2b36
// 1000:2a48      89 1e 85 a2              MOV word ptr [0xa285],BX
// 1000:2a4c      e8 03 01                 CALL 0x1000:2b52
// 1000:2a4f      89 1e 89 a2              MOV word ptr [0xa289],BX
// 1000:2a53      b8 0a 00                 MOV AX,0xa
// 1000:2a56      f7 e3                    MUL BX
// 1000:2a58      8b 1e 83 a2              MOV BX,word ptr [0xa283]
// 1000:2a5c      e8 f3 00                 CALL 0x1000:2b52
// 1000:2a5f      89 1e 87 a2              MOV word ptr [0xa287],BX
// 1000:2a63      85 db                    TEST BX,BX
// 1000:2a65      75 0f                    JNZ 0x1000:2a76
// 1000:2a67  LAB_1000_2a67:
// 1000:2a67      b5 00                    MOV CH,0x0
// 1000:2a69      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2a6f      75 02                    JNZ 0x1000:2a73
// 1000:2a71      b5 08                    MOV CH,0x8
// 1000:2a73  LAB_1000_2a73:
// 1000:2a73      e9 9b 00                 JMP 0x1000:2b11
// 1000:2a76  LAB_1000_2a76:
// 1000:2a76      83 fa 00                 CMP DX,0x0
// 1000:2a79      74 05                    JZ 0x1000:2a80
// 1000:2a7b      83 fb 0a                 CMP BX,0xa
// 1000:2a7e      72 e7                    JC 0x1000:2a67
// 1000:2a80  LAB_1000_2a80:
// 1000:2a80      f7 f3                    DIV BX
// 1000:2a82      3d 02 00                 CMP AX,0x2
// 1000:2a85      77 0e                    JA 0x1000:2a95
// 1000:2a87      f7 06 83 a2 00 80        TEST word ptr [0xa283],0x8000
// 1000:2a8d      b5 04                    MOV CH,0x4
// 1000:2a8f      75 02                    JNZ 0x1000:2a93
// 1000:2a91      b5 0c                    MOV CH,0xc
// 1000:2a93  LAB_1000_2a93:
// 1000:2a93      eb 7c                    JMP 0x1000:2b11
// 1000:2a95  LAB_1000_2a95:
// 1000:2a95      3d 07 00                 CMP AX,0x7
// 1000:2a98      77 24                    JA 0x1000:2abe
// 1000:2a9a      f7 06 83 a2 00 80        TEST word ptr [0xa283],0x8000
// 1000:2aa0      75 0e                    JNZ 0x1000:2ab0
// 1000:2aa2      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2aa8      b5 0d                    MOV CH,0xd
// 1000:2aaa      75 10                    JNZ 0x1000:2abc
// 1000:2aac      b5 0b                    MOV CH,0xb
// 1000:2aae      eb 0c                    JMP 0x1000:2abc
// 1000:2ab0  LAB_1000_2ab0:
// 1000:2ab0      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2ab6      b5 03                    MOV CH,0x3
// 1000:2ab8      75 02                    JNZ 0x1000:2abc
// 1000:2aba      b5 05                    MOV CH,0x5
// 1000:2abc  LAB_1000_2abc:
// 1000:2abc      eb 53                    JMP 0x1000:2b11
// 1000:2abe  LAB_1000_2abe:
// 1000:2abe      3d 0f 00                 CMP AX,0xf
// 1000:2ac1      77 24                    JA 0x1000:2ae7
// 1000:2ac3      f7 06 83 a2 00 80        TEST word ptr [0xa283],0x8000
// 1000:2ac9      75 0e                    JNZ 0x1000:2ad9
// 1000:2acb      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2ad1      b5 0e                    MOV CH,0xe
// 1000:2ad3      75 10                    JNZ 0x1000:2ae5
// 1000:2ad5      b5 0a                    MOV CH,0xa
// 1000:2ad7      eb 0c                    JMP 0x1000:2ae5
// 1000:2ad9  LAB_1000_2ad9:
// 1000:2ad9      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2adf      b5 02                    MOV CH,0x2
// 1000:2ae1      75 02                    JNZ 0x1000:2ae5
// 1000:2ae3      b5 06                    MOV CH,0x6
// 1000:2ae5  LAB_1000_2ae5:
// 1000:2ae5      eb 2a                    JMP 0x1000:2b11
// 1000:2ae7  LAB_1000_2ae7:
// 1000:2ae7      3d 32 00                 CMP AX,0x32
// 1000:2aea      72 03                    JC 0x1000:2aef
// 1000:2aec      e9 78 ff                 JMP 0x1000:2a67
// 1000:2aef  LAB_1000_2aef:
// 1000:2aef      f7 06 83 a2 00 80        TEST word ptr [0xa283],0x8000
// 1000:2af5      75 0e                    JNZ 0x1000:2b05
// 1000:2af7      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2afd      b5 0f                    MOV CH,0xf
// 1000:2aff      75 10                    JNZ 0x1000:2b11
// 1000:2b01      b5 09                    MOV CH,0x9
// 1000:2b03      eb 0c                    JMP 0x1000:2b11
// 1000:2b05  LAB_1000_2b05:
// 1000:2b05      f7 06 85 a2 00 80        TEST word ptr [0xa285],0x8000
// 1000:2b0b      b5 01                    MOV CH,0x1
// 1000:2b0d      75 02                    JNZ 0x1000:2b11
// 1000:2b0f      b5 07                    MOV CH,0x7
// 1000:2b11  LAB_1000_2b11:
// 1000:2b11      b1 00                    MOV CL,0x0
// 1000:2b13      a1 87 a2                 MOV AX,[0xa287]
// 1000:2b16      3b 06 89 a2              CMP AX,word ptr [0xa289]
// 1000:2b1a      77 03                    JA 0x1000:2b1f
// 1000:2b1c      a1 89 a2                 MOV AX,[0xa289]
// 1000:2b1f  LAB_1000_2b1f:
// 1000:2b1f      84 e4                    TEST AH,AH
// 1000:2b21      74 06                    JZ 0x1000:2b29
// 1000:2b23      fe c1                    INC CL
// 1000:2b25      d1 e8                    SHR AX,0x1
// 1000:2b27      eb f6                    JMP 0x1000:2b1f
// 1000:2b29  LAB_1000_2b29:
// 1000:2b29      e8 ee f8                 CALL 0x1000:241a
// 1000:2b2c      3d ff ff                 CMP AX,0xffff
// 1000:2b2f      75 04                    JNZ 0x1000:2b35
// 1000:2b31      fe c1                    INC CL
// 1000:2b33      eb f4                    JMP 0x1000:2b29
// 1000:2b35  LAB_1000_2b35:
// 1000:2b35      c3                       RET

range_heading :: proc(m: ^Machine, si, di: u16) -> (ax, cx: u16) {
	quadrant :: proc(x_neg, y_neg: bool, x_pos_y_pos, x_pos_y_neg, x_neg_y_pos, x_neg_y_neg: u8) -> u8 {
		if !x_neg {
			if y_neg {
				return x_pos_y_neg
			}
			return x_pos_y_pos
		}
		if y_neg {
			return x_neg_y_neg
		}
		return x_neg_y_pos
	}

	ds := transmute(^DS_Segment)&m.ds
	if read_u8(&m.ds, add16(si, 5)) != read_u8(&m.ds, add16(di, 5)) {
		return 0xFFFF, 0
	}
	dx := sub16(read_u16(&m.ds, add16(si, 1)), read_u16(&m.ds, add16(di, 1)))
	dy := sub16(read_u16(&m.ds, add16(si, 3)), read_u16(&m.ds, add16(di, 3)))
	ds.delta_x = short_delta(dx)
	ds.delta_y = short_delta(dy)
	ds.abs_delta_y = abs_word(ds.delta_y)
	product := u32(ds.abs_delta_y) * 10
	ds.abs_delta_x = abs_word(ds.delta_x)

	ch: u8
	if ds.abs_delta_x == 0 || (product > 0xFFFF && ds.abs_delta_x < 10) {
		ch = 8
		if ds.delta_y & 0x8000 != 0 {
			ch = 0
		}
	} else {
		quot := u16(product / u32(ds.abs_delta_x))
		x_neg := ds.delta_x & 0x8000 != 0
		y_neg := ds.delta_y & 0x8000 != 0
		if quot <= 2 {
			ch = 4
			if !x_neg {
				ch = 0x0C
			}
		} else if quot <= 7 {
			ch = quadrant(x_neg, y_neg, 0x0B, 0x0D, 0x05, 0x03)
		} else if quot <= 0x0F {
			ch = quadrant(x_neg, y_neg, 0x0A, 0x0E, 0x06, 0x02)
		} else if quot >= 0x32 {
			ch = 8
			if y_neg {
				ch = 0
			}
		} else {
			ch = quadrant(x_neg, y_neg, 0x09, 0x0F, 0x07, 0x01)
		}
	}

	span := ds.abs_delta_x
	if span <= ds.abs_delta_y {
		span = ds.abs_delta_y
	}
	cl: u8 = 0
	for span > 0xFF {
		cl += 1
		span >>= 1
	}
	for {
		dist, _ := distance_if_same_plane(m, si, di, cl)
		if dist != 0xFFFF {
			return dist, u16(ch) << 8 | u16(cl)
		}
		cl += 1
	}
}

// 1000:3fb3 seek_in_range.
// The name is inferred. SI is the ship. DI is the other record. BX is
// the distance limit. range_heading fills AX and CX before the compare.
// AX above BX jumps to the RET at 1000:3fd0 and writes nothing. Equal
// and below store AX in the seek-distance word, then fall into
// store_desired_heading with CH. MOV BX,AX on the way is unused.
// A different plane makes range_heading return AX 0xFFFF, so the store
// runs only when BX is 0xFFFF. This port then passes CH 0.

// @proc 1000:3fb3
// status: tested
// Odin: seek_in_range
// 1000:3fb3  FUN_1000_3fb3:
// 1000:3fb3      53                       PUSH BX
// 1000:3fb4      e8 6f ea                 CALL 0x1000:2a26
// 1000:3fb7      5b                       POP BX
// 1000:3fb8      3b c3                    CMP AX,BX
// 1000:3fba      77 14                    JA 0x1000:3fd0
// 1000:3fbc      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3fbf      8b d8                    MOV BX,AX
// falls into 1000:3fc1. The JA lands on its RET at 1000:3fd0.

seek_in_range :: proc(m: ^Machine, si, di, bx: u16) {
	ax, cx := range_heading(m, si, di)
	if ax > bx {
		return
	}
	ship := transmute(^Ship_Record)&m.ds[si]
	ship.seek_distance = ax
	store_desired_heading(ship, u8(cx >> 8))
}

// 1000:3f6a paced_seek.
// The name is inferred. SI is the ship. DI is the other record. BX is
// the distance limit. range_heading fills AX and CX before the compare.
// AX at or above BX returns at 1000:3fb2 and writes nothing. Below that,
// AX is stored as the seek distance. AX above 0xC8 skips the impulse
// block, so warp and the impulse byte stay. At 0xC8 and below, warp is
// cleared and the desired impulse nibble steps down from 5. Each JA is
// strict: 0x96 stays 5, and 0x96, 0x6E, 0x55, 0x3C, and 0x28 each take
// the decrement. XOR AH,AH then leaves only the low byte in AX. CH is
// masked to a nibble. The heading is stored when that AX is above 10.
// After the impulse path, distances 0 through 10 keep the old heading.
// A miss leaves BX as the limit. A hit stores that distance in BX, and
// the impulse block does not change it again. The next planet is paced
// against the word this call returns.

// @proc 1000:3f6a
// status: tested
// Odin: paced_seek
// 1000:3f6a  FUN_1000_3f6a:
// 1000:3f6a      53                       PUSH BX
// 1000:3f6b      e8 b8 ea                 CALL 0x1000:2a26
// 1000:3f6e      5b                       POP BX
// 1000:3f6f      3b c3                    CMP AX,BX
// 1000:3f71      73 3f                    JNC 0x1000:3fb2
// 1000:3f73      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3f76      8b d8                    MOV BX,AX
// 1000:3f78      3d c8 00                 CMP AX,0xc8
// 1000:3f7b      77 2d                    JA 0x1000:3faa
// 1000:3f7d      c6 44 14 00              MOV byte ptr [SI + 0x14],0x0
// 1000:3f81      b4 05                    MOV AH,0x5
// 1000:3f83      3c 96                    CMP AL,0x96
// 1000:3f85      77 1a                    JA 0x1000:3fa1
// 1000:3f87      fe cc                    DEC AH
// 1000:3f89      3c 6e                    CMP AL,0x6e
// 1000:3f8b      77 14                    JA 0x1000:3fa1
// 1000:3f8d      fe cc                    DEC AH
// 1000:3f8f      3c 55                    CMP AL,0x55
// 1000:3f91      77 0e                    JA 0x1000:3fa1
// 1000:3f93      fe cc                    DEC AH
// 1000:3f95      3c 3c                    CMP AL,0x3c
// 1000:3f97      77 08                    JA 0x1000:3fa1
// 1000:3f99      fe cc                    DEC AH
// 1000:3f9b      3c 28                    CMP AL,0x28
// 1000:3f9d      77 02                    JA 0x1000:3fa1
// 1000:3f9f      fe cc                    DEC AH
// 1000:3fa1  LAB_1000_3fa1:
// 1000:3fa1      80 64 0b f0              AND byte ptr [SI + 0xb],0xf0
// 1000:3fa5      08 64 0b                 OR byte ptr [SI + 0xb],AH
// 1000:3fa8      32 e4                    XOR AH,AH
// 1000:3faa  LAB_1000_3faa:
// 1000:3faa      80 e5 0f                 AND CH,0xf
// 1000:3fad      3d 0a 00                 CMP AX,0xa
// 1000:3fb0      77 0f                    JA 0x1000:3fc1
// 1000:3fb2  LAB_1000_3fb2:
// 1000:3fb2      c3                       RET
// JA at 3fb0 falls into 1000:3fc1 store_desired_heading.

paced_seek :: proc(m: ^Machine, si, di, bx: u16) -> u16 {
	ax, cx := range_heading(m, si, di)
	if ax >= bx {
		return bx
	}
	distance := ax
	ship := transmute(^Ship_Record)&m.ds[si]
	ship.seek_distance = distance
	ch := u8(cx >> 8) & 0x0F
	if distance <= 0xC8 {
		ship.warp = 0
		nibble: u8 = 5
		al := u8(distance)
		for bound in ([]u8{0x96, 0x6E, 0x55, 0x3C, 0x28}) {
			if al > bound {
				break
			}
			nibble -= 1
		}
		ship.impulse = (ship.impulse & 0xF0) | nibble
		ax = u16(al)
	}
	if ax > 0x0A {
		store_desired_heading(ship, ch)
	}
	return distance
}

// 1000:30ec sweep_ship_mines.
// The name is inferred. Two loops of 4 walk the 16 ships at DS:8C64.
// A ship whose flag bit 7 is set is passed to sweep_mines. A clear bit
// skips that ship. DI advances by 0x3B either way.

// @proc 1000:30ec
// status: tested
// Odin: sweep_ship_mines
// 1000:30ec  FUN_1000_30ec:
// 1000:30ec      b9 04 00                 MOV CX,0x4
// 1000:30ef      bf 64 8c                 MOV DI,0x8c64
// 1000:30f2  LAB_1000_30f2:
// 1000:30f2      51                       PUSH CX
// 1000:30f3      b9 04 00                 MOV CX,0x4
// 1000:30f6  LAB_1000_30f6:
// 1000:30f6      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:30f9      74 05                    JZ 0x1000:3100
// 1000:30fb      51                       PUSH CX
// 1000:30fc      e8 0a 00                 CALL 0x1000:3109
// 1000:30ff      59                       POP CX
// 1000:3100  LAB_1000_3100:
// 1000:3100      83 c7 3b                 ADD DI,0x3b
// 1000:3103      e2 f1                    LOOP 0x1000:30f6
// 1000:3105      59                       POP CX
// 1000:3106      e2 ea                    LOOP 0x1000:30f2
// 1000:3108      c3                       RET

sweep_ship_mines :: proc(m: ^Machine) {
	di := u16(offset_of(DS_Segment, ships))
	for _ in 0 ..< 4 {
		for _ in 0 ..< 4 {
			if read_u8(&m.ds, di) & 0x80 != 0 {
				sweep_mines(m, di)
			}
			di = add16(di, 0x3B)
		}
	}
}

// 1000:2e02 walk_shots.
// The name is inferred. SI walks the 16 ships at DS:8C64. A shot byte of
// 0 skips that ship. Otherwise DI walks the same 16. A target whose flag
// bit 7 is clear is skipped, and so is the shooter itself. A target with
// a nonzero byte 0x34 and the shooter's team is skipped. Every other
// target is passed to resolve_shot_hit. A shot that changes during the
// inner walk is what the later targets see.

// @proc 1000:2e02
// status: tested
// Odin: walk_shots
// 1000:2e02  FUN_1000_2e02:
// 1000:2e02      be 64 8c                 MOV SI,0x8c64
// 1000:2e05      b9 10 00                 MOV CX,0x10
// 1000:2e08  LAB_1000_2e08:
// 1000:2e08      f6 44 19 ff              TEST byte ptr [SI + 0x19],0xff
// 1000:2e0c      74 29                    JZ 0x1000:2e37
// 1000:2e0e      bf 64 8c                 MOV DI,0x8c64
// 1000:2e11      51                       PUSH CX
// 1000:2e12      b9 10 00                 MOV CX,0x10
// 1000:2e15  LAB_1000_2e15:
// 1000:2e15      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:2e18      74 17                    JZ 0x1000:2e31
// 1000:2e1a      3b f7                    CMP SI,DI
// 1000:2e1c      74 13                    JZ 0x1000:2e31
// 1000:2e1e      80 7d 34 00              CMP byte ptr [DI + 0x34],0x0
// 1000:2e22      74 08                    JZ 0x1000:2e2c
// 1000:2e24      8a 45 18                 MOV AL,byte ptr [DI + 0x18]
// 1000:2e27      3a 44 18                 CMP AL,byte ptr [SI + 0x18]
// 1000:2e2a      74 05                    JZ 0x1000:2e31
// 1000:2e2c  LAB_1000_2e2c:
// 1000:2e2c      51                       PUSH CX
// 1000:2e2d      e8 0d 00                 CALL 0x1000:2e3d
// 1000:2e30      59                       POP CX
// 1000:2e31  LAB_1000_2e31:
// 1000:2e31      83 c7 3b                 ADD DI,0x3b
// 1000:2e34      e2 df                    LOOP 0x1000:2e15
// 1000:2e36      59                       POP CX
// 1000:2e37  LAB_1000_2e37:
// 1000:2e37      83 c6 3b                 ADD SI,0x3b
// 1000:2e3a      e2 cc                    LOOP 0x1000:2e08
// 1000:2e3c      c3                       RET

walk_shots :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	base := u16(offset_of(DS_Segment, ships))
	si := base
	for from in 0 ..< 0x10 {
		shooter := &ds.ships[from / 4][from % 4]
		if shooter.shot != 0 {
			di := base
			for to in 0 ..< 0x10 {
				target := &ds.ships[to / 4][to % 4]
				same_team := target.byte_34 != 0 && target.team == shooter.team
				if target.flags & 0x80 != 0 && si != di && !same_team {
					resolve_shot_hit(m, si, di)
				}
				di = add16(di, 0x3B)
			}
		}
		si = add16(si, 0x3B)
	}
}

// 1000:2ba7 walk_base_shots.
// The name is inferred. SI walks the 4 bases at DS:9014. DI walks the
// 16 ships at DS:8C64. A ship is measured only when flag bit 7 is set,
// its team differs from base byte 0x0C, its shot byte is nonzero, and
// base byte 0x0D is nonzero. The distance is from the base to the shot
// object at DI+0x19, shift 1. hit_base then sees that distance. Carry
// from the distance is ignored. A shot that becomes 3 is what the later
// bases see.

// @proc 1000:2ba7
// status: tested
// Odin: walk_base_shots
// 1000:2ba7  FUN_1000_2ba7:
// 1000:2ba7      be 14 90                 MOV SI,0x9014
// 1000:2baa      b9 04 00                 MOV CX,0x4
// 1000:2bad  LAB_1000_2bad:
// 1000:2bad      51                       PUSH CX
// 1000:2bae      bf 64 8c                 MOV DI,0x8c64
// 1000:2bb1      b9 10 00                 MOV CX,0x10
// 1000:2bb4  LAB_1000_2bb4:
// 1000:2bb4      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:2bb7      74 23                    JZ 0x1000:2bdc
// 1000:2bb9      8a 45 18                 MOV AL,byte ptr [DI + 0x18]
// 1000:2bbc      3a 44 0c                 CMP AL,byte ptr [SI + 0xc]
// 1000:2bbf      74 1b                    JZ 0x1000:2bdc
// 1000:2bc1      f6 45 19 ff              TEST byte ptr [DI + 0x19],0xff
// 1000:2bc5      74 15                    JZ 0x1000:2bdc
// 1000:2bc7      80 7c 0d 00              CMP byte ptr [SI + 0xd],0x0
// 1000:2bcb      74 0f                    JZ 0x1000:2bdc
// 1000:2bcd      57                       PUSH DI
// 1000:2bce      51                       PUSH CX
// 1000:2bcf      83 c7 19                 ADD DI,0x19
// 1000:2bd2      b1 01                    MOV CL,0x1
// 1000:2bd4      e8 ed f7                 CALL 0x1000:23c4
// 1000:2bd7      59                       POP CX
// 1000:2bd8      5f                       POP DI
// 1000:2bd9      e8 0c 00                 CALL 0x1000:2be8
// 1000:2bdc  LAB_1000_2bdc:
// 1000:2bdc      83 c7 3b                 ADD DI,0x3b
// 1000:2bdf      e2 d3                    LOOP 0x1000:2bb4
// 1000:2be1      59                       POP CX
// 1000:2be2      83 c6 0e                 ADD SI,0xe
// 1000:2be5      e2 c6                    LOOP 0x1000:2bad
// 1000:2be7      c3                       RET

walk_base_shots :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, bases))
	ship_base := u16(offset_of(DS_Segment, ships))
	for b in 0 ..< 4 {
		base := &ds.bases[b]
		di := ship_base
		for s in 0 ..< 0x10 {
			ship := &ds.ships[s / 4][s % 4]
			if ship.flags & 0x80 != 0 && ship.team != base[0x0C] && ship.shot != 0 && base[0x0D] != 0 {
				ax, _ := distance_if_same_plane(m, si, add16(di, 0x19), 1)
				hit_base(ds, base, ship, ax)
			}
			di = add16(di, 0x3B)
		}
		si = add16(si, 0x0E)
	}
}

// 1000:2c1e approach_bases.
// The name is inferred. DI walks the 16 ships at DS:8C64. A flag byte
// of 0 skips the ship. Any other flag byte clears bit 2, then SI walks
// the 4 bases. A base whose state byte is 0 is skipped. A different
// team measures the ship at shift 4 and calls close_on_base. The same
// team measures at shift 0 and calls reach_base. Carry from both is
// ignored. Afterwards bit 6 is cleared unless bits 7 and 2 are both set.

// @proc 1000:2c1e
// status: tested
// Odin: approach_bases
// 1000:2c1e  FUN_1000_2c1e:
// 1000:2c1e      bf 64 8c                 MOV DI,0x8c64
// 1000:2c21      b9 10 00                 MOV CX,0x10
// 1000:2c24  LAB_1000_2c24:
// 1000:2c24      f6 05 ff                 TEST byte ptr [DI],0xff
// 1000:2c27      74 3e                    JZ 0x1000:2c67
// 1000:2c29      80 25 fb                 AND byte ptr [DI],0xfb
// 1000:2c2c      51                       PUSH CX
// 1000:2c2d      be 14 90                 MOV SI,0x9014
// 1000:2c30      b9 04 00                 MOV CX,0x4
// 1000:2c33  LAB_1000_2c33:
// 1000:2c33      80 7c 0d 00              CMP byte ptr [SI + 0xd],0x0
// 1000:2c37      74 1d                    JZ 0x1000:2c56
// 1000:2c39      51                       PUSH CX
// 1000:2c3a      8a 4d 18                 MOV CL,byte ptr [DI + 0x18]
// 1000:2c3d      3a 4c 0c                 CMP CL,byte ptr [SI + 0xc]
// 1000:2c40      74 0b                    JZ 0x1000:2c4d
// 1000:2c42      b1 04                    MOV CL,0x4
// 1000:2c44      e8 7d f7                 CALL 0x1000:23c4
// 1000:2c47      e8 23 00                 CALL 0x1000:2c6d
// 1000:2c4a      eb 09                    JMP 0x1000:2c55
// 1000:2c4d  LAB_1000_2c4d:
// 1000:2c4d      b1 00                    MOV CL,0x0
// 1000:2c4f      e8 72 f7                 CALL 0x1000:23c4
// 1000:2c52      e8 a5 00                 CALL 0x1000:2cfa
// 1000:2c55  LAB_1000_2c55:
// 1000:2c55      59                       POP CX
// 1000:2c56  LAB_1000_2c56:
// 1000:2c56      83 c6 0e                 ADD SI,0xe
// 1000:2c59      e2 d8                    LOOP 0x1000:2c33
// 1000:2c5b      8a 05                    MOV AL,byte ptr [DI]
// 1000:2c5d      24 84                    AND AL,0x84
// 1000:2c5f      3c 84                    CMP AL,0x84
// 1000:2c61      74 03                    JZ 0x1000:2c66
// 1000:2c63      80 25 bf                 AND byte ptr [DI],0xbf
// 1000:2c66  LAB_1000_2c66:
// 1000:2c66      59                       POP CX
// 1000:2c67  LAB_1000_2c67:
// 1000:2c67      83 c7 3b                 ADD DI,0x3b
// 1000:2c6a      e2 b8                    LOOP 0x1000:2c24
// 1000:2c6c      c3                       RET

approach_bases :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	di := u16(offset_of(DS_Segment, ships))
	base_off := u16(offset_of(DS_Segment, bases))
	for s in 0 ..< 0x10 {
		ship := &ds.ships[s / 4][s % 4]
		if ship.flags != 0 {
			ship.flags &= 0xFB
			si := base_off
			for b in 0 ..< 4 {
				base := &ds.bases[b]
				if base[0x0D] != 0 {
					if ship.team != base[0x0C] {
						ax, _ := distance_if_same_plane(m, si, di, 4)
						close_on_base(ds, base, ship, ax)
					} else {
						ax, _ := distance_if_same_plane(m, si, di, 0)
						reach_base(ds, base, ship, ax)
					}
				}
				si = add16(si, 0x0E)
			}
			if (ship.flags & 0x84) != 0x84 {
				ship.flags &= 0xBF
			}
		}
		di = add16(di, 0x3B)
	}
}

// 1000:3066 bump_close_ships.
// The name is inferred. AX is a distance. Two is added with wrap, and
// the sum above 0x9C4 returns. Otherwise each ship scale-charges the
// other with that sum. scale_hit_charge keeps the sum, and it does
// nothing when the flag byte is above 0x0C. The sum above 0x78 returns.
// Otherwise both weapon bytes add 2, wrapping, and each ship is charged
// its own energy shifted right 3. That charge is not scored. PUSH AX at
// the entry pops the caller's original AX. This port leaves the caller's
// value alone.

// @proc 1000:3066
// status: tested
// Odin: bump_close_ships
// 1000:3066  FUN_1000_3066:
// 1000:3066      50                       PUSH AX
// 1000:3067      05 02 00                 ADD AX,0x2
// 1000:306a      3d c4 09                 CMP AX,0x9c4
// 1000:306d      77 33                    JA 0x1000:30a2
// 1000:306f      e8 32 00                 CALL 0x1000:30a4
// 1000:3072      87 f7                    XCHG DI,SI
// 1000:3074      e8 2d 00                 CALL 0x1000:30a4
// 1000:3077      87 f7                    XCHG DI,SI
// 1000:3079      3d 78 00                 CMP AX,0x78
// 1000:307c      77 24                    JA 0x1000:30a2
// 1000:307e      80 45 15 02              ADD byte ptr [DI + 0x15],0x2
// 1000:3082      80 44 15 02              ADD byte ptr [SI + 0x15],0x2
// 1000:3086      8b 45 08                 MOV AX,word ptr [DI + 0x8]
// 1000:3089      d1 e8                    SHR AX,0x1
// 1000:308b      d1 e8                    SHR AX,0x1
// 1000:308d      d1 e8                    SHR AX,0x1
// 1000:308f      e8 e9 f2                 CALL 0x1000:237b
// 1000:3092      87 f7                    XCHG DI,SI
// 1000:3094      8b 45 08                 MOV AX,word ptr [DI + 0x8]
// 1000:3097      d1 e8                    SHR AX,0x1
// 1000:3099      d1 e8                    SHR AX,0x1
// 1000:309b      d1 e8                    SHR AX,0x1
// 1000:309d      e8 db f2                 CALL 0x1000:237b
// 1000:30a0      87 f7                    XCHG DI,SI
// 1000:30a2  LAB_1000_30a2:
// 1000:30a2      58                       POP AX
// 1000:30a3      c3                       RET

bump_close_ships :: proc(m: ^Machine, si, di: ^Ship_Record, ax: u16) {
	bumped := add16(ax, 2)
	if bumped > 0x9C4 {
		return
	}
	scale_hit_charge(m, si, di, bumped)
	scale_hit_charge(m, di, si, bumped)
	if bumped > 0x78 {
		return
	}
	si_cool, _ := intrinsics.overflow_add(si.weapons_cooldown, 2)
	di_cool, _ := intrinsics.overflow_add(di.weapons_cooldown, 2)
	si.weapons_cooldown = si_cool
	di.weapons_cooldown = di_cool
	add_scaled_charge(di, di.energy >> 3)
	add_scaled_charge(si, si.energy >> 3)
}

// 1000:2f9d meet_ships.
// The name is inferred. SI with a zero flag byte returns. Otherwise the
// distance is shift 3. Above 0x7D0 returns. The original pushes CX around
// that call because CL is the shift, and 1000:2f65 needs CX back.
//
// The same team returns above 0x12C. It also returns unless both teams
// are 0x20 and DI's flag bits 0x44 are clear. Then both weapon bytes
// become 2. DI's impulse nibble above 6 is decremented twice. SI's
// impulse stays.
//
// Different teams call bump_close_ships with the distance. That call
// keeps AX. Each ship then sets byte 0x16 bit 6 when the distance is
// inside the limit, and a living ship stores a higher flag byte. The
// limit is 0x7D0. It shrinks to 0x3E8 when this ship's energy is at most
// 0x9C40, the other ship's shot high nibble is clear, and the other
// ship's flag bit 4 is set. The low two bits become 1 above half the
// limit, 2 above a quarter, and 3 at or below a quarter. A flag byte
// already at least that high is left alone. DI is updated before SI, so
// SI's shrink test sees DI's new flags. Bit 4 sits outside those two
// bits, so the store keeps it.

// @proc 1000:2f9d
// status: tested
// Odin: meet_ships
// 1000:2f9d  FUN_1000_2f9d:
// 1000:2f9d      f6 04 ff                 TEST byte ptr [SI],0xff
// 1000:2fa0      75 01                    JNZ 0x1000:2fa3
// 1000:2fa2  LAB_1000_2fa2:
// 1000:2fa2      c3                       RET
// 1000:2fa3  LAB_1000_2fa3:
// 1000:2fa3      51                       PUSH CX
// 1000:2fa4      b1 03                    MOV CL,0x3
// 1000:2fa6      e8 1b f4                 CALL 0x1000:23c4
// 1000:2fa9      59                       POP CX
// 1000:2faa      3d d0 07                 CMP AX,0x7d0
// 1000:2fad      77 f3                    JA 0x1000:2fa2
// 1000:2faf      8a 5d 18                 MOV BL,byte ptr [DI + 0x18]
// 1000:2fb2      3a 5c 18                 CMP BL,byte ptr [SI + 0x18]
// 1000:2fb5      75 27                    JNZ 0x1000:2fde
// 1000:2fb7      3d 2c 01                 CMP AX,0x12c
// 1000:2fba      77 e6                    JA 0x1000:2fa2
// 1000:2fbc      80 fb 20                 CMP BL,0x20
// 1000:2fbf      75 e1                    JNZ 0x1000:2fa2
// 1000:2fc1      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:2fc4      75 dc                    JNZ 0x1000:2fa2
// 1000:2fc6      c6 45 15 02              MOV byte ptr [DI + 0x15],0x2
// 1000:2fca      c6 44 15 02              MOV byte ptr [SI + 0x15],0x2
// 1000:2fce      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:2fd1      24 0f                    AND AL,0xf
// 1000:2fd3      3c 06                    CMP AL,0x6
// 1000:2fd5      76 cb                    JBE 0x1000:2fa2
// 1000:2fd7      fe 4d 0b                 DEC byte ptr [DI + 0xb]
// 1000:2fda      fe 4d 0b                 DEC byte ptr [DI + 0xb]
// 1000:2fdd      c3                       RET
// 1000:2fde  LAB_1000_2fde:
// 1000:2fde      50                       PUSH AX
// 1000:2fdf      e8 84 00                 CALL 0x1000:3066
// 1000:2fe2      ba d0 07                 MOV DX,0x7d0
// 1000:2fe5      81 7d 08 40 9c           CMP word ptr [DI + 0x8],0x9c40
// 1000:2fea      77 0d                    JA 0x1000:2ff9
// 1000:2fec      f6 44 19 f0              TEST byte ptr [SI + 0x19],0xf0
// 1000:2ff0      75 07                    JNZ 0x1000:2ff9
// 1000:2ff2      f6 04 10                 TEST byte ptr [SI],0x10
// 1000:2ff5      74 02                    JZ 0x1000:2ff9
// 1000:2ff7      d1 ea                    SHR DX,0x1
// 1000:2ff9  LAB_1000_2ff9:
// 1000:2ff9      3b c2                    CMP AX,DX
// 1000:2ffb      77 26                    JA 0x1000:3023
// 1000:2ffd      80 4d 16 40              OR byte ptr [DI + 0x16],0x40
// 1000:3001      8a 1d                    MOV BL,byte ptr [DI]
// 1000:3003      80 e3 fc                 AND BL,0xfc
// 1000:3006      79 1b                    JNS 0x1000:3023
// 1000:3008      80 cb 01                 OR BL,0x1
// 1000:300b      d1 ea                    SHR DX,0x1
// 1000:300d      3b c2                    CMP AX,DX
// 1000:300f      77 0a                    JA 0x1000:301b
// 1000:3011      fe c3                    INC BL
// 1000:3013      d1 ea                    SHR DX,0x1
// 1000:3015      3b c2                    CMP AX,DX
// 1000:3017      77 02                    JA 0x1000:301b
// 1000:3019      fe c3                    INC BL
// 1000:301b  LAB_1000_301b:
// 1000:301b      8a 05                    MOV AL,byte ptr [DI]
// 1000:301d      3a c3                    CMP AL,BL
// 1000:301f      73 02                    JNC 0x1000:3023
// 1000:3021      88 1d                    MOV byte ptr [DI],BL
// 1000:3023  LAB_1000_3023:
// 1000:3023      58                       POP AX
// 1000:3024      ba d0 07                 MOV DX,0x7d0
// 1000:3027      81 7c 08 40 9c           CMP word ptr [SI + 0x8],0x9c40
// 1000:302c      77 0d                    JA 0x1000:303b
// 1000:302e      f6 45 19 f0              TEST byte ptr [DI + 0x19],0xf0
// 1000:3032      75 07                    JNZ 0x1000:303b
// 1000:3034      f6 05 10                 TEST byte ptr [DI],0x10
// 1000:3037      74 02                    JZ 0x1000:303b
// 1000:3039      d1 ea                    SHR DX,0x1
// 1000:303b  LAB_1000_303b:
// 1000:303b      3b c2                    CMP AX,DX
// 1000:303d      77 26                    JA 0x1000:3065
// 1000:303f      80 4c 16 40              OR byte ptr [SI + 0x16],0x40
// 1000:3043      8a 1c                    MOV BL,byte ptr [SI]
// 1000:3045      80 e3 fc                 AND BL,0xfc
// 1000:3048      79 1b                    JNS 0x1000:3065
// 1000:304a      80 cb 01                 OR BL,0x1
// 1000:304d      d1 ea                    SHR DX,0x1
// 1000:304f      3b c2                    CMP AX,DX
// 1000:3051      77 0a                    JA 0x1000:305d
// 1000:3053      fe c3                    INC BL
// 1000:3055      d1 ea                    SHR DX,0x1
// 1000:3057      3b c2                    CMP AX,DX
// 1000:3059      77 02                    JA 0x1000:305d
// 1000:305b      fe c3                    INC BL
// 1000:305d  LAB_1000_305d:
// 1000:305d      8a 04                    MOV AL,byte ptr [SI]
// 1000:305f      3a c3                    CMP AL,BL
// 1000:3061      73 02                    JNC 0x1000:3065
// 1000:3063      88 1c                    MOV byte ptr [SI],BL
// 1000:3065  LAB_1000_3065:
// 1000:3065      c3                       RET

meet_ships :: proc(m: ^Machine, si, di: u16) {
	// One copy of the block at 1000:2fe2 and again at 1000:3024.
	// `ship` may gain flag bits. `other` supplies the shrink tests.
	touch :: proc(ship, other: ^Ship_Record, ax: u16) {
		dx: u16 = 0x7D0
		if ship.energy <= 0x9C40 && (other.shot & 0xF0) == 0 && (other.flags & 0x10) != 0 {
			dx >>= 1
		}
		if ax > dx {
			return
		}
		ship.byte_16 |= 0x40
		bl := ship.flags & 0xFC
		// JNS after AND 0xFC. Bit 7 clear leaves the flag byte alone.
		if (bl & 0x80) == 0 {
			return
		}
		bl |= 1
		dx >>= 1
		if ax <= dx {
			bl += 1
			dx >>= 1
			if ax <= dx {
				bl += 1
			}
		}
		// JNC skips the store when the current flags are at least BL.
		if ship.flags < bl {
			ship.flags = bl
		}
	}

	si_ship := transmute(^Ship_Record)&m.ds[si]
	di_ship := transmute(^Ship_Record)&m.ds[di]
	if si_ship.flags == 0 {
		return
	}
	ax, _ := distance_if_same_plane(m, si, di, 3)
	if ax > 0x7D0 {
		return
	}
	if di_ship.team == si_ship.team {
		if ax > 0x12C || di_ship.team != 0x20 || (di_ship.flags & 0x44) != 0 {
			return
		}
		di_ship.weapons_cooldown = 2
		si_ship.weapons_cooldown = 2
		if (di_ship.impulse & 0x0F) <= 6 {
			return
		}
		// The nibble is at least 7, so two decrements stay in the byte.
		step, _ := intrinsics.overflow_sub(di_ship.impulse, 1)
		di_ship.impulse = step
		step, _ = intrinsics.overflow_sub(di_ship.impulse, 1)
		di_ship.impulse = step
		return
	}

	bump_close_ships(m, si_ship, di_ship, ax)
	touch(di_ship, si_ship, ax)
	touch(si_ship, di_ship, ax)
}

// 1000:2f65 meet_ships_between_sides.
// The name is inferred. SI starts at ships[0][0] and DI at ships[1][0].
// The outer count is 12, then 8, then 4. Each step compares one side's
// four ships with each ship of every later side: side 0 against sides
// 1..3, side 1 against sides 2..3, and side 2 against side 3. A DI flag
// byte of 0 skips that ship. Extra records are not included. The inner
// counts are never zero. 1000:2ef3 uses the same pairing and does not
// skip a zero flag byte.

// @proc 1000:2f65
// status: tested
// Odin: meet_ships_between_sides
// 1000:2f65  FUN_1000_2f65:
// 1000:2f65      be 64 8c                 MOV SI,0x8c64
// 1000:2f68      bf 50 8d                 MOV DI,0x8d50
// 1000:2f6b      b9 0c 00                 MOV CX,0xc
// 1000:2f6e  LAB_1000_2f6e:
// 1000:2f6e      51                       PUSH CX
// 1000:2f6f      57                       PUSH DI
// 1000:2f70      56                       PUSH SI
// 1000:2f71  LAB_1000_2f71:
// 1000:2f71      f6 05 ff                 TEST byte ptr [DI],0xff
// 1000:2f74      74 11                    JZ 0x1000:2f87
// 1000:2f76      51                       PUSH CX
// 1000:2f77      56                       PUSH SI
// 1000:2f78      b9 04 00                 MOV CX,0x4
// 1000:2f7b  LAB_1000_2f7b:
// 1000:2f7b      51                       PUSH CX
// 1000:2f7c      e8 1e 00                 CALL 0x1000:2f9d
// 1000:2f7f      59                       POP CX
// 1000:2f80      83 c6 3b                 ADD SI,0x3b
// 1000:2f83      e2 f6                    LOOP 0x1000:2f7b
// 1000:2f85      5e                       POP SI
// 1000:2f86      59                       POP CX
// 1000:2f87  LAB_1000_2f87:
// 1000:2f87      83 c7 3b                 ADD DI,0x3b
// 1000:2f8a      e2 e5                    LOOP 0x1000:2f71
// 1000:2f8c      5e                       POP SI
// 1000:2f8d      5f                       POP DI
// 1000:2f8e      59                       POP CX
// 1000:2f8f      81 c6 ec 00              ADD SI,0xec
// 1000:2f93      81 c7 ec 00              ADD DI,0xec
// 1000:2f97      83 e9 04                 SUB CX,0x4
// 1000:2f9a      75 d2                    JNZ 0x1000:2f6e
// 1000:2f9c      c3                       RET

meet_ships_between_sides :: proc(m: ^Machine) {
	si := u16(offset_of(DS_Segment, ships))
	di := add16(si, 0xEC)
	cx: u16 = 12
	for cx != 0 {
		side := si
		next_di := di
		for _ in 0 ..< int(cx) {
			if read_u8(&m.ds, di) != 0 {
				ship := side
				for _ in 0 ..< 4 {
					meet_ships(m, ship, di)
					ship = add16(ship, 0x3B)
				}
			}
			di = add16(di, 0x3B)
		}
		si = add16(side, 0xEC)
		di = add16(next_di, 0xEC)
		cx -= 4
	}
}

// 1000:36b5 tend_extra_records.
// The name is inferred. CL is the byte at DS:0001. A count of 0 runs
// zero times. The original DEC/JNZ would wrap that count. Each counted
// record at extra_records decrements its energy word. A result of 0
// calls fill_extra_record. Energy 0 wraps to 0xFFFF and does not.
//
// The 16 ships at 8C64 are then considered. Flag bit 7 clear, or flag
// bits 0x44 set, skips the ship. Kind 2, the low two bits of the extra
// record's flags, engages when the ship's energy is at most 0xBB8 or
// its damage is at least 9. Any other kind engages when the shot high
// nibble is set, or when flag bit 4 is clear.
//
// The call at 3700 is seek_in_range with BX 0x3E80. That procedure does
// not return AX, and the next compare needs it, so this stores the seek
// the same way and keeps the distance. Above 0x15E the ship is left
// alone. Kind 0 sets byte 0x16 bit 4. A shot with bit 7 and extra energy
// below 0x15 stores energy 1 and stops. Otherwise that bit subtracts
// 0x14. At 0x64 and below, the ship is charged its energy divided by
// 0x3C, then energy above 4 loses 3. Kind 1 sets byte 0x16 bit 3, and
// at 0x55 and below adds 2 to the weapon byte before the same loss of 3.
// Kinds 2 and 3 at 0x64 and below repair the ship and store extra energy
// 1. slew_heading then runs on the extra record, including when every
// ship was skipped.

// @proc 1000:36b5
// status: tested
// Odin: tend_extra_records
// 1000:36b5  FUN_1000_36b5:
// 1000:36b5      be 8c 8a                 MOV SI,0x8a8c
// 1000:36b8      8a 0e 01 00              MOV CL,byte ptr [0x1]
// 1000:36bc      32 ed                    XOR CH,CH
// 1000:36be  LAB_1000_36be:
// 1000:36be      ff 4c 08                 DEC word ptr [SI + 0x8]
// 1000:36c1      75 03                    JNZ 0x1000:36c6
// 1000:36c3      e8 4c 0c                 CALL 0x1000:4312
// 1000:36c6  LAB_1000_36c6:
// 1000:36c6      56                       PUSH SI
// 1000:36c7      51                       PUSH CX
// 1000:36c8      bb 80 3e                 MOV BX,0x3e80
// 1000:36cb      b9 10 00                 MOV CX,0x10
// 1000:36ce      bf 64 8c                 MOV DI,0x8c64
// 1000:36d1  LAB_1000_36d1:
// 1000:36d1      51                       PUSH CX
// 1000:36d2      8a 05                    MOV AL,byte ptr [DI]
// 1000:36d4      a8 80                    TEST AL,0x80
// 1000:36d6      74 1b                    JZ 0x1000:36f3
// 1000:36d8      a8 44                    TEST AL,0x44
// 1000:36da      75 17                    JNZ 0x1000:36f3
// 1000:36dc      8a 0c                    MOV CL,byte ptr [SI]
// 1000:36de      80 e1 03                 AND CL,0x3
// 1000:36e1      80 f9 02                 CMP CL,0x2
// 1000:36e4      75 10                    JNZ 0x1000:36f6
// 1000:36e6      81 7d 08 b8 0b           CMP word ptr [DI + 0x8],0xbb8
// 1000:36eb      76 13                    JBE 0x1000:3700
// 1000:36ed      80 7d 0e 09              CMP byte ptr [DI + 0xe],0x9
// 1000:36f1      73 0d                    JNC 0x1000:3700
// 1000:36f3  LAB_1000_36f3:
// 1000:36f3      e9 90 00                 JMP 0x1000:3786
// 1000:36f6  LAB_1000_36f6:
// 1000:36f6      f6 45 19 f0              TEST byte ptr [DI + 0x19],0xf0
// 1000:36fa      75 04                    JNZ 0x1000:3700
// 1000:36fc      a8 10                    TEST AL,0x10
// 1000:36fe      75 f3                    JNZ 0x1000:36f3
// 1000:3700  LAB_1000_3700:
// 1000:3700      e8 b0 08                 CALL 0x1000:3fb3
// 1000:3703      3d 5e 01                 CMP AX,0x15e
// 1000:3706      77 eb                    JA 0x1000:36f3
// 1000:3708      8a 0c                    MOV CL,byte ptr [SI]
// 1000:370a      80 e1 03                 AND CL,0x3
// 1000:370d      80 f9 00                 CMP CL,0x0
// 1000:3710      75 33                    JNZ 0x1000:3745
// 1000:3712      80 4d 16 10              OR byte ptr [DI + 0x16],0x10
// 1000:3716      f6 45 19 80              TEST byte ptr [DI + 0x19],0x80
// 1000:371a      74 0a                    JZ 0x1000:3726
// 1000:371c      83 7c 08 15              CMP word ptr [SI + 0x8],0x15
// 1000:3720      72 1b                    JC 0x1000:373d
// 1000:3722      83 6c 08 14              SUB word ptr [SI + 0x8],0x14
// 1000:3726  LAB_1000_3726:
// 1000:3726      3d 64 00                 CMP AX,0x64
// 1000:3729      77 5b                    JA 0x1000:3786
// 1000:372b      52                       PUSH DX
// 1000:372c      b9 3c 00                 MOV CX,0x3c
// 1000:372f      8b 45 08                 MOV AX,word ptr [DI + 0x8]
// 1000:3732      33 d2                    XOR DX,DX
// 1000:3734      f7 f1                    DIV CX
// 1000:3736      e8 42 ec                 CALL 0x1000:237b
// 1000:3739      5a                       POP DX
// 1000:373a      eb 1b                    JMP 0x1000:3757
// 1000:373d  LAB_1000_373d:
// 1000:373d      c7 44 08 01 00           MOV word ptr [SI + 0x8],0x1
// 1000:3742      eb 42                    JMP 0x1000:3786
// 1000:3745  LAB_1000_3745:
// 1000:3745      80 f9 01                 CMP CL,0x1
// 1000:3748      75 1a                    JNZ 0x1000:3764
// 1000:374a      80 4d 16 08              OR byte ptr [DI + 0x16],0x8
// 1000:374e      3d 55 00                 CMP AX,0x55
// 1000:3751      77 33                    JA 0x1000:3786
// 1000:3753      80 45 15 02              ADD byte ptr [DI + 0x15],0x2
// 1000:3757  LAB_1000_3757:
// 1000:3757      83 7c 08 04              CMP word ptr [SI + 0x8],0x4
// 1000:375b      76 29                    JBE 0x1000:3786
// 1000:375d      83 6c 08 03              SUB word ptr [SI + 0x8],0x3
// 1000:3761      eb 23                    JMP 0x1000:3786
// 1000:3764  LAB_1000_3764:
// 1000:3764      3d 64 00                 CMP AX,0x64
// 1000:3767      77 1d                    JA 0x1000:3786
// 1000:3769      c7 45 08 b8 88           MOV word ptr [DI + 0x8],0x88b8
// 1000:376e      c6 45 07 14              MOV byte ptr [DI + 0x7],0x14
// 1000:3772      c6 45 0f 63              MOV byte ptr [DI + 0xf],0x63
// 1000:3776      c6 45 2a 08              MOV byte ptr [DI + 0x2a],0x8
// 1000:377a      c6 45 0e 00              MOV byte ptr [DI + 0xe],0x0
// 1000:377e      e8 20 00                 CALL 0x1000:37a1
// 1000:3781      c7 44 08 01 00           MOV word ptr [SI + 0x8],0x1
// 1000:3786  LAB_1000_3786:
// 1000:3786      83 c7 3b                 ADD DI,0x3b
// 1000:3789      59                       POP CX
// 1000:378a      49                       DEC CX
// 1000:378b      74 03                    JZ 0x1000:3790
// 1000:378d      e9 41 ff                 JMP 0x1000:36d1
// 1000:3790  LAB_1000_3790:
// 1000:3790      8b fe                    MOV DI,SI
// 1000:3792      e8 89 ea                 CALL 0x1000:221e
// 1000:3795      59                       POP CX
// 1000:3796      5e                       POP SI
// 1000:3797      83 c6 3b                 ADD SI,0x3b
// 1000:379a      49                       DEC CX
// 1000:379b      74 03                    JZ 0x1000:37a0
// 1000:379d      e9 1e ff                 JMP 0x1000:36be
// 1000:37a0  LAB_1000_37a0:
// 1000:37a0      c3                       RET

tend_extra_records :: proc(m: ^Machine) {
	// 1000:3757. Extra energy above 4 loses 3. Equal stops.
	drain3 :: proc(rec: ^Ship_Record) {
		if rec.energy > 4 {
			left, _ := intrinsics.overflow_sub(rec.energy, 3)
			rec.energy = left
		}
	}

	ds := transmute(^DS_Segment)&m.ds
	si := u16(offset_of(DS_Segment, extra_records))
	// A zero count must not wrap into 65536 passes.
	for _ in 0 ..< int(ds.extra_record_count) {
		rec := transmute(^Ship_Record)&m.ds[si]
		energy, _ := intrinsics.overflow_sub(rec.energy, 1)
		rec.energy = energy
		if energy == 0 {
			fill_extra_record(m, si)
		}
		di := u16(offset_of(DS_Segment, ships))
		for _ in 0 ..< 16 {
			ship := transmute(^Ship_Record)&m.ds[di]
			if (ship.flags & 0x80) != 0 && (ship.flags & 0x44) == 0 {
				kind := rec.flags & 3
				engage := false
				if kind == 2 {
					if ship.energy <= 0xBB8 || ship.damage >= 9 {
						engage = true
					}
				} else if (ship.shot & 0xF0) != 0 || (ship.flags & 0x10) == 0 {
					engage = true
				}
				if engage {
					ax, cx := range_heading(m, si, di)
					if ax <= 0x3E80 {
						rec.seek_distance = ax
						store_desired_heading(rec, u8(cx >> 8))
					}
					if ax <= 0x15E {
						kind = rec.flags & 3
						if kind == 0 {
							ship.byte_16 |= 0x10
							stop := false
							if (ship.shot & 0x80) != 0 {
								if rec.energy < 0x15 {
									rec.energy = 1
									stop = true
								} else {
									spent, _ := intrinsics.overflow_sub(rec.energy, 0x14)
									rec.energy = spent
								}
							}
							if !stop && ax <= 0x64 {
								add_scaled_charge(ship, ship.energy / 0x3C)
								drain3(rec)
							}
						} else if kind == 1 {
							ship.byte_16 |= 0x08
							if ax <= 0x55 {
								cool, _ := intrinsics.overflow_add(ship.weapons_cooldown, 2)
								ship.weapons_cooldown = cool
								drain3(rec)
							}
						} else if ax <= 0x64 {
							ship.energy = 0x88B8
							ship.torpedoes = 0x14
							ship.invisibility = 0x63
							ship.byte_2a = 8
							ship.damage = 0
							cap_weapons_cooldown(ship)
							rec.energy = 1
						}
					}
				}
			}
			di = add16(di, 0x3B)
		}
		slew_heading(rec)
		si = add16(si, 0x3B)
	}
}

// 1000:333b ignore_planet_kind.
// The name is inferred. Planet nibbles 8 and 9 in the word table at
// CS:331B land here. The body is one RET. 1000:333c returns through
// this same instruction when the distance is above 0x64.

// @proc 1000:333b
// status: tested
// Odin: ignore_planet_kind
// 1000:333b      c3                       RET

ignore_planet_kind :: proc() {
}

// 1000:333c charge_planet_distance.
// The name is inferred. Planet nibble 0 of the CS:331B table. AX
// above 0x64 returns through 1000:333b. Otherwise the charge is
// (0x8C - AL) shifted left once, plus 0x32. AL is the low byte of the
// distance. The high byte is discarded. add_scaled_charge applies it.

// @proc 1000:333c
// status: tested
// Odin: charge_planet_distance
// 1000:333c      3d 64 00                 CMP AX,0x64
// 1000:333f      77 fa                    JA 0x1000:333b
// 1000:3341      86 e0                    XCHG AH,AL
// 1000:3343      b0 8c                    MOV AL,0x8c
// 1000:3345      2a c4                    SUB AL,AH
// 1000:3347      32 e4                    XOR AH,AH
// 1000:3349      d1 e0                    SHL AX,1
// 1000:334b      05 32 00                 ADD AX,0x32
// 1000:334e      e8 2a f0                 CALL 0x1000:237b
// 1000:3351      c3                       RET

charge_planet_distance :: proc(ship: ^Ship_Record, ax: u16) {
	if ax > 0x64 {
		return
	}
	amount := (u16(0x8C - u8(ax)) << 1) + 0x32
	add_scaled_charge(ship, amount)
}

// 1000:3352 charge_invisibility.
// The name is inferred. Planet nibble 1 of the CS:331B table. An
// impulse nibble of 2 or more returns. Seek bit 4 returns. Otherwise
// invisibility adds 0x14, and the byte wraps. A sum below 0x63
// increments planet byte 9. Byte 9 still below 0x0A returns. A sum of
// 0x63 or more stores 0x63 and does not increment byte 9. The shared
// tail stores byte 9 as 0, lifetime 0x14, and seek 0x80.

// @proc 1000:3352
// status: tested
// Odin: charge_invisibility
// 1000:3352      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:3355      24 0f                    AND AL,0xf
// 1000:3357      3c 02                    CMP AL,0x2
// 1000:3359      73 2b                    JNC 0x1000:3386
// 1000:335b      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:335f      75 25                    JNZ 0x1000:3386
// 1000:3361      80 45 0f 14              ADD byte ptr [DI + 0xf],0x14
// 1000:3365      80 7d 0f 63              CMP byte ptr [DI + 0xf],0x63
// 1000:3369      72 06                    JC 0x1000:3371
// 1000:336b      c6 45 0f 63              MOV byte ptr [DI + 0xf],0x63
// 1000:336f      eb 09                    JMP 0x1000:337a
// 1000:3371      fe 44 09                 INC byte ptr [SI + 0x9]
// 1000:3374      80 7c 09 0a              CMP byte ptr [SI + 0x9],0xa
// 1000:3378      72 0c                    JC 0x1000:3386
// 1000:337a      c6 44 09 00              MOV byte ptr [SI + 0x9],0x0
// 1000:337e      c6 44 06 14              MOV byte ptr [SI + 0x6],0x14
// 1000:3382      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:3386      c3                       RET

charge_invisibility :: proc(ship: ^Ship_Record, planet: ^[11]u8) {
	if ship.impulse & 0x0F >= 2 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	invis, _ := intrinsics.overflow_add(ship.invisibility, 0x14)
	ship.invisibility = invis
	if invis >= 0x63 {
		ship.invisibility = 0x63
	} else {
		count, _ := intrinsics.overflow_add(planet[9], 1)
		planet[9] = count
		if count < 0x0A {
			return
		}
	}
	planet[9] = 0
	planet[6] = 0x14
	ship.seek = 0x80
}

// 1000:341c stock_torpedoes.
// The name is inferred. Planet nibble 5 of the CS:331B table. An
// impulse nibble of 3 or more returns. Seek bit 4 returns. Torpedoes
// below 0x0A increment, and so does planet byte 9. Byte 9 still below
// 0x0F returns. Torpedoes already at 0x0A, or byte 9 landing on 0x0F,
// store seek 0x80, byte 9 as 0, and lifetime 0x1E.

// @proc 1000:341c
// status: tested
// Odin: stock_torpedoes
// 1000:341c      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:341f      24 0f                    AND AL,0xf
// 1000:3421      3c 03                    CMP AL,0x3
// 1000:3423      73 24                    JNC 0x1000:3449
// 1000:3425      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:3429      75 1e                    JNZ 0x1000:3449
// 1000:342b      80 7d 07 0a              CMP byte ptr [DI + 0x7],0xa
// 1000:342f      73 0c                    JNC 0x1000:343d
// 1000:3431      fe 45 07                 INC byte ptr [DI + 0x7]
// 1000:3434      fe 44 09                 INC byte ptr [SI + 0x9]
// 1000:3437      80 7c 09 0f              CMP byte ptr [SI + 0x9],0xf
// 1000:343b      72 0c                    JC 0x1000:3449
// 1000:343d      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:3441      c6 44 09 00              MOV byte ptr [SI + 0x9],0x0
// 1000:3445      c6 44 06 1e              MOV byte ptr [SI + 0x6],0x1e
// 1000:3449      c3                       RET

stock_torpedoes :: proc(ship: ^Ship_Record, planet: ^[11]u8) {
	if ship.impulse & 0x0F >= 3 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	if ship.torpedoes < 0x0A {
		ship.torpedoes += 1
		count, _ := intrinsics.overflow_add(planet[9], 1)
		planet[9] = count
		if count < 0x0F {
			return
		}
	}
	ship.seek = 0x80
	planet[9] = 0
	planet[6] = 0x1E
}

// 1000:33f4 raise_byte_2a.
// The name is inferred. Planet nibble 3 of the CS:331B table. An
// impulse nibble of 4 or more returns. Otherwise seek becomes 0x80
// and the planet lifetime becomes 0x21. The first ship in the
// formation chain whose byte 0x2A is below 8 is stored as 8, and the
// walk stops. A byte already at 8 or above follows the formation
// word. Zero ends the chain. The word is a DS offset of the next ship.

// @proc 1000:33f4
// status: tested
// Odin: raise_byte_2a
// 1000:33f4      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:33f7      24 0f                    AND AL,0xf
// 1000:33f9      3c 04                    CMP AL,0x4
// 1000:33fb      73 1e                    JNC 0x1000:341b
// 1000:33fd      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:3401      c6 44 06 21              MOV byte ptr [SI + 0x6],0x21
// 1000:3405      57                       PUSH DI
// 1000:3406      80 7d 2a 08              CMP byte ptr [DI + 0x2a],0x8
// 1000:340a      73 07                    JNC 0x1000:3413
// 1000:340c      c6 45 2a 08              MOV byte ptr [DI + 0x2a],0x8
// 1000:3410      eb 08                    JMP 0x1000:341a
// 1000:3412      90                       NOP
// 1000:3413      8b 7d 32                 MOV DI,word ptr [DI + 0x32]
// 1000:3416      23 ff                    AND DI,DI
// 1000:3418      75 ec                    JNZ 0x1000:3406
// 1000:341a      5f                       POP DI
// 1000:341b      c3                       RET

raise_byte_2a :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	if ship.impulse & 0x0F >= 4 {
		return
	}
	ship.seek = 0x80
	planet[6] = 0x21
	cur := ship
	for {
		if cur.byte_2a < 8 {
			cur.byte_2a = 8
			return
		}
		if cur.formation == 0 {
			return
		}
		cur = transmute(^Ship_Record)&m.ds[cur.formation]
	}
}

// 1000:344a copy_base_position.
// The name is inferred. Planet nibble 4 of the CS:331B table.
// 1000:347b jumps here when its draw is 8. Seek bits 0x1B return.
// Bit 4 is already one of those bits. The second test does not add a
// case. Otherwise the planet lifetime becomes 0x0F, once. This ship
// and each formation link copy X, Y, and plane from the base. The
// original exchanges SI with BP, so the source is the base, then
// exchanges them back before following the link. Zero ends the chain.

// @proc 1000:344a
// status: tested
// Odin: copy_base_position
// 1000:344a      8a 45 11                 MOV AL,byte ptr [DI + 0x11]
// 1000:344d      24 1b                    AND AL,0x1b
// 1000:344f      75 29                    JNZ 0x1000:347a
// 1000:3451      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:3455      75 23                    JNZ 0x1000:347a
// 1000:3457      57                       PUSH DI
// 1000:3458      c6 44 06 0f              MOV byte ptr [SI + 0x6],0xf
// 1000:345c      87 f5                    XCHG SI,BP
// 1000:345e      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:3461      89 45 01                 MOV word ptr [DI + 0x1],AX
// 1000:3464      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:3467      89 45 03                 MOV word ptr [DI + 0x3],AX
// 1000:346a      8a 44 05                 MOV AL,byte ptr [SI + 0x5]
// 1000:346d      88 45 05                 MOV byte ptr [DI + 0x5],AL
// 1000:3470      87 ee                    XCHG BP,SI
// 1000:3472      8b 7d 32                 MOV DI,word ptr [DI + 0x32]
// 1000:3475      23 ff                    AND DI,DI
// 1000:3477      75 e3                    JNZ 0x1000:345c
// 1000:3479      5f                       POP DI
// 1000:347a      c3                       RET

copy_base_position :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, base: ^[0x0E]u8) {
	if ship.seek & 0x1B != 0 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	planet[6] = 0x0F
	bx := u16(base[1]) | u16(base[2]) << 8
	by := u16(base[3]) | u16(base[4]) << 8
	plane := base[5]
	cur := ship
	for {
		cur.x = bx
		cur.y = by
		cur.plane = plane
		if cur.formation == 0 {
			return
		}
		cur = transmute(^Ship_Record)&m.ds[cur.formation]
	}
}

// 1000:35d4 set_linked_plane.
// The name is inferred. Planet nibbles 10 through 13 of the CS:331B
// table. 1000:35d4 loads AH with 0, 1000:35d8 with 1, 1000:35dc with 2,
// and 1000:35e0 with 3. All four fall into 1000:35e2. Seek bit 4
// returns. Otherwise seek becomes 0x80, the planet lifetime becomes 5,
// and this ship and each formation link store that plane. Zero ends
// the chain.

// @proc 1000:35d4
// status: tested
// Odin: set_linked_plane
// 1000:35d4      b4 00                    MOV AH,0x0
// 1000:35d6      eb 0a                    JMP 0x1000:35e2

// @proc 1000:35d8
// status: tested
// Odin: set_linked_plane
// 1000:35d8      b4 01                    MOV AH,0x1
// 1000:35da      eb 06                    JMP 0x1000:35e2

// @proc 1000:35dc
// status: tested
// Odin: set_linked_plane
// 1000:35dc      b4 02                    MOV AH,0x2
// 1000:35de      eb 02                    JMP 0x1000:35e2

// @proc 1000:35e0
// status: tested
// Odin: set_linked_plane
// 1000:35e0      b4 03                    MOV AH,0x3
// 1000:35e2      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:35e6      75 14                    JNZ 0x1000:35fc
// 1000:35e8      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:35ec      c6 44 06 05              MOV byte ptr [SI + 0x6],0x5
// 1000:35f0      57                       PUSH DI
// 1000:35f1      88 65 05                 MOV byte ptr [DI + 0x5],AH
// 1000:35f4      8b 7d 32                 MOV DI,word ptr [DI + 0x32]
// 1000:35f7      23 ff                    AND DI,DI
// 1000:35f9      75 f6                    JNZ 0x1000:35f1
// 1000:35fb      5f                       POP DI
// 1000:35fc      c3                       RET

set_linked_plane_0 :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	set_linked_plane(m, ship, planet, 0)
}

set_linked_plane_1 :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	set_linked_plane(m, ship, planet, 1)
}

set_linked_plane_2 :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	set_linked_plane(m, ship, planet, 2)
}

set_linked_plane_3 :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	set_linked_plane(m, ship, planet, 3)
}

set_linked_plane :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, plane: u8) {
	if ship.seek & 0x10 != 0 {
		return
	}
	ship.seek = 0x80
	planet[6] = 5
	cur := ship
	for {
		cur.plane = plane
		if cur.formation == 0 {
			return
		}
		cur = transmute(^Ship_Record)&m.ds[cur.formation]
	}
}

// 1000:3685 charge_planet_scatter.
// The name is inferred. Planet nibble 15 of the CS:331B table. The
// charge always runs. It is (0xFA - AL) shifted left once, plus 0x32.
// AL is the low byte of the distance, and that byte subtract wraps.
// The saved AX then returns when it is above 0x50. Otherwise this ship
// and each formation link store Y as planet X XOR planet Y, and X as
// that word XOR 0x1342. Zero ends the chain.

// @proc 1000:3685
// status: tested
// Odin: charge_planet_scatter
// 1000:3685      50                       PUSH AX
// 1000:3686      86 e0                    XCHG AH,AL
// 1000:3688      b0 fa                    MOV AL,0xfa
// 1000:368a      2a c4                    SUB AL,AH
// 1000:368c      32 e4                    XOR AH,AH
// 1000:368e      d1 e0                    SHL AX,1
// 1000:3690      05 32 00                 ADD AX,0x32
// 1000:3693      e8 e5 ec                 CALL 0x1000:237b
// 1000:3696      58                       POP AX
// 1000:3697      3d 50 00                 CMP AX,0x50
// 1000:369a      77 18                    JA 0x1000:36b4
// 1000:369c      57                       PUSH DI
// 1000:369d      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:36a0      33 44 03                 XOR AX,word ptr [SI + 0x3]
// 1000:36a3      89 45 03                 MOV word ptr [DI + 0x3],AX
// 1000:36a6      35 42 13                 XOR AX,0x1342
// 1000:36a9      89 45 01                 MOV word ptr [DI + 0x1],AX
// 1000:36ac      8b 7d 32                 MOV DI,word ptr [DI + 0x32]
// 1000:36af      23 ff                    AND DI,DI
// 1000:36b1      75 ea                    JNZ 0x1000:369d
// 1000:36b3      5f                       POP DI
// 1000:36b4      c3                       RET

charge_planet_scatter :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, ax: u16) {
	diff, _ := intrinsics.overflow_sub(u8(0xFA), u8(ax))
	amount := (u16(diff) << 1) + 0x32
	add_scaled_charge(ship, amount)
	if ax > 0x50 {
		return
	}
	px := u16(planet[1]) | u16(planet[2]) << 8
	py := u16(planet[3]) | u16(planet[4]) << 8
	y := px ~ py
	x := y ~ 0x1342
	cur := ship
	for {
		cur.y = y
		cur.x = x
		if cur.formation == 0 {
			return
		}
		cur = transmute(^Ship_Record)&m.ds[cur.formation]
	}
}

// 1000:3387 grant_planet_energy.
// The name is inferred. Planet nibble 2 of the CS:331B table. An
// impulse nibble of 4 or more returns. Seek bit 4 returns. A nonzero
// formation word adds 0x2EE to energy, then 0x3E8 is always added.
// Both adds wrap. Damage of 3 or more loses 3. Energy below 0x7530
// skips the clamps. Otherwise subtract 0xC8, and when the result is
// still at least 0xAFC8 subtract 0x28A, and when that is still at
// least 0xC350 store 0xC350. Planet byte 9 then increments, wrapping.
// Below 0x14 the procedure returns. Otherwise seek bit 7 is set, byte
// 9 becomes the next mix_rng low 3 bits plus 1, and lifetime becomes
// 0x1E.

// @proc 1000:3387
// status: tested
// Odin: grant_planet_energy
// 1000:3387      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:338a      24 0f                    AND AL,0xf
// 1000:338c      3c 04                    CMP AL,0x4
// 1000:338e      73 63                    JNC 0x1000:33f3
// 1000:3390      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:3394      75 5d                    JNZ 0x1000:33f3
// 1000:3396      83 7d 32 00              CMP word ptr [DI + 0x32],0x0
// 1000:339a      74 05                    JZ 0x1000:33a1
// 1000:339c      81 45 08 ee 02           ADD word ptr [DI + 0x8],0x2ee
// 1000:33a1      81 45 08 e8 03           ADD word ptr [DI + 0x8],0x3e8
// 1000:33a6      80 7d 0e 03              CMP byte ptr [DI + 0xe],0x3
// 1000:33aa      72 04                    JC 0x1000:33b0
// 1000:33ac      80 6d 0e 03              SUB byte ptr [DI + 0xe],0x3
// 1000:33b0      81 7d 08 30 75           CMP word ptr [DI + 0x8],0x7530
// 1000:33b5      72 1d                    JC 0x1000:33d4
// 1000:33b7      81 6d 08 c8 00           SUB word ptr [DI + 0x8],0xc8
// 1000:33bc      81 7d 08 c8 af           CMP word ptr [DI + 0x8],0xafc8
// 1000:33c1      72 11                    JC 0x1000:33d4
// 1000:33c3      81 6d 08 8a 02           SUB word ptr [DI + 0x8],0x28a
// 1000:33c8      81 7d 08 50 c3           CMP word ptr [DI + 0x8],0xc350
// 1000:33cd      72 05                    JC 0x1000:33d4
// 1000:33cf      c7 45 08 50 c3           MOV word ptr [DI + 0x8],0xc350
// 1000:33d4      fe 44 09                 INC byte ptr [SI + 0x9]
// 1000:33d7      80 7c 09 14              CMP byte ptr [SI + 0x9],0x14
// 1000:33db      72 16                    JC 0x1000:33f3
// 1000:33dd      80 4d 11 80              OR byte ptr [DI + 0x11],0x80
// 1000:33e1      c6 44 09 00              MOV byte ptr [SI + 0x9],0x0
// 1000:33e5      e8 92 0f                 CALL 0x1000:437a
// 1000:33e8      24 07                    AND AL,0x7
// 1000:33ea      fe c0                    INC AL
// 1000:33ec      88 44 09                 MOV byte ptr [SI + 0x9],AL
// 1000:33ef      c6 44 06 1e              MOV byte ptr [SI + 0x6],0x1e
// 1000:33f3      c3                       RET

grant_planet_energy :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	if ship.impulse & 0x0F >= 4 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	energy := ship.energy
	if ship.formation != 0 {
		energy, _ = intrinsics.overflow_add(energy, 0x2EE)
	}
	energy, _ = intrinsics.overflow_add(energy, 0x3E8)
	if ship.damage >= 3 {
		ship.damage -= 3
	}
	if energy >= 0x7530 {
		energy, _ = intrinsics.overflow_sub(energy, 0xC8)
		if energy >= 0xAFC8 {
			energy, _ = intrinsics.overflow_sub(energy, 0x28A)
			if energy >= 0xC350 {
				energy = 0xC350
			}
		}
	}
	ship.energy = energy
	count, _ := intrinsics.overflow_add(planet[9], 1)
	planet[9] = count
	if count < 0x14 {
		return
	}
	ship.seek |= 0x80
	ds := transmute(^DS_Segment)&m.ds
	roll := u8(mix_rng(ds)) & 7
	planet[9] = roll + 1
	planet[6] = 0x1E
}

// 1000:35fd balance_planet_energy.
// The name is inferred. Planet nibble 14 of the CS:331B table. An
// impulse nibble of 2 or more returns. Seek bit 4 returns. Energy at
// or below 0x2710, or get_mine bit 0, takes the low path: planet byte
// 9 of 0 returns, energy above 0xAFC8 skips the add, and otherwise
// energy adds 0x3E8 and byte 9 decrements. The high path subtracts
// 0x3E8 and increments byte 9 only when energy is at least 0x2EE0 and
// byte 9 is below 0xFA. The base check then runs. A nonzero base state
// returns. Byte 9 below 0x7D returns. Otherwise X and Y are swapped
// with the base, base energy becomes byte 9 times 0x64, the base state
// becomes 4, base byte 7 becomes byte 9 shifted right once, and the
// planet's first byte ORs in 0x0F.

// @proc 1000:35fd
// status: tested
// Odin: balance_planet_energy
// 1000:35fd      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:3600      24 0f                    AND AL,0xf
// 1000:3602      3c 02                    CMP AL,0x2
// 1000:3604      73 7e                    JNC 0x1000:3684
// 1000:3606      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:360a      75 78                    JNZ 0x1000:3684
// 1000:360c      81 7d 08 10 27           CMP word ptr [DI + 0x8],0x2710
// 1000:3611      77 17                    JA 0x1000:362a
// 1000:3613      80 7c 09 00              CMP byte ptr [SI + 0x9],0x0
// 1000:3617      74 6b                    JZ 0x1000:3684
// 1000:3619      81 7d 08 c8 af           CMP word ptr [DI + 0x8],0xafc8
// 1000:361e      77 25                    JA 0x1000:3645
// 1000:3620      81 45 08 e8 03           ADD word ptr [DI + 0x8],0x3e8
// 1000:3625      fe 4c 09                 DEC byte ptr [SI + 0x9]
// 1000:3628      eb 1b                    JMP 0x1000:3645
// 1000:362a      f6 45 22 01              TEST byte ptr [DI + 0x22],0x1
// 1000:362e      75 e3                    JNZ 0x1000:3613
// 1000:3630      81 7d 08 e0 2e           CMP word ptr [DI + 0x8],0x2ee0
// 1000:3635      72 0e                    JC 0x1000:3645
// 1000:3637      80 7c 09 fa              CMP byte ptr [SI + 0x9],0xfa
// 1000:363b      73 08                    JNC 0x1000:3645
// 1000:363d      81 6d 08 e8 03           SUB word ptr [DI + 0x8],0x3e8
// 1000:3642      fe 44 09                 INC byte ptr [SI + 0x9]
// 1000:3645      3e 80 7e 0d 00           CMP byte ptr DS:[BP + 0xd],0x0
// 1000:364a      75 38                    JNZ 0x1000:3684
// 1000:364c      80 7c 09 7d              CMP byte ptr [SI + 0x9],0x7d
// 1000:3650      72 32                    JC 0x1000:3684
// 1000:3652      3e 8b 46 01              MOV AX,word ptr DS:[BP + 0x1]
// 1000:3656      87 44 01                 XCHG AX,word ptr [SI + 0x1]
// 1000:3659      3e 89 46 01              MOV word ptr DS:[BP + 0x1],AX
// 1000:365d      3e 8b 46 03              MOV AX,word ptr DS:[BP + 0x3]
// 1000:3661      87 44 03                 XCHG AX,word ptr [SI + 0x3]
// 1000:3664      3e 89 46 03              MOV word ptr DS:[BP + 0x3],AX
// 1000:3668      8a 44 09                 MOV AL,byte ptr [SI + 0x9]
// 1000:366b      b4 64                    MOV AH,0x64
// 1000:366d      f6 e4                    MUL AH
// 1000:366f      3e 89 46 08              MOV word ptr DS:[BP + 0x8],AX
// 1000:3673      3e c6 46 0d 04           MOV byte ptr DS:[BP + 0xd],0x4
// 1000:3678      8a 44 09                 MOV AL,byte ptr [SI + 0x9]
// 1000:367b      d0 e8                    SHR AL,1
// 1000:367d      3e 88 46 07              MOV byte ptr DS:[BP + 0x7],AL
// 1000:3681      80 0c 0f                 OR byte ptr [SI],0xf
// 1000:3684      c3                       RET

balance_planet_energy :: proc(ship: ^Ship_Record, planet: ^[11]u8, base: ^[0x0E]u8) {
	if ship.impulse & 0x0F >= 2 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	take_low := (ship.energy <= 0x2710) || ((ship.get_mine & 1) != 0)
	if take_low {
		if planet[9] == 0 {
			return
		}
		if ship.energy <= 0xAFC8 {
			energy, _ := intrinsics.overflow_add(ship.energy, 0x3E8)
			ship.energy = energy
			count, _ := intrinsics.overflow_sub(planet[9], 1)
			planet[9] = count
		}
	} else if ship.energy >= 0x2EE0 && planet[9] < 0xFA {
		energy, _ := intrinsics.overflow_sub(ship.energy, 0x3E8)
		ship.energy = energy
		count, _ := intrinsics.overflow_add(planet[9], 1)
		planet[9] = count
	}
	if base[0x0D] != 0 {
		return
	}
	if planet[9] < 0x7D {
		return
	}
	px := u16(planet[1]) | u16(planet[2]) << 8
	bx := u16(base[1]) | u16(base[2]) << 8
	planet[1] = u8(bx)
	planet[2] = u8(bx >> 8)
	base[1] = u8(px)
	base[2] = u8(px >> 8)
	py := u16(planet[3]) | u16(planet[4]) << 8
	by := u16(base[3]) | u16(base[4]) << 8
	planet[3] = u8(by)
	planet[4] = u8(by >> 8)
	base[3] = u8(py)
	base[4] = u8(py >> 8)
	stock := u16(planet[9]) * 0x64
	base[8] = u8(stock)
	base[9] = u8(stock >> 8)
	base[0x0D] = 4
	base[7] = planet[9] >> 1
	planet[0] |= 0x0F
}

// 1000:3583 renew_ship.
// The name is inferred. Planet nibble 7 of the CS:331B table. An
// impulse nibble of 3 or more returns. Seek bit 4 returns. Energy
// above 0x7D0 returns. Otherwise invisibility becomes 0x63, energy
// 0x7530, torpedoes 0x0A, byte 0x2A becomes 9, seek becomes 0x80,
// damage becomes 0, and the planet lifetime becomes 0x3C.
// cap_weapons_cooldown runs on the ship. The next mix_rng low 2 bits,
// when zero, call place_planet_coords, store 0xFF at planet byte 0x0A,
// lifetime 0x0A, and byte 8 as 0.

// @proc 1000:3583
// status: tested
// Odin: renew_ship
// 1000:3583      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:3586      24 0f                    AND AL,0xf
// 1000:3588      3c 03                    CMP AL,0x3
// 1000:358a      73 47                    JNC 0x1000:35d3
// 1000:358c      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:3590      75 41                    JNZ 0x1000:35d3
// 1000:3592      81 7d 08 d0 07           CMP word ptr [DI + 0x8],0x7d0
// 1000:3597      77 3a                    JA 0x1000:35d3
// 1000:3599      c6 45 0f 63              MOV byte ptr [DI + 0xf],0x63
// 1000:359d      c7 45 08 30 75           MOV word ptr [DI + 0x8],0x7530
// 1000:35a2      c6 45 07 0a              MOV byte ptr [DI + 0x7],0xa
// 1000:35a6      c6 45 2a 09              MOV byte ptr [DI + 0x2a],0x9
// 1000:35aa      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:35ae      c6 44 06 3c              MOV byte ptr [SI + 0x6],0x3c
// 1000:35b2      c6 45 0e 00              MOV byte ptr [DI + 0xe],0x0
// 1000:35b6      e8 e8 01                 CALL 0x1000:37a1
// 1000:35b9      e8 be 0d                 CALL 0x1000:437a
// 1000:35bc      24 03                    AND AL,0x3
// 1000:35be      75 13                    JNZ 0x1000:35d3
// 1000:35c0      57                       PUSH DI
// 1000:35c1      55                       PUSH BP
// 1000:35c2      e8 35 0c                 CALL 0x1000:41fa
// 1000:35c5      5d                       POP BP
// 1000:35c6      5f                       POP DI
// 1000:35c7      c6 44 0a ff              MOV byte ptr [SI + 0xa],0xff
// 1000:35cb      c6 44 06 0a              MOV byte ptr [SI + 0x6],0xa
// 1000:35cf      c6 44 08 00              MOV byte ptr [SI + 0x8],0x0
// 1000:35d3      c3                       RET

renew_ship :: proc(m: ^Machine, ship: ^Ship_Record, planet_si: u16) {
	if ship.impulse & 0x0F >= 3 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	if ship.energy > 0x7D0 {
		return
	}
	planet := transmute(^[11]u8)&m.ds[planet_si]
	ship.invisibility = 0x63
	ship.energy = 0x7530
	ship.torpedoes = 0x0A
	ship.byte_2a = 9
	ship.seek = 0x80
	ship.damage = 0
	planet[6] = 0x3C
	cap_weapons_cooldown(ship)
	ds := transmute(^DS_Segment)&m.ds
	if u8(mix_rng(ds)) & 3 == 0 {
		place_planet_coords(m, planet_si)
		planet[0x0A] = 0xFF
		planet[6] = 0x0A
		planet[8] = 0
	}
}

// 1000:347b dispatch_planet_kind.
// The name is inferred. Planet nibble 6 of the CS:331B table. An
// impulse nibble of 3 or more returns. Seek bit 4 returns. The low 5
// bits of seek must be 0 or 0x0A. mix_rng's low nibble then selects
// the path.
// 0 stocks the base when its state is 4. A matching local_side stores
// 0x00F8 at sound_list. Any other state falls into the energy path.
// 1 through 4 take the energy path. It clears the byte at SI+0x0E.
// Packed planet records are 11 bytes, so that byte is the next
// record's Y low byte. Energy adds 0x2710 and the word wraps. At
// 0xC350 it clamps. Above 0x2EE0, or with bit 4 clear, the added
// energy stays. Otherwise energy becomes 0x88B8, invisibility 0x63,
// torpedoes 0x0F, byte 0x2A becomes 8, byte 0x29 becomes 1, damage
// becomes 0, and cap_weapons_cooldown runs.
// 5 through 7 store 0x14 torpedoes when the count is at most 0x0A.
// More than 0x0A falls into the energy path.
// 8 jumps to copy_base_position. That is a tail jump: the lifetime
// and seek stores below do not run. Seek 0x0A makes
// copy_base_position return immediately, because 0x0A is inside its
// 0x1B mask.
// 9 stores invisibility 0x63 when it is at most 0x5A. Above 0x5A
// falls into the energy path.
// 0x0A through 0x0D draw one X and one Y, each mix_rng masked with
// 0x3FFF, and store that pair on this ship and each formation link.
// Each ship then draws again. A low 3 bits of 0, with byte 0x29 bit 0
// clear, stores 1. The tail still uses the ship that entered.
// 0x0E and 0x0F store byte 0x2A as 0 when it was above 2, and as 0x0A
// otherwise, then clear get-mine.
// Every path except 8 sets the planet lifetime to 0x19 and seek to 0x80.

// @proc 1000:347b
// status: tested
// Odin: dispatch_planet_kind
// 1000:347b      8a 45 0b                 MOV AL,byte ptr [DI + 0xb]
// 1000:347e      24 0f                    AND AL,0xf
// 1000:3480      3c 03                    CMP AL,0x3
// 1000:3482      73 11                    JNC 0x1000:3495
// 1000:3484      f6 45 11 10              TEST byte ptr [DI + 0x11],0x10
// 1000:3488      75 0b                    JNZ 0x1000:3495
// 1000:348a      8a 45 11                 MOV AL,byte ptr [DI + 0x11]
// 1000:348d      24 1f                    AND AL,0x1f
// 1000:348f      74 05                    JZ 0x1000:3496
// 1000:3491      3c 0a                    CMP AL,0xa
// 1000:3493      74 01                    JZ 0x1000:3496
// 1000:3495      c3                       RET
// 1000:3496      e8 e1 0e                 CALL 0x1000:437a
// 1000:3499      24 0f                    AND AL,0xf
// 1000:349b      75 03                    JNZ 0x1000:34a0
// 1000:349d      e9 c4 00                 JMP 0x1000:3564
// 1000:34a0      3c 05                    CMP AL,0x5
// 1000:34a2      72 65                    JC 0x1000:3509
// 1000:34a4      3c 08                    CMP AL,0x8
// 1000:34a6      73 03                    JNC 0x1000:34ab
// 1000:34a8      e9 a1 00                 JMP 0x1000:354c
// 1000:34ab      3c 09                    CMP AL,0x9
// 1000:34ad      73 02                    JNC 0x1000:34b1
// 1000:34af      eb 99                    JMP 0x1000:344a
// 1000:34b1      3c 0a                    CMP AL,0xa
// 1000:34b3      73 03                    JNC 0x1000:34b8
// 1000:34b5      e9 a0 00                 JMP 0x1000:3558
// 1000:34b8      3c 0e                    CMP AL,0xe
// 1000:34ba      72 14                    JC 0x1000:34d0
// 1000:34bc      80 7d 2a 02              CMP byte ptr [DI + 0x2a],0x2
// 1000:34c0      b0 00                    MOV AL,0x0
// 1000:34c2      77 02                    JA 0x1000:34c6
// 1000:34c4      b0 0a                    MOV AL,0xa
// 1000:34c6      88 45 2a                 MOV byte ptr [DI + 0x2a],AL
// 1000:34c9      c6 45 22 00              MOV byte ptr [DI + 0x22],0x0
// 1000:34cd      eb 31                    JMP 0x1000:3500
// 1000:34cf      90                       NOP
// 1000:34d0      e8 a7 0e                 CALL 0x1000:437a
// 1000:34d3      25 ff 3f                 AND AX,0x3fff
// 1000:34d6      8b d0                    MOV DX,AX
// 1000:34d8      e8 9f 0e                 CALL 0x1000:437a
// 1000:34db      25 ff 3f                 AND AX,0x3fff
// 1000:34de      8b d8                    MOV BX,AX
// 1000:34e0      57                       PUSH DI
// 1000:34e1      89 55 01                 MOV word ptr [DI + 0x1],DX
// 1000:34e4      89 5d 03                 MOV word ptr [DI + 0x3],BX
// 1000:34e7      e8 90 0e                 CALL 0x1000:437a
// 1000:34ea      24 07                    AND AL,0x7
// 1000:34ec      75 0a                    JNZ 0x1000:34f8
// 1000:34ee      f6 45 29 01              TEST byte ptr [DI + 0x29],0x1
// 1000:34f2      75 04                    JNZ 0x1000:34f8
// 1000:34f4      c6 45 29 01              MOV byte ptr [DI + 0x29],0x1
// 1000:34f8      8b 7d 32                 MOV DI,word ptr [DI + 0x32]
// 1000:34fb      23 ff                    AND DI,DI
// 1000:34fd      75 e2                    JNZ 0x1000:34e1
// 1000:34ff      5f                       POP DI
// 1000:3500      c6 44 06 19              MOV byte ptr [SI + 0x6],0x19
// 1000:3504      c6 45 11 80              MOV byte ptr [DI + 0x11],0x80
// 1000:3508      c3                       RET
// 1000:3509      c6 44 0e 00              MOV byte ptr [SI + 0xe],0x0
// 1000:350d      81 45 08 10 27           ADD word ptr [DI + 0x8],0x2710
// 1000:3512      81 7d 08 50 c3           CMP word ptr [DI + 0x8],0xc350
// 1000:3517      72 07                    JC 0x1000:3520
// 1000:3519      c7 45 08 50 c3           MOV word ptr [DI + 0x8],0xc350
// 1000:351e      eb e0                    JMP 0x1000:3500
// 1000:3520      81 7d 08 e0 2e           CMP word ptr [DI + 0x8],0x2ee0
// 1000:3525      77 d9                    JA 0x1000:3500
// 1000:3527      f7 45 08 10 00           TEST word ptr [DI + 0x8],0x10
// 1000:352c      74 d2                    JZ 0x1000:3500
// 1000:352e      c7 45 08 b8 88           MOV word ptr [DI + 0x8],0x88b8
// 1000:3533      c6 45 0f 63              MOV byte ptr [DI + 0xf],0x63
// 1000:3537      c6 45 07 0f              MOV byte ptr [DI + 0x7],0xf
// 1000:353b      c6 45 2a 08              MOV byte ptr [DI + 0x2a],0x8
// 1000:353f      c6 45 29 01              MOV byte ptr [DI + 0x29],0x1
// 1000:3543      c6 45 0e 00              MOV byte ptr [DI + 0xe],0x0
// 1000:3547      e8 57 02                 CALL 0x1000:37a1
// 1000:354a      eb b4                    JMP 0x1000:3500
// 1000:354c      80 7d 07 0a              CMP byte ptr [DI + 0x7],0xa
// 1000:3550      77 b7                    JA 0x1000:3509
// 1000:3552      c6 45 07 14              MOV byte ptr [DI + 0x7],0x14
// 1000:3556      eb a8                    JMP 0x1000:3500
// 1000:3558      80 7d 0f 5a              CMP byte ptr [DI + 0xf],0x5a
// 1000:355c      77 ab                    JA 0x1000:3509
// 1000:355e      c6 45 0f 63              MOV byte ptr [DI + 0xf],0x63
// 1000:3562      eb 9c                    JMP 0x1000:3500
// 1000:3564      3e 80 7e 0d 04           CMP byte ptr [BP + 0xd],0x4
// 1000:3569      75 9e                    JNZ 0x1000:3509
// 1000:356b      87 f5                    XCHG BP,SI
// 1000:356d      fe 44 0a                 INC byte ptr [SI + 0xa]
// 1000:3570      a0 6f a2                 MOV AL,byte ptr [0xa26f]
// 1000:3573      3a 44 0b                 CMP AL,byte ptr [SI + 0xb]
// 1000:3576      87 ee                    XCHG SI,BP
// 1000:3578      75 06                    JNZ 0x1000:3580
// 1000:357a      c7 06 62 a2 f8 00        MOV word ptr [0xa262],0xf8
// 1000:3580      e9 7d ff                 JMP 0x1000:3500

dispatch_planet_kind :: proc(m: ^Machine, ship: ^Ship_Record, planet_si: u16, base: ^[0x0E]u8) {
	if ship.impulse & 0x0F >= 3 {
		return
	}
	if ship.seek & 0x10 != 0 {
		return
	}
	low := ship.seek & 0x1F
	if low != 0 && low != 0x0A {
		return
	}
	ds := transmute(^DS_Segment)&m.ds
	planet := transmute(^[11]u8)&m.ds[planet_si]
	roll := u8(mix_rng(ds)) & 0x0F
	if roll == 0 {
		if base[0x0D] == 4 {
			stock, _ := intrinsics.overflow_add(base[0x0A], 1)
			base[0x0A] = stock
			if ds.local_side == base[0x0B] {
				ds.sound_list = 0x00F8
			}
			finish_planet_dispatch(ship, planet)
			return
		}
		add_planet_dispatch_energy(m, ship, planet, planet_si)
		return
	}
	if roll < 5 {
		add_planet_dispatch_energy(m, ship, planet, planet_si)
		return
	}
	if roll < 8 {
		if ship.torpedoes > 0x0A {
			add_planet_dispatch_energy(m, ship, planet, planet_si)
			return
		}
		ship.torpedoes = 0x14
		finish_planet_dispatch(ship, planet)
		return
	}
	if roll == 8 {
		copy_base_position(m, ship, planet, base)
		return
	}
	if roll == 9 {
		if ship.invisibility > 0x5A {
			add_planet_dispatch_energy(m, ship, planet, planet_si)
			return
		}
		ship.invisibility = 0x63
		finish_planet_dispatch(ship, planet)
		return
	}
	if roll < 0x0E {
		dispatch_planet_relocate(m, ship, planet)
		return
	}
	value: u8 = 0
	if ship.byte_2a <= 2 {
		value = 0x0A
	}
	ship.byte_2a = value
	ship.get_mine = 0
	finish_planet_dispatch(ship, planet)
}

// 1000:3500. Shared tail of dispatch_planet_kind. Not its own address.
finish_planet_dispatch :: proc(ship: ^Ship_Record, planet: ^[11]u8) {
	planet[6] = 0x19
	ship.seek = 0x80
}

// 1000:3509. Energy path of dispatch_planet_kind. Not its own address.
// The byte at SI+0x0E is cleared before the add, including when a
// torpedo, invisibility, or base path falls through to here.
add_planet_dispatch_energy :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, planet_si: u16) {
	m.ds[add16(planet_si, 0x0E)] = 0
	energy, _ := intrinsics.overflow_add(ship.energy, 0x2710)
	ship.energy = energy
	if energy >= 0xC350 {
		ship.energy = 0xC350
		finish_planet_dispatch(ship, planet)
		return
	}
	if energy > 0x2EE0 {
		finish_planet_dispatch(ship, planet)
		return
	}
	if (energy & 0x10) == 0 {
		finish_planet_dispatch(ship, planet)
		return
	}
	ship.energy = 0x88B8
	ship.invisibility = 0x63
	ship.torpedoes = 0x0F
	ship.byte_2a = 8
	ship.byte_29 = 1
	ship.damage = 0
	cap_weapons_cooldown(ship)
	finish_planet_dispatch(ship, planet)
}

// 1000:34d0. Relocate path of dispatch_planet_kind. Not its own address.
// X and Y are drawn once and shared. Each ship draws its own flag.
dispatch_planet_relocate :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8) {
	ds := transmute(^DS_Segment)&m.ds
	x := mix_rng(ds) & 0x3FFF
	y := mix_rng(ds) & 0x3FFF
	cur := ship
	for {
		cur.x = x
		cur.y = y
		if (u8(mix_rng(ds)) & 7) == 0 && (cur.byte_29 & 1) == 0 {
			cur.byte_29 = 1
		}
		if cur.formation == 0 {
			break
		}
		cur = transmute(^Ship_Record)&m.ds[cur.formation]
	}
	finish_planet_dispatch(ship, planet)
}

// 1000:3247 scan_near_planets.
// The name is inferred. 1000:3225 reads the ship plane and 1000:3228
// selects that level's planet array. CX is objects_per_level,
// zero-extended, then shifted right once. A zero result would wrap
// the DEC/JZ loop through 65536 visits. This port visits nothing.
// An even frame_count low byte starts at the second record. Each
// step adds 0x16, so one frame sees every other packed record.
// Shift-4 distance above 0x190 goes to the contact tail. Otherwise
// the planet byte is ORed with team_tag, and the low nibble is read
// after that OR. Distance above 0xFA also goes to the tail.
// Nibble 0 and nibble 15 call the kind handler with the distance
// still in AX. The other nibbles require distance at most 0x46, seek
// low 5 bits other than 1, and planet_team_flag set. When byte 0x29
// is 3, a nibble below 0x0A stores the ship team and clears that
// byte. Nibbles 0x0A through 0x0D do not. Nibble 0x0E does only when
// the base plane matches the planet. The handler then runs. The tail
// calls planet_team_flag again and, when it is set, mark_planet_contact.

// @proc 1000:3247
// status: tested
// Odin: scan_near_planets
// 1000:3247      87 f7                    XCHG DI,SI
// 1000:3249      e8 d9 ff                 CALL 0x1000:3225
// 1000:324c      87 f7                    XCHG DI,SI
// 1000:324e      d1 e9                    SHR CX,0x1
// 1000:3250      f6 06 d2 89 01           TEST byte ptr [0x89d2],0x1
// 1000:3255      75 03                    JNZ 0x1000:325a
// 1000:3257      83 c6 0b                 ADD SI,0xb
// 1000:325a      51                       PUSH CX
// 1000:325b      b1 04                    MOV CL,0x4
// 1000:325d      e8 64 f1                 CALL 0x1000:23c4
// 1000:3260      50                       PUSH AX
// 1000:3261      3d 90 01                 CMP AX,0x190
// 1000:3264      77 64                    JA 0x1000:32ca
// 1000:3266      8a 1e 82 a2              MOV BL,byte ptr [0xa282]
// 1000:326a      08 1c                    OR byte ptr [SI],BL
// 1000:326c      3d fa 00                 CMP AX,0xfa
// 1000:326f      77 59                    JA 0x1000:32ca
// 1000:3271      8a 1c                    MOV BL,byte ptr [SI]
// 1000:3273      81 e3 0f 00              AND BX,0xf
// 1000:3277      74 4a                    JZ 0x1000:32c3
// 1000:3279      80 fb 0e                 CMP BL,0xe
// 1000:327c      74 05                    JZ 0x1000:3283
// 1000:327e      80 fb 0d                 CMP BL,0xd
// 1000:3281      77 40                    JA 0x1000:32c3
// 1000:3283      3d 46 00                 CMP AX,0x46
// 1000:3286      77 42                    JA 0x1000:32ca
// 1000:3288      8a 45 11                 MOV AL,byte ptr [DI + 0x11]
// 1000:328b      24 1f                    AND AL,0x1f
// 1000:328d      3c 01                    CMP AL,0x1
// 1000:328f      74 39                    JZ 0x1000:32ca
// 1000:3291      87 f7                    XCHG DI,SI
// 1000:3293      e8 c1 0c                 CALL 0x1000:3f57
// 1000:3296      87 f7                    XCHG DI,SI
// 1000:3298      75 30                    JNZ 0x1000:32ca
// 1000:329a      80 7d 29 03              CMP byte ptr [DI + 0x29],0x3
// 1000:329e      75 23                    JNZ 0x1000:32c3
// 1000:32a0      8a 04                    MOV AL,byte ptr [SI]
// 1000:32a2      24 0f                    AND AL,0xf
// 1000:32a4      3c 0a                    CMP AL,0xa
// 1000:32a6      72 11                    JC 0x1000:32b9
// 1000:32a8      3c 0d                    CMP AL,0xd
// 1000:32aa      76 17                    JBE 0x1000:32c3
// 1000:32ac      3c 0e                    CMP AL,0xe
// 1000:32ae      75 09                    JNZ 0x1000:32b9
// 1000:32b0      3e 8a 46 05              MOV AL,byte ptr [BP + 0x5]
// 1000:32b4      3a 44 05                 CMP AL,byte ptr [SI + 0x5]
// 1000:32b7      75 0a                    JNZ 0x1000:32c3
// 1000:32b9      c6 45 29 00              MOV byte ptr [DI + 0x29],0x0
// 1000:32bd      8a 45 18                 MOV AL,byte ptr [DI + 0x18]
// 1000:32c0      88 44 0a                 MOV byte ptr [SI + 0xa],AL
// 1000:32c3      03 db                    ADD BX,BX
// 1000:32c5      2e ff 97 1b 33           CALL word ptr CS:[BX + 0x331b]
// 1000:32ca      87 f7                    XCHG DI,SI
// 1000:32cc      e8 88 0c                 CALL 0x1000:3f57
// 1000:32cf      87 f7                    XCHG DI,SI
// 1000:32d1      58                       POP AX
// 1000:32d2      75 03                    JNZ 0x1000:32d7
// 1000:32d4      e8 0e 00                 CALL 0x1000:32e5
// 1000:32d7      83 c6 0b                 ADD SI,0xb
// 1000:32da      83 c6 0b                 ADD SI,0xb
// 1000:32dd      59                       POP CX
// 1000:32de      49                       DEC CX
// 1000:32df      74 03                    JZ 0x1000:32e4
// 1000:32e1      e9 76 ff                 JMP 0x1000:325a
// 1000:32e4      c3                       RET

scan_near_planets :: proc(m: ^Machine, ship_di, base_bp: u16) {
	ds := transmute(^DS_Segment)&m.ds
	ship := transmute(^Ship_Record)&m.ds[ship_di]
	base := transmute(^[0x0E]u8)&m.ds[base_bp]
	_, count := planet_array_for_level(ds, ship.plane)
	// SHR CX, 1. A zero count would wrap the DEC/JZ loop through
	// 65536 visits. This port visits nothing.
	count >>= 1
	if count == 0 {
		return
	}
	si := u16(offset_of(DS_Segment, planets))
	if ship.plane == 1 {
		si = add16(si, 0x370)
	} else if ship.plane == 2 {
		si = add16(si, 0x6E0)
	} else if ship.plane >= 3 {
		si = add16(si, 0xA50)
	}
	if u8(ds.frame_count) & 1 == 0 {
		si = add16(si, 0x0B)
	}
	for _ in 0 ..< count {
		visit_planet_kind(m, ship, ship_di, si, base)
		si = add16(si, 0x16)
	}
}

// One planet inside scan_near_planets. Not its own address.
visit_planet_kind :: proc(m: ^Machine, ship: ^Ship_Record, ship_di, planet_si: u16, base: ^[0x0E]u8) {
	ax, _ := distance_if_same_plane(m, planet_si, ship_di, 4)
	planet := transmute(^[11]u8)&m.ds[planet_si]
	if ax > 0x190 {
		finish_planet_scan(m, ship, planet, ax)
		return
	}
	ds := transmute(^DS_Segment)&m.ds
	planet[0] |= ds.team_tag
	if ax > 0xFA {
		finish_planet_scan(m, ship, planet, ax)
		return
	}
	nibble := planet[0] & 0x0F
	if nibble != 0 && nibble != 0x0F {
		if ax > 0x46 {
			finish_planet_scan(m, ship, planet, ax)
			return
		}
		if ship.seek & 0x1F == 1 {
			finish_planet_scan(m, ship, planet, ax)
			return
		}
		if !planet_team_flag(ship, planet) {
			finish_planet_scan(m, ship, planet, ax)
			return
		}
		if ship.byte_29 == 3 {
			kind := planet[0] & 0x0F
			assign := false
			if kind < 0x0A {
				assign = true
			} else if kind <= 0x0D {
				assign = false
			} else if kind != 0x0E {
				assign = true
			} else if base[5] == planet[5] {
				assign = true
			}
			if assign {
				ship.byte_29 = 0
				planet[0x0A] = ship.team
			}
		}
	}
	call_planet_kind(m, ship, planet, planet_si, base, nibble, ax)
	finish_planet_scan(m, ship, planet, ax)
}

// 1000:32c3. The CS:331B call inside scan_near_planets.
call_planet_kind :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, planet_si: u16, base: ^[0x0E]u8, nibble: u8, ax: u16) {
	switch nibble {
	case 0:
		charge_planet_distance(ship, ax)
	case 1:
		charge_invisibility(ship, planet)
	case 2:
		grant_planet_energy(m, ship, planet)
	case 3:
		raise_byte_2a(m, ship, planet)
	case 4:
		copy_base_position(m, ship, planet, base)
	case 5:
		stock_torpedoes(ship, planet)
	case 6:
		dispatch_planet_kind(m, ship, planet_si, base)
	case 7:
		renew_ship(m, ship, planet_si)
	case 8, 9:
		ignore_planet_kind()
	case 10:
		set_linked_plane_0(m, ship, planet)
	case 11:
		set_linked_plane_1(m, ship, planet)
	case 12:
		set_linked_plane_2(m, ship, planet)
	case 13:
		set_linked_plane_3(m, ship, planet)
	case 14:
		balance_planet_energy(ship, planet, base)
	case 15:
		charge_planet_scatter(m, ship, planet, ax)
	}
}

// 1000:32ca. Second team-flag test, then mark_planet_contact when it is set.
finish_planet_scan :: proc(m: ^Machine, ship: ^Ship_Record, planet: ^[11]u8, ax: u16) {
	if planet_team_flag(ship, planet) {
		mark_planet_contact(m, ship, planet, ax)
	}
}

// 1000:31f0 scan_side_planets.
// The name is inferred. Four sides, four ships each. team_tag starts
// at 0x80 and current_side at 0. A ship whose flag bit 7 is set is
// passed to scan_near_planets with that side's base. DI steps by
// 0x3B and BP by 0x0E. After the four ships, team_tag shifts right
// and current_side increments. Both loops are CX = 4.

// @proc 1000:31f0
// status: tested
// Odin: scan_side_planets
// 1000:31f0      b9 04 00                 MOV CX,0x4
// 1000:31f3      bf 64 8c                 MOV DI,0x8c64
// 1000:31f6      bd 14 90                 MOV BP,0x9014
// 1000:31f9      c6 06 82 a2 80           MOV byte ptr [0xa282],0x80
// 1000:31fe      c6 06 74 a2 00           MOV byte ptr [0xa274],0x0
// 1000:3203      51                       PUSH CX
// 1000:3204      b9 04 00                 MOV CX,0x4
// 1000:3207      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:320a      74 05                    JZ 0x1000:3211
// 1000:320c      51                       PUSH CX
// 1000:320d      e8 37 00                 CALL 0x1000:3247
// 1000:3210      59                       POP CX
// 1000:3211      83 c7 3b                 ADD DI,0x3b
// 1000:3214      e2 f1                    LOOP 0x1000:3207
// 1000:3216      59                       POP CX
// 1000:3217      83 c5 0e                 ADD BP,0xe
// 1000:321a      d0 2e 82 a2              SHR byte ptr [0xa282],0x1
// 1000:321e      fe 06 74 a2              INC byte ptr [0xa274]
// 1000:3222      e2 df                    LOOP 0x1000:3203
// 1000:3224      c3                       RET

scan_side_planets :: proc(m: ^Machine) {
	ds := transmute(^DS_Segment)&m.ds
	di := u16(offset_of(DS_Segment, ships))
	bp := u16(offset_of(DS_Segment, bases))
	ds.team_tag = 0x80
	ds.current_side = 0
	for _ in 0 ..< 4 {
		for _ in 0 ..< 4 {
			ship := transmute(^Ship_Record)&m.ds[di]
			if ship.flags & 0x80 != 0 {
				scan_near_planets(m, di, bp)
			}
			di = add16(di, 0x3B)
		}
		bp = add16(bp, 0x0E)
		ds.team_tag >>= 1
		side, _ := intrinsics.overflow_add(ds.current_side, 1)
		ds.current_side = side
	}
}

// 1000:2b5b step_frame.
// The name is inferred. One frame of world contact, in this order:
// approach_bases, cancel_shots_between_sides, walk_shots,
// meet_ships_between_sides, scan_side_planets, sweep_ship_mines,
// walk_base_shots, and tend_extra_records.

// @proc 1000:2b5b
// status: tested
// Odin: step_frame
// 1000:2b5b      e8 c0 00                 CALL 0x1000:2c1e
// 1000:2b5e      e8 92 03                 CALL 0x1000:2ef3
// 1000:2b61      e8 9e 02                 CALL 0x1000:2e02
// 1000:2b64      e8 fe 03                 CALL 0x1000:2f65
// 1000:2b67      e8 86 06                 CALL 0x1000:31f0
// 1000:2b6a      e8 7f 05                 CALL 0x1000:30ec
// 1000:2b6d      e8 37 00                 CALL 0x1000:2ba7
// 1000:2b70      e8 42 0b                 CALL 0x1000:36b5
// 1000:2b73      c3                       RET

step_frame :: proc(m: ^Machine) {
	approach_bases(m)
	cancel_shots_between_sides(m)
	walk_shots(m)
	meet_ships_between_sides(m)
	scan_side_planets(m)
	sweep_ship_mines(m)
	walk_base_shots(m)
	tend_extra_records(m)
}

// 1000:3e85 steer_shot.
// The name is inferred. SI is one ship. The low byte of the shot heading
// is saved at byte_a281. BX starts at 0x0BB8. Each base with a nonzero
// energy word, a different team, and a matching fire-control side is
// measured from the shot object at SI+0x19. Fire control matches when it
// equals the ship's own side, or when it equals the base's side byte.
// Each living ship of a different team is measured the same way. Flag bit
// 4 on that ship skips it on an odd frame. Fire control matches when it
// equals this ship's own side, or the target's own side. A distance at
// or below BX replaces BX and stores that heading nibble at byte_a281.
// A later equal distance replaces the earlier one. Bases are visited
// before ships.
//
// Shot bits 0x44 then shift BX right twice. At 0x190 or below, the saved
// heading replaces the current low byte before the step. Otherwise the
// current low nibble steps toward the saved heading. The step is the same
// gap rule as slew_heading, and only the low byte is stored. The high
// byte of the shot heading stays. byte_a281 keeps the chosen heading,
// not the stepped nibble. The returned word is the BX left for the
// caller: the closest distance, quartered when shot bits 0x44 are set.

// @proc 1000:3e85
// status: tested
// Odin: steer_shot
// 1000:3e85  FUN_1000_3e85:
// 1000:3e85      8a 44 1f                 MOV AL,byte ptr [SI + 0x1f]
// 1000:3e88      a2 81 a2                 MOV [0xa281],AL
// 1000:3e8b      b9 04 00                 MOV CX,0x4
// 1000:3e8e      bf 14 90                 MOV DI,0x9014
// 1000:3e91      56                       PUSH SI
// 1000:3e92      bb b8 0b                 MOV BX,0xbb8
// 1000:3e95  LAB_1000_3e95:
// 1000:3e95      83 7d 08 00              CMP word ptr [DI + 0x8],0x0
// 1000:3e99      74 2b                    JZ 0x1000:3ec6
// 1000:3e9b      8a 44 18                 MOV AL,byte ptr [SI + 0x18]
// 1000:3e9e      38 45 0c                 CMP byte ptr [DI + 0xc],AL
// 1000:3ea1      74 23                    JZ 0x1000:3ec6
// 1000:3ea3      8a 44 2b                 MOV AL,byte ptr [SI + 0x2b]
// 1000:3ea6      3a 44 17                 CMP AL,byte ptr [SI + 0x17]
// 1000:3ea9      74 05                    JZ 0x1000:3eb0
// 1000:3eab      3a 45 0b                 CMP AL,byte ptr [DI + 0xb]
// 1000:3eae      75 16                    JNZ 0x1000:3ec6
// 1000:3eb0  LAB_1000_3eb0:
// 1000:3eb0      51                       PUSH CX
// 1000:3eb1      56                       PUSH SI
// 1000:3eb2      83 c6 19                 ADD SI,0x19
// 1000:3eb5      53                       PUSH BX
// 1000:3eb6      e8 6d eb                 CALL 0x1000:2a26
// 1000:3eb9      5b                       POP BX
// 1000:3eba      5e                       POP SI
// 1000:3ebb      3b c3                    CMP AX,BX
// 1000:3ebd      77 06                    JA 0x1000:3ec5
// 1000:3ebf      8b d8                    MOV BX,AX
// 1000:3ec1      88 2e 81 a2              MOV byte ptr [0xa281],CH
// 1000:3ec5  LAB_1000_3ec5:
// 1000:3ec5      59                       POP CX
// 1000:3ec6  LAB_1000_3ec6:
// 1000:3ec6      83 c7 0e                 ADD DI,0xe
// 1000:3ec9      e2 ca                    LOOP 0x1000:3e95
// 1000:3ecb      5e                       POP SI
// 1000:3ecc      bf 64 8c                 MOV DI,0x8c64
// 1000:3ecf      b9 10 00                 MOV CX,0x10
// 1000:3ed2  LAB_1000_3ed2:
// 1000:3ed2      8a 44 18                 MOV AL,byte ptr [SI + 0x18]
// 1000:3ed5      38 45 18                 CMP byte ptr [DI + 0x18],AL
// 1000:3ed8      74 34                    JZ 0x1000:3f0e
// 1000:3eda      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:3edd      74 2f                    JZ 0x1000:3f0e
// 1000:3edf      f6 05 10                 TEST byte ptr [DI],0x10
// 1000:3ee2      74 07                    JZ 0x1000:3eeb
// 1000:3ee4      f6 06 d2 89 01           TEST byte ptr [0x89d2],0x1
// 1000:3ee9      75 23                    JNZ 0x1000:3f0e
// 1000:3eeb  LAB_1000_3eeb:
// 1000:3eeb      8a 44 2b                 MOV AL,byte ptr [SI + 0x2b]
// 1000:3eee      3a 44 17                 CMP AL,byte ptr [SI + 0x17]
// 1000:3ef1      74 05                    JZ 0x1000:3ef8
// 1000:3ef3      3a 45 17                 CMP AL,byte ptr [DI + 0x17]
// 1000:3ef6      75 16                    JNZ 0x1000:3f0e
// 1000:3ef8  LAB_1000_3ef8:
// 1000:3ef8      51                       PUSH CX
// 1000:3ef9      56                       PUSH SI
// 1000:3efa      83 c6 19                 ADD SI,0x19
// 1000:3efd      53                       PUSH BX
// 1000:3efe      e8 25 eb                 CALL 0x1000:2a26
// 1000:3f01      5b                       POP BX
// 1000:3f02      5e                       POP SI
// 1000:3f03      3b c3                    CMP AX,BX
// 1000:3f05      77 06                    JA 0x1000:3f0d
// 1000:3f07      8b d8                    MOV BX,AX
// 1000:3f09      88 2e 81 a2              MOV byte ptr [0xa281],CH
// 1000:3f0d  LAB_1000_3f0d:
// 1000:3f0d      59                       POP CX
// 1000:3f0e  LAB_1000_3f0e:
// 1000:3f0e      83 c7 3b                 ADD DI,0x3b
// 1000:3f11      e2 bf                    LOOP 0x1000:3ed2
// 1000:3f13      f6 44 19 44              TEST byte ptr [SI + 0x19],0x44
// 1000:3f17      74 04                    JZ 0x1000:3f1d
// 1000:3f19      d1 eb                    SHR BX,0x1
// 1000:3f1b      d1 eb                    SHR BX,0x1
// 1000:3f1d  LAB_1000_3f1d:
// 1000:3f1d      8a 2e 81 a2              MOV CH,byte ptr [0xa281]
// 1000:3f21      8a 4c 1f                 MOV CL,byte ptr [SI + 0x1f]
// 1000:3f24      81 fb 90 01              CMP BX,0x190
// 1000:3f28      77 02                    JA 0x1000:3f2c
// 1000:3f2a      8a cd                    MOV CL,CH
// 1000:3f2c  LAB_1000_3f2c:
// 1000:3f2c      80 e1 0f                 AND CL,0xf
// 1000:3f2f      2a e9                    SUB CH,CL
// 1000:3f31      74 1d                    JZ 0x1000:3f50
// 1000:3f33      79 03                    JNS 0x1000:3f38
// 1000:3f35      80 c5 10                 ADD CH,0x10
// 1000:3f38  LAB_1000_3f38:
// 1000:3f38      fe c1                    INC CL
// 1000:3f3a      80 fd 04                 CMP CH,0x4
// 1000:3f3d      76 11                    JBE 0x1000:3f50
// 1000:3f3f      fe c1                    INC CL
// 1000:3f41      80 fd 08                 CMP CH,0x8
// 1000:3f44      76 0a                    JBE 0x1000:3f50
// 1000:3f46      80 e9 04                 SUB CL,0x4
// 1000:3f49      80 fd 0b                 CMP CH,0xb
// 1000:3f4c      76 02                    JBE 0x1000:3f50
// 1000:3f4e      fe c1                    INC CL
// 1000:3f50  LAB_1000_3f50:
// 1000:3f50      80 e1 0f                 AND CL,0xf
// 1000:3f53      88 4c 1f                 MOV byte ptr [SI + 0x1f],CL
// 1000:3f56      c3                       RET

steer_shot :: proc(m: ^Machine, si: u16) -> u16 {
	ds := transmute(^DS_Segment)&m.ds
	ship := transmute(^Ship_Record)&m.ds[si]
	ds.byte_a281 = u8(ship.shot_heading)
	best: u16 = 0x0BB8
	shot := add16(si, 0x19)

	base_off := u16(offset_of(DS_Segment, bases))
	for b in 0 ..< 4 {
		base := &ds.bases[b]
		energy := u16(base[8]) | u16(base[9]) << 8
		if energy != 0 && base[0x0C] != ship.team {
			if ship.fire_control == ship.own_side || ship.fire_control == base[0x0B] {
				ax, cx := range_heading(m, shot, base_off)
				if ax <= best {
					best = ax
					ds.byte_a281 = u8(cx >> 8)
				}
			}
		}
		base_off = add16(base_off, 0x0E)
	}

	di := u16(offset_of(DS_Segment, ships))
	for _ in 0 ..< 16 {
		target := transmute(^Ship_Record)&m.ds[di]
		if target.team != ship.team && (target.flags & 0x80) != 0 {
			odd_frame := (ds.frame_count & 1) != 0
			if (target.flags & 0x10) == 0 || !odd_frame {
				if ship.fire_control == ship.own_side || ship.fire_control == target.own_side {
					ax, cx := range_heading(m, shot, di)
					if ax <= best {
						best = ax
						ds.byte_a281 = u8(cx >> 8)
					}
				}
			}
		}
		di = add16(di, 0x3B)
	}

	if (ship.shot & 0x44) != 0 {
		best >>= 1
		best >>= 1
	}

	ch := ds.byte_a281
	cl := u8(ship.shot_heading)
	if best <= 0x190 {
		cl = ch
	}
	cl &= 0x0F
	gap, _ := intrinsics.overflow_sub(ch, cl)
	if gap != 0 {
		if gap >= 0x80 {
			gap, _ = intrinsics.overflow_add(gap, 0x10)
		}
		cl, _ = intrinsics.overflow_add(cl, 1)
		if gap > 4 {
			cl, _ = intrinsics.overflow_add(cl, 1)
			if gap > 8 {
				cl, _ = intrinsics.overflow_sub(cl, 4)
				if gap > 0x0B {
					cl, _ = intrinsics.overflow_add(cl, 1)
				}
			}
		}
	}
	ship.shot_heading = (ship.shot_heading & 0xFF00) | u16(cl & 0x0F)
	return best
}

// Not its own address. DI and CX as 1000:3225 leaves them: the planet
// array for the ship's plane, and objects_per_level.
planet_scan :: proc(ds: ^DS_Segment, si: u16) -> (di: u16, count: u16) {
	raw := transmute(^[DS_SIZE]u8)ds
	_, count = planet_array_for_record(ds, si)
	di = u16(offset_of(DS_Segment, planets))
	plane := raw[add16(si, 5)]
	if plane == 1 {
		di = add16(di, 0x370)
	} else if plane == 2 {
		di = add16(di, 0x6E0)
	} else if plane >= 3 {
		di = add16(di, 0xA50)
	}
	return
}

// Not its own address. The repeated planet walk in 1000:39bf. The team
// tag must be set in the planet byte, the low nibble must match, and
// planet_team_flag must be set. A match leaves BX as that distance, so
// the next planet has to be closer. A miss leaves the limit alone.
pace_tagged_planets :: proc(m: ^Machine, si: u16, team_tag, nibble: u8, limit: u16) -> u16 {
	ds := transmute(^DS_Segment)&m.ds
	ship := transmute(^Ship_Record)&m.ds[si]
	di, count := planet_scan(ds, si)
	left := limit
	for _ in 0 ..< int(count) {
		planet := transmute(^[11]u8)&m.ds[di]
		if (team_tag & planet[0]) != 0 && (planet[0] & 0x0F) == nibble && planet_team_flag(ship, planet) {
			left = paced_seek(m, si, di, left)
		}
		di = add16(di, 0x0B)
	}
	return left
}

// 1000:39bf dispatch_seek.
// The name is inferred. SI is the ship. AL is the seek low 5 bits. AH is
// the side's team tag, saved by the caller across the shot steer. Incoming
// BX is compared only by kind 0x0D. The returned word is the BX that kind
// leaves. A paced match shrinks it, kind 4 with no energy leaves the base
// offset, and a close join leaves the step-table offset.
// Seek distance is stored as 0xFFFF before the kind test.
//
// 1 seeks the nearest planet whose type byte lacks the team tag, inside
// 0x270F. The first such planet drops the "nothing found" sentinel even
// when it is too far. Nothing found stores seek 0x80.
// 2, 3, 5, 9, 0x0A, and 0x0E pace planets whose low nibble is 2, 3, 1, 5,
// 6, or 0x0E. 0x0B does that for nibble 7 only when energy is at most
// 0x0BB8, and its limit is 0x4E20. 0x0E uses that limit too. The others
// use 0x3E80.
// 4 reads this side's base. Energy 0 stores seek 0x80. Otherwise the base
// distance is stored, and at 0x3E80 or below the heading is stored. Planets
// of nibble 4 are then paced against that base distance.
// 6 seeks the nearest enemy base whose fire control matches, discounts the
// distance, and turns the heading as the discounted value gets closer.
// 7 seeks the nearest enemy ship and may pull the desired impulse down.
// 8 seeks the nearest enemy ship and offsets the heading by the ship's X.
// 0x0C paces a planet of nibble 0x0A through 0x0D when that nibble's base
// still has energy. current_side is restored after the base read.
// 0x0D seeks the homing record at SI+0x2C. Incoming BX above 0xFFF0 stores
// seek 0x80. A distance at or below 0x28 also clears impulse.
// Bit 0x10, when no earlier kind matched, joins the ship indexed by the
// low 2 bits of this side. Farther than 0xFA only stores the heading.
// Inside that, both byte 0x34 values become 1, this ship copies the
// target's place, warp, heading, and impulse, and is linked at the end of
// a chain of at most two hops. The step uses speed 0x0B and that copied
// heading plus 4, plus 8 for one hop, minus 4 for a second hop. The two
// ships then share energy, torpedoes, and invisibility.
//
// 1000:1ece is not called. Its tables are the four bases at 3a63 and
// 3ce7, and the four ship sides at 3d5c. current_side is masked with 3.

// @proc 1000:39bf
// status: tested
// Odin: dispatch_seek
// 1000:39bf  FUN_1000_39bf:
// 1000:39bf      c7 44 12 ff ff           MOV word ptr [SI + 0x12],0xffff
// 1000:39c4      3c 01                    CMP AL,0x1
// 1000:39c6      75 3b                    JNZ 0x1000:3a03
// 1000:39c8      e8 5a f8                 CALL 0x1000:3225
// 1000:39cb      bb 40 9c                 MOV BX,0x9c40
// 1000:39ce  LAB_1000_39ce:
// 1000:39ce      51                       PUSH CX
// 1000:39cf      50                       PUSH AX
// 1000:39d0      22 25                    AND AH,byte ptr [DI]
// 1000:39d2      75 1d                    JNZ 0x1000:39f1
// 1000:39d4      81 fb 40 9c              CMP BX,0x9c40
// 1000:39d8      75 01                    JNZ 0x1000:39db
// 1000:39da      4b                       DEC BX
// 1000:39db  LAB_1000_39db:
// 1000:39db      53                       PUSH BX
// 1000:39dc      e8 47 f0                 CALL 0x1000:2a26
// 1000:39df      5b                       POP BX
// 1000:39e0      3b c3                    CMP AX,BX
// 1000:39e2      77 0d                    JA 0x1000:39f1
// 1000:39e4      3d 0f 27                 CMP AX,0x270f
// 1000:39e7      77 08                    JA 0x1000:39f1
// 1000:39e9      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:39ec      8b d8                    MOV BX,AX
// 1000:39ee      e8 d0 05                 CALL 0x1000:3fc1
// 1000:39f1  LAB_1000_39f1:
// 1000:39f1      58                       POP AX
// 1000:39f2      59                       POP CX
// 1000:39f3      83 c7 0b                 ADD DI,0xb
// 1000:39f6      e2 d6                    LOOP 0x1000:39ce
// 1000:39f8      81 fb 40 9c              CMP BX,0x9c40
// 1000:39fc      75 04                    JNZ 0x1000:3a02
// 1000:39fe      c6 44 11 80              MOV byte ptr [SI + 0x11],0x80
// 1000:3a02  LAB_1000_3a02:
// 1000:3a02      c3                       RET
// 1000:3a03  LAB_1000_3a03:
// 1000:3a03      3c 02                    CMP AL,0x2
// 1000:3a05      75 24                    JNZ 0x1000:3a2b
// 1000:3a07      e8 1b f8                 CALL 0x1000:3225
// 1000:3a0a      bb 80 3e                 MOV BX,0x3e80
// 1000:3a0d  LAB_1000_3a0d:
// 1000:3a0d      51                       PUSH CX
// 1000:3a0e      50                       PUSH AX
// 1000:3a0f      22 25                    AND AH,byte ptr [DI]
// 1000:3a11      74 10                    JZ 0x1000:3a23
// 1000:3a13      8a 05                    MOV AL,byte ptr [DI]
// 1000:3a15      24 0f                    AND AL,0xf
// 1000:3a17      3c 02                    CMP AL,0x2
// 1000:3a19      75 08                    JNZ 0x1000:3a23
// 1000:3a1b      e8 39 05                 CALL 0x1000:3f57
// 1000:3a1e      75 03                    JNZ 0x1000:3a23
// 1000:3a20      e8 47 05                 CALL 0x1000:3f6a
// 1000:3a23  LAB_1000_3a23:
// 1000:3a23      58                       POP AX
// 1000:3a24      59                       POP CX
// 1000:3a25      83 c7 0b                 ADD DI,0xb
// 1000:3a28      e2 e3                    LOOP 0x1000:3a0d
// 1000:3a2a      c3                       RET
// 1000:3a2b  LAB_1000_3a2b:
// 1000:3a2b      3c 03                    CMP AL,0x3
// 1000:3a2d      75 24                    JNZ 0x1000:3a53
// 1000:3a2f      e8 f3 f7                 CALL 0x1000:3225
// 1000:3a32      bb 80 3e                 MOV BX,0x3e80
// 1000:3a35  LAB_1000_3a35:
// 1000:3a35      51                       PUSH CX
// 1000:3a36      50                       PUSH AX
// 1000:3a37      22 25                    AND AH,byte ptr [DI]
// 1000:3a39      74 10                    JZ 0x1000:3a4b
// 1000:3a3b      8a 05                    MOV AL,byte ptr [DI]
// 1000:3a3d      24 0f                    AND AL,0xf
// 1000:3a3f      3c 03                    CMP AL,0x3
// 1000:3a41      75 08                    JNZ 0x1000:3a4b
// 1000:3a43      e8 11 05                 CALL 0x1000:3f57
// 1000:3a46      75 03                    JNZ 0x1000:3a4b
// 1000:3a48      e8 1f 05                 CALL 0x1000:3f6a
// 1000:3a4b  LAB_1000_3a4b:
// 1000:3a4b      58                       POP AX
// 1000:3a4c      59                       POP CX
// 1000:3a4d      83 c7 0b                 ADD DI,0xb
// 1000:3a50      e2 e3                    LOOP 0x1000:3a35
// 1000:3a52      c3                       RET
// 1000:3a53  LAB_1000_3a53:
// 1000:3a53      3c 04                    CMP AL,0x4
// 1000:3a55      75 4e                    JNZ 0x1000:3aa5
// 1000:3a57      50                       PUSH AX
// 1000:3a58      e8 73 e4                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:3a63  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
// 1000:3a63  LAB_1000_3a63:
// 1000:3a63      58                       POP AX
// 1000:3a64      83 7f 08 00              CMP word ptr [BX + 0x8],0x0
// 1000:3a68      75 05                    JNZ 0x1000:3a6f
// 1000:3a6a      c6 44 11 80              MOV byte ptr [SI + 0x11],0x80
// 1000:3a6e      c3                       RET
// 1000:3a6f  LAB_1000_3a6f:
// 1000:3a6f      50                       PUSH AX
// 1000:3a70      8b fb                    MOV DI,BX
// 1000:3a72      e8 b1 ef                 CALL 0x1000:2a26
// 1000:3a75      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3a78      8b d8                    MOV BX,AX
// 1000:3a7a      81 fb 80 3e              CMP BX,0x3e80
// 1000:3a7e      77 03                    JA 0x1000:3a83
// 1000:3a80      e8 3e 05                 CALL 0x1000:3fc1
// 1000:3a83  LAB_1000_3a83:
// 1000:3a83      e8 9f f7                 CALL 0x1000:3225
// 1000:3a86      58                       POP AX
// 1000:3a87  LAB_1000_3a87:
// 1000:3a87      51                       PUSH CX
// 1000:3a88      50                       PUSH AX
// 1000:3a89      22 25                    AND AH,byte ptr [DI]
// 1000:3a8b      74 10                    JZ 0x1000:3a9d
// 1000:3a8d      8a 05                    MOV AL,byte ptr [DI]
// 1000:3a8f      24 0f                    AND AL,0xf
// 1000:3a91      3c 04                    CMP AL,0x4
// 1000:3a93      75 08                    JNZ 0x1000:3a9d
// 1000:3a95      e8 bf 04                 CALL 0x1000:3f57
// 1000:3a98      75 03                    JNZ 0x1000:3a9d
// 1000:3a9a      e8 cd 04                 CALL 0x1000:3f6a
// 1000:3a9d  LAB_1000_3a9d:
// 1000:3a9d      58                       POP AX
// 1000:3a9e      59                       POP CX
// 1000:3a9f      83 c7 0b                 ADD DI,0xb
// 1000:3aa2      e2 e3                    LOOP 0x1000:3a87
// 1000:3aa4      c3                       RET
// 1000:3aa5  LAB_1000_3aa5:
// 1000:3aa5      3c 05                    CMP AL,0x5
// 1000:3aa7      75 24                    JNZ 0x1000:3acd
// 1000:3aa9      e8 79 f7                 CALL 0x1000:3225
// 1000:3aac      bb 80 3e                 MOV BX,0x3e80
// 1000:3aaf  LAB_1000_3aaf:
// 1000:3aaf      51                       PUSH CX
// 1000:3ab0      50                       PUSH AX
// 1000:3ab1      22 25                    AND AH,byte ptr [DI]
// 1000:3ab3      74 10                    JZ 0x1000:3ac5
// 1000:3ab5      8a 05                    MOV AL,byte ptr [DI]
// 1000:3ab7      24 0f                    AND AL,0xf
// 1000:3ab9      3c 01                    CMP AL,0x1
// 1000:3abb      75 08                    JNZ 0x1000:3ac5
// 1000:3abd      e8 97 04                 CALL 0x1000:3f57
// 1000:3ac0      75 03                    JNZ 0x1000:3ac5
// 1000:3ac2      e8 a5 04                 CALL 0x1000:3f6a
// 1000:3ac5  LAB_1000_3ac5:
// 1000:3ac5      58                       POP AX
// 1000:3ac6      59                       POP CX
// 1000:3ac7      83 c7 0b                 ADD DI,0xb
// 1000:3aca      e2 e3                    LOOP 0x1000:3aaf
// 1000:3acc      c3                       RET
// 1000:3acd  LAB_1000_3acd:
// 1000:3acd      3c 06                    CMP AL,0x6
// 1000:3acf      75 68                    JNZ 0x1000:3b39
// 1000:3ad1      bf 14 90                 MOV DI,0x9014
// 1000:3ad4      b9 04 00                 MOV CX,0x4
// 1000:3ad7      bb 80 3e                 MOV BX,0x3e80
// 1000:3ada      80 64 11 3f              AND byte ptr [SI + 0x11],0x3f
// 1000:3ade  LAB_1000_3ade:
// 1000:3ade      8a 44 18                 MOV AL,byte ptr [SI + 0x18]
// 1000:3ae1      38 45 0c                 CMP byte ptr [DI + 0xc],AL
// 1000:3ae4      74 4d                    JZ 0x1000:3b33
// 1000:3ae6      83 7d 08 00              CMP word ptr [DI + 0x8],0x0
// 1000:3aea      74 47                    JZ 0x1000:3b33
// 1000:3aec      8a 44 2b                 MOV AL,byte ptr [SI + 0x2b]
// 1000:3aef      3a 44 17                 CMP AL,byte ptr [SI + 0x17]
// 1000:3af2      74 05                    JZ 0x1000:3af9
// 1000:3af4      3a 45 0b                 CMP AL,byte ptr [DI + 0xb]
// 1000:3af7      75 3a                    JNZ 0x1000:3b33
// 1000:3af9  LAB_1000_3af9:
// 1000:3af9      51                       PUSH CX
// 1000:3afa      53                       PUSH BX
// 1000:3afb      e8 28 ef                 CALL 0x1000:2a26
// 1000:3afe      5b                       POP BX
// 1000:3aff      3b c3                    CMP AX,BX
// 1000:3b01      77 2f                    JA 0x1000:3b32
// 1000:3b03      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3b06      8b d8                    MOV BX,AX
// 1000:3b08      e8 1f 03                 CALL 0x1000:3e2a
// 1000:3b0b      3d 84 03                 CMP AX,0x384
// 1000:3b0e      77 1c                    JA 0x1000:3b2c
// 1000:3b10      80 4c 11 c0              OR byte ptr [SI + 0x11],0xc0
// 1000:3b14      3d bc 02                 CMP AX,0x2bc
// 1000:3b17      77 13                    JA 0x1000:3b2c
// 1000:3b19      80 c5 04                 ADD CH,0x4
// 1000:3b1c      3d f4 01                 CMP AX,0x1f4
// 1000:3b1f      77 0b                    JA 0x1000:3b2c
// 1000:3b21      80 c5 02                 ADD CH,0x2
// 1000:3b24      3d db 01                 CMP AX,0x1db
// 1000:3b27      77 03                    JA 0x1000:3b2c
// 1000:3b29      80 c5 01                 ADD CH,0x1
// 1000:3b2c  LAB_1000_3b2c:
// 1000:3b2c      80 e5 0f                 AND CH,0xf
// 1000:3b2f      e8 8f 04                 CALL 0x1000:3fc1
// 1000:3b32  LAB_1000_3b32:
// 1000:3b32      59                       POP CX
// 1000:3b33  LAB_1000_3b33:
// 1000:3b33      83 c7 0e                 ADD DI,0xe
// 1000:3b36      e2 a6                    LOOP 0x1000:3ade
// 1000:3b38      c3                       RET
// 1000:3b39  LAB_1000_3b39:
// 1000:3b39      3c 07                    CMP AL,0x7
// 1000:3b3b      74 03                    JZ 0x1000:3b40
// 1000:3b3d      e9 94 00                 JMP 0x1000:3bd4
// 1000:3b40  LAB_1000_3b40:
// 1000:3b40      bf 64 8c                 MOV DI,0x8c64
// 1000:3b43      b9 10 00                 MOV CX,0x10
// 1000:3b46      bb 4c 1d                 MOV BX,0x1d4c
// 1000:3b49      80 64 11 3f              AND byte ptr [SI + 0x11],0x3f
// 1000:3b4d  LAB_1000_3b4d:
// 1000:3b4d      8a 44 18                 MOV AL,byte ptr [SI + 0x18]
// 1000:3b50      38 45 18                 CMP byte ptr [DI + 0x18],AL
// 1000:3b53      74 75                    JZ 0x1000:3bca
// 1000:3b55      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:3b58      74 70                    JZ 0x1000:3bca
// 1000:3b5a      f6 05 44                 TEST byte ptr [DI],0x44
// 1000:3b5d      75 6b                    JNZ 0x1000:3bca
// 1000:3b5f      81 7c 08 40 9c           CMP word ptr [SI + 0x8],0x9c40
// 1000:3b64      77 0b                    JA 0x1000:3b71
// 1000:3b66      f6 05 10                 TEST byte ptr [DI],0x10
// 1000:3b69      74 06                    JZ 0x1000:3b71
// 1000:3b6b      f6 45 19 f0              TEST byte ptr [DI + 0x19],0xf0
// 1000:3b6f      74 59                    JZ 0x1000:3bca
// 1000:3b71  LAB_1000_3b71:
// 1000:3b71      8a 44 2b                 MOV AL,byte ptr [SI + 0x2b]
// 1000:3b74      3a 44 17                 CMP AL,byte ptr [SI + 0x17]
// 1000:3b77      74 05                    JZ 0x1000:3b7e
// 1000:3b79      3a 45 17                 CMP AL,byte ptr [DI + 0x17]
// 1000:3b7c      75 4c                    JNZ 0x1000:3bca
// 1000:3b7e  LAB_1000_3b7e:
// 1000:3b7e      51                       PUSH CX
// 1000:3b7f      53                       PUSH BX
// 1000:3b80      e8 a3 ee                 CALL 0x1000:2a26
// 1000:3b83      5b                       POP BX
// 1000:3b84      3b c3                    CMP AX,BX
// 1000:3b86      77 41                    JA 0x1000:3bc9
// 1000:3b88      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3b8b      8b d8                    MOV BX,AX
// 1000:3b8d      3d 84 03                 CMP AX,0x384
// 1000:3b90      77 31                    JA 0x1000:3bc3
// 1000:3b92      80 4c 11 c0              OR byte ptr [SI + 0x11],0xc0
// 1000:3b96      3d 90 01                 CMP AX,0x190
// 1000:3b99      77 28                    JA 0x1000:3bc3
// 1000:3b9b      8a 4c 0b                 MOV CL,byte ptr [SI + 0xb]
// 1000:3b9e      d0 e9                    SHR CL,0x1
// 1000:3ba0      d0 e9                    SHR CL,0x1
// 1000:3ba2      d0 e9                    SHR CL,0x1
// 1000:3ba4      d0 e9                    SHR CL,0x1
// 1000:3ba6  LAB_1000_3ba6:
// 1000:3ba6      80 e1 0f                 AND CL,0xf
// 1000:3ba9      74 0a                    JZ 0x1000:3bb5
// 1000:3bab      fe c9                    DEC CL
// 1000:3bad      05 32 00                 ADD AX,0x32
// 1000:3bb0      3d 90 01                 CMP AX,0x190
// 1000:3bb3      72 f1                    JC 0x1000:3ba6
// 1000:3bb5  LAB_1000_3bb5:
// 1000:3bb5      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:3bb8      3a c1                    CMP AL,CL
// 1000:3bba      72 07                    JC 0x1000:3bc3
// 1000:3bbc      80 64 0b f0              AND byte ptr [SI + 0xb],0xf0
// 1000:3bc0      08 4c 0b                 OR byte ptr [SI + 0xb],CL
// 1000:3bc3  LAB_1000_3bc3:
// 1000:3bc3      80 e5 0f                 AND CH,0xf
// 1000:3bc6      e8 f8 03                 CALL 0x1000:3fc1
// 1000:3bc9  LAB_1000_3bc9:
// 1000:3bc9      59                       POP CX
// 1000:3bca  LAB_1000_3bca:
// 1000:3bca      83 c7 3b                 ADD DI,0x3b
// 1000:3bcd      49                       DEC CX
// 1000:3bce      74 03                    JZ 0x1000:3bd3
// 1000:3bd0      e9 7a ff                 JMP 0x1000:3b4d
// 1000:3bd3  LAB_1000_3bd3:
// 1000:3bd3      c3                       RET
// 1000:3bd4  LAB_1000_3bd4:
// 1000:3bd4      3c 08                    CMP AL,0x8
// 1000:3bd6      75 4f                    JNZ 0x1000:3c27
// 1000:3bd8      bf 64 8c                 MOV DI,0x8c64
// 1000:3bdb      b9 10 00                 MOV CX,0x10
// 1000:3bde      bb 70 17                 MOV BX,0x1770
// 1000:3be1  LAB_1000_3be1:
// 1000:3be1      8a 44 18                 MOV AL,byte ptr [SI + 0x18]
// 1000:3be4      38 45 18                 CMP byte ptr [DI + 0x18],AL
// 1000:3be7      74 38                    JZ 0x1000:3c21
// 1000:3be9      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:3bec      74 33                    JZ 0x1000:3c21
// 1000:3bee      51                       PUSH CX
// 1000:3bef      81 7c 08 40 9c           CMP word ptr [SI + 0x8],0x9c40
// 1000:3bf4      77 0b                    JA 0x1000:3c01
// 1000:3bf6      f6 45 19 f0              TEST byte ptr [DI + 0x19],0xf0
// 1000:3bfa      75 05                    JNZ 0x1000:3c01
// 1000:3bfc      f6 05 10                 TEST byte ptr [DI],0x10
// 1000:3bff      75 1f                    JNZ 0x1000:3c20
// 1000:3c01  LAB_1000_3c01:
// 1000:3c01      53                       PUSH BX
// 1000:3c02      e8 21 ee                 CALL 0x1000:2a26
// 1000:3c05      5b                       POP BX
// 1000:3c06      3b c3                    CMP AX,BX
// 1000:3c08      77 16                    JA 0x1000:3c20
// 1000:3c0a      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3c0d      8b d8                    MOV BX,AX
// 1000:3c0f      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:3c12      8a c4                    MOV AL,AH
// 1000:3c14      24 07                    AND AL,0x7
// 1000:3c16      04 04                    ADD AL,0x4
// 1000:3c18      02 e8                    ADD CH,AL
// 1000:3c1a      80 e5 0f                 AND CH,0xf
// 1000:3c1d      e8 a1 03                 CALL 0x1000:3fc1
// 1000:3c20  LAB_1000_3c20:
// 1000:3c20      59                       POP CX
// 1000:3c21  LAB_1000_3c21:
// 1000:3c21      83 c7 3b                 ADD DI,0x3b
// 1000:3c24      e2 bb                    LOOP 0x1000:3be1
// 1000:3c26      c3                       RET
// 1000:3c27  LAB_1000_3c27:
// 1000:3c27      3c 09                    CMP AL,0x9
// 1000:3c29      75 24                    JNZ 0x1000:3c4f
// 1000:3c2b      e8 f7 f5                 CALL 0x1000:3225
// 1000:3c2e      bb 80 3e                 MOV BX,0x3e80
// 1000:3c31  LAB_1000_3c31:
// 1000:3c31      51                       PUSH CX
// 1000:3c32      50                       PUSH AX
// 1000:3c33      22 25                    AND AH,byte ptr [DI]
// 1000:3c35      74 10                    JZ 0x1000:3c47
// 1000:3c37      8a 05                    MOV AL,byte ptr [DI]
// 1000:3c39      24 0f                    AND AL,0xf
// 1000:3c3b      3c 05                    CMP AL,0x5
// 1000:3c3d      75 08                    JNZ 0x1000:3c47
// 1000:3c3f      e8 15 03                 CALL 0x1000:3f57
// 1000:3c42      75 03                    JNZ 0x1000:3c47
// 1000:3c44      e8 23 03                 CALL 0x1000:3f6a
// 1000:3c47  LAB_1000_3c47:
// 1000:3c47      58                       POP AX
// 1000:3c48      59                       POP CX
// 1000:3c49      83 c7 0b                 ADD DI,0xb
// 1000:3c4c      e2 e3                    LOOP 0x1000:3c31
// 1000:3c4e      c3                       RET
// 1000:3c4f  LAB_1000_3c4f:
// 1000:3c4f      3c 0a                    CMP AL,0xa
// 1000:3c51      75 24                    JNZ 0x1000:3c77
// 1000:3c53      e8 cf f5                 CALL 0x1000:3225
// 1000:3c56      bb 80 3e                 MOV BX,0x3e80
// 1000:3c59  LAB_1000_3c59:
// 1000:3c59      51                       PUSH CX
// 1000:3c5a      50                       PUSH AX
// 1000:3c5b      22 25                    AND AH,byte ptr [DI]
// 1000:3c5d      74 10                    JZ 0x1000:3c6f
// 1000:3c5f      8a 05                    MOV AL,byte ptr [DI]
// 1000:3c61      24 0f                    AND AL,0xf
// 1000:3c63      3c 06                    CMP AL,0x6
// 1000:3c65      75 08                    JNZ 0x1000:3c6f
// 1000:3c67      e8 ed 02                 CALL 0x1000:3f57
// 1000:3c6a      75 03                    JNZ 0x1000:3c6f
// 1000:3c6c      e8 fb 02                 CALL 0x1000:3f6a
// 1000:3c6f  LAB_1000_3c6f:
// 1000:3c6f      58                       POP AX
// 1000:3c70      59                       POP CX
// 1000:3c71      83 c7 0b                 ADD DI,0xb
// 1000:3c74      e2 e3                    LOOP 0x1000:3c59
// 1000:3c76      c3                       RET
// 1000:3c77  LAB_1000_3c77:
// 1000:3c77      3c 0b                    CMP AL,0xb
// 1000:3c79      75 2b                    JNZ 0x1000:3ca6
// 1000:3c7b      e8 a7 f5                 CALL 0x1000:3225
// 1000:3c7e      bb 20 4e                 MOV BX,0x4e20
// 1000:3c81      81 7c 08 b8 0b           CMP word ptr [SI + 0x8],0xbb8
// 1000:3c86      77 1d                    JA 0x1000:3ca5
// 1000:3c88  LAB_1000_3c88:
// 1000:3c88      51                       PUSH CX
// 1000:3c89      50                       PUSH AX
// 1000:3c8a      22 25                    AND AH,byte ptr [DI]
// 1000:3c8c      74 10                    JZ 0x1000:3c9e
// 1000:3c8e      8a 05                    MOV AL,byte ptr [DI]
// 1000:3c90      24 0f                    AND AL,0xf
// 1000:3c92      3c 07                    CMP AL,0x7
// 1000:3c94      75 08                    JNZ 0x1000:3c9e
// 1000:3c96      e8 be 02                 CALL 0x1000:3f57
// 1000:3c99      75 03                    JNZ 0x1000:3c9e
// 1000:3c9b      e8 cc 02                 CALL 0x1000:3f6a
// 1000:3c9e  LAB_1000_3c9e:
// 1000:3c9e      58                       POP AX
// 1000:3c9f      59                       POP CX
// 1000:3ca0      83 c7 0b                 ADD DI,0xb
// 1000:3ca3      e2 e3                    LOOP 0x1000:3c88
// 1000:3ca5  LAB_1000_3ca5:
// 1000:3ca5      c3                       RET
// 1000:3ca6  LAB_1000_3ca6:
// 1000:3ca6      3c 0c                    CMP AL,0xc
// 1000:3ca8      75 53                    JNZ 0x1000:3cfd
// 1000:3caa      bb 80 3e                 MOV BX,0x3e80
// 1000:3cad      e8 75 f5                 CALL 0x1000:3225
// 1000:3cb0  LAB_1000_3cb0:
// 1000:3cb0      51                       PUSH CX
// 1000:3cb1      50                       PUSH AX
// 1000:3cb2      22 25                    AND AH,byte ptr [DI]
// 1000:3cb4      74 3f                    JZ 0x1000:3cf5
// 1000:3cb6      e8 9e 02                 CALL 0x1000:3f57
// 1000:3cb9      75 3a                    JNZ 0x1000:3cf5
// 1000:3cbb      8a 05                    MOV AL,byte ptr [DI]
// 1000:3cbd      24 0f                    AND AL,0xf
// 1000:3cbf      2c 0a                    SUB AL,0xa
// 1000:3cc1      72 32                    JC 0x1000:3cf5
// 1000:3cc3      3c 03                    CMP AL,0x3
// 1000:3cc5      77 2e                    JA 0x1000:3cf5
// 1000:3cc7      50                       PUSH AX
// 1000:3cc8      8a 44 2b                 MOV AL,byte ptr [SI + 0x2b]
// 1000:3ccb      3a 44 17                 CMP AL,byte ptr [SI + 0x17]
// 1000:3cce      58                       POP AX
// 1000:3ccf      74 05                    JZ 0x1000:3cd6
// 1000:3cd1      3a 44 2b                 CMP AL,byte ptr [SI + 0x2b]
// 1000:3cd4      75 1f                    JNZ 0x1000:3cf5
// 1000:3cd6  LAB_1000_3cd6:
// 1000:3cd6      86 06 74 a2              XCHG byte ptr [0xa274],AL
// 1000:3cda      50                       PUSH AX
// 1000:3cdb      53                       PUSH BX
// 1000:3cdc      e8 ef e1                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:3ce7  [ptr] 1000:9014 1000:9022 1000:9030 1000:903e
// 1000:3ce7  LAB_1000_3ce7:
// 1000:3ce7      83 7f 08 00              CMP word ptr [BX + 0x8],0x0
// 1000:3ceb      5b                       POP BX
// 1000:3cec      58                       POP AX
// 1000:3ced      a2 74 a2                 MOV [0xa274],AL
// 1000:3cf0      74 03                    JZ 0x1000:3cf5
// 1000:3cf2      e8 75 02                 CALL 0x1000:3f6a
// 1000:3cf5  LAB_1000_3cf5:
// 1000:3cf5      58                       POP AX
// 1000:3cf6      59                       POP CX
// 1000:3cf7      83 c7 0b                 ADD DI,0xb
// 1000:3cfa      e2 b4                    LOOP 0x1000:3cb0
// 1000:3cfc      c3                       RET
// 1000:3cfd  LAB_1000_3cfd:
// 1000:3cfd      3c 0d                    CMP AL,0xd
// 1000:3cff      75 23                    JNZ 0x1000:3d24
// 1000:3d01      8b fe                    MOV DI,SI
// 1000:3d03      83 c7 2c                 ADD DI,0x2c
// 1000:3d06      e8 1d ed                 CALL 0x1000:2a26
// 1000:3d09      83 fb f0                 CMP BX,-0x10
// 1000:3d0c      77 11                    JA 0x1000:3d1f
// 1000:3d0e      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3d11      8b d8                    MOV BX,AX
// 1000:3d13      e8 ab 02                 CALL 0x1000:3fc1
// 1000:3d16      83 fb 28                 CMP BX,0x28
// 1000:3d19      77 08                    JA 0x1000:3d23
// 1000:3d1b      c6 44 0b 00              MOV byte ptr [SI + 0xb],0x0
// 1000:3d1f  LAB_1000_3d1f:
// 1000:3d1f      c6 44 11 80              MOV byte ptr [SI + 0x11],0x80
// 1000:3d23  LAB_1000_3d23:
// 1000:3d23      c3                       RET
// 1000:3d24  LAB_1000_3d24:
// 1000:3d24      3c 0e                    CMP AL,0xe
// 1000:3d26      75 24                    JNZ 0x1000:3d4c
// 1000:3d28      e8 fa f4                 CALL 0x1000:3225
// 1000:3d2b      bb 20 4e                 MOV BX,0x4e20
// 1000:3d2e  LAB_1000_3d2e:
// 1000:3d2e      51                       PUSH CX
// 1000:3d2f      50                       PUSH AX
// 1000:3d30      22 25                    AND AH,byte ptr [DI]
// 1000:3d32      74 10                    JZ 0x1000:3d44
// 1000:3d34      8a 05                    MOV AL,byte ptr [DI]
// 1000:3d36      24 0f                    AND AL,0xf
// 1000:3d38      3c 0e                    CMP AL,0xe
// 1000:3d3a      75 08                    JNZ 0x1000:3d44
// 1000:3d3c      e8 18 02                 CALL 0x1000:3f57
// 1000:3d3f      75 03                    JNZ 0x1000:3d44
// 1000:3d41      e8 26 02                 CALL 0x1000:3f6a
// 1000:3d44  LAB_1000_3d44:
// 1000:3d44      58                       POP AX
// 1000:3d45      59                       POP CX
// 1000:3d46      83 c7 0b                 ADD DI,0xb
// 1000:3d49      e2 e3                    LOOP 0x1000:3d2e
// 1000:3d4b      c3                       RET
// 1000:3d4c  LAB_1000_3d4c:
// 1000:3d4c      a8 10                    TEST AL,0x10
// 1000:3d4e      75 01                    JNZ 0x1000:3d51
// 1000:3d50      c3                       RET
// 1000:3d51  LAB_1000_3d51:
// 1000:3d51      e8 7a e1                 CALL 0x1000:1ece
//                 ; ptr table -> 1000:3d5c  [ptr] 1000:8c64 1000:8d50 1000:8e3c 1000:8f28
// 1000:3d5c  LAB_1000_3d5c:
// 1000:3d5c      8a 44 11                 MOV AL,byte ptr [SI + 0x11]
// 1000:3d5f      24 03                    AND AL,0x3
// 1000:3d61      74 07                    JZ 0x1000:3d6a
// 1000:3d63  LAB_1000_3d63:
// 1000:3d63      83 c3 3b                 ADD BX,0x3b
// 1000:3d66      fe c8                    DEC AL
// 1000:3d68      75 f9                    JNZ 0x1000:3d63
// 1000:3d6a  LAB_1000_3d6a:
// 1000:3d6a      8b fb                    MOV DI,BX
// 1000:3d6c      f6 05 80                 TEST byte ptr [DI],0x80
// 1000:3d6f      75 05                    JNZ 0x1000:3d76
// 1000:3d71      c6 44 11 80              MOV byte ptr [SI + 0x11],0x80
// 1000:3d75      c3                       RET
// 1000:3d76  LAB_1000_3d76:
// 1000:3d76      e8 ad ec                 CALL 0x1000:2a26
// 1000:3d79      89 44 12                 MOV word ptr [SI + 0x12],AX
// 1000:3d7c      8b d8                    MOV BX,AX
// 1000:3d7e      e8 40 02                 CALL 0x1000:3fc1
// 1000:3d81      81 fb fa 00              CMP BX,0xfa
// 1000:3d85      76 01                    JBE 0x1000:3d88
// 1000:3d87      c3                       RET
// 1000:3d88  LAB_1000_3d88:
// 1000:3d88      b1 04                    MOV CL,0x4
// 1000:3d8a      c6 44 34 01              MOV byte ptr [SI + 0x34],0x1
// 1000:3d8e      c6 45 34 01              MOV byte ptr [DI + 0x34],0x1
// 1000:3d92      56                       PUSH SI
// 1000:3d93      57                       PUSH DI
// 1000:3d94      87 f7                    XCHG DI,SI
// 1000:3d96      8b 44 01                 MOV AX,word ptr [SI + 0x1]
// 1000:3d99      89 45 01                 MOV word ptr [DI + 0x1],AX
// 1000:3d9c      8b 44 03                 MOV AX,word ptr [SI + 0x3]
// 1000:3d9f      89 45 03                 MOV word ptr [DI + 0x3],AX
// 1000:3da2      8a 44 14                 MOV AL,byte ptr [SI + 0x14]
// 1000:3da5      88 45 14                 MOV byte ptr [DI + 0x14],AL
// 1000:3da8      8b 44 0a                 MOV AX,word ptr [SI + 0xa]
// 1000:3dab      89 45 0a                 MOV word ptr [DI + 0xa],AX
// 1000:3dae      8b de                    MOV BX,SI
// 1000:3db0      83 7f 32 00              CMP word ptr [BX + 0x32],0x0
// 1000:3db4      74 12                    JZ 0x1000:3dc8
// 1000:3db6      8b 5f 32                 MOV BX,word ptr [BX + 0x32]
// 1000:3db9      80 c1 08                 ADD CL,0x8
// 1000:3dbc      83 7f 32 00              CMP word ptr [BX + 0x32],0x0
// 1000:3dc0      74 06                    JZ 0x1000:3dc8
// 1000:3dc2      8b 5f 32                 MOV BX,word ptr [BX + 0x32]
// 1000:3dc5      80 e9 04                 SUB CL,0x4
// 1000:3dc8  LAB_1000_3dc8:
// 1000:3dc8      89 7f 32                 MOV word ptr [BX + 0x32],DI
// 1000:3dcb      c7 45 32 00 00           MOV word ptr [DI + 0x32],0x0
// 1000:3dd0      02 c1                    ADD AL,CL
// 1000:3dd2      b4 0b                    MOV AH,0xb
// 1000:3dd4      e8 53 fa                 CALL 0x1000:382a
// 1000:3dd7      8b 44 08                 MOV AX,word ptr [SI + 0x8]
// 1000:3dda      3b 45 08                 CMP AX,word ptr [DI + 0x8]
// 1000:3ddd      77 02                    JA 0x1000:3de1
// 1000:3ddf      87 f7                    XCHG DI,SI
// 1000:3de1  LAB_1000_3de1:
// 1000:3de1      8b 44 08                 MOV AX,word ptr [SI + 0x8]
// 1000:3de4      2b 45 08                 SUB AX,word ptr [DI + 0x8]
// 1000:3de7      d1 e8                    SHR AX,0x1
// 1000:3de9      d1 e8                    SHR AX,0x1
// 1000:3deb      d1 e8                    SHR AX,0x1
// 1000:3ded      d1 e8                    SHR AX,0x1
// 1000:3def      29 44 08                 SUB word ptr [SI + 0x8],AX
// 1000:3df2      01 45 08                 ADD word ptr [DI + 0x8],AX
// 1000:3df5      8a 44 07                 MOV AL,byte ptr [SI + 0x7]
// 1000:3df8      3a 45 07                 CMP AL,byte ptr [DI + 0x7]
// 1000:3dfb      77 02                    JA 0x1000:3dff
// 1000:3dfd      87 f7                    XCHG DI,SI
// 1000:3dff  LAB_1000_3dff:
// 1000:3dff      8a 44 07                 MOV AL,byte ptr [SI + 0x7]
// 1000:3e02      2a 45 07                 SUB AL,byte ptr [DI + 0x7]
// 1000:3e05      3c 02                    CMP AL,0x2
// 1000:3e07      72 06                    JC 0x1000:3e0f
// 1000:3e09      fe 4c 07                 DEC byte ptr [SI + 0x7]
// 1000:3e0c      fe 45 07                 INC byte ptr [DI + 0x7]
// 1000:3e0f  LAB_1000_3e0f:
// 1000:3e0f      8a 44 0f                 MOV AL,byte ptr [SI + 0xf]
// 1000:3e12      3a 45 0f                 CMP AL,byte ptr [DI + 0xf]
// 1000:3e15      77 02                    JA 0x1000:3e19
// 1000:3e17      87 f7                    XCHG DI,SI
// 1000:3e19  LAB_1000_3e19:
// 1000:3e19      8a 44 0f                 MOV AL,byte ptr [SI + 0xf]
// 1000:3e1c      2a 45 0f                 SUB AL,byte ptr [DI + 0xf]
// 1000:3e1f      d0 e8                    SHR AL,0x1
// 1000:3e21      28 44 0f                 SUB byte ptr [SI + 0xf],AL
// 1000:3e24      00 45 0f                 ADD byte ptr [DI + 0xf],AL
// 1000:3e27      5f                       POP DI
// 1000:3e28      5e                       POP SI
// 1000:3e29      c3                       RET

dispatch_seek :: proc(m: ^Machine, si: u16, kind, team_tag: u8, bx: u16) -> u16 {
	ds := transmute(^DS_Segment)&m.ds
	ship := transmute(^Ship_Record)&m.ds[si]
	ship.seek_distance = 0xFFFF

	if kind == 1 {
		best: u16 = 0x9C40
		di, count := planet_scan(ds, si)
		for _ in 0 ..< int(count) {
			planet := transmute(^[11]u8)&m.ds[di]
			if (team_tag & planet[0]) == 0 {
				if best == 0x9C40 {
					best -= 1
				}
				ax, cx := range_heading(m, si, di)
				if ax <= best && ax <= 0x270F {
					ship.seek_distance = ax
					best = ax
					store_desired_heading(ship, u8(cx >> 8))
				}
			}
			di = add16(di, 0x0B)
		}
		if best == 0x9C40 {
			ship.seek = 0x80
		}
		return best
	}

	if kind == 2 {
		return pace_tagged_planets(m, si, team_tag, 2, 0x3E80)
	}
	if kind == 3 {
		return pace_tagged_planets(m, si, team_tag, 3, 0x3E80)
	}

	if kind == 4 {
		base_off := add16(u16(offset_of(DS_Segment, bases)), u16(ds.current_side & 3) * 0x0E)
		base := &ds.bases[ds.current_side & 3]
		energy := u16(base[8]) | (u16(base[9]) << 8)
		if energy == 0 {
			ship.seek = 0x80
			return base_off
		}
		ax, cx := range_heading(m, si, base_off)
		ship.seek_distance = ax
		if ax <= 0x3E80 {
			store_desired_heading(ship, u8(cx >> 8))
		}
		return pace_tagged_planets(m, si, team_tag, 4, ax)
	}

	if kind == 5 {
		return pace_tagged_planets(m, si, team_tag, 1, 0x3E80)
	}

	if kind == 6 {
		ship.seek &= 0x3F
		best: u16 = 0x3E80
		di := u16(offset_of(DS_Segment, bases))
		for b in 0 ..< 4 {
			base := &ds.bases[b]
			energy := u16(base[8]) | (u16(base[9]) << 8)
			matched := base[0x0C] != ship.team && energy != 0 && (ship.fire_control == ship.own_side || ship.fire_control == base[0x0B])
			if matched {
				ax, cx := range_heading(m, si, di)
				if ax <= best {
					ship.seek_distance = ax
					best = ax
					ch := u8(cx >> 8)
					ax = discount_seek_distance(ship, ax)
					if ax <= 0x384 {
						ship.seek |= 0xC0
						if ax <= 0x2BC {
							ch, _ = intrinsics.overflow_add(ch, 4)
							if ax <= 0x1F4 {
								ch, _ = intrinsics.overflow_add(ch, 2)
								if ax <= 0x1DB {
									ch, _ = intrinsics.overflow_add(ch, 1)
								}
							}
						}
					}
					store_desired_heading(ship, ch & 0x0F)
				}
			}
			di = add16(di, 0x0E)
		}
		return best
	}

	if kind == 7 {
		ship.seek &= 0x3F
		best: u16 = 0x1D4C
		di := u16(offset_of(DS_Segment, ships))
		for _ in 0 ..< 16 {
			target := transmute(^Ship_Record)&m.ds[di]
			if target.team != ship.team && (target.flags & 0x80) != 0 && (target.flags & 0x44) == 0 {
				hidden := ship.energy <= 0x9C40 && (target.flags & 0x10) != 0 && (target.shot & 0xF0) == 0
				fired := ship.fire_control == ship.own_side || ship.fire_control == target.own_side
				if !hidden && fired {
					ax, cx := range_heading(m, si, di)
					if ax <= best {
						ship.seek_distance = ax
						best = ax
						ch := u8(cx >> 8)
						if ax <= 0x384 {
							ship.seek |= 0xC0
							if ax <= 0x190 {
								cl := ship.impulse >> 4
								for {
									cl &= 0x0F
									if cl == 0 {
										break
									}
									cl -= 1
									ax = add16(ax, 0x32)
									if ax >= 0x190 {
										break
									}
								}
								if ship.impulse >= cl {
									ship.impulse = (ship.impulse & 0xF0) | cl
								}
							}
						}
						store_desired_heading(ship, ch & 0x0F)
					}
				}
			}
			di = add16(di, 0x3B)
		}
		return best
	}

	if kind == 8 {
		best: u16 = 0x1770
		di := u16(offset_of(DS_Segment, ships))
		for _ in 0 ..< 16 {
			target := transmute(^Ship_Record)&m.ds[di]
			if target.team != ship.team && (target.flags & 0x80) != 0 {
				hidden := ship.energy <= 0x9C40 && (target.shot & 0xF0) == 0 && (target.flags & 0x10) != 0
				if !hidden {
					ax, cx := range_heading(m, si, di)
					if ax <= best {
						ship.seek_distance = ax
						best = ax
						ch := u8(cx >> 8)
						bias, _ := intrinsics.overflow_add(u8(ship.x >> 8) & 7, 4)
						ch, _ = intrinsics.overflow_add(ch, bias)
						store_desired_heading(ship, ch & 0x0F)
					}
				}
			}
			di = add16(di, 0x3B)
		}
		return best
	}

	if kind == 9 {
		return pace_tagged_planets(m, si, team_tag, 5, 0x3E80)
	}
	if kind == 0x0A {
		return pace_tagged_planets(m, si, team_tag, 6, 0x3E80)
	}

	if kind == 0x0B {
		if ship.energy > 0x0BB8 {
			return 0x4E20
		}
		return pace_tagged_planets(m, si, team_tag, 7, 0x4E20)
	}

	if kind == 0x0C {
		di, count := planet_scan(ds, si)
		limit: u16 = 0x3E80
		for _ in 0 ..< int(count) {
			planet := transmute(^[11]u8)&m.ds[di]
			nibble := planet[0] & 0x0F
			// SUB AL,0x0A / JC rejects a nibble below 0x0A before the
			// byte subtract can wrap. CMP AL,3 then rejects 0x0E and 0x0F.
			if (team_tag & planet[0]) != 0 && planet_team_flag(ship, planet) && nibble >= 0x0A && nibble <= 0x0D {
				side := nibble - 0x0A
				if ship.fire_control == ship.own_side || side == ship.fire_control {
					saved := ds.current_side
					ds.current_side = side
					base := &ds.bases[ds.current_side & 3]
					energy := u16(base[8]) | (u16(base[9]) << 8)
					ds.current_side = saved
					if energy != 0 {
						limit = paced_seek(m, si, di, limit)
					}
				}
			}
			di = add16(di, 0x0B)
		}
		return limit
	}

	if kind == 0x0D {
		ax, cx := range_heading(m, si, add16(si, 0x2C))
		if bx > 0xFFF0 {
			ship.seek = 0x80
			return bx
		}
		ship.seek_distance = ax
		store_desired_heading(ship, u8(cx >> 8))
		if ax > 0x28 {
			return ax
		}
		ship.impulse = 0
		ship.seek = 0x80
		return ax
	}

	if kind == 0x0E {
		return pace_tagged_planets(m, si, team_tag, 0x0E, 0x4E20)
	}

	if (kind & 0x10) == 0 {
		return bx
	}

	// 1000:3d51. The ship side for current_side, then the slot in AL.
	target_off := add16(u16(offset_of(DS_Segment, ships)), u16(ds.current_side & 3) * 0xEC)
	slot := kind & 3
	for _ in 0 ..< int(slot) {
		target_off = add16(target_off, 0x3B)
	}
	target := transmute(^Ship_Record)&m.ds[target_off]
	if (target.flags & 0x80) == 0 {
		ship.seek = 0x80
		return target_off
	}
	ax, cx := range_heading(m, si, target_off)
	ship.seek_distance = ax
	store_desired_heading(ship, u8(cx >> 8))
	if ax > 0xFA {
		return ax
	}

	ship.byte_34 = 1
	target.byte_34 = 1
	ship.x = target.x
	ship.y = target.y
	ship.warp = target.warp
	ship.heading = target.heading
	ship.impulse = target.impulse

	cl: u8 = 4
	link_off := target_off
	link := target
	if link.formation != 0 {
		cl, _ = intrinsics.overflow_add(cl, 8)
		link_off = link.formation
		link = transmute(^Ship_Record)&m.ds[link_off]
		if link.formation != 0 {
			cl, _ = intrinsics.overflow_sub(cl, 4)
			link_off = link.formation
			link = transmute(^Ship_Record)&m.ds[link_off]
		}
	}
	link.formation = si
	ship.formation = 0
	// AL is the heading byte. The warp copy is overwritten by the word
	// load at heading before ADD AL,CL.
	step_heading, _ := intrinsics.overflow_add(target.heading, cl)
	step_position(&ship.x, &ship.y, 0x0B, step_heading)

	rich := target
	poor := ship
	if rich.energy <= poor.energy {
		rich, poor = poor, rich
	}
	share := (rich.energy - poor.energy) >> 4
	rich.energy -= share
	poor.energy += share

	if rich.torpedoes <= poor.torpedoes {
		rich, poor = poor, rich
	}
	if rich.torpedoes - poor.torpedoes >= 2 {
		spent, _ := intrinsics.overflow_sub(rich.torpedoes, 1)
		gained, _ := intrinsics.overflow_add(poor.torpedoes, 1)
		rich.torpedoes = spent
		poor.torpedoes = gained
	}

	if rich.invisibility <= poor.invisibility {
		rich, poor = poor, rich
	}
	half := (rich.invisibility - poor.invisibility) >> 1
	left, _ := intrinsics.overflow_sub(rich.invisibility, half)
	right, _ := intrinsics.overflow_add(poor.invisibility, half)
	rich.invisibility = left
	poor.invisibility = right
	// 1000:382a leaves BX on the speed-0x0A row of the step table.
	return 0x38CC + u16(step_heading & 3) * 2
}

// 1000:3991 steer_side_ships.
// The name is inferred. AL is the side and is stored in current_side.
// AH is the team tag passed to dispatch_seek. It is not ds.team_tag.
// Slots 0 through 3 of that side are visited. A shot from 4 through 0x7F
// is steered, and that replaces BX. Seek low 5 bits of 0 skip the
// dispatch. Otherwise dispatch_seek sees the tag and the BX left by the
// steer, or the BX this proc was entered with. The returned word is that
// BX after the last ship. 1000:2a0c does not write BX.

// @proc 1000:3991
// status: tested
// Odin: steer_side_ships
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

steer_side_ships :: proc(m: ^Machine, side, team_tag: u8, bx: u16) -> u16 {
	ds := transmute(^DS_Segment)&m.ds
	ds.current_side = side
	left := bx
	for slot in 0 ..< 4 {
		al := u8(slot)
		_, _ = ship_ptr_from_al(ds, al)
		// 1000:2a0c: low 2 bits of AL, current_side shifted left twice
		// as a byte, times 0x3B, plus 0x8C64.
		index := (al & 3) | u8(u16(ds.current_side) << 2)
		si := add16(u16(offset_of(DS_Segment, ships)), u16(index) * 0x3B)
		ship := transmute(^Ship_Record)&m.ds[si]
		if ship.shot >= 4 && ship.shot < 0x80 {
			left = steer_shot(m, si)
		}
		kind := ship.seek & 0x1F
		if kind != 0 {
			left = dispatch_seek(m, si, kind, team_tag, left)
		}
	}
	return left
}

// 1000:3974 steer_every_side.
// The name is inferred. Sides 0 through 3 are steered with team tags
// 0x80, 0x40, 0x20, and 0x10. BX is not loaded here. The word one
// side leaves is the limit the next side sees. The returned word is
// what side 3 left.

// @proc 1000:3974
// status: tested
// Odin: steer_every_side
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

steer_every_side :: proc(m: ^Machine, bx: u16) -> u16 {
	left := bx
	left = steer_side_ships(m, 0, 0x80, left)
	left = steer_side_ships(m, 1, 0x40, left)
	left = steer_side_ships(m, 2, 0x20, left)
	left = steer_side_ships(m, 3, 0x10, left)
	return left
}

// 1000:666c store_warp_impulse.
// The name is inferred. AL is stored as warp. The desired impulse
// nibble becomes 0xB and the actual nibble stays. The bytes after
// the RET are a separate code-pointer target, not this procedure.

// @proc 1000:666c
// status: tested
// Odin: store_warp_impulse
// 1000:666c  FUN_1000_666c:
// 1000:666c      88 44 14                 MOV byte ptr [SI + 0x14],AL
// 1000:666f      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:6672      24 0f                    AND AL,0xf
// 1000:6674      0c b0                    OR AL,0xb0
// 1000:6676      88 44 0b                 MOV byte ptr [SI + 0xb],AL
// 1000:6679      c3                       RET

store_warp_impulse :: proc(ship: ^Ship_Record, al: u8) {
	ship.warp = al
	ship.impulse = (ship.impulse & 0x0F) | 0xB0
}

// 1000:6721 drop_impulse.
// The name is inferred. Byte 0x16 bit 2 clear returns. Byte 0x2A
// above 3 returns. An impulse nibble at or below 3 returns.
// Otherwise the impulse byte decrements. That nibble is at least 4,
// so the decrement does not borrow into the high nibble.

// @proc 1000:6721
// status: tested
// Odin: drop_impulse
// 1000:6721  FUN_1000_6721:
// 1000:6721      f6 44 16 04              TEST byte ptr [SI + 0x16],0x4
// 1000:6725      74 12                    JZ 0x1000:6739
// 1000:6727      80 7c 2a 03              CMP byte ptr [SI + 0x2a],0x3
// 1000:672b      77 0c                    JA 0x1000:6739
// 1000:672d      8a 44 0b                 MOV AL,byte ptr [SI + 0xb]
// 1000:6730      24 0f                    AND AL,0xf
// 1000:6732      3c 03                    CMP AL,0x3
// 1000:6734      76 03                    JBE 0x1000:6739
// 1000:6736      fe 4c 0b                 DEC byte ptr [SI + 0xb]
// 1000:6739  LAB_1000_6739:
// 1000:6739      c3                       RET

drop_impulse :: proc(ship: ^Ship_Record) {
	if (ship.byte_16 & 0x04) == 0 {
		return
	}
	if ship.byte_2a > 3 {
		return
	}
	if (ship.impulse & 0x0F) <= 3 {
		return
	}
	ship.impulse -= 1
}

// 1000:673a pick_ship_command.
// The name is inferred. BX starts at 0 and only BL is written. The
// caller at 1000:63b6 stores that byte as a command when carry is set.
// Carry is set exactly when BL is nonzero, so the return value is BL.
// 0x5A is destruct, 0x20 is fire torpedo, 0x50 is forward phasers,
// and 0x4D is drop mine.
//
// Bit 6 of byte 0x16 with energy at or below 0x1F4 returns 0x5A and
// skips the tail. Otherwise energy at or below 0x1B58, a torpedo that
// is not fired, a shot already in flight, or a phaser whose cooldown
// is running calls raise_ship_flags. 1000:673a does not load DI, so
// the word passed through is whatever the caller left at DI+8.
// A fired torpedo or a fired phaser skips that call. The clear path
// ANDs the flags with 0xCF and skips it too.
//
// The tail ORs byte 0x29 bit 1. Seek 2, 3, 0x0A, and 0x0B keep that
// bit and use limit 0x50 with frame mask 0x03. Seek 9 clears the bit
// and uses that same pair. Seek 6 clears the bit and uses limit 0xFA
// with mask 0x0F. The compares use the whole seek byte. A frame whose
// low byte shares a mask bit, a seek distance above the limit, or a
// BL that is already set leaves BL alone. Otherwise BL becomes 0x4D.

// @proc 1000:673a
// status: tested
// Odin: pick_ship_command
// 1000:673a  FUN_1000_673a:
// 1000:673a      bb 00 00                 MOV BX,0x0
// 1000:673d      f6 44 16 42              TEST byte ptr [SI + 0x16],0x42
// 1000:6741      74 1b                    JZ 0x1000:675e
// 1000:6743      f6 44 16 40              TEST byte ptr [SI + 0x16],0x40
// 1000:6747      74 0b                    JZ 0x1000:6754
// 1000:6749      81 7c 08 f4 01           CMP word ptr [SI + 0x8],0x1f4
// 1000:674e      77 04                    JA 0x1000:6754
// 1000:6750      b3 5a                    MOV BL,0x5a
// 1000:6752      f9                       STC
// 1000:6753      c3                       RET
// 1000:6754  LAB_1000_6754:
// 1000:6754      81 7c 08 58 1b           CMP word ptr [SI + 0x8],0x1b58
// 1000:6759      77 03                    JA 0x1000:675e
// 1000:675b      eb 2b                    JMP 0x1000:6788
// 1000:675e  LAB_1000_675e:
// 1000:675e      80 7c 07 00              CMP byte ptr [SI + 0x7],0x0
// 1000:6762      74 2a                    JZ 0x1000:678e
// 1000:6764      f6 44 19 ff              TEST byte ptr [SI + 0x19],0xff
// 1000:6768      75 1e                    JNZ 0x1000:6788
// 1000:676a      8a 44 11                 MOV AL,byte ptr [SI + 0x11]
// 1000:676d      24 1f                    AND AL,0x1f
// 1000:676f      3c 06                    CMP AL,0x6
// 1000:6771      75 07                    JNZ 0x1000:677a
// 1000:6773      81 7c 12 a0 0f           CMP word ptr [SI + 0x12],0xfa0
// 1000:6778      72 06                    JC 0x1000:6780
// 1000:677a  LAB_1000_677a:
// 1000:677a      f6 44 16 63              TEST byte ptr [SI + 0x16],0x63
// 1000:677e      74 0e                    JZ 0x1000:678e
// 1000:6780  LAB_1000_6780:
// 1000:6780      f6 44 15 ff              TEST byte ptr [SI + 0x15],0xff
// 1000:6784      75 02                    JNZ 0x1000:6788
// 1000:6786      b3 20                    MOV BL,0x20
// 1000:6788  LAB_1000_6788:
// 1000:6788      e8 62 00                 CALL 0x1000:67ed
// 1000:678b      eb 1b                    JMP 0x1000:67a8
// 1000:678e  LAB_1000_678e:
// 1000:678e      f6 44 19 ff              TEST byte ptr [SI + 0x19],0xff
// 1000:6792      75 f4                    JNZ 0x1000:6788
// 1000:6794      f6 44 16 50              TEST byte ptr [SI + 0x16],0x50
// 1000:6798      74 0b                    JZ 0x1000:67a5
// 1000:679a      f6 44 15 ff              TEST byte ptr [SI + 0x15],0xff
// 1000:679e      75 e8                    JNZ 0x1000:6788
// 1000:67a0      b3 50                    MOV BL,0x50
// 1000:67a2      eb 04                    JMP 0x1000:67a8
// 1000:67a5  LAB_1000_67a5:
// 1000:67a5      80 24 cf                 AND byte ptr [SI],0xcf
// 1000:67a8  LAB_1000_67a8:
// 1000:67a8      ba 50 00                 MOV DX,0x50
// 1000:67ab      b4 03                    MOV AH,0x3
// 1000:67ad      80 4c 29 02              OR byte ptr [SI + 0x29],0x2
// 1000:67b1      8a 44 11                 MOV AL,byte ptr [SI + 0x11]
// 1000:67b4      3c 02                    CMP AL,0x2
// 1000:67b6      74 1d                    JZ 0x1000:67d5
// 1000:67b8      3c 03                    CMP AL,0x3
// 1000:67ba      74 19                    JZ 0x1000:67d5
// 1000:67bc      3c 0a                    CMP AL,0xa
// 1000:67be      74 15                    JZ 0x1000:67d5
// 1000:67c0      3c 0b                    CMP AL,0xb
// 1000:67c2      74 11                    JZ 0x1000:67d5
// 1000:67c4      80 64 29 fd              AND byte ptr [SI + 0x29],0xfd
// 1000:67c8      3c 09                    CMP AL,0x9
// 1000:67ca      74 09                    JZ 0x1000:67d5
// 1000:67cc      3c 06                    CMP AL,0x6
// 1000:67ce      75 17                    JNZ 0x1000:67e7
// 1000:67d0      ba fa 00                 MOV DX,0xfa
// 1000:67d3      b4 0f                    MOV AH,0xf
// 1000:67d5  LAB_1000_67d5:
// 1000:67d5      84 26 d2 89              TEST byte ptr [0x89d2],AH
// 1000:67d9      75 0c                    JNZ 0x1000:67e7
// 1000:67db      39 54 12                 CMP word ptr [SI + 0x12],DX
// 1000:67de      77 07                    JA 0x1000:67e7
// 1000:67e0      80 fb 00                 CMP BL,0x0
// 1000:67e3      75 02                    JNZ 0x1000:67e7
// 1000:67e5      b3 4d                    MOV BL,0x4d
// 1000:67e7  LAB_1000_67e7:
// 1000:67e7      23 db                    AND BX,BX
// 1000:67e9      74 01                    JZ 0x1000:67ec
// 1000:67eb      f9                       STC
// 1000:67ec  LAB_1000_67ec:
// 1000:67ec      c3                       RET

pick_ship_command :: proc(ds: ^DS_Segment, ship: ^Ship_Record, di_energy: u16) -> u8 {
	bl: u8 = 0
	if ship.byte_16 & 0x42 != 0 {
		if (ship.byte_16 & 0x40) != 0 && ship.energy <= 0x1F4 {
			return 0x5A
		}
		if ship.energy <= 0x1B58 {
			raise_ship_flags(ship, di_energy)
			return ship_command_tail(ds, ship, bl)
		}
	}
	if ship.torpedoes != 0 && ship.shot == 0 {
		seek5 := ship.seek & 0x1F
		if (seek5 == 6 && ship.seek_distance < 0x0FA0) || (ship.byte_16 & 0x63) != 0 {
			if ship.weapons_cooldown == 0 {
				bl = 0x20
			}
			raise_ship_flags(ship, di_energy)
			return ship_command_tail(ds, ship, bl)
		}
	}
	if ship.shot != 0 {
		raise_ship_flags(ship, di_energy)
		return ship_command_tail(ds, ship, bl)
	}
	if ship.byte_16 & 0x50 != 0 {
		if ship.weapons_cooldown == 0 {
			bl = 0x50
		} else {
			raise_ship_flags(ship, di_energy)
		}
		return ship_command_tail(ds, ship, bl)
	}
	ship.flags &= 0xCF
	return ship_command_tail(ds, ship, bl)
}

// 1000:67a8. The shared tail of pick_ship_command.
@(private)
ship_command_tail :: proc(ds: ^DS_Segment, ship: ^Ship_Record, bl: u8) -> u8 {
	command := bl
	limit: u16 = 0x50
	mask: u8 = 0x03
	ship.byte_29 |= 0x02
	seek := ship.seek
	if seek != 2 && seek != 3 && seek != 0x0A && seek != 0x0B {
		ship.byte_29 &= 0xFD
		if seek == 6 {
			limit = 0xFA
			mask = 0x0F
		} else if seek != 9 {
			return command
		}
	}
	if u8(ds.frame_count) & mask != 0 {
		return command
	}
	if ship.seek_distance > limit {
		return command
	}
	if command == 0 {
		command = 0x4D
	}
	return command
}

// 1000:67ed raise_ship_flags.
// The name is inferred. Invisibility of at least 1 sets flag bit 4.
// The word at DI+8 at or below 0x7530 sets flag bit 5. 1000:673a
// does not load DI, so that word is whatever its caller left there.
// Other flag bits stay.

// @proc 1000:67ed
// status: tested
// Odin: raise_ship_flags
// 1000:67ed  FUN_1000_67ed:
// 1000:67ed      80 7c 0f 01              CMP byte ptr [SI + 0xf],0x1
// 1000:67f1      72 03                    JC 0x1000:67f6
// 1000:67f3      80 0c 10                 OR byte ptr [SI],0x10
// 1000:67f6  LAB_1000_67f6:
// 1000:67f6      81 7d 08 30 75           CMP word ptr [DI + 0x8],0x7530
// 1000:67fb      77 03                    JA 0x1000:6800
// 1000:67fd      80 0c 20                 OR byte ptr [SI],0x20
// 1000:6800  LAB_1000_6800:
// 1000:6800      c3                       RET

raise_ship_flags :: proc(ship: ^Ship_Record, di_energy: u16) {
	if ship.invisibility >= 1 {
		ship.flags |= 0x10
	}
	if di_energy <= 0x7530 {
		ship.flags |= 0x20
	}
}

// 1000:6801 count_tagged_planets.
// The name is inferred. 1000:3225 loads the ship plane at SI+5 and
// selects that level's planet array. CX is objects_per_level. A zero
// count visits nothing. 8086 LOOP with CX=0 would repeat 65536 times.
// A count above 0x50 walks out of the selected array into the next bytes.
//
// The tag is 0x80 shifted right by current_side. An 8086 byte shift of
// 8 or more yields 0, so side 8 and above matches nothing. AL counts
// type bytes that have the tag bit. The other planet bytes are not read.

// @proc 1000:6801
// status: tested
// Odin: count_tagged_planets
// 1000:6801  FUN_1000_6801:
// 1000:6801      e8 21 ca                 CALL 0x1000:3225
// 1000:6804      51                       PUSH CX
// 1000:6805      b4 80                    MOV AH,0x80
// 1000:6807      8a 0e 74 a2              MOV CL,byte ptr [0xa274]
// 1000:680b      d2 ec                    SHR AH,CL
// 1000:680d      59                       POP CX
// 1000:680e      32 c0                    XOR AL,AL
// 1000:6810  LAB_1000_6810:
// 1000:6810      84 25                    TEST byte ptr [DI],AH
// 1000:6812      74 02                    JZ 0x1000:6816
// 1000:6814      fe c0                    INC AL
// 1000:6816  LAB_1000_6816:
// 1000:6816      83 c7 0b                 ADD DI,0xb
// 1000:6819      e2 f5                    LOOP 0x1000:6810
// 1000:681b      c3                       RET

count_tagged_planets :: proc(ds: ^DS_Segment, ship: ^Ship_Record) -> u8 {
	array, count := planet_array_for_level(ds, ship.plane)
	tag: u8 = 0
	if ds.current_side < 8 {
		tag = 0x80 >> uint(ds.current_side)
	}
	raw := transmute(^[DS_SIZE]u8)ds
	base := planet_array_offset(ds, array)
	total: u8 = 0
	for i in 0 ..< count {
		di := add16(base, u16(i) * 0x0B)
		if raw[di] & tag != 0 {
			total += 1
		}
	}
	return total
}

// 1000:ac37 checksum_a800.
// The name is inferred. This port returns.
// The original starts AX at 0 and subtracts 0x233 words at CS:A800.
// A zero result returns. A nonzero result clears interrupts and IRETs
// with IP 0, CS 0xFFFF, and flags 0, which lands at FFFF:0000.
// The embedded COM sums to 0, so that path would return. 1000:202f
// calls this when a debris lifetime counts down to zero.

// @proc 1000:ac37
// status: tested
// Odin: checksum_a800
// 1000:ac37  FUN_1000_ac37:
// 1000:ac37      be 00 a8                 MOV SI,0xa800
// 1000:ac3a      b9 33 02                 MOV CX,0x233
// 1000:ac3d      2b c0                    SUB AX,AX
// 1000:ac3f  LAB_1000_ac3f:
// 1000:ac3f      2e 2b 04                 SUB AX,word ptr CS:[SI]
// 1000:ac42      83 c6 02                 ADD SI,0x2
// 1000:ac45      e2 f8                    LOOP 0x1000:ac3f
// 1000:ac47      23 c0                    AND AX,AX
// 1000:ac49      75 02                    JNZ 0x1000:ac4d
// 1000:ac4b      c3                       RET
// 1000:ac4d  LAB_1000_ac4d:
// 1000:ac4d      fa                       CLI
// 1000:ac4e      33 c0                    XOR AX,AX
// 1000:ac50      50                       PUSH AX
// 1000:ac51      48                       DEC AX
// 1000:ac52      50                       PUSH AX
// 1000:ac53      40                       INC AX
// 1000:ac54      50                       PUSH AX
// 1000:ac55      cf                       IRET

checksum_a800 :: proc() {
}
