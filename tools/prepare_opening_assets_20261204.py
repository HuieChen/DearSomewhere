from __future__ import annotations

import hashlib
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
COVER_SOURCE = ROOT / "assets/authoring/opening_cover_20261204"
BAG_SOURCE = ROOT / "assets/authoring/backpack_20261204"


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def bounds_for_rows(image: Image.Image, top: int, bottom: int, pad: int = 20) -> tuple[int, int, int, int]:
    alpha = image.getchannel("A")
    mask = Image.new("L", image.size, 0)
    mask.paste(alpha.crop((0, top, image.width, bottom)), (0, top))
    box = mask.getbbox()
    if box is None:
        raise RuntimeError(f"No artwork found in row band {top}:{bottom}")
    x0, y0, x1, y1 = box
    return max(0, x0 - pad), max(0, y0 - pad), min(image.width, x1 + pad), min(image.height, y1 + pad)


def save_scaled_crop(image: Image.Image, box: tuple[int, int, int, int], path: Path, scale: float) -> None:
    cut = image.crop(box)
    size = (round(cut.width * scale), round(cut.height * scale))
    cut = cut.resize(size, Image.Resampling.LANCZOS)
    path.parent.mkdir(parents=True, exist_ok=True)
    cut.save(path, optimize=True)


def main() -> None:
    bg = Image.open(COVER_SOURCE / "source_background.png").convert("RGBA")
    overlay = Image.open(COVER_SOURCE / "source_title_overlay.png").convert("RGBA")
    if bg.size != overlay.size:
        raise RuntimeError(f"Cover layer mismatch: {bg.size} != {overlay.size}")

    # The 2x logical canvas retains detail on the 2560x1440 review window.
    canvas = (3200, 1800)
    bg_runtime = bg.resize(canvas, Image.Resampling.LANCZOS)
    bg_runtime.save(COVER_SOURCE / "cover_background_2x.png", optimize=True)
    preview = Image.alpha_composite(bg, overlay).resize((1920, 1080), Image.Resampling.LANCZOS)
    preview.save(COVER_SOURCE / "cover_composite_preview.png", optimize=True)

    overlay_runtime = COVER_SOURCE / "elements"
    scale = canvas[0] / bg.width
    boxes = {
        "logo": bounds_for_rows(overlay, 220, 1450, 18),
        "start": bounds_for_rows(overlay, 1480, 2110, 18),
        "chapter": bounds_for_rows(overlay, 2200, 2850, 18),
        "setting": bounds_for_rows(overlay, 2920, 3570, 18),
        "exit": bounds_for_rows(overlay, 3570, 4085, 18),
    }
    for name, box in boxes.items():
        save_scaled_crop(overlay, box, overlay_runtime / f"{name}.png", scale)

    # Recover the supplied 90-degree-tilted backpack artwork without repainting it.
    bag = Image.open(BAG_SOURCE / "source_backpack_open.png").convert("RGBA")
    bag = bag.transpose(Image.Transpose.ROTATE_270)  # clockwise 90 degrees
    # Discard isolated transparent-canvas pixels in the supplied PNG; retain a
    # small antialiased rim around the painted backpack itself.
    alpha = np.asarray(bag.getchannel("A"))
    binary = alpha > 128
    visited = np.zeros(binary.shape, dtype=bool)
    height, width = binary.shape
    largest: list[tuple[int, int]] = []
    for seed_y, seed_x in zip(*np.where(binary)):
        if visited[seed_y, seed_x]:
            continue
        queue = deque([(int(seed_y), int(seed_x))])
        visited[seed_y, seed_x] = True
        component: list[tuple[int, int]] = []
        while queue:
            cy, cx = queue.pop()
            component.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < height and 0 <= nx < width and binary[ny, nx] and not visited[ny, nx]:
                        visited[ny, nx] = True
                        queue.append((ny, nx))
        if len(component) > len(largest):
            largest = component
    if not largest:
        raise RuntimeError("No backpack artwork found after rotation")
    ys = [point[0] for point in largest]
    xs = [point[1] for point in largest]
    x0, y0, x1, y1 = min(xs), min(ys), max(xs) + 1, max(ys) + 1
    core_pixels = np.zeros((height, width), dtype=np.uint8)
    for cy, cx in largest:
        core_pixels[cy, cx] = 255
    core = Image.fromarray(core_pixels, "L").filter(ImageFilter.MaxFilter(5))
    keep = (np.asarray(core) > 0) & ~((alpha > 128) & (core_pixels == 0))
    rgba = np.asarray(bag).copy()
    rgba[:, :, 3] = np.where(keep, rgba[:, :, 3], 0)
    bag = Image.fromarray(rgba, "RGBA")
    pad = 16
    bag = bag.crop((max(0, x0 - pad), max(0, y0 - pad), min(bag.width, x1 + pad), min(bag.height, y1 + pad)))
    bag.save(BAG_SOURCE / "backpack_open_cw90.png", optimize=True)

    # The supplied scroll is a white-matted JPEG. Build a color-key mask from
    # its warm paper chroma, recover edge colors, crop it, then upscale/sharpen.
    scroll_path = COVER_SOURCE / "source_scroll_photo.jpg"
    scroll = Image.open(scroll_path).convert("RGB")
    rgb = np.asarray(scroll, dtype=np.float32)
    blue = rgb[:, :, 2]
    # The photographed white matte is neutral; the parchment's blue channel
    # is at least ~25 levels darker. Use that channel for a stable edge matte
    # instead of letting JPEG chroma noise leave a pale fringe.
    alpha = np.clip((252.0 - blue) / 24.0, 0.0, 1.0)
    alpha[blue <= 228.0] = 1.0
    alpha[alpha < 0.025] = 0.0
    safe_alpha = np.maximum(alpha, 0.08)[..., None]
    unmatte = np.clip(255.0 - (255.0 - rgb) / safe_alpha, 0.0, 255.0).astype(np.uint8)
    rgba = np.dstack((unmatte, np.round(alpha * 255).astype(np.uint8)))
    keyed = Image.fromarray(rgba, "RGBA")
    mask = keyed.getchannel("A")
    box = mask.point(lambda a: 255 if a > 8 else 0).getbbox()
    if box is None:
        raise RuntimeError("The scroll color-key produced an empty alpha mask")
    keyed = keyed.crop(box)
    target_width = 2700
    target_height = round(keyed.height * target_width / keyed.width)
    keyed = keyed.resize((target_width, target_height), Image.Resampling.LANCZOS)
    keyed = keyed.filter(ImageFilter.UnsharpMask(radius=1.7, percent=85, threshold=3))
    keyed.save(COVER_SOURCE / "scroll_overlay_upscaled.png", optimize=True)

    manifest = {
        "created_from_user_supplied_layers": True,
        "cover": {
            "canvas_source_px": list(bg.size),
            "runtime_canvas_px": list(canvas),
            "source_files": {
                "background": {"file": "source_background.png", "sha256": sha256(COVER_SOURCE / "source_background.png")},
                "title_overlay": {"file": "source_title_overlay.png", "sha256": sha256(COVER_SOURCE / "source_title_overlay.png")},
            },
            "element_source_bounds": {key: list(value) for key, value in boxes.items()},
            "element_paths": {key: f"elements/{key}.png" for key in boxes},
            "composition": "Layered in Godot. Base art stays stationary; title lettering and four supplied paper tags are separate animated, accessible hit targets.",
        },
        "backpack": {
            "source_file": "source_backpack_open.png",
            "source_sha256": sha256(BAG_SOURCE / "source_backpack_open.png"),
            "transform": "clockwise 90 degrees, then cropped to original alpha bounds; colors and shapes untouched",
            "runtime_file": "assets/authoring/backpack_20261204/backpack_open_cw90.png",
            "runtime_dimensions_px": list(bag.size),
        },
        "scroll": {
            "source_file": "source_scroll_photo.jpg",
            "source_sha256": sha256(scroll_path),
            "transform": "white matte removed by warm-chroma alpha recovery; crop; 3x Lanczos upscale; restrained unsharp mask",
            "runtime_file": "scroll_overlay_upscaled.png",
            "runtime_dimensions_px": list(keyed.size),
        },
    }
    COVER_SOURCE.joinpath("provenance.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    BAG_SOURCE.joinpath("provenance.json").write_text(json.dumps(manifest["backpack"], ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"cover": boxes, "scroll": list(keyed.size), "backpack": list(bag.size)}, ensure_ascii=False))


if __name__ == "__main__":
    main()
