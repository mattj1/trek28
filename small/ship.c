/* ship.c
 * Ship-record functions. gate_1000_1cc3 passes SI to arm_invisible.
 *
 * The I command calls arm_invisible once per ship in the formation.
 * A charge of at least 1 sets the invisible flag, bit 0x10.
 */

#include "game.h"

void cdecl arm_invisible(SHIP *ship)
{
    if (ship->ship_invisibility >= 1)
        ship->ship_flags |= 0x10;
}
