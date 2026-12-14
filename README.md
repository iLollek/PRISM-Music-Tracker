# PRISM Music Tracker

**A FastTracker-style music sequencer for [CC: Tweaked](https://tweaked.cc/) computers in Minecraft.**

[![PRISM playing "Deep In Her Eyes" by Skaven - watch on YouTube](https://img.youtube.com/vi/oNISB7rqetQ/hqdefault.jpg)](https://www.youtube.com/watch?v=oNISB7rqetQ)

▶ **[Watch PRISM play *Deep In Her Eyes* by Skaven on YouTube](https://www.youtube.com/watch?v=oNISB7rqetQ)**

PRISM turns a ComputerCraft computer and a speaker into a pattern-based music
tracker: write notes in a grid, chain patterns into a song, save it and play
it back in game. Version 2.0 goes beyond one-shot note blocks. It can hold
notes, play long vanilla Minecraft sounds such as goat horns, the beacon hum
and the portal riser, cut them with note-offs, and play eight channels at once.

```
 PRISM TRACKER v2.0       BPM:100 SPD:3  PAT:28/40
## CH1 .....|CH2 .....|CH3 .....|CH4 .....| 1-4>
01|D-5 Bit 2|A#4 Fl~ 2|--- --- -|===      |
02|--- --- -|--- --- -|--- --- -|--- --- -|
03|--- --- -|--- --- -|--- --- -|--- --- -|
04|--- --- -|--- --- -|--- --- -|--- --- -|
05|D-5 Bit 2|--- --- -|A-4 IX~ 1|--- --- -|
06|--- --- -|--- --- -|--- --- -|--- --- -|
07|--- --- -|A#4 Fl~ 2|--- --- -|--- --- -|
08|--- --- -|--- --- -|--- --- -|--- --- -|
09|A#4 Bit 2|--- --- -|--- --- -|--- --- -|
10|--- --- -|--- --- -|--- --- -|--- --- -|
11|--- --- -|--- --- -|F-5 IX~ 1|--- --- -|
```
<sub>The demo song *Yuki Satellites*: a chopped vocal on `bit`, held flute
(`Fl~`) and iron xylophone (`IX~`) pads, and a note-off (`===`) that ends the
held bass on CH4. The view scrolls to channels 5–8 with the arrow keys.
On an Advanced Computer everything is in colour, with live level meters next
to each channel name.</sub>

---

## Features

- **Pattern editor** with the classic FastTracker keyboard layout (`Z S X D C …`),
  up to 99 patterns of 1–64 rows and a song order list.
- **8 channels.** The screen shows four at a time and scrolls sideways.
- **38 instruments of three kinds:**
  - **16 note block sounds**, one strike per note, as in any note block song.
  - **10 held note block sounds (`~`)**, which keep sounding until the next note
    or a note-off, re-struck with a fading envelope.
  - **12 long Minecraft sounds** played with `speaker.playSound`: two tuned goat
    horns and ten atmosphere effects (beacon, conduit, portal, amethyst, end
    portal, underwater …).
- **Note-offs (`===`)** end held and long notes exactly where you want.
- **Tick-accurate playback.** Every row starts on the game tick it belongs to,
  so tempos that do not divide evenly into 50 ms ticks still keep their speed.
- **Several speakers** are used automatically: long sounds get a speaker of
  their own, and busy rows spread over all speakers.
- **Live level meters** that follow held and long sounds until they really end.
- **Opens PRISM 1.x songs unchanged.**

## Requirements

| | |
|---|---|
| Mod | CC: Tweaked **1.100 or newer**. `speaker.stop()` is needed to cut long sounds; older versions play them but cannot cut them. |
| Minecraft | **1.19 or newer** for the goat horns. The other instruments also work in older versions. |
| Computer | An **Advanced Computer** for the colour UI. A normal computer works too, in black and white. |
| Speaker | At least one speaker attached to the computer (directly or through a wired modem). More speakers let more long sounds play at once. |

## Installation

Run this on the computer in game (HTTP must be enabled, which is the default):

```
wget https://raw.githubusercontent.com/iLollek/PRISM-Music-Tracker/main/src/prism.lua prism.lua
```

Get the demo songs as well:

```
wget https://raw.githubusercontent.com/iLollek/PRISM-Music-Tracker/main/demos/yuki_satellites.prism yuki_satellites.prism
wget https://raw.githubusercontent.com/iLollek/PRISM-Music-Tracker/main/demos/deep_in_her_eyes.prism deep_in_her_eyes.prism
```

Then start the tracker:

```
prism
```

## Quick start

1. Start `prism`. Press **F9**, type `yuki_satellites.prism` and press **Enter**.
2. Press **F5** to play the song and **F7** to stop. **← →** show the other channels.
3. To write your own song, move to a cell and press **Enter** to open the cell editor:
   - play a note on the keyboard (`Z` = C, `S` = C#, `X` = D …),
   - **Tab** to the instrument field and pick one (`1`–`9`, `0`, `a`–`z`),
   - **Tab** to the volume field and type `0`–`9`,
   - **Enter** stores the cell.
4. Press **O** on a cell to place a note-off (`===`) that ends a held or long note.
5. **Ins** adds a pattern, **F10** opens the song order, **F8** saves.

Press **/** inside the tracker for a two-page key reference. The full manual is
[`src/readme.txt`](src/readme.txt). It is written in 51 columns, so you can also
read it on the computer itself with `edit readme.txt`.

## Instruments

A cell shows `NOTE INST VOL`, e.g. `C-4 Flu 7`. Volume runs from 0 (silent) to
9; the speaker gets `vol / 9 × 3`.

### Note blocks: one strike (1–16)

| # | Key | Inst | Sound | | # | Key | Inst | Sound |
|---|---|---|---|---|---|---|---|---|
| 1 | `1` | `Bas` | bass | | 9 | `9` | `Xyl` | xylophone |
| 2 | `2` | `BDr` | basedrum | | 10 | `0` | `IXy` | iron xylophone |
| 3 | `3` | `Bel` | bell | | 11 | `a` | `CBl` | cow bell |
| 4 | `4` | `Chi` | chime | | 12 | `b` | `Ddg` | didgeridoo |
| 5 | `5` | `Flu` | flute | | 13 | `c` | `Bit` | bit |
| 6 | `6` | `Gtr` | guitar | | 14 | `d` | `Ban` | banjo |
| 7 | `7` | `Hat` | hat | | 15 | `e` | `Pli` | pling |
| 8 | `8` | `Sna` | snare | | 16 | `f` | `Hrp` | harp |

Note names follow the note block convention: every instrument spans **F#3 to
F#5** (pitch 0–24). Several instruments really sound in another octave:

| Sounds | Instruments |
|---|---|
| 2 octaves lower | bass, didgeridoo |
| 1 octave lower | guitar |
| as written | harp, pling, bit, banjo, iron xylophone |
| 1 octave higher | flute, cow bell |
| 2 octaves higher | bell, chime, xylophone |

### Held note blocks (17–26)

Note block sounds that do not stop after one strike. While the note is held,
PRISM strikes it again every few ticks, a little quieter each time, down to a
floor. The note ends at the next note on the channel or at a note-off.

| # | Key | Inst | Sound | Re-strike every | Fades to |
|---|---|---|---|---|---|
| 17 | `g` | `Fl~` | flute | 6 ticks (0.30 s) | 50 % |
| 18 | `h` | `Pl~` | pling | 6 ticks | 40 % |
| 19 | `i` | `Bt~` | bit | 4 ticks | 50 % |
| 20 | `j` | `Bs~` | bass | 5 ticks | 50 % |
| 21 | `k` | `IX~` | iron xylophone | 6 ticks | 40 % |
| 22 | `l` | `Ch~` | chime | 10 ticks | 40 % |
| 23 | `m` | `Be~` | bell | 5 ticks | 40 % |
| 24 | `n` | `Gt~` | guitar | 6 ticks | 50 % |
| 25 | `o` | `Dd~` | didgeridoo | 4 ticks | 60 % |
| 26 | `p` | `Hp~` | harp | 6 ticks | 40 % |

### Long Minecraft sounds (27–38)

Played with `speaker.playSound`; they keep sounding for seconds. A note-off or
the next note on the same channel cuts them.

| # | Key | Inst | Minecraft sound | Length | Pitch |
|---|---|---|---|---|---|
| 27 | `q` | `HnC` | `item.goat_horn.sound.1` | 2.5 s | tuned: C4 at pitch 12 |
| 28 | `r` | `HnG` | `item.goat_horn.sound.0` | 3.5 s | tuned: G3 at pitch 12 |
| 29 | `s` | `Bcn` | `block.beacon.ambient` | 5.8 s | effect |
| 30 | `t` | `Cnd` | `block.conduit.ambient` | 4.6 s | effect |
| 31 | `u` | `Ptl` | `block.portal.ambient` | 5.0 s | effect |
| 32 | `v` | `PtT` | `block.portal.trigger` (riser) | 4.0 s | effect |
| 33 | `w` | `Ame` | `block.amethyst_block.chime` | 4.3 s | effect |
| 34 | `x` | `EPt` | `block.end_portal.spawn` | 7.1 s | effect |
| 35 | `y` | `BcA` | `block.beacon.activate` | 3.0 s | effect |
| 36 | `z` | `BcD` | `block.beacon.deactivate` | 3.5 s | effect |
| 37 | ↑ ↓ | `UwA` | `ambient.underwater.loop` | 27 s | effect |
| 38 | ↑ ↓ | `BlR` | `block.bell.resonate` | 3.8 s | effect |

- **Goat horns** show their real pitch: `C-4 HnC` really sounds C4, and the
  range is one octave either side. The pitches were measured from the game's
  sound files.
- **Effects** have no stable pitch. The pitch only changes the playback speed:
  pitch 12 is the original, 0 is half speed and 24 is double speed.
- **Lengths** are those of the sound files at normal speed. A sound played
  lower lasts longer.

## How playback works

**Timing.** PRISM runs on the 20 Hz game tick. A row lasts
`speed / (BPM × 0.4)` seconds, as in PRISM 1.x, and row *n* of a song starts on
tick `ceil(n × speed × 50 / BPM)`. At speed 6 and 125 BPM (0.12 s per row),
rows alternate between 2 and 3 ticks and still average exactly 0.12 s. This
assumes the server runs at 20 ticks per second. On a lagging server the song
slows down instead of catching up.

**Order inside a row.** Note-offs and long sounds come first, then note blocks.
Held notes are re-struck afterwards.

**Speakers.** PRISM looks for all attached speakers each time playback starts.
- CC: Tweaked plays at most **8 note block sounds per tick** on a speaker.
  Busier ticks spill over to the next speaker.
- A speaker plays **one long sound at a time**. PRISM puts long sounds on extra
  speakers first. With a single speaker, a new long sound replaces the previous
  one.
- If notes or sounds had to be dropped, the status line says how many when you
  stop.

**Level meters.** The bar next to `CHn` shows the level of a strike. For held
notes it follows the fade, and for long sounds it stays up until the sound ends
or is cut.

## Keyboard reference

### Pattern editor

| Key | Action |
|---|---|
| ↑ ↓ / PgUp PgDn | move one row / 16 rows |
| ← → / Tab | previous / next channel (the view scrolls) |
| Home / End | first / last row |
| Enter | open the cell editor |
| Del | clear the cell |
| O | note-off (`===`) |
| Space | preview the cell |
| F11 / F12 | previous / next pattern |
| Ins | new pattern: empty, or cloned from another pattern with the channels you choose |
| L | set the row count of **all** patterns (1–64) |
| F1 / F2 | BPM −5 / +5 (20–300) |
| F3 / F4 | speed −1 / +1 (1–16) |
| F5 / F6 / F7 | play song / loop pattern / stop |
| F | follow mode on/off (the view follows playback) |
| F8 / F9 | save / load |
| F10 | song order |
| H | switch the status line hints |
| / | help |

### Cell editor

| Key | Action |
|---|---|
| Tab | next field: note → instrument → volume |
| ↑ ↓ | change the value of the field |
| `Z S X D C V G B H N J M` | notes C … B in the base octave (note field) |
| `Q 2 W 3 E R 5 T 6 Y 7 U I` | notes C … C one octave higher (note field) |
| `,` `.` | base octave down / up (2–6) |
| `1`–`9` `0` `a`–`z` | instrument 1–36 (instrument field) |
| `0`–`9` | volume (volume field) |
| Enter / Del / Backspace | save / clear the cell / cancel |

### While playing

**F7** stops, **F** toggles follow mode, and **← → Tab** scroll through the channels.

### Song order (F10)

| Key | Action |
|---|---|
| ↑ ↓ | select a position |
| ← → | change the pattern at this position |
| Ins / Del | insert a copy of this position / remove it |
| Enter | open the pattern in the editor |
| F5 | play the song |
| F10 / Backspace | back to the editor |

## Song files

Songs are saved with `textutils.serialise` as plain Lua tables, normally with
the `.prism` extension:

```lua
{
  version = "2.0",
  song = {
    name = "my_song", tempo = 125, speed = 6,
    order = { 1, 1, 2 },
    patterns = {
      { rows = 64, data = {
          { [1] = { pitch = 6, inst = 27, vol = 6 }, [17] = { off = true } },  -- CH1
          {}, {}, {}, {}, {}, {}, {},                                          -- CH2-8
      } },
    },
  },
}
```

- **1.x songs:** PRISM 2.0 opens them unchanged. Their four channels become
  channels 1–4, and channels 5–8 stay empty.
- **2.0 songs in older versions:** Songs saved by 2.0 carry `version = "2.0"`.
  Older PRISM versions do not know instruments 16–38, note-offs or channels 5–8.

## Limits and known behaviour

- **CraftOS-PC:** The emulator plays note blocks with its own bundled samples,
  but it ships **no sounds for `playSound`**. The long sounds (27–38) stay
  silent there unless you install Minecraft's sounds into its `sounds/` folder,
  see the [CraftOS-PC documentation](https://www.craftos-pc.cc/docs/periphemu).
  To hear everything, play the demos in Minecraft.
- **Two-octave range.** Minecraft limits playback speed to 0.5–2×, so long sounds
  have a two-octave range, like note blocks.
- **Hearing distance.** Minecraft gives some sounds, such as the beacon hum, a
  short hearing distance, so stay close to the speaker. A volume above 3 makes a
  sound carry further rather than sound louder.
- **Effect variants.** Some effects come in several variants of different
  length. The level meter uses one of them, so it may end a little early or late.

## Demo songs

| File | Original | Arrangement |
|---|---|---|
| [`demos/yuki_satellites.prism`](demos/yuki_satellites.prism) | *Yuki Satellites* by Radix | PRISM 2.0 remaster, 8 channels, 4:10 min: held bass and pads, a chopped vocal on `bit`, and a new atmosphere layer of goat horns, beacon, portal riser and underwater sounds |
| [`demos/deep_in_her_eyes.prism`](demos/deep_in_her_eyes.prism) | *Deep In Her Eyes* by Skaven | PRISM 1.x arrangement, 4 channels, note blocks only. [Video on YouTube](https://www.youtube.com/watch?v=oNISB7rqetQ) |

Both are fan arrangements of classic tracker modules, played with Minecraft's
own sounds. They contain no samples from the original modules, and all credit
for the music goes to the original composers.
