-- Deck UI, Teil 3b: Kampf mit dem Controller.
--
-- R3 (rechten Stick druecken): naechsten Gegner fest anvisieren, nochmal: den naechsten weiter
--   (input.target, wie Tab). L2 + L1: einen zurueck.
--   Nur im Kampf: solange ein Ziel fest ist, geht die Aktionstaste nur auf diesen Gegner (keine
--   Truhen, keine Leute), und loesen kann es ein Mod nicht (Esc, Gegner besiegt oder weit weg).
-- Auto-Angriff: Angriffstaste halten, das macht Aura selbst (Spiel > Auto-Angriff > Halten).

settings.default{ lock_pad = true }

local in_battle = false
local lock, lock_t = nil, 0 -- unser fest anvisierter Gegner (key) und seit wann
local l3_t = -9             -- zuletzt L3 gehalten: L3 + R3 oeffnet Auras Menue

on("battle", function(started) in_battle = started end)
on("area", function() in_battle, lock = false, nil end)

local function outside_town()
  local kind = game.place and game.place.kind
  return kind == "field" or kind == "dungeon"
end

-- Lebende Gegner, der naechste zuerst.
local function enemies()
  local list = {}
  for _, e in ipairs(game.enemies or {}) do
    if not e.dead then list[#list + 1] = e end
  end
  table.sort(list, function(a, b) return (a.distance or 1e9) < (b.distance or 1e9) end)
  return list
end

local function step(dir)
  local list = enemies()
  if not in_battle or #list == 0 then
    DECK.toast("Ziel festhalten geht nur im Kampf", DECK.C.bad)
    return
  end
  local at
  for i, e in ipairs(list) do if e.key == lock then at = i end end
  local e
  if at then e = list[(at - 1 + dir) % #list + 1]
  else e = dir > 0 and list[1] or list[#list] end
  if input.target(e.key) then lock, lock_t = e.key, ui.time() end
end

on("hotkey", function(id)
  if id == "lock_next" then
    if ui.time() - l3_t >= 0.6 then step(1) end
  elseif id == "lock_prev" then step(-1) end
end)

-- Fuer die Zielanzeige (30_target.lua): ist dieser Gegner von uns festgehalten?
function DECK.locked(key) return lock ~= nil and lock == key end

on("frame", function()
  if input.pad_held and input.pad_held("l3") then l3_t = ui.time() end
  -- Das Spiel laesst los, wenn der Gegner besiegt oder weg ist; der Wechsel braucht ein paar Bilder.
  if lock and ui.time() - lock_t > 0.5 and not (game.target and game.target.key == lock and not game.target.dead) then
    lock = nil
  end
  if not (input.bind_pad and DECK.playing()) or menu.current() or not outside_town() then return end
  if settings.lock_pad then
    if not DECK.open_rolls() then input.bind_pad("lock_next", "r3") end -- (sonst waehlt R3 die Beute)
    input.bind_pad("lock_prev", "l2", "l1")
  end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Kampf")
  local c, v = ui.checkbox("R3: Gegner fest anvisieren (L2 + L1: zurück)##cb", settings.lock_pad)
  if c then settings.lock_pad = v end
end
