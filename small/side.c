/* side.c
 * Side helpers.
 *
 * side_flag_ptr is FUN_1000_1ec1. The four bytes at side_flags
 * are one per side. Callers read and write that byte through BX.
 * The asm wrapper copies AX to BX.
 *
 * store_if_local is FUN_1000_1a97. BX points at a word and AX is
 * the value stored there when the low two bits of current_side
 * and local_side match. Callers use it to start a beep on the
 * local side.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- side.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 */

#include "game.h"

unsigned char * cdecl side_flag_ptr(void)
{
    return (unsigned char *)(unsigned)(side_flags + (DS_BYTE(current_side) & 3));
}

void cdecl store_if_local(unsigned short *cell, unsigned short value)
{
    if (((DS_BYTE(current_side) ^ DS_BYTE(local_side)) & 3) == 0)
        *cell = value;
}
