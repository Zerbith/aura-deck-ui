-- Deck UI: gemeinsamer Stil und Helfer (Dateien laufen in Namensreihenfolge).
--
-- Ein Stil fuer alle Teile: Gesamtgroesse (Schrift und Rahmen zusammen), Deckkraft der
-- Hintergruende und eine Akzentfarbe fuer die Raender. Jedes Teil hat dazu seine eigene Groesse.
-- Angezeigte Texte haben Umlaute (UTF-8), Kommentare nicht.

DECK = DECK or { pages = {} }

settings.default{
  ui_scale = 1.0,     -- Gesamtgroesse aller Teile
  ui_opacity = 0.67,  -- Deckkraft der Hintergruende
  ui_accent = 1,      -- 1 Blau, 2 Gold, 3 Gruen, 4 Weiss
}

local ACCENTS = {
  { 90, 185, 235 }, { 230, 190, 110 }, { 110, 200, 140 }, { 210, 215, 225 },
}
DECK.ACCENT_NAMES = { "Blau", "Gold", "Grün", "Weiß" }

DECK.C = {
  text = ui.rgba(235, 240, 245, 255),
  dim = ui.rgba(140, 145, 155, 220),
  bar_bg = ui.rgba(30, 34, 44, 220),
  hp = ui.rgba(80, 200, 100, 255), hp2 = ui.rgba(40, 140, 60, 255),
  hp_low = ui.rgba(230, 70, 60, 255), hp_low2 = ui.rgba(150, 30, 30, 255),
  hp_mid = ui.rgba(230, 190, 60, 255), hp_mid2 = ui.rgba(160, 120, 20, 255),
  sp = ui.rgba(90, 150, 255, 255), sp2 = ui.rgba(40, 80, 180, 255),
  dead = ui.rgba(230, 70, 60, 255),
  gold = ui.rgba(255, 210, 110, 255),
  pb = ui.rgba(255, 140, 40, 255),
  good = ui.rgba(110, 220, 120, 255), bad = ui.rgba(240, 100, 90, 255),
  head = ui.rgba(150, 200, 255, 255),
  white = ui.rgba(255, 255, 255, 255),
  gloss = ui.rgba(255, 255, 255, 70), gloss_lo = ui.rgba(255, 255, 255, 12),
  trail = ui.rgba(255, 235, 200, 190), bar_edge = ui.rgba(0, 0, 0, 200), text_shadow = ui.rgba(0, 0, 0, 200),
}

-- Farben, die von den Einstellungen abhaengen: einmal je Bild neu (das erste frame-Ereignis).
local function restyle()
  local C = DECK.C
  local a = ACCENTS[settings.ui_accent] or ACCENTS[1]
  local op = math.max(0.1, math.min(1, settings.ui_opacity or 0.67))
  local function tint(k, alpha) return ui.rgba(math.floor(a[1] * k), math.floor(a[2] * k), math.floor(a[3] * k), alpha) end
  C.panel = ui.rgba(8, 13, 24, math.floor(255 * op))
  C.panel_off = ui.rgba(8, 13, 24, math.floor(255 * op * 0.88))
  C.shadow = ui.rgba(0, 0, 0, math.floor(90 * op))
  C.panel_edge = tint(0.8, 90)
  C.accent = tint(1, 255)
  C.bracket = tint(1, 235)
  C.sheen, C.sheen_lo, C.clear = tint(1, 42), tint(1, 14), tint(1, 0)
  C.glint = tint(1, 200)
  C.line = tint(0.8, 90)
  C.tab_on, C.tab_text = tint(0.45, 235), tint(0.85, 230)
  C.btn, C.btn_hover, C.btn_active = tint(0.28, 200), tint(0.55, 240), tint(0.7, 255)
  C.row_on, C.row_hover = tint(0.35, 200), tint(0.5, 220)
end
restyle()
on("frame", restyle)

-- Groessenfaktor: Bildschirm mal Gesamtgroesse (mal der Groesse des Teils, wenn angegeben).
function DECK.z(part)
  local sc = game.screen
  return ((sc and sc.scale) or 1) * (settings.ui_scale or 1) * (part or 1)
