-- Deck UI, Teil 4b: zwei Ausruestungs-Sets.
--
-- Gespeichert wird im Charaktermenue (Reiter Ausruestung, 50_menu.lua). Gewechselt wird dort oder
-- draussen, auch im Kampf: L2 halten und L1 druecken = Set 1, R2 halten und R1 druecken = Set 2.
-- Das Spiel erlaubt eine Handlung je Druck, darum zieht jeder Druck ein Teil an, das noch fehlt
-- (die Waffe zuerst). Kostet das Set einen Zauber, sagt der erste Druck das nur; der zweite wechselt.
-- Im Kampf nimmt das Spiel den Wechsel nur auf einem Server an (offline ginge er nur im Menue).
-- Die Sets gehoeren zum Charakter (savedata).

settings.default{ set_chords = true }

local ORDER = { "Weapon", "Head", "Body", "Hand", "Leg" }
local KEYS = { "L2 + L1", "R2 + R1" }
local WHY_DE = {
  ["not now"] = "geht gerade nicht", ["none left"] = "nicht in der Tasche", ["can't equip"] = "nicht ausrüstbar",
  ["no click"] = "nochmal drücken", ["menu not open"] = "geht gerade nicht",
}

local asked = {}   -- Set -> bis wann ein zweiter Druck als Ja gilt
local sent = {}    -- Platz -> { id = Schluessel des Teils, t = Zeit }: gerade angelegt, das Spiel zeigt es gleich
local refused = {} -- Platz -> bis wann ein vom Spiel abgelehntes Teil hintenan steht
local last         -- { set, slot, name, t }: der letzte Wechsel, fuer die Antwort des Spiels

-- { s1 = { Weapon = Schluessel, ... }, s2 = ... } (Buchstaben: Zahlen kaemen aus der Datei als Text zurueck)
local function set_of(n) return (savedata.sets or {})["s" .. n] end

local function key_of(category, id) return category * 100000 + id end

local function kite() return (game.party or {})[1] or game.player end

local function worn_of(c)
  local w = {}
  for _, e in ipairs(c and c.equipment or {}) do if e.item then w[e.slot] = e.item end end
  return w
end

local function in_bag(k)
  for _, it in ipairs(game.items or {}) do
    if key_of(it.category, it.id) == k then return it end
  end
  return nil
end

