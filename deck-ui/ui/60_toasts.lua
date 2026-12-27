-- Deck UI, Teil 6: kurze Meldungen und das Auto-Attack-Schild.
--
-- Meldungen: ein schmaler Stapel links ueber der Gruppe, jede ein paar Sekunden: aufgehobene
-- Items (statt der Einblendungen des Spiels), Level-Ups der Gruppe, Antworten auf Einladungen,
-- ein fehlgeschlagenes Autosave und die Meldungen des Schnellzaubers.
-- Auto-Attack: ein kleines "AUTO"-Schild statt der Schrift des Spiels unten rechts; es leuchtet,
-- solange zugeschlagen wird.

settings.default{
  toasts = true,
  toast_pickups = true,
  toast_seconds = 4,
  auto_badge = true,
}

local levels = {}   -- key -> zuletzt gesehenes Level

-- Farbe mit ihrer Deckkraft mal f (Farben sind 0xAABBGGRR).
local function faded(col, f)
  col = math.tointeger(col) or math.floor(col)
  local a = math.floor(((col >> 24) & 255) * f)
  return (col & 0x00ffffff) | (a << 24)
end

on("area", function() levels = {} end)

on("pickup", function(ev)
  if not (settings.toasts and settings.toast_pickups) or settings.gain_cards then return end -- (sonst zeigt es 62_gains.lua)
  local n = (ev.count or 1) > 1 and ("  x" .. ev.count) or ""
  DECK.toast("+ " .. tostring(ev.name) .. n, DECK.C.text)
end)

on("party_invite", function(ev)
  if not settings.toasts then return end
  if ev.accepted then
    DECK.toast(tostring(ev.name) .. " ist jetzt in der Gruppe", DECK.C.good)
  else
    DECK.toast(tostring(ev.name) .. " hat abgelehnt", DECK.C.bad)
  end
end)

on("trade_request", function(ev)
  if not settings.toasts then return end
  if ev.accepted then
    DECK.toast(tostring(ev.name) .. " handelt mit dir", DECK.C.good)
  else
    local why = ({ declined = "hat abgelehnt", busy = "ist gerade beschäftigt", left = "hat die Gruppe verlassen" })[ev.reason]
    DECK.toast(tostring(ev.name) .. " " .. (why or "kann nicht handeln"), DECK.C.bad)
  end
end)

on("autosave", function(ev)
  if settings.toasts and not ev.ok then
    DECK.toast("Autosave fehlgeschlagen: " .. tostring(ev.why or "?"), DECK.C.bad)
  end
end)

local function watch_levels()
  for _, c in ipairs(game.party or {}) do
    local old = levels[c.key]
    if old and c.level and c.level > old and settings.toasts then
      DECK.toast(tostring(c.name) .. " erreicht Level " .. c.level .. "!", DECK.C.gold)
    end
    levels[c.key] = c.level
  end
end

local function draw_toasts()
  local list = DECK.toasts
  local in_menu = menu.current() ~= nil
  local now = ui.time()
  local life = settings.toast_seconds or 4
  -- Abgelaufene weg.
  for i = #list, 1, -1 do
    if now - list[i].t > life then table.remove(list, i) end
  end
  if #list == 0 then return end
  local sc = game.screen
  local z = DECK.z()
  local px = DECK.px(z) * 0.9
  local dl = ui.draw_list("foreground")
  local pad = 6 * z
  local _, lh = DECK.tsize("Ag", px)
  local h = lh + 2 * pad
  -- Ueber der Gruppenanzeige, von unten nach oben.
  local x = sc.x + sc.w * (settings.party_x or 0.012)
  local y = sc.y + sc.h * (settings.party_y or 0.58) - 8 * z
  -- Bei offenem Menue nur die neueste, ganz unten am Rand (sonst laege der Stapel auf dem Menue).
  if in_menu then y = sc.y + sc.h end
  for i = #list, in_menu and #list or 1, -1 do
    local t = list[i]
    local age = now - t.t
    local fade = math.max(0, math.min(1, (life - age) / 0.5, age / 0.15))
    local tw = DECK.tsize(t.text, px)
    local w = tw + 2 * pad + 4 * z
    y = y - h - 4 * z
    local C = DECK.C
    dl:rect_filled(x, y, x + w, y + h, faded(C.panel, fade), 3 * z)
    dl:rect_gradient(x + 3 * z, y, x + w, y + h, faded(C.sheen, fade), C.clear, C.clear, faded(C.sheen, fade))
    dl:rect_filled(x, y, x + 3 * z, y + h, faded(t.col, fade), 2 * z)
    DECK.text(dl, x + pad + 4 * z, y + pad, faded(t.col, fade), t.text, px)
  end
end

local function draw_auto()
  local aa = game.auto_attack
  local on = settings.auto_badge and aa and aa.on
  if settings.auto_badge then hud.hide("auto_attack") else hud.show("auto_attack") end
  if not on or menu.current() then return end
  local sc = game.screen
  local z = DECK.z()
  local px = DECK.px(z)
  local dl = ui.draw_list("background")
  local t = "AUTO"
  local tw, th = DECK.tsize(t, px)
  local pad = 6 * z
  local w, h = tw + 2 * pad, th + pad
  local x = sc.x + sc.w - w - 14 * z
  local y = sc.y + sc.h - h - 14 * z
  local C = DECK.C
  local edge = aa.swinging and C.gold or C.panel_edge
  DECK.panel(dl, x, y, w, h, z, edge, aa.swinging and 2 or 1)
  DECK.text(dl, x + pad, y + pad / 2, aa.swinging and C.gold or C.text, t, px)
end

on("frame", function()
  if settings.gain_cards or settings.toasts and settings.toast_pickups then hud.hide("pickup_toast") else hud.show("pickup_toast") end
  if not DECK.playing() then
    hud.show("auto_attack")
    return
  end
  watch_levels()
  draw_auto()
  if settings.toasts then draw_toasts() end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Meldungen")
  local c, v = ui.checkbox("Kurze Meldungen links über der Gruppe##ts", settings.toasts)
  if c then settings.toasts = v end
  c, v = ui.checkbox("Aufgehobene Items dort (nur wenn sie nicht groß in der Mitte stehen)##ts", settings.toast_pickups)
  if c then settings.toast_pickups = v end
  c, v = ui.slider_int("Sekunden je Meldung##ts", settings.toast_seconds, 2, 10)
  if c then settings.toast_seconds = v end
  c, v = ui.checkbox("Kleines AUTO-Schild für Auto-Attack##ts", settings.auto_badge)
  if c then settings.auto_badge = v end
end
