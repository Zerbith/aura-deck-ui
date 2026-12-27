-- Deck UI, Teil 9: Tauschen mit Vergleich, ganz mit dem Controller.
--
-- Statt der Tauschlisten des Spiels (NPCs, Gruppenmitglieder, andere Spieler) ein Fenster in zwei
-- Schritten:
--   1. Angebote: jedes Teil mit der groessten Aenderung gegenueber dem Getragenen; markiert zeigt es
--      alle Unterschiede fuer jeden in der Gruppe.
--   2. Bezahlen: Kites Gegenstaende mit ihrem Wert fuer den Partner, bis der Balken voll ist. Feste
--      Tausche (manche NPCs) nennen, was sie wollen, und nehmen genau das.
-- "Original-Tausch" zeigt die Listen des Spiels; Geschenke bleiben dort. Mit abgeschaltetem Fenster
-- steht der Vergleich wie frueher schmal am rechten Rand.

settings.default{ trade_help = true, deck_trade = true }

local T = { replacing = false, released = false, active = false, want = nil, give = {}, focus = {}, none_since = nil }

local WHY = {
  ["not enough"] = "noch nicht genug", ["nothing offered"] = "noch nichts angeboten",
  ["Kite hasn't that many"] = "so viele hast du nicht", ["too many"] = "davon kannst du nicht mehr tragen",
  ["Kite's items full"] = "deine Tasche ist voll", ["locked"] = "ein Teil ist gesperrt",
  ["they don't offer that"] = "wird nicht mehr angeboten", ["not now"] = "geht gerade nicht",
}
local function why_de(w) return WHY[w] or tostring(w or "geht gerade nicht") end
local function key(it) return it.category .. ":" .. it.id end
local function reset() T.want, T.give, T.sure = nil, {}, nil end

