# n8-open

Open firmware for the EverDrive N8 clone cartridge (NES, 72-pin): menu,
loader and FPGA mapper cores, written from scratch.

**n8-open is not affiliated with Krikzz.** It is independent firmware for
clones of the EverDrive N8, written from public documentation (NESdev wiki)
and our own hardware measurements; no Krikzz code is included or used. Some
menu conventions (file menu, last game) follow the original's behaviour so
that users find their way around.

The cartridge: Altera Cyclone II EP2C5 (mapper cores), MAX II CPLD (bus
glue, SD card, FPGA configuration), 512 KB PRG and CHR SRAM, battery-backed
save SRAM (a 256 KB chip of which 128 KB are reachable), the BIOS in flash. n8-open replaces what lives on
the SD card - `/EDFC/OS.BIN`, `/EDFC/MAPROUT.BIN` and `/EDFC/MAPS/*.RBF`;
the cartridge's own BIOS stays as it is and starts it.

## Caveat: the BIOS

The BIOS in the clone's flash is most likely an older version of Krikzz's
original firmware: on the cartridge n8-open was developed on, its error
screen (missing files) points to Krikzz's website. n8-open deliberately
leaves it untouched - reflashing it risks bricking the cartridge, and
recovery would need a programmer or JTAG. So n8-open depends on that BIOS
to load `OS.BIN` and the cores from the SD card; what is known about it is
in `docs/hw-interface.md`.

## Status

![Mapper chart: n8-open cores (green), original firmware only (yellow), neither (white)](assets/mappers.svg)

Generated from `cores/cores.txt` and `docs/mappers.md` by
`python tools/mk_assets.py`; details per mapper: `docs/mappers.md`.

| | |
|---|---|
| Menu | browse (FAT32, long names, sorted), ROM info, game start, battery saves to SD |
| Menu core | `255.RBF` |
| NROM (0) | `100.RBF` |
| MMC1 (1) | `101.RBF` |
| UxROM (2) | `102.RBF` |
| CNROM (3) | `103.RBF` |
| MMC3 (4) | `104.RBF` |
| MMC5 (5) | `105.RBF` - banking, ExRAM, fill mode, scanline IRQ, extended attributes, split screen, audio (2 pulses + PCM on `cpu_exp`); saves 8 KB only |
| AxROM (7) | `107.RBF` |
| MMC2 (9), MMC4 (10) | `109.RBF`, `110.RBF` - CHR latches ($FD/$FE tiles); MMC4 with PRG RAM |
| VRC2 / VRC4 (21, 22, 23, 25) | `121.RBF`, `122.RBF`, `123.RBF`, `125.RBF` - banking, IRQ, both address wirings per mapper |
| VRC6 (24, 26) | `124.RBF`, `126.RBF` - banking, IRQ, audio (2 pulses + saw on `cpu_exp`) |
| GxROM (66) | `166.RBF` |
| Action 53 (28), UNROM 512 (30), NSF (31) | `128.RBF`, `130.RBF`, `131.RBF` - homebrew; UNROM 512 incl. four-screen, no flash save |
| Jaleco SS88006 (18) | `118.RBF` - banking, CPU-cycle IRQ in 4/8/12/16-bit modes (with the NTSC-on-PAL correction); no speech chip (voice samples missing) |
| Sunsoft FME-7 (69) | `169.RBF` - banking, CPU-cycle IRQ (with the NTSC-on-PAL correction); no 5B audio yet |
| Camerica / Codemasters (71) | `171.RBF` - incl. Fire Hawk's one-screen mirroring |
| Color Dreams (11) | `111.RBF` |
| CPROM (13) | `113.RBF` - 16 KB CHR RAM in 4 KB pages |
| BNROM / NINA-001 (34) | `134.RBF` - both boards in one core |

Expansion audio was tested on an original N8 (all of it plays) and one
clone, whose board only passes part of it (low tones yes, higher tones no).
Other clones may differ.

Full list (the 151 mappers the original firmware supports, with our
status per mapper): `docs/mappers.md`.

Planned: MMC5 saves > 8 KB. Open items
and test results: `BACKLOG.md`.

## NTSC games on PAL consoles

