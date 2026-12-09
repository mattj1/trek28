# print_inline

`print_inline` (COM `1000:57fb`, `small/trek.asm`) runs a ciphered drawing script that sits in the code stream immediately after the `CALL`. The bytes are commands and text for the offscreen CGA frame. `exec_script` (`1000:5815`) reads them. `decode_script_byte` (`1000:596c`) turns cipher bytes back into command bytes.

The description below is the Small-model decoder in `small/trek.asm`. The original COM decoder used the same running key, and it also mixed the script's address into that key. That difference is in [The header](#the-header).

## How a call is laid out

```
CALL print_inline
DB   header, cipher bytes, terminator
; execution continues here
```

`print_inline` does this:

1. Store `1` at `DS:A264`. That marks the next decoded byte as the first byte of a ciphered script.
2. Pop the return address into `BX`. `BX` now points at the header.
3. Save `ES`, set `ES` to `CS`, and call `exec_script`.
4. Restore `ES`, push the `BX` that `exec_script` returned, and `RET`.

`exec_script` leaves `BX` on the first byte after the script, so the `RET` resumes at the instruction that follows the script. The script is not executed as machine code.

On return, `AX` is `DS`. `exec_script` loads it from `DS` before its own `RET`, and `print_inline` does not change it. A script that ends in `FF` returns with `ZF` set. A script that ends in `00` calls `blit_screen` first, and that copy leaves `ZF` clear. No instruction after a `print_inline` script in `trek.asm` is a conditional branch.

`print_inline` restores `ES`. It does not save `BX`, `CX`, or `DX`. Carriage return uses `CX` and `DX`. The picture and box commands use `CX` and `DX` as their operands and restore the registers their callees push.

## The cipher

Two bytes in the data image hold the decoder state. Both sit in `pad_a264` in `game.h`.

| DS | Role |
| --- | --- |
| `A264` | Mode. `1` means this is the first byte of a ciphered script. `0` means a later cipher byte. `2` means the byte is already plaintext. |
| `A265` | The running key. |

`print_inline` and `print_encoded` store mode `1`. `FUN_1000_580c` stores mode `2` and falls into `exec_script` with `ES` = `DS`, so a script that lives in the data segment is read as plaintext and the key is left alone.

### The running key

For every cipher byte after the header:

```
plain = (cipher - key) mod 256
key   = (key - plain) mod 256
```

The second subtraction is the whole update. The next key is `(2 * key - cipher) mod 256`. Both operations are byte `SUB`s, so the values wrap at 256.

Mode `2` returns the byte unchanged and does not touch the key.

### The header

The first word of a ciphered script is a header. It is not decoded and it is not a command.

On the first byte, mode is `1`. `decode_script_byte` clears the mode to `0`, adds `2` to `BX` so the header is skipped, stores `A9` at `DS:A265`, and reloads `AL` from `CS:[BX]`. That reload replaces the header byte `exec_script` had fetched. The two subtractions above then decode the first payload byte. Later bytes are fetched from `ES:[BX]`, which `print_inline` has set to `CS`.

The Small decoder always starts from the constant `A9`. Moving a script in the EXE does not change the decoded text.

The header is still the COM placement word. For every one of the 167 `print_inline` scripts in `trek.asm`, and for all 6 `print_encoded` strings:

```
(CS offset of the header + header word) mod 65536 = ECA9
```

`SLOW` is the script at `1000:07f6`. Its first word is `B3 E4`, which is `E4B3`. `07F6 + E4B3 = ECA9`. The same sum holds for the other 166 scripts. The headers stay in the image so the cipher bytes keep the positions they were encoded for.

### What the COM decoder did with that word

The COM `decode_script_byte` used the header instead of the constant:

```
AX = BX + word at CS:[BX]
BX = BX + 2
key = low byte of AX
AX = AX + 1357
OR the word at DS:A201 with AX
AL = byte at CS:[BX]
```

Then it applied the same two subtractions. An intact script has `BX + header = ECA9`, so the key is `A9`. `ECA9 + 1357 = 10000`, and the word added into `DS:A201` is `0`. A script whose bytes or address had been changed produced a different key, and a nonzero word stayed in `DS:A201`.

The Small decoder does not add `1357` and does not write `DS:A201`. `DS:A201` is the first byte of `pad_a201` in `game.h`. The comment on `decode_script_byte` in `trek.asm` records why the constant `A9` matches the COM text.

