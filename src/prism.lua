-- ============================================================
--  PRISM TRACKER  v2.0
--  A FastTracker-style music sequencer for CC: Tweaked
--  Uses the Speaker peripheral (playNote + playSound)
--
--  v2.0: long sound support
--    * tick engine (20 Hz): rows land on the correct game tick,
--      any tempo keeps its average speed (as long as the
--      server runs at 20 ticks per second)
--    * three instrument kinds
--        one-shot  : the 16 note block sounds (ids 1-15 unchanged)
--        held  "~" : note block sound re-struck while the note is
--                    held, with a decaying envelope
--        long      : vanilla Minecraft sound events (goat horns,
--                    beacon, portal, ...) via speaker.playSound,
--                    cut by a note-off
--    * note-off cells "===" (key O)
--    * 8 channels, horizontal scrolling
--    * several speakers are used automatically: long sounds get
--      their own speaker if one is free
--  Files of v1.x load unchanged.
-- ============================================================

local VERSION = "2.0"

-- ============================================================
-- CONSTANTS
-- ============================================================

local W, H     = term.getSize()
local IS_COLOR = term.isColor()

local NUM_CHANNELS  = 8
local MAX_PATTERNS  = 99
local MAX_ROWS      = 64
local DEFAULT_ROWS  = 16
local DEFAULT_TEMPO = 125
local DEFAULT_SPEED = 6
local TICK          = 0.05      -- one game tick
local NB_PER_TICK   = 8         -- speaker.playNote limit per tick

-- ---- Instruments ------------------------------------------------
-- kind  : "note" one-shot note block, "hold" re-struck note block,
--         "long" vanilla sound event via playSound
-- nb    : note block instrument name (note / hold)
-- sound : sound event (long)
-- root  : MIDI note that pitch 12 sounds as (used for note names);
--         note blocks keep the classic PRISM naming F#3..F#5
-- tune  : fine tuning factor for the playback rate (long)
-- every : re-strike interval in ticks (hold)
-- decay : volume factor per re-strike, floor: lowest factor (hold)
-- fx    : true = no stable pitch, pitch only changes the speed
-- len   : length of the sound file in seconds at rate 1.0 (level meter)
local NB_ROOT = 66
local INST = {
    { kind="note", nb="bass",           abbr="Bas", name="bass" },
    { kind="note", nb="basedrum",       abbr="BDr", name="basedrum" },
    { kind="note", nb="bell",           abbr="Bel", name="bell" },
    { kind="note", nb="chime",          abbr="Chi", name="chime" },
    { kind="note", nb="flute",          abbr="Flu", name="flute" },
    { kind="note", nb="guitar",         abbr="Gtr", name="guitar" },
    { kind="note", nb="hat",            abbr="Hat", name="hat" },
    { kind="note", nb="snare",          abbr="Sna", name="snare" },
    { kind="note", nb="xylophone",      abbr="Xyl", name="xylophone" },
    { kind="note", nb="iron_xylophone", abbr="IXy", name="iron_xylophone" },
    { kind="note", nb="cow_bell",       abbr="CBl", name="cow_bell" },
    { kind="note", nb="didgeridoo",     abbr="Ddg", name="didgeridoo" },
    { kind="note", nb="bit",            abbr="Bit", name="bit" },
    { kind="note", nb="banjo",          abbr="Ban", name="banjo" },
    { kind="note", nb="pling",          abbr="Pli", name="pling" },
    { kind="note", nb="harp",           abbr="Hrp", name="harp" },
    -- held note blocks (re-struck while held)
    { kind="hold", nb="flute",          abbr="Fl~", name="flute (held)",   every=6,  decay=0.85, floor=0.5 },
    { kind="hold", nb="pling",          abbr="Pl~", name="pling (held)",   every=6,  decay=0.8,  floor=0.4 },
    { kind="hold", nb="bit",            abbr="Bt~", name="bit (held)",     every=4,  decay=0.85, floor=0.5 },
    { kind="hold", nb="bass",           abbr="Bs~", name="bass (held)",    every=5,  decay=0.85, floor=0.5 },
    { kind="hold", nb="iron_xylophone", abbr="IX~", name="iron_xyl (held)",every=6,  decay=0.8,  floor=0.4 },
    { kind="hold", nb="chime",          abbr="Ch~", name="chime (held)",   every=10, decay=0.8,  floor=0.4 },
    { kind="hold", nb="bell",           abbr="Be~", name="bell (held)",    every=5,  decay=0.8,  floor=0.4 },
    { kind="hold", nb="guitar",         abbr="Gt~", name="guitar (held)",  every=6,  decay=0.85, floor=0.5 },
    { kind="hold", nb="didgeridoo",     abbr="Dd~", name="didgeridoo (h)", every=4,  decay=0.9,  floor=0.6 },
    { kind="hold", nb="harp",           abbr="Hp~", name="harp (held)",    every=6,  decay=0.8,  floor=0.4 },
    -- long vanilla sounds (playSound). Pitches measured from the
    -- game files: goat horn call1 = C4, call0 = G3.
    { kind="long", len=2.5, sound="minecraft:item.goat_horn.sound.1",   abbr="HnC", name="goat horn C", root=60 },
    { kind="long", len=3.5, sound="minecraft:item.goat_horn.sound.0",   abbr="HnG", name="goat horn G", root=55 },
    { kind="long", len=5.8, sound="minecraft:block.beacon.ambient",     abbr="Bcn", name="beacon hum",     fx=true },
    { kind="long", len=4.55, sound="minecraft:block.conduit.ambient",    abbr="Cnd", name="conduit pulse",  fx=true },
    { kind="long", len=4.97, sound="minecraft:block.portal.ambient",     abbr="Ptl", name="portal hum",     fx=true },
    { kind="long", len=4.0, sound="minecraft:block.portal.trigger",     abbr="PtT", name="portal riser",   fx=true },
    { kind="long", len=4.32, sound="minecraft:block.amethyst_block.chime", abbr="Ame", name="amethyst",     fx=true },
    { kind="long", len=7.07, sound="minecraft:block.end_portal.spawn",   abbr="EPt", name="end portal",     fx=true },
    { kind="long", len=2.95, sound="minecraft:block.beacon.activate",    abbr="BcA", name="beacon rise",    fx=true },
    { kind="long", len=3.5, sound="minecraft:block.beacon.deactivate",  abbr="BcD", name="beacon fall",    fx=true },
    { kind="long", len=27.4, sound="minecraft:ambient.underwater.loop",  abbr="UwA", name="underwater",     fx=true },
    { kind="long", len=3.78, sound="minecraft:block.bell.resonate",      abbr="BlR", name="bell swell",     fx=true },
}

local NOTE_NAMES = { "C-","C#","D-","D#","E-","F-","F#","G-","G#","A-","A#","B-" }

-- QWERTY -> semitone offset from C  (FastTracker layout)
local KEY_NOTES = {
    z=0,  s=1,  x=2,  d=3,  c=4,  v=5,
    g=6,  b=7,  h=8,  n=9,  j=10, m=11,
    q=12, ["2"]=13, w=14, ["3"]=15, e=16, r=17,
    ["5"]=18, t=19, ["6"]=20, y=21, ["7"]=22, u=23, i=24
}

-- Layout: "##|" + (CELL_W + SEP_W) * visible channels
local ROW_W    = 3   -- "## "
local CELL_W   = 9   -- "C-4 Flu 7"
local CHAN_W   = 10  -- cell + separator "|"
local VU_BAR_W = 5
local VIEW_CH  = math.max(1, math.min(NUM_CHANNELS, math.floor((W - ROW_W) / CHAN_W)))

local HEADER_ROWS  = 2
local STATUS_ROWS  = 1
local VISIBLE_ROWS = H - HEADER_ROWS - STATUS_ROWS

-- ---- Colours ------------------------------------------------
local function c(col, fb) return IS_COLOR and col or fb end

