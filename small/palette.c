/* palette.c
 * Body of FUN_1000_0baf. Selects the CGA palette.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- palette.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 *
 * DS is already DGROUP. palette in game.h is that byte.
 * INT 10h with AH=0Bh and BH=1 uses BL as the palette.
 */

#include "game.h"

void cdecl set_palette(void)
{
    unsigned char color;

    color = DS_BYTE(palette);
    asm {
        mov bl, byte ptr color
        mov bh, 1
        mov ah, 0Bh
        int 10h
    }
}
