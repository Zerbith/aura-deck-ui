-- Deck UI, Teil 5: das neue Charaktermenue, ganz mit dem Controller.
--
-- Die Menue-Taste oeffnet statt des Charaktermenues (Personal) des Spiels ein Fenster mit
-- Reitern: Ausruestung, Zauber, Items, Status, Quests. Das Menue des Spiels ist dabei offen,
-- aber versteckt (menu.replace): so bewegt das Steuerkreuz die Markierung in diesem Fenster,
-- A waehlt, B schliesst. Statt Fenstern in Fenstern geht es eine Ebene tiefer (Zurueck oben).
--   Ausruestung: alle 5 Plaetze auf einer Seite; Platz waehlen -> passende Teile aus der Tasche
--                mit Vergleich der Werte -> A zieht an. Fremde Gruppenmitglieder: nur Anzeige
--                (das Spiel verraet ihr Inventar nicht).
--   Zauber:      Kites Zauber; A wirkt (Gruppenzauber fragen nach dem Ziel); markieren und
--                L2 + Taste legt ihn auf die Schnellzauber-Leiste (40_quickcast.lua).
--   Items:       benutzbare Items; A benutzt (Heilitems fragen nach dem Ziel).
--   Status:      Werte, Ausruestung und EXP von Kite und der Gruppe.
--   Quests:      alle Quests; A klappt eine auf.
-- "Spielmenu" zeigt das Menue des Spiels, bis es geschlossen wird.
-- Angezeigte Texte haben Umlaute, Kommentare nicht.

settings.default{ deck_menu = true, menu_width = 600 }

local M = {
  tab = "equip", member = 1, slot = nil, pick = nil, pick_kind = nil, quest_open = nil, player = nil,
  pages = {}, released = false, replacing = false, note = nil, note_at = 0, note_bad = false,
}

local TABS = {
  { "equip", "Ausrüstung" }, { "skills", "Zauber" }, { "drain", "Data Drain" }, { "items", "Items" },
  { "status", "Status" }, { "quests", "Quests" }, { "group", "Gruppe" }, { "options", "Optionen" },
}
local SLOT_DE = { Weapon = "Waffe", Head = "Kopf", Body = "Körper", Hand = "Hände", Leg = "Beine" }
local CAT_OF_SLOT = { Head = 6, Body = 7, Hand = 8, Leg = 9 }
local KIND_DE = {
  attack = "Angriff", magic = "Magie", recovery = "Heilung", strengthen = "Stärkung",
  weaken = "Schwächung", data_drain = "Data Drain",
}
local KIND_ORDER = { recovery = 1, strengthen = 2, magic = 3, attack = 4, weaken = 5, data_drain = 6 }
local STAT_DE = {
  ["Physical attack"] = "Phys. Angriff", ["Physical defense"] = "Phys. Abwehr",
  ["Physical accuracy"] = "Phys. Treffer", ["Physical evade"] = "Phys. Ausweichen",
  ["Magical attack"] = "Mag. Angriff", ["Magical defense"] = "Mag. Abwehr",
  ["Magical accuracy"] = "Mag. Treffer", ["Magical evade"] = "Mag. Ausweichen",
  Earth = "Erde", Water = "Wasser", Fire = "Feuer", Wood = "Holz", Thunder = "Donner",
  Darkness = "Dunkel", Spirit = "Geist", Body = "Körper",
}
local function stat_de(n) return STAT_DE[n] or n end

local PER_PAGE = 8
local COL = {
  good = ui.rgba(110, 220, 120, 255), bad = ui.rgba(240, 100, 90, 255),
  accent = ui.rgba(255, 210, 110, 255), dim = ui.rgba(150, 155, 165, 255),
  text = ui.rgba(235, 240, 245, 255), tab_on = ui.rgba(60, 100, 160, 255),
  head = ui.rgba(150, 200, 255, 255),
}

-- ---------------------------------------------------------------- Helfer

local function say(text, bad) M.note, M.note_at, M.note_bad = text, ui.time(), bad or false end

local function act(ok, why, what)
  if ok then say((what or "Erledigt")) else say((what or "Das") .. ": " .. tostring(why or "geht nicht"), true) end
  return ok
end

-- menu.act mit Meldung: so geht auch der Grund einer Absage mit.
local function run(what, ...)
  local ok, why = menu.act(...)
  return act(ok, why, what)
end

local infos = {}
local function item_info(cat, id)
  local k = cat * 100000 + id
  if infos[k] == nil then infos[k] = game.item_info(cat, id) or false end
  return infos[k] or nil
end
local sinfos = {}
local function skill_info(id)
  if sinfos[id] == nil then sinfos[id] = game.skill_info(id) or false end
  return sinfos[id] or nil
end

