@echo off
tasm /m2 /w2 trek.asm
if errorlevel 1 goto done
tasm /m2 /w2 data.asm
if errorlevel 1 goto done
tlink /x trek data
:done
