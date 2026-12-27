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

Deck UI ist ein inoffizieller Fan-Mod für [Aura](https://github.com/denoflionsx/Aura) und enthält keine Spieldaten.
Die Symbole stammen aus Aether, einem Beispiel-Mod von Aura (CC0).
"""
(repo / "README.md").write_text(readme, encoding="utf-8", newline="\n")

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
        "url": f"{site}/download/v{v}/deck-ui.zip", "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
(repo / "deck-ui.json").write_text(json.dumps(info, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
print(v, len(data), info["sha256"][:16], info["notes"])
