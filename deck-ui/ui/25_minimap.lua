-- Deck UI, Teil 3b: Mitspieler auf der Minimap.
--
-- Eine eigene Minimap oben rechts: das Kartenbild des Spiels (mit dem Vulkan-Renderer; sonst ein
-- dunkler Radar), die Zeichen des Spiels (Portale, Treppen, Dungeon-Eingaenge), Kites Pfeil, und
-- farbige, beschriftete Punkte fuer die Gruppe und andere Spieler. Gibt es das Kartenbild, wird
-- die Minimap des Spiels ausgeblendet; sonst bleibt sie, und der Radar steht darunter.
-- Ohne Karte (im Kampf, in Szenen) zeigt das Spiel, was es sonst zeigt.

settings.default{
  minimap = true,
  minimap_size = 190,
  minimap_y = 0.02,
  minimap_names = true,
  minimap_town_zoom = 1.6, -- Staedte: hineingezoomt, damit das Bild die Box fuellt
}

-- Das Spiel malt das Kartenbild erst, wenn eine Mod danach fragt (dann eine Sekunde lang): die
-- ersten Fragen geben false. Darum jedes Bild fragen und erst nach 2 s ohne Bild auf den Radar.
local MM = { picture = true, ok_at = 0, since = 0 }
on("area", function() MM.picture, MM.since = true, 0 end)

local DOT = {
  party = ui.rgba(80, 220, 120, 255),
  player = ui.rgba(90, 170, 255, 255),
  kite = ui.rgba(60, 235, 255, 255),   -- tuerkis: hebt sich von gelben Strassen ab
  shop = ui.rgba(255, 140, 60, 255),
  service = ui.rgba(255, 110, 200, 255),
  portal = ui.rgba(200, 120, 255, 255),
  stairs = ui.rgba(240, 240, 240, 255),
  other = ui.rgba(255, 170, 80, 255),
}

-- Weltposition -> Punkt im Rechteck der Karte (nil, wenn das Spiel es nicht umrechnen kann).
-- Ausschnitt des Kartenbilds, der gezeigt wird (in Staedten hineingezoomt, um Kite herum).
local VIEW = { u0 = 0, v0 = 0, s = 1 }
local function proj(u, v, x, y, size)
  return x + (u - VIEW.u0) / VIEW.s * size, y + (v - VIEW.v0) / VIEW.s * size
end

local function to_rect(px, py, x, y, size)
  local u, v = game.map_to_picture(px, py)
  if not u then return nil end
  return proj(u, v, x, y, size)
end

-- Haendler und Dienste in der Stadt: Kuerzel im Kaestchen.
local SERVICE = { merchant = "H", elf_shop = "E", save_keeper = "S", breeder = "Z", spring = "Q" }

-- Ein Punkt am Rand festhalten, wenn er ausserhalb liegt (dann zeigt er die Richtung).
local function clamp(sx, sy, x, y, size, m)
  local outside = sx < x + m or sx > x + size - m or sy < y + m or sy > y + size - m
  sx = math.max(x + m, math.min(x + size - m, sx))
  sy = math.max(y + m, math.min(y + size - m, sy))
  return sx, sy, outside
end

