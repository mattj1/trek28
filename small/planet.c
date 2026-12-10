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
 * reject_near_base is FUN_1000_4217. SI is the position.
 * BP is the base radius and DX is the multi-plane limit.
 * Carry set means reject. Mode bit 2 measures the position
 * record at DS:0100 with shift 5 and rejects a distance at
 * or above DX. A radius of 0x157C then becomes 0x1F4 for
 * the base tests. The four bases are measured at shift 4.
 * SI itself and an energy word of 0 are skipped. A distance
 * below the radius rejects. AX is the last measured
 * distance. With bit 2 clear and no live base, AX is 0.
 * The caller's BP stays as it was passed.
 *
 * fill_extra_record is FUN_1000_4312. SI is one extra record.
 * The first random's low 3 bits of 0 store flag 0x82. Any other
 * value draws again and stores 0x80 or 0x81. X and Y are redrawn
 * while reject_near_base carries, with radius 0x32 and limit
 * 0x1388. Heading is the next low byte. Impulse is the next low
 * 3 bits plus 5, and another 5 when the flag is 0x82. Energy is
 * the next low byte plus 0x64. Mode bit 2 stores a plane byte
 * below galaxy_levels. A zero galaxy_levels with that bit set
 * does not return. The caller's CX stays.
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
extern unsigned short cdecl toroidal_distance(POS *self, POS *other,
                                              unsigned char shift);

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

unsigned short cdecl reject_near_base(POS *self, unsigned short radius,
                                      unsigned short limit,
                                      unsigned short *rejected)
{
    unsigned short distance;
    BASE *base;
    unsigned char index;

    distance = 0;
    *rejected = 0;
    if (game.mode_bits & 2) {
        distance = toroidal_distance(self,
            (POS *)((unsigned char *)&game + 0x0100), 5);
        if (distance >= limit) {
            *rejected = 1;
            return distance;
        }
        if (radius == 0x157C)
            radius = 0x1F4;
    }
    base = &game.bases[0];
    for (index = 0; index < 4; index++) {
        if (self != (POS *)base && base->base_energy != 0) {
            distance = toroidal_distance(self, (POS *)base, 4);
            if (distance < radius) {
                *rejected = 1;
                return distance;
            }
        }
        base++;
    }
    return distance;
}

void cdecl fill_extra_record(SHIP *record)
{
    unsigned short rejected;
    unsigned char roll;

    if ((next_random() & 7) == 0)
        record->ship_flags = 0x82;
    else
        record->ship_flags = (unsigned char)(0x80 | (next_random() & 1));
    do {
        record->ship_x = (unsigned short)(next_random() & 0x3FFF);
        record->ship_y = (unsigned short)(next_random() & 0x3FFF);
        reject_near_base((POS *)record, 0x32, 0x1388, &rejected);
    } while (rejected);
    record->ship_heading = (unsigned char)next_random();
    roll = (unsigned char)((next_random() & 7) + 5);
    if (record->ship_flags == 0x82)
        roll = (unsigned char)(roll + 5);
    record->ship_impulse = roll;
    record->ship_energy = (unsigned short)((next_random() & 0x00FF) + 0x64);
    if (game.mode_bits & 2) {
        do {
            roll = (unsigned char)(next_random() & 3);
        } while (roll >= game.galaxy_levels);
        record->ship_plane = roll;
    }
}
