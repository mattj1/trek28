/* game.h
 * C copy of the EQUs and STRUCs in trek.asm.
 *
 * Each macro is the same number as the EQU of that name. A struct
 * field is the same byte offset as the STRUC field of that name.
 * The checks below fail the compile when a field moves. trek.asm
 * remains the copy the assembler uses. Changing a number here does
 * not move the data image.
 *
 * Words are 16 bits and several of them sit at odd offsets, so the
 * records are packed to the byte. Including this file selects byte
 * alignment for the rest of the C file.
 *
 * The macros are C constants. An asm block should not paste one
 * into an instruction: the preprocessor would leave a 0x literal,
 * which the assembler does not accept. DS_BYTE and DS_WORD read
 * the cell through a near pointer. That pointer is the game data
 * once start has set DS to DGROUP.
 *
 * sizeof(SHIP) is 0x3B. The ship array stride is 0xEC, from the
 * comment on the ships EQU. A SHIP pointer advances by the record
 * size, not by that stride.
 */

#ifndef GAME_H
#define GAME_H

#ifdef __TURBOC__
#pragma option -a-
#endif
#pragma pack(1)

#define objects_per_level   0x0000 /* DS byte. Objects placed on a level. */
#define extra_record_count  0x0001 /* DS byte. Extra 0x3B records to build. */
#define galaxy_levels       0x0002 /* DS byte. Valid once DS is the game segment. */
#define serial_dirty        0x0003 /* DS byte. Baud or COM port changed. */
#define initials            0x0007 /* DS bytes 7..9. Three player initials. */
#define player_count        0x000A /* DS byte. 1 or 2. */
#define baud_index          0x000B /* DS byte. 0..7 into the baud table. */
#define com_index           0x000C /* DS byte. 0..3, COM1..COM4. */
#define playing_speed       0x000D /* DS byte. 0 slow .. 3 maximum. */
#define link_type           0x000E /* DS byte. 0 acoustic, nonzero smart. */
#define computer_speed      0x000F /* DS byte. Same scale as playing speed. */
#define player_handicap     0x0010 /* DS byte. 1 expert .. 4 beginner. */
#define computer_handicap   0x0011 /* DS byte. Same scale. */
#define mode_bits           0x0012 /* DS byte. Timed, multi-plane, computers. */
#define computer_bases      0x0013 /* DS byte. Stored 0..2, shown as 1..3. */
#define speaker             0x0014 /* DS byte. Speaker bits for port 61h. */
#define palette             0x0015 /* DS byte. CGA palette bit 0. */
#define font_pointer        0x0016 /* DS word. DS offset of the glyph table. */
#define jump_target         0x00A5 /* DS word. Esc jump offset. */
#define uart_base           0x00A7 /* DS word. UART I/O base. */
#define clear_length        0x00D1 /* DS word. Bytes cleared at rng_seed. */
#define key_read            0x00E1 /* DS word. Read pointer into the key ring. */
#define key_write           0x00E3 /* DS word. Write pointer into the key ring. */
#define rng_seed            0x89D0 /* DS word. Universe id and RNG seed. */
#define frame_count         0x89D2 /* DS word. Frame counter during play. */
#define side_flags          0x89D4 /* DS byte. One flag byte per side. */
#define pic_mask            0xA200 /* DS byte. Saved port 21h mask. */
#define clock_enable        0xA203 /* DS byte. 1 while the clock runs. */
#define clock_ticks         0xA204 /* DS byte. Counts 18 timer ticks. */
#define clock_fifths        0xA205 /* DS byte. Counts five of those. */
#define clock_seconds       0xA206 /* DS byte. */
#define clock_minutes       0xA207 /* DS byte. Timed game starts at 0x1E. */
#define clock_hours         0xA208 /* DS byte. */
#define link_resume         0xA209 /* DS word. Modem-pump resume offset. */
#define wait_byte           0xA254 /* DS byte. INT 3 decrements it. */
#define wait_word           0xA255 /* DS word. INT 3 decrements it. */
#define frame_delay         0xA257 /* DS word. Frame pacing counter. */
#define sound_beep          0xA25A /* DS word. Beep countdown. */
#define sound_mid           0xA25C /* DS word. Mid-tone countdown. */
#define sound_long          0xA25E /* DS word. Long-tone countdown. */
#define sound_list          0xA262 /* DS word. Pointer to divisor words. */
#define menu_index          0xA267 /* DS byte. Primary menu row, 0..7. */
#define pause_mask          0xA26C /* DS byte. Per-ship bits, bit 7 pauses. */
#define pause_delay         0xA26D /* DS byte. Pause arming delay. */
#define local_side          0xA26F /* DS byte. Local player, 0 or 1. */
#define scanner             0xA270 /* DS byte. Short, med, long, or map. */
#define demo_flag           0xA271 /* DS byte. */
#define instructions_seen   0xA272 /* DS byte. Esc sets this. */
#define current_side        0xA274 /* DS byte. Side being updated, 0..3. */
#define saved_int1c_offset  0xA27A /* DS word. Previous INT 1Ch offset. */
#define saved_int1c_segment 0xA27C /* DS word. Previous INT 1Ch segment. */
#define team_tag            0xA282 /* DS byte. Copied into bases and ships. */
#define setup_cursor        0xA33E /* DS byte. Setup menu row. */
#define menu_handler        0xA341 /* DS word. Menu handler offset. */
#define saved_sp            0xA343 /* DS word. SP saved across the menus. */
#define ships               0x8C64 /* DS offset of side 0, ship 0. */

