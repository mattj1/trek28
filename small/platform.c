/* platform.c
 * Platform services: input, sound, and graphics.
 *
 * platform_key is the key source. Another platform replaces
 * this function. The DOS build calls bios_key.
 *
 * Compile from this directory, then link with trek and data:
 *
 *   bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- platform.c
 *
 * Turbo C's tcc takes the same arguments. -c stops before the
 * linker, so c0s.obj is not pulled in. -ms makes the call near.
 * -1- keeps the 8086 instruction set. -N- omits the stack check,
 * which would reference the C runtime. This file has no globals
 * and no string literals, so it adds no initialized bytes.
 */

extern unsigned short cdecl bios_key(void);

unsigned short cdecl platform_key(void)
{
    return bios_key();
}