local COL = {
    bg       = c(colors.black,  colors.black),
    hdrBg    = c(colors.blue,   colors.black),
    hdrFg    = c(colors.white,  colors.white),
    rowFg    = c(colors.gray,   colors.gray),
    beatFg   = c(colors.white,  colors.white),
    note     = c(colors.yellow, colors.white),
    noteOff  = c(colors.red,    colors.white),
    inst     = c(colors.cyan,   colors.white),
    instHold = c(colors.lightBlue, colors.white),
    instLong = c(colors.magenta, colors.white),
    vol      = c(colors.lime,   colors.white),
    empty    = c(colors.gray,   colors.gray),
    sep      = c(colors.gray,   colors.gray),
    curBg    = c(colors.blue,   colors.gray),
    curFg    = c(colors.white,  colors.white),
    playBg   = c(colors.green,  colors.gray),
    playFg   = c(colors.black,  colors.black),
    stBg     = c(colors.black,  colors.black),
    stFg     = c(colors.lime,   colors.white),
    stHi     = c(colors.yellow, colors.white),
}

-- ============================================================
-- SONG DATA
-- ============================================================

local song = {
    name     = "untitled",
    tempo    = DEFAULT_TEMPO,
    speed    = DEFAULT_SPEED,
    order    = {1},
    patterns = {}
}

local function newPattern(rows)
    rows = rows or DEFAULT_ROWS
    local p = { rows = rows, data = {} }
    for ch = 1, NUM_CHANNELS do p.data[ch] = {} end
    return p
end

song.patterns[1] = newPattern()

-- make a loaded song safe for this version (v1.x files have 4 channels)
local function normaliseSong(s)
    s.tempo = s.tempo or DEFAULT_TEMPO
    s.speed = s.speed or DEFAULT_SPEED
    s.order = s.order or {1}
    s.patterns = s.patterns or {}
    if #s.patterns == 0 then s.patterns[1] = newPattern() end
    for _, p in ipairs(s.patterns) do
        p.rows = p.rows or DEFAULT_ROWS
        p.data = p.data or {}
        for ch = 1, NUM_CHANNELS do p.data[ch] = p.data[ch] or {} end
    end
    return s
end

-- ============================================================
-- EDITOR STATE
-- ============================================================

local ed = {
    view        = "pattern",
    curPat      = 1,
    curOrderPos = 1,
    curRow      = 1,
    curCh       = 1,
    chOff       = 0,      -- first visible channel - 1
    baseOctave  = 4,
    scrollRow   = 1,

    playing     = false,
    playPat     = 1,
    playRow     = 0,
    playOrder   = 1,
    playMode    = nil,
    follow      = true,

    instSel     = 1,
    volSel      = 7,

    filename    = nil,
    modified    = false,
    statusMsg   = "",
    statusUntil = 0,
    hintPage    = 0,
    helpPage    = 1,
}

-- ============================================================
-- VU METER STATE
-- ============================================================

local vu        = {}
local vuTime    = {}
local vuAnimTid = nil
local VU_DECAY  = 0.85

for ch = 1, NUM_CHANNELS do vu[ch] = 0; vuTime[ch] = 0 end

local function setVU(ch, vol)
    if vu[ch] then vu[ch] = vol; vuTime[ch] = os.clock() end
end

local function strikeLevel(ch)
    if vu[ch] == 0 then return 0 end
    local t = os.clock() - vuTime[ch]
    return math.max(0, vu[ch] * (1 - t / VU_DECAY))
end

local voiceLevel                -- defined by the sound engine
local function getVULevel(ch)
    return math.floor(math.max(strikeLevel(ch), voiceLevel and voiceLevel(ch) or 0))
end

local function kickVUAnim()
    if vuAnimTid == nil then vuAnimTid = os.startTimer(0.05) end
end

-- ============================================================
-- HELPERS
-- ============================================================

local function setColor(fg, bg)
    term.setTextColor(fg or colors.white)
    term.setBackgroundColor(bg or colors.black)
end

