@echo off
config -set cpu cycles 60000
c:\borlandc\bin\bcc -c -ms -1- -N- -r- -p- -u -O- -G- -f- palette.c ship.c side.c planet.c rng.c distance.c platform.c print.c script.c
if errorlevel 1 goto done
c:\tasm\bin\tasm /m2 /w2 trek.asm
if errorlevel 1 goto done
c:\tasm\bin\tasm /m2 /w2 data.asm
if errorlevel 1 goto done
c:\borlandc\bin\tlink /x trek data palette ship side planet rng distance platform print script
:done
