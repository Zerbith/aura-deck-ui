-- Deck UI, Teil 10: das Chaos Gate mit Gebietssuche, ganz mit dem Controller.
--
-- Statt des Gate-Menues des Spiels ein Fenster mit Reitern:
--   Gebietssuche:  aus den Woertern, die der Charakter KENNT (nichts wird freigeschaltet), alle
--                  Gebiete in einem Levelbereich und wahlweise mit einem Element; Gebiet waehlen
--                  zeigt Level, Element, Gegner (und wogegen sie schwach sind), dann "Warpen".
--   Verlauf:       die letzten Warps.
--   Story:         die Schluesselwoerter der Geschichte (mit dem Hinweis der Wortliste).
--   Server:        andere Root-Towns.
-- "Original-Gate" zeigt das Gate des Spiels (z. B. fuer Neue Schluesselwoerter und Zufall), bis es
-- geschlossen wird. Gate Hacks und Fragen des Spiels (geschuetzte Gebiete) gehen ans Spiel zurueck.
-- Gewarpt wird mit dem Warp des Spiels (die Gruppe folgt wie sonst).

settings.default{ deck_gate = true }

local G = {
  tab = "find", released = false, replacing = false, pick = nil,
  min = nil, max = nil, elements = {}, pages = {}, focus = {},
}

local ELEMENTS = DECK.ELEMENTS
local EL_DE = { Earth = "Erde", Water = "Wasser", Fire = "Feuer", Wood = "Holz", Thunder = "Donner", Darkness = "Dunkel" }
local EL_COL = DECK.EL_COL
local SERVER_DE = { [0] = "Delta", "Theta", "Lambda", "Sigma", "Omega" }
local TABS = { { "find", "Gebietssuche" }, { "recent", "Verlauf" }, { "events", "Story" }, { "towns", "Server" } }

local function col(name) return DECK.C[name] end

local function say(text, bad) DECK.toast(text, bad and col("bad") or col("good")) end

-- Levelbereich zu Beginn: um das Level der Gruppe herum.
local function default_range()
  local lo, hi
  for _, c in ipairs(game.party or {}) do
    if c.level then
      lo = math.min(lo or c.level, c.level)
      hi = math.max(hi or c.level, c.level)
    end
  end
  lo, hi = lo or 1, hi or 1
  return math.max(1, lo - 2), math.min(99, hi + 3)
end

local function triple(w) return table.concat(w, "  ") end

local function warp(words)
  local ok, why = menu.act("gate", words[1], words[2], words[3])
  -- Bei Erfolg schliesst das Gate; die Auswahl wird erst beim naechsten Oeffnen geleert.
  if not ok then say("Warp: " .. tostring(why), true) end
end

-- Einzelheiten eines Gebiets und "Warpen".
local function details(w)
  local r = G.pick
  ui.text_colored(col("accent"), triple(r.words))
  -- "Warpen" zuerst: es ist beim Oeffnen markiert.
  if DECK.row("go", ">>  Warpen", nil, nil, w) then warp(r.words) end
  if DECK.row("back", "<  Zurück", nil, nil, w) then G.pick = nil return end
  ui.separator()
  local lv = r.battle_level and ("Level " .. r.battle_level) or "Level ?"
  ui.text(lv .. "    Element:")
  ui.same_line()
  ui.text_colored(EL_COL[r.element] or col("text"), EL_DE[r.element] or r.element or "-")
  if r.story then ui.text_colored(col("gold"), "Story-Gebiet") end
  if r.protected then ui.text_colored(col("pb"), "Geschützt: das Spiel stellt erst seine Fragen (Gate Hack)") end
  if r.enemies and #r.enemies > 0 then
    DECK.learn_weak(r.enemies)
    ui.spacing()
    ui.text_colored(col("dim"), "Gegner (schwach gegen):")
    for _, e in ipairs(r.enemies) do
      ui.text("  " .. tostring(e.name or "?") .. "  Lv " .. tostring(e.level or "?"))
      if e.weak_to then
        ui.same_line()
        ui.text_colored(EL_COL[e.weak_to] or col("good"), "  " .. (EL_DE[e.weak_to] or e.weak_to))
      end
    end
  end