local function skills_of(items)
  local have = {}
  for _, k in pairs(items) do
    local info = DECK.item_info(k // 100000, k % 100000)
    for _, id in ipairs(info and info.skills or {}) do have[id] = true end
  end
  return have
end

local S = { KEYS = KEYS, ORDER = ORDER }
DECK.sets = S

-- Set n, wie es jetzt steht: nil (leer) oder { pieces = { { slot, name, icon, state } }, todo, missing, gain, loss }
-- state: "on" (angezogen), "bag" (in der Tasche), "gone" (nicht dabei).
function S.status(n)
  local set, c = set_of(n), kite()
  if not (set and c) then return nil end
  local worn = worn_of(c)
  local r = { pieces = {}, todo = 0, missing = 0 }
  local before, after = {}, {}
  for _, slot in ipairs(ORDER) do
    local w = worn[slot]
    local wk = w and key_of(w.category, w.id)
    local k = math.tointeger(set[slot])
    before[slot], after[slot] = wk, wk
    if k then
      local info = DECK.item_info(k // 100000, k % 100000)
      local s = sent[slot]
      local state = (wk == k or (s and s.id == k and ui.time() - s.t < 1)) and "on" or in_bag(k) and "bag" or "gone"
      if state == "bag" then r.todo = r.todo + 1 elseif state == "gone" then r.missing = r.missing + 1 end
      if state ~= "gone" then after[slot] = k end
      r.pieces[#r.pieces + 1] = { slot = slot, key = k, name = info and info.name or "?", state = state, icon = DECK.item_icon(k // 100000, k % 100000) }
    end
  end
  local b, a = skills_of(before), skills_of(after)
  local function list(x, y)
    local out = {}
    for id in pairs(x) do
      local sk = not y[id] and DECK.skill_info(id)
      if sk then out[#out + 1] = { id = id, name = sk.name, element = sk.element } end
    end
    table.sort(out, function(p, q) return p.id < q.id end)
    return out
  end
  r.gain, r.loss = list(a, b), list(b, a)
  return r
end

function S.save(n)
  local set = {}
  for slot, it in pairs(worn_of(kite())) do set[slot] = key_of(it.category, it.id) end
  if not next(set) then return false end
  local all = savedata.sets or {}
  all["s" .. n] = set
  savedata.sets = all
  asked[n] = nil
  return true
end

-- Ein Druck: das naechste fehlende Teil anlegen. Gibt text, schlecht zurueck.
-- sure: ohne Rueckfrage (im Menue steht der Verlust schon da).
function S.step(n, sure)
  local st = S.status(n)
  if not st then return "Set " .. n .. " ist leer (Menü > Ausrüstung)", true end
  if st.todo == 0 then
    if st.missing > 0 then
      for _, p in ipairs(st.pieces) do
        if p.state == "gone" then return "Set " .. n .. ": " .. p.name .. " ist nicht dabei", true end
      end
    end
    return "Set " .. n .. " ist angelegt"
  end
  if not sure and #st.loss > 0 and not (asked[n] and ui.time() < asked[n]) then
    asked[n] = ui.time() + 6
    return "Set " .. n .. " kostet " .. DECK.skill_list(st.loss) .. ": nochmal drücken", true
  end
  -- Hat das Spiel ein Teil gerade abgelehnt, kommen erst die anderen dran.
  local now, order = ui.time(), {}
  for _, p in ipairs(st.pieces) do if (refused[p.slot] or 0) <= now then order[#order + 1] = p end end
  for _, p in ipairs(st.pieces) do if (refused[p.slot] or 0) > now then order[#order + 1] = p end end
  for _, p in ipairs(order) do
    if p.state == "bag" then
      local ok, why = menu.act("equip", kite().key, in_bag(p.key))
      if not ok then return p.name .. ": " .. (WHY_DE[why] or tostring(why)), true end
      sent[p.slot] = { id = p.key, t = ui.time() }
      last = { set = n, slot = p.slot, name = p.name, t = ui.time() }
      asked[n] = ui.time() + 6 -- (weitere Druecke fragen nicht noch einmal)
      return "Set " .. n .. ": " .. p.name .. (st.todo > 1 and ("  (noch " .. st.todo - 1 .. ")") or "  - fertig")
    end
  end
end

-- Die Antwort des Spiels: hat es ein Teil abgelehnt, gilt es nicht als angelegt.
on("menu_act", function(ev)
  if ev.action ~= "equip" or not last or ui.time() - last.t > 2 then return end
  if not ev.ok then
    sent[last.slot] = nil
    refused[last.slot] = ui.time() + 10
    DECK.toast(last.name .. ": " .. (WHY_DE[ev.reason] or tostring(ev.reason)), DECK.C.bad, true)
  end
  last = nil
end)

on("save_loaded", function() asked, sent, refused, last = {}, {}, {}, nil end)

on("hotkey", function(id)
  local n = id == "gear1" and 1 or id == "gear2" and 2
  if not n then return end
  local text, bad = S.step(n)
  DECK.toast(text, bad and DECK.C.bad or DECK.C.good, true)
end)

on("frame", function()
  if not (settings.set_chords and input.bind_pad and DECK.playing()) or menu.current() then return end
  -- Nur belegen, was auch gespeichert ist: sonst behaelt das Spiel die Tasten.
  if set_of(1) then input.bind_pad("gear1", "l2", "l1") end
  if set_of(2) then input.bind_pad("gear2", "r2", "r1") end
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Ausrüstungs-Sets")
  local c, v = ui.checkbox("Wechseln mit L2 + L1 (Set 1) und R2 + R1 (Set 2)##gs", settings.set_chords)
  if c then settings.set_chords = v end
end
