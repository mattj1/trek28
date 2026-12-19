/* platform.c
 * Platform services: input, sound, and graphics.
 *
 * platform_key is the key source. Another platform replaces
 * this function. The DOS build calls bios_key.
 *
 * clear_offscreen is FUN_1000_5450. It zeros game.offscreen,
 * the 216 scanlines from DS:39C1 through DS:80A0.
 * paint_frame is FUN_1000_5464. The low 2 bits of AX
 * select one of the four fill_colors words. Edges are
 * written on all 200 visible scanlines, then 50-byte
 * bars replace the first two and last two lines.
 * blit_screen copies those 200 lines to CGA segment
 * B800. Even lines start at offset 0 and odd lines
 * start at offset 2000h. Each copy is 80 bytes, and
 * the 4-byte left margin is skipped.
 * paint_bitmap is FUN_1000_54ed. BX is the origin,
 * CX is the pixel X, and the low byte of DX is the
 * scanline. The bitmap's first word is width and
 * height. Each later pair is a mask and a pixel byte.
 * move_cursor is FUN_1000_5669. CX is the byte column
 * and the low byte of DX is the scanline. The word
 * text_cursor becomes 3F01h plus that column and
 * scanline.
 * draw_speaker_mark is FUN_1000_5678. The low two
 * bits of speaker clear, and the mark stays unpainted.
 * Otherwise the sprite at DS:0133 is painted at
 * origin 3F37h, pixel X 21h, scanline 0.
 * draw_flag_mark is FUN_1000_568c. The HUD ship is
 * the word in pad_a296 bytes 1 and 2. ship_byte_29
 * bit 0 clear leaves the mark unpainted. Bit 0 set
 * and bit 1 clear paints every frame. Both bits set
 * paints when frame_count bit 0 is set. The sprite
 * at DS:013F is painted at origin 3F37h, pixel X
 * 1Fh, scanline 1Ah. draw_hud reads nothing back.
 * draw_impulse_gauge is FUN_1000_56b0. AL is the
 * impulse. The face at DS:04D3 is painted at origin
 * 3F37h, pixel X 24h, scanline 0. Each nibble selects
 * a 20-byte record, and 0Bh through 0Fh select record
 * 0Bh. The high-nibble table is DS:0D3B and the
 * low-nibble table is DS:0E2B. A record is an X
 * offset, a scanline, and a sprite. Pixel X is 24h
 * plus the offset. draw_hud reads nothing back.
 * draw_heading_gauge is FUN_1000_5711. AL is the
 * heading. The face at DS:0727 is painted at origin
 * 3F37h, pixel X 0, scanline 0. Each nibble from 0
 * through F selects a 28-byte record. The high-nibble
 * table is DS:0F1B and the low-nibble table is
 * DS:10D3. A record is pixel X, a scanline, and a
 * sprite. draw_hud reads nothing back.
 * draw_mine_icons is FUN_1000_575e. AL is the number
 * of icons. Zero paints nothing. Each icon is the
 * sprite at DS:18A3, origin 3F37h, scanline 0. Pixel
 * X starts at 4Ah and advances by 8. draw_hud reads
 * nothing back.
 * draw_torpedo_icons is FUN_1000_5778. AL is the
 * count. A count below 0Bh paints that many icons
 * from DS:128B. A count of 0Bh or above paints 9 of
 * those icons and then the sprite at DS:129D. Pixel
 * X starts at 4Bh and the scanline starts at 0Ch.
 * X advances by 8. When X becomes 73h, the scanline
 * advances by 0Bh and X returns to 4Bh. draw_hud
 * reads nothing back.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- platform.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 */

#include "game.h"

extern unsigned short cdecl bios_key(void);

unsigned short cdecl platform_key(void)
{
    return bios_key();
}

void cdecl clear_offscreen(void)
{
    unsigned char *p;
    unsigned short count;

    p = (unsigned char *)&game.offscreen;
    count = 0x2370;
    do {
        p[0] = 0;
        p[1] = 0;
        p += 2;
        count--;
    } while (count != 0);
}

