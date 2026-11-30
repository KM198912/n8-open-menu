# Mapper list

Mappers the original N8 firmware lists on its "Supported Mappers"
screen (151 mappers), and where n8-open stands on each. Our RBF number
is 100 + mapper, in `/EDFC/MAPS/`. Names are filled in where they are
well known; `-` = still to look up (NESdev wiki).

n8-open: 25 of 151 have a core (see the status column).

Group (the order of work, see "A note about mappers" in README.md):
1 = commercially released games (Nintendo and licensed publishers, plus
unlicensed publishers such as Tengen, AVE, Camerica, Color Dreams; also
the two Vs. System arcade boards), 2 = homebrew, 3 = pirate / multicart
(only on request, with the game as the test). Groups were assigned from
the mapper list as known; each is checked on the NESdev wiki before a
mapper is implemented.
`tools/mk_mapper_xlsx.py` makes a colour-coded list of groups 1 and 2.

| Mapper | Name | Group | Status | RBF | Tested with |
|---:|---|:---:|---|---|---|
| 0 | NROM | 1 | done | `100.RBF` | Super Mario Bros., hello.nes |
| 1 | MMC1 (SxROM) | 1 | done | `101.RBF` | Zelda (Europe), Zelda II |
| 2 | UxROM | 1 | done | `102.RBF` | Castlevania (USA, Europe) |
| 3 | CNROM | 1 | done | `103.RBF` | Solomon's Key |
| 4 | MMC3 (TxROM) | 1 | done | `104.RBF` | Super Mario Bros. 3, Darkwing Duck |
| 5 | MMC5 (ExROM) | 1 | partial: saves 8 KB only | `105.RBF` | Castlevania III, Just Breed, Nobunaga's Ambition II, Uchuu Keibitai SDF, Hero of Aethel |
| 7 | AxROM | 1 | done | `107.RBF` | Battletoads |
| 9 | MMC2 (PxROM) | 1 | done | `109.RBF` | Mike Tyson's Punch-Out!! |
| 10 | MMC4 (FxROM) | 1 | done | `110.RBF` | Fire Emblem Gaiden (incl. battery save) |
| 11 | Color Dreams | 1 | done | `111.RBF` | Crystal Mines |
| 12 | - | 3 | open | - | - |
| 13 | CPROM | 1 | done | `113.RBF` | Videomation (USA) (PAL patch) |
| 15 | - | 3 | open | - | - |
| 16 | Bandai FCG | 1 | open | - | - |
| 18 | Jaleco SS88006 | 1 | done (no ADPCM speech chip) | `118.RBF` | The Lord of King |
| 19 | Namco 163 | 1 | open | - | - |
| 21 | VRC4a / VRC4c | 1 | done | `121.RBF` | Wai Wai World 2 |
| 22 | VRC2a | 1 | done | `122.RBF` | TwinBee 3 |
| 23 | VRC2b / VRC4e/f | 1 | done | `123.RBF` | Tiny Toon Adventures (J) (iNES 1.0 header: the second address pair) |
| 24 | VRC6a | 1 | done (incl. audio) | `124.RBF` | Akumajou Densetsu |
| 25 | VRC4b/d / VRC2c | 1 | done | `125.RBF` | Gradius II (IRQ, PAL correction) |
| 26 | VRC6b | 1 | done | `126.RBF` | Mouryou Senki Madara |
| 28 | Action 53 | 2 | done (hardware test open; PRG up to 512 KB) | `128.RBF` | - |
| 30 | UNROM 512 | 2 | done (hardware test open; no flash save, no submapper 3) | `130.RBF` | - |
| 31 | NSF compilations | 2 | done (hardware test open; PRG up to 512 KB) | `131.RBF` | - |
| 32 | Irem G-101 | 1 | open | - | - |
| 33 | Taito TC0190 | 1 | open | - | - |
| 34 | BNROM / NINA-001 | 1 | done | `134.RBF` | Deadly Towers (BNROM), Impossible Mission II (NINA-001) |
| 36 | - | 3 | open | - | - |
| 37 | - | 1 | open | - | - |
| 38 | - | 3 | open | - | - |
| 40 | - | 3 | open | - | - |
| 41 | - | 3 | open | - | - |
| 42 | - | 3 | open | - | - |
| 45 | - | 3 | open | - | - |
| 47 | - | 1 | open | - | - |
| 48 | Taito TC0690 | 1 | open | - | - |
| 49 | - | 3 | open | - | - |
| 51 | - | 3 | open | - | - |
| 52 | - | 3 | open | - | - |
| 57 | - | 3 | open | - | - |
| 58 | - | 3 | open | - | - |
| 61 | - | 3 | open | - | - |
| 64 | Tengen RAMBO-1 | 1 | open | - | - |
| 65 | Irem H3001 | 1 | open | - | - |
| 66 | GxROM | 1 | done | `166.RBF` | Super Mario Bros. / Duck Hunt |
| 67 | Sunsoft-3 | 1 | open | - | - |
| 68 | Sunsoft-4 | 1 | open | - | - |
| 69 | Sunsoft FME-7 | 1 | done (no 5B audio) | `169.RBF` | Batman: Return of the Joker |
| 70 | - | 1 | open | - | - |
| 71 | Camerica / Codemasters | 1 | done | `171.RBF` | Micro Machines, Fire Hawk |
| 72 | - | 1 | open | - | - |
| 73 | VRC3 | 1 | open | - | - |
| 74 | - | 3 | open | - | - |
| 75 | VRC1 | 1 | open | - | - |
| 76 | - | 1 | open | - | - |
| 77 | - | 1 | open | - | - |
| 78 | - | 1 | open | - | - |
| 79 | AVE NINA-03/06 | 1 | open | - | - |
| 80 | Taito X1-005 | 1 | open | - | - |
| 82 | Taito X1-017 | 1 | open | - | - |
| 85 | VRC7 | 1 | open | - | - |
| 86 | Jaleco JF-13 | 1 | open | - | - |
| 87 | - | 1 | open | - | - |
| 88 | - | 1 | open | - | - |
| 89 | - | 1 | open | - | - |
| 90 | - | 3 | open | - | - |
| 91 | - | 3 | open | - | - |
| 92 | - | 1 | open | - | - |
| 93 | - | 1 | open | - | - |
| 94 | - | 1 | open | - | - |
| 95 | - | 1 | open | - | - |
| 96 | - | 1 | open | - | - |
| 97 | - | 1 | open | - | - |
| 99 | Vs. System | 1 | open | - | - |
| 101 | - | 1 | open | - | - |
| 105 | NES-EVENT (NWC 1990) | 1 | open | - | - |
| 107 | - | 3 | open | - | - |
| 108 | - | 3 | open | - | - |
| 112 | - | 3 | open | - | - |
| 113 | - | 3 | open | - | - |
| 115 | - | 3 | open | - | - |
| 118 | TxSROM (MMC3) | 1 | open | - | - |
| 119 | TQROM (MMC3) | 1 | open | - | - |
| 133 | - | 3 | open | - | - |
| 137 | - | 3 | open | - | - |
| 138 | - | 3 | open | - | - |
| 139 | - | 3 | open | - | - |
| 140 | - | 1 | open | - | - |
| 141 | - | 3 | open | - | - |
| 142 | - | 3 | open | - | - |
| 143 | - | 3 | open | - | - |
| 145 | - | 3 | open | - | - |
| 146 | - | 3 | open | - | - |
| 147 | - | 3 | open | - | - |
| 148 | - | 3 | open | - | - |
| 149 | - | 3 | open | - | - |
| 150 | - | 3 | open | - | - |
| 151 | - | 1 | open | - | - |
| 152 | - | 1 | open | - | - |
| 154 | - | 1 | open | - | - |
| 156 | - | 3 | open | - | - |
| 158 | - | 1 | open | - | - |
| 164 | - | 3 | open | - | - |
| 165 | - | 3 | open | - | - |
| 171 | - | 3 | open | - | - |
| 175 | - | 3 | open | - | - |
| 176 | - | 3 | open | - | - |
| 177 | - | 3 | open | - | - |
| 178 | - | 3 | open | - | - |
| 180 | - | 1 | open | - | - |
| 182 | - | 3 | open | - | - |
| 184 | Sunsoft-1 | 1 | open | - | - |
| 185 | - | 1 | open | - | - |
| 188 | - | 1 | open | - | - |
| 189 | - | 3 | open | - | - |
| 191 | - | 3 | open | - | - |
| 193 | - | 3 | open | - | - |
| 196 | - | 3 | open | - | - |
| 197 | - | 3 | open | - | - |
| 200 | - | 3 | open | - | - |
| 201 | - | 3 | open | - | - |
| 202 | - | 3 | open | - | - |
| 203 | - | 3 | open | - | - |
| 205 | - | 3 | open | - | - |
| 206 | Namco 108 (DxROM) | 1 | open | - | - |
| 207 | - | 1 | open | - | - |
| 211 | - | 3 | open | - | - |
| 212 | - | 3 | open | - | - |
| 213 | - | 3 | open | - | - |
| 214 | - | 3 | open | - | - |
| 216 | - | 3 | open | - | - |
| 219 | - | 3 | open | - | - |
| 220 | - | 3 | open | - | - |
| 222 | - | 3 | open | - | - |
| 227 | - | 3 | open | - | - |
| 228 | Action 52 | 1 | open | - | - |
| 229 | - | 3 | open | - | - |
| 231 | - | 3 | open | - | - |
| 232 | Camerica Quattro | 1 | open | - | - |
| 234 | - | 1 | open | - | - |
| 240 | - | 3 | open | - | - |
| 241 | - | 3 | open | - | - |
| 242 | - | 3 | open | - | - |
| 243 | - | 3 | open | - | - |
| 244 | - | 3 | open | - | - |
| 245 | - | 3 | open | - | - |
| 246 | - | 3 | open | - | - |
| 249 | - | 3 | open | - | - |
| 250 | - | 3 | open | - | - |
| 252 | - | 3 | open | - | - |
