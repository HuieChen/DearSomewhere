"""Small synthetic draw traces. No Godot instance or player profile required."""
import hashlib
import importlib.util
import json
from pathlib import Path
import struct
import tempfile
import unittest


spec = importlib.util.spec_from_file_location(
    "ending_intervals", Path(__file__).resolve().parents[1] / "tools/ending_intervals.py"
)
intervals = importlib.util.module_from_spec(spec)
spec.loader.exec_module(intervals)


class EndingIntervals(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name)
        self.files = {
            "frames.bin": [1, 60001, 110001, 161001, 217001],
            "process.bin": [0, 2, 61001, 112001, 164001, 218001],
            "predraw.bin": [1, 3, 62001, 113001, 165001],
            "sections.json": [[0, "street"], [2, "ending_still memories 8 busy"],
                              [3, "ending_still title"], [4, "ending_still credits"]],
        }

    def save(self):
        hashes = {}
        for name, values in self.files.items():
            data = (struct.pack(f"<{len(values)}q", *values) if name.endswith(".bin")
                    else json.dumps(values).encode())
            (self.path / name).write_bytes(data)
            hashes[name] = hashlib.sha256(data).hexdigest()
        receipt = {"hashes": hashes, "revision": "example", "passed": False}
        (self.path / "receipt.json").write_text(json.dumps(receipt), encoding="utf8")

    def test_cut_frame_final_section_and_strict_threshold(self):
        self.save()
        summary, _, title, credits = intervals.report(self.path, 50)
        self.assertIn("run_passed=False intervals=3 over_50ms=2", summary)
        self.assertEqual(title, "3\tending_still title\t+0.000\t51.000\t2.000\t1.000\t48.000")
        self.assertEqual(credits, "4\tending_still credits\t+0.000\t56.000\t3.000\t1.000\t52.000")

    def test_readback_mismatch(self):
        self.save()
        (self.path / "predraw.bin").write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "does not match"):
            intervals.report(self.path, 50)

    def test_partial_frame_and_reversed_timestamps(self):
        self.files["predraw.bin"].pop()
        self.save()
        with self.assertRaisesRegex(ValueError, "incomplete"):
            intervals.report(self.path, 50)
        self.files["predraw.bin"].append(160000)
        self.save()
        with self.assertRaisesRegex(ValueError, "frame 4"):
            intervals.report(self.path, 50)

    def test_no_ending_is_not_zero_stalls(self):
        self.files["sections.json"] = [[0, "street"]]
        self.save()
        with self.assertRaisesRegex(ValueError, "no ending_still"):
            intervals.report(self.path, 50)


if __name__ == "__main__":
    unittest.main()