### Operands that stay raw

Commands `04` and `05` read their operand words straight from `ES:[BX]`. Those bytes are not subtracted from the key, and the key does not change while `BX` steps over them. The next command byte is decoded with the key that was current when the command itself was decoded.

### Example: `<c1>SLOW`

`FUN_1000_07ef` calls `print_inline` at `1000:07f3`. The script is the eight bytes at `1000:07f6`, and the `RET` at `1000:07fe` is the next instruction.

```
B3 E4  AA FB A1 58 11 62
```

`B3 E4` is the header. The key starts at `A9`.

| Cipher | Key before | Plain | Key after | Meaning |
| --- | --- | --- | --- | --- |
| `AA` | `A9` | `01` | `A8` | select color 1 |
| `FB` | `A8` | `53` | `55` | `S` |
| `A1` | `55` | `4C` | `09` | `L` |
| `58` | `09` | `4F` | `BA` | `O` |
| `11` | `BA` | `57` | `63` | `W` |
| `62` | `63` | `FF` | `64` | end, no blit |

The listing comment on that call is `<c1>SLOW`. The script does not home the cursor and does not copy the frame to the screen. The menu draws this word into a cursor position that an earlier command set, and a later command blits.

### Example: a box whose operands stay raw

`GAME OVER` at `1000:5108` begins:

```
A1 9B  AA AD  10 00 7C 00  EA ...
```

`A1 9B` is the header (`5108 + 9BA1 = ECA9`). The key starts at `A9`.

| Cipher | Key before | Plain | Key after | Meaning |
| --- | --- | --- | --- | --- |
| `AA` | `A9` | `01` | `A8` | color 1 |
| `AD` | `A8` | `05` | `A3` | box |

The next four bytes are the raw words `0010` and `007C`: byte column 16, scanline 124. The key stays `A3` across those four bytes. The following cipher byte `EA` is then decoded with key `A3` and is `47`, the letter `G`. The rest of the script is `AME OVER` and command `00`, which blits. The listing comment is `<c1><box>GAME OVER`.

## The frame the commands draw on

The picture is built in DS and copied to CGA memory by `blit_screen` (`1000:54b0`).

`blit_screen` reads 200 scanlines starting at `DS:3F05` and writes them to `B800:0000`. Even scanlines go to offset `0`. Odd scanlines go to offset `2000`. Each source scanline is `54` bytes: 80 bytes are copied, and the next 4 bytes are skipped. Eighty bytes is the full 320-pixel CGA line, four pixels per byte, two bits per pixel.

The text cursor is the word at `DS:A293` (the last two bytes of `pad_a283`). `print_inline` does not reset it. Command `0B`, command `0C`, and command `05` write it. A glyph draws at that address and then adds `2` to it.

The visible origin is `DS:3F05`. A glyph is 8 scanlines tall. A text row is `2F4` bytes, which is 9 scanlines of `54` bytes each, so one blank scanline sits under each row of text. Forty glyphs of 2 bytes fill the 80-byte visible scanline. The scripts write carriage return and line feed themselves. Nothing in `exec_script` wraps at column 40.

The font pointer is the word at `DS:0016` (`font_pointer` in `game.h`). The data image starts it at `28CD`. Each character code owns 16 bytes: 8 rows of one word, four pixels per byte. The index is the character code itself. ASCII glyphs are pixel value `1` on a background of `0`. Bytes `80` through `84` are extra glyphs in that same table. The ship-movement page uses `81` and `82` as keycap shapes, and one record line draws glyph `80`.

The color is the byte at `DS:A29B` (inside `pad_a296`). Commands `01`, `02`, and `03` store that value. A glyph reads it into `AH`:

| Value at `A29B` | What is written for each font row |
| --- | --- |
| `1` | the font word, copied |
| `2` | the font word shifted left one bit |
| `3` | the font word ORed with that shift |
| anything else | the font word, copied |

A font row made of pixel values `0` and `1` stays in the same shape. Color `1` keeps pixel value `1`. The left shift turns those pixels into value `2`. The OR turns them into value `3`. Those are the three foreground pixel values of the current CGA palette. The listing comments name the commands `<c1>`, `<c2>`, and `<c3>`.

## Commands

