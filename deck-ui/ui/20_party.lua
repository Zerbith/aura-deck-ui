-- Deck UI, Teil 2: kompakte Gruppenanzeige statt der grossen Leiste unten.
--
-- Links schmale Zeilen: Name, Level und Klasse, HP- und SP-Balken mit Zahlen, Zustaende als
-- kurze Schilder. Wenig HP: der Balken wird gelb, dann rot; bewusstlos: deutlich markiert.
-- Waehrend ein Menue offen ist, zeigt das Spiel wieder seine eigene Leiste (dort gehoert sie hin).

settings.default{
  party = true,
  party_x = 0.012,       -- linker Rand (Anteil der Bildbreite)
  party_y = 0.58,        -- Oberkante (Anteil der Bildhoehe)
  party_width = 230,
  party_size = 1.0,
  party_infection = true, -- Kites Virus-Infektion (Data Drain) an seinem Gesicht
  party_portrait = true, -- Gesicht aus dem 3D-Modell (sonst das Menuebild des Spiels)
}

local function hide_game_panels(on)
  if on then
    hud.hide("party_panels"); hud.hide("conditions")
  else
    hud.show("party_panels"); hud.show("conditions")
  end
end

local function hp_colors(frac)
  local C = DECK.C
  if frac <= 0.25 then return C.hp_low, C.hp_low2 end
  if frac <= 0.5 then return C.hp_mid, C.hp_mid2 end
  return C.hp, C.hp2
end

-- Kites Virus-Infektion durch Data Drain: { anteil 0..1, prozent, farbe } oder nil (nicht Kite, oder
-- er kann noch keinen Data Drain). Stufen wie im Spiel: ab 60 Vorsicht, ab 80 Gefahr (pulsiert).
local function infection(c)
  local p = game.player
  if not (settings.party_infection and p and p.key == c.key and p.infection) then return nil end
  local can = p.infection > 0
  for _, sk in ipairs(p.skills or {}) do if sk.kind == "data_drain" then can = true break end end
  if not can then return nil end
  local f = math.max(0, math.min(1, p.infection / math.max(1, p.infection_max or 100)))
  local col = DECK.C.good
  if p.infection_level == "warning" then col = DECK.C.gold
  elseif p.infection_level == "danger" then col = ui.rgba(255, 80, 70, math.floor(150 + 105 * math.abs(math.sin(ui.time() * 4)))) end
  return { f = f, text = math.floor(f * 100 + 0.5) .. "%", col = col }
end

-- Ein kleines Virus: Kugel mit Stacheln.
local function virus(dl, x, y, r, col)
  for i = 0, 7 do
    local a = i * math.pi / 4
    dl:line(x + math.cos(a) * r * 0.5, y + math.sin(a) * r * 0.5, x + math.cos(a) * r, y + math.sin(a) * r, col, math.max(1, r * 0.22))
  end
  dl:circle_filled(x, y, r * 0.62, col)
end

-- Symbol, Prozent und ein Balken dahinter, in einem Streifen.
local function draw_infection(dl, inf, x, y, w, h, z)
  dl:rect_filled(x, y, x + w, y + h, ui.rgba(8, 12, 20, 225))
  dl:rect_filled(x, y + h - 2.5 * z, x + w * inf.f, y + h, inf.col)
  local r = h * 0.36
  virus(dl, x + r + 2 * z, y + (h - 2 * z) / 2, r, inf.col)
  local px = DECK.px(z) * 0.78
  local tw, th = DECK.tsize(inf.text, px)
  DECK.text(dl, x + w - tw - 3 * z, y + (h - 2 * z - th) / 2, inf.col, inf.text, px)
end

