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
  target_weak = true,
}

-- Woran eine Gegnerart schwach ist (das Element, das doppelten Schaden machen kann). Das Spiel sagt
-- es nur am Chaos Gate; die Mod bringt eine Liste mit und merkt sich, was sie dort Neues sieht.
local KNOWN = {
  [1] = "Darkness", [3] = "Darkness", [5] = "Darkness", [12] = "Darkness", [14] = "Earth",
  [19] = "Earth", [37] = "Fire", [38] = "Thunder", [49] = "Wood", [51] = "Wood", [67] = "Earth",
  [68] = "Earth", [80] = "Fire", [81] = "Fire", [83] = "Fire", [87] = "Fire", [90] = "Thunder",
  [105] = "Wood", [113] = "Wood", [117] = "Fire", [118] = "Fire", [122] = "Fire", [130] = "Wood",
  [139] = "Wood", [144] = "Wood", [151] = "Water", [152] = "Water", [168] = "Water", [171] = "Water",
  [175] = "Water", [179] = "Darkness", [183] = "Darkness", [194] = "Water", [199] = "Water",
  [219] = "Earth", [220] = "Earth", [223] = "Earth", [226] = "Earth", [228] = "Earth", [230] = "Wood",
  [233] = "Wood", [246] = "Thunder", [252] = "Thunder", [280] = "Thunder", [281] = "Thunder",
  [287] = "Thunder",
}
function DECK.learn_weak(enemies)
  local mine
  for _, e in ipairs(enemies or {}) do
    if e.kind and e.weak_to and KNOWN[e.kind] ~= e.weak_to then
      mine = mine or settings.enemy_weak or {}
      local k = "k" .. e.kind -- (mit Buchstaben: reine Zahlen kommen aus der Datei als Text zurueck)
      if mine[k] ~= e.weak_to then mine[k] = e.weak_to; settings.enemy_weak = mine end
    end
  end
end
local function weak_of(e)
  local mine = settings.enemy_weak
  return e and e.id and (mine and mine["k" .. e.id] or KNOWN[e.id]) or nil
end

local function enemy_target()
  local t = game.target
  if not t or t.dead then return nil end
  for _, e in ipairs(game.enemies or {}) do
    if e.key == t.key then return e end
  end
  return nil
end

-- Fuer die Schnellleiste (40_quickcast.lua): die Schwaeche dessen, auf den ein Zauber jetzt ginge
-- (Kites Ziel, sonst der naechste Gegner).
local function aim_weak()
  if not settings.target_weak then return nil end
  local e = enemy_target()
  if not e then
    for _, x in ipairs(game.enemies or {}) do
      if not x.dead and (not e or (x.distance or 1e9) < (e.distance or 1e9)) then e = x end
    end
  end
  return weak_of(e)
end

on("frame", function()
  DECK.aim_weak = aim_weak()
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
  local weak = settings.target_weak and weak_of(e)
  local rows = (weak and 1 or 0) + ((pb or e.drainable) and 1 or 0)
  local h = pad + lh + 4 * z + bar_h + pad + rows * (lh + 4 * z)

  DECK.panel(dl, x, y, w, h, z, pb and C.pb or nil, pb and 2 or 1)

  local lv = "Lv " .. tostring(e.level or "?")
  local lw = DECK.tsize(lv, spx)
  DECK.text(dl, x + pad, y + pad, C.text, DECK.fit(e.name, w - 2 * pad - lw - 8 * z, px), px)
  DECK.text(dl, x + w - pad - lw, y + pad, C.dim, lv, spx)

  local frac = (e.hp or 0) / math.max(1, e.hp_max or 1)
  local by = y + pad + lh + 4 * z
  DECK.bar(dl, x + pad, by, w - 2 * pad, bar_h, frac, C.hp_low, C.hp_low2,
    tostring(math.floor(frac * 100 + 0.5)) .. "%", spx, "e" .. tostring(e.key))

  local ty = by + bar_h + 4 * z
  if weak then
    local t = "schwach gegen "
    DECK.text(dl, x + pad, ty, C.dim, t, spx)
    DECK.text(dl, x + pad + DECK.tsize(t, spx), ty, DECK.EL_COL[weak] or C.text, DECK.stat_de(weak), spx)
    ty = ty + lh + 4 * z
  end
  if pb or e.drainable then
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
  c, v = ui.checkbox("Schwäche zeigen, passende Zauber in der Leiste hervorheben##t", settings.target_weak)
  if c then settings.target_weak = v end
  c, v = ui.slider("Höhe auf dem Bild##t", settings.target_y, 0.0, 0.5, "%.2f")
  if c then settings.target_y = v end
  c, v = ui.slider_int("Breite##t", settings.target_width, 200, 520)
  if c then settings.target_width = v end
  c, v = ui.slider("Größe##t", settings.target_size, 0.6, 1.6, "%.2f")
  if c then settings.target_size = v end
end
