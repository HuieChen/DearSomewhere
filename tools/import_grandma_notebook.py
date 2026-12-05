"""Extract the supplied PSD's two authored states without changing the original."""
import argparse
import hashlib
import json
from pathlib import Path

from psd_tools import PSDImage

parser = argparse.ArgumentParser()
parser.add_argument("source", type=Path)
args = parser.parse_args()
source_hash = hashlib.sha256(args.source.read_bytes()).hexdigest()
target = Path(__file__).resolve().parents[1] / "assets/authoring/grandma_notebook_20261205"
target.mkdir(parents=True, exist_ok=True)
document = PSDImage.open(args.source)
assert document.size == (2732, 2048) and len(document) == 3
states = {}
for name, selected in (("open", 2), ("closed", 1)):
    for index, layer in enumerate(document):
        layer.visible = index == selected
    image = document.composite(force=True)
    bounds = image.getbbox()
    assert image.mode == "RGBA" and bounds
    image = image.crop(bounds)
    destination = target / (name + ".png")
    image.save(destination)
    states[name] = {"file": destination.name, "source_group_index": selected,
                    "source_bounds": list(bounds), "size": list(image.size),
                    "sha256": hashlib.sha256(destination.read_bytes()).hexdigest()}
assert hashlib.sha256(args.source.read_bytes()).hexdigest() == source_hash
(target / "provenance.json").write_text(json.dumps({
    "source": "User-supplied grandma notebook PSD; original retained privately",
    "source_sha256": source_hash, "source_size": list(document.size),
    "operation": "Composite authored group, crop transparent margins only; no redraw or rescale",
    "ai_generated": False, "states": states,
}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(json.dumps(states, indent=2))