end

-- Schrift in Pixeln fuer Faktor z.
function DECK.px(z) return ui.font_size() * z end

-- Text messen und zeichnen in px Pixeln Schrifthoehe (die Draw-Lists skalieren die Schrift).
function DECK.tsize(text, px)
  local w, h = ui.text_size(tostring(text))
  local f = px / ui.font_size()
  return w * f, h * f
end
function DECK.text(dl, x, y, col, text, px)
  dl:text(x, y, col, tostring(text), px)
end

-- Ist gerade eine normale Spielszene (kein Ladebild, keine Zwischensequenz, keine Pause)?
function DECK.playing()
  return game.valid and not game.paused and not game.cutscene
end

-- Zwei Eckwinkel: oben links und unten rechts.
function DECK.corners(dl, x, y, w, h, z, ec)
  local C = DECK.C
  local n = math.min(13 * z, h * 0.4)
  local t = 2 * z
  ec = ec or C.bracket
  dl:rect_filled(x - t * 0.5, y - t * 0.5, x + n, y + t * 0.5, ec)
  dl:rect_filled(x - t * 0.5, y - t * 0.5, x + t * 0.5, y + n, ec)
  dl:rect_filled(x + w - n, y + h - t * 0.5, x + w + t * 0.5, y + h + t * 0.5, ec)
  dl:rect_filled(x + w - t * 0.5, y + h - n, x + w + t * 0.5, y + h + t * 0.5, ec)

end

-- Schmuck im Stil von The World: ein Schimmer von oben in der Akzentfarbe, eine Lichtkante und
-- zwei Eckwinkel (oben links, unten rechts). ec: Farbe der Winkel.
function DECK.decor(dl, x, y, w, h, z, ec)
  local C = DECK.C
  local r = 3 * z
  dl:rect_gradient(x + 1, y + r, x + w - 1, y + r + (h - 2 * r) * 0.55, C.sheen, C.sheen_lo, C.clear, C.clear)
  dl:rect_gradient(x + r, y, x + w - r, y + 1.5 * z, C.glint, C.clear, C.clear, C.glint)
  DECK.corners(dl, x, y, w, h, z, ec)
end

-- Ein Feld im Stil: Schatten, Hintergrund, Rand (edge/thick wahlweise), Schmuck.
function DECK.panel(dl, x, y, w, h, z, edge, thick)
  local C = DECK.C
  dl:rect_filled(x + 2 * z, y + 3 * z, x + w + 2 * z, y + h + 3 * z, C.shadow, 4 * z)
  dl:rect_filled(x, y, x + w, y + h, C.panel, 3 * z)
  dl:rect(x, y, x + w, y + h, edge or C.panel_edge, 3 * z, thick or 1)
  DECK.decor(dl, x, y, w, h, z, edge)
end

-- Ein Balken mit Verlauf, Glanz und Text darin. key (wahlweise): der Balken gleitet zum neuen
-- Wert, und was gerade verloren ging, bleibt kurz hell stehen.
local shown = {}
function DECK.bar(dl, x, y, w, h, frac, c1, c2, label, px, key)
  local C = DECK.C
  frac = math.max(0, math.min(1, frac))
  local fill, trail = frac, frac
  if key then
    local now = ui.time()
    local s = shown[key]
    if not s or now - s.t > 1 then s = { fill = frac, trail = frac, t = now, hold = 0 }; shown[key] = s end
    local dt = now - s.t
    s.t = now
    if frac < (s.last or frac) then s.hold = now + 0.35 end
    s.last = frac
    s.fill = s.fill + (frac - s.fill) * math.min(1, dt * 14)
    if s.trail < s.fill then s.trail = s.fill
    elseif now > s.hold then s.trail = math.max(s.fill, s.trail - dt * 0.7) end
    fill, trail = s.fill, s.trail
  end
  dl:rect_filled(x, y, x + w, y + h, C.bar_bg, 2)
  if trail > fill + 0.002 then dl:rect_filled(x + w * fill, y + 1, x + w * trail, y + h - 1, C.trail) end
  if fill > 0 then
    dl:rect_gradient(x + 1, y + 1, x + math.max(2, (w - 1) * fill), y + h - 1, c1, c1, c2, c2)
    dl:rect_gradient(x + 1, y + 1, x + math.max(2, (w - 1) * fill), y + h * 0.45, C.gloss, C.gloss, C.gloss_lo, C.gloss_lo)
  end
  dl:rect(x, y, x + w, y + h, C.bar_edge, 2, 1)
  if label then
    px = math.min(px or ui.font_size(), h + 2)
    local tw, th = DECK.tsize(label, px)
    local tx, ty = x + w - tw - 5, y + (h - th) / 2
    DECK.text(dl, tx + 1, ty + 1, C.text_shadow, label, px)
    DECK.text(dl, tx, ty, C.text, label, px)
  end
