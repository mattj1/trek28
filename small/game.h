/* game.h
 * C copy of the EQUs and STRUCs in trek.asm.
 *
 * GAME is a packed view of the data image at DS:0. The type
 * allocates no storage. In the Small EXE, DGROUP begins at that
 * image, so a near pointer of 0 is the first byte. game.palette
 * is the same cell as palette EQU 15h. The checks fail the
 * compile when a field moves. trek.asm remains the copy the
 * assembler uses. Changing a field here leaves the data image
 * where data.asm placed it.
 *
 * Words are 16 bits and several of them sit at odd offsets, so
 * the records are packed to the byte. Including this file selects
 * byte alignment for the rest of the C file.
 *
 * DS_BYTE and DS_WORD read a cell by its numeric offset. A cell
 * with no field yet still uses them. Copy a cell into a C local
 * before an asm block. Borland's assembler rejects a substituted
 * 0x literal.
 *
 * The gap from key_write to rng_seed is split so each member
 * stays within 32767 bytes. The picture at 0x39C1 is 216
 * scanlines of 84 bytes, inside that limit. sizeof(GAME)
 * is 0xA352, under the 64KB struct limit.
 *
 * sizeof(SHIP) is 0x3B. Eight records sit at 0x8A8C, then
 * sixteen ships at 0x8C64, four per side. The side stride
 * 0xEC is 4 * 0x3B. Bases, mines, planets, and wrecks follow
 * in the same image.
 */

#ifndef GAME_H
#define GAME_H

#ifdef __TURBOC__
#pragma option -a-
#endif
#pragma pack(1)

/* SS = DS + this many paragraphs. SS:0 is DS:A6B0. */
#define stack_paragraphs    0x0A6B

#define DS_BYTE(offset) (*(unsigned char *)(unsigned)(offset))
#define DS_WORD(offset) (*(unsigned short *)(unsigned)(offset))

/* Shared prefix of ships, bases, mines, planets, and wrecks.
 * x is +1 and y is +3. pos_level is the plane or level at +5.
 * toroidal_distance does not read it. distance_or_far does. */
typedef struct POS {
    unsigned char  pos_pad;
    unsigned short pos_x;
    unsigned short pos_y;
    unsigned char  pos_level;
} POS;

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

/* Side id, 11 bytes. Four of them at DS:A226h. */
typedef struct SIDE_ID {
    unsigned char id_letters[3];
    unsigned char id_mark;
    unsigned char id_handicap;
    unsigned char id_pad[6];
} SIDE_ID;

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

/* One buffered scanline, 84 bytes. left is the margin
 * blit_screen skips. pixels is the 80-byte CGA line,
 * 320 pixels at 2 bits each. */
typedef struct SCANLINE {
    unsigned char left[4];
    unsigned char pixels[80];
} SCANLINE;

/* DS:39C1 through DS:80A0. 16 scanlines sit above the
 * screen. line[0].left is DS:3F01. line[0].pixels is the
 * visible origin DS:3F05. FUN_1000_5450 zeros the block. */
typedef struct OFFSCREEN {
    SCANLINE above[16];
    SCANLINE line[200];
} OFFSCREEN;

