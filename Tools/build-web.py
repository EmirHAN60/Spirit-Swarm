"""Joins Web/src into the single file Web/index.html."""
import base64
from pathlib import Path

web = Path(__file__).resolve().parent.parent / "Web"
read = lambda name: (web / "src" / name).read_text(encoding="utf-8")
# A smaller copy of Resources/Assets.xcassets/bridge.imageset/bridge.png.
stones = base64.b64encode((web / "src" / "bridge.jpg").read_bytes()).decode()
parts = [f"const BRIDGE = 'data:image/jpeg;base64,{stones}'"]
parts += [read(f"{name}.js") for name in ("rules", "art", "view", "sound")]
parts += [f"const STRINGS = {read('strings.json')}", read("game.js")]
(web / "index.html").write_text(read("head.html") + "\n".join(parts) + "</script>\n</body>\n</html>\n", encoding="utf-8")