-- Was Kite gibt: { { item, anzahl }, ... } in der Reihenfolge seiner Tasche, und der Wert zusammen.
local function given(tr, offer)
  local list, worth = {}, 0
  if tr.fixed then
    for _, n in ipairs(offer.wants or {}) do list[#list + 1] = { { category = n.category, id = n.id }, n.count or 1 } end
    return list, 0
  end
  for _, it in ipairs(tr.items or {}) do
    local n = T.give[key(it)]
    if n then
      n = math.min(n, it.count or 1)
      list[#list + 1] = { it, n }
      worth = worth + (it.worth or 0) * n
    end
  end
  return list, worth
end

local function have(tr, w)
  for _, it in ipairs(tr.items or {}) do
    if it.category == w.category and it.id == w.id then return it.count or 1 end
  end
  return 0
end

-- Der Partner ist ein echter Spieler: der entscheidet selbst, ob ihm das Angebot reicht.
local function is_player(tr)
  local name = tr.partner and tr.partner.name -- (game.players kennt keinen key)
  for _, p in ipairs(game.players or {}) do if name and p.name == name then return true end end
  return false
end

-- Reicht es? Den Wert prueft das Spiel erst beim Tausch (und lehnt dann wortlos ab), darum hier.
local function enough(tr, offer, list, worth)
  if #list == 0 then return false, "nothing offered" end
  if tr.fixed then
    for _, n in ipairs(offer.wants or {}) do if have(tr, n) < (n.count or 1) then return false, "not enough" end end
  elseif worth < (offer.worth or 0) and not is_player(tr) then return false, "not enough" end
  return menu.can("trade", offer, list)
end

-- Alle Unterschiede eines Teils fuer jeden in der Gruppe, sonst die Beschreibung.
local function details(o, w)
  local info = DECK.item_info(o.category, o.id)
  if not info then return end
  ui.text_colored(DECK.C.accent, info.name or o.name or "?")
  local lv = DECK.suggested_level(info)
  if lv then ui.same_line(); ui.text_colored(DECK.C.dim, " ab Lv " .. lv) end
  if o.category > 9 then
    for _, l in ipairs(info.description or {}) do if l ~= "" then ui.text_colored(DECK.C.dim, l) end end
    return
  end
  for _, c in ipairs(game.party or {}) do
    local r = DECK.judge(info, c)
    if r then
      ui.text(c.name or "?")
      ui.same_line()
      if not r.ok then
        ui.text_colored(DECK.C.bad, r.why or "nicht ausrüstbar")
      else
        ui.text_colored(DECK.C.dim, r.worn and ("statt " .. r.worn.name) or "noch nichts getragen")
        local n = 0
        for _, d in ipairs(r.diffs) do
          if d[2] ~= 0 then
            if n % 3 > 0 then ui.same_line(w * (n % 3) / 3 + 12 * DECK.z()) end
            ui.text_colored(d[2] > 0 and DECK.C.good or DECK.C.bad, string.format("  %+d %s", d[2], DECK.stat_de(d[1])))
            n = n + 1
          end
        end
        if n == 0 then ui.text_disabled("  gleiche Werte") end
      end
    end
  end
end

local function page_offers(tr, w)
  ui.text_colored(DECK.C.dim, "Was möchtest du haben?   Rechts: gegenüber dem, was du trägst")
  local me = (game.party or {})[1]
  local focus
  DECK.paged("tradeoffers", tr.offers or {}, w, function(o)
    local note, col = o.worth and ("Wert " .. o.worth) or "", DECK.C.dim
    if o.category <= 9 then
      local r = DECK.judge(DECK.item_info(o.category, o.id), me)
      if r then
        note, col = DECK.judge_text(r)
        if r.ok and r.better then note = "besser: " .. note end
      end
    end
    local clicked, focused = DECK.row("of", tostring(o.name) .. ((o.count or 1) > 1 and ("  x" .. o.count) or ""), note, col, w, false, false,
      DECK.item_icon(o.category, o.id))
    if focused then focus = o end
    if clicked then reset(); T.want = key(o) end
  end)
  ui.separator()
  if focus then details(focus, w) else ui.text_disabled("Teil markieren: Vergleich; A: auswählen") end
end

local function page_pay(tr, offer, w)
  local list, worth = given(tr, offer)
  local ok, why = enough(tr, offer, list, worth)
  if T.sure and ui.time() - T.sure > 3 then T.sure = nil end
  if DECK.row("go", T.sure and "Nochmal A: Ja, tauschen###go" or ">>  Tauschen###go", ok and "" or why_de(why), DECK.C.bad, w, false, not ok) then
    if not ok then DECK.toast("Tausch: " .. why_de(why), DECK.C.bad, true)
    elseif not T.sure then T.sure = ui.time()
    elseif ui.time() - T.sure > 0.25 then
      local done, no = menu.act("trade", offer, list)
      if done then reset() return end
      T.sure = nil
      DECK.toast("Tausch: " .. why_de(no), DECK.C.bad)
    end
  end
  if DECK.row("back", "<  Zurück", nil, nil, w) then reset() return end
  ui.separator()
  DECK.icon_before(DECK.item_icon(offer.category, offer.id))
  ui.text_colored(DECK.C.accent, tostring(offer.name) .. ((offer.count or 1) > 1 and ("  x" .. offer.count) or ""))
  if tr.fixed then
    ui.text_colored(DECK.C.dim, "Dafür will " .. tostring(tr.partner and tr.partner.name or "?") .. ":")
    for _, n in ipairs(offer.wants or {}) do
      local info = DECK.item_info(n.category, n.id)
      local h = have(tr, n)
      DECK.icon_before(DECK.item_icon(n.category, n.id))
      ui.text((n.count or 1) .. "x " .. tostring(n.name or (info and info.name) or "?"))
      ui.same_line()
      ui.text_colored(h >= (n.count or 1) and DECK.C.good or DECK.C.bad, "  du hast " .. h)
    end
    return
  end
  local z = DECK.z()
  local x, y = ui.cursor_screen_pos()
  local bw, bh = w - 8 * z, 20 * z
  local need = math.max(1, offer.worth or 1)
  local full = worth >= need and DECK.C.hp or DECK.C.hp_mid
  local full2 = worth >= need and DECK.C.hp2 or DECK.C.hp_mid2
  DECK.bar(ui.draw_list("window"), x, y, bw, bh, worth / need, full, full2, "Wert " .. worth .. " / " .. (offer.worth or 0), bh * 0.8)
  ui.dummy(bw, bh)
  ui.text_colored(DECK.C.dim, "Was gibst du dafür? Höchstens 3 Sorten.   A: eins mehr")
  local mine = {}
  for _, it in ipairs(tr.items or {}) do if key(it) ~= key(offer) then mine[#mine + 1] = it end end
  DECK.paged("tradegive", mine, w, function(it)
    local k = key(it)
    local n = T.give[k] or 0
    local note = (n > 0 and (n .. " von " .. (it.count or 1) .. " dabei   ") or "") .. "Wert " .. (it.worth or 0)
    if DECK.row("gi", tostring(it.name) .. "  x" .. (it.count or 1), note, n > 0 and DECK.C.gold or DECK.C.dim, w, n > 0, false, DECK.item_icon(it.category, it.id)) then
      T.sure = nil
      if n == 0 and #list >= 3 then DECK.toast("Tausch: höchstens 3 Sorten", DECK.C.bad, true)
      elseif n >= (it.count or 1) then T.give[k] = nil
      else T.give[k] = n + 1 end
    end
  end, 1)
end

local function window(tr)
  local sc = game.screen
  local k = DECK.z()
  local w = 600 * k
  local offer
  for _, o in ipairs(tr.offers or {}) do if key(o) == T.want then offer = o end end
  -- Der zweite Schritt ist ein eigenes Fenster, damit dort die erste Zeile markiert ist.
  local pay = offer ~= nil
  if pay ~= T.was_pay then T.was_pay = pay; DECK.focus_reset(T.focus) end
  ui.set_next_window_pos(sc.x + sc.w * 0.5, sc.y + sc.h * 0.5, "always", 0.5, 0.5)
  ui.set_next_window_size(w + 24 * k, math.min(sc.h * 0.92, 740 * k), "always")
  if DECK.begin_window(pay and "Bezahlen##deck" or "Tauschen##deck", { focus = DECK.want_focus(T.focus), menu = true, no_title = true, no_resize = true, no_collapse = true, no_move = true, no_saved = true }, k, ui.rgba(9, 14, 24, 255)) then
    ui.text_colored(DECK.C.accent, "Tauschen mit " .. tostring(tr.partner and tr.partner.name or "?"))
    ui.separator()
    if pay then page_pay(tr, offer, w) else page_offers(tr, w) end
    DECK.footer_start()
    if ui.button("Original-Tausch##t") then T.release_at = ui.time() end
    ui.same_line()
    if ui.button("Schließen##t") then menu.close() end
    DECK.hints{ { "A", "Wählen" }, { "B", "Zurück" } }
  end
  DECK.end_window()
end

-- Schmal am rechten Rand neben den Listen des Spiels.
local function small(t)
  local me = (game.party or {})[1]
  if not me then return end
  local offers = {}
  for _, o in ipairs(t.offers or {}) do
    if o.category and o.category <= 9 then offers[#offers + 1] = o end
  end
  if #offers == 0 then return end
  local sc = game.screen
  local k = DECK.z()
  ui.set_next_window_pos(sc.x + sc.w - 2 * k, sc.y + 12 * k, "always", 1, 0)
  if DECK.begin_window("Deck UI Handel", { no_title = true, auto_resize = true, no_inputs = true, no_saved = true, no_scrollbar = true }, k) then
    ui.text_colored(DECK.C.accent, "Für dich")
    for _, o in ipairs(offers) do
      local info = DECK.item_info(o.category, o.id)
      local r = info and DECK.judge(info, me)
      DECK.icon_before(DECK.item_icon(o.category, o.id))
      ui.text(tostring(o.name or (info and info.name) or "?") .. ((o.count or 1) > 1 and (" x" .. o.count) or ""))
      if r then
        local t2, col = DECK.judge_text(r)
        t2 = t2:gsub("Ausweichen", "Ausw.")
        ui.text_colored(col, " " .. t2)
      end
    end
  end
  DECK.end_window()
end

on("load", function() T.replacing = false end)

on("hotkey", function(id)
  if id ~= "nav_cancel" or not T.active then return end
  if T.want then reset() else menu.close() end
end)

on("frame", function()
  local m = menu.current()
  local open = m and m.id == "trade"
  local tr = game.valid and game.trade or nil
  local now = ui.time()
  if not open then
    T.released, T.release_at, T.none_since = false, nil, nil
    reset()
    DECK.focus_reset(T.focus)
  end
  if DECK.handover(T.release_at) then T.released, T.release_at = true, nil end
  -- Ohne Listen (Meldungen nach dem Tausch, Fragen) uebernimmt das Spiel wieder: nach einem Moment,
  -- damit sein Menue beim Oeffnen nicht aufblitzt.
  if open and not tr then T.none_since = T.none_since or now else T.none_since = nil end
  if game.dialog then T.dialog_t = now end
  local waiting = T.none_since and (game.dialog or now - T.none_since > 0.5 and now - (T.dialog_t or 0) > 1.2)
  local want = settings.deck_trade and not T.released and not (open and (m.page == "present" or waiting)) or false
  if want ~= T.replacing then
    if want then menu.replace("trade") else menu.release("trade") end
    T.replacing = want
  end
  T.active = T.replacing and open and tr and true or false
  DECK.trade_active = T.replacing and open and true or false
  if T.active then
    if input.navigate then input.navigate() end
    window(tr)
  elseif tr and settings.trade_help then
    small(tr)
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Tauschen und Handel")
  local c, v = ui.checkbox("Neues Tauschfenster statt der Listen des Spiels##dt", settings.deck_trade)
  if c then settings.deck_trade = v end
  c, v = ui.checkbox("In den Listen des Spiels: Ausrüstung mit deiner vergleichen##tr", settings.trade_help)
  if c then settings.trade_help = v end
end