/* Data image from DS:0 through saved_sp. Offsets match the EQUs. */
typedef struct GAME {
    unsigned char  objects_per_level;   /* 0x0000 Objects placed on a level. */
    unsigned char  extra_record_count;  /* 0x0001 Extra 0x3B records to build. */
    unsigned char  galaxy_levels;       /* 0x0002 Valid once DS is the game segment. */
    unsigned char  serial_dirty;        /* 0x0003 Baud or COM port changed. */
    unsigned char  pad_0004[3];         /* 0x0004 through 0x0006. */
    unsigned char  initials[3];         /* 0x0007 Three player initials. */
    unsigned char  player_count;        /* 0x000A 1 or 2. */
    unsigned char  baud_index;          /* 0x000B 0..7 into the baud table. */
    unsigned char  com_index;           /* 0x000C 0..3, COM1..COM4. */
    unsigned char  playing_speed;       /* 0x000D 0 slow .. 3 maximum. */
    unsigned char  link_type;           /* 0x000E 0 acoustic, nonzero smart. */
    unsigned char  computer_speed;      /* 0x000F Same scale as playing speed. */
    unsigned char  player_handicap;     /* 0x0010 1 expert .. 4 beginner. */
    unsigned char  computer_handicap;   /* 0x0011 Same scale. */
    unsigned char  mode_bits;           /* 0x0012 Timed, multi-plane, computers. */
    unsigned char  computer_bases;      /* 0x0013 Stored 0..2, shown as 1..3. */
    unsigned char  speaker;             /* 0x0014 Speaker bits for port 61h. */
    unsigned char  palette;             /* 0x0015 CGA palette bit 0. */
    unsigned short font_pointer;        /* 0x0016 DS offset of the glyph table. */
    unsigned char  pad_0018[0x8D];      /* 0x0018 through 0x00A4. */
    unsigned short jump_target;         /* 0x00A5 Esc jump offset. */
    unsigned short uart_base;           /* 0x00A7 UART I/O base. */
    unsigned char  pad_00a9[0x28];      /* 0x00A9 through 0x00D0. */
    unsigned short clear_length;        /* 0x00D1 Bytes cleared at rng_seed. */
    unsigned char  pad_00d3[0x0D];      /* 0x00D3 through 0x00DF. */
    unsigned char  message_countdown;   /* 0x00E0 Message line timer. */
    unsigned short key_read;            /* 0x00E1 Read pointer into the key ring. */
    unsigned short key_write;           /* 0x00E3 Write pointer into the key ring. */
    unsigned char  key_ring[8];         /* 0x00E5 through 0x00EC. */
    unsigned char  pad_00ed[0x38D4];    /* 0x00ED through 0x39C0. */
    OFFSCREEN      offscreen;           /* 0x39C1 through 0x80A0. */
    unsigned char  pad_80a1[0x44];      /* 0x80A1 through 0x80E4. */
    unsigned char  pad_80e5[0x8EB];     /* 0x80E5 through 0x89CF. */
    unsigned short rng_seed;            /* 0x89D0 Universe id and RNG seed. */
    unsigned short frame_count;         /* 0x89D2 Frame counter during play. */
    unsigned char  side_flags[4];       /* 0x89D4 One flag byte per side. */
    unsigned char  side_89d8[4];        /* 0x89D8 One byte per side. Exactly 1 clears ship energy. */
    unsigned char  side_89dc[4];        /* 0x89DC Alive ships plus ships remaining. */
    unsigned char  side_end[4];         /* 0x89E0 Nonzero selects the end text. */
    unsigned short side_score[4];       /* 0x89E4 One word per side. */
    unsigned char  pad_89ec[0xA0];      /* 0x89EC through 0x8A8B. */
    SHIP           extra_records[8];    /* 0x8A8C Eight records ahead of the ships. */
    SHIP           ships[16];           /* 0x8C64 Four sides, four ships. */
    BASE           bases[4];            /* 0x9014 One base per side. */
    MINE           mines[80];           /* 0x904C Twenty slots per side. */
    PLANET         planets[4][80];      /* 0x92CC Four levels, 80 planets. */
    WRECK          wrecks[48];          /* 0xA08C */
    unsigned char  pad_a1dc[0x24];      /* 0xA1DC through 0xA1FF. */
    unsigned char  pic_mask;            /* 0xA200 Saved port 21h mask. */
    unsigned char  pad_a201[2];         /* 0xA201 through 0xA202. */
    unsigned char  clock_enable;        /* 0xA203 1 while the clock runs. */
    unsigned char  clock_ticks;         /* 0xA204 Counts 18 timer ticks. */
    unsigned char  clock_fifths;        /* 0xA205 Counts five of those. */
    unsigned char  clock_seconds;       /* 0xA206 */
    unsigned char  clock_minutes;       /* 0xA207 Timed game starts at 0x1E. */
    unsigned char  clock_hours;         /* 0xA208 */
    unsigned short link_resume;         /* 0xA209 Modem-pump resume offset. */
    unsigned char  pad_a20b[2];         /* 0xA20B through 0xA20C. */
    unsigned char  key_packet[4];       /* 0xA20D through 0xA210. */
    unsigned char  message_char;        /* 0xA211 Key being edited or dispatched. */
    unsigned char  pad_a212[0x14];      /* 0xA212 through 0xA225. */
    SIDE_ID        side_ids[4];         /* 0xA226 Eleven bytes per side. */
    unsigned char  pad_a252[2];         /* 0xA252 through 0xA253. */
    unsigned char  wait_byte;           /* 0xA254 INT 3 decrements it. */
    unsigned short wait_word;           /* 0xA255 INT 3 decrements it. */
    unsigned short frame_delay;         /* 0xA257 Frame pacing counter. */
    unsigned char  ctrl_c_count;        /* 0xA259. Ctrl-C presses. 2 returns key 0x85. */
    unsigned short sound_beep;          /* 0xA25A Beep countdown. */
    unsigned short sound_mid;           /* 0xA25C Mid-tone countdown. */
    unsigned short sound_long;          /* 0xA25E Long-tone countdown. */
    unsigned char  pad_a260[2];         /* 0xA260 through 0xA261. */
    unsigned short sound_list;          /* 0xA262 Pointer to divisor words. */
    unsigned char  pad_a264[3];         /* 0xA264 through 0xA266. A264h is the script mode. */
    unsigned char  menu_index;          /* 0xA267 Primary menu row, 0..7. */
    unsigned char  pad_a268[4];         /* 0xA268 through 0xA26B. */
    unsigned char  pause_mask;          /* 0xA26C Per-ship bits, bit 7 pauses. */
    unsigned char  pause_delay;         /* 0xA26D Pause arming delay. */
    unsigned char  pad_a26e[1];         /* 0xA26E Unnamed byte the game writes. */
    unsigned char  local_side;          /* 0xA26F Local player, 0 or 1. */
    unsigned char  scanner;             /* 0xA270 Short, med, long, or map. */
    unsigned char  demo_flag;           /* 0xA271 */
    unsigned char  instructions_seen;   /* 0xA272 Esc sets this. */
    unsigned char  pad_a273[1];         /* 0xA273 */
    unsigned char  current_side;        /* 0xA274 Side being updated, 0..3. */
    unsigned char  pad_a275[5];         /* 0xA275 through 0xA279. */
    unsigned short saved_int1c_offset;  /* 0xA27A Previous INT 1Ch offset. */
    unsigned short saved_int1c_segment; /* 0xA27C Previous INT 1Ch segment. */
    unsigned char  pad_a27e[2];         /* 0xA27E through 0xA27F. */
    unsigned char  byte_a280;           /* 0xA280 Set when a planet lifetime hits 0. */
    unsigned char  pad_a281[1];         /* 0xA281 */
    unsigned char  team_tag;            /* 0xA282 Copied into bases and ships. */
    unsigned short delta_x;            /* 0xA283 Short X from range_heading. */
    unsigned short delta_y;            /* 0xA285 Short Y from range_heading. */
    unsigned short abs_delta_x;        /* 0xA287 Absolute short X. */
    unsigned short abs_delta_y;        /* 0xA289 Absolute short Y. */
    unsigned short view_min_x;         /* 0xA28B Scanner window. Map stores 0. */
    unsigned short view_max_x;         /* 0xA28D Map stores 0x3FFF. */
    unsigned short view_min_y;         /* 0xA28F Scanner window. Map stores 0. */
    unsigned short view_max_y;         /* 0xA291 Map stores 0x3FFF. */
    unsigned short text_cursor;        /* 0xA293 Offscreen offset of the next glyph. */
    unsigned char  byte_a295;           /* 0xA295 Ships still alive in the side walk. */
    unsigned char  pad_a296[6];         /* 0xA296 through 0xA29B. */
    unsigned char  byte_a29c;           /* 0xA29C Stock-transfer flags. */
    unsigned char  pad_a29d[1];         /* 0xA29D. */
    unsigned char  message_queue[4][0x28]; /* 0xA29E through 0xA33D. */
    unsigned char  setup_cursor;        /* 0xA33E Setup menu row. */
    unsigned char  pad_a33f[2];         /* 0xA33F through 0xA340. */
    unsigned short menu_handler;        /* 0xA341 Menu handler offset. */
    unsigned short saved_sp;            /* 0xA343 SP saved across the menus. */
    unsigned char  pad_a345[0x0B];      /* 0xA345 through 0xA34F. */
    unsigned short selected_ship;       /* 0xA350. SI saved across a key. */
} GAME;

