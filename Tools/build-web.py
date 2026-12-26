"""Joins Web/src into the single file Web/index.html."""
from pathlib import Path

web = Path(__file__).resolve().parent.parent / "Web"
read = lambda name: (web / "src" / name).read_text(encoding="utf-8")
parts = [read(f"{name}.js") for name in ("rules", "art", "view", "sound")]
parts += [f"const STRINGS = {read('strings.json')}", read("game.js")]
(web / "index.html").write_text(read("head.html") + "\n".join(parts) + "</script>\n</body>\n</html>\n", encoding="utf-8")
