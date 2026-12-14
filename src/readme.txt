PRISM TRACKER v2.0
A FastTracker-style music sequencer
for CC: Tweaked
===================================================

CONTENTS
   1  Requirements and start
   2  The screen
   3  Writing notes: the cell editor
   4  Instruments
   5  Note-offs, held notes and long sounds
   6  Patterns and the song order
   7  Tempo and timing
   8  Playback and speakers
   9  Saving and loading
  10  Key reference
  11  Tips
  12  Known behaviour

Read this file in game with:   edit readme.txt
(Ctrl opens the menu of the editor, Exit leaves.)

===================================================
1  REQUIREMENTS AND START
===================================================
  - CC: Tweaked 1.100 or newer
    (older versions cannot cut long sounds)
  - Minecraft 1.19 or newer for the goat horns
  - Advanced Computer for colour
    (a normal computer works in black and white)
  - At least one speaker, attached directly or
    through a wired modem

Start:            prism
Help in program:  /   (two pages, any key turns)

PRISM finds every attached speaker each time you
press play, so you can add speakers at any time.

===================================================
2  THE SCREEN
===================================================
 PRISM TRACKER v2.0       BPM:100 SPD:3  PAT:28/40
## CH1 .....|CH2 .....|CH3 .....|CH4 .....| 1-4>
01|D-5 Bit 2|A#4 Fl~ 2|--- --- -|===      |
02|--- --- -|--- --- -|--- --- -|--- --- -|

Line 1   tempo (BPM), speed and the pattern shown.
         During song playback: order position and
         pattern.
Line 2   channel names with level meters.
         "1-4>" means: channels 1-4 are visible,
         more to the right. PRISM has 8 channels.
Rows     row number, then one cell per channel.
Bottom   status line: messages, key hints (H
         switches them) and the current defaults:
         I = instrument, O = octave, V = volume.

A cell holds three values:

    NOTE  INST  VOL
    C-4   Flu   7

  NOTE  pitch name, e.g. C-4, F#3, A#5
  INST  instrument, 3 letters
  VOL   volume 0 (silent) .. 9 (loudest)

"--- --- -" is an empty cell, "===" a note-off.
Instrument names in a second colour are held
notes (~), in a third colour long sounds.

===================================================
3  WRITING NOTES: THE CELL EDITOR
===================================================
Move to a cell and press ENTER. The editor has
three fields: NOTE, INST and VOL. Tab moves to
the next field, Up/Down change the value.

NOTE field - play notes on the keyboard:

  base octave:
    Z  S  X  D  C  V  G  B  H  N  J  M
    C  C# D  D# E  F  F# G  G# A  A# B

  one octave higher:
    Q  2  W  3  E  R  5  T  6  Y  7  U  I
    C  C# D  D# E  F  F# G  G# A  A# B  C

  ,  /  .   base octave down / up (2..6)

  The two keyboard rows in the editor show which
  key the current note is on. A note outside the
  range of the instrument is ignored.

INST field:
  1-9    instruments 1-9
  0      instrument 10
  a-z    instruments 11-36
  Up/Down  all instruments, also 37 and 38

VOL field:
  0-9    volume

  ENTER      store the cell
  DEL        clear the cell
  Backspace  cancel

Changing the note or the instrument plays a
preview. Long sounds keep playing until the
next preview or until the editor closes.
The instrument and volume you store become the
defaults for the next new cell.

===================================================
4  INSTRUMENTS
===================================================
There are 38 instruments of three kinds.

--- 1-16  NOTE BLOCKS (one strike) --------------

  #  key  name        #  key  name
  1   1   Bas bass    9   9   Xyl xylophone
  2   2   BDr basedr 10   0   IXy iron xylo
  3   3   Bel bell   11   a   CBl cow bell
  4   4   Chi chime  12   b   Ddg didgeridoo
  5   5   Flu flute  13   c   Bit bit
  6   6   Gtr guitar 14   d   Ban banjo
  7   7   Hat hat    15   e   Pli pling
  8   8   Sna snare  16   f   Hrp harp

Every note block spans F#3 .. F#5 (pitch 0-24).
That is the note block naming. Several sounds
are really in another octave:

  2 octaves lower    bass, didgeridoo
  1 octave lower     guitar
  as written         harp, pling, bit, banjo,
                     iron xylophone
  1 octave higher    flute, cow bell
  2 octaves higher   bell, chime, xylophone