/* Near overlay. DS is DGROUP, and DGROUP begins at this image. */
#define game (*(GAME *)0)

#include <stddef.h>

#define CHECK_AT(type, field, value) \
    typedef char type##_##field##_at[((offsetof(type, field) == (value)) ? 1 : -1)]
#define CHECK_SIZE(type, value) \
    typedef char type##_size[((sizeof(type) == (value)) ? 1 : -1)]

typedef char word_is_16[(sizeof(unsigned short) == 2) ? 1 : -1];

CHECK_AT(POS, pos_x, 1);
CHECK_AT(POS, pos_y, 3);
CHECK_AT(POS, pos_level, 5);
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

CHECK_AT(SIDE_ID, id_letters, 0);
CHECK_AT(SIDE_ID, id_mark, 3);
CHECK_AT(SIDE_ID, id_handicap, 4);
CHECK_SIZE(SIDE_ID, 11);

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

CHECK_AT(GAME, objects_per_level, 0x0000);
CHECK_AT(GAME, extra_record_count, 0x0001);
CHECK_AT(GAME, galaxy_levels, 0x0002);
CHECK_AT(GAME, serial_dirty, 0x0003);
CHECK_AT(GAME, pad_0004, 0x0004);
CHECK_AT(GAME, initials, 0x0007);
CHECK_AT(GAME, player_count, 0x000A);
CHECK_AT(GAME, baud_index, 0x000B);
CHECK_AT(GAME, com_index, 0x000C);
CHECK_AT(GAME, playing_speed, 0x000D);
CHECK_AT(GAME, link_type, 0x000E);
CHECK_AT(GAME, computer_speed, 0x000F);
CHECK_AT(GAME, player_handicap, 0x0010);
CHECK_AT(GAME, computer_handicap, 0x0011);
CHECK_AT(GAME, mode_bits, 0x0012);
CHECK_AT(GAME, computer_bases, 0x0013);
CHECK_AT(GAME, speaker, 0x0014);
CHECK_AT(GAME, palette, 0x0015);
CHECK_AT(GAME, font_pointer, 0x0016);
CHECK_AT(GAME, pad_0018, 0x0018);
CHECK_AT(GAME, jump_target, 0x00A5);
CHECK_AT(GAME, uart_base, 0x00A7);
CHECK_AT(GAME, pad_00a9, 0x00A9);
CHECK_AT(GAME, clear_length, 0x00D1);
CHECK_AT(GAME, pad_00d3, 0x00D3);
CHECK_AT(GAME, message_countdown, 0x00E0);
CHECK_AT(GAME, key_read, 0x00E1);
CHECK_AT(GAME, key_write, 0x00E3);
CHECK_AT(GAME, key_ring, 0x00E5);
CHECK_AT(GAME, pad_00ed, 0x00ED);
CHECK_AT(GAME, offscreen, 0x39C1);
CHECK_AT(GAME, pad_80a1, 0x80A1);
CHECK_AT(GAME, pad_80e5, 0x80E5);
CHECK_AT(SCANLINE, left, 0);
CHECK_AT(SCANLINE, pixels, 4);
CHECK_SIZE(SCANLINE, 0x54);
CHECK_AT(OFFSCREEN, above, 0);
CHECK_AT(OFFSCREEN, line, 0x540);
CHECK_SIZE(OFFSCREEN, 0x46E0);
typedef char offscreen_visible_pixels_at[
    (offsetof(GAME, offscreen.line[0].pixels) == 0x3F05) ? 1 : -1];
