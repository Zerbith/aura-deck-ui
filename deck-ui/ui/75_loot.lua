-- Deck UI, Teil 8: Hilfe beim Beute-Wuerfeln (online, in der Gruppe).
--
-- Das Spiel waehlt selbst mit dem Controller (R3) oder der Tastatur (H). Dazu zeigt dieses Teil
-- rechts, was die Beute fuer dich bedeutet: passt sie zu deiner Klasse, ist sie besser
-- als das Getragene, und fuer deine Mitspieler ebenso. Wahlweise antwortet es auf jede Beute
-- automatisch (Need, Greed oder Pass).

settings.default{ loot_help = true, loot_auto = 1 } -- loot_auto: 1 aus, 2 Need, 3 Greed, 4 Pass

local AUTO = { nil, "need", "greed", "pass" }
local AUTO_NAMES = { "Aus (selbst wählen)", "Immer Need", "Immer Greed", "Immer Pass" }
local applied = false

local function apply_auto()
  if game.loot_auto then game.loot_auto(AUTO[settings.loot_auto]) end
  applied = true
end
on("load", function() applied = false end)

-- Offene Wuerfe, bei denen wir noch nicht gewaehlt haben (nil: keine). Solange welche da sind,
-- gehoert R3 Auras Beutefenster und nicht der Zielsperre (35_combat.lua).
function DECK.open_rolls()
  local open
  for _, l in ipairs(game.loot or {}) do
    if not l.decided and not l.chosen then open = open or {}; open[#open + 1] = l end
  end
  return open
end

on("frame", function()
  DECK.loot_shown = false
  if not applied then apply_auto() end
  if not (settings.loot_help and DECK.playing()) or menu.current() then return end
  local open = DECK.open_rolls()
  -- Nur Ausruestung laesst sich vergleichen.
  local list = {}
  for _, l in ipairs(open or {}) do
    local info = l.category and l.category <= 9 and DECK.item_info(l.category, l.id)
    if info and #list < 3 then list[#list + 1] = { l, info } end
  end
  if #list == 0 then return end
  DECK.loot_shown = true -- (der Quest-Tracker macht solange Platz)

  -- Rechts unter der Karte: oben in der Mitte steht Auras Fenster mit Need / Greed / Pass.
  local sc = game.screen
  local k = DECK.z()
  ui.set_next_window_pos(sc.x + sc.w - 12 * k, DECK.minimap_bottom or (sc.y + 12 * k), "always", 1, 0)
  if DECK.begin_window("Deck UI Beute", { no_title = true, auto_resize = true, no_inputs = true, no_saved = true, no_scrollbar = true }, k, ui.rgba(9, 14, 24, 255)) then
    for i, e in ipairs(list) do
      local l, info = e[1], e[2]
      if i > 1 then ui.separator() end
      DECK.icon_before(DECK.item_icon(l.category, l.id))
      ui.text_colored(DECK.C.gold, tostring(l.name or "?"))
      ui.same_line()
      ui.text_colored(DECK.C.dim, string.format("%d s", math.floor(l.seconds_left or 0)))
      for _, c in ipairs(game.party or {}) do
        local r = DECK.judge(info, c)
        if r then
          ui.text(" " .. (c.name or "?"))
          ui.same_line()
          local t, col = DECK.judge_text(r)
          ui.text_colored(col, ((r.ok and r.better) and "besser: " or "") .. t)
        end
      end
    end
  end
  DECK.end_window()
end)

DECK.pages[#DECK.pages + 1] = function()
  ui.text("Beute-Würfeln")
  local c, v = ui.checkbox("Zeigen, was die Beute für die Gruppe bedeutet##lo", settings.loot_help)
  if c then settings.loot_help = v end
  c, v = ui.combo("Automatisch antworten##lo", settings.loot_auto, AUTO_NAMES)
  if c then settings.loot_auto = v; apply_auto() end
end
