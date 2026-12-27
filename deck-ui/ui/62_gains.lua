-- Deck UI: was man gerade bekommen hat, gross in der Bildmitte, und eine Liste zum Nachsehen.
--
-- Aura meldet on("pickup") nur fuer selbst Aufgehobenes. Was der Server gibt (Statue, gewonnener
-- Wurf, Data Drain), landet ohne Meldung in der Tasche. Darum vergleicht dieser Teil die Tasche
-- selbst: was dazukommt, waehrend kein Laden, Tausch, Lager oder Charaktermenue offen ist, ist Beute.

settings.default{ gain_cards = true, gain_seconds = 5 }

DECK.gains = {}       -- { category, id, name, count, t }, das Neueste zuerst
local cards = {}      -- { item, n, shown = wie lange schon zu sehen }
local have            -- "kategorie:id" -> Anzahl beim letzten Blick (nil: noch keiner)
local next_t, quiet_until, last_t = 0, 0, 0

-- Menues, in denen Sachen aus anderen Gruenden dazukommen (Kauf, Tausch, Ausziehen, Lager).
local NO_LOOT = { shop = true, trade = true, storage = true, personal = true, party = true, breeder = true, npc = true, save = true }

local function count_bag()
  local now, info = {}, {}
  for _, list in ipairs{ game.items or {}, game.key_items or {} } do
    for _, it in ipairs(list) do
      local k = it.category .. ":" .. it.id
      now[k] = (now[k] or 0) + (it.count or 1)
      info[k] = it
    end
  end
  -- Was Kite traegt, zaehlt mit: sonst waere beim Wechsel (45_sets.lua) das Abgelegte "erhalten".
  -- (Fehlt die Gruppe gerade, etwa beim Laden: gar nicht zaehlen, sonst waere danach alles neu.)
  local kite = (game.party or {})[1]
  if not (kite and kite.equipment) then return {}, info end
  for _, e in ipairs(next(now) and kite.equipment or {}) do
    if e.item then
      local k = e.item.category .. ":" .. e.item.id
      now[k] = (now[k] or 0) + 1
      info[k] = info[k] or e.item
    end
  end
  return now, info
end