end

-- Text auf w Pixel kuerzen (bei px Schrifthoehe).
function DECK.fit(text, w, px)
  text = tostring(text or "")
  px = px or ui.font_size()
  if DECK.tsize(text, px) <= w then return text end
  while #text > 1 and DECK.tsize(text .. ".", px) > w do
    text = text:sub(1, (utf8.offset(text, -1) or #text) - 1) -- (ganze Zeichen, auch Umlaute)
  end
  return text .. "."
end

-- Fenster im Stil (fuer Teile mit ImGui-Fenstern: Quests, Menue, Listen). Immer mit
-- DECK.end_window() schliessen, auch wenn begin false gab.
local WIN_COLORS = {
  { "button", "btn" }, { "button_hovered", "btn_hover" }, { "button_active", "btn_active" },
  { "header", "row_on" }, { "header_hovered", "row_hover" }, { "header_active", "btn_active" },
  { "separator", "line" }, { "frame_bg", "btn" }, { "frame_bg_hovered", "btn_hover" }, { "check_mark", "accent" },
}
function DECK.begin_window(name, opts, z, bg)
  local C = DECK.C
  -- Bei angehaltenem Spiel malt es das Bild dahinter nicht neu: ein halbdurchsichtiges Fenster
  -- zeigte dann alte Inhalte durch. Deshalb dann deckend.
  ui.push_style_color("window_bg", bg or (game.paused and ui.rgba(9, 14, 24, 255)) or C.panel)
  ui.push_style_color("border", C.panel_edge)
  for _, c in ipairs(WIN_COLORS) do ui.push_style_color(c[1], C[c[2]]) end
  ui.push_style_var("window_rounding", 3 * z)
  ui.push_style_var("window_border_size", 1)
  ui.push_style_var("window_padding", 12 * z, 10 * z)
  ui.push_style_var("frame_rounding", 3 * z)
  -- Menues mit Controller-Auswahl: mehr Luft zwischen den Zeilen.
  ui.push_style_var("item_spacing", 8 * z, (opts and opts.menu and 7 or 4) * z)
  local open = ui.begin_window(name, opts)
  if open then
    ui.set_window_font_scale(settings.ui_scale or 1)
    local x, y = ui.window_pos()
    local w, h = ui.window_size()
    DECK.decor(ui.draw_list("window"), x + 1, y + 1, w - 2, h - 2, z)
  end
  return open
end
function DECK.end_window()
  ui.end_window()
  ui.pop_style_var(5)
  ui.pop_style_color(2 + #WIN_COLORS)
end

-- Reiter oben im Fenster: tabs = { { id, name }, ... }; gibt den angeklickten zurueck (oder nil).
-- Der aktive ist hervorgehoben und unterstrichen, die anderen sind zurueckhaltend.
function DECK.tab_row(tabs, current, tag)
  local C = DECK.C
  local hit
  local z = DECK.z()
  for i, t in ipairs(tabs) do
    if i > 1 then ui.same_line() end
    local on = current == t[1]
    ui.push_style_color("button", on and C.tab_on or C.clear)
    ui.push_style_color("text", on and C.white or C.tab_text)
    local x, y = ui.cursor_screen_pos()
    if ui.button(t[2] .. "##" .. tag) then hit = t[1] end
    ui.pop_style_color(2)
    if on then
      local tw = ui.text_size(t[2])
      local _, y2 = ui.cursor_screen_pos()
      ui.draw_list("window"):rect_filled(x, y2 - 4 * z, x + tw + 8 * z, y2 - 2 * z, C.accent)
    end
  end
  return hit
end

-- Fusszeile eines grossen Fensters: bleibt unten stehen, auch wenn darueber wenig ist.
function DECK.footer_start()
  local z = DECK.z()
  local _, wh = ui.window_size()
  local cx, cy = ui.cursor_pos()
  local _, lh = ui.text_size("Ag")
  local at = wh - lh - 30 * z
  if cy < at then ui.set_cursor_pos(cx, at) end
  ui.separator()
end

-- Tastenhinweise: { { "A", "Wählen" }, ... } mit farbigen Knoepfen wie auf dem Controller.
local FACE = { A = ui.rgba(96, 184, 72, 255), B = ui.rgba(220, 70, 60, 255) }
function DECK.hints(list)
  local C = DECK.C
  local dl = ui.draw_list("window")
  local z = DECK.z()
  for _, h in ipairs(list) do
    ui.same_line(0, 16 * z)
    local x, y = ui.cursor_screen_pos()
    local tw, th = ui.text_size(h[1])
    y = y + 3 * z -- (auf der Grundlinie der Knoepfe daneben)
    local bw = math.max(tw + 8 * z, th)
    if FACE[h[1]] then dl:circle_filled(x + bw / 2, y + th / 2, th * 0.55, FACE[h[1]])
    else dl:rect_filled(x, y, x + bw, y + th, C.btn_hover, 4 * z) end
    dl:text(x + (bw - tw) / 2, y, C.white, h[1])
    ui.dummy(bw, th)
    ui.same_line(0, 6 * z)
    ui.text_colored(C.dim, h[2])
  end
end

-- Controller-Fokus: ein Fenster holt ihn mit der Option focus in den ersten Bildern nach dem
-- Oeffnen, menu = true gibt ihn nach einem Mausklick zurueck. (Bis 0.7.6 ging das nur ueber ein
-- unsichtbares Textfeld, und das liess die Steam-Tastatur aufgehen.)
-- state: eine Tabelle je Fenster; DECK.focus_reset beim Schliessen.
function DECK.want_focus(state)
  state.frames = (state.frames or 0) + 1
  return state.frames <= 2
end
function DECK.focus_reset(state) state.frames = 0 end

-- Reiter mit L1 \/ R1 wechseln: der naechste Reiter (tabs = { { id, name }, ... }) oder nil.
function DECK.shoulder_tab(tabs, current)
  local step = ui.category_step and ui.category_step() or 0
  if step == 0 then return nil end
  for i, t in ipairs(tabs) do
    if t[1] == current then return tabs[(i - 1 + step) % #tabs + 1][1] end
  end
end

-- Einstellungen mit dem Pad: Schieberegler und Auswahllisten als - / + Knoepfe (ein Schieberegler
-- braucht A, dann links/rechts, dann B, und B schliesst das Menue des Spiels).
local function split_label(label)
  local name, id = label:match("^(.-)##(.*)$")
  return name or label, id or label
end
local function stepper(label, value, lo, hi, step, fmt)
  local name, id = split_label(label)
  ui.text(name)
  ui.same_line(DECK.opt_col or 300)
  local v, changed = value, false
  if ui.button(" - ##m" .. label) then v, changed = math.max(lo, value - step), true end
  ui.same_line()
  ui.text(fmt and string.format(fmt, v) or tostring(v))
  ui.same_line()
  if ui.button(" + ##p" .. label) then v, changed = math.min(hi, value + step), true end
  return changed, v
end
local function cycler(label, index, items)
  local name, id = split_label(label)
  ui.text(name)
  ui.same_line(DECK.opt_col or 300)
  local i, changed = index, false
  if ui.button(" < ##m" .. label) then i, changed = (index - 2) % #items + 1, true end
  ui.same_line()
  ui.text(tostring(items[index] or "?"))
  ui.same_line()
  if ui.button(" > ##p" .. label) then i, changed = index % #items + 1, true end
  return changed, i
end
DECK.stepper, DECK.cycler = stepper, cycler
DECK.pad = {
  slider_int = function(l, v, a, b, f) return stepper(l, v, a, b, math.max(1, math.floor((b - a) / 20 + 0.5)), f) end,
  slider = function(l, v, a, b, f) return stepper(l, v, a, b, (b - a) / 20, f or "%.2f") end,
  combo = cycler,
}

-- Alle Einstellungsseiten, pad-tauglich (fuer den Reiter Optionen im Charaktermenue).
function DECK.draw_pages_pad(col)
  DECK.opt_col = col
  local saved = { slider_int = ui.slider_int, slider = ui.slider, combo = ui.combo }
  local swapped = pcall(function() for k, f in pairs(DECK.pad) do ui[k] = f end end)
  local ok, err = pcall(function()
    for i, page in ipairs(DECK.pages) do
      if i > 1 then ui.separator() end
      ui.push_id(i)
      page()
      ui.pop_id()
    end
  end)
  if swapped then for k, f in pairs(saved) do ui[k] = f end end
  if not ok then error(err, 0) end
end

DECK.JOB = {
  ["Twin Blade"] = "TB", ["Blademaster"] = "BM", ["Heavy Blade"] = "HB",
  ["Heavy Axeman"] = "HA", ["Long Arm"] = "LA", ["Wavemaster"] = "WM",
}

-- Zustaende: kurzer deutscher Name und Farbe (rot schlecht, gruen gut).
local BAD, GOOD, INFO = ui.rgba(200, 70, 70, 255), ui.rgba(70, 170, 90, 255), ui.rgba(90, 120, 200, 255)
DECK.CONDITIONS = {
  { "poison", "Gift", BAD }, { "paralysis", "Lähmung", BAD }, { "sleep", "Schlaf", BAD },
  { "confusion", "Verwirrt", BAD }, { "charm", "Charme", BAD }, { "curse", "Fluch", BAD },
  { "drain_hp", "HP-Entzug", BAD }, { "drain_sp", "SP-Entzug", BAD }, { "hold", "Gefesselt", BAD },
  { "speed", "Tempo", INFO }, { "regen_hp", "HP-Regen", GOOD }, { "regen_sp", "SP-Regen", GOOD },
  { "invincible", "Unverwundbar", GOOD },
}

-- Kurze Meldungen (60_toasts.lua zeigt sie): DECK.toast(text [, farbe [, einmal]]).
-- einmal: steht dieselbe Meldung noch da, wird sie nur verlaengert statt gestapelt.
DECK.toasts = DECK.toasts or {}
function DECK.toast(text, col, once)
  local list = DECK.toasts
  for _, t in ipairs(once and list or {}) do
    if t.text == text then t.t = math.max(t.t, ui.time() - 0.15) return end
  end
  list[#list + 1] = { text = text, col = col or DECK.C.text, t = ui.time() }
  while #list > 5 do table.remove(list, 1) end
end

-- Allgemeine Einstellungen: die erste Seite.
DECK.pages[#DECK.pages + 1] = function()
  ui.text("Aussehen (alle Teile)")
  local c, v = ui.slider("Gesamtgröße##st", settings.ui_scale, 0.6, 2.0, "%.2f")
  if c then settings.ui_scale = v end
  c, v = ui.slider("Deckkraft der Hintergründe##st", settings.ui_opacity, 0.1, 1.0, "%.2f")
  if c then settings.ui_opacity = v end
  c, v = ui.combo("Randfarbe##st", settings.ui_accent, DECK.ACCENT_NAMES)
  if c then settings.ui_accent = v end
end

-- ---------------------------------------------------------------- Ausruestung vergleichen
-- (fuer Laden und Beute; das Menue hat eigene Kopien)

DECK.STAT_DE = {
  ["Physical attack"] = "Phys. Angriff", ["Physical defense"] = "Phys. Abwehr",
  ["Physical accuracy"] = "Phys. Treffer", ["Physical evade"] = "Phys. Ausweichen",
  ["Magical attack"] = "Mag. Angriff", ["Magical defense"] = "Mag. Abwehr",
  ["Magical accuracy"] = "Mag. Treffer", ["Magical evade"] = "Mag. Ausweichen",
  Earth = "Erde", Water = "Wasser", Fire = "Feuer", Wood = "Holz", Thunder = "Donner",
  Darkness = "Dunkel", Spirit = "Geist", Body = "Körper",
}
function DECK.stat_de(n) return DECK.STAT_DE[n] or n end

local infos = {}
function DECK.item_info(cat, id)
  local k = cat * 100000 + id
  if infos[k] == nil then infos[k] = game.item_info(cat, id) or false end
  return infos[k] or nil
end

local SLOT_OF_CAT = { [6] = "Head", [7] = "Body", [8] = "Hand", [9] = "Leg" }

-- Die Regel des Ausruestungsmenues: Waffen nur der eigenen Klasse; Ruestung bis zum Gewicht der
-- Klasse. Das Spiel fuehrt das Gewicht einer Ruestung im Feld "level" (1 leicht, 2 mittel,
-- 3 schwer); eine Levelgrenze zum Anziehen gibt es nicht ("Lv. N" in der Beschreibung ist nur
-- ein Hinweis). Schwerste Ruestung je Klasse (Twin Blade .. Wavemaster), wie das Spiel:
local ARMOUR_MAX = { [0] = 2, 3, 3, 3, 2, 1 }
local WEIGHT_DE = { "leicht", "mittel", "schwer" }
DECK.ARMOUR_MAX, DECK.WEIGHT_DE = ARMOUR_MAX, WEIGHT_DE
local ARMOUR_DE = { "leichte Rüstung", "mittlere Rüstung", "schwere Rüstung" }

-- "leichte/mittlere/schwere Ruestung" fuer ein Ruestungsteil (item_info), sonst nil.
function DECK.armour_type(info)
  if info and info.category and info.category >= 6 and info.category <= 9 then return ARMOUR_DE[info.level or 0] end
  return nil
end

-- nil, wenn Charakter c das Teil (item_info) tragen kann; sonst der Grund.
function DECK.cannot_wear(info, c)
  if not (info and c and c.job) then return nil end
  if info.category <= 5 then
    if info.category ~= c.job then return "nicht ausrüstbar" end
  elseif info.category <= 9 then
    local max = ARMOUR_MAX[c.job]
    if max and info.level and info.level > max then
      return ARMOUR_DE[info.level] or "nicht ausrüstbar"
    end
  end
  return nil
end

-- Die empfohlene Stufe aus der Beschreibung ("Lv. 12"), oder nil.
function DECK.suggested_level(info)
  for _, l in ipairs(info and info.description or {}) do
    local n = tostring(l):match("Lv%.%s*(%d+)")
    if n then return tonumber(n) end
  end
  return nil
end

-- Die sechs Elemente. Gegensaetze: Erde - Holz, Wasser - Feuer, Donner - Dunkel.
DECK.ELEMENTS = { "Earth", "Water", "Fire", "Wood", "Thunder", "Darkness" }
DECK.EL_COL = {
  Earth = ui.rgba(205, 165, 100, 255), Water = ui.rgba(105, 170, 255, 255), Fire = ui.rgba(255, 125, 90, 255),
  Wood = ui.rgba(120, 210, 120, 255), Thunder = ui.rgba(250, 220, 100, 255), Darkness = ui.rgba(190, 140, 240, 255),
}

local skill_infos = {}
function DECK.skill_info(id)
  if skill_infos[id] == nil then skill_infos[id] = game.skill_info(id) or false end
  return skill_infos[id] or nil
end

-- Was ein Punkt eines Werts ungefaehr ausmacht, als Anteil (0.01 = 1 % mehr Schaden oder 1 %
-- weniger einstecken), nach der Schadensformel des Spiels (CalcBattleDamage):
--   Schaden = Angriff^2 / (2 * Abwehr); Treffer und Ausweichen: 1 % und 2/3 % je Punkt;
--   Elemente gehen nur in Elementangriffe ein und dort mit einem Zehntel der Groesse (und Elementangriffe sind selten).
-- Magie zaehlt beim Wavemaster voll und koerperlicher Angriff wenig, sonst umgekehrt.
local function weight(name, c, have)
  local mage = c.job == 5
  local v = math.max(8, have[name] or 0)
  if name == "Physical attack" then return 2 / v * (mage and 0.25 or 1) end
  if name == "Magical attack" then return 2 / v * (mage and 1 or 0.25) end
  if name == "Physical defense" then return 1 / v end
  if name == "Magical defense" then return 0.5 / v end
  if name == "Physical accuracy" then return 0.01 * (mage and 0.25 or 1) end
  if name == "Magical accuracy" then return 0.01 * (mage and 1 or 0.25) end
  if name == "Physical evade" then return 0.0067 end
  if name == "Magical evade" then return 0.0033 end
  if DECK.EL_COL[name] then return 0.02 / v end
  return 0.001 -- (Geist, Koerper: Schutz vor Zustaenden)
end

-- Die Zauber eines Teils, die der Charakter dadurch gewinnt (oder verliert): die ihm kein anderes
-- getragenes Teil gibt.
local function skill_names(from, without)
  local out = {}
  for _, id in ipairs(from or {}) do
    if not without[id] then
      local sk = DECK.skill_info(id)
      out[#out + 1] = { id = id, name = sk and sk.name or "?", element = sk and sk.element }
    end
  end
  return out
end

-- Wie ein Ausruestungsteil (item_info) fuer Charakter c ist:
-- { ok = traegt er es?, why = Grund wenn nicht, diffs = { {name, diff}, ... } gegen das Getragene,
--   verdict = "better", "same" oder "worse", better = verdict ist "better",
--   best = die Aenderung, die am meisten fuer das Urteil spricht,
--   gain, loss = Zauber { id, name, element }, die dazukommen und wegfallen }; nil fuer Nicht-Ausruestung.
-- Ein besseres Teil kann trotzdem Zauber kosten: das steht in loss, nicht im Urteil.
function DECK.judge(info, c)
  if not (info and c and info.category and info.category <= 9) then return nil end
  local slot = info.category <= 5 and "Weapon" or SLOT_OF_CAT[info.category]
  local r = { ok = true, diffs = {} }
  local why = DECK.cannot_wear(info, c)
  if why then r.ok, r.why = false, why end
  local worn
  local others = {} -- (Zauber der uebrigen getragenen Teile)
  for _, e in ipairs(c.equipment or {}) do
    local i = e.item and DECK.item_info(e.item.category, e.item.id)
    if i and e.slot == slot then worn = i
    elseif i then for _, id in ipairs(i.skills or {}) do others[id] = true end end
  end
  local old, seen = {}, {}
  for _, st in ipairs(worn and worn.stats or {}) do old[st.name] = st.value end
  for _, st in ipairs(info.stats or {}) do
    r.diffs[#r.diffs + 1] = { st.name, st.value - (old[st.name] or 0) }
    seen[st.name] = true
  end
  for _, st in ipairs(worn and worn.stats or {}) do
    if not seen[st.name] then r.diffs[#r.diffs + 1] = { st.name, -st.value } end
  end
  local have = {}
  for _, st in ipairs(c.stats or {}) do have[st.name] = st.value end
  local sum, elements, parts = 0, 0, {}
  for i, d in ipairs(r.diffs) do
    local v = d[2] * weight(d[1], c, have)
    if DECK.EL_COL[d[1]] then elements, parts[i] = elements + v, 0
    else sum, parts[i] = sum + v, v end
  end
  sum = sum + math.max(-0.015, math.min(0.015, elements)) -- (Elemente allein kippen das Urteil nie)
  r.score = sum
  r.verdict = sum >= 0.02 and "better" or sum <= -0.02 and "worse" or "same"
  r.better = r.verdict == "better"
  -- Die Aenderung, die am meisten fuer das Urteil spricht (nicht "-3" bei einem besseren Teil).
  local top = 0
  for i, d in ipairs(r.diffs) do
    local v = sum >= 0 and parts[i] or -parts[i]
    if v > top then top, r.best = v, d end
  end
  local new_ids, old_ids = {}, {}
  for _, id in ipairs(info.skills or {}) do new_ids[id] = true end
  for _, id in ipairs(worn and worn.skills or {}) do old_ids[id] = true end
  for id in pairs(others) do new_ids[id], old_ids[id] = true, true end
  r.gain = skill_names(info.skills, old_ids)
  r.loss = skill_names(worn and worn.skills, new_ids)
  r.worn = worn
  return r
end

-- "Vak Kruz (Feuer), Repth": Zauber aus gain / loss.
function DECK.skill_list(list)
  local t = {}
  for _, s in ipairs(list or {}) do
    t[#t + 1] = s.name .. (s.element and (" (" .. DECK.stat_de(s.element) .. ")") or "")
  end
  return table.concat(t, ", ")
end

-- Was ein Teil an Zaubern bringt und kostet, als Zeilen im Fenster; gibt ihre Zahl zurueck.
function DECK.skill_lines(r)
  local n = 0
  if r and r.ok and #r.gain > 0 then ui.text_colored(DECK.C.good, "  neu: " .. DECK.skill_list(r.gain)) n = n + 1 end
  if r and r.ok and #r.loss > 0 then ui.text_colored(DECK.C.bad, "  weg: " .. DECK.skill_list(r.loss)) n = n + 1 end
  return n
end

-- Farbe eines Unterschieds: Elementwerte blass, sie machen fast nichts aus.
function DECK.diff_col(d)
  if DECK.EL_COL[d[1]] then return DECK.C.dim end
  return d[2] > 0 and DECK.C.good or DECK.C.bad
end

local VERDICT_DE = { better = "besser", same = "etwa gleich", worse = "schlechter" }

-- Itemlisten des Spiels (Laden, Gegenstaende) meldet menu.options() nicht. Der Name des markierten
-- Teils steht aber im Hilfefenster darunter: das erste Teil der Liste, das dort genannt ist.
function DECK.help_item(list)
  local d = game.dialog
  if not d then return nil end
  local names = {}
  if d.speaker then names[d.speaker] = true end
  if d.full and d.full[1] then names[d.full[1]] = true end
  for _, it in ipairs(list or {}) do
    if it.name and names[it.name] then return it end
  end
  return nil
end

-- Kurztext eines Urteils und seine Farbe: "besser: +12 Phys. Angriff" / "schwere Ruestung" /
-- "etwa gleich". Kostet das Teil Zauber, steht das dahinter.
function DECK.judge_text(r)
  if not r then return "", DECK.C.dim end
  if not r.ok then return r.why, DECK.C.bad end
  local t = VERDICT_DE[r.verdict]
  if r.verdict ~= "same" and r.best then t = t .. string.format(": %+d %s", r.best[2], DECK.stat_de(r.best[1])) end
  if #r.loss > 0 and #r.gain > 0 then t = t .. ", andere Zauber" elseif #r.loss > 0 then t = t .. ", -Zauber" elseif #r.gain > 0 then t = t .. ", +Zauber" end
  local C = DECK.C
  return t, r.verdict == "better" and (#r.loss > 0 and C.gold or C.good) or r.verdict == "same" and C.dim or C.bad
end

-- Uebergabe an ein Menue des Spiels: erst wenn A wieder los ist, sonst zaehlt derselbe Druck dort
-- noch einmal und waehlt gleich die erste Zeile. at = Zeitpunkt des Klicks (nil: nichts zu tun).
function DECK.handover(at)
  if not at then return false end
  local t = ui.time() - at
  if input.pad_held and input.pad_held("cross") and t < 3 then return false end
  return t > 0.2
end