-- Werte von neu gegen alt: { { name, diff }, ... }
local function compare(info, worn)
  local old, out, seen = {}, {}, {}
  for _, st in ipairs(worn and worn.stats or {}) do old[st.name] = st.value end
  for _, st in ipairs(info and info.stats or {}) do
    out[#out + 1] = { st.name, st.value - (old[st.name] or 0) }
    seen[st.name] = true
  end
  for _, st in ipairs(worn and worn.stats or {}) do
    if not seen[st.name] then out[#out + 1] = { st.name, -st.value } end
  end
  return out
end

-- Eine waehlbare Zeile mit Text rechts; gibt clicked, focused zurueck. "[Art]  Name" und
-- "Platz:   Name" stehen in zwei Spalten, die Art in ihrer Farbe.
local TAG_COL = {
  Heilung = ui.rgba(110, 215, 130, 255), Magie = ui.rgba(120, 175, 255, 255), Angriff = ui.rgba(255, 155, 95, 255),
  ["Stärkung"] = ui.rgba(255, 210, 110, 255), ["Schwächung"] = ui.rgba(200, 140, 240, 255),
  ["Data Drain"] = ui.rgba(120, 230, 255, 255),
}
-- icon (DECK.skill_icon / item_icon): steht ganz links; true: nur der Platz dafuer.
local function row(id, label, note, note_col, w, selected, dim, icon)
  local tag, name = label:match("^%[(.-)%]  (.*)$")
  if not tag then tag, name = label:match("^([^:]-):   (.*)$") end
  local x, y = ui.cursor_screen_pos()
  if dim then ui.push_style_color("text", COL.dim) end
  local clicked = ui.selectable(((tag or icon) and "" or label) .. "##" .. id, selected or false)
  if dim then ui.pop_style_color() end
  local focused = ui.is_item_hovered()
  local dl = (tag or icon) and ui.draw_list("window")
  if icon then
    local _, th = ui.text_size("Ag")
    local s = th + 7 * DECK.z()
    if icon ~= true then DECK.draw_icon(dl, icon, x, y - (s - th) / 2, s, dim) end
    x = x + s + 7 * DECK.z()
    if not tag then dl:text(x, y, dim and COL.dim or COL.text, label) end
  end
  if tag then
    local tw = ui.text_size("Schriftrolle   ")
    dl:text(x, y, focused and DECK.C.white or TAG_COL[tag] or DECK.C.tab_text, tag)
    dl:text(x + tw, y, dim and COL.dim or COL.text, name)
  end
  if note and note ~= "" then
    local nw = ui.text_size(note)
    ui.same_line(w - nw - 8)
    ui.text_colored(note_col or COL.dim, note)
  end
  return clicked, focused
end

-- Wie viele Zeilen ab hier bis zur Fusszeile passen, wenn darunter `below` Textzeilen frei bleiben
-- (Beschreibung des markierten Eintrags, Meldung). Passt nicht alles, geht der Platz fuer die Blaetterzeile ab.
local function rows_that_fit(n, below)
  local z = DECK.z()
  local _, wh = ui.window_size()
  local _, cy = ui.cursor_pos()
  local _, th = ui.text_size("Ag")
  local fit = math.floor((wh - th - 34 * z - cy) / (M.row_h or (th + 8 * z))) - below
  if n > fit then fit = fit - 1 end
  return math.max(PER_PAGE, fit)
end

-- Eine Liste seitenweise; draw(entry, i) zeichnet eine Zeile. Darunter die Knoepfe zum Blaettern.
-- below: so viele Textzeilen braucht der Teil unter der Liste, die Liste fuellt dann den Rest des
-- Fensters; ohne below sind es PER_PAGE Zeilen.
local function paged(key, list, w, draw, below)
  local per = below and rows_that_fit(#list, below) or PER_PAGE
  local pages = math.max(1, math.ceil(#list / per))
  local page = math.min(M.pages[key] or 1, pages)
  M.pages[key] = page
  for i = (page - 1) * per + 1, math.min(#list, page * per) do
    ui.push_id(i)
    local _, y0 = ui.cursor_pos()
    draw(list[i], i)
    if below then local _, y1 = ui.cursor_pos(); M.row_h = y1 - y0 end
    ui.pop_id()
  end
  if pages > 1 then -- (rundherum: nach der letzten Seite kommt wieder die erste, die Markierung bleibt auf dem Knopf)
    if ui.button("Nächste Seite  >##" .. key) then M.pages[key] = page % pages + 1 end
    ui.same_line()
    if ui.button("<  Vorherige##" .. key) then M.pages[key] = (page - 2) % pages + 1 end
    ui.same_line()
    ui.text_colored(COL.dim, "  Seite " .. page .. " / " .. pages)
  end
  if #list == 0 then ui.text_disabled("  (nichts)") end
end

-- Fuer andere Teile (55_gate.lua): dieselben Zeilen und Seiten.
DECK.row, DECK.paged = row, paged

local function members_row()
  local party = game.party or {}
  M.member = math.min(M.member, math.max(1, #party))
  for i, c in ipairs(party) do
    if i > 1 then ui.same_line() end
    local on = i == M.member
    if on then ui.push_style_color("button", DECK.C.tab_on) end
    ui.push_style_color("text", on and DECK.C.white or DECK.C.tab_text)
    if ui.button((c.name or "?") .. "##mem" .. i) then M.member, M.slot = i, nil end
    ui.pop_style_color()
    if on then ui.pop_style_color() end
  end
  return party[M.member]
end

local function enemy_target()
  local best
  for _, e in ipairs(game.enemies or {}) do
    if not e.dead then
      if game.target and game.target.key == e.key then return e end
      if not best or (e.distance or 0) < (best.distance or 0) then best = e end
    end
  end
  return best
end

local function detail_lines(lines)
  for _, l in ipairs(lines or {}) do if l ~= "" then ui.text_colored(COL.dim, l) end end
end

-- Werte zu zweit in einer Zeile: list = { { text, farbe }, ... } (lange Listen passen so ohne Scrollen).
local function stat_grid(id, list, w)
  if not ui.begin_table(id, 2, { sizing_fixed = true }) then return end
  ui.table_setup_column("l", w * 0.46)
  ui.table_setup_column("r", w * 0.46)
  for i = 1, #list, 2 do
    ui.table_next_row()
    for k = i, i + 1 do
      ui.table_next_column()
      if list[k] then ui.text_colored(list[k][2], list[k][1]) end
    end
  end
  ui.end_table()
end

-- ---------------------------------------------------------------- Ausruestung

local function equip_candidates(c, slot)
  local cat = slot == "Weapon" and c.job or CAT_OF_SLOT[slot]
  local list = {}
  for _, it in ipairs(game.items or {}) do
    if it.category == cat then list[#list + 1] = it end
  end
  return list
end

-- Ein Ausruestungs-Set (45_sets.lua): anlegen, neu speichern, was es enthaelt und an Zaubern aendert.
local SET_STATE = { on = "angelegt", bag = "in der Tasche", gone = "nicht dabei" }
local function page_set(n, w)
  local st = DECK.sets.status(n)
  if row("setgo", "Anlegen:   " .. (not st and "Set ist noch leer" or st.todo > 0 and ("nächstes Teil (noch " .. st.todo .. ")") or st.missing > 0 and "der Rest ist nicht dabei" or "ist angelegt"),
    nil, nil, w, false, not st or st.todo == 0) then
    say(DECK.sets.step(n, true))
  end
  local now = ui.time()
  if M.set_sure and now - M.set_sure > 3 then M.set_sure = nil end
  if row("setsave", "Speichern:   " .. ((st and M.set_sure) and "nochmal A: Set überschreiben" or "was Kite jetzt trägt"), nil, nil, w) then
    if st and not M.set_sure then M.set_sure = now
    elseif not st or now - M.set_sure > 0.25 then
      M.set_sure = nil
      if DECK.sets.save(n) then say("Set " .. n .. " gespeichert") else say("Kite trägt nichts", true) end
    end
  end
  if row("back", "<  Zurück", nil, nil, w) then M.sub, M.set_sure = nil, nil return end
  ui.separator()
  ui.text_colored(DECK.C.accent, "Set " .. n)
  if not st then ui.text_disabled("  noch nichts gespeichert") return end
  for _, p in ipairs(st.pieces) do
    DECK.icon_before(p.icon)
    ui.text((SLOT_DE[p.slot] or p.slot) .. ":  " .. p.name)
    ui.same_line()
    ui.text_colored(p.state == "on" and COL.good or p.state == "gone" and COL.bad or COL.dim, "  " .. SET_STATE[p.state])
  end
  DECK.skill_lines{ ok = true, gain = st.gain, loss = st.loss }
  ui.text_disabled("Draußen: " .. DECK.sets.KEYS[n] .. ", jeder Druck legt ein Teil an")
end

local function page_equip(w)
  if M.sub == "set1" or M.sub == "set2" then return page_set(M.sub == "set1" and 1 or 2, w) end
  local c = members_row()
  if not c then return end
  local kite = game.player and c.key == game.player.key
  ui.spacing()

  if not M.slot then
    ui.text_colored(DECK.C.accent, "Ausrüstung von " .. (c.name or "?"))
    local focus_item
    for i, e in ipairs(c.equipment or {}) do
      local name = e.item and e.item.name or "-"
      local clicked, focused = row("slot" .. i, (SLOT_DE[e.slot] or e.slot) .. ":   " .. name,
        kite and "wechseln >" or nil, COL.dim, w, false, false, e.item and DECK.item_icon(e.item.category, e.item.id))
      if focused then focus_item = e.item end
      if clicked then
        if kite then M.slot = e.slot else say("Nur Anzeige: " .. (c.name or "") .. "s Taschen kennt nur das Spielmenü", true) end
      end
    end
    for n = 1, kite and 2 or 0 do
      local st = DECK.sets.status(n)
      local note = not st and "leer" or st.todo + st.missing == 0 and "angelegt" or DECK.sets.KEYS[n]
      if row("set" .. n, "Set " .. n .. ":   " .. (st and "wechseln oder neu speichern" or "speichern"), note, st and st.todo + st.missing == 0 and COL.good or COL.dim, w) then
        M.sub = "set" .. n
      end
    end
    ui.separator()
    local info = focus_item and item_info(focus_item.category, focus_item.id)
    if info then
      ui.text(info.name)
      local list = {}
      for _, st in ipairs(info.stats or {}) do list[#list + 1] = { string.format("%+d  %s", st.value, stat_de(st.name)), COL.text } end
      stat_grid("worn", list, w)
      local ids = {}
      for _, id in ipairs(info.skills or {}) do
        local sk = skill_info(id)
        if sk then ids[#ids + 1] = { name = sk.name, element = sk.element } end
      end
      if #ids > 0 then ui.text_colored(DECK.C.accent, "Zauber: " .. DECK.skill_list(ids)) end
      detail_lines(info.description)
    else
      ui.text_disabled("Platz markieren: Werte; A: wechseln")
    end
    return
  end

  -- Ein Platz: passende Teile aus der Tasche.
  local worn
  for _, e in ipairs(c.equipment or {}) do if e.slot == M.slot then worn = e.item end end
  local worn_info = worn and item_info(worn.category, worn.id)
  if row("back", "<  Zurück", nil, nil, w) then M.slot = nil return end
  ui.text_colored(DECK.C.accent, (SLOT_DE[M.slot] or M.slot) .. ": jetzt " .. (worn and worn.name or "nichts"))
  local focus
  paged("equip" .. M.slot, equip_candidates(c, M.slot), w, function(it)
    local info = item_info(it.category, it.id)
    local note, col = "", COL.dim
    local need = DECK.cannot_wear(info, c)
    if need then
      note, col = need, COL.bad
    else
      note, col = DECK.judge_text(DECK.judge(info, c))
    end
    local clicked, focused = row("cand", it.name .. (it.count and it.count > 1 and ("  x" .. it.count) or ""), note, col, w, false, need, DECK.item_icon(it.category, it.id))
    if focused then focus = info end
    if clicked then
      if need then say(it.name .. ": " .. need, true)
      elseif run(it.name .. " angezogen", "equip", c.key, it) then M.slot = nil end
    end
  end, 10)
  ui.separator()
  if focus then
    ui.text(focus.name)
    local list = {}
    for _, d in ipairs(compare(focus, worn_info)) do
      if d[2] ~= 0 then list[#list + 1] = { string.format("%+d  %s", d[2], stat_de(d[1])), DECK.diff_col(d) } end
    end
    stat_grid("cmp", list, w)
    if #list == 0 then ui.text_disabled("  gleiche Werte") end
    DECK.skill_lines(DECK.judge(focus, c))
    detail_lines(focus.description)
  else
    ui.text_disabled("Teil markieren: Vergleich; A: anziehen")
  end
end

-- ---------------------------------------------------------------- Zauber

local function slot_of(id)
  if not DECK.qc then return nil end
  local s = DECK.qc.slots()
  for i, slot in ipairs(DECK.qc.SLOTS) do if s[i] == id then return slot.label end end
  return nil
end

local function cast_on(sk, key)
  return run(sk.name, "use_skill", sk.id, key)
end

local function page_target(w)
  local thing = M.pick
  if row("back", "<  Zurück", nil, nil, w) then M.pick = nil return end
  ui.text_colored(DECK.C.accent, (thing.name or "?") .. " auf wen?")
  local list = {}
  for _, c in ipairs(game.party or {}) do list[#list + 1] = c end
  table.sort(list, function(a, b)
    if (a.dead or false) ~= (b.dead or false) then return a.dead == true end
    return (a.hp or 0) / math.max(1, a.hp_max or 1) < (b.hp or 0) / math.max(1, b.hp_max or 1)
  end)
  for i, c in ipairs(list) do
    local pct = math.floor((c.hp or 0) * 100 / math.max(1, c.hp_max or 1) + 0.5)
    local note = c.dead and "bewusstlos" or (pct .. "% HP")
    if row("t" .. i, c.name or "?", note, c.dead and COL.bad or COL.dim, w) then
      if M.pick_kind == "skill" then cast_on(thing, c.key)
      else run(thing.name, "use_item", thing, c.key) end
      M.pick = nil
    end
  end
end

-- Schnellleiste belegen nur mit Steuerkreuz und A: erst die Taste, dann Zauber oder Item.
local function page_bind(w)
  local qc = DECK.qc
  if row("bback", "<  Zurück", nil, nil, w) then
    if M.bind_slot then M.bind_slot = nil else M.bind = false end
    return
  end
  local s = qc.slots()
  if not M.bind_slot then
    ui.text_colored(COL.dim, "Welche Taste belegen? (L2 / R2 gedrückt halten + Taste)")
    for i, slot in ipairs(qc.SLOTS) do
      local e = qc.entry(s[i])
      if row("bs" .. i, slot.label, e and e.name or "frei", e and COL.accent or COL.dim, w, false, false, e and e.icon or settings.icons) then
        M.bind_slot = i
      end
    end
    return
  end
  local i = M.bind_slot
  ui.text_colored(COL.head, qc.SLOTS[i].label .. ": was soll darauf?")
  local list = {}
  if s[i] ~= nil then list[#list + 1] = { clear = true, name = "(Taste leeren)" } end
  local p = game.player
  for _, sk in ipairs(p and p.skills or {}) do
    list[#list + 1] = { icon = DECK.skill_icon(sk.id), value = sk.id, name = sk.name, note = "[" .. (KIND_DE[sk.kind] or "?") .. "]" }
  end
  for _, it in ipairs(game.items or {}) do
    if it.category >= 10 and it.category <= 13 then
      list[#list + 1] = { icon = DECK.item_icon(it.category, it.id), value = qc.item_value(it.category, it.id), name = it.name, note = "Item x" .. tostring(it.count or 1) }
    end
  end
  paged("bind" .. i, list, w, function(e)
    if row("bv", e.name, e.note, COL.dim, w, false, false, e.icon) then
      if e.clear then qc.clear(i) else qc.assign(i, e) end
      M.bind_slot = nil
    end
  end, 1)
end

local function page_skills(w)
  if M.pick then return page_target(w) end
  if M.bind then return page_bind(w) end
  local p = game.player
  if not p then return end
  if DECK.qc and DECK.qc.assign and row("bind", "Schnellleiste belegen  >", "L2 / R2 + Taste", COL.accent, w) then
    M.bind, M.bind_slot = true, nil
    return
  end
  ui.text_colored(COL.dim, "A: wirken    markieren + L2 + Taste: auf die Leiste legen")
  ui.text_colored(COL.dim, "SP " .. (p.sp or 0) .. " / " .. (p.sp_max or 0))
  local list = {}
  for _, sk in ipairs(p.skills or {}) do list[#list + 1] = sk end
  table.sort(list, function(a, b)
    local ka, kb = KIND_ORDER[a.kind] or 9, KIND_ORDER[b.kind] or 9
    if ka ~= kb then return ka < kb end
    return (a.name or "") < (b.name or "")
  end)
  local focus
  paged("skills", list, w, function(sk)
    local slot = slot_of(sk.id)
    local note = ((sk.sp_cost or 0) > 0 and (sk.sp_cost .. " SP") or "") .. (slot and ("   [" .. slot .. "]") or "")
    local label = "[" .. (KIND_DE[sk.kind] or "?") .. "]  " .. sk.name
    local clicked, focused = row("sk", label, note, slot and COL.accent or COL.dim, w, false, not sk.usable, DECK.skill_icon(sk.id))
    if focused then
      focus = sk
      DECK.focus = { value = sk.id, name = sk.name, t = ui.time() }
    end
    if clicked then
      if sk.kind == "data_drain" then -- (hat seine eigene Szene: geht nur ohne offenes Menue, ueber die Leiste)
        say(slot and (sk.name .. ": Menü schließen, dann " .. slot) or (sk.name .. ": erst auf die Schnellleiste legen"), true)
      elseif not sk.usable then
        say(sk.name .. ": geht gerade nicht", true)
      else
        local info = skill_info(sk.id)
        if info and info.target == "party" then
          if #(game.party or {}) > 1 then M.pick, M.pick_kind = sk, "skill" else cast_on(sk, p.key) end
        else
          local e = enemy_target()
          if e then cast_on(sk, e.key) else say(sk.name .. ": kein Gegner in der Nähe", true) end
        end
      end
    end
  end, 4)
  ui.separator()
  local info = focus and skill_info(focus.id)
  if info then
    ui.text(info.name .. (info.element and ("  (" .. stat_de(info.element) .. ")") or ""))
    detail_lines(info.description)
  end
end

-- ---------------------------------------------------------------- Data Drain
-- Kites Virus-Infektion (0 bis 100 %, Stufen wie im Spiel: ab 60 Warnung, ab 80 Gefahr) und seine
-- Data-Drain-Skills zum Belegen.

local INFECT = {
  safe = { "Sicher", "good" }, warning = { "Vorsicht", "accent" }, danger = { "Gefahr!", "bad" },
}

local function page_drain(w)
  local p = game.player
  if not p then return end
  local z = DECK.z()
  local max = math.max(1, p.infection_max or 100)
  local val = p.infection or 0
  local lv = INFECT[p.infection_level or "safe"] or INFECT.safe
  ui.text_colored(DECK.C.accent, "Virus-Infektion")
  ui.same_line()
  ui.text_colored(COL[lv[2]], "  " .. lv[1])
  local x, y = ui.cursor_screen_pos()
  local bw, bh = w - 8 * z, 22 * z
  local dl = ui.draw_list("window")
  DECK.bar(dl, x, y, bw, bh, val / max, COL[lv[2]], COL[lv[2]], math.floor(val * 100 / max + 0.5) .. " %", bh * 0.8)
  for _, m in ipairs{ 0.6, 0.8 } do dl:rect_filled(x + bw * m - z, y, x + bw * m + z, y + bh, DECK.C.white) end
  ui.dummy(bw, bh + 4 * z)
  ui.text_colored(COL.dim, "Striche: ab 60 % Vorsicht, ab 80 % Gefahr. Bei 100 % kann es tödlich enden.")
  ui.text_colored(COL.dim, "Data Drain erhöht sie. Gegner ohne Data Drain besiegen senkt sie wieder.")
  ui.separator()
  local list = {}
  for _, sk in ipairs(p.skills or {}) do if sk.kind == "data_drain" then list[#list + 1] = sk end end
  if #list == 0 then
    ui.text_disabled("  Data Drain bekommt Kite erst im Lauf der Geschichte")
    row("drainok", " ", nil, nil, w) -- (damit das Steuerkreuz hier etwas hat)
    return
  end
  ui.text_colored(COL.dim, "Markieren + L2 / R2 + Taste: auf die Leiste legen")
  local focus
  for i, sk in ipairs(list) do
    local slot = slot_of(sk.id)
    local note = (sk.sp_cost or 0) .. " SP" .. (slot and ("   [" .. slot .. "]") or "")
    local clicked, focused = row("dr" .. i, sk.name, note, slot and COL.accent or COL.dim, w, false, false, DECK.skill_icon(sk.id))
    if focused then
      focus = sk
      DECK.focus = { value = sk.id, name = sk.name, t = ui.time() }
    end
    if clicked then say(slot and (sk.name .. ": Menü schließen, dann " .. slot) or (sk.name .. ": erst auf die Schnellleiste legen"), true) end
  end
  ui.separator()
  local info = focus and skill_info(focus.id)
  if info then ui.text(info.name); detail_lines(info.description) end
end

-- ---------------------------------------------------------------- Items

local ITEM_CATS = { [10] = "Heilung", [11] = "Schriftrolle", [12] = "Buch", [13] = "Werkzeug", [14] = "Puppe/Karte" }

-- Schluesselgegenstaende: benutzen geht nur, solange die Seite des Spiels dafuer offen ist
-- (use_key_item). Der Klick, der hierher fuehrt, oeffnet sie (dritte Zeile des Spielmenues), unsichtbar
-- hinter unserem Fenster. Nach dem Benutzen zeigt das Spiel selbst, was passiert (Buecher, Fragen).
local KEY_ROW = 3

local function page_keys(w)
  if row("kback", "<  Zurück", nil, nil, w) then M.sub = nil return end
  ui.text_colored(COL.dim, "Schlüsselgegenstände    A: benutzen (wo es geht)")
  local focus
  paged("keys", game.key_items or {}, w, function(it)
    local count = (it.count or 1) > 1 and ("x" .. it.count) or ""
    local clicked, focused = row("ki", tostring(it.name), it.usable and ((count ~= "" and count .. "   " or "") .. "benutzen >") or count,
      it.usable and COL.good or COL.dim, w, false, not it.usable, DECK.item_icon(15, it.id))
    if focused then focus = it end
    if clicked then
      if not it.usable then say(it.name .. ": kann man hier nicht benutzen", true)
      elseif run(it.name, "use_key_item", it) then M.release_at = ui.time() end
    end
  end, 6)
  ui.separator()
  if focus then ui.text(focus.name); detail_lines(focus.description) end
end

-- Was zuletzt dazukam (62_gains.lua), seit das Spiel laeuft.
local function ago(t)
  local s = math.floor(ui.time() - t)
  if s < 60 then return "gerade eben" end
  if s < 3600 then return "vor " .. s // 60 .. " min" end
  return "vor " .. s // 3600 .. " h " .. s % 3600 // 60 .. " min"
end

local function page_gains(w)
  if row("gback", "<  Zurück", nil, nil, w) then M.sub = nil return end
  ui.text_colored(COL.dim, "Zuletzt erhalten, seit das Spiel läuft")
  local focus
  paged("gains", DECK.gains or {}, w, function(g)
    local _, focused = row("ga", tostring(g.name) .. (g.count > 1 and ("  x" .. g.count) or ""), ago(g.t), COL.dim, w, false, false, DECK.item_icon(g.category, g.id))
    if focused then focus = g end
  end, 6)
  ui.separator()
  local info = focus and item_info(focus.category, focus.id)
  if info then ui.text(info.name); detail_lines(info.description) end
end

local function page_items(w)
  if M.pick then return page_target(w) end
  if M.sub == "keys" then return page_keys(w) elseif M.sub == "gains" then return page_gains(w) end
  if row("keys", "Schlüsselgegenstände", tostring(#(game.key_items or {})) .. "  >", COL.accent, w) then
    local cur = menu.current()
    if cur and (cur.page == "key_items" or cur.page == "main" and menu.choose(KEY_ROW)) then M.sub = "keys" else say("Schlüsselgegenstände: geht gerade nicht", true) end
    return
  end
  if row("gains", "Zuletzt erhalten", tostring(#(DECK.gains or {})) .. "  >", COL.accent, w) then M.sub = "gains" return end
  ui.separator()
  ui.text_colored(COL.dim, "A: benutzen    markieren + L2 + Taste: auf die Leiste legen")
  local list = {}
  for _, it in ipairs(game.items or {}) do
    if ITEM_CATS[it.category] then list[#list + 1] = it end
  end
  table.sort(list, function(a, b)
    if a.category ~= b.category then return a.category < b.category end
    return (a.name or "") < (b.name or "")
  end)
  local focus
  paged("items", list, w, function(it)
    local value = DECK.qc and DECK.qc.item_value(it.category, it.id)
    local slot = value and slot_of(value)
    local label = "[" .. ITEM_CATS[it.category] .. "]  " .. it.name
    local note = "x" .. tostring(it.count or 1) .. (slot and ("   [" .. slot .. "]") or "")
    local clicked, focused = row("it", label, note, slot and COL.accent or COL.dim, w, false, not it.usable, DECK.item_icon(it.category, it.id))
    if focused then
      focus = it
      if value and it.category <= 13 then DECK.focus = { value = value, name = it.name, t = ui.time() } end
    end
    if clicked then
      if not it.usable then
        say(it.name .. ": geht gerade nicht", true)
      else
        local info = item_info(it.category, it.id)
        local sk = info and info.skill and skill_info(info.skill)
        if sk and sk.target == "party" and #(game.party or {}) > 1 then
          M.pick, M.pick_kind = it, "item"
        else
          run(it.name, "use_item", it)
        end
      end
    end
  end, 4)
  ui.separator()
  local info = focus and item_info(focus.category, focus.id)
  if info then ui.text(info.name); detail_lines(info.description) end
end

-- ---------------------------------------------------------------- Status

local function page_status(w)
  local c = members_row()
  if not c then return end
  ui.spacing()
  ui.text_colored(DECK.C.accent, (c.name or "?") .. "   Lv " .. tostring(c.level or "?") .. "   " .. tostring(c.job_name or ""))
  -- HP und SP als Balken nebeneinander.
  local z = DECK.z()
  local dl = ui.draw_list("window")
  local bx, by = ui.cursor_screen_pos()
  local bw, bh = (w - 28 * z) / 2, 20 * z
  local _, th = ui.text_size("Ag")
  local C = DECK.C
  local hf = (c.hp or 0) / math.max(1, c.hp_max or 1)
  DECK.bar(dl, bx, by, bw, bh, hf, hf <= 0.25 and C.hp_low or C.hp, hf <= 0.25 and C.hp_low2 or C.hp2,
    tostring(c.hp or 0) .. " / " .. tostring(c.hp_max or 0), bh * 0.85)
  DECK.bar(dl, bx + bw + 12 * z, by, bw, bh, (c.sp or 0) / math.max(1, c.sp_max or 1), C.sp, C.sp2,
    tostring(c.sp or 0) .. " / " .. tostring(c.sp_max or 0), bh * 0.85)
  dl:text(bx + 6 * z, by + (bh - th) / 2, C.white, "HP")
  dl:text(bx + bw + 18 * z, by + (bh - th) / 2, C.white, "SP")
  ui.dummy(w - 16 * z, bh)
  if c.exp_next then ui.text_colored(COL.dim, "Noch " .. tostring(c.exp_next) .. " EXP bis zum nächsten Level") end
  if c.gold then 
    if c.exp_next then ui.same_line(0, 24 * z) end
    ui.text_colored(COL.accent, tostring(c.gold) .. " GP")
  end
  ui.separator()
  local stats = c.stats or {}
  -- Zwei Haelften nebeneinander: links die koerperlichen und magischen Werte, rechts die Elemente.
  local half = math.ceil(#stats / 2)
  if ui.begin_table("deckstats", 4, { sizing_fixed = true }) then
    ui.table_setup_column("a", w * 0.36)
    ui.table_setup_column("b", w * 0.14)
    ui.table_setup_column("c", w * 0.30)
    ui.table_setup_column("d", w * 0.14)
    for i = 1, half do
      ui.table_next_row()
      for _, st in ipairs{ stats[i] or false, stats[i + half] or false } do
        ui.table_next_column(); if st then ui.text_colored(DECK.C.tab_text, stat_de(st.name)) end
        ui.table_next_column(); if st then ui.text(tostring(st.value)) end
      end
    end
    ui.end_table()
  end
  -- (eine waehlbare Zeile, damit das Steuerkreuz hier etwas hat)
  row("statusok", " ", nil, nil, w)
end

-- ---------------------------------------------------------------- Quests

local function page_quests(w)
  if row("qtoggle", "Quest-Tracker am Bildrand", settings.quests and "AN" or "AUS", settings.quests and COL.good or COL.dim, w) then
    DECK.toggle_quests()
  end
  ui.separator()
  local quests = game.quests or {}
  local list = {}
  for _, q in ipairs(quests) do list[#list + 1] = q end
  for _, q in ipairs(quests.done or {}) do list[#list + 1] = { done_quest = true, q = q } end
  paged("quests", list, w, function(e)
    if e.done_quest then
      local q = e.q
      row("qd", "[erledigt]  " .. (q.title or (q.kind == "story" and "Hauptgeschichte" or "Nebenquest")),
        "Band " .. tostring(q.volume or "?"), COL.dim, w, false, true)
      return
    end
    local q = e
    local open, all = 0, #(q.tasks or {})
    for _, t in ipairs(q.tasks or {}) do if not t.done then open = open + 1 end end
    local title = q.title or (q.kind == "story" and "Hauptgeschichte" or "Nebenquest")
    local key = tostring(q.id)
    local expanded = M.quest_open == key
    local lv = DECK.quest_level(q)
    if row("q", (expanded and "v  " or ">  ") .. (q.kind == "story" and "[Story]  " or "") .. title,
        (lv and ("Lv " .. lv .. "   ") or DECK.quest_level_missing(q) and "Lv ?   " or "") .. (all > 0 and ((all - open) .. "/" .. all) or ""), q.kind == "story" and COL.accent or COL.dim, w) then
      M.quest_open = expanded and nil or key
    end
    if expanded then
      ui.push_text_wrap(w)
      if all == 0 then ui.text_colored(COL.dim, "     Gerade nichts zu tun") end
      for _, t in ipairs(q.tasks or {}) do
        ui.text_colored(t.done and COL.dim or COL.text, (t.done and "     [x] " or "     > ") .. t.text)
      end
      ui.pop_text_wrap()
    end
  end)
end

-- ---------------------------------------------------------------- Gruppe

local AREA_DE = { town = "Stadt", field = "Feld", dungeon = "Dungeon", away = "nicht im Spiel" }

-- Was man mit einem Spieler tun kann, in dieser Reihenfolge (nur was das Spiel gerade erlaubt).
local PLAYER_ACTS = {
  { "trade_request", "Handeln" }, -- (fragt erst nach dem Schliessen des Menues an: T_ASK unten)
  { "party_invite", "In die Gruppe einladen", "Einladung geschickt" },
  { "party_remove_player", "Aus der Gruppe nehmen", "Aus der Gruppe genommen" },
}
local WHY_DE = {
  ["not in the party"] = "nicht in der Gruppe", ["not here"] = "nicht hier",
  ["busy"] = "gerade beschäftigt", ["offline"] = "nicht online",
  ["already in a party"] = "schon in der Gruppe", ["party full"] = "Gruppe voll",
  ["not the party's leader"] = "nur der Anführer darf das",
}

-- Handel anfragen: Aura nimmt "trade_request" nur ohne offenes Menue an ("busy" sonst), und eine Aktion
-- je Tastendruck. Darum schliesst "Handeln" unser Menue, und ein kleines Fenster fragt dann an.
local ASK = nil -- { peer, name, t = seit wann, free = seit wann es geht }

local function player_page(w)
  local p
  for _, q in ipairs(game.players or {}) do if q.peer == M.player then p = q end end
  if row("back", "<  Zurück", nil, nil, w) or not p then M.player = nil return end
  ui.text_colored(DECK.C.accent, p.name .. "   Lv " .. tostring(p.level or "?") .. "   " .. tostring(p.job_name or ""))
  ui.text_colored(COL.dim, (AREA_DE[p.area] or "") .. (p.in_party and "   in deiner Gruppe" or "") .. (p.leader and "   (Anführer)" or ""))
  ui.spacing()
  local any = false
  for i, a in ipairs(PLAYER_ACTS) do
    local ok, why = menu.can(a[1], p)
    if a[1] == "trade_request" and why == "busy" and DECK.menu_active then ok = true end -- (nur unser Menue ist offen)
    if ok or a[1] == "trade_request" then -- (Handeln immer zeigen, mit Grund wenn es nicht geht)
      any = true
      local clicked = row("pa" .. i, a[2], (not ok) and (WHY_DE[why] or why) or nil, COL.bad, w, false, not ok)
      if clicked then
        if not ok then
          say(a[2] .. ": " .. tostring(WHY_DE[why] or why), true)
        elseif a[1] == "trade_request" then
          if menu.close() then ASK = { peer = p.peer, name = p.name, t = ui.time(), focus = {} } end
        elseif run(a[3], a[1], p) then
          M.player = nil
        end
      end
    end
  end
  if not any then ui.text_disabled("  Gerade nichts möglich") end
end

local function page_group(w)
  if M.player then return player_page(w) end
  ui.text_colored(DECK.C.accent, "Deine Gruppe")
  -- Entfernen fragt mit einem zweiten A nach (3 s lang).
  local sure = M.sure and ui.time() - M.sure.t < 3 and M.sure.key or nil
  for i, c in ipairs(game.party or {}) do
    local job = DECK.JOB[c.job_name or ""] or ""
    local hp = c.dead and "bewusstlos" or (tostring(c.hp or 0) .. "/" .. tostring(c.hp_max or 0) .. " HP")
    local can = menu.can("party_remove", c)
    local asked = can and sure == c.key
    if row("gm" .. i, (c.name or "?") .. "   Lv " .. tostring(c.level or "?") .. "  " .. job, asked and "nochmal A: entfernen" or hp, (asked or c.dead) and COL.bad or COL.dim, w) and can then
      if asked then
        M.sure = nil
        run((c.name or "?") .. " verlässt die Gruppe", "party_remove", c)
      else
        M.sure = { key = c.key, t = ui.time() }
      end
    end
  end
  -- Mitgliedsadressen (BlackRose, Orca ...): einladen wie Gruppe > Hinzufuegen, nur in der Stadt.
  local out = {}
  for _, b in ipairs(game.members or {}) do if not b.in_party then out[#out + 1] = b end end
  if #out > 0 then
    ui.spacing()
    ui.text_colored(DECK.C.accent, "Einladen")
    local town = game.place and game.place.kind == "town"
    if not town then
      ui.text_disabled("  Geht nur in der Stadt")
    else
      paged("members", out, w, function(b)
        local label = (b.name or "?") .. "   Lv " .. tostring(b.level or "?") .. "  " .. (DECK.JOB[b.job_name or ""] or "")
        if row("mb" .. tostring(b.id), label, b.available and "einladen >" or "nicht da", b.available and COL.good or COL.dim, w) then
          if b.available then run((b.name or "?") .. " wird gerufen", "party_add", b)
          else say((b.name or "?") .. " ist gerade nicht in The World", true) end
        end
      end)
    end
  end
  local players = game.players or {}
  ui.spacing()
  ui.text_colored(DECK.C.accent, "Spieler online")
  if #players == 0 then
    ui.text_disabled("  Niemand sonst online")
  else
    ui.text_colored(COL.dim, "A: Spieler wählen (Handeln, Einladen ...)")
    for i, p in ipairs(players) do
      local note = (p.in_party and "Gruppe  " or "") .. (AREA_DE[p.area] or "")
      if row("pl" .. i, p.name .. "   Lv " .. tostring(p.level or "?") .. "  " .. (DECK.JOB[p.job_name or ""] or ""),
          note, p.in_party and COL.good or COL.dim, w) then
        M.player = p.peer
      end
    end
  end
  if menu.can("party_leave") then
    ui.spacing()
    if row("leave", "Spielergruppe verlassen", nil, nil, w) then run("Gruppe verlassen", "party_leave") end
  end
end

-- ---------------------------------------------------------------- Fenster

local function page_options(w)
  ui.text_colored(COL.dim, "Deck UI einstellen. A auf - / + oder < / > ändert den Wert.")
  ui.separator()
  DECK.draw_pages_pad(w * 0.55)
end

local function ask_window()
  local m = menu.current()
  local now = ui.time()
  if m and m.id ~= "personal" then ASK = nil return end -- (etwas anderes kam dazwischen, etwa sein Handel mit uns)
  local ok, why = menu.can("trade_request", ASK.peer)
  if not ok then
    ASK.free = nil
    if why ~= "busy" or now - ASK.t > 4 then
      DECK.toast("Handeln: " .. (why == "busy" and "geht gerade nicht (Kampf oder anderer Handel)" or tostring(WHY_DE[why] or why)), DECK.C.bad)
      ASK = nil
    end
    return
  end
  if m then return end
  ASK.free = ASK.free or now
  ASK.t = now
  input.navigate()
  local sc = game.screen
  local k = DECK.z()
  local w = 420 * k
  ui.set_next_window_pos(sc.x + sc.w * 0.5, sc.y + sc.h * 0.5, "always", 0.5, 0.5)
  if DECK.begin_window("Handel anfragen##deck", { focus = DECK.want_focus(ASK.focus), menu = true, no_title = true, auto_resize = true, no_collapse = true, no_move = true, no_saved = true }, k, ui.rgba(9, 14, 24, 255)) then
    ui.text_colored(DECK.C.accent, "Handel mit " .. tostring(ASK.name))
    ui.separator()
    local yes = row("ask_yes", "Jetzt anfragen", nil, nil, w)
    local no = row("ask_no", "Abbrechen", nil, nil, w)
    ui.spacing()
    ui.dummy(1, 2 * k)
    DECK.hints{ { "A", "Wählen" }, { "B", "Abbrechen" } }
    if no then ASK = nil
    elseif yes and now - ASK.free > 0.25 then
      local done, reason = menu.act("trade_request", ASK.peer)
      if done then DECK.toast("Handel angefragt: warte auf " .. tostring(ASK.name), DECK.C.good)
      else DECK.toast("Handeln: " .. tostring(WHY_DE[reason] or reason), DECK.C.bad) end
      ASK = nil
    end
  end
  DECK.end_window()
end

local PAGES = { equip = page_equip, skills = page_skills, drain = page_drain, items = page_items, status = page_status, quests = page_quests, group = page_group, options = page_options }
local FOCUS = {}

local function open_tab(id)
  if id ~= M.tab then DECK.focus_reset(FOCUS) end
  M.tab, M.slot, M.pick, M.player, M.bind, M.bind_slot, M.sub = id, nil, nil, nil, false, nil, nil
end

-- B: eine Ebene zurueck; ganz oben das Menue schliessen.
on("hotkey", function(id)
  if id == "nav_cancel" and ASK and not DECK.menu_active then ASK = nil return end
  if id ~= "nav_cancel" or not DECK.menu_active then return end
  if M.bind_slot then M.bind_slot = nil
  elseif M.sub and not M.pick then M.sub = nil
  elseif M.slot or M.pick or M.player or M.bind then M.slot, M.pick, M.player, M.bind = nil, nil, nil, false
  else menu.close() end
end)

-- "Tor zurueck" wie im Menue des Spiels: nur wo es das anbietet (Feld, nicht im Dungeon). Fragt mit
-- einem zweiten A nach (3 s lang). Online kommt die Gruppe mit.
local function gate_out_button()
  local ok, why = menu.can("gate_out")
  if not ok and why ~= "not in battle" then M.gate_sure = nil return end
  local now = ui.time()
  if M.gate_sure and now - M.gate_sure > 3 then M.gate_sure = nil end
  ui.same_line()
  local asked = ok and M.gate_sure
  if asked then ui.push_style_color("text", COL.bad) end
  local hit = ui.button((asked and "Nochmal A: Ja" or "Tor zurück") .. "###gate_out") -- (### : gleiche Kennung, sonst geht die Markierung verloren)
  if asked then ui.pop_style_color() end
  if not hit then return end
  if not ok then say("Tor zurück: geht nicht im Kampf", true)
  elseif not asked then M.gate_sure = now
  elseif now - M.gate_sure > 0.25 then
    M.gate_sure = nil
    run("Zurück zur Stadt", "gate_out")
  end
end

-- "Ausloggen" wie im Menue des Spiels: nur in der Stadt (dort gibt es kein "Tor zurueck"), ebenso mit
-- einem zweiten A.
local function log_out_button()
  if not menu.can("log_out") then M.logout_sure = nil return end
  local now = ui.time()
  if M.logout_sure and now - M.logout_sure > 3 then M.logout_sure = nil end
  ui.same_line()
  local asked = M.logout_sure
  if asked then ui.push_style_color("text", COL.bad) end
  local hit = ui.button((asked and "Nochmal A: Ja" or "Ausloggen") .. "###log_out")
  if asked then ui.pop_style_color() end
  if not hit then return end
  if not asked then M.logout_sure = now
  elseif now - M.logout_sure > 0.25 then
    M.logout_sure = nil
    run("Ausloggen", "log_out")
  end
end

local function window()
  local sc = game.screen
  local k = DECK.z()
  local w = settings.menu_width * k
  ui.set_next_window_pos(sc.x + sc.w * 0.5, sc.y + sc.h * 0.5, "always", 0.5, 0.5)
  -- Feste Groesse: waechst das Fenster mit dem Inhalt, rutscht es unter der Maus weg (Flackern).
  ui.set_next_window_size(w + 24 * k, math.min(sc.h * 0.92, 740 * k), "always")
  -- Jeder Reiter ist ein eigenes Fenster: so merkt sich jeder seine Markierung, und nach L1 / R1 steht
  -- sie oben statt irgendwo in der Fusszeile.
  if DECK.begin_window("Charakter##deck_" .. M.tab, { focus = DECK.want_focus(FOCUS), menu = true, no_title = true, no_resize = true, no_collapse = true, no_move = true, no_saved = true }, k, ui.rgba(9, 14, 24, 255)) then
    local next_tab = DECK.shoulder_tab(TABS, M.tab)
    if next_tab then open_tab(next_tab) end
    -- Reiter
    local hit = DECK.tab_row(TABS, M.tab, "tab")
    if hit then open_tab(hit) end
    ui.separator()
    -- Neue Seite (Reiter, Platz, Ziel, Spieler, Unterseite): die Markierung auf die erste Zeile setzen,
    -- sonst springt sie beim naechsten Druck nach unten in die Fusszeile.
    local view = table.concat({ M.tab, tostring(M.slot), M.pick and "pick" or "", tostring(M.player), tostring(M.sub), M.bind and "bind" or "" }, "|")
    -- (Erst zwei Bilder spaeter: ein neu geoeffnetes Fenster setzt sie selbst noch auf den ersten Reiter.)
    if view ~= M.view then M.view, M.view_wait = view, 3 end
    if M.view_wait then
      M.view_wait = M.view_wait - 1
      if M.view_wait == 0 then M.view_wait = nil; if ui.focus_next then ui.focus_next() end end
    end
    PAGES[M.tab](w)
    if M.note and ui.time() - M.note_at < 4 then
      ui.separator()
      ui.text_colored(M.note_bad and COL.bad or COL.good, M.note)
    end
    DECK.footer_start()
    if ui.button("Spielmenü##deck") then M.release_at = ui.time() end
    ui.same_line()
    if ui.button("Schließen##deck") then menu.close() end
    gate_out_button()
    log_out_button()
    DECK.hints{ { "A", "Wählen" }, { "B", "Zurück" }, { "L1", "" }, { "R1", "Reiter" } }
  end
  DECK.end_window()
end

on("load", function() M.replacing = false; M.help_hidden = false; M.fade_until = nil end)

-- (Kein menu.claim: das Pad steuert Mod-Fenster nur, solange ein ersetztes Menue des Spiels offen ist.)
on("frame", function()
  local m = menu.current()
  local open = m and m.id == "personal"
  -- Nach dem Schliessen blendet das Spiel sein Menue noch kurz aus (nicht mehr ersetzt): dessen
  -- Hilfezeile unten so lange verstecken.
  local now = ui.time()
  if M.was_open and not open and M.replacing then M.fade_until = now + 0.7 end
  M.was_open = open and true or false
  local hide_help = M.fade_until and now < M.fade_until or false
  if hide_help ~= (M.help_hidden or false) then
    if hide_help then hud.hide("message_window") else hud.show("message_window") end
    M.help_hidden = hide_help
  end
  if not open then M.release_at, M.gate_sure, M.logout_sure = nil, nil, nil end
  if DECK.handover(M.release_at) then M.released, M.release_at = true, nil end
  if M.released and not open then M.released = false end
  if not open then M.slot, M.pick, M.player, M.bind, M.bind_slot, M.sub, M.view = nil, nil, nil, false, nil, nil, nil; DECK.focus_reset(FOCUS) end
  local want = settings.deck_menu and not M.released
  if want ~= M.replacing then
    if want then menu.replace("personal") else menu.release("personal") end
    M.replacing = want
  end
  DECK.menu_active = M.replacing and open and true or false
  if DECK.menu_active and game.valid then
    if input.navigate then input.navigate() end -- (B kommt als nav_cancel, L2 / R2 + Taste gehen auch hier)
    window()
  end
  if ASK then
    if game.valid and input.navigate then ask_window() else ASK = nil end
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Charaktermenü")
  local c, v = ui.checkbox("Neues Charaktermenü statt des Spielmenüs##dm", settings.deck_menu)
  if c then settings.deck_menu = v end
  c, v = ui.slider_int("Breite##dm", settings.menu_width, 460, 900)
  if c then settings.menu_width = v end
end
