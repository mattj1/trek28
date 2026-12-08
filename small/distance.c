/* distance.c
 * Index for FUN_1000_2470.
 *
 * distance_sqrt_index chooses one of the nine CS XLAT tables.
 * AH is the table number and AL is the index. The gate loads
 * that table, XLATS, and leaves the root in AX with AH clear.
 * BX comes back as the table base. CX, DX, and ES stay.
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