basedrum, snare and hat are drums. Their pitch
makes them sound higher or lower, not like a
note.

--- 17-26  HELD NOTE BLOCKS (~) -----------------

A held note does not stop after one strike.
PRISM strikes it again every few ticks, a little
quieter each time, down to a floor. It ends at
the next note on the channel or at a note-off.

  #  key  name  sound        every   fades to
 17   g   Fl~   flute        6 tk    50 %
 18   h   Pl~   pling        6 tk    40 %
 19   i   Bt~   bit          4 tk    50 %
 20   j   Bs~   bass         5 tk    50 %
 21   k   IX~   iron xylo    6 tk    40 %
 22   l   Ch~   chime       10 tk    40 %
 23   m   Be~   bell         5 tk    40 %
 24   n   Gt~   guitar       6 tk    50 %
 25   o   Dd~   didgeridoo   4 tk    60 %
 26   p   Hp~   harp         6 tk    40 %

  (1 tick = 0.05 s)

--- 27-38  LONG MINECRAFT SOUNDS ----------------

Vanilla sounds played with speaker.playSound.
They sound for seconds; a note-off or the next
note on the channel cuts them.

  #  key  name  sound                 length
 27   q   HnC   goat horn, C          2.5 s
 28   r   HnG   goat horn, G          3.5 s
 29   s   Bcn   beacon hum            5.8 s
 30   t   Cnd   conduit pulse         4.6 s
 31   u   Ptl   portal hum            5.0 s
 32   v   PtT   portal riser          4.0 s
 33   w   Ame   amethyst chime        4.3 s
 34   x   EPt   end portal opening    7.1 s
 35   y   BcA   beacon power up       3.0 s
 36   z   BcD   beacon power down     3.5 s
 37  Up   UwA   underwater ambience  27   s
 38  Up   BlR   bell resonance        3.8 s

Goat horns are tuned. Their notes show the real
pitch: C-4 HnC sounds C4, G-3 HnG sounds G3.
Each horn reaches one octave down and up.

All the others (Bcn .. BlR) are effects without
a stable pitch. Their pitch only changes the
speed: F#4 (pitch 12) is the original speed,
F#3 half speed, F#5 double speed.

A sound played lower also lasts longer.

===================================================
5  NOTE-OFFS, HELD NOTES AND LONG SOUNDS
===================================================
Press O in the pattern to put a note-off (===)
into the cell under the cursor.

A note-off ends what is still sounding on that
channel:
  - a held note (~) stops being re-struck
  - a long sound is cut (speaker.stop)
  - a note block strike has already ended; the
    note-off does nothing audible

A new note on the same channel also ends the
previous held note or long sound.

Each channel plays one voice at a time. To let a
pad ring while a melody plays, give them two
channels.

The level meter next to CHn follows the voice:
it stays up while a long sound plays, fades with
a held note and drops at a note-off.

===================================================
6  PATTERNS AND THE SONG ORDER
===================================================
A pattern is a block of rows (1-64) for all 8
channels. A song can have up to 99 patterns.

  F11 / F12   previous / next pattern
  INS         new pattern:
                Empty pattern, or
                Clone from existing: choose the
                source pattern and the channels
                to copy, e.g. 134 or * for all
  L           row count of ALL patterns (1-64)

The song order (F10) is the list of patterns
that F5 plays, one after the other. A pattern
may appear many times.

  Up/Down     select a position
  Left/Right  change its pattern
  INS         insert a copy after this position
  DEL         remove the position
  ENTER       open the pattern in the editor
  F5          play the song
  F10 / Bksp  back to the editor

===================================================
7  TEMPO AND TIMING
===================================================
  F1 / F2   BPM   -5 / +5   (20..300)
  F3 / F4   speed -1 / +1   (1..16)

  row time (s) = speed / (BPM * 0.4)

  speed 6, BPM 125  ->  0.12 s per row
  speed 3, BPM 100  ->  0.075 s per row
  speed 2, BPM 100  ->  0.05 s = 1 tick per row

