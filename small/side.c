/* side.c
 * Side helpers.
 *
 * side_flag_ptr is FUN_1000_1ec1. The four bytes at
 * game.side_flags are one per side. Callers read and write that
 * byte through BX. The asm wrapper copies AX to BX.
 *
 * store_if_local is FUN_1000_1a97. BX points at a word and AX is
 * the value stored there when the low two bits of
 * game.current_side and game.local_side match. Callers use it
 * to start a beep on the local side.
 *
 * read_handicap is FUN_1000_23b3. It returns byte 4 of the
 * current side's id record. The gate leaves that byte in AL
 * and restores BX and CX.
 *
 * update_pause is FUN_1000_16fe. A zero mask clears the
 * delay. While bit 7 is clear, a zero delay ORs 0x8F into
 * the mask and a nonzero delay decrements. While bit 7 is
 * set, a side loses its bit when side_end is nonzero or the
 * first id letter is m. A zero low nibble then clears the
 * whole mask.
 *
 * set_base_view is FUN_1000_1b78. It ORs 0x10 into the current
 * side's flag byte. side_flag_ptr masks current_side with 3.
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
    return &game.side_flags[game.current_side & 3];
}

void cdecl store_if_local(unsigned short *cell, unsigned short value)
{
    if (((game.current_side ^ game.local_side) & 3) == 0)
        *cell = value;
}

unsigned char cdecl read_handicap(void)
{
    return game.side_ids[game.current_side & 3].id_handicap;
}

void cdecl update_pause(void)
{
    unsigned char side;

    if (game.pause_mask == 0) {
        game.pause_delay = 0;
        return;
    }
    if ((game.pause_mask & 0x80) == 0) {
        if (game.pause_delay == 0)
            game.pause_mask |= 0x8F;
        else
            game.pause_delay--;
        return;
    }
    for (side = 0; side < 4; side++) {
        if (game.side_end[side] != 0
            || game.side_ids[side].id_letters[0] == 'm')
            game.pause_mask &= (unsigned char)~(1u << side);
    }
    if ((game.pause_mask & 0x0F) == 0)
        game.pause_mask = 0;
}

void cdecl set_base_view(void)
{
    *side_flag_ptr() |= 0x10;
}
