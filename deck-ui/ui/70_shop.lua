-- Deck UI, Teil 7: Laden mit Vergleich.
--
-- Beim Ausruestungshaendler erscheint neben der Liste ein Fenster:
--   - das markierte Teil: was es fuer jeden in der Gruppe aendert (+ gruen, - rot), oder warum
--     er es nicht tragen kann (nicht ausruestbar);
--   - darunter alle Teile des Ladens, die fuer jemanden besser sind als das Getragene.
-- Bedient wird weiter das Menue des Spiels (Steuerkreuz, A); das Fenster zeigt nur an.

settings.default{ shop_help = true }

local function stat_short(name)
  return (DECK.stat_de(name):gsub("Ausweichen", "Ausw."))
end

-- Die Unterschiede zum getragenen Teil, zwei nebeneinander.
local function diff_lines(r, col2)
  local n = 0
  for _, d in ipairs(r.diffs) do
    if d[2] ~= 0 then
      n = n + 1
      if n % 2 == 0 then ui.same_line(col2) end
      ui.text_colored(DECK.diff_col(d), string.format("  %+d %s", d[2], stat_short(d[1])))
    end
  end
  if n == 0 then ui.text_disabled("  gleiche Werte") end
  return math.max(1, math.ceil(n / 2)) + DECK.skill_lines(r)
end

on("frame", function()
  if not (settings.shop_help and game.valid) then return end
  local m = menu.current()
  local shop = game.shop
  if not (m and m.id == "shop" and shop and shop.kind == "equipment") then return end
  -- Stueckzahl und Bestaetigung (Text ohne Namen): das Spiel zeigt sie genau an dieser Stelle.
  local d = game.dialog
  if (m.page == "buy" or m.page == "sell") and d and not d.speaker then return end
  local party = game.party or {}
  if #party == 0 then return end

  local sc = game.screen
  local k = DECK.z()
  local w = 300 * k
  ui.set_next_window_pos(sc.x + sc.w - 12 * k, sc.y + 12 * k, "always", 1, 0)
  ui.set_next_window_size(w, 0, "always")
  if DECK.begin_window("Deck UI Laden", { no_title = true, auto_resize = true, no_inputs = true, no_saved = true, no_scrollbar = true }, k) then
    local used = 0 -- (Zeilen bisher: das Fenster soll nicht ins Hilfefeld unten ragen)
    local it = (m.page == "buy" or m.page == nil) and DECK.help_item(shop.items) or nil
    if it and it.category <= 9 then
      DECK.icon_before(DECK.item_icon(it.category, it.id))
      ui.text_colored(DECK.C.accent, it.name)
      local lv = DECK.suggested_level(it)
      if lv then
        ui.same_line()
        ui.text_colored(DECK.C.dim, " ab Lv " .. lv)
      end
      for _, c in ipairs(party) do
        local r = DECK.judge(it, c)
        if r then
          local kind = DECK.armour_type(it)
          used = used + 1
          ui.text(c.name or "?")
          ui.same_line()
          if r.ok then
            ui.text_colored(DECK.C.dim, r.worn and ("statt " .. r.worn.name) or "noch nichts getragen")
            used = used + diff_lines(r, w * 0.5)
          else
            ui.text_colored(DECK.C.bad, r.why or "nicht ausrüstbar")
          end
        end
      end
      ui.separator()
      used = used + 1
    end

    -- Was in diesem Laden fuer wen besser ist.
    ui.text_colored(DECK.C.accent, "Verbesserungen hier")
    local left, more, any = 15 - used, 0, false
    for _, c in ipairs(party) do
      local head = false
      for _, s in ipairs(shop.items or {}) do
        local r = DECK.judge(s, c)
        if r and r.ok and r.better then
          any = true
          if left < (head and 1 or 2) then
            more = more + 1
          else
            if not head then ui.text_colored(DECK.C.gold, c.name or "?") left = left - 1 end
            head, left = true, left - 1
            DECK.icon_before(DECK.item_icon(s.category, s.id))
            ui.text(s.name)
            ui.same_line()
            local t, col = DECK.judge_text(r)
            ui.text_colored(col, (t:gsub("Ausweichen", "Ausw.")))
          end
        end
      end
    end
    if more > 0 then ui.text_disabled("  und " .. more .. " weitere") end
    if not any then ui.text_disabled("    nichts Besseres für die Gruppe") end
  end
  DECK.end_window()
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Laden")
  local c, v = ui.checkbox("Vergleich beim Ausrüstungshändler##sh", settings.shop_help)
  if c then settings.shop_help = v end
end
