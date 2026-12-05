"""Prepare the supplied Display P3 exports and the two separable PSD clasp layers."""
import argparse
import hashlib
import json
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageCms
from psd_tools import PSDImage


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def srgb(image, profile):
    return ImageCms.profileToProfile(image, profile, ImageCms.createProfile("sRGB"), outputMode="RGBA")


def save(image, path):
    # Godot samples the resulting sRGB bytes. Strip private EXIF and profile metadata.
    image.info.clear()
    image.save(path)
    return {"file": path.name, "size": list(image.size), "sha256": digest(path)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="original layered notebook PSD")
    parser.add_argument("png_directory", type=Path, help="directory containing the six authored PNG exports")
    args = parser.parse_args()
    target = Path(__file__).resolve().parents[1] / "assets/authoring/grandma_notebook_20261205"
    names = ["未命名作品(1).png", "2.png", "未命名作品 3.png", "未命名作品 4.png", "未命名作品 5.png", "未命名作品 6.png"]
    roles = ["open", "open_02", "open_03", "open_04", "open_05", "closed"]
    states = {}
    for role, name in zip(roles, names):
        source = args.png_directory / name
        with Image.open(source) as image:
            assert image.mode == "RGBA" and image.size == (2732, 2048)
            profile = ImageCms.ImageCmsProfile(BytesIO(image.info["icc_profile"]))
            bounds = image.getchannel("A").getbbox()
            visible = image.crop(bounds)
            states[role] = {**save(srgb(visible, profile), target / (role + ".png")),
                            "source": name, "source_sha256": digest(source), "source_bounds": list(bounds)}

    psd = PSDImage.open(args.source)
    assert psd.size == (2732, 2048) and digest(args.source) == "19892b50ee580d56231a1edd64b7169ddf65beb62221171938998e51bab2d4c7"
    for i, layer in enumerate(psd):
        layer.visible = i == 1
    strap, cap = psd[1][10], psd[1][11]
    mask = strap.topil(apply_icc=False).getchannel("A")
    patch_bounds = mask.getbbox()
    assert patch_bounds == (1675, 779, 1939, 963)
    strap.visible = cap.visible = False
    backing = psd.composite(viewport=patch_bounds, force=True, apply_icc=False)
    cover = visible.copy()
    cover.paste(backing, (patch_bounds[0] - bounds[0], patch_bounds[1] - bounds[1]))
    # The strap's own silhouette separates it without baking pink jacket pixels into its edges.
    strap_back = strap.topil(apply_icc=False).crop(patch_bounds)
    strap_face = Image.alpha_composite(strap_back, cap.topil(apply_icc=False).crop(patch_bounds))
    parts = {}
    for role, image in [("cover_body", cover), ("clasp_front", strap_face), ("clasp_back", strap_back)]:
        parts[role] = save(srgb(image, profile), target / (role + ".png"))
    receipt = {"source_size": list(psd.size), "layer_source_sha256": digest(args.source),
               "operation": "Trim transparent margins and convert embedded Display P3 to sRGB. Preserve five paper pairings. For motion separate the authored strap and cap, PSD cover group layers 10 and 11, and reveal the original jacket underneath.",
               "clasp_source_bounds": list(patch_bounds), "ai_generated": False, "states": states, "moving_parts": parts}
    (target / "provenance.json").write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