-- Eine Zeile; gibt ihre Hoehe zurueck.
local function member(dl, c, x, y, w, z)
  local C = DECK.C
  local px = DECK.px(z)
  local spx = px * 0.85
  local pad = 6 * z
  local _, lh = DECK.tsize("Ag", px)
  local _, slh = DECK.tsize("Ag", spx)
  local dead = c.dead or (c.conditions and c.conditions.dead) or (c.hp or 0) <= 0
  local hp_frac = (c.hp or 0) / math.max(1, c.hp_max or 1)
  local conds = {}
  for _, def in ipairs(DECK.CONDITIONS) do
    if c.conditions and c.conditions[def[1]] then conds[#conds + 1] = def end
  end
  local hp_h, sp_h = 15 * z, 12 * z
  local h = pad + lh + 3 * z + hp_h + 3 * z + sp_h + pad + (#conds > 0 and (slh + 6 * z) or 0)

  -- Rahmen; bei wenig HP pulsiert der Rand rot.
  local edge, thick = C.panel_edge, 1
  if dead then
    edge, thick = C.dead, 2
  elseif hp_frac <= 0.25 then
    local a = math.floor(140 + 110 * math.abs(math.sin(ui.time() * 4)))
    edge = ui.rgba(230, 70, 60, a)
  end
  DECK.panel(dl, x, y, w, h, z, edge, thick)

  local inf = infection(c)
  -- Ohne Gesicht: das Symbol klein ueber der rechten oberen Ecke.
  if inf and not (settings.party_portrait and c.portrait and c.portrait.file) then
    draw_infection(dl, inf, x + w - 52 * z, y - 15 * z, 52 * z, 15 * z, z)
  end
  -- Das Gesicht links; der Rest rueckt nach rechts.
  local p = settings.party_portrait and c.portrait
  if p and p.file then
    local s = lh + hp_h + sp_h + 6 * z
    local ix, iy = x + pad, y + pad
    dl:rect_gradient(ix, iy, ix + s, iy + s, C.btn, C.btn, C.clear, C.clear)
    dl:game_image(p.file, p.texture, ix, iy, ix + s, iy + s, dead and ui.rgba(120, 90, 90, 255) or C.white, p.u0, p.v0, p.u1, p.v1)
    dl:rect(ix, iy, ix + s, iy + s, C.panel_edge, 0, 1)
    if inf then draw_infection(dl, inf, ix, iy + s - 15 * z, s, 15 * z, z); inf = nil end
    x, w = x + s + pad, w - s - pad
  end

  -- Name links, Level und Klasse rechts.
  local job = DECK.JOB[c.job_name or ""] or ""
  local right = "Lv " .. tostring(c.level or "?") .. (job ~= "" and (" " .. job) or "")
  local rw = DECK.tsize(right, spx)
  -- Lange Namen erst etwas kleiner, dann gekuerzt.
  local room = w - 2 * pad - rw - 5 * z
  local npx = px
  while npx > px * 0.64 and DECK.tsize(c.name or "?", npx) > room do npx = npx * 0.96 end
  local name = DECK.fit(c.name, room, npx)
  local ty = y + pad
  DECK.text(dl, x + pad, ty + (px - npx) * 0.6, dead and C.dead or C.text, name, npx)
  DECK.text(dl, x + w - pad - rw, ty + (lh - slh) / 2, C.dim, right, spx)

  -- HP und SP.
  local by = ty + lh + 3 * z
  local bw = w - 2 * pad
  if dead then
    DECK.bar(dl, x + pad, by, bw, hp_h, 0, C.hp, C.hp2, nil)
    local t = "BEWUSSTLOS"
    local tw, th = DECK.tsize(t, spx)
    DECK.text(dl, x + pad + (bw - tw) / 2, by + (hp_h - th) / 2, C.dead, t, spx)
  else
    local c1, c2 = hp_colors(hp_frac)
    DECK.bar(dl, x + pad, by, bw, hp_h, hp_frac, c1, c2,
      tostring(c.hp or 0) .. " / " .. tostring(c.hp_max or 0), spx, "hp" .. tostring(c.key))
  end
  local sy = by + hp_h + 3 * z
  if (c.sp_max or 0) > 0 then
    DECK.bar(dl, x + pad, sy, bw, sp_h, (c.sp or 0) / math.max(1, c.sp_max), C.sp, C.sp2,
      tostring(c.sp or 0) .. " / " .. tostring(c.sp_max), spx * 0.9, "sp" .. tostring(c.key))
  end

  -- Zustaende als Schilder.
  if #conds > 0 then
    local cx = x + pad
    local cy = sy + sp_h + 4 * z
    for _, def in ipairs(conds) do
      local tw = DECK.tsize(def[2], spx)
      if cx + tw + 8 * z > x + w - pad then break end
      dl:rect_filled(cx, cy, cx + tw + 8 * z, cy + slh + 2 * z, def[3], 3 * z)
      DECK.text(dl, cx + 4 * z, cy + 1 * z, C.text, def[2], spx)
      cx = cx + tw + 12 * z
    end
  end
  return h
end

on("frame", function()
  local on = settings.party and DECK.playing()
  local m = menu.current()
  local menu_open = m ~= nil
  -- Die Leiste des Spiels bleibt weg (auch bei Warp, Szenen und Ladepausen, sonst blitzt sie
  -- auf); zurueck nur, wenn ein Menue des Spiels offen ist, das Deck UI nicht selbst zeichnet.
  local ours = m and ((m.id == "personal" and DECK.menu_active ~= false) or m.id == "gate" or (m.id == "trade" and DECK.trade_active))
  hide_game_panels(settings.party and (not menu_open or ours))
  DECK.party_right = nil
  if not on or menu_open then return end
  local party = game.party
  if not party or #party == 0 then return end
  local sc = game.screen
  local z = DECK.z(settings.party_size)
  local dl = ui.draw_list("background")
  local x = sc.x + sc.w * settings.party_x
  local y = sc.y + sc.h * settings.party_y
  local w = settings.party_width * z
  if settings.party_x < 0.3 then DECK.party_right = x + w end
  for _, c in ipairs(party) do
    y = y + member(dl, c, x, y, w, z) + 5 * z
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Gruppenanzeige")
  local c, v = ui.checkbox("Kompakte Gruppe statt der Leiste unten##p", settings.party)
  if c then settings.party = v end
  c, v = ui.checkbox("Virus-Infektion an Kites Gesicht (Data Drain)##p", settings.party_infection)
  if c then settings.party_infection = v end
  c, v = ui.checkbox("Gesichter zeigen##p", settings.party_portrait)
  if c then settings.party_portrait = v end
  c, v = ui.slider("Links/rechts##p", settings.party_x, 0.0, 0.8, "%.3f")
  if c then settings.party_x = v end
  c, v = ui.slider("Höhe auf dem Bild##p", settings.party_y, 0.05, 0.9, "%.2f")
  if c then settings.party_y = v end
  c, v = ui.slider_int("Breite##p", settings.party_width, 160, 360)
  if c then settings.party_width = v end
  c, v = ui.slider("Größe##p", settings.party_size, 0.6, 1.6, "%.2f")
  if c then settings.party_size = v end
end