local function look()
  local t = ui.time()
  local m = menu.current()
  if m and NO_LOOT[m.id] then quiet_until = t + 0.7 end
  if t < next_t then return end
  next_t = t + 0.2
  local now, info = count_bag()
  if not next(now) then return end -- (gerade keine Szene)
  local old = have
  have = now
  if not old or t < quiet_until then return end
  local new = {}
  for k, n in pairs(now) do
    if n > (old[k] or 0) then new[#new + 1] = { info[k], n - (old[k] or 0), n } end
  end
  if #new == 0 or #new > 8 then return end -- (so viel auf einmal: ein anderer Charakter)
  table.sort(new, function(a, b) return (a[1].name or "") < (b[1].name or "") end)
  for _, e in ipairs(new) do
    local it = e[1]
    table.insert(DECK.gains, 1, { category = it.category, id = it.id, name = it.name, count = e[2], t = t })
    if settings.gain_cards then
      local same
      for _, c in ipairs(cards) do if c.category == it.category and c.id == it.id then same = c end end
      if same then same.n, same.total, same.shown = same.n + e[2], e[3], math.min(same.shown, 0.3)
      else cards[#cards + 1] = { category = it.category, id = it.id, name = it.name, n = e[2], total = e[3], shown = 0 } end
    end
  end
  while #DECK.gains > 40 do table.remove(DECK.gains) end
  while #cards > 8 do table.remove(cards, 1) end
end

on("load", function() have = nil end)

local function alpha(col, f)
  col = math.tointeger(col) or math.floor(col)
  return (col & 0x00ffffff) | (math.floor(((col >> 24) & 255) * f) << 24)
end

-- Zweite Zeile: bei Ausruestung, was sie fuer mich taugt; sonst, wie viele ich jetzt habe.
local function second(c)
  if c.category <= 9 then
    local r = DECK.judge(DECK.item_info(c.category, c.id), (game.party or {})[1])
    if r then
      local t, col = DECK.judge_text(r)
      if not r.ok then t = t .. ": nicht für dich" end
      return t, col
    end
  end
  return c.category == 15 and "Schlüsselgegenstand" or ("jetzt " .. c.total .. " dabei"), DECK.C.dim
end

local function draw()
  local now = ui.time()
  local dt = math.min(0.1, now - last_t)
  last_t = now
  if #cards == 0 or menu.current() then return end -- (hinter einem Menue wartet die Anzeige)
  local life = settings.gain_seconds or 5
  for i = #cards, 1, -1 do
    if cards[i].shown > life then table.remove(cards, i) end
  end
  local C, sc = DECK.C, game.screen
  local z = DECK.z()
  local dl = ui.draw_list("foreground")
  local px, small = DECK.px(z) * 1.3, DECK.px(z) * 0.95
  local _, h1 = DECK.tsize("Ag", px)
  local _, h2 = DECK.tsize("Ag", small)
  local pad = 9 * z
  local h = h1 + h2 + 2 * pad
  local y = sc.y + sc.h * 0.738 -- (unter der Questliste, ueber der Schnellleiste)
  for i = 1, math.min(4, #cards) do -- (das Aelteste unten; mehr als vier warten)
    local c = cards[i]
    c.shown = c.shown + dt
    local f = math.max(0, math.min(1, c.shown / 0.15, (life - c.shown) / 0.5))
    local head = tostring(c.name) .. (c.n > 1 and ("  x" .. c.n) or "")
    local sub, col = second(c)
    local icon = DECK.item_icon(c.category, c.id)
    local is = icon and h - 2 * pad or 0
    local w = math.max(270 * z, (DECK.tsize(head, px)), (DECK.tsize("Erhalten   " .. sub, small))) + is + (icon and pad or 0) + 2 * pad
    -- Neben der Gruppe, aber nie ueber den rechten Rand hinaus (dann wird der Text gekuerzt).
    local left, right = math.max(sc.x, DECK.party_right or 0) + 8 * z, sc.x + sc.w - 8 * z
    w = math.min(w, right - left)
    local x = math.min(math.max(sc.x + (sc.w - w) / 2, left), right - w)
    y = y - h
    dl:rect_filled(x, y, x + w, y + h, alpha(ui.rgba(8, 13, 24, 238), f), 3 * z)
    dl:rect(x, y, x + w, y + h, alpha(C.gold, f), 3 * z, 1.5 * z)
    if f >= 1 then DECK.corners(dl, x, y, w, h, z, C.gold) end
    if icon and f > 0.5 then DECK.draw_icon(dl, icon, x + pad, y + pad, is) end
    local tx = x + pad + is + (icon and pad or 0)
    DECK.text(dl, tx, y + pad * 0.8, alpha(C.white, f), DECK.fit(head, x + w - pad - tx, px), px)
    DECK.text(dl, tx, y + pad + h1, alpha(C.gold, f), "Erhalten", small)
    local sx = tx + (DECK.tsize("Erhalten   ", small))
    DECK.text(dl, sx, y + pad + h1, alpha(col, f), DECK.fit(sub, x + w - pad - sx, small), small)
    y = y - 6 * z
  end
end

on("frame", function()
  if not game.valid then return end
  look()
  if settings.gain_cards and DECK.playing() then draw() end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Erhaltene Gegenstände")
  local c, v = ui.checkbox("Groß in der Bildmitte zeigen (auch Statue, Würfeln, Data Drain)##ga", settings.gain_cards)
  if c then settings.gain_cards = v; if not v then cards = {} end end
  c, v = ui.slider_int("Sekunden zu sehen##ga", settings.gain_seconds, 2, 12)
  if c then settings.gain_seconds = v end
end
