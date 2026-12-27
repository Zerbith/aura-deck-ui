-- Deck UI, Teil 4: Schnellzauber (aus dem Mod "Schnellzauber" uebernommen; den bitte entfernen).
--
-- Belegen: im Zauber- oder Item-Reiter des Deck-UI-Menues (oder im Menue des Spiels) einen Zauber
--          oder ein Item (Heiltrank, SP-Trank ...) mit
--          dem Steuerkreuz markieren und L2 + Taste druecken.
-- Wirken:  ausserhalb des Menues L2 + Taste: der Zauber geht sofort los, ohne Menue
--          (input.use_skill). Angriffszauber auf Kites Ziel oder den naechsten Gegner,
--          Gruppenzauber auf Bewusstlose zuerst, dann auf wen am wenigsten HP hat.
-- L2 / R2 + Steuerkreuz und + A/B/X/Y liest Aura direkt vom Controller (input.bind_pad); die
-- Steam-Steuerung braucht nichts dafuer. Der Ziffernblock geht weiterhin (Tastatur, alte
-- Steam-Ebenen). Die Belegung gehoert zum Charakter (savedata).

settings.default{ pad_chords = true, tap_l2 = true, tap_r2 = true, show_list = true, smart_heal = true, bar_mode = 2, bar_y = 0.86, bar_size = 1.0, r2_bar = 2, bar_swap = true }
-- 0.8.0: die Leiste sitzt tiefer; eine selbst eingestellte Hoehe bleibt.
if settings.bar_layout ~= 2 then
  if math.abs(settings.bar_y - 0.70) < 0.001 then settings.bar_y = 0.86 end
  settings.bar_layout = 2
end
-- bar_swap: eine Leiste, die mit der gehaltenen Taste wechselt (L2 / R2, wie in FF14); sonst r2_bar
-- r2_bar: 1 immer zeigen, 2 nur wenn etwas darauf liegt, 3 nie
-- bar_mode: 1 immer, 2 in Feldern und Dungeons, 3 nur im Kampf, 4 aus

local flash = {}        -- Platz -> ui.time() des letzten Wirkens (fuer das Aufleuchten)
local in_battle = false

local SLOTS = {
  { id = "s1", label = "L2 + Hoch",   key = "Keypad 1" },
  { id = "s2", label = "L2 + Rechts", key = "Keypad 2" },
  { id = "s3", label = "L2 + Runter", key = "Keypad 3" },
  { id = "s4", label = "L2 + Links",  key = "Keypad 4" },
  { id = "s5", label = "L2 + A",      key = "Keypad 5" },
  { id = "s6", label = "L2 + B",      key = "Keypad 6" },
  { id = "s7", label = "L2 + X",      key = "Keypad 7" },
  { id = "s8", label = "L2 + Y",      key = "Keypad 8" },
  -- R2: die uebrigen Tasten des Ziffernblocks
  { id = "s9",  label = "R2 + Hoch",   key = "Keypad 9" },
  { id = "s10", label = "R2 + Rechts", key = "Keypad 0" },
  { id = "s11", label = "R2 + Runter", key = "Keypad ." },
  { id = "s12", label = "R2 + Links",  key = "Keypad +" },
  { id = "s13", label = "R2 + A",      key = "Keypad -" },
  { id = "s14", label = "R2 + B",      key = "Keypad *" },
  { id = "s15", label = "R2 + X",      key = "Keypad /" },
  { id = "s16", label = "R2 + Y",      key = "Keypad Enter" },
}
-- Dieselben Plaetze am Controller, in der Reihenfolge von SLOTS (cross = A, circle = B ...).
local PAD_BUTTONS = { "up", "right", "down", "left", "cross", "circle", "square", "triangle" }
local INDEX = {}
for i, s in ipairs(SLOTS) do
  INDEX[s.id] = i
  INDEX["pad" .. i] = i
  input.bind(s.id, "Deck UI Schnellzauber: " .. s.label, s.key)
end

local note, note_at, note_bad = nil, 0, false
local function say(text, bad)
  note, note_at, note_bad = text, ui.time(), bad or false
end

local function slots()
  savedata.slots = savedata.slots or {}
  return savedata.slots
end

-- Kites Skill mit dieser id, wie er ihn gerade hat (name, sp_cost, usable), oder nil.
local function kite_skill(id)
  local p = game.player
  for _, sk in ipairs((p and p.skills) or {}) do
    if sk.id == id then return sk end
  end
  return nil