static void store_color_words(unsigned char *p, unsigned short color)
{
    unsigned short count;

    count = 0x19;
    do {
        p[0] = (unsigned char)color;
        p[1] = (unsigned char)(color >> 8);
        p += 2;
        count--;
    } while (count != 0);
}

void cdecl paint_frame(unsigned short ax)
{
    unsigned short color;
    unsigned char *p;
    unsigned short count;
    unsigned char left;
    unsigned char right;

    if ((ax & 3) == 0)
        color = 0x5555;
    else if ((ax & 3) == 1)
        color = 0xFFFF;
    else if ((ax & 3) == 2)
        color = 0xBBBB;
    else
        color = 0xAAAA;
    left = (unsigned char)((color >> 8) & 0xF0);
    right = (unsigned char)(color & 0x0F);
    p = game.offscreen.line[0].pixels;
    count = 0xC8;
    do {
        p[0] = left;
        p[0x31] = right;
        p += 0x54;
        count--;
    } while (count != 0);
    store_color_words(game.offscreen.line[0].pixels, color);
    store_color_words(game.offscreen.line[1].pixels, color);
    store_color_words(game.offscreen.line[198].pixels, color);
    store_color_words(game.offscreen.line[199].pixels, color);
}

void cdecl blit_screen(void)
{
    unsigned char far *even;
    unsigned char far *odd;
    unsigned char *src;
    unsigned short pairs;
    unsigned short count;

    even = (unsigned char far *)0xB8000000UL;
    odd = (unsigned char far *)0xB8002000UL;
    src = game.offscreen.line[0].pixels;
    pairs = 100;
    do {
        count = 80;
        do {
            *even = *src;
            even++;
            src++;
            count--;
        } while (count != 0);
        src += 4;
        count = 80;
        do {
            *odd = *src;
            odd++;
            src++;
            count--;
        } while (count != 0);
        src += 4;
        pairs--;
    } while (pairs != 0);
}

void cdecl paint_bitmap(unsigned char *sprite, unsigned short bx,
                        unsigned short cx, unsigned short dx)
{
    unsigned char *origin;
    unsigned char *pair;
    unsigned short clip;
    unsigned short col;
    unsigned char shift;
    unsigned char width;
    unsigned char height;
    unsigned char rows;
    unsigned char wide;

    clip = (unsigned short)game.pad_0004[1]
         | ((unsigned short)game.pad_0004[2] << 8);
    shift = (unsigned char)((cx & 3) << 1);
    col = (unsigned short)(cx >> 2);
    origin = (unsigned char *)&game + bx;
    rows = (unsigned char)dx;
    while (rows != 0) {
        origin += 0x54;
        rows--;
    }
    width = sprite[0];
    height = sprite[1];
    pair = sprite + 2;
    do {
        unsigned short di;

        wide = width;
        di = col;
        do {
            unsigned char mask;
            unsigned char pix;
            unsigned short rotated;
            unsigned char n;
            unsigned char ah;
            unsigned char al;

            mask = pair[0];
            pix = pair[1];
            rotated = ((unsigned short)mask << 8) | 0x00FF;
            n = shift;
            while (n != 0) {
                if ((rotated & 1) != 0)
                    rotated = (unsigned short)((rotated >> 1) | 0x8000);
                else
                    rotated = (unsigned short)(rotated >> 1);
                n--;
            }
            ah = (unsigned char)(rotated >> 8);
            al = (unsigned char)rotated;
            if (di < clip) {
                origin[di + 1] &= al;
                origin[di + 1] |= (unsigned char)(pix << (8 - shift));
            }
            if (di <= clip) {
                origin[di] &= ah;
                origin[di] |= (unsigned char)(pix >> shift);
            }
            pair += 2;
            di++;
            if (wide <= 4)
                break;
            wide = (unsigned char)(wide - 4);
        } while (1);
        origin += 0x54;
        height--;
    } while (height != 0);
}