local function rpad(s, n)
    s = tostring(s)
    if #s >= n then return s:sub(1, n) end
    return s .. string.rep(" ", n - #s)
end

local function fillLine(y, fg, bg)
    term.setCursorPos(1, y); setColor(fg, bg)
    term.write(string.rep(" ", W))
end

local function setStatus(msg)
    ed.statusMsg   = msg
    ed.statusUntil = os.clock() + 3
end

local function clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

-- ============================================================
-- PITCH UTILITIES
-- ============================================================

local function instOf(i) return INST[i] or INST[5] end

-- MIDI note that pitch 0 of this instrument sounds as
local function instBase(i)
    local d = instOf(i)
    return ((d.kind == "long" and not d.fx) and d.root or NB_ROOT) - 12
end

local function midiName(m)
    return NOTE_NAMES[m % 12 + 1] .. tostring(math.floor(m / 12) - 1)
end

local function pitchName(pitch, inst)
    return midiName(instBase(inst or 5) + pitch)
end

local function charToPitch(char, inst)
    local offset = KEY_NOTES[char:lower()]
    if offset == nil then return nil end
    local pitch = (ed.baseOctave + 1) * 12 + offset - instBase(inst)
    if pitch < 0 or pitch > 24 then return nil end
    return pitch
end

-- keep the pitch class, move to the editor's base octave
local function pitchToOctave(pitch, inst)
    local base = instBase(inst)
    local pc   = (base + pitch) % 12
    return clamp((ed.baseOctave + 1) * 12 + pc - base, 0, 24)
end

-- ============================================================
-- SOUND ENGINE
-- ============================================================

local speakers = {}          -- { p = peripheral, owner = voice, lastTick = n }
local function findSpeakers()
    speakers = {}
    for _, p in ipairs({ peripheral.find("speaker") }) do
        speakers[#speakers + 1] = { p = p, owner = nil, lastTick = -1 }
    end
end
findSpeakers()

local previewCh   = NUM_CHANNELS + 1   -- voice slot of the editor preview
local previewVuCh = nil        -- channel whose meter shows the preview voice
local engine = {
    tick      = 0,
    voices    = {},          -- [channel] = voice
    pending   = {},          -- long sounds waiting for a free tick
    noteCount = {},          -- [speaker index] = notes this tick
    stats     = { notes = 0, noteDrops = 0, sounds = 0, soundRetry = 0, soundDrops = 0, stops = 0 },
}

local function mcVol(vol) return math.max(0.01, (vol / 9) * 3.0) end

local function rateFor(d, pitch)
    local r = 2 ^ ((pitch - 12) / 12) * (d.tune or 1)
    return clamp(r, 0.5, 2.0)
end

-- note block sound; spreads over several speakers when one is full
local function nbPlay(nb, vol, pitch)
    for i, s in ipairs(speakers) do
        local n = engine.noteCount[i] or 0
        if n < NB_PER_TICK then
            engine.noteCount[i] = n + 1
            local ok, res = pcall(s.p.playNote, nb, vol, pitch)
            if ok and res ~= false then
                engine.stats.notes = engine.stats.notes + 1
                return true
            end
        end
    end
    engine.stats.noteDrops = engine.stats.noteDrops + 1
    return false
end

-- a speaker for a long sound: a free extra speaker first, then speaker 1,
-- otherwise the one whose sound started longest ago
local function allocLong(old)
    local best, bestAge = nil, nil
    for i = #speakers, 1, -1 do
        local s = speakers[i]
        if s.owner == nil or s.owner == old then return s end
        local age = s.owner.start or 0
        if best == nil or age < bestAge then best, bestAge = s, age end
    end
    return best
end

-- silent = true: release the speaker without stop(). A new playSound on the
-- same speaker replaces the old sound anyway, while stop() and playSound()
-- in the same tick would drop the new sound (CC: Tweaked applies the stop
-- last). After a real stop() the speaker is blocked for the rest of the tick.
local function stopLong(v, silent)
    local s = v.spk
    if s and s.owner == v then
        if not silent and s.p.stop and v.started then
            pcall(s.p.stop)
            s.lastTick = engine.tick
            engine.stats.stops = engine.stats.stops + 1
        end
        s.owner = nil
    end
    v.spk = nil
end

local function tryStartLong(v)
    local s = v.spk
    if not s or s.owner ~= v then return true end          -- stolen meanwhile
    if s.lastTick == engine.tick then return false end
    local d = instOf(v.inst)
    local ok, res = pcall(s.p.playSound, d.sound, mcVol(v.vol), rateFor(d, v.pitch))
    if ok and res ~= false then
        s.lastTick = engine.tick
        v.started  = true
        engine.stats.sounds = engine.stats.sounds + 1
        return true
    end
    return false
end

local function startLong(v, old)
    local s = allocLong(old)
    if old and old.spk then stopLong(old, old.spk == s) end   -- same speaker: just replace
    if not s then engine.stats.soundDrops = engine.stats.soundDrops + 1; return end
    if s.owner then stopLong(s.owner, true) end           -- stolen: replaced by the new sound
    s.owner = v; v.spk = s
    if not tryStartLong(v) then
        v.retries = 0
        engine.pending[#engine.pending + 1] = v
    end
end

local function processPending()
    local keep = {}
    for _, v in ipairs(engine.pending) do
        if v.spk and not v.dead then
            if not tryStartLong(v) then
                v.retries = v.retries + 1
                engine.stats.soundRetry = engine.stats.soundRetry + 1
                if v.retries < 4 then keep[#keep + 1] = v
                else
                    engine.stats.soundDrops = engine.stats.soundDrops + 1
                    if v.spk.owner == v then v.spk.owner = nil end
                end
            end
        end
    end
    engine.pending = keep
end

local function endVoice(ch, keep)
    local v = engine.voices[ch]
    if not v then return nil end
    v.dead = true
    engine.voices[ch] = nil
    if vu[ch] then vu[ch] = 0 end
    if v.kind == "long" then
        if keep then return v end                          -- caller decides about stop()
        stopLong(v)
    end
    return nil
end

local function startVoice(ch, cell)
    local d = instOf(cell.inst)
    local old = endVoice(ch, d.kind == "long" and cell.vol > 0)
    setVU(ch, cell.vol)
    if cell.vol <= 0 then return end
    if d.kind == "long" then
        local v = { kind = "long", inst = cell.inst, pitch = cell.pitch, vol = cell.vol, start = engine.tick,
                    t0 = os.clock(), len = (d.len or 3) / rateFor(d, cell.pitch) }
        engine.voices[ch] = v
        startLong(v, old)
    else
        nbPlay(d.nb, mcVol(cell.vol), cell.pitch)
        if d.kind == "hold" then
            engine.voices[ch] = { kind = "hold", nb = d.nb, pitch = cell.pitch, vol = cell.vol,
                                  every = d.every, decay = d.decay, floor = d.floor,
                                  start = engine.tick, n = 0 }
        end
    end
end

-- level of the voice that is still sounding on a channel (0-9)
voiceLevel = function(ch)
    local v = engine.voices[ch]
    if previewVuCh == ch and not (ed.playing and v) then v = engine.voices[previewCh] end
    if not v then return 0 end
    if v.kind == "hold" then
        return v.vol * math.max(v.floor, v.decay ^ v.n)
    end
    if not v.spk or v.spk.owner ~= v then return 0 end          -- cut or replaced
    local left = v.len - (os.clock() - v.t0)
    if left <= 0 then return 0 end
    return v.vol * math.min(1, left / VU_DECAY)
end

local function processHolds()
    for ch = 1, NUM_CHANNELS do
        local v = engine.voices[ch]
        if v and v.kind == "hold" then
            local age = engine.tick - v.start
            if age > 0 and age % v.every == 0 then
                v.n = v.n + 1
                local f = math.max(v.floor, v.decay ^ v.n)
                nbPlay(v.nb, mcVol(v.vol * f), v.pitch)
            end
        end
    end
end

local function stopAllVoices()
    for ch = 1, NUM_CHANNELS do endVoice(ch) end
    engine.pending = {}
    for _, s in ipairs(speakers) do
        if s.owner then stopLong(s.owner) end
        s.owner = nil
    end
end

local function resetEngine()
    findSpeakers()
    engine.tick = 0
    engine.voices = {}
    engine.pending = {}
    engine.noteCount = {}
    engine.stats = { notes = 0, noteDrops = 0, sounds = 0, soundRetry = 0, soundDrops = 0, stops = 0 }
end

-- one row: note-offs and long sounds first (playSound), then note blocks
local function playRowCells(pat, row)
    for pass = 1, 2 do
        for ch = 1, NUM_CHANNELS do
            local cell = pat.data[ch] and pat.data[ch][row] or nil
            if cell then
                local isLong = (not cell.off) and instOf(cell.inst).kind == "long"
                if pass == 1 and cell.off then endVoice(ch)
                elseif pass == 1 and isLong then startVoice(ch, cell)
                elseif pass == 2 and not cell.off and not isLong then startVoice(ch, cell)
                end
            end
        end
    end
end

-- preview from the editor: one strike, a long sound replaces the last one
local function previewCell(ch, pitch, inst, vol)
    setVU(ch, vol); kickVUAnim()
    if #speakers == 0 then return end
    engine.noteCount = {}
    local d = instOf(inst)
    if d.kind == "long" then
        engine.tick = engine.tick + 1
        previewVuCh = ch
        startVoice(previewCh, { pitch = pitch, inst = inst, vol = vol })
        engine.pending = {}
    else
        nbPlay(d.nb, mcVol(vol), pitch)
    end
end

local function stopPreview()
    endVoice(previewCh)
end

-- ============================================================
-- CELL DATA HELPERS
-- ============================================================

local function clampRow()
    local p = song.patterns[ed.curPat]
    if p then ed.curRow = math.max(1, math.min(p.rows, ed.curRow)) end
end

local function moveRow(d)
    local p = song.patterns[ed.curPat]
    if p then ed.curRow = math.max(1, math.min(p.rows, ed.curRow + d)) end
end

local function putCellAt(ch, row, cell)
    local p = song.patterns[ed.curPat]
    if not p then return end
    if not p.data[ch] then p.data[ch] = {} end
    p.data[ch][row] = cell
    ed.modified = true
end

local function clearCellAt(ch, row)
    local p = song.patterns[ed.curPat]
    if p and p.data[ch] then
        p.data[ch][row] = nil; ed.modified = true
    end
end

local function getCellAt(ch, row)
    local p = song.patterns[ed.curPat]
    if not p then return nil end
    return p.data[ch] and p.data[ch][row] or nil
end

local function changePattern(d)
    ed.curPat = math.max(1, math.min(#song.patterns, ed.curPat + d))
    clampRow(); ed.scrollRow = 1
end

local function addPattern()
    if #song.patterns >= MAX_PATTERNS then
        setStatus("Max patterns reached"); return
    end
    local rows = (song.patterns[ed.curPat] or {}).rows or DEFAULT_ROWS
    table.insert(song.patterns, newPattern(rows))
    ed.curPat = #song.patterns
    ed.curRow = 1; ed.scrollRow = 1; ed.modified = true
    setStatus("Added pattern " .. ed.curPat)
end

local function setCurCh(ch)
    ed.curCh = clamp(ch, 1, NUM_CHANNELS)
    if ed.curCh <= ed.chOff then ed.chOff = ed.curCh - 1 end
    if ed.curCh > ed.chOff + VIEW_CH then ed.chOff = ed.curCh - VIEW_CH end
end

-- ============================================================
-- DRAW: VU BAR
-- ============================================================

local function drawVUBar(x, y, level)
    local filled = math.ceil(level * VU_BAR_W / 9)
    term.setCursorPos(x, y)
    for i = 1, VU_BAR_W do
        if i <= filled then
            if IS_COLOR then
                local bc = i >= 5 and colors.red  or
                           i >= 4 and colors.orange or
                           i >= 3 and colors.yellow or colors.lime
                term.setBackgroundColor(bc); term.setTextColor(bc); term.write(" ")
            else
                term.setTextColor(colors.white); term.setBackgroundColor(colors.black)
                term.write("|")
            end
        else
            if IS_COLOR then
                term.setBackgroundColor(colors.gray); term.setTextColor(colors.gray)
                term.write(" ")
            else
                term.setTextColor(colors.gray); term.setBackgroundColor(colors.black)
                term.write(".")
            end
        end
    end
end

-- ============================================================
-- DRAW: HEADER  (lines 1-2)
-- ============================================================

local function drawHeader()
    fillLine(1, COL.hdrFg, COL.hdrBg)
    local left  = " PRISM TRACKER v" .. VERSION
    local right
    if ed.playing and ed.playMode == "song" then
        right = string.format(" BPM:%d ORD:%02d/%02d PAT:%02d ",
            song.tempo, ed.playOrder, #song.order, ed.playPat)
    else
        right = string.format(" BPM:%d SPD:%d  PAT:%02d/%02d ",
            song.tempo, song.speed, ed.curPat, #song.patterns)
    end
    term.setCursorPos(1, 1); setColor(COL.hdrFg, COL.hdrBg); term.write(left)
    term.setCursorPos(math.max(#left + 1, W - #right + 1), 1)
    setColor(IS_COLOR and colors.yellow or colors.white, COL.hdrBg); term.write(right)

    fillLine(2, COL.rowFg, COL.bg)
    term.setCursorPos(1, 2); setColor(COL.rowFg, COL.bg); term.write("## ")

    for v = 1, VIEW_CH do
        local ch      = ed.chOff + v
        local cellX   = ROW_W + (v - 1) * CHAN_W + 1
        local isCurCh = (ch == ed.curCh)
        term.setCursorPos(cellX, 2)
        setColor(isCurCh and COL.hdrFg or COL.inst, isCurCh and COL.hdrBg or COL.bg)
        term.write(string.format("CH%d ", ch))
        drawVUBar(cellX + 4, 2, getVULevel(ch))
        term.setCursorPos(cellX + CELL_W, 2)
        setColor(COL.sep, COL.bg); term.write("|")
    end

    local used = ROW_W + VIEW_CH * CHAN_W
    if VIEW_CH < NUM_CHANNELS and W - used >= 5 then
        term.setCursorPos(used + 1, 2); setColor(COL.rowFg, COL.bg)
        local more = string.format("%s%d-%d%s", ed.chOff > 0 and "<" or " ",
            ed.chOff + 1, ed.chOff + VIEW_CH,
            ed.chOff + VIEW_CH < NUM_CHANNELS and ">" or " ")
        term.write(more:sub(1, W - used))
    end
end

-- ============================================================
-- DRAW: CELL  (9 chars)
-- ============================================================

local function drawCell(x, y, cell, isCursor, isPlayRow, dim)
    local bg, nFg, iFg, vFg, eFg, offFg
    local kind = (cell and not cell.off) and instOf(cell.inst).kind or "note"
    if isCursor then
        bg  = COL.curBg; eFg = COL.curFg
        nFg = COL.curFg; iFg = COL.curFg; vFg = COL.curFg; offFg = COL.curFg
    elseif isPlayRow then
        bg = COL.playBg
        nFg = COL.playFg; iFg = COL.playFg; vFg = COL.playFg; eFg = COL.playFg; offFg = COL.playFg
    elseif dim then
        bg  = COL.bg
        nFg = COL.empty; iFg = COL.empty; vFg = COL.empty; eFg = COL.empty; offFg = COL.empty
    else
        bg  = COL.bg
        nFg = COL.note; vFg = COL.vol; eFg = COL.empty; offFg = COL.noteOff
        iFg = kind == "hold" and COL.instHold or kind == "long" and COL.instLong or COL.inst
    end

    term.setCursorPos(x, y)
    if cell and cell.off then
        setColor(offFg, bg); term.write("===")
        setColor(eFg, bg); term.write("      ")
    elseif cell then
        setColor(nFg, bg); term.write(pitchName(cell.pitch, cell.inst))
        setColor(eFg, bg); term.write(" ")
        setColor(iFg, bg); term.write(instOf(cell.inst).abbr)
        setColor(eFg, bg); term.write(" ")
        setColor(vFg, bg); term.write(tostring(cell.vol))
    else
        setColor(eFg, bg); term.write("--- --- -")
    end
end

-- ============================================================
-- DRAW: PATTERN  (lines 3 .. H-1)
-- ============================================================

local function drawPatternRow(sy, pat, row, isPlay, dim, curCh)
    local rowFg
    if isPlay then rowFg = COL.playFg
    elseif dim then rowFg = COL.empty
    elseif row % 4 == 1 then rowFg = COL.beatFg
    else rowFg = COL.rowFg end
    local rowBg = isPlay and COL.playBg or COL.bg

    term.setCursorPos(1, sy)
    setColor(rowFg, rowBg)
    term.write(string.format("%02d", row))
    setColor(COL.sep, rowBg); term.write("|")

    for v = 1, VIEW_CH do
        local ch    = ed.chOff + v
        local cellX = ROW_W + (v - 1) * CHAN_W + 1
        local cell  = pat.data[ch] and pat.data[ch][row] or nil
        drawCell(cellX, sy, cell, ch == curCh, isPlay, dim)
        setColor(COL.sep, rowBg)
        term.write("|")
    end

    local used = ROW_W + VIEW_CH * CHAN_W
    if used < W then
        setColor(COL.bg, COL.bg)
        term.write(string.rep(" ", W - used))
    end
end

local function followPos(offset)
    if ed.playMode == "pattern" then
        local pat = song.patterns[ed.playPat]
        if not pat then return nil end
        local r = ed.playRow + offset
        local wrapped = r < 1 or r > pat.rows
        return ed.playPat, (r - 1) % pat.rows + 1, wrapped
    end
    local pos, r = ed.playOrder, ed.playRow + offset
    while true do
        local pat = song.patterns[song.order[pos] or 0]
        if not pat then return nil end
        if r < 1 then
            pos = pos - 1
            local prev = song.patterns[song.order[pos] or 0]
            if not prev then return nil end
            r = r + prev.rows
        elseif r > pat.rows then
            r = r - pat.rows
            pos = pos + 1
        else
            return song.order[pos], r, pos ~= ed.playOrder
        end
    end
end

local function drawPattern()
    if ed.playing and ed.follow then
        local center = math.floor((VISIBLE_ROWS + 1) / 2)
        for vis = 1, VISIBLE_ROWS do
            local sy = vis + HEADER_ROWS
            local patIdx, row, other = followPos(vis - center)
            local pat = patIdx and song.patterns[patIdx]
            if pat then
                drawPatternRow(sy, pat, row, vis == center, other, nil)
            else
                fillLine(sy, COL.bg, COL.bg)
            end
        end
        return
    end

    local pat = song.patterns[ed.curPat]
    if not pat then return end

    if ed.curRow < ed.scrollRow then
        ed.scrollRow = ed.curRow
    elseif ed.curRow >= ed.scrollRow + VISIBLE_ROWS then
        ed.scrollRow = ed.curRow - VISIBLE_ROWS + 1
    end

    for vis = 1, VISIBLE_ROWS do
        local row = ed.scrollRow + vis - 1
        local sy  = vis + HEADER_ROWS
        if row > pat.rows then
            fillLine(sy, COL.bg, COL.bg)
        else
            local isPlay = ed.playing and (ed.playPat == ed.curPat) and (ed.playRow == row)
            drawPatternRow(sy, pat, row, isPlay, false, row == ed.curRow and ed.curCh or nil)
        end
    end
end

-- ============================================================
-- DRAW: STATUS BAR  (line H)
-- ============================================================

local function drawStatus()
    fillLine(H, COL.stFg, COL.stBg)
    term.setCursorPos(2, H)

    local msg
    if ed.statusMsg ~= "" then
        setColor(COL.stHi, COL.stBg); msg = ed.statusMsg
    elseif ed.playing then
        setColor(IS_COLOR and colors.lime or COL.stFg, COL.stBg)
        msg = string.format(">> Pat:%02d Row:%02d F7=Stop F=Follow:%s <>=CH",
            ed.playPat, ed.playRow, ed.follow and "on" or "off")
    else
        setColor(COL.stFg, COL.stBg)
        if ed.hintPage == 0 then
            msg = "ENTER=edit O=note-off /=help [H]"
        else
            msg = "F5=song F6=loop F8=save F9=load F10=order [H]"
        end
    end

    local info = string.format("I:%s O:%d V:%d", instOf(ed.instSel).abbr,
        ed.baseOctave, ed.volSel)
    local badgeWidth = (ed.playing or ed.hintPage == 1) and 0 or #info

    term.write(rpad(msg, math.max(0, W - 1 - badgeWidth)))

    if badgeWidth > 0 then
        term.setCursorPos(W - #info, H)
        setColor(IS_COLOR and colors.orange or COL.stHi, COL.stBg)
        term.write(info)
    end
end

-- ============================================================
-- DRAW: SONG ORDER
-- ============================================================

local function drawOrderView()
    fillLine(1, COL.hdrFg, COL.hdrBg)
    term.setCursorPos(1, 1); setColor(COL.hdrFg, COL.hdrBg)
    term.write(rpad(" PRISM TRACKER -- SONG ORDER", W))

    fillLine(2, COL.rowFg, COL.bg)
    term.setCursorPos(1, 2); setColor(COL.rowFg, COL.bg)
    term.write("  POS   PATTERN      UP/DN  LT/RT=change  INS=add  DEL=remove  ENTER=goto")

    local vis    = H - HEADER_ROWS - STATUS_ROWS
    local scroll = math.max(1, ed.curOrderPos - math.floor(vis / 2))

    for i = 1, vis do
        local pos = scroll + i - 1
        local sy  = i + HEADER_ROWS
        if pos <= #song.order then
            local isCur = (pos == ed.curOrderPos)
            local fg = isCur and COL.curFg or COL.hdrFg
            local bg = isCur and COL.curBg or COL.bg
            fillLine(sy, fg, bg)
            term.setCursorPos(2, sy); setColor(fg, bg)
            term.write(string.format("  %02d    Pattern  %02d", pos, song.order[pos]))
        else
            fillLine(sy, COL.bg, COL.bg)
        end
    end

    fillLine(H, COL.stFg, COL.stBg)
    term.setCursorPos(2, H); setColor(COL.stFg, COL.stBg)
    term.write(string.format("Total: %d positions  |  F10 or Backspace = back", #song.order))
end

-- ============================================================
-- DRAW: HELP
-- ============================================================

local HELP = {
    {
        " PRISM TRACKER v2.0  HELP 1/2   any key = next",
        " PATTERN EDITOR",
        "  Arrows    move row / channel (8 channels)",
        "  Tab       next channel   PgUp/PgDn  16 rows",
        "  Home/End  first/last row F11/F12  pattern -/+",
        "  INS       new pattern (empty or clone)",
        "  ENTER     cell editor    DEL    clear cell",
        "  O         note-off (===) Space  preview",
        "  L         rows of ALL patterns (1-64)",
        "  H         status hints   /      this help",
        " CELL EDITOR",
        "  Tab       next field: note, instrument, vol",
        "  Up/Down   change value   , .    octave -/+",
        "  Z S X D C V G B H N J M      = C .. B",
        "  Q 2 W 3 E R 5 T 6 Y 7 U I    = C .. C, +1 oct",
        "  1-9 0 a-z instrument 1-36 (37, 38: Up/Down)",
        "  0-9       volume         ENTER  save",
        "  DEL       clear cell     Bksp   cancel",
    },
    {
        " PRISM TRACKER v2.0  HELP 2/2   any key = close",
        " PLAYBACK",
        "  F5 song   F6 loop pattern   F7 stop",
        "  F  follow on/off   Left/Right/Tab  channels",
        "  F1/F2  BPM -/+     F3/F4  speed -/+",
        "  row time = speed / (BPM * 0.4) seconds",
        " SONG ORDER  (F10)",
        "  Up/Down select   Left/Right pattern",
        "  INS add   DEL remove   ENTER go to pattern",
        "  F5 play   F10 / Backspace  back",
        " FILES   F8 save   F9 load   (.prism)",
        " INSTRUMENTS",
        "  1-16   note blocks, one strike",
        "  17-26  ~ held: re-struck until next note/===",
        "  27-38  long Minecraft sounds (horns, beacon,",
        "         portal ...), ended by === or next note",
        "  More speakers: long sounds get their own one.",
        " Full manual: readme.txt",
    },
}

local function drawHelp()
    term.setBackgroundColor(COL.bg); term.clear()
    for i, line in ipairs(HELP[ed.helpPage] or HELP[1]) do
        if i > H then break end
        term.setCursorPos(1, i)
        if i == 1 then
            setColor(COL.hdrFg, COL.hdrBg); term.write(rpad(line, W))
        elseif line:sub(2, 2) ~= " " then
            setColor(IS_COLOR and colors.yellow or COL.hdrFg, COL.bg); term.write(line)
        else
            setColor(IS_COLOR and colors.white or COL.hdrFg, COL.bg); term.write(line)
        end
    end
end

-- ============================================================
-- FULL REDRAW
-- ============================================================

local function redraw()
    if     ed.view == "order" then drawOrderView()
    elseif ed.view == "help"  then drawHelp()
    else
        drawHeader(); drawPattern(); drawStatus()
    end
    term.setCursorBlink(false)
end

-- ============================================================
-- PROMPT INPUT
-- ============================================================

local function promptInput(prompt, default)
    fillLine(H, COL.curFg, COL.curBg)
    local prefix = " " .. prompt .. ": "
    term.setCursorPos(1, H); setColor(COL.curFg, COL.curBg); term.write(prefix)
    term.setCursorBlink(true)
    local input = default or ""
    local baseX = #prefix + 1
    local function ri()
        term.setCursorPos(baseX, H); setColor(COL.curFg, COL.curBg)
        term.write(rpad(input, math.max(0, W - baseX + 1)))
        term.setCursorPos(baseX + #input, H)
    end
    ri()
    while true do
        local ev, p1 = os.pullEvent()
        if ev == "key" then
            if     p1 == keys.enter     then break
            elseif p1 == keys.backspace then
                if #input > 0 then input = input:sub(1, -2); ri()
                else term.setCursorBlink(false); return nil end
            end
        elseif ev == "char" then
            input = input .. p1; ri()
        end
    end
    term.setCursorBlink(false)
    return input ~= "" and input or nil
end

-- ============================================================
-- CELL EDITOR POPUP
-- ============================================================

local ZKEYS = {"Z","S","X","D","C","V","G","B","H","N","J","M"}
local QKEYS = {"Q","2","W","3","E","R","5","T","6","Y","7","U","I"}

local POP_W = 42
local POP_H = 10

local function instFromChar(ch)
    local num = tonumber(ch)
    if num ~= nil then return num == 0 and 10 or num end
    local off = string.byte(ch:lower()) - string.byte("a")
    if off >= 0 and off <= 25 then return 11 + off end
    return nil
end

local function openCellEditor(ch, row)
    local pat = song.patterns[ed.curPat]
    if not pat then return end

    local cell   = getCellAt(ch, row)
    if cell and cell.off then cell = nil end
    local eInst  = cell and cell.inst  or ed.instSel
    local ePitch = cell and cell.pitch or pitchToOctave(6, eInst)
    local eVol   = cell and cell.vol   or ed.volSel
    local eField = 1

    local PX = math.floor((W - POP_W) / 2) + 1
    local PY = math.floor((H - POP_H) / 2) + 1

    local popBg  = IS_COLOR and colors.gray  or colors.black
    local bdrFg  = colors.white
    local titBg  = IS_COLOR and colors.blue  or colors.black
    local titFg  = colors.white
    local actBg  = IS_COLOR and colors.blue  or colors.gray
    local actFg  = colors.white
    local dimFg  = colors.gray
    local hiHint = IS_COLOR and colors.yellow or colors.white
    local inner  = POP_W - 2

    local function pw(dy, dx, text, fg, bg)
        term.setCursorPos(PX + dx - 1, PY + dy - 1)
        setColor(fg, bg); term.write(text)
    end

    local function drawVolBar(x, y, vol, bg)
        local barW  = 9
        local filled = math.floor(vol * barW / 9)
        term.setCursorPos(x, y)
        for i = 1, barW do
            if i <= filled then
                if IS_COLOR then
                    local bc = i >= 8 and colors.red  or
                               i >= 6 and colors.orange or
                               i >= 4 and colors.yellow or colors.lime
                    term.setBackgroundColor(bc); term.setTextColor(bc); term.write(" ")
                else
                    setColor(colors.white, bg); term.write("|")
                end
            else
                if IS_COLOR then
                    term.setBackgroundColor(colors.gray); term.setTextColor(colors.gray)
                    term.write(" ")
                else
                    setColor(colors.gray, bg); term.write(".")
                end
            end
        end
    end

    local function preview()
        previewCell(ch, ePitch, eInst, eVol)
    end

    local function drawPop()
        local activeOff = (instBase(eInst) + ePitch) - (ed.baseOctave + 1) * 12
        local border = "+" .. string.rep("-", inner) .. "+"

        local function kbdRow(dy, keyList, startOff)
            pw(dy, 1, "|", bdrFg, popBg)
            local tag = startOff == 0 and "Z " or "Q "
            local cx  = 2
            pw(dy, cx, tag, IS_COLOR and colors.lightGray or colors.gray, popBg)
            cx = cx + 2
            for i, key in ipairs(keyList) do
                local off   = startOff + (i - 1)
                local isAct = (off == activeOff)
                local kfg   = isAct and colors.black or (IS_COLOR and colors.lightGray or colors.gray)
                local kbg   = isAct and (IS_COLOR and colors.yellow or colors.white) or popBg
                pw(dy, cx, key, kfg, kbg); cx = cx + 1
                if i < #keyList then
                    pw(dy, cx, " ", dimFg, popBg); cx = cx + 1
                end
            end
            if cx <= POP_W - 1 then
                pw(dy, cx, string.rep(" ", POP_W - 1 - cx + 1), dimFg, popBg)
            end
            pw(dy, POP_W, "|", bdrFg, popBg)
        end

        pw(1, 1, border, bdrFg, popBg)
        pw(2, 1, "|", bdrFg, popBg)
        pw(2, 2, rpad(string.format("  CELL EDITOR -- CH%d  Row %02d", ch, row), inner), titFg, titBg)
        pw(2, POP_W, "|", bdrFg, popBg)
        pw(3, 1, border, bdrFg, popBg)

        local fieldLabels = {"NOTE  ", "INST  ", "VOL   "}
        for i = 1, 3 do
            local dy    = 3 + i
            local isAct = (eField == i)
            local fBg   = isAct and actBg or popBg
            local arrow = isAct and ">" or " "

            pw(dy, 1, "|", bdrFg, popBg)
            pw(dy, 2, " " .. arrow .. " " .. fieldLabels[i], isAct and hiHint or dimFg, fBg)
            local vx = 11

            if i == 1 then
                local nBg = IS_COLOR and colors.yellow or colors.white
                pw(dy, vx, " " .. pitchName(ePitch, eInst) .. " ", colors.black, nBg)
                pw(dy, vx + 5, string.format(" Oct%d", ed.baseOctave), isAct and actFg or dimFg, fBg)
                local hint = isAct and "   ^/v=pitch  ,/.=oct" or ""
                pw(dy, vx + 10, rpad(hint, 21), isAct and hiHint or dimFg, fBg)
            elseif i == 2 then
                local d = instOf(eInst)
                pw(dy, vx, rpad(d.name, 15), isAct and actFg or COL.inst, fBg)
                pw(dy, vx + 15, string.format(" %02d", eInst), dimFg, fBg)
                local kindTxt = d.kind == "hold" and " held" or d.kind == "long" and " long" or " strike"
                local hint = isAct and ("  " .. kindTxt) or ""
                pw(dy, vx + 18, rpad(hint, 13), isAct and hiHint or dimFg, fBg)
            else
                drawVolBar(PX + vx - 1, PY + dy - 1, eVol, fBg)
                pw(dy, vx + 9, string.format("  %d/9", eVol), isAct and actFg or COL.vol, fBg)
                local hint = isAct and "  ^/v  0-9" or ""
                pw(dy, vx + 14, rpad(hint, 17), isAct and hiHint or dimFg, fBg)
            end
            pw(dy, POP_W, "|", bdrFg, popBg)
        end

        pw(7, 1, border, bdrFg, popBg)
        kbdRow(8, ZKEYS,  0)
        kbdRow(9, QKEYS, 12)
        pw(10, 1, "|", bdrFg, popBg)
        pw(10, 2, rpad(" Tab=field ENTER=ok DEL=clear Bksp=back", inner), hiHint, popBg)
        pw(10, POP_W, "|", bdrFg, popBg)
        term.setCursorPos(PX, PY + POP_H)
        setColor(bdrFg, popBg)
        term.write(border)
    end

    drawPop()

    while true do
        local ev, p1 = os.pullEvent()

        if ev == "key" then
            if p1 == keys.enter then
                putCellAt(ch, row, { pitch = ePitch, inst = eInst, vol = eVol })
                ed.instSel = eInst; ed.volSel = eVol
                setStatus(string.format("Set  CH%d  Row%02d  %s  %s  Vol:%d",
                    ch, row, pitchName(ePitch, eInst), instOf(eInst).name, eVol))
                break
            elseif p1 == keys.delete then
                clearCellAt(ch, row); setStatus("Cell cleared"); break
            elseif p1 == keys.backspace then
                break
            elseif p1 == keys.tab then
                eField = eField % 3 + 1
            elseif p1 == keys.up then
                if     eField == 1 then ePitch = math.min(24, ePitch + 1); preview()
                elseif eField == 2 then eInst  = math.min(#INST, eInst + 1); preview()
                elseif eField == 3 then eVol   = math.min(9, eVol + 1)
                end
            elseif p1 == keys.down then
                if     eField == 1 then ePitch = math.max(0, ePitch - 1); preview()
                elseif eField == 2 then eInst  = math.max(1, eInst - 1); preview()
                elseif eField == 3 then eVol   = math.max(0, eVol - 1)
                end
            elseif p1 == keys.comma and eField == 1 then
                ed.baseOctave = math.max(2, ed.baseOctave - 1)
                ePitch = pitchToOctave(ePitch, eInst); preview()
            elseif p1 == keys.period and eField == 1 then
                ed.baseOctave = math.min(6, ed.baseOctave + 1)
                ePitch = pitchToOctave(ePitch, eInst); preview()
            end

        elseif ev == "char" then
            if eField == 1 then
                local pitch = charToPitch(p1, eInst)
                if pitch then ePitch = pitch; preview() end
            elseif eField == 2 then
                local n = instFromChar(p1)
                if n and INST[n] then eInst = n; preview() end
            elseif eField == 3 then
                local num = tonumber(p1)
                if num ~= nil then eVol = num end
            end
        end

        drawPop()
    end

    stopPreview()
    redraw()
end

-- ============================================================
-- FILE I/O
-- ============================================================

local function saveSong(filename)
    local f = fs.open(filename, "w")
    if not f then
        local dir = filename:match("^(.*)/[^/]+$") or "/"
        if dir ~= "" and not fs.exists(dir) then
            setStatus("ERROR: Dir not found. Try: /" .. filename:match("[^/]+$"))
        else
            setStatus("ERROR: Cannot write here. Try: /" .. filename:match("[^/]+$"))
        end
        return false
    end
    f.write(textutils.serialise({ version = VERSION, song = song }))
    f.close(); ed.filename = filename; ed.modified = false
    setStatus("Saved: " .. filename); return true
end

local function loadSong(filename)
    if not fs.exists(filename) then setStatus("ERROR: Not found: " .. filename); return false end
    local f = fs.open(filename, "r")
    if not f then setStatus("ERROR: Cannot open " .. filename); return false end
    local raw = f.readAll(); f.close()
    local ok, data = pcall(textutils.unserialise, raw)
    if not ok or type(data) ~= "table" or not data.song then
        setStatus("ERROR: Bad file format"); return false
    end
    song = normaliseSong(data.song)
    ed.curPat = 1; ed.curOrderPos = 1; ed.curRow = 1
    ed.curCh  = 1; ed.chOff = 0; ed.scrollRow = 1; ed.filename = filename
    ed.modified = false; setStatus("Loaded: " .. filename)
    return true
end

-- ============================================================
-- PLAYBACK ENGINE
-- ============================================================

-- tick at which row number g (counted from the start of playback) begins
local function rowDue(g)
    return math.ceil(g * song.speed * 50 / song.tempo - 1e-9)
end

local function toggleFollow()
    ed.follow = not ed.follow
    setStatus("Follow: " .. (ed.follow and "ON" or "OFF"))
end

local function stopPlayback(msg)
    stopAllVoices()
    if ed.follow and ed.playRow > 0 and song.patterns[ed.playPat] then
        ed.curPat    = ed.playPat
        ed.curRow    = ed.playRow
        ed.scrollRow = math.max(1, ed.curRow - math.floor(VISIBLE_ROWS / 2))
    end
    local st = engine.stats
    if st.noteDrops > 0 or st.soundDrops > 0 then
        msg = string.format("%s (%d notes / %d sounds dropped)", msg, st.noteDrops, st.soundDrops)
    end
    ed.playing = false; ed.playRow = 0; ed.playMode = nil
    setStatus(msg); redraw()
end

-- mode "song": follow the song order;  "pattern": loop the current pattern
local function runPlay(mode)
    resetEngine()
    if #speakers == 0 then setStatus("ERROR: No speaker attached"); return end
    if mode == "song" and #song.order == 0 then setStatus("ERROR: Song order is empty"); return end

    local orderPos = 1
    local patIdx   = mode == "song" and song.order[1] or ed.curPat
    local row      = mode == "song" and 1 or ed.curRow
    local pat      = song.patterns[patIdx]
    if not pat then return end

    ed.playing = true; ed.playMode = mode
    ed.playOrder = orderPos; ed.playPat = patIdx; ed.playRow = row
    ed.statusMsg = ""

    local tid = os.startTimer(TICK)
    playRowCells(pat, row)
    local g = 1
    local nextRow = rowDue(g)
    redraw()

    local msg = mode == "song" and "Song ended" or "Stopped"
    while true do
        local ev, p1 = os.pullEvent()
        if ev == "timer" and p1 == tid then
            engine.tick = engine.tick + 1
            -- start the next tick first, so drawing the screen cannot delay it
            tid = os.startTimer(TICK)
            engine.noteCount = {}
            processPending()
            local changed, ended = false, false
            while engine.tick >= nextRow do
                row = row + 1
                if row > pat.rows then
                    row = 1
                    if mode == "song" then
                        orderPos = orderPos + 1
                        if orderPos > #song.order then ended = true; break end
                        patIdx = song.order[orderPos]
                        pat = song.patterns[patIdx]
                        if not pat then ended = true; break end
                    end
                end
                ed.playOrder = orderPos; ed.playPat = patIdx; ed.playRow = row
                playRowCells(pat, row)
                g = g + 1
                nextRow = rowDue(g)
                changed = true
            end
            if ended then break end
            processHolds()
            if changed then redraw() end
        elseif ev == "timer" and p1 == vuAnimTid then
            vuAnimTid = nil
        elseif ev == "key" and p1 == keys.f7 then msg = "Stopped"; break
        elseif ev == "key" and p1 == keys.f  then toggleFollow(); redraw()
        elseif ev == "key" and p1 == keys.left  then setCurCh(ed.curCh - 1); redraw()
        elseif ev == "key" and p1 == keys.right then setCurCh(ed.curCh + 1); redraw()
        elseif ev == "key" and p1 == keys.tab   then setCurCh(ed.curCh % NUM_CHANNELS + 1); redraw()
        end
    end
    stopPlayback(msg)
end

-- ============================================================
-- INSERT PATTERN POPUP
-- ============================================================

local function copyCell(cell)
    local n = {}
    for k, v in pairs(cell) do n[k] = v end
    return n
end

local function openInsertPopup()
    if #song.patterns >= MAX_PATTERNS then
        setStatus("Max patterns reached"); return
    end

    local IPW    = 38
    local IPH    = 7
    local PX     = math.floor((W - IPW) / 2) + 1
    local PY     = math.floor((H - IPH) / 2) + 1
    local inner  = IPW - 2

    local popBg  = IS_COLOR and colors.gray      or colors.black
    local bdrFg  = colors.white
    local titBg  = IS_COLOR and colors.blue      or colors.black
    local titFg  = colors.white
    local actBg  = IS_COLOR and colors.blue      or colors.gray
    local actFg  = colors.white
    local dimFg  = IS_COLOR and colors.lightGray or colors.gray
    local hiHint = IS_COLOR and colors.yellow    or colors.white

    local sel = 1

    local function pw(dy, dx, text, fg, bg)
        term.setCursorPos(PX + dx - 1, PY + dy - 1)
        setColor(fg, bg); term.write(text)
    end

    local function drawPop()
        local border = "+" .. string.rep("-", inner) .. "+"
        pw(1, 1, border, bdrFg, popBg)
        pw(2, 1, "|",    bdrFg, popBg)
        pw(2, 2, rpad("  INSERT PATTERN", inner), titFg, titBg)
        pw(2, IPW, "|", bdrFg, popBg)
        pw(3, 1, border, bdrFg, popBg)
        local opts = { "Empty pattern", "Clone from existing" }
        for i = 1, 2 do
            local dy    = 3 + i
            local isAct = (sel == i)
            local fBg   = isAct and actBg or popBg
            local fFg   = isAct and actFg or dimFg
            local arrow = isAct and " > " or "   "
            pw(dy, 1, "|", bdrFg, popBg)
            pw(dy, 2, arrow .. rpad(opts[i], inner - 3), fFg, fBg)
            pw(dy, IPW, "|", bdrFg, popBg)
        end
        pw(6, 1, border, bdrFg, popBg)
        pw(7, 1, "|",    bdrFg, popBg)
        pw(7, 2, rpad("  Up/Down=select   Enter=ok   Backspace=cancel", inner), hiHint, popBg)
        pw(7, IPW, "|", bdrFg, popBg)
        term.setCursorPos(PX, PY + IPH)
        setColor(bdrFg, popBg); term.write(border)
    end

    drawPop()

    while true do
        local _, p1 = os.pullEvent("key")
        if p1 == keys.up or p1 == keys.down then
            sel = 3 - sel
        elseif p1 == keys.backspace then
            redraw(); return
        elseif p1 == keys.enter then
            if sel == 1 then
                addPattern()
                redraw(); return
            else
                redraw()
                local srcInput = promptInput(
                    string.format("Clone from pattern (1-%d)", #song.patterns), tostring(ed.curPat))
                if not srcInput then redraw(); return end
                local srcIdx = math.floor(tonumber(srcInput) or 0)
                if srcIdx < 1 or srcIdx > #song.patterns then
                    setStatus("Invalid pattern number"); redraw(); return
                end
                local chInput = promptInput(
                    string.format("Channels to copy (e.g. 134 or * for all, max %d)", NUM_CHANNELS), "*")
                if not chInput then redraw(); return end
                local selectedChs = {}
                if chInput == "*" then
                    for ch = 1, NUM_CHANNELS do selectedChs[#selectedChs + 1] = ch end
                else
                    local seen = {}
                    for digit in chInput:gmatch("%d") do
                        local n = tonumber(digit)
                        if n and n >= 1 and n <= NUM_CHANNELS and not seen[n] then
                            seen[n] = true
                            selectedChs[#selectedChs + 1] = n
                        end
                    end
                end
                if #selectedChs == 0 then
                    setStatus("No valid channels specified"); redraw(); return
                end
                local src    = song.patterns[srcIdx]
                local newPat = newPattern(src.rows)
                for _, ch in ipairs(selectedChs) do
                    if src.data[ch] then
                        for r, cell in pairs(src.data[ch]) do
                            newPat.data[ch][r] = copyCell(cell)
                        end
                    end
                end
                table.insert(song.patterns, newPat)
                ed.curPat = #song.patterns; ed.curRow = 1; ed.scrollRow = 1; ed.modified = true
                local chStr = ""
                for _, ch in ipairs(selectedChs) do chStr = chStr .. ch end
                setStatus(string.format("Cloned Pat%02d  CH:%s  -> Pat%02d", srcIdx, chStr, ed.curPat))
                redraw(); return
            end
        end
        drawPop()
    end
end

-- ============================================================
-- KEY HANDLER: PATTERN EDITOR
-- ============================================================

local function handlePatternKey(key)
    local pat = song.patterns[ed.curPat]

    if     key == keys.up       then moveRow(-1)
    elseif key == keys.down     then moveRow(1)
    elseif key == keys.left     then setCurCh(ed.curCh - 1)
    elseif key == keys.right    then setCurCh(ed.curCh + 1)
    elseif key == keys.tab      then setCurCh(ed.curCh % NUM_CHANNELS + 1)
    elseif key == keys.pageUp   then moveRow(-16)
    elseif key == keys.pageDown then moveRow(16)
    elseif key == keys.home     then ed.curRow = 1
    elseif key == keys["end"]   then if pat then ed.curRow = pat.rows end

    elseif key == keys.enter  then return "edit_cell"
    elseif key == keys.delete then
        clearCellAt(ed.curCh, ed.curRow); moveRow(1)
    elseif key == keys.o then
        putCellAt(ed.curCh, ed.curRow, { off = true })
        setStatus(string.format("Note-off  CH%d  Row%02d", ed.curCh, ed.curRow))
        moveRow(1)
    elseif key == keys.space  then
        local cell = getCellAt(ed.curCh, ed.curRow)
        if cell and not cell.off then
            previewCell(ed.curCh, cell.pitch, cell.inst, cell.vol)
            setStatus(string.format("Preview: %s  %s  Vol:%d",
                pitchName(cell.pitch, cell.inst), instOf(cell.inst).name, cell.vol))
        else
            stopPreview()
        end

    elseif key == keys.f11   then changePattern(-1)
    elseif key == keys.f12   then changePattern(1)
    elseif key == keys.insert then return "insert_pattern"

    elseif key == keys.f1 then song.tempo=math.max(20,  song.tempo-5); ed.modified=true; setStatus("Tempo: "..song.tempo)
    elseif key == keys.f2 then song.tempo=math.min(300, song.tempo+5); ed.modified=true; setStatus("Tempo: "..song.tempo)
    elseif key == keys.f3 then song.speed=math.max(1,   song.speed-1); ed.modified=true; setStatus("Speed: "..song.speed)
    elseif key == keys.f4 then song.speed=math.min(16,  song.speed+1); ed.modified=true; setStatus("Speed: "..song.speed)

    elseif key == keys.f5 then return "song_play"
    elseif key == keys.f6 then return "pat_play"
    elseif key == keys.f7 then stopPreview(); return "stop"

    elseif key == keys.f8 then return "save"
    elseif key == keys.f9 then return "load"

    elseif key == keys.f10 then ed.view = "order"
    elseif key == keys.h then ed.hintPage = 1 - ed.hintPage
    elseif key == keys.f then toggleFollow()
    elseif key == keys.l then return "set_rows"
    end

    return nil
end

-- ============================================================
-- KEY HANDLER: SONG ORDER
-- ============================================================

local function handleOrderKey(key)
    if     key == keys.up    then ed.curOrderPos = math.max(1, ed.curOrderPos - 1)
    elseif key == keys.down  then ed.curOrderPos = math.min(#song.order, ed.curOrderPos + 1)
    elseif key == keys.left  then
        if song.order[ed.curOrderPos] then
            song.order[ed.curOrderPos] = math.max(1, song.order[ed.curOrderPos] - 1)
            ed.modified = true
        end
    elseif key == keys.right then
        if song.order[ed.curOrderPos] then
            song.order[ed.curOrderPos] = math.min(#song.patterns, song.order[ed.curOrderPos] + 1)
            ed.modified = true
        end
    elseif key == keys.insert then
        local pat = song.order[ed.curOrderPos] or 1
        table.insert(song.order, ed.curOrderPos + 1, pat)
        ed.curOrderPos = ed.curOrderPos + 1; ed.modified = true
        setStatus("Inserted entry")
    elseif key == keys.delete then
        if #song.order > 1 then
            table.remove(song.order, ed.curOrderPos)
            ed.curOrderPos = math.min(ed.curOrderPos, #song.order)
            ed.modified = true; setStatus("Removed entry")
        else
            setStatus("Cannot remove last entry")
        end
    elseif key == keys.enter then
        ed.curPat = song.order[ed.curOrderPos] or 1; ed.view = "pattern"
    elseif key == keys.f10 or key == keys.backspace then
        ed.view = "pattern"
    elseif key == keys.f5 then
        ed.view = "pattern"; return "song_play"
    end
    return nil
end

-- ============================================================
-- MAIN LOOP
-- ============================================================

local function main()
    term.setBackgroundColor(COL.bg); term.clear(); term.setCursorBlink(false)

    if #speakers == 0 then
        setStatus("No speaker: attach one, restart")
    else
        setStatus(string.format("Ready. %d speaker(s). / = help", #speakers))
    end

    redraw()

    while true do
        if ed.statusMsg ~= "" and os.clock() > ed.statusUntil then
            ed.statusMsg = ""
        end

        local ev, p1 = os.pullEvent()
        local action = nil
        local skip = false

        if ev == "timer" and p1 == vuAnimTid then
            vuAnimTid = nil
            for ch = 1, NUM_CHANNELS do
                if getVULevel(ch) > 0 then kickVUAnim(); break end
            end
            redraw(); skip = true
        end

        if not skip then
            if ev == "key" then
                if     ed.view == "pattern" then action = handlePatternKey(p1)
                elseif ed.view == "order"   then action = handleOrderKey(p1)
                elseif ed.view == "help"    then
                    if ed.helpPage < #HELP then ed.helpPage = ed.helpPage + 1
                    else ed.view = "pattern" end
                end
            elseif ev == "char" then
                if ed.view == "pattern" and p1 == "/" then ed.view = "help"; ed.helpPage = 1 end
            end

            if     action == "edit_cell"  then openCellEditor(ed.curCh, ed.curRow)
            elseif action == "song_play"  then runPlay("song")
            elseif action == "pat_play"   then runPlay("pattern")
            elseif action == "stop"       then ed.playing=false; ed.playRow=0; setStatus("Stopped")
            elseif action == "save" then
                local def  = ed.filename or (song.name .. ".prism")
                local name = promptInput("Save as", def)
                if name then
                    if not name:find("%.") then name = name .. ".prism" end
                    saveSong(name)
                end
            elseif action == "load" then
                local name = promptInput("Load file", ed.filename or "")
                if name then loadSong(name) end
            elseif action == "insert_pattern" then openInsertPopup()
            elseif action == "set_rows" then
                local cur = song.patterns[ed.curPat]
                local def = tostring(cur and cur.rows or DEFAULT_ROWS)
                local input = promptInput(string.format("Rows for ALL patterns (1-%d)", MAX_ROWS), def)
                if input then
                    local n = math.floor(tonumber(input) or 0)
                    if n >= 1 and n <= MAX_ROWS then
                        for _, p in ipairs(song.patterns) do p.rows = n end
                        clampRow()
                        ed.modified = true
                        setStatus(string.format("All patterns: %d rows", n))
                    else
                        setStatus(string.format("Invalid - enter 1 to %d", MAX_ROWS))
                    end
                end
            end

            redraw()
        end
    end
end

-- ============================================================
-- ENTRY POINT
-- ============================================================

local ok, err = pcall(main)
stopAllVoices()
if not ok then
    term.setBackgroundColor(colors.black); term.setTextColor(colors.red)
    term.clear(); term.setCursorPos(1, 1)
    print("PRISM TRACKER - FATAL ERROR")
    print(tostring(err))
    print(); print("Press any key to exit.")
    os.pullEvent("key")
    term.setBackgroundColor(colors.black); term.setTextColor(colors.white)
    term.clear(); term.setCursorPos(1, 1)
end