/* SS = DS + this many paragraphs. SS:0 is DS:A6B0. */
#define stack_paragraphs    0x0A6B

#define DS_BYTE(offset) (*(unsigned char *)(unsigned)(offset))
#define DS_WORD(offset) (*(unsigned short *)(unsigned)(offset))

/* Ship record, 0x3B bytes. The array at ships has stride 0xEC.
 * Side 0 bases begin at DS:9014h. */
typedef struct SHIP {
    unsigned char  ship_flags;
    unsigned short ship_x;
    unsigned short ship_y;
    unsigned char  ship_plane;
    unsigned char  ship_mines;
    unsigned char  ship_torpedoes;
    unsigned short ship_energy;
    unsigned char  ship_heading;
    unsigned char  ship_impulse;
    unsigned short ship_pending_charge;
    unsigned char  ship_damage;
    unsigned char  ship_invisibility;
    unsigned char  ship_impulse_wait;
    unsigned char  ship_seek;
    unsigned short ship_seek_distance;
    unsigned char  ship_warp;
    unsigned char  ship_weapons_cooldown;
    unsigned char  ship_byte_16;
    unsigned char  ship_own_side;
    unsigned char  ship_team;
    unsigned char  ship_shot;
    unsigned short ship_shot_x;
    unsigned short ship_shot_y;
    unsigned char  ship_shot_level;
    unsigned short ship_shot_heading;
    unsigned char  ship_pad_21;
    unsigned char  ship_get_mine;
    unsigned char  ship_byte_23;
    unsigned short ship_word_24;
    unsigned short ship_word_26;
    unsigned char  ship_byte_28;
    unsigned char  ship_byte_29;
    unsigned char  ship_byte_2a;
    unsigned char  ship_fire_control;
    unsigned char  ship_pad_2c;
    unsigned short ship_homing_x;
    unsigned short ship_homing_y;
    unsigned char  ship_homing_level;
    unsigned short ship_formation;
    unsigned char  ship_byte_34;
    unsigned char  ship_pad_35[6];
} SHIP;

/* Base, 0x0E bytes, at DS:9014h for side 0. */
typedef struct BASE {
    unsigned char  base_hud;
    unsigned short base_x;
    unsigned short base_y;
    unsigned char  base_level;
    unsigned char  base_mines;
    unsigned char  base_torpedoes;
    unsigned short base_energy;
    unsigned char  base_ships;
    unsigned char  base_side;
    unsigned char  base_team;
    unsigned char  base_alive;
} BASE;

/* Mine slot, 8 bytes. Twenty slots per side from DS:904Ch. */
typedef struct MINE {
    unsigned char  mine_lifetime;
    unsigned short mine_x;
    unsigned short mine_y;
    unsigned char  mine_level;
    unsigned char  mine_side;
    unsigned char  mine_team;
} MINE;

/* Wreck, 7 bytes. Forty-eight of them at DS:A08Ch. */
typedef struct WRECK {
    unsigned char  wreck_lifetime;
    unsigned short wreck_x;
    unsigned short wreck_y;
    unsigned char  wreck_level;
    unsigned char  wreck_team;
} WRECK;

/* Planet, 0x0B bytes. Level arrays begin at DS:92CCh. */
typedef struct PLANET {
    unsigned char  planet_type;
    unsigned short planet_x;
    unsigned short planet_y;
    unsigned char  planet_level;
    unsigned char  planet_lifetime;
    unsigned char  planet_phase;
    unsigned char  planet_orbit;
    unsigned char  planet_byte_09;
    unsigned char  planet_byte_0a;
} PLANET;

#include <stddef.h>

#define CHECK_AT(type, field, value) \
    typedef char type##_##field##_at[((offsetof(type, field) == (value)) ? 1 : -1)]
#define CHECK_SIZE(type, value) \
    typedef char type##_size[((sizeof(type) == (value)) ? 1 : -1)]

typedef char word_is_16[(sizeof(unsigned short) == 2) ? 1 : -1];