end

-- Ein Gebiet als Zeile.
local function area_row(id, r, w)
  local mark = (r.story and "  [Story]" or "") .. (r.protected and "  [geschützt]" or "")
  local note = (r.battle_level and ("Lv " .. r.battle_level) or "") .. "  " .. (EL_DE[r.element] or "")
  return DECK.row(id, triple(r.words) .. mark, note, EL_COL[r.element] or col("dim"), w)
end

local function page_find(w)
  if G.pick then return details(w) end
  if not G.min then G.min, G.max = default_range() end
  ui.text_colored(col("dim"), "Nur aus Wörtern, die du kennst.  A auf - / +: Level ändern")
  DECK.opt_col = 140 * DECK.z()
  local c, v = DECK.stepper("Level ab##g", G.min, 1, 99, 1)
  if c then G.min = math.min(v, G.max) end
  c, v = DECK.stepper("Level bis##g", G.max, 1, 99, 1)
  if c then G.max = math.max(v, G.min) end
  -- Elemente: keins gewaehlt = alle.
  for i, el in ipairs(ELEMENTS) do
    if i > 1 then ui.same_line() end
    local ch, on = ui.checkbox(EL_DE[el] .. "##ge" .. i, G.elements[el] or false)
    if ch then G.elements[el] = on or nil end
  end
  local els = {}
  for _, el in ipairs(ELEMENTS) do if G.elements[el] then els[#els + 1] = el end end
  ui.separator()

  local res, why = game.gate_find{ min_level = G.min, max_level = G.max, elements = #els > 0 and els or nil, limit = 200 }
  if not res then
    ui.text_disabled("  Suche geht gerade nicht (" .. tostring(why) .. ")")
    return
  end
  if res.pending then
    ui.text_disabled(("  Suche ... %d von %d"):format(res.scanned or 0, res.total or 0))
    return
  end
  local list = res.results or {}
  -- Woran die Gegner schwach sind, merkt sich die Zielanzeige (30_target.lua); einmal je Suche.
  -- (Erstes und letztes Gebiet gehoeren dazu: ein anderer Server liefert andere.)
  local a, b = list[1], list[#list]
  local query = table.concat({ G.min, G.max, #list, table.concat(els, ","), a and triple(a.words) or "", b and triple(b.words) or "" }, "|")
  if query ~= G.learned then
    G.learned = query
    for _, r in ipairs(list) do DECK.learn_weak(r.enemies) end
  end
  ui.text_colored(col("dim"), #list .. " Gebiete" .. (#list >= 200 and " (die ersten 200)" or "") .. "   A: Einzelheiten")
  DECK.paged("gatefind", list, w, function(r, i)
    if area_row("r" .. i, r, w) then G.pick = r end
  end)
end

-- Verlauf und Story: fertige Dreier; A fragt erst die Werte ab (Einzelheiten), dann Warpen.
local function triples_page(key, list, w, notes)
  if G.pick then return details(w) end
  DECK.paged(key, list, w, function(t, i)
    local words = { t[1], t[2], t[3] }
    local st = game.gate_status(words[1], words[2], words[3])
    local r = { words = words }
    if st and not st.pending then
      r.battle_level, r.element, r.story, r.protected, r.enemies = st.battle_level, st.element, st.story, st.protected, st.enemies
    end
    if area_row(key .. i, r, w) then G.pick = r end
    if notes and t.note and ui.is_item_hovered() then
      ui.push_text_wrap(w)
      ui.text_colored(col("dim"), "    " .. t.note)
      ui.pop_text_wrap()
    end
  end)
end

local function page_towns(w)
  local towns = game.gate.towns or {}
  if #towns == 0 then ui.text_disabled("  Die Geschichte hält dich gerade auf diesem Server") return end
  for i, t in ipairs(towns) do
    if DECK.row("tw" .. i, (SERVER_DE[t.server] or "?") .. ":  " .. tostring(t.name or ""), nil, nil, w) then
      local ok, why = menu.act("gate_town", t.server)
      if not ok then say("Warp: " .. tostring(why), true) end
    end
  end
end

local function window()
  local sc = game.screen
  local k = DECK.z()
  local w = 620 * k
  ui.set_next_window_pos(sc.x + sc.w * 0.5, sc.y + sc.h * 0.5, "always", 0.5, 0.5)
  ui.set_next_window_size(w + 24 * k, math.min(sc.h * 0.88, 640 * k), "always")
  -- Die Einzelheiten sind ein eigenes Fenster ohne Reiter: so ist dort gleich "Warpen" markiert.
  local pick = G.pick ~= nil
  if pick ~= G.was_pick then G.was_pick = pick; DECK.focus_reset(G.focus) end
  if DECK.begin_window(pick and "Gebiet##deck" or "Chaos Gate##deck", { focus = DECK.want_focus(G.focus), menu = true, no_title = true, no_resize = true, no_collapse = true, no_move = true, no_saved = true }, k, ui.rgba(9, 14, 24, 255)) then
    local next_tab = DECK.shoulder_tab(TABS, G.tab)
    if next_tab then G.tab, G.pick = next_tab, nil end
    ui.text_colored(col("accent"), "Chaos Gate  " .. tostring(game.gate.server_name or SERVER_DE[game.gate.server] or ""))
    if not pick then
      local hit = DECK.tab_row(TABS, G.tab, "gt")
      if hit then G.tab, G.pick = hit, nil end
    end
    ui.separator()
    if G.tab == "find" then page_find(w)
    elseif G.tab == "recent" then triples_page("gaterecent", game.gate.recent or {}, w)
    elseif G.tab == "events" then triples_page("gateevents", game.gate.events or {}, w, true)
    else page_towns(w) end
    DECK.footer_start()
    if ui.button("Original-Gate##g") then G.release_at = ui.time() end
    ui.same_line()
    if ui.button("Schließen##g") then menu.close() end
    DECK.hints{ { "A", "Wählen" }, { "B", "Zurück" }, { "L1", "" }, { "R1", "Reiter" } }
  end
  DECK.end_window()
end

on("load", function() G.replacing = false end)

-- B: von den Einzelheiten zurueck zur Liste, sonst das Gate schliessen.
on("hotkey", function(id)
  if id ~= "nav_cancel" or not G.active then return end
  if G.pick then G.pick = nil else menu.close() end
end)

on("frame", function()
  local m = menu.current()
  local open = m and m.id == "gate"
  if not open then
    G.released, G.pick, G.min, G.max = false, nil, nil, nil
    G.release_at = nil
    DECK.focus_reset(G.focus)
  end
  if DECK.handover(G.release_at) then G.released, G.release_at = true, nil end
  -- Nur die erste Seite des Gates ersetzen: Warps, Gate Hacks und Fragen sind die des Spiels.
  local want = settings.deck_gate and not G.released and (not open or m.page == "main" or m.page == nil)
  if want ~= G.replacing then
    if want then menu.replace("gate") else menu.release("gate") end
    G.replacing = want
  end
  G.active = G.replacing and open and game.valid and game.gate and true or false
  DECK.gate_active = G.active
  -- Empfohlene Level der Quests (10_quests.lua), auch am Gate des Spiels.
  if open and game.valid and (m.page == "main" or m.page == nil) then DECK.learn_levels() elseif not open then DECK.forget_asked() end
  if G.active then
    if input.navigate then input.navigate() end
    window()
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Chaos Gate")
  local c, v = ui.checkbox("Gate mit Gebietssuche statt des Gate-Menüs##dg", settings.deck_gate)
  if c then settings.deck_gate = v end
end