end

local infos = {}
local function info_of(id)
  if infos[id] == nil then infos[id] = game.skill_info(id) or false end
  return infos[id] or nil
end

-- Eine Belegung ist eine Zahl (ein Zauber, seine id) oder "i:<Kategorie>:<id>" (ein Item).
local function item_value(cat, id) return ("i:%d:%d"):format(cat, id) end
local function parse_item(v)
  if type(v) ~= "string" then return nil end
  local c, i = v:match("^i:(%d+):(%d+)$")
  if c then return tonumber(c), tonumber(i) end
  return nil
end

-- Kites Item dieser Art, wie er es gerade hat (name, count, usable), oder nil.
local function kite_item(cat, id)
  for _, it in ipairs(game.items or {}) do
    if it.category == cat and it.id == id then return it end
  end
  return nil
end

local item_infos = {}
local function item_info(cat, id)
  local k = cat * 100000 + id
  if item_infos[k] == nil then item_infos[k] = game.item_info(cat, id) or false end
  return item_infos[k] or nil
end

-- Was auf einer Belegung liegt, wie es jetzt ist: { name, note, usable, have } oder nil (frei).
-- have = false: der Charakter hat es (gerade) nicht.
local function entry(v)
  if v == nil then return nil end
  local cat, id = parse_item(v)
  local icon = DECK.skill_icon(v)
  if cat then icon = DECK.item_icon(cat, id) end
  if cat then
    local it = kite_item(cat, id)
    if it then return { icon = icon, name = it.name, note = "x" .. tostring(it.count or 1), usable = it.usable, have = true } end
    local info = item_info(cat, id)
    return { icon = icon, name = info and info.name or "Item", note = "x0", usable = false, have = false }
  end
  local sk = kite_skill(v)
  if not sk then return { name = "?", note = "", usable = false, have = false } end
  return { icon = icon, name = sk.name, note = (sk.sp_cost or 0) > 0 and tostring(sk.sp_cost) or "", usable = sk.usable, have = true }
end

-- Das Element dessen, was auf einer Belegung liegt (Zauber oder Schriftrolle), oder nil.
local function element_of(v)
  if v == nil then return nil end
  local cat, id = parse_item(v)
  local info
  if cat then
    local it = item_info(cat, id)
    info = it and it.skill and info_of(it.skill)
  else info = info_of(v) end
  return info and info.target == "enemy" and info.element or nil
end

-- Fuer das Deck-UI-Menue (50_menu.lua): Belegung lesen, Zeilen kennzeichnen.
DECK.qc = { SLOTS = SLOTS, slots = slots, kite_skill = kite_skill, item_value = item_value }
-- Das Menue setzt fuer die markierte Zeile DECK.focus = { value = <Belegung>, name = ..., t = ui.time() }.

