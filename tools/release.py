"""Baut deck-ui.zip und deck-ui.json (die Update-Datei fuer Aura).

python tools/release.py QUELLE   QUELLE: Ordner mit deck-ui/ und den Anleitungen
"""
import hashlib, json, pathlib, shutil, sys, zipfile

repo = pathlib.Path(__file__).resolve().parent.parent
src = pathlib.Path(sys.argv[1])
shutil.rmtree(repo / "deck-ui", ignore_errors=True)
shutil.copytree(src / "deck-ui", repo / "deck-ui")
shutil.copy(src / "ANLEITUNG-DECK-UI.md", repo / "README.md")
shutil.copy(src / "ANLEITUNG-SCHNELLZAUBER.md", repo / "ANLEITUNG-SCHNELLZAUBER.md")
readme = (repo / "README.md").read_text(encoding="utf-8")
readme += """
## Herkunft

Deck UI ist ein inoffizieller Fan-Mod für [Aura](https://github.com/denoflionsx/Aura) und enthält keine Dateien des Spiels, nur
eine kleine Liste, welche Gegnerart gegen welches Element schwach ist.
Die Symbole stammen aus Aether, einem Beispiel-Mod von Aura (CC0).
"""
(repo / "README.md").write_text(readme, encoding="utf-8", newline="\n")


def digest(folder):
    """Wie tools/ui_mods.py in Aura: daran erkennt das Spiel eine unveraenderte Kopie."""
    h = hashlib.sha256()
    for p in sorted((p for p in folder.rglob("*") if p.is_file()), key=lambda p: p.relative_to(folder).as_posix()):
        data = p.read_bytes()
        h.update(f"{p.relative_to(folder).as_posix()}\0{len(data)}\0".encode())
        h.update(data)
    return h.hexdigest()


feed = repo / "deck-ui.json"
releases = json.loads(feed.read_text(encoding="utf-8")).get("releases", {}) if feed.exists() else {}
mod = json.loads((repo / "deck-ui/mod.json").read_text(encoding="utf-8"))
v = mod["version"]
(repo / "dist").mkdir(exist_ok=True)
out = repo / "dist/deck-ui.zip"
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted((repo / "deck-ui").rglob("*")):
        if f.is_file():
            z.write(f, f.relative_to(repo).as_posix())
data = out.read_bytes()
site = "https://github.com/Zerbith/aura-deck-ui/releases"
info = {"version": v, "notes": mod["notes"].split(" 0.")[0], "page": f"{site}/tag/v{v}",
        "url": f"{site}/download/v{v}/deck-ui.zip", "size": len(data), "sha256": hashlib.sha256(data).hexdigest(),
        "releases": {**releases, v: digest(repo / "deck-ui")}}
feed.write_text(json.dumps(info, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
print(v, len(data), info["sha256"][:16], info["notes"])
