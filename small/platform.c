/* platform.c
 * Platform services: input, sound, and graphics.
 *
 * platform_key is the key source. Another platform replaces
 * this function. The DOS build calls bios_key.
 *
 * clear_offscreen is FUN_1000_5450. It zeros game.offscreen,
 * the 216 scanlines from DS:39C1 through DS:80A0.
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
