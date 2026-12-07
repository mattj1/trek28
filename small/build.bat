@echo off
bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- palette.c ship.c
if errorlevel 1 goto done
tasm /m2 /w2 trek.asm
if errorlevel 1 goto done
tasm /m2 /w2 data.asm
if errorlevel 1 goto done
tlink /x trek data palette ship
:done