`exec_script` decodes one byte, advances `BX` past it, and dispatches on the plain value. The 167 ciphered scripts use `00`, `01`, `02`, `03`, `04`, `05`, `0A`, `0B`, `0D`, `FF`, and glyph bytes. The dispatcher also implements the other values in the table. Commands `04` and `05` consume extra raw bytes after the command byte.

| Plain byte | Listing tag | Action |
| --- | --- | --- |
| `00` | | Blit the frame and return. |
| `01` | `<c1>` | Store color `1` at `DS:A29B`. |
| `02` | `<c2>` | Store color `2`. |
| `03` | `<c3>` | Store color `3`. |
| `04` | `<pic>` | Draw a bitmap. Six raw bytes follow. |
| `05` | `<box>` | Move the text cursor. Four raw bytes follow. |
| `06` | | Ignored. |
| `07` | | Start a local beep. |
| `08` | | Ignored. |
| `09` | | Ignored. |
| `0A` | | Line feed, or scroll. |
| `0B` | `<clear>` | Clear the frame and home the cursor. |
| `0C` | | Home the cursor. |
| `0D` | | Carriage return. |
| `0E` | | Ignored. |
| `0F` | | Ignored. |
| `10` | | Ignored. |
| `11`–`8F` | | Draw the glyph for that byte. |
| `90`–`FE` | | Leave the program. |
| `FF` | | Return and leave the frame off screen. |

Listing comments flatten carriage returns and line feeds into spaces. `<c1>SLOW` in a comment is command `01`, the letters, and a terminator. `<c3><clear>      PRIMARY MENU` is command `03`, command `0B`, spaces, and the words.

### `00` — blit and return

Call `blit_screen`, set `ES` to `DS`, and return. `BX` has already moved past this byte. The copy is the 200-scanline transfer described above. `GAME OVER` and `** SAVING DEFAULTS TO DISK **` end with `00`, so the message is on screen when the script returns. Fifty-three of the ciphered scripts end this way.

### `01`, `02`, `03` — color

Store the byte at `DS:A29B` and decode the next command. The glyph drawer and `print_cstr` both read that byte. A script that omits a color command keeps whatever color was stored earlier.

### `04` — picture (`<pic>`)

Read three raw words, then draw a bitmap into the frame:

| Word | Register | Meaning |
| --- | --- | --- |
| first | `SI` | DS offset of the bitmap |
| second | `CX` | pixel X |
| third | `DL` | scanline Y. The high byte is ignored. |

The draw origin for this command is `DS:3F05`. `FUN_1000_54ed` multiplies Y by `54` and adds the byte column of X. The low two bits of X are the two-bit shift inside a CGA byte.

The bitmap's first word is the size: the low byte is the width in pixels, and the high byte is the height in scanlines. The bytes after that are pairs. Each pair is a mask byte and a pixel byte, and each pair covers four pixels. The mask is ANDed into the destination, then the pixel byte is ORed in. A mask of `00` clears those bits before the paint. Width counts down by four for each pair.

The word at `DS:0005` is the blitter's byte-column clip. The data image initializes it to `0035`. This command stores `0050` for the draw, which is the full 80-byte scanline, and stores `0035` again before the next command. `DS:0005` is the middle of `pad_0004` in `game.h`.

The menu marker at `DS:008E` is a plaintext picture command (mode `2`): bitmap `DS:0080`, X `0`, Y `0`, then `FF`. That bitmap is 8 pixels wide and 3 scanlines tall, and every mask byte is `00`. The instruction pages use ciphered `04` commands the same way. The listing tag on those calls is `<pic>`.

### `05` — place the cursor (`<box>`)

Read two raw words. Add `4` to the first word and call `FUN_1000_5669`. The cursor becomes:

```
DS:A293 = 3F05 + column + (scanline * 54)
```

`column` is the first raw word, in bytes. `scanline` is the low byte of the second raw word. `FUN_1000_5669` computes `3F01 + CX + DL * 54`, and the extra `4` that this command adds to `CX` is what makes the origin `3F05`.

`GAME OVER` uses column `0010` and scanline `007C`, so the cursor is 16 bytes across and 124 scanlines down. `** SAVING DEFAULTS TO DISK **` uses column `0000` and scanline `00B4` (180). Nine ciphered scripts use this command. The listing tag is `<box>`.

### `07` — beep

