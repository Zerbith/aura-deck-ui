-- Deck UI, Teil 3: schlanke Zielanzeige oben in der Mitte (statt der Zielanzeige des Spiels).
--
-- Name und Level, HP-Balken mit Prozent, Protect Break mit seiner Restzeit, und "DATA DRAIN!",
-- sobald das Spiel Data Drain anbieten wuerde. Nur fuer Gegner; andere Ziele (Gruppe, Leute)
-- behalten die Anzeige des Spiels.

settings.default{
  target = true,
  target_y = 0.06,
  target_width = 320,
  target_size = 1.0,
}

local function enemy_target()
  local t = game.target
  if not t or t.dead then return nil end
  for _, e in ipairs(game.enemies or {}) do
    if e.key == t.key then return e end
  end
  return nil
end

on("frame", function()
  local on = settings.target and DECK.playing() and menu.current() == nil
  local e = on and enemy_target() or nil
  if e then hud.hide("target") else hud.show("target") end
  if not e then return end

  local C = DECK.C
  local sc = game.screen
  local z = DECK.z(settings.target_size)
  local px = DECK.px(z)
  local spx = px * 0.85
  local dl = ui.draw_list("background")
  local w = settings.target_width * z
  local x = sc.x + (sc.w - w) / 2
  local y = sc.y + sc.h * settings.target_y
  local pad = 6 * z
  local _, lh = DECK.tsize("Ag", px)
  local pb = e.protect_break
  local bar_h = 15 * z
  local h = pad + lh + 4 * z + bar_h + pad + ((pb or e.drainable) and (lh + 4 * z) or 0)

  local fest = DECK.locked and DECK.locked(e.key) -- (35_combat.lua: R3)
  DECK.panel(dl, x, y, w, h, z, pb and C.pb or fest and C.gold or nil, (pb or fest) and 2 or 1)

  local lv = "Lv " .. tostring(e.level or "?")
  local lw = DECK.tsize(lv, spx)
  DECK.text(dl, x + pad, y + pad, C.text, DECK.fit(e.name, w - 2 * pad - lw - 8 * z, px), px)
  DECK.text(dl, x + w - pad - lw, y + pad, C.dim, lv, spx)
  if fest then
    local fw, fh = DECK.tsize("FEST", spx)
    DECK.panel(dl, x - fw - 16 * z, y, fw + 12 * z, fh + 8 * z, z, C.gold, 2)
    DECK.text(dl, x - fw - 10 * z, y + 4 * z, C.gold, "FEST", spx)
  end

  local frac = (e.hp or 0) / math.max(1, e.hp_max or 1)
  local by = y + pad + lh + 4 * z
  DECK.bar(dl, x + pad, by, w - 2 * pad, bar_h, frac, C.hp_low, C.hp_low2,
    tostring(math.floor(frac * 100 + 0.5)) .. "%", spx, "e" .. tostring(e.key))

  if pb or e.drainable then
    local ty = by + bar_h + 4 * z
    if pb then
      -- Restzeit: das Spiel zaehlt 60 je Sekunde.
      DECK.text(dl, x + pad, ty, C.pb, "PROTECT BREAK  " .. string.format("%.1f", pb / 60) .. " s", spx)
    end
    if e.drainable then
      local t = "DATA DRAIN!"
      local tw = DECK.tsize(t, px)
      local a = math.floor(160 + 95 * math.abs(math.sin(ui.time() * 5)))
      DECK.text(dl, x + w - pad - tw, ty, ui.rgba(120, 230, 255, a), t, px)
    end
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Zielanzeige")
  local c, v = ui.checkbox("Schlanke Zielanzeige für Gegner##t", settings.target)
  if c then settings.target = v end
  c, v = ui.slider("Höhe auf dem Bild##t", settings.target_y, 0.0, 0.5, "%.2f")
  if c then settings.target_y = v end
  c, v = ui.slider_int("Breite##t", settings.target_width, 200, 520)
  if c then settings.target_width = v end
  c, v = ui.slider("Größe##t", settings.target_size, 0.6, 1.6, "%.2f")
  if c then settings.target_size = v end
end
