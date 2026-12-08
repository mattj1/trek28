/* planet.c
 * Planet-record functions.
 *
 * planet_array_for_level is FUN_1000_3228. AL is the level.
 * Levels 0, 1, and 2 select that array. Any other value selects
 * the fourth array. The gate copies the pointer to DI and loads
 * objects_per_level into CX. AH comes back unchanged.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- planet.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 */

#include "game.h"

PLANET * cdecl planet_array_for_level(unsigned char level)
{
    if (level > 2)
        level = 3;
    return game.planets[level];
}