void cdecl move_cursor(unsigned short cx, unsigned short dx)
{
    unsigned short cursor;
    unsigned char rows;

    cursor = (unsigned short)(0x3F01 + cx);
    rows = (unsigned char)dx;
    while (rows != 0) {
        cursor = (unsigned short)(cursor + 0x54);
        rows--;
    }
    game.text_cursor = cursor;
}

void cdecl draw_speaker_mark(void)
{
    if ((game.speaker & 3) == 0)
        return;
    paint_bitmap((unsigned char *)&game + 0x133, 0x3F37, 0x21, 0);
}

void cdecl draw_flag_mark(void)
{
    unsigned short off;
    SHIP *ship;
    unsigned char flag;

    off = (unsigned short)game.pad_a296[1]
        | ((unsigned short)game.pad_a296[2] << 8);
    ship = (SHIP *)((unsigned char *)&game + off);
    flag = ship->ship_byte_29;
    if ((flag & 1) == 0)
        return;
    if ((flag & 2) != 0 && (game.frame_count & 1) == 0)
        return;
    paint_bitmap((unsigned char *)&game + 0x13F, 0x3F37, 0x1F, 0x1A);
}

static void paint_impulse_pip(unsigned char n, unsigned short table)
{
    unsigned short index;
    unsigned char *entry;

    if (n >= 0x0B)
        n = 0x0B;
    index = (unsigned short)((unsigned short)n << 4);
    index = (unsigned short)(index + ((unsigned short)n << 2));
    entry = (unsigned char *)&game + table + index;
    paint_bitmap(entry + 2, 0x3F37,
                 (unsigned short)(0x24 + entry[0]),
                 entry[1]);
}

void cdecl draw_impulse_gauge(unsigned short ax)
{
    unsigned char impulse;

    paint_bitmap((unsigned char *)&game + 0x4D3, 0x3F37, 0x24, 0);
    impulse = (unsigned char)ax;
    paint_impulse_pip((unsigned char)(impulse >> 4), 0x0D3B);
    paint_impulse_pip((unsigned char)(impulse & 0x0F), 0x0E2B);
}

static void paint_heading_pip(unsigned char n, unsigned short table)
{
    unsigned short index;
    unsigned char *entry;

    index = (unsigned short)((unsigned short)n << 4);
    index = (unsigned short)(index + ((unsigned short)n << 3));
    index = (unsigned short)(index + ((unsigned short)n << 2));
    entry = (unsigned char *)&game + table + index;
    paint_bitmap(entry + 2, 0x3F37, entry[0], entry[1]);
}

void cdecl draw_heading_gauge(unsigned short ax)
{
    unsigned char heading;

    paint_bitmap((unsigned char *)&game + 0x727, 0x3F37, 0, 0);
    heading = (unsigned char)ax;
    paint_heading_pip((unsigned char)(heading >> 4), 0x0F1B);
    paint_heading_pip((unsigned char)(heading & 0x0F), 0x10D3);
}

void cdecl draw_mine_icons(unsigned short ax)
{
    unsigned char count;
    unsigned short x;

    count = (unsigned char)ax;
    x = 0x4A;
    while (count != 0) {
        paint_bitmap((unsigned char *)&game + 0x18A3, 0x3F37, x, 0);
        x = (unsigned short)(x + 8);
        count--;
    }
}

void cdecl draw_torpedo_icons(unsigned short ax)
{
    unsigned char count;
    unsigned char original;
    unsigned short x;
    unsigned short y;

    original = (unsigned char)ax;
    count = original;
    if (count >= 0x0B)
        count = 9;
    x = 0x4B;
    y = 0x0C;
    while (count != 0) {
        paint_bitmap((unsigned char *)&game + 0x128B, 0x3F37, x, y);
        x = (unsigned short)(x + 8);
        if (x == 0x73) {
            y = (unsigned short)(y + 0x0B);
            x = 0x4B;
        }
        count--;
    }
    if (original >= 0x0B)
        paint_bitmap((unsigned char *)&game + 0x129D, 0x3F37, x, y);
}