CHECK_AT(SHIP, ship_flags, 0);
CHECK_AT(SHIP, ship_x, 1);
CHECK_AT(SHIP, ship_y, 3);
CHECK_AT(SHIP, ship_plane, 5);
CHECK_AT(SHIP, ship_mines, 6);
CHECK_AT(SHIP, ship_torpedoes, 7);
CHECK_AT(SHIP, ship_energy, 8);
CHECK_AT(SHIP, ship_heading, 0x0A);
CHECK_AT(SHIP, ship_impulse, 0x0B);
CHECK_AT(SHIP, ship_pending_charge, 0x0C);
CHECK_AT(SHIP, ship_damage, 0x0E);
CHECK_AT(SHIP, ship_invisibility, 0x0F);
CHECK_AT(SHIP, ship_impulse_wait, 0x10);
CHECK_AT(SHIP, ship_seek, 0x11);
CHECK_AT(SHIP, ship_seek_distance, 0x12);
CHECK_AT(SHIP, ship_warp, 0x14);
CHECK_AT(SHIP, ship_weapons_cooldown, 0x15);
CHECK_AT(SHIP, ship_byte_16, 0x16);
CHECK_AT(SHIP, ship_own_side, 0x17);
CHECK_AT(SHIP, ship_team, 0x18);
CHECK_AT(SHIP, ship_shot, 0x19);
CHECK_AT(SHIP, ship_shot_x, 0x1A);
CHECK_AT(SHIP, ship_shot_y, 0x1C);
CHECK_AT(SHIP, ship_shot_level, 0x1E);
CHECK_AT(SHIP, ship_shot_heading, 0x1F);
CHECK_AT(SHIP, ship_pad_21, 0x21);
CHECK_AT(SHIP, ship_get_mine, 0x22);
CHECK_AT(SHIP, ship_byte_23, 0x23);
CHECK_AT(SHIP, ship_word_24, 0x24);
CHECK_AT(SHIP, ship_word_26, 0x26);
CHECK_AT(SHIP, ship_byte_28, 0x28);
CHECK_AT(SHIP, ship_byte_29, 0x29);
CHECK_AT(SHIP, ship_byte_2a, 0x2A);
CHECK_AT(SHIP, ship_fire_control, 0x2B);
CHECK_AT(SHIP, ship_pad_2c, 0x2C);
CHECK_AT(SHIP, ship_homing_x, 0x2D);
CHECK_AT(SHIP, ship_homing_y, 0x2F);
CHECK_AT(SHIP, ship_homing_level, 0x31);
CHECK_AT(SHIP, ship_formation, 0x32);
CHECK_AT(SHIP, ship_byte_34, 0x34);
CHECK_AT(SHIP, ship_pad_35, 0x35);
CHECK_SIZE(SHIP, 0x3B);

CHECK_AT(BASE, base_hud, 0);
CHECK_AT(BASE, base_x, 1);
CHECK_AT(BASE, base_y, 3);
CHECK_AT(BASE, base_level, 5);
CHECK_AT(BASE, base_mines, 6);
CHECK_AT(BASE, base_torpedoes, 7);
CHECK_AT(BASE, base_energy, 8);
CHECK_AT(BASE, base_ships, 0x0A);
CHECK_AT(BASE, base_side, 0x0B);
CHECK_AT(BASE, base_team, 0x0C);
CHECK_AT(BASE, base_alive, 0x0D);
CHECK_SIZE(BASE, 0x0E);

CHECK_AT(MINE, mine_lifetime, 0);
CHECK_AT(MINE, mine_x, 1);
CHECK_AT(MINE, mine_y, 3);
CHECK_AT(MINE, mine_level, 5);
CHECK_AT(MINE, mine_side, 6);
CHECK_AT(MINE, mine_team, 7);
CHECK_SIZE(MINE, 8);

CHECK_AT(WRECK, wreck_lifetime, 0);
CHECK_AT(WRECK, wreck_x, 1);
CHECK_AT(WRECK, wreck_y, 3);
CHECK_AT(WRECK, wreck_level, 5);
CHECK_AT(WRECK, wreck_team, 6);
CHECK_SIZE(WRECK, 7);

CHECK_AT(PLANET, planet_type, 0);
CHECK_AT(PLANET, planet_x, 1);
CHECK_AT(PLANET, planet_y, 3);
CHECK_AT(PLANET, planet_level, 5);
CHECK_AT(PLANET, planet_lifetime, 6);
CHECK_AT(PLANET, planet_phase, 7);
CHECK_AT(PLANET, planet_orbit, 8);
CHECK_AT(PLANET, planet_byte_09, 9);
CHECK_AT(PLANET, planet_byte_0a, 0x0A);
CHECK_SIZE(PLANET, 0x0B);

#endif
