/* rng.c
 * Random mix for FUN_1000_437a.
 *
 * next_random folds the low byte of frame_count into rng_seed
 * and returns the new seed. The gate leaves that value in AX
 * and restores BX, CX, DX, and ES.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- rng.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 */

#include "game.h"

static unsigned char odd_parity(unsigned char value)
{
    value = (unsigned char)(value ^ (value >> 4));
    value = (unsigned char)(value ^ (value >> 2));
    value = (unsigned char)(value ^ (value >> 1));
    return (unsigned char)(value & 1);
}

static unsigned char rcr_byte(unsigned char value, unsigned char *carry)
{
    unsigned char low;

    low = (unsigned char)(value & 1);
    value = (unsigned char)((value >> 1) | (*carry << 7));
    *carry = low;
    return value;
}

unsigned short cdecl next_random(void)
{
    unsigned char al;
    unsigned char ah;
    unsigned char bl;
    unsigned char bh;
    unsigned char dl;
    unsigned char dh;
    unsigned char carry;

    al = (unsigned char)(game.frame_count ^ 0xa5);
    bl = (unsigned char)game.rng_seed;
    bh = (unsigned char)(game.rng_seed >> 8);
    al = (unsigned char)(al ^ bh);
    dl = 0;
    carry = 0;
    if (odd_parity(al)) {
        dl = 2;
        carry = 1;
    }
    al = rcr_byte(al, &carry);
    dh = al;
    dl = rcr_byte(dl, &carry);
    ah = dl;
    al = rcr_byte(al, &carry);
    dl = rcr_byte(dl, &carry);
    al = (unsigned char)(al ^ dh);
    dh = al;
    al = (unsigned char)(dl ^ ah);
    al = (unsigned char)(al ^ bl);
    bh = al;
    bl = dh;
    game.rng_seed = (unsigned short)((bh << 8) | bl);
    return game.rng_seed;
}
