"""Turns Web/src/strings.json into Resources/Localizable.xcstrings."""
import json
from pathlib import Path

root = Path(__file__).resolve().parent.parent
words = json.loads((root / "Web/src/strings.json").read_text(encoding="utf-8"))


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


catalog = {
    "sourceLanguage": "en",
    "strings": {key: {"extractionState": "manual", "localizations": {"en": unit(en), "tr": unit(tr)}} for key, (en, tr) in sorted(words.items())},
    "version": "1.0",
}
(root / "Resources/Localizable.xcstrings").write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
