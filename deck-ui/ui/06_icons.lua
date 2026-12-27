-- Deck UI: Symbole fuer Zauber, Items und Ausruestung.
--
-- Die Bilder stammen aus Aether, einem Beispiel-Mod von Aura (CC0): skill_atlas (16 x 19, Feld =
-- Nummer des Zaubers), item_atlas (16 x 28, Kategorien 10-15) und gear_atlas (eine Reihe: sechs
-- Waffenarten, Kopf, Koerper, Haende, Beine = Kategorien 0-9).

settings.default{ icons = true }

local ITEM_RANGE = { [10] = { 0, 24 }, [11] = { 24, 72 }, [12] = { 96, 34 }, [13] = { 130, 3 }, [14] = { 133, 22 }, [15] = { 155, 291 } }
local cache = {}

local function cell(file, i, cols, rows)
  local c, r = i % cols, i // cols
  return { file, c / cols, r / rows, (c + 1) / cols, (r + 1) / rows }
end

-- Ein Symbol { datei, u0, v0, u1, v1 } oder nil (keines, oder in den Optionen aus).
function DECK.skill_icon(id)
  if not settings.icons or math.type(id) ~= "integer" or id < 1 or id >= 304 then return nil end
  cache[id] = cache[id] or cell("icons/skill_atlas.png", id, 16, 19)
  return cache[id]
end

function DECK.item_icon(cat, id)
  if not settings.icons or math.type(cat) ~= "integer" or cat < 0 then return nil end
  if cat <= 9 then
    local k = "g" .. cat
    cache[k] = cache[k] or cell("icons/gear_atlas.png", cat, 10, 1)
    return cache[k]
  end
  local r = ITEM_RANGE[cat]
  if not r or math.type(id) ~= "integer" or id < 0 or id >= r[2] then return nil end
  local k = "i" .. (r[1] + id)
  cache[k] = cache[k] or cell("icons/item_atlas.png", r[1] + id, 16, 28)
  return cache[k]
end

local FULL, DIM = ui.rgba(255, 255, 255, 255), ui.rgba(185, 185, 195, 205)

-- In eine Zeichenliste, s Pixel gross.
function DECK.draw_icon(dl, icon, x, y, s, dim)
  dl:image(icon[1], x, y, x + s, y + s, dim and DIM or FULL, icon[2], icon[3], icon[4], icon[5])
end

-- Im Fenster vor den naechsten Text (gleiche Zeile), so hoch wie die Schrift.
function DECK.icon_before(icon)
  if not icon then return end
  local _, th = ui.text_size("Ag")
  ui.image(icon[1], th, th, FULL, icon[2], icon[3], icon[4], icon[5])
  ui.same_line()
end

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Symbole")
  local c, v = ui.checkbox("Symbole für Zauber, Items und Ausrüstung##ic", settings.icons)
  if c then settings.icons = v end
end