-- Steht ein Menue gerade auf einem Zauber oder Item? Dann { value, name }, sonst nil.
local function marked()
  local f = DECK.focus
  if f and ui.time() - f.t < 0.25 then return f end
  local m = menu.current()
  if not (m and m.id == "personal") then return nil end
  local o = menu.options()
  if not (o and o.items and o.selected and o.selected > 0) then
    local it = m.page == "items" and DECK.help_item(game.items)
    if it and it.category >= 10 and it.category <= 13 then
      return { value = item_value(it.category, it.id), name = it.name }
    end
    return nil
  end
  local row = o.items[o.selected]
  if not row then return nil end
  local label = tostring(row.label or "")
  -- Den Zeilentext zuordnen: genau gleich, sonst der laengste Name, mit dem er beginnt.
  local best, best_len
  local function try(name, value)
    if not name then return end
    if label == name then best, best_len = { value = value, name = name }, 1e9 return end
    if label:sub(1, #name) == name and (not best_len or #name > best_len) then
      best, best_len = { value = value, name = name }, #name
    end
  end
  if row.type then -- (Skill-Listen haben "type")
    for _, sk in ipairs((game.player and game.player.skills) or {}) do try(sk.name, sk.id) end
  elseif m.page == "items" then
    for _, it in ipairs(game.items or {}) do
      if it.category >= 10 and it.category <= 13 then try(it.name, item_value(it.category, it.id)) end
    end
  end
  return best
end

-- Belebt dieser Zauber / dieses Item Besiegte wieder? (Rip Maen und Verwandte, Auferstehung)
local function revives(info)
  if not info then return false end
  local t = tostring(info.name or "") .. " " .. table.concat(info.description or {}, " ")
  return t:find("^Rip ") ~= nil or t:find("[Aa]ufersteh") ~= nil or t:find("[Bb]eleb") ~= nil or t:find("[Ee]rweck") ~= nil
    or t:find("[Rr]eviv") ~= nil or t:find("[Rr]esurrect") ~= nil
end

-- Ziel fuer einen Gruppenzauber: beim Wiederbeleben ein Besiegter, sonst von den Lebenden, wer die
-- wenigsten HP in Prozent hat (heilen hilft Besiegten nicht).
local function party_target(revive)
  local best, best_score
  for _, c in ipairs(game.party or {}) do
    local dead = c.dead and true or false
    if dead == revive then
      local score = c.hp / math.max(1, c.hp_max)
      if not best or score < best_score then best, best_score = c, score end
    end
  end
  return best
end

-- Warum ein Zauber oder Item gerade nicht geht, soweit man es sieht (sonst allgemein).
local function why_not(cost, info, kind)
  local p = game.player
  if p and cost and p.sp and p.sp < cost then return "zu wenig SP" end
  if kind == "data_drain" then return "erst den Schutz eines Gegners brechen" end
  if info and info.target == "enemy" then return "kein Gegner in Reichweite" end
  if info and revives(info) then
    for _, c in ipairs(game.party or {}) do if c.dead then return "geht gerade nicht" end end
    return "niemand ist bewusstlos"
  end
  return "geht gerade nicht"
end

local function use_item(i, cat, id)
  local it = kite_item(cat, id)
  local info = item_info(cat, id)
  local name = (it and it.name) or (info and info.name) or "Item"
  if not it then say(name .. ": keins mehr dabei", true) return end
  if not it.usable then say(name .. ": " .. why_not(nil, info), true) return end
  local key
  local sk = info and info.skill and info_of(info.skill)
  if settings.smart_heal and sk and sk.target == "party" and #(game.party or {}) > 1 then
    local t = party_target(revives(info) or revives(sk))
    key = t and t.key
  end
  local ok, why = input.use_item(cat, id, key)
  if ok then
    flash[i] = ui.time()
    if settings.bar_mode == 4 then say(name) end
  else
    say(name .. ": " .. tostring(why or "geht gerade nicht"), true)
  end
end

local function cast(i)
  local id = slots()[i]
  if not id then
    say(SLOTS[i].label .. " ist frei: einen Zauber oder ein Item markieren und die Taste drücken", true)
    return
  end
  local cat, iid = parse_item(id)
  if cat then return use_item(i, cat, iid) end
  local sk = kite_skill(id)
  if not sk then say(SLOTS[i].label .. ": diesen Zauber hat der Charakter nicht", true) return end
  if not sk.usable then say(sk.name .. ": " .. why_not(sk.sp_cost, info_of(id), sk.kind), true) return end
  local key
  local info = info_of(id)
  if settings.smart_heal and info and info.target == "party" and #(game.party or {}) > 1 then
    local t = party_target(revives(info))
    key = t and t.key
  end
  local ok, why = input.use_skill(id, key)
  if ok then
    flash[i] = ui.time()
    if settings.bar_mode == 4 then say(sk.name) end -- (ohne Leiste: die Meldung zeigt, was gewirkt wurde)
  else
    say(sk.name .. ": " .. tostring(why or "geht gerade nicht"), true)
  end
end

local function assign(i, m)
  local s = slots()
  -- Etwas liegt nur auf einer Taste: von der alten nehmen.
  for j = 1, #SLOTS do if s[j] == m.value then s[j] = nil end end
  s[i] = m.value
  say(m.name .. " liegt jetzt auf " .. SLOTS[i].label)
end

-- Fuer die Belegung im Menue ohne L2-Tasten (50_menu.lua, Reiter Zauber).
DECK.qc.entry = entry
DECK.qc.assign = assign
DECK.qc.clear = function(i)
  local s = slots()
  s[i] = nil
  say(SLOTS[i].label .. " ist jetzt frei")
end

on("hotkey", function(hid)
  local i = INDEX[hid]
  if not i then return end
  local m = marked()
  if m then assign(i, m)
  elseif DECK.menu_active then say("Erst im Reiter Zauber oder Items etwas markieren", true)
  else cast(i) end
end)

-- Jedes Bild neu anmelden, solange die Tasten gelten: im Spiel und in unserem Charaktermenue.
-- Kurz antippen ohne zweite Taste gibt L2 / R2 beim Loslassen ans Spiel (Ego-Sicht, Kamera
-- zuruecksetzen); mit tap_l2 / tap_r2 = false tut es nichts.
local hold = {} -- seit wann L2 / R2 gehalten wird, und wann losgelassen
local function bind_pad()
  if not input.bind_pad then return end
  if settings.trigger_tap == false then -- (bis 0.13.1 ein Schalter fuer beide)
    settings.tap_l2, settings.tap_r2, settings.trigger_tap = false, false, true
  end
  if menu.current() and not DECK.menu_active then return end -- (Menues des Spiels bekommen von Aura keine Mod-Tasten)
  for i = 1, settings.pad_chords and #SLOTS or 0 do
    input.bind_pad("pad" .. i, i <= 8 and "l2" or "r2", PAD_BUTTONS[(i - 1) % 8 + 1])
  end
  -- Wer L2 / R2 laenger haelt (nur auf die Leiste schaut), will beim Loslassen keine Ego-Sicht:
  -- dann gehoert das Loslassen der Mod. Kurzes Antippen geht weiter ans Spiel.
  for _, t in ipairs{ "l2", "r2" } do
    if input.pad_held and input.pad_held(t) then hold[t] = hold[t] or ui.time()
    elseif hold[t] and not hold[t .. "_up"] then hold[t .. "_up"] = ui.time()
    elseif hold[t] and ui.time() - hold[t .. "_up"] > 0.15 then hold[t], hold[t .. "_up"] = nil, nil end
    local long = hold[t] and (hold[t .. "_up"] or ui.time()) - hold[t] > 0.3
    if not DECK.menu_active and (long and settings.pad_chords or not settings["tap_" .. t]) then input.bind_pad("tap_" .. t, t) end
  end
end

-- Aura kennt L2 / R2 nur, wenn der Trigger in seiner Steuerung (imoq_input.ini) belegt ist; unsere
-- alte Anleitung liess ihn dort loeschen. Dann sagen, was fehlt.
local function trigger_missing()
  if not (settings.pad_chords and input.bindings) then return nil end
  for _, t in ipairs{ "l2", "r2" } do
    local b = input.bindings(t)
    if b and #(b.pad or {}) == 0 then return t:upper() end
  end
  return nil
end
DECK.qc.trigger_missing = trigger_missing
-- Der Hinweis kommt nach 3 s Spiel ohne Szene, einmal je Ort, bis der Trigger wieder belegt ist.
local warned, calm_since = false, nil
on("area", function() warned, calm_since = false, nil end)

on("battle", function(started) in_battle = started end)
on("area", function() in_battle = false end)

-- ---------------------------------------------------------------- die Leiste
-- Zwei Rauten wie die Tasten: links L2 + Steuerkreuz, rechts L2 + A/B/X/Y (Xbox-Anordnung:
-- Y oben, B rechts, A unten, X links). Ein Feld: Tastensymbol, Zaubername, SP; grau, wenn der
-- Zauber gerade nicht geht; leuchtet kurz auf, wenn er gewirkt wurde.

local C = {
  text = ui.rgba(235, 240, 245, 255),
  off = ui.rgba(175, 180, 190, 255),
  dim = ui.rgba(140, 145, 155, 200), sp = ui.rgba(110, 170, 255, 255),
  glow = ui.rgba(255, 220, 120, 255), arrow = ui.rgba(220, 225, 235, 255),
  A = ui.rgba(96, 184, 72, 255), B = ui.rgba(220, 70, 60, 255),
  X = ui.rgba(60, 120, 220, 255), Y = ui.rgba(230, 190, 40, 255),
}

-- Platz -> Lage in der Raute (dx, dy) und Symbol
local LAYOUT = {
  { side = -1, dx = 0, dy = -1, arrow = "up" },
  { side = -1, dx = 1, dy = 0, arrow = "right" },
  { side = -1, dx = 0, dy = 1, arrow = "down" },
  { side = -1, dx = -1, dy = 0, arrow = "left" },
  { side = 1, dx = 0, dy = 1, face = "A" },
  { side = 1, dx = 1, dy = 0, face = "B" },
  { side = 1, dx = -1, dy = 0, face = "X" },
  { side = 1, dx = 0, dy = -1, face = "Y" },
}

local function bar_visible()
  local mode = settings.bar_mode
  if mode == 4 or not game.valid or game.paused or game.cutscene then return false end
  if menu.current() or DECK.dialog_active then return false end
  local kind = game.place and game.place.kind
  if mode == 2 then return kind == "field" or kind == "dungeon" end
  if mode == 3 then return in_battle end
  return true
end

local function draw_symbol(dl, lay, x, y, r, px)
  if lay.arrow then
    local a = lay.arrow
    if a == "up" then dl:triangle_filled(x, y - r, x + r, y + r * 0.6, x - r, y + r * 0.6, C.arrow)
    elseif a == "down" then dl:triangle_filled(x - r, y - r * 0.6, x + r, y - r * 0.6, x, y + r, C.arrow)
    elseif a == "left" then dl:triangle_filled(x - r, y, x + r * 0.6, y - r, x + r * 0.6, y + r, C.arrow)
    else dl:triangle_filled(x + r, y, x - r * 0.6, y + r, x - r * 0.6, y - r, C.arrow) end
  else
    dl:circle_filled(x, y, r * 1.3, DECK.C.bar_edge)
    dl:circle_filled(x, y, r * 1.15, C[lay.face])
    local tw, th = DECK.tsize(lay.face, px)
    DECK.text(dl, x - tw / 2, y - th / 2, C.text, lay.face, px)
  end
end

local function draw_bar(sc)
  local dl = ui.draw_list("background")
  local z = DECK.z(settings.bar_size)
  local px = DECK.px(z) * 0.9
  local cw, ch, gap = (settings.bar_swap and 134 or 118) * z + (settings.icons and 12 * z or 0), (settings.icons and 34 or 30) * z, 4 * z
  -- Nie ueber den rechten Rand: die Felder werden so breit, wie neben der Gruppenanzeige Platz ist.
  if DECK.party_right then
    cw = math.min(cw, (sc.x + sc.w - 8 * z - DECK.party_right - 8 * z - 28 * z) / 4 - gap * 0.5)
  end
  local cy = sc.y + sc.h * settings.bar_y
  -- Die linke Raute bleibt neben der Gruppenanzeige: erst ruecken die Rauten zusammen (dazwischen
  -- bleibt Platz fuer "L2"), reicht das nicht, rueckt die ganze Leiste nach rechts.
  local half = cw + gap * 0.5
  local mid = sc.x + sc.w * 0.5
  local spread = cw * 1.75
  if DECK.party_right then
    local left = DECK.party_right + 8 * z
    spread = math.max(half + 14 * z, math.min(spread, mid - half - left))
    mid = math.max(mid, left + half + spread)
  end
  local s = slots()
  local now = ui.time()
  -- R2-Leiste ueber der L2-Leiste, wenn gewuenscht (oder wenn etwas darauf liegt).
  local r2 = settings.r2_bar == 1
  if settings.r2_bar == 2 then for j = 9, 16 do if s[j] ~= nil then r2 = true end end end
  -- Wechselnde Leiste: nur die Reihe der gehaltenen Taste, ohne Taste die von L2.
  local function down(t) return input.pad_held and input.pad_held(t) or false end
  local swap = settings.bar_swap and input.pad_held ~= nil
  -- Liegt etwas bereit, wogegen der Gegner schwach ist? (30_target.lua)
  local weak = DECK.aim_weak
  local weak_col = weak and DECK.EL_COL[weak]
  local hits = {}
  for j = 1, weak and 16 or 0 do
    if element_of(s[j]) == weak then
      local en = entry(s[j])
      if en and en.usable then hits[j] = true; hits[j <= 8 and "L2" or "R2"] = true end
    end
  end
  local first, last = 1, r2 and 2 or 1
  if swap then
    first = (down("r2") and not down("l2")) and 2 or 1
    last = first
  end
  for row = first, last do
  local base = cy - (swap and 0 or row - 1) * (3 * (ch + gap) + ch * 0.6)
  local tag = row == 1 and "L2" or "R2"
  local tw, th = DECK.tsize(tag, px)
  local held = down(tag:lower())
  if swap then -- beide Tasten nennen, die gezeigte hell
    DECK.text(dl, mid - tw / 2, base - th - 1 * z, hits.L2 and weak_col or row == 1 and (held and C.glow or C.text) or C.off, "L2", px)
    DECK.text(dl, mid - tw / 2, base + 1 * z, hits.R2 and weak_col or row == 2 and C.glow or C.off, "R2", px)
  else
    DECK.text(dl, mid - tw / 2, base - th / 2, held and C.glow or C.dim, tag, px)
  end
  for li, lay in ipairs(LAYOUT) do
    local i = li + (row - 1) * 8
    local cx = mid + lay.side * spread
    -- Kreuzform: oben/unten mittig, links/rechts halb daneben auf mittlerer Hoehe.
    local x = cx + lay.dx * (cw * 0.5 + gap * 0.5) - cw / 2
    local y = base + lay.dy * (ch + gap) - ch / 2
    local sk = entry(s[i])
    local usable = sk and sk.usable
    dl:rect_filled(x, y, x + cw, y + ch, usable and DECK.C.panel or DECK.C.panel_off, 4 * z)
    if usable or held then
      dl:rect_gradient(x + 1, y + 2 * z, x + cw - 1, y + ch * 0.6, DECK.C.sheen, DECK.C.sheen, DECK.C.clear, DECK.C.clear)
    end
    local t = flash[i] and (now - flash[i]) or 99
    if t < 0.6 then
      local a = math.floor(255 * (1 - t / 0.6))
      dl:rect_filled(x, y, x + cw, y + ch, ui.rgba(255, 220, 120, a // 3), 4 * z)
      dl:rect(x, y, x + cw, y + ch, ui.rgba(255, 220, 120, a), 4 * z, 2.5 * z)
    elseif hits[i] then -- (trifft die Schwaeche: Rand in der Farbe des Elements, pulsierend)
      local p = 0.5 + 0.5 * math.sin(now * 5)
      dl:rect(x - z, y - z, x + cw + z, y + ch + z, weak_col, 5 * z, (2 + 1.5 * p) * z)
    elseif held then -- (Trigger gehalten: diese Reihe ist gemeint)
      dl:rect(x, y, x + cw, y + ch, DECK.C.accent, 4 * z, 1.5 * z)
    else
      dl:rect(x, y, x + cw, y + ch, DECK.C.panel_edge, 4 * z, 1)
    end
    local r = 7 * z
    local tx = x + 12 * z + 2 * r
    if sk and sk.icon then -- Symbol links, die Taste als Marke in seiner Ecke
      local is = ch - 6 * z
      DECK.draw_icon(dl, sk.icon, x + 3 * z, y + 3 * z, is, not usable)
      local bx, by = x + 5 * z, y + 4 * z
      if lay.arrow then dl:circle_filled(bx, by, 7.5 * z, DECK.C.bar_edge) end
      draw_symbol(dl, lay, bx, by, (lay.arrow and 4.5 or 6) * z, px * 0.75)
      tx = x + is + 7 * z
    else
      draw_symbol(dl, lay, x + 6 * z + r, y + ch / 2, r, px * 0.85)
    end
    if sk then
      local sp = sk.note or ""
      local spw = DECK.tsize(sp, px)
      -- Passt der Name nicht, erst etwas kleiner schreiben, dann abkuerzen.
      local room = x + cw - tx - spw - 8 * z
      local npx = px * math.max(0.82, math.min(1, room / math.max(1, (DECK.tsize(sk.name, px)))))
      local name = DECK.fit(sk.name, room, npx)
      local _, nh = DECK.tsize(name, npx)
      local _, th = DECK.tsize("Ag", px)
      DECK.text(dl, tx, y + (ch - nh) / 2, usable and C.text or C.dim, name, npx)
      if sp ~= "" then DECK.text(dl, x + cw - spw - 5 * z, y + (ch - th) / 2, usable and (parse_item(s[i]) and C.text or C.sp) or C.dim, sp, px) end
    else
      local _, th = DECK.tsize("-", px)
      DECK.text(dl, tx, y + (ch - th) / 2, C.dim, "-", px)
    end
  end
  end -- (Reihe)
end

-- Die Belegung, solange das Charaktermenue offen ist; dazu kurz die letzte Meldung.
local function draw_list(sc)
  local k = DECK.z()
  ui.set_next_window_pos(sc.x + sc.w - 12 * k, sc.y + 12 * k, "always", 1, 0)
  if DECK.begin_window("Schnellzauber Belegung", { no_title = true, auto_resize = true, no_inputs = true, no_saved = true }, k) then
    ui.text_colored(DECK.C.accent, "Schnellzauber")
    ui.text_disabled("Belegen im Deck-Menü: Zauber, Items")
    ui.separator()
    local s = slots()
    for i, slot in ipairs(SLOTS) do
      local sk = entry(s[i])
      if sk then DECK.icon_before(sk.icon) end
      if sk then ui.text(slot.label .. ":  " .. sk.name .. (parse_item(s[i]) and ("  (" .. sk.note .. ")") or "")) else ui.text_disabled(slot.label .. ":  -") end
    end
  end
  DECK.end_window()
end

on("frame", function()
  if not game.player then return end
  bind_pad()
  local calm = DECK.playing() and not game.dialog and not menu.current()
  calm_since = calm and (calm_since or ui.time()) or nil
  if not warned and calm and ui.time() - calm_since > 3 then
    warned = true
    local t = trigger_missing()
    if t then say("L2 / R2 fehlen in Auras Steuerung (Overlay > Spiel > Controller)", true) end
  end
  local sc = game.screen
  local m = menu.current()
  if settings.show_list and m and m.id == "personal" and (m.page == "skills" or m.page == "items")
    and not (game.dialog and game.dialog.kind == "notice") and not DECK.menu_active then draw_list(sc) end
  if bar_visible() then draw_bar(sc) end
  -- Meldungen gehen an die gemeinsamen kurzen Meldungen (60_toasts.lua).
  if note then
    DECK.toast(note, note_bad and DECK.C.bad or DECK.C.text, true)
    note = nil
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Schnellzauber")
  local c, v = ui.checkbox("Belegung anzeigen, solange das Charaktermenü offen ist", settings.show_list)
  if c then settings.show_list = v end
  c, v = ui.checkbox("Gruppenzauber automatisch auf wen am meisten Hilfe braucht", settings.smart_heal)
  if c then settings.smart_heal = v end
  if not settings.smart_heal then ui.text_wrapped("Gruppenzauber gehen dann auf das Ziel des Spiels (Kite oder das mit Strg+F1-F3 gewählte Mitglied).") end
  c, v = ui.checkbox("L2 / R2 + Taste direkt vom Controller##qc", settings.pad_chords)
  if c then settings.pad_chords = v end
  c, v = ui.checkbox("L2 kurz antippen: Ego-Sicht##qc", settings.tap_l2)
  if c then settings.tap_l2 = v end
  c, v = ui.checkbox("R2 kurz antippen: Kamera zurücksetzen##qc", settings.tap_r2)
  if c then settings.tap_r2 = v end
  local miss = trigger_missing()
  if miss then ui.text_colored(DECK.C.bad, miss .. " ist in Auras Steuerung nicht belegt (Overlay > Spiel > Controller)") end
  ui.separator()
  ui.text("Leiste")
  c, v = ui.combo("Leiste zeigen##qc", settings.bar_mode, { "Immer", "In Feldern und Dungeons", "Nur im Kampf", "Aus" })
  if c then settings.bar_mode = v end
  c, v = ui.slider("Höhe der Leiste##qc", settings.bar_y, 0.3, 0.95, "%.2f")
  if c then settings.bar_y = v end
  c, v = ui.slider("Größe der Leiste##qc", settings.bar_size, 0.6, 1.6, "%.2f")
  if c then settings.bar_size = v end
  c, v = ui.checkbox("Leiste wechselt mit L2 / R2 (wie in FF14)##qc", settings.bar_swap)
  if c then settings.bar_swap = v end
  if not settings.bar_swap then
  c, v = ui.combo("R2-Leiste##qc", settings.r2_bar, { "Immer zeigen", "Nur wenn etwas darauf liegt", "Nie zeigen" })
  if c then settings.r2_bar = v end
  end
  ui.separator()
  ui.text_wrapped("Am Controller: L2 oder R2 halten + Steuerkreuz oder A/B/X/Y, ohne Steam-Einrichtung. Tastatur: L2 = Ziffernblock 1-8, R2 = Ziffernblock 9, 0, Komma, +, -, *, /, Enter.")
end
