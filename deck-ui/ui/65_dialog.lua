-- Dialogfenster: was jemand sagt, Hinweise und Ja/Nein-Fragen in grosser Schrift (fuer das kleine
-- Bild des Steam Decks). Es wird nur gemalt: die Tasten gehen wie immer an das Spiel, das unter
-- dem versteckten Fenster normal weiterlaeuft. Kites Gedanken (weisse Zeilen auf Schwarz) und die
-- Hilfezeile offener Menues bleiben, wie das Spiel sie zeigt.

settings.default{
  dialog = true,         -- neues Dialogfenster
  dialog_cutscenes = true,  -- auch in Zwischensequenzen (dort laufen die meisten Gespraeche)
  dialog_size = 1.0,     -- Schriftgroesse des Dialogs
}

local HEIGHT = 0.055 -- Schrifthoehe als Anteil der Bildhoehe (etwas groesser als das Original)

-- Kraeftige Schrift mit Schatten.
local function bold(dl, x, y, col, t, px)
  local o = px * 0.035
  DECK.text(dl, x + 2 * o, y + 2 * o, DECK.C.text_shadow, t, px)
  DECK.text(dl, x + o, y, col, t, px)
  DECK.text(dl, x, y, col, t, px)
end

-- Tasten im Text des Spiels, wie sie auf dem Steam Deck heissen.
local MARKS = { ["\u{25B3}"] = "[Y]", ["\u{25CB}"] = "[B]", ["\u{25A1}"] = "[X]", ["\u{00D7}"] = "[A]" }
local function words(text)
  text = tostring(text or "")
  for mark, name in pairs(MARKS) do text = text:gsub(mark, name) end
  return text
end

local own_at
local function wanted()
  local d = game.valid and settings.dialog and game.dialog or nil
  if not d or d.kind == "narration" or not d.full then return nil end
  if #d.full == 0 and not d.speaker then return nil end
  if game.cutscene and not settings.dialog_cutscenes then return nil end
  -- Ueber den eigenen Menues keine Hilfezeile: nur Hinweise, Fragen und was auf A wartet.
  -- (auch kurz nach dem Schliessen, sonst blitzt sie auf)
  if DECK.menu_active or DECK.gate_active or DECK.trade_active then own_at = ui.time() end
  local own = own_at and ui.time() - own_at < 0.4
  if own and d.kind == "message" and not d.waiting and not d.choices then return nil end
  return d
end

local function face_of(d)
  if not d.speaker_key then return nil end
  for _, c in ipairs(game.party or {}) do
    if c.key == d.speaker_key then return c.portrait and c.portrait.file and c.portrait or nil end
  end
end

-- Steht darueber eine Liste des Spiels (Laden, Speicherplaetze, Items)? Dann darf das Fenster
-- nicht hoeher reichen als das Original.
local function over_list(d)
  local m = menu.current()
  if not m or d.kind == "notice" or d.speaker_key or not d.y or d.y < 0 then return false end -- (speaker_key: die Gruppe redet)
  return not (m.page == "main" or m.page == "talk" or m.page == "dialogue")
end

