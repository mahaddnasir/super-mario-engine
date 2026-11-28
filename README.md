# Super Mario 8086

Super Mario 8086 is a 16-bit DOS platformer written in NASM assembly for the 8086 instruction set. It runs in VGA Mode 13h.

## Run in DOSBox

From DOSBox, mount the repository and run the bundled `MARIO.COM`. Substitute the path to your checkout.

```dos
mount c "C:\path\to\supermario69"
c:
MARIO.COM
```

## Build from source

Use NASM from a host terminal in the repository root.

```sh
cd src
nasm -f bin main.asm -o ../MARIO.COM
```

## Controls

| Key | Action |
| --- | --- |
| Left and Right arrows | Move |
| Left Shift | Run |
| Space | Jump. Hold for a higher jump. |
| P | Pause or resume |
| Up and Down arrows | Move through menu options |
| Enter | Confirm a menu option or retry after game over |
| Esc | Return to the title from gameplay or exit from the title menu |

## Implementation

- A 60×12 tile map, forward-only camera, and clipped, horizontally mirrored sprites.
- 8.8 fixed-point movement, variable-height jumping, and separate horizontal and vertical tile collision.
- Goombas and Koopas, stomp combos, sliding shells, question blocks, coin collection, and mushrooms.
- A 32-bit score, six-digit score display, health hearts, life counter, and blinking low-time display.
- Flagpole scoring zones, a time bonus at the castle, life resets, and interrupt restoration on exit.

VGA Mode 13h displays 320×200 pixels at one byte per pixel. The program keeps its code and game data in one `.COM` segment and allocates a separate 64 KiB DOS block for the 64,000-byte off-screen frame. Each frame is copied to VGA memory at `A000:0000` using `REP MOVSW`. Custom INT 08h and INT 09h handlers provide 24 Hz frame timing and keyboard state.

## Module assignments

| Member | Modules |
| --- | --- |
| Mahad | Level map and tiles (3), sprites (4), camera (6), player movement (9), collision (10), enemies (11), game states and menus (14), and completion and reset (15) |
| Hassan | DOS skeleton and VGA setup (1–2), framebuffer and text (5), keyboard (7), timer (8), blocks and power-ups (12), HUD and scoring (13), and final build and documentation |