CHECK_AT(GAME, rng_seed, 0x89D0);
CHECK_AT(GAME, frame_count, 0x89D2);
CHECK_AT(GAME, side_flags, 0x89D4);
CHECK_AT(GAME, side_89d8, 0x89D8);
CHECK_AT(GAME, side_89dc, 0x89DC);
CHECK_AT(GAME, side_end, 0x89E0);
CHECK_AT(GAME, side_score, 0x89E4);
CHECK_AT(GAME, pad_89ec, 0x89EC);
CHECK_AT(GAME, extra_records, 0x8A8C);
CHECK_AT(GAME, ships, 0x8C64);
CHECK_AT(GAME, bases, 0x9014);
CHECK_AT(GAME, mines, 0x904C);
CHECK_AT(GAME, planets, 0x92CC);
CHECK_AT(GAME, wrecks, 0xA08C);
CHECK_AT(GAME, pad_a1dc, 0xA1DC);
CHECK_AT(GAME, pic_mask, 0xA200);
CHECK_AT(GAME, pad_a201, 0xA201);
CHECK_AT(GAME, clock_enable, 0xA203);
CHECK_AT(GAME, clock_ticks, 0xA204);
CHECK_AT(GAME, clock_fifths, 0xA205);
CHECK_AT(GAME, clock_seconds, 0xA206);
CHECK_AT(GAME, clock_minutes, 0xA207);
CHECK_AT(GAME, clock_hours, 0xA208);
CHECK_AT(GAME, link_resume, 0xA209);
CHECK_AT(GAME, pad_a20b, 0xA20B);
CHECK_AT(GAME, key_packet, 0xA20D);
CHECK_AT(GAME, message_char, 0xA211);
CHECK_AT(GAME, pad_a212, 0xA212);
CHECK_AT(GAME, side_ids, 0xA226);
CHECK_AT(GAME, pad_a252, 0xA252);
CHECK_AT(GAME, wait_byte, 0xA254);
CHECK_AT(GAME, wait_word, 0xA255);
CHECK_AT(GAME, frame_delay, 0xA257);
CHECK_AT(GAME, ctrl_c_count, 0xA259);
CHECK_AT(GAME, sound_beep, 0xA25A);
CHECK_AT(GAME, sound_mid, 0xA25C);
CHECK_AT(GAME, sound_long, 0xA25E);
CHECK_AT(GAME, pad_a260, 0xA260);
CHECK_AT(GAME, sound_list, 0xA262);
CHECK_AT(GAME, pad_a264, 0xA264);
CHECK_AT(GAME, menu_index, 0xA267);
CHECK_AT(GAME, pad_a268, 0xA268);
CHECK_AT(GAME, pause_mask, 0xA26C);
CHECK_AT(GAME, pause_delay, 0xA26D);
CHECK_AT(GAME, pad_a26e, 0xA26E);
CHECK_AT(GAME, local_side, 0xA26F);
CHECK_AT(GAME, scanner, 0xA270);
CHECK_AT(GAME, demo_flag, 0xA271);
CHECK_AT(GAME, instructions_seen, 0xA272);
CHECK_AT(GAME, pad_a273, 0xA273);
CHECK_AT(GAME, current_side, 0xA274);
CHECK_AT(GAME, pad_a275, 0xA275);
CHECK_AT(GAME, saved_int1c_offset, 0xA27A);
CHECK_AT(GAME, saved_int1c_segment, 0xA27C);
CHECK_AT(GAME, pad_a27e, 0xA27E);
CHECK_AT(GAME, byte_a280, 0xA280);
CHECK_AT(GAME, pad_a281, 0xA281);
CHECK_AT(GAME, team_tag, 0xA282);
CHECK_AT(GAME, delta_x, 0xA283);
CHECK_AT(GAME, delta_y, 0xA285);
CHECK_AT(GAME, abs_delta_x, 0xA287);
CHECK_AT(GAME, abs_delta_y, 0xA289);
CHECK_AT(GAME, view_min_x, 0xA28B);
CHECK_AT(GAME, view_max_x, 0xA28D);
CHECK_AT(GAME, view_min_y, 0xA28F);
CHECK_AT(GAME, view_max_y, 0xA291);
CHECK_AT(GAME, text_cursor, 0xA293);
CHECK_AT(GAME, byte_a295, 0xA295);
CHECK_AT(GAME, pad_a296, 0xA296);
CHECK_AT(GAME, byte_a29c, 0xA29C);
CHECK_AT(GAME, pad_a29d, 0xA29D);
CHECK_AT(GAME, message_queue, 0xA29E);
CHECK_AT(GAME, setup_cursor, 0xA33E);
CHECK_AT(GAME, pad_a33f, 0xA33F);
CHECK_AT(GAME, menu_handler, 0xA341);
CHECK_AT(GAME, saved_sp, 0xA343);
CHECK_AT(GAME, pad_a345, 0xA345);
CHECK_AT(GAME, selected_ship, 0xA350);
CHECK_SIZE(GAME, 0xA352);

#endif
