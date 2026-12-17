/* print.c
 * print_inline2 runs a plaintext drawing script.
 *
 * The argument is a far pointer, so the bytes may live in
 * CS or DS. 00 copies the frame and returns. FF returns
 * and leaves the frame off screen. 01, 02, and 03 store
 * the glyph color at DS:A29B. 04 draws a bitmap through
 * paint_bitmap. 05 places the cursor through move_cursor.
 * 07 starts a local beep through store_if_local. 0A feeds
 * a line or scrolls. 0B clears the frame and homes the
 * cursor. 0C homes the cursor. 0D returns to the start of
 * the text row. 06, 08, 09, 0E, 0F, and 10 are skipped.
 * Bytes 11h through 8Fh draw a glyph from font_pointer.
 * A byte from 90h through FEh advances the cursor by 2
 * and ends the script. FUN_1000_0496, the DOS exit taken
 * for that byte, stays in assembly. No current script
 * contains one.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- print.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 */

#include "game.h"

/* DS:A29B, the last byte of pad_a296. */
#define text_color game.pad_a296[5]

extern void cdecl blit_screen(void);
extern void cdecl clear_offscreen(void);
extern void cdecl paint_bitmap(unsigned char *sprite, unsigned short bx,
                               unsigned short cx, unsigned short dx);
extern void cdecl move_cursor(unsigned short cx, unsigned short dx);
extern void cdecl store_if_local(unsigned short *cell, unsigned short value);

static unsigned short far_word(unsigned char far *p)
{
    return (unsigned short)(p[0] | ((unsigned short)p[1] << 8));
}

/* Unsigned divide by 2F4h. A C divide here would call a
 * Borland helper this link does not include. */
static void carriage_return(void)
{
    unsigned short delta;
    unsigned short row;

    delta = (unsigned short)(game.text_cursor - 0x3F05);
    row = 0x3F05;
    while (delta >= 0x2F4) {
        delta = (unsigned short)(delta - 0x2F4);
        row = (unsigned short)(row + 0x2F4);
    }
    game.text_cursor = row;
}

/* 189 scanlines from DS:41F5 down to DS:3F01, then one
 * text row of zeros. The cursor is left where it was. */
static void scroll_text(void)
{
    unsigned char *dst;
    unsigned char *src;
    unsigned short count;

    dst = (unsigned char *)&game + 0x3F01;
    src = (unsigned char *)&game + 0x41F5;
    count = 0x1F02;
    do {
        dst[0] = src[0];
        dst[1] = src[1];
        dst += 2;
        src += 2;
        count--;
    } while (count != 0);
    count = 0x17A;
    do {
        dst[0] = 0;
        dst[1] = 0;
        dst += 2;
        count--;
    } while (count != 0);
}

static void line_feed(void)
{
    unsigned short next;

    next = (unsigned short)(game.text_cursor + 0x2F4);
    if (next < 0x7E05)
        game.text_cursor = next;
    else
        scroll_text();
}

/* Returns 1 when the glyph byte ends the script. */
static int draw_glyph(unsigned char glyph)
{
    unsigned char *cell;
    unsigned char *font;
    unsigned short offset;
    unsigned short bits;
    unsigned short old;
    unsigned char color;
    unsigned char rows;

    old = game.text_cursor;
    game.text_cursor = (unsigned short)(game.text_cursor + 2);
    if (glyph >= 0x90)
        return 1;
    cell = (unsigned char *)&game + old;
    font = (unsigned char *)&game + game.font_pointer;
    offset = glyph;
    offset = (unsigned short)(offset << 4);
    font += offset;
    color = text_color;
    rows = 8;
    do {
        bits = (unsigned short)(font[0] | ((unsigned short)font[1] << 8));
        font += 2;
        if (color == 2)
            bits = (unsigned short)(bits << 1);
        else if (color == 3)
            bits = (unsigned short)((bits << 1) | bits);
        cell[0] = (unsigned char)bits;
        cell[1] = (unsigned char)(bits >> 8);
        cell += 0x54;
        rows--;
    } while (rows != 0);
    return 0;
}

void cdecl print_inline2(unsigned char far *script)
{
    unsigned char cmd;
    unsigned short si;
    unsigned short cx;
    unsigned short dx;

    for (;;) {
        cmd = script[0];
        script++;
        if (cmd == 0xFF)
            return;
        if (cmd == 0x00) {
            blit_screen();
            return;
        }
        if (cmd > 0x10) {
            if (draw_glyph(cmd))
                return;
            continue;
        }
        if (cmd <= 3) {
            text_color = cmd;
            continue;
        }
        if (cmd == 4) {
            si = far_word(script);
            cx = far_word(script + 2);
            dx = far_word(script + 4);
            game.pad_0004[1] = 0x50;
            game.pad_0004[2] = 0x00;
            paint_bitmap((unsigned char *)&game + si, 0x3F05, cx, dx);
            game.pad_0004[1] = 0x35;
            game.pad_0004[2] = 0x00;
            script += 6;
            continue;
        }
        if (cmd == 5) {
            cx = far_word(script);
            dx = far_word(script + 2);
            script += 4;
            move_cursor((unsigned short)(cx + 4), dx);
            continue;
        }
        if (cmd == 7) {
            store_if_local(&game.sound_beep, 4);
            continue;
        }
        if (cmd == 0x0D) {
            carriage_return();
            continue;
        }
        if (cmd == 0x0A) {
            line_feed();
            continue;
        }
        if (cmd == 0x0B) {
            clear_offscreen();
            game.text_cursor = 0x3F05;
            continue;
        }
        if (cmd == 0x0C) {
            game.text_cursor = 0x3F05;
            continue;
        }
    }
}
