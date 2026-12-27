-- Deck UI, Teil 1: der Quest-Tracker.
--
-- Rechts unter der Minimap: die Story-Quest und bis zu N Nebenquests, je mit ihren offenen
-- Schritten (erledigte abgehakt). Nur zum Ansehen, keine Bedienung noetig. Im Kampf eingeklappt
-- (nur der naechste Schritt der Story), waehrend Menues und Szenen ausgeblendet.
-- Die Texte kommen vom Spiel (game.quests) in seiner Sprache.
-- Texte des Mods bewusst ohne Umlaute: nicht jede Schrift des Overlays hat sie.

settings.default{
  quests = true,          -- Tracker an
  quest_sides = 3,        -- wie viele Nebenquests
  quest_steps = 2,        -- offene Schritte je Quest
  quest_battle = 2,       -- im Kampf: 1 wie sonst, 2 eingeklappt, 3 aus
  quest_y = 0.30,         -- Hoehe (Anteil des Bildes) der Oberkante
  quest_width = 280,
  quest_level = true,     -- empfohlenes Level (Kampflevel des Gebiets)
}

local Q = { battle = false }

on("battle", function(started) Q.battle = started end)

-- An/aus per Taste (auf dem Deck: in Steam eine Rueckentaste auf F9 legen) oder im Charaktermenue.
input.bind("quests_toggle", "Deck UI: Quest-Tracker an/aus", "F9")
function DECK.toggle_quests()
  settings.quests = not settings.quests
  if DECK.toast then DECK.toast("Quest-Tracker " .. (settings.quests and "an" or "aus"), DECK.C.accent) end
end
on("hotkey", function(id) if id == "quests_toggle" then DECK.toggle_quests() end end)
on("area", function() Q.battle = false end)

local COL = {
  story = ui.rgba(255, 210, 110, 255),
  side = ui.rgba(150, 200, 255, 255),
  text = ui.rgba(235, 240, 245, 255),
  done = ui.rgba(130, 135, 145, 220),
}

local function title_of(q)
  if q.title and q.title ~= "" then return q.title end
  return q.kind == "story" and "Hauptgeschichte" or "Nebenquest"
end

