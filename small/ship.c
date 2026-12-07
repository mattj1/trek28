/* ship.c
 * Ship-record functions. The command gates pass SI.
 *
 * arm_invisible: the I command, once per ship in the formation.
 * A charge of at least 1 sets the invisible flag, bit 0x10.
 *
 * warp_ship: the W command, once per ship in the formation.
 * The desired impulse nibble becomes 11. The actual nibble
 * becomes 11 when ship_flags & 0x44 is already set. The warp
 * timer gains 10 while it is 0x5A or below, and becomes 0x64
 * above that.
 */

#include "game.h"

void cdecl arm_invisible(SHIP *ship)
{
    if (ship->ship_invisibility >= 1)
        ship->ship_flags |= 0x10;
}

void cdecl warp_ship(SHIP *ship)
{
    unsigned char actual;

    ship->ship_seek &= 0x7f;
    actual = ship->ship_impulse & 0x0f;
    if (ship->ship_flags & 0x44)
        actual = 0x0b;
    ship->ship_impulse = (unsigned char)(actual | 0xb0);
    if (ship->ship_warp > 0x5a)
        ship->ship_warp = 0x64;
    else
        ship->ship_warp += 0x0a;
}