Call `FUN_1000_58ff`, which calls `store_if_local` with `AX` = `4` and `BX` = `A25A`. That word is `sound_beep`. The value `4` is stored there when the low two bits of `current_side` and `local_side` match, which is the local player's beep countdown. No ciphered `print_inline` script contains `07`. `FUN_1000_6d4c` calls `FUN_1000_58ff` directly.

### `0A` — line feed

Add `2F4` to the cursor. If the sum is below `7E05`, store it. That is one text row down.

If the sum is `7E05` or above, the cursor stays where it is and the frame scrolls. From the home cursor `3F05`, the add stays in range 21 times and the cursor reaches `7D09`. The next line feed scrolls.

The scroll copies `1F02` words from `DS:41F5` to `DS:3F01`, then zeros `17A` words there. `41F5` is one text row below `3F05`. `3F01` is four bytes before `3F05`. The copy length is 189 scanlines, and the zero fill is one text row. The cursor word is not written on this path, so the next glyph still draws on the bottom row.

### `0B` — clear (`<clear>`)

`FUN_1000_5450` fills `DS:39C1` with `2370` zero words and stops at `DS:80A1`. That covers the margin above the visible origin and every byte `blit_screen` copies. The command then sets the cursor to `3F05`.

### `0C` — home

Set the cursor to `3F05`. The frame is left as it is. No ciphered `print_inline` script contains `0C`.

### `0D` — carriage return

Replace the cursor with the start of its current text row:

```
DS:A293 = 3F05 + ((DS:A293 - 3F05) / 2F4) * 2F4
```

The division is the unsigned word `DIV` by `2F4`. `DX` is `0` afterward. The row does not change, and the column goes to the left edge of that row.

### `06`, `08`, `09`, `0E`, `0F`, `10`

The byte is consumed and `exec_script` decodes the next one. None of these values appear in the 167 ciphered scripts.

### `11` through `8F` — glyphs

Call `FUN_1000_557b` with the byte in `AL` and the color from `DS:A29B` in `AH`. The routine writes eight font words at the cursor, at offsets `0`, `54`, `A8`, `FC`, `150`, `1A4`, `1F8`, and `24C`, then adds `2` to the cursor. Space is `20`. Letters are their ASCII values.

### `90` through `FE` — leave the program

`FUN_1000_557b` compares `AL` with `90` before it draws. A byte in this range jumps to `FUN_1000_0496`. That routine restores the timer interrupt, sets 80-column text mode with `INT 10h` `AX` = `0003`, and jumps through `exit_vector`. It does not return to the script. No ciphered script contains a byte in this range. `FF` never reaches this test, because `exec_script` handles `FF` before it treats a byte as a glyph.

### `FF` — return without blitting

Set `ES` to `DS` and return. The frame stays off screen until some later `00` or a direct call to `blit_screen`. `SLOW` ends with `FF`. So do 113 other ciphered scripts, including the primary-menu fragments that are drawn one piece at a time.

## The same decoder, outside print_inline

`print_encoded` (`1000:0e70`) stores mode `1`, pops `BX`, and decodes `CS:[BX]` until the plain byte is `0`. A plain byte below `4` is skipped. Any other nonzero plain byte is sent to the serial terminal through `FUN_1000_0e91` with `BX` = `96`. It then jumps to the `BX` left past the terminating `0`. The six strings in `trek.asm` use the same header rule as `print_inline`. They do not run `exec_script`, so picture, box, clear, and blit are not terminal commands.

`FUN_1000_580c` (`1000:580c`) stores mode `2`, points `ES` at `DS`, and falls into `exec_script`. The bytes at `BX` are already plain commands. The baud labels at `DS:00A9` are plaintext strings such as `31 31 30 FF` (`110`, then end). The menu calls this with `BX` = `008E` to draw the plaintext picture described under command `04`.

`FUN_1000_a899` stores mode `1` and decodes a CS string until a plain `0`. Plain bytes below `4` are skipped. Each remaining byte is drawn at `ES:DI` from the font: four even scanlines at `DI`, `DI+50`, `DI+A0`, and `DI+F0`, and the four matching odd scanlines at those addresses plus `2000`. `DI` then advances by `2`. This path writes CGA memory directly. It leaves the offscreen frame alone, and it does not call `exec_script`.

The bytes from `1000:590b` through `1000:596b` sit between `FUN_1000_58ff` and `decode_script_byte`. They are a data image of an older copy of the carriage-return and line-feed tail. `exec_script` does not run them.