local function draw(d)
  local C, sc = DECK.C, game.screen
  local dl = ui.draw_list("foreground")
  local px = sc.h * HEIGHT * (settings.dialog_size or 1)
  local notice = d.kind == "notice" and not d.speaker
  local face = face_of(d)

  local lines, widest = {}, 0
  for i, l in ipairs(d.full) do
    lines[i] = words(l)
    widest = math.max(widest, (DECK.tsize(lines[i], px)))
  end
  -- Antworten stehen untereinander wie im Original (sie koennen ganze Saetze sein).
  local answers = {}
  for i, c in ipairs(d.choices or {}) do
    answers[i] = words(c)
    widest = math.max(widest, (DECK.tsize(answers[i], px)) + px * 1.2)
  end
  local list = over_list(d)
  local least = notice and 1 or list and not d.speaker and 2 or 3
  if list then
    -- (Hoehe in Schrifthoehen: Rand, Zeilen, Antworten, Namensschild)
    local units = 1.04 + math.max(least, #d.full) * 1.32 + #(d.choices or {}) * 1.7 + (d.speaker and 1.4 or 0)
    px = math.min(px, (sc.y + sc.h * 0.99 - d.y) / units)
    widest = 0
    for _, l in ipairs(lines) do widest = math.max(widest, (DECK.tsize(l, px))) end
    for _, t in ipairs(answers) do widest = math.max(widest, (DECK.tsize(t, px)) + px * 1.2) end
  end
  local pad = px * 0.65
  local fs = face and least * px * 1.32 or 0
  local extra = 2 * pad + (face and fs + pad or 0) + (notice and px * 0.6 or 0) -- (Hinweise: Platz fuer den Pfeil)
  local room = sc.w * 0.94 - extra
  if widest > room then px = px * room / widest; widest = room end
  local lh, ch = px * 1.32, px * 1.7
  local rows = #answers > 0 and #lines or math.max(least, #lines) -- (gleich hoch: es springt nicht)
  local body = math.max(rows * lh + #answers * ch, fs, #answers > 0 and 0 or least * lh)

  local w = math.max(notice and 0 or sc.w * 0.58, widest + extra)
  local h = 2 * pad * 0.8 + body
  local x = sc.x + (sc.w - w) / 2
  local y = sc.y + sc.h * 0.955 - h
  if notice and d.y and d.y >= 0 then
    -- Hinweise stehen mitten im Bild; bei offenem Menue liegt oft eine Auswahl direkt darunter.
    y = math.min(y, menu.current() and d.y + d.h - h or d.y + d.h / 2 - h / 2)
  end
  if list then y = d.y + (d.speaker and px * 1.4 or 0) end
  local z = px / 22

  dl:rect_filled(x, y, x + w, y + h, ui.rgba(8, 13, 24, 238), 3 * z) -- (fast deckend: gut lesbar)
  DECK.panel(dl, x, y, w, h, z)

  local tx, ty = x + pad, y + pad * 0.8
  if face then
    dl:rect_gradient(tx, ty, tx + fs, ty + fs, C.btn, C.btn, C.clear, C.clear)
    dl:game_image(face.file, face.texture, tx, ty, tx + fs, ty + fs, C.white, face.u0, face.v0, face.u1, face.v1)
    dl:rect(tx, ty, tx + fs, ty + fs, C.panel_edge, 0, 1)
    tx = tx + fs + pad
  end
  -- Name als Schild auf der Oberkante.
  if d.speaker then
    local npx = px * 0.9
    local name = words(d.speaker)
    local nw, nh = DECK.tsize(name, npx)
    local nx, ny = x + pad * 0.7, y - nh - 5 * z
    dl:rect_filled(nx, ny, nx + nw + pad, y, ui.rgba(8, 13, 24, 245), 3 * z)
    dl:rect_filled(nx, ny, nx + nw + pad, y, C.tab_on, 3 * z)
    dl:rect_filled(nx, y - 2 * z, nx + nw + pad, y, C.accent)
    bold(dl, nx + pad / 2, ny + 2 * z, C.white, name, npx)
  end
  for i = 1, #lines do
    local t = words(d.text and d.text[i] or lines[i])
    local ly = ty + (i - 1) * lh
    bold(dl, tx, ly, C.white, t, px)
  end

  if #answers > 0 then
    local ay = ty + #lines * lh
    for i, t in ipairs(answers) do
      local on = i == d.selected
      local x2 = x + w - pad
      if on then
        dl:rect_filled(tx, ay + 2 * z, x2, ay + ch - 2 * z, C.btn_active, 3 * z)
        dl:rect(tx, ay + 2 * z, x2, ay + ch - 2 * z, C.white, 3 * z, 2 * z)
      else
        dl:rect_filled(tx, ay + 2 * z, x2, ay + ch - 2 * z, C.btn, 3 * z)
      end
      local _, th = DECK.tsize(t, px)
      bold(dl, tx + px * 0.6, ay + (ch - th) / 2, on and C.white or C.text, t, px)
      ay = ay + ch
    end
  elseif d.waiting then
    -- Fertig: ein Pfeil wippt unten rechts.
    local mx = x + w - pad * 0.9
    local my = y + h - pad * 0.7 + math.sin(ui.time() * 6) * 2 * z
    dl:triangle_filled(mx - 7 * z, my - 9 * z, mx + 7 * z, my - 9 * z, mx, my, C.accent)
  end
end

local hidden = false
on("load", function() hidden = false end)
on("frame", function()
  local d = wanted()
  if (d ~= nil) ~= hidden then
    hidden = d ~= nil
    if hidden then hud.hide("message_window") else hud.show("message_window") end
  end
  DECK.dialog_active = hidden
  if d then draw(d) end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Dialoge")
  local c, v = ui.checkbox("Neues Dialogfenster mit großer Schrift##dg", settings.dialog)
  if c then settings.dialog = v end
  c, v = ui.checkbox("Auch in Zwischensequenzen##dg", settings.dialog_cutscenes)
  if c then settings.dialog_cutscenes = v end
  c, v = ui.slider("Schriftgröße im Dialog##dg", settings.dialog_size, 0.7, 1.5, "%.2f")
  if c then settings.dialog_size = v end
end