Many NTSC games (USA, Japan) lose their status bar on a PAL console: the
PAL vblank is about 50 lines longer and a line has fewer CPU cycles, so
splits timed for NTSC fire too early. n8-open corrects this where it can:

- The menu measures the console's region at power-on (NTSC, PAL or Dendy)
  and reads the game's region from the NES 2.0 header, the iNES PAL flag or
  the file name ("(Europe)", "(E)", "(PAL)"; otherwise NTSC).
- For an NTSC game on a PAL console, cores with CPU-cycle IRQs (VRC6 so
  far) count PAL lines and skip the extra vblank time. Example: Akumajou
  Densetsu's status bar.
- Games whose own code times out get a small patch while loading, from a
  verified list (`menu/src/region.s`); the ROM file is not changed, and the
  patch is only applied if every original byte at the spot matches.
  Examples: Castlevania (USA), Videomation (USA) (its canvas changes CHR
  pages at lines timed by delay loops).
- The info screen (Select) shows `REGION   NTSC ON PAL NES: FIX` when this
  applies. The file menu's `LOAD NO PAL FIX` (only shown on a PAL
  console) starts the game without it.

What it cannot change: the game runs at 50 instead of 60 frames per second
(slower game and music), and timing problems in games not covered by the
list. MMC3 games count real PPU lines and need no correction.

## Layout

| Path | |
|---|---|
| `menu/` | the menu, 6502 assembly (cc65) - see `menu/README.md` |
| `cores/nrom/` | all game cores (one Quartus revision per mapper) - see `cores/nrom/README.md` |
| `cores/nrom_noret/` | the menu core `255.RBF` |
| `cores/tb/` | Icarus Verilog testbenches |
| `cores/cores.txt` | mapper -> core table, turned into `MAPROUT.BIN` |
| `tools/` | simulator, SD image and FAT tools, `MAPROUT.BIN` and RBF helpers |
| `docs/` | hardware interface and pinout as found, testing |

## Building

- Cores: Quartus II 13.0 SP1 Web Edition (the last version with Cyclone II).
  Open `cores/nrom/n8_nrom.qpf`, pick the revision, compile, then
  `python tools/pad_rbf.py cores/nrom/output_files/<revision>.rbf <NNN> <card>/EDFC/MAPS`.
- Menu: cc65, `menu/build.bat` -> `menu/build/OS.BIN`.
- `MAPROUT.BIN`: `python tools/mk_maprout.py cores/cores.txt <card>/EDFC/MAPROUT.BIN`.
- Tests: Icarus Verilog 12 and Python 3, see `docs/testing.md`.

## How it is written

The cores and the menu are written from public documentation (NESdev wiki)
and from measurements and analysis of the hardware; no code from the
original firmware or from other cores is used. Where the documentation
leaves a detail open, the source says what was inferred and how it was
confirmed.

No game ROMs, BIOS images or firmware dumps are part of this repository.

## A note about mappers

n8-open implements the mappers of commercially released games (Nintendo and
licensed publishers, plus a few unlicensed publishers such as Color Dreams,
Camerica and AVE) and homebrew mappers. Pirate and multicart boards - there
are hundreds of them - are not supported by default.

If you need one, open an issue with:
- the ROM INFO screen of the file (A on the file, then `ROM INFO`), as a
  photo or the values,
- the file name and its CRC32 or SHA-1 checksum.

Do not upload or link ROM files. Issues containing ROMs are closed without
a response.

Mapper support is tested with my own cartridges. I don't have access to an
entire game library - a generous neighbour lends me parts of his collection -
so for some mappers the answer may be "I don't have the hardware to test
this yet". Please be patient; I'll try to get access to the games. In the
meantime, pull requests with a mapper implementation are welcome,
screenshots of the game running on your clone would be appreciated and make
it more likely to be merged.

### Attention
Mappers 28, 30 and 31, the homebrew mappers, are implemented but not tested.
Feedback welcome, including pictures or videos of your clone running the
game if you encounter bugs.

The board holds at most 512 KB of PRG; larger ROMs (such as the 1 MB
2A03 Puritans) show error 41.

## License

n8-open is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License as published by the Free
Software Foundation, either version 3 of the License, or (at your option)
any later version. See `LICENSE`.

Whoever distributes built cores (`.RBF`) or menus (`OS.BIN`) must offer the
corresponding sources under the same terms.
