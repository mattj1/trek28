/* side.c
 * Body of FUN_1000_1ec1. Returns the current side's flag byte.
 *
 * The four bytes at side_flags are one per side. Callers read
 * and write the byte through BX. The asm wrapper copies AX to BX.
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
