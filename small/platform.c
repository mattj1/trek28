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