-- Die offenen Schritte zuerst, hoechstens n; erledigte nur, solange Platz ist.
local function steps_of(q, n)
  local open, done = {}, {}
  for _, t in ipairs(q.tasks or {}) do
    if t.done then done[#done + 1] = t else open[#open + 1] = t end
  end
  local out = {}
  for _, t in ipairs(open) do if #out < n then out[#out + 1] = t end end
  for _, t in ipairs(done) do if #out < n then out[#out + 1] = t end end
  return out, #open
end

local function visible()
  if not settings.quests or not DECK.playing() then return false end
  -- Nur in der Welt: Stadt, Feld oder Dungeon (mit Karte) oder im Kampf; nicht auf Titel, Desktop, Szenen.
  if not (game.map or Q.battle) or game.dialog then return false end
  if menu.current() then return false end
  if Q.battle and settings.quest_battle == 3 then return false end
  return true
end

-- Empfohlenes Level: das Kampflevel des Quest-Gebiets, wie es das Chaos Gate nennt. Fragen geht nur
-- bei offenem Gate und fuer dessen Server; gemerkt wird es dauerhaft (es haengt nur an den Woertern).
local function area_key(t)
  local wd = t.words
  if not (wd and wd[1] and wd[2] and wd[3]) then return nil end
  return tostring(t.server or 0) .. "|" .. wd[1] .. "|" .. wd[2] .. "|" .. wd[3]
end

local function remember(key, level)
  local known = settings.area_levels or {}
  known[key] = level
  settings.area_levels = known
end

-- Am offenen Gate (auch dem des Spiels). Gebiete, auf die es keine Antwort gibt (Woerter noch
-- unbekannt), werden uebersprungen, sonst hielten sie alle anderen auf.
local asked = {}
function DECK.forget_asked() if next(asked) then asked = {} end end
function DECK.learn_levels()
  local gate = game.gate
  if not (gate and game.gate_status) then return end
  local known = settings.area_levels or {}
  for _, q in ipairs(game.quests or {}) do
    for _, t in ipairs(q.tasks or {}) do
      local key = area_key(t)
      if key and not known[key] and (asked[key] or 0) < 90 and (t.server == nil or t.server == gate.server) then
        local st = game.gate_status(t.words[1], t.words[2], t.words[3])
        if st and st.battle_level then
          remember(key, st.battle_level)
        elseif st and st.pending then
          asked[key] = (asked[key] or 0) + 1
        else
          asked[key] = 90
        end
        return -- (hoechstens eine Frage je Bild)
      end
    end
  end
end

-- Im Gebiet selbst: so lernt es auch, wer in der Gruppe mitreist und nie am Gate steht.
local here_at = 0
local function learn_here()
  if ui.time() - here_at < 1 then return end
  here_at = ui.time()
  local a = game.area_info
  local wd = a and a.battle_level and a.words
  if not (wd and wd[1]) then return end
  local known = settings.area_levels or {}
  for _, q in ipairs(game.quests or {}) do
    for _, t in ipairs(q.tasks or {}) do
      local key = area_key(t)
      if key and not known[key] and t.words[1] == wd[1] and t.words[2] == wd[2] and t.words[3] == wd[3] then
        remember(key, a.battle_level)
      end
    end
  end
end

-- Hat die Quest ein offenes Gebiet, dessen Level noch keiner nachgesehen hat?
function DECK.quest_level_missing(q)
  if not settings.quest_level then return false end
  for _, t in ipairs(q.tasks or {}) do
    if not t.done and area_key(t) then return true end
  end
  return false
end

-- Level des naechsten offenen Gebiets einer Quest (sonst des letzten erledigten) und die Farbe:
-- rot weit ueber Kites Level, gold etwas darueber, sonst gruen. nil: keins bekannt.
function DECK.quest_level(q)
  if not settings.quest_level then return nil end
  local lv
  for _, t in ipairs(q.tasks or {}) do
    local key = area_key(t)
    local l = key and settings.area_levels and settings.area_levels[key]
    if l then
      lv = l
      if not t.done then break end
    end
  end
  if not lv then return nil end
  local mine = game.player and game.player.level or 1
  return lv, lv > mine + 4 and DECK.C.bad or lv > mine and DECK.C.gold or DECK.C.good
end

local function draw_quest(q, n, w)
  local steps, open = steps_of(q, n)
  ui.text_colored(q.kind == "story" and COL.story or COL.side, title_of(q))
  -- Das Level neben den Titel, wenn es passt (spart eine Zeile), sonst darunter.
  local lv, lvc = DECK.quest_level(q)
  if lv then
    local t = "empf. Lv " .. lv
    if (ui.text_size(title_of(q))) + (ui.text_size("  " .. t)) < settings.quest_width * DECK.z() then
      ui.same_line()
      ui.text_colored(lvc, t)
    else
      ui.text_colored(lvc, "  " .. t)
    end
  elseif DECK.quest_level_missing(q) and not game.area_info then -- (nur in der Stadt, dort steht das Gate)
    ui.text_colored(COL.done, "  Level: am Chaos Gate ablesen")
  end
  if #steps == 0 then
    ui.text_colored(COL.done, "  Gerade nichts zu tun")
    return
  end
  ui.push_text_wrap(w)
  local dl = ui.draw_list("window")
  local _, lh = ui.text_size("Ag")
  for _, t in ipairs(steps) do
    -- Raute vor dem Schritt: gefuellt offen, Umriss erledigt.
    local x, y = ui.cursor_screen_pos()
    local r = lh * 0.2
    local mx, my = x + lh * 0.45, y + lh * 0.52
    local p = { mx, my - r, mx + r, my, mx, my + r, mx - r, my }
    if t.done then dl:poly(p, COL.done, true, 1) else dl:poly_filled(p, DECK.C.accent) end
    ui.indent(lh)
    ui.text_colored(t.done and COL.done or COL.text, t.text)
    ui.unindent(lh)
  end
  ui.pop_text_wrap()
  if open > n then ui.text_colored(COL.done, "  ... und " .. (open - n) .. " weitere") end
end

on("frame", function()
  if game.valid and settings.quest_level then learn_here() end
  if not visible() or DECK.loot_shown then return end
  local quests = game.quests
  if not quests or #quests == 0 then return end
  local sc = game.screen
  local k = DECK.z()
  local w = settings.quest_width * k
  local folded = Q.battle and settings.quest_battle == 2
  if folded then -- (eingeklappt zeigt nur die Story: ohne sie kein leerer Kasten)
    local story = false
    for _, q in ipairs(quests) do story = story or q.kind == "story" end
    if not story then return end
  end

  -- Direkt unter der Minimap (sonst auf der eingestellten Hoehe).
  local top = DECK.minimap_bottom or (sc.y + sc.h * settings.quest_y)
  ui.set_next_window_pos(sc.x + sc.w - 12 * k, top, "always", 1, 0)
  ui.set_next_window_size(w + 16 * k, 0, "always")
  if DECK.begin_window("Deck UI Quests", { no_title = true, auto_resize = true, no_inputs = true, no_saved = true, no_scrollbar = true }, k) then
    local wrap = ui.cursor_pos() + w
    local sides = 0
    for _, q in ipairs(quests) do
      if q.kind == "story" then
        draw_quest(q, folded and 1 or settings.quest_steps, wrap)
      elseif not folded and sides < settings.quest_sides and #(q.tasks or {}) > 0 then
        -- Im Feld nicht bis in die Schnellleiste unten.
        local _, cy = ui.cursor_screen_pos()
        local _, lh = ui.text_size("Ag")
        if game.area_info and cy + lh * 4 > sc.y + sc.h * 0.73 then break end
        sides = sides + 1
        ui.spacing()
        draw_quest(q, settings.quest_steps, wrap)
      end
    end
  end
  DECK.end_window()
end)

-- Einstellungen (das Fenster "Deck UI settings" im Mods-Fenster; andere Teile haengen sich an).
DECK = DECK or { pages = {} }
DECK.pages[#DECK.pages + 1] = function()
  ui.text("Quest-Tracker")
  local c, v = ui.checkbox("Anzeigen##q", settings.quests)
  if c then settings.quests = v end
  c, v = ui.slider_int("Nebenquests##q", settings.quest_sides, 0, 6)
  if c then settings.quest_sides = v end
  c, v = ui.slider_int("Schritte je Quest##q", settings.quest_steps, 1, 5)
  if c then settings.quest_steps = v end
  c, v = ui.combo("Im Kampf##q", settings.quest_battle, { "Wie sonst", "Eingeklappt", "Aus" })
  if c then settings.quest_battle = v end
  c, v = ui.slider("Höhe auf dem Bild##q", settings.quest_y, 0.05, 0.8, "%.2f")
  if c then settings.quest_y = v end
  c, v = ui.slider_int("Breite##q", settings.quest_width, 180, 460)
  if c then settings.quest_width = v end
  c, v = ui.checkbox("Empfohlenes Level zeigen##q", settings.quest_level)
  if c then settings.quest_level = v end
end