-- Namen, die sich ueberdecken wuerden, weglassen (die Gruppe wird zuerst gezeichnet).
local labels = {}
local function label_free(x1, y1, x2, y2)
  for _, l in ipairs(labels) do
    if x1 < l[3] and x2 > l[1] and y1 < l[4] and y2 > l[2] then return false end
  end
  labels[#labels + 1] = { x1, y1, x2, y2 }
  return true
end

local function draw_dot(dl, sx, sy, r, col, name, outside, k)
  if outside then
    dl:circle(sx, sy, r + 2 * k, col, 2 * k)
  end
  dl:circle_filled(sx, sy, r, col)
  dl:circle(sx, sy, r, ui.rgba(0, 0, 0, 220), 1.5 * k)
  if name and settings.minimap_names then
    local px = DECK.px(k) * 0.8
    local tw, th = DECK.tsize(name, px)
    if not label_free(sx - tw / 2 - 3 * k, sy - r - th - 3 * k, sx + tw / 2 + 3 * k, sy - r - 1 * k) then return end
    dl:rect_filled(sx - tw / 2 - 3 * k, sy - r - th - 3 * k, sx + tw / 2 + 3 * k, sy - r - 1 * k, ui.rgba(0, 0, 0, 160), 3 * k)
    DECK.text(dl, sx - tw / 2, sy - r - th - 2 * k, col, name, px)
  end
end

-- Beim Haendler, Speichern, Lager usw. liefert das Spiel kein Kartenbild (nur eine leere Box).
-- Im Original-Menue liegt dort die Liste des Schnellzaubers.
local function away_from(m)
  if m == nil or m.id == "gate" then return false end
  return not (m.id == "personal" and DECK.menu_active ~= false)
end

on("frame", function()
  local m = menu.current()
  local away = away_from(m)
  local map = settings.minimap and game.valid and not game.cutscene and not away and game.map or nil
  if not map then
    DECK.minimap_bottom = nil
    MM.since = 0 -- (nach Dialogen und Szenen blendet das Spiel die Karte erst ein: wieder kurz warten)
    -- Bei offenem Menue bleibt die Karte des Spiels versteckt (sonst erscheint sie gross).
    if settings.minimap and MM.picture and menu.current() ~= nil and not game.cutscene then
      hud.hide("minimap"); hud.hide("map_arrow")
    else
      hud.show("minimap"); hud.show("map_arrow")
    end
    return
  end
  local sc = game.screen
  local k = DECK.z()
  local size = settings.minimap_size * k
  local dl = ui.draw_list("background")
  local x = sc.x + sc.w - size - 12 * k
  local y = sc.y + sc.h * settings.minimap_y

  -- Mit Kartenbild: unsere ersetzt die des Spiels. Ohne: Radar unter der des Spiels.
  local now = ui.time()
  if MM.since == 0 then MM.since = now end
  dl:rect_filled(x - 3 * k, y - 3 * k, x + size + 3 * k, y + size + 3 * k, ui.rgba(0, 0, 0, 170), 6 * k)
  VIEW.u0, VIEW.v0, VIEW.s = 0, 0, 1
  local zoom = map.kind == "town" and settings.minimap_town_zoom or 1
  if zoom > 1 and map.kite then
    local s = 1 / zoom
    VIEW.s = s
    VIEW.u0 = math.max(0, math.min(1 - s, (map.kite.u or 0.5) - s / 2))
    VIEW.v0 = math.max(0, math.min(1 - s, (map.kite.v or 0.5) - s / 2))
  end
  if dl:map_image(x, y, x + size, y + size, ui.rgba(255, 255, 255, 255),
      VIEW.u0, VIEW.v0, VIEW.u0 + VIEW.s, VIEW.v0 + VIEW.s) then MM.ok_at = now end
  MM.picture = (now - MM.ok_at < 2) or (now - MM.since < 2)
  DECK.minimap_bottom = y + size + 8 * k -- (der Quest-Tracker setzt sich darunter)
  if MM.picture then
    hud.hide("minimap"); hud.hide("map_arrow")
  else
    hud.show("minimap"); hud.show("map_arrow")
    y = y + size + 20 * k -- (unter der Minimap des Spiels)
    DECK.minimap_bottom = y + size + 8 * k
    dl:rect_filled(x, y, x + size, y + size, ui.rgba(8, 12, 20, 170), 6 * k)
    dl:circle(x + size / 2, y + size / 2, size * 0.25, ui.rgba(120, 170, 220, 60), 1)
    dl:circle(x + size / 2, y + size / 2, size * 0.48, ui.rgba(120, 170, 220, 60), 1)
  end
  dl:rect(x, y, x + size, y + size, DECK.C.panel_edge, 0, 1.5 * k)
  DECK.corners(dl, x - 3 * k, y - 3 * k, size + 6 * k, size + 6 * k, k)

  -- Die Zeichen des Spiels. Mit Bild sind Portale und Treppen darauf, die Orte der Stadt nicht.
  for _, ic in ipairs(map.icons or {}) do
    if not MM.picture or ic.kind == "place" then
      local sx, sy = proj(ic.u, ic.v, x, y, size)
      if sx >= x and sx <= x + size and sy >= y and sy <= y + size then
        local col = (ic.kind == "portal" and DOT.portal) or ((ic.kind == "up" or ic.kind == "down") and DOT.stairs)
          or (ic.kind == "place" and DOT.shop) or DOT.other
        dl:rect_filled(sx - 4 * k, sy - 4 * k, sx + 4 * k, sy + 4 * k, col, 2 * k)
        dl:rect(sx - 4 * k, sy - 4 * k, sx + 4 * k, sy + 4 * k, ui.rgba(0, 0, 0, 230), 2 * k, 1.5 * k)
      end
    end
  end

  -- Haendler, Elfen-Laden, Speicherpunkt, Zucht, Quelle (die naechsten, die das Spiel kennt).
  for _, n in ipairs(game.npcs or {}) do
    local tag = SERVICE[n.kind]
    if tag and n.pos then
      local sx, sy = to_rect(n.pos.x, n.pos.y, x, y, size)
      if sx and sx >= x and sx <= x + size and sy >= y and sy <= y + size then
        local px = DECK.px(k) * 0.75
        local tw, th = DECK.tsize(tag, px)
        local col = n.kind == "merchant" and DOT.shop or DOT.service
        local r = math.max(tw, th) / 2 + 2 * k
        dl:rect_filled(sx - r, sy - r, sx + r, sy + r, col, 3 * k)
        dl:rect(sx - r, sy - r, sx + r, sy + r, ui.rgba(0, 0, 0, 230), 3 * k, 1.5 * k)
        DECK.text(dl, sx - tw / 2, sy - th / 2, ui.rgba(0, 0, 0, 255), tag, px)
      end
    end
  end

  labels = {}
  -- Die Gruppe (ohne Kite).
  local me = game.player and game.player.key
  for _, c in ipairs(game.party or {}) do
    if c.key ~= me and c.pos then
      local sx, sy = to_rect(c.pos.x, c.pos.y, x, y, size)
      if sx then
        local out
        sx, sy, out = clamp(sx, sy, x, y, size, 7 * k)
        draw_dot(dl, sx, sy, 5 * k, c.dead and DECK.C.dead or DOT.party, c.name, out, k)
      end
    end
  end

  -- Andere Spieler in der Naehe (nicht in der Gruppe).
  for _, n in ipairs(game.npcs or {}) do
    if n.kind == "player" and n.pos then
      local sx, sy = to_rect(n.pos.x, n.pos.y, x, y, size)
      if sx then
        local out
        sx, sy, out = clamp(sx, sy, x, y, size, 6 * k)
        draw_dot(dl, sx, sy, 4 * k, DOT.player, n.name, out, k)
      end
    end
  end

  -- Kite: Pfeil in Blickrichtung.
  if map.kite then
    local kx, ky = proj(map.kite.u, map.kite.v, x, y, size)
    kx, ky = clamp(kx, ky, x, y, size, 7 * k)
    local f = map.kite.facing or 0
    -- Wie das Spiel: um -facing gedreht; bei 0 oben (Felder, Dungeons), in Staedten unten.
    local dx, dy = -math.sin(f), -math.cos(f)
    if map.kind == "town" then dx, dy = -dx, -dy end
    local r = 8 * k
    -- dunkler Rand: ein groesseres schwarzes Dreieck dahinter
    local R = r + 2.5 * k
    dl:triangle_filled(kx + dx * R, ky + dy * R,
      kx - dx * R * 0.6 + dy * R * 0.6, ky - dy * R * 0.6 - dx * R * 0.6,
      kx - dx * R * 0.6 - dy * R * 0.6, ky - dy * R * 0.6 + dx * R * 0.6, ui.rgba(0, 0, 0, 255))
    dl:triangle_filled(kx + dx * r, ky + dy * r,
      kx - dx * r * 0.6 + dy * r * 0.6, ky - dy * r * 0.6 - dx * r * 0.6,
      kx - dx * r * 0.6 - dy * r * 0.6, ky - dy * r * 0.6 + dx * r * 0.6, DOT.kite)
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Minimap")
  local c, v = ui.checkbox("Eigene Minimap mit Mitspielern##m", settings.minimap)
  if c then settings.minimap = v end
  c, v = ui.checkbox("Namen an den Punkten##m", settings.minimap_names)
  if c then settings.minimap_names = v end
  c, v = ui.slider_int("Größe##m", settings.minimap_size, 120, 320)
  if c then settings.minimap_size = v end
  c, v = ui.slider("Höhe auf dem Bild##m", settings.minimap_y, 0.0, 0.5, "%.2f")
  if c then settings.minimap_y = v end
  c, v = ui.slider("Zoom in Städten##m", settings.minimap_town_zoom, 1.0, 3.0, "%.1f")
  if c then settings.minimap_town_zoom = v end
  ui.text_disabled(not MM.picture and "Kein Kartenbild (nur mit Vulkan): Radar unter der Karte des Spiels." or "")
end
