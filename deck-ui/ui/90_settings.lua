-- Deck UI: das Einstellungsfenster. Jeder Teil haengt seine Seite an DECK.pages an.
DECK = DECK or { pages = {} }

on("settings", function()
  for i, page in ipairs(DECK.pages) do
    if i > 1 then ui.separator() end
    page()
  end
end)
