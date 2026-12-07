"""Build small PCM contact resources from the already licensed oil recordings.

No resampling or synthesis. Native AudioStreamWAV resources avoid a platform
importer's QOA/ADPCM transcode changing the representation after export.
"""
from pathlib import Path
import array
import hashlib
import json
import sys
import wave

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "modules/restaurant/assets/audio/recorded"
MANIFEST = FOLDER / "manifest.json"

def build():
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    bank_path = ROOT / "modules/restaurant/data/audio_bank.json"
    bank = json.loads(bank_path.read_text(encoding="utf-8"))
    entries = []
    paths = []
    for variant in (1, 2):
        source = FOLDER / f"pour_oil_{variant:02}.wav"
        source_path = "res://" + source.relative_to(ROOT).as_posix()
        source_info = next(x for x in manifest["clips"] if x["file"] == source_path)
        original_hash = hashlib.sha256(source.read_bytes()).hexdigest()
        if original_hash != source_info["sha256"]:
            raise ValueError(f"Source hash mismatch: {source.name}")
        with wave.open(str(source)) as wav:
            assert wav.getsampwidth() == 2 and wav.getnchannels() == 1
            rate = wav.getframerate()
            pcm = array.array("h", wav.readframes(round(rate * .32)))
        if sys.byteorder != "little": pcm.byteswap()
        for i in range(len(pcm)):
            gain = min(1., i / max(1, round(rate * .006)), (len(pcm)-1-i) / max(1, round(rate * .035)))
            pcm[i] = round(pcm[i] * gain)
        if sys.byteorder != "little": pcm.byteswap()
        raw = pcm.tobytes()
        name = f"oil_contact_{variant:02}.tres"
        result = ('[gd_resource type="AudioStreamWAV" format=3]\n\n[resource]\n'
                  'format = 1\nloop_mode = 0\n'
                  f'mix_rate = {rate}\nstereo = false\n'
                  'data = PackedByteArray(' + ', '.join(str(x) for x in raw) + ')\n')
        target = FOLDER / name
        target.write_text(result, encoding="utf-8", newline="\n")
        resource_path = "res://" + target.relative_to(ROOT).as_posix()
        paths.append(resource_path)
        entries.append({"file":resource_path, "derived_from":source_path,
                        "derived_source_sha256":original_hash, "source_id":source_info["source_id"],
                        "edit":"first 320ms of shipped excerpt; 6ms in / 35ms out linear fades",
                        "license":"CC0-1.0", "frames":len(raw)//2, "sample_rate":rate,
                        "channels":1, "loop":False, "pcm_sha256":hashlib.sha256(raw).hexdigest(),
                        "sha256":hashlib.sha256(target.read_bytes()).hexdigest()})
    manifest["contact_derivatives"] = entries
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    bank["oil_contact"] = paths
    bank_path.write_text(json.dumps(bank, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    print(json.dumps({"contacts":entries}, ensure_ascii=False))

if __name__ == "__main__": build()
