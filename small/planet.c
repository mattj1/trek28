/* planet.c
 * Planet-record functions.
 *
 * planet_array_for_level is FUN_1000_3228. AL is the level.
 * Levels 0, 1, and 2 select that array. Any other value selects
 * the fourth array. The gate copies the pointer to DI and loads
 * objects_per_level into CX. AH comes back unchanged.
 *
 * walk_planets is FUN_1000_22a2. The level starts at 0 and the
 * body always runs once, then continues while the next level is
 * still below galaxy_levels. A low nibble of 0 ages on a frame
 * whose low 7 bits are clear. Hitting 0 sets byte_a280 and
 * scatters. Nibbles 1 through 0x0A scatter while that byte is 1.
 * Any other nibble steps its orbit when (frame + remaining) & 7
 * is 0. step_orbit and relocate_planet stay in assembly.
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

extern unsigned short cdecl next_random(void);
extern void cdecl step_orbit(PLANET *planet);
extern void cdecl relocate_planet(PLANET *planet);

PLANET * cdecl planet_array_for_level(unsigned char level)
{
    if (level > 2)
        level = 3;
    return game.planets[level];
}

static void scatter_planet(PLANET *planet)
{
    if ((next_random() & 0x0f) == 0)
        relocate_planet(planet);
    else
        planet->planet_type |= 0x0f;
}

void cdecl walk_planets(void)
{
    unsigned char level;
    unsigned char count;
    unsigned char index;
    unsigned char remaining;
    unsigned char nibble;
    PLANET *planet;

    level = 0;
    for (;;) {
        planet = planet_array_for_level(level);
        game.byte_a280 = 0;
        count = game.objects_per_level;
        for (index = 0; index < count; index++) {
            remaining = (unsigned char)(count - index);
            nibble = planet->planet_type & 0x0f;
            if (nibble == 0) {
                game.byte_a280 = 0;
                if (((unsigned char)game.frame_count & 0x7f) == 0 &&
                    planet->planet_lifetime != 0) {
                    planet->planet_lifetime--;
                    if (planet->planet_lifetime == 0) {
                        game.byte_a280 = 1;
                        scatter_planet(planet);
                    }
                }
            } else if (nibble <= 0x0a && game.byte_a280 == 1) {
                scatter_planet(planet);
            } else if ((((unsigned char)game.frame_count + remaining) & 7) == 0) {
                step_orbit(planet);
                if (planet->planet_lifetime != 0)
                    planet->planet_lifetime--;
            }
            planet++;
        }
        level++;
        if (level >= game.galaxy_levels)
            break;
    }
}
