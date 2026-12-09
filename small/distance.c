/* distance.c
 * Index for FUN_1000_2470, and the body of FUN_1000_23cc.
 *
 * distance_sqrt_index chooses one of the nine CS XLAT tables.
 * AH is the table number and AL is the index. The gate loads
 * that table, XLATS, and leaves the root in AX with AH clear.
 * BX comes back as the table base. CX, DX, and ES stay.
 *
 * toroidal_distance is the scaled distance between two position
 * records. The square is a shift-add loop, so this file does not
 * call a Borland multiply helper. The root comes from
 * distance_sqrt, the cdecl wrapper around FUN_1000_2470.
 * distance_or_far returns 0xFFFE when the level bytes differ
 * and otherwise calls toroidal_distance.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- distance.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 *
 * Table 0 is xlat_250d, then 260d, 268d, 270d, 278d, 280d,
 * 288d, 290d, and 298c.
 */

#include "game.h"

extern unsigned short cdecl distance_sqrt(unsigned short sum);

unsigned short cdecl distance_sqrt_index(unsigned short sum)
{
    unsigned char index;
    unsigned char table;

    if (sum >= 0x8000) {
        index = (unsigned char)((sum & 0x7f00) >> 8);
        table = 8;
    } else if (sum >= 0x4000) {
        index = (unsigned char)(((sum & 0x3f80) << 1) >> 8);
        table = 7;
    } else if (sum >= 0x2000) {
        index = (unsigned char)(((sum & 0x1fc0) << 2) >> 8);
        table = 6;
    } else if (sum >= 0x1000) {
        index = (unsigned char)(((sum & 0x0fe0) << 3) >> 8);
        table = 5;
    } else if (sum >= 0x800) {
        index = (unsigned char)((sum & 0x07ff) >> 4);
        table = 4;
    } else if (sum >= 0x400) {
        index = (unsigned char)((sum & 0x03ff) >> 3);
        table = 3;
    } else if (sum >= 0x200) {
        index = (unsigned char)((sum & 0x01ff) >> 2);
        table = 2;
    } else if (sum >= 0x100) {
        index = (unsigned char)((sum & 0x00ff) >> 1);
        table = 1;
    } else {
        index = (unsigned char)sum;
        table = 0;
    }
    return (unsigned short)((table << 8) | index);
}

static unsigned short axis_delta(unsigned short a, unsigned short b,
                                 unsigned char shift)
{
    unsigned short delta;

    delta = (unsigned short)(a - b);
    if (delta & 0x8000)
        delta = (unsigned short)(0 - delta);
    if (delta >= 0x2000)
        delta = (unsigned short)(0x4000 - delta);
    return (unsigned short)(delta >> shift);
}

static unsigned short square_byte(unsigned char value)
{
    unsigned short square;
    unsigned short add;
    unsigned char bits;

    square = 0;
    add = value;
    for (bits = value; bits != 0; bits >>= 1) {
        if (bits & 1)
            square = (unsigned short)(square + add);
        add <<= 1;
    }
    return square;
}

unsigned short cdecl toroidal_distance(POS *self, POS *other,
                                       unsigned char shift)
{
    unsigned short dx;
    unsigned short dy;
    unsigned short xsq;
    unsigned short sum;
    unsigned short root;

    dx = axis_delta(self->pos_x, other->pos_x, shift);
    if (dx > 0x00ff)
        return 0xffff;
    xsq = square_byte((unsigned char)dx);

    dy = axis_delta(self->pos_y, other->pos_y, shift);
    if (dy > 0x00ff)
        return 0xffff;
    sum = (unsigned short)(xsq + square_byte((unsigned char)dy));
    if (sum < xsq)
        return 0xffff;

    root = distance_sqrt(sum);
    return (unsigned short)(root << shift);
}

unsigned short cdecl distance_or_far(POS *self, POS *other,
                                     unsigned char shift)
{
    if (self->pos_level != other->pos_level)
        return 0xfffe;
    return toroidal_distance(self, other, shift);
}