Minecraft runs at 20 ticks per second, and a
sound can only start on a tick. PRISM puts every
row on the tick it belongs to: row n of a song
starts on tick ceil(n * speed * 50 / BPM).

So at 0.12 s per row the rows take 2 and 3 ticks
in turn, and the song keeps its exact average
speed. Rows shorter than one tick are not
possible. If the server lags below 20 ticks per
second, the song slows down with it.

===================================================
8  PLAYBACK AND SPEAKERS
===================================================
  F5   play the song from the start of the order
  F6   loop the current pattern from the cursor
  F7   stop
  F    follow mode on/off: the view scrolls
       with the music; after stop the cursor is
       where the music stopped
  Left/Right/Tab  show other channels

What a speaker can do in one tick:
  - up to 8 note block sounds
  - one long sound start

PRISM uses all speakers it finds:
  - more than 8 notes in a tick go to the next
    speaker
  - long sounds go to an extra speaker first, so
    with 2 speakers a beacon hum on one channel
    keeps going while a horn plays on another
  - with a single speaker, a new long sound
    replaces the previous one

A long sound that cannot start in its tick is
tried again in the next ticks. When you stop,
the status line reports how many notes or
sounds had to be dropped, if any.

===================================================
9  SAVING AND LOADING
===================================================
  F8   save   (asks for a name; ".prism" is added
              if the name has no extension)
  F9   load   (asks for a file name)

Songs are plain text (textutils.serialise).
PRISM 2.0 loads songs of PRISM 1.x unchanged:
their 4 channels become channels 1-4.

Songs saved by 2.0 are marked version "2.0".
Older PRISM versions do not know instruments
16-38, note-offs or channels 5-8.

If saving fails, try a path in the root folder,
e.g. /song.prism.

===================================================
10  KEY REFERENCE
===================================================
PATTERN EDITOR
  Arrows        move row / channel
  Tab           next channel
  PgUp / PgDn   16 rows up / down
  Home / End    first / last row
  ENTER         cell editor
  DEL           clear cell, next row
  O             note-off, next row
  Space         preview the cell
  F11 / F12     previous / next pattern
  INS           new pattern
  L             rows of all patterns
  F1 / F2       BPM - / +
  F3 / F4       speed - / +
  F5 / F6 / F7  song / loop pattern / stop
  F             follow mode
  F8 / F9       save / load
  F10           song order
  H             status line hints
  /             help

CELL EDITOR
  Tab           next field
  Up / Down     change value
  Z..M, Q..I    notes
  , / .         octave down / up
  1-9 0 a-z     instrument (INST field)
  0-9           volume (VOL field)
  ENTER         store
  DEL           clear
  Backspace     cancel

WHILE PLAYING
  F7            stop
  F             follow mode
  Left/Right    channels
  Tab           next channel

===================================================
11  TIPS
===================================================
- Put drums on their own channels:
  BDr (basedrum) + Sna (snare) on one channel,
  Hat on another.
- Bit and Pli make good chiptune leads.
- Bs~ with a note-off where the note should end
  gives a bass that sounds as long as written.
- Fl~ and IX~ on two channels make a soft pad.
- Volumes 1, 2 and 6 cover most needs: 1 for
  quiet ghost notes, 2 for melody, 6 for kick,
  snare and bass. Above 3 a sound mainly carries
  further, it does not get much louder.
- Long effects need time to swell (beacon,
  portal): start them a little before the beat.
- The portal riser (PtT) builds up for several
  seconds (half strength after about 3.4 s):
  start it about 3.5 s before a drop.
- The beacon hum can only be heard close to the
  speaker: Minecraft gives it a short range.

===================================================
12  KNOWN BEHAVIOUR
===================================================
- CraftOS-PC ships no sounds for playSound. Note
  blocks and held notes play there, long sounds
  (27-38) stay silent unless Minecraft's sounds
  are installed into its sounds/ folder.
- Minecraft limits playback speed to 0.5..2x,
  so every instrument has a range of two
  octaves.
- Some effects exist in several versions of
  different length. The level meter uses one of
  them and may end a little early or late.
- speaker.stop and a new long sound must not
  happen in the same tick on one speaker, or
  CC: Tweaked drops the new sound. PRISM avoids
  this by itself; it matters only if you change
  the code.
