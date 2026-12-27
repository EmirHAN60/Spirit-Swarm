"""Joins Web/src into the single file Web/index.html."""
import base64
import json
from pathlib import Path

web = Path(__file__).resolve().parent.parent / "Web"
read = lambda name: (web / "src" / name).read_text(encoding="utf-8")
# A smaller copy of Resources/Assets.xcassets/bridge.imageset/bridge.png.
stones = base64.b64encode((web / "src" / "bridge.jpg").read_bytes()).decode()
parts = [f"const BRIDGE = 'data:image/jpeg;base64,{stones}'"]
pictures = lambda folder: {one.stem: "data:image/webp;base64," + base64.b64encode(one.read_bytes()).decode() for one in sorted((web / "src" / folder).glob("*.webp"))}
parts += [f"const BACKDROP = {json.dumps(pictures('backdrop'))}", f"const GATES = {json.dumps(pictures('gates'))}", f"const SPRITES = {json.dumps(pictures('sprites'))}"]
audio = {one.stem: base64.b64encode(one.read_bytes()).decode() for one in sorted((web / "src" / "audio").glob("*.mp3"))}
parts += [f"const AUDIO = {json.dumps(audio)}"]
parts += [read(f"{name}.js") for name in ("rules", "art", "view", "sound")]
parts += [f"const STRINGS = {read('strings.json')}", read("game.js")]
(web / "index.html").write_text(read("head.html") + "\n".join(parts) + "</script>\n</body>\n</html>\n", encoding="utf-8")
