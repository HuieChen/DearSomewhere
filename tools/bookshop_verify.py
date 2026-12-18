"""Verify local reader sources. Optional --write refreshes the human-readable register."""
import hashlib
import re
import json
import sys
import struct
import zlib
from collections import Counter
from pathlib import Path

root = Path(__file__).resolve().parents[1]
art = root / "assets/bookshop"
review = root / "design/bookshop"
library = art / "library"
plates = art / "plates"
read = lambda path: json.loads(path.read_text("utf8"))
sha = lambda path: hashlib.sha256(path.read_bytes()).hexdigest()
records = read(review / "rights_manifest.json")
credits = read(plates / "credits.json")
editions = read(library / "editions.json")
assert len({v["sha256"] for v in credits.values()}) == len(records) == 178
assert {r["book_id"] for r in records} == set(credits)
translations = read(library / "translations.json")
folios = {k for k, meta in translations.items() if "folio" in meta}
assert folios == {p.stem for p in library.glob("*.folio")}
assert set(editions) | (set(translations) - folios) == {p.stem for p in library.glob("*.txt")} == {p.stem for p in library.glob("*.idx")}
output = [
    "# 书店藏书和封面图录", "",
    "图录中的链接供开发和查验使用。游戏从本地读取正文，阅读时无需联网。年份按所选文本的出版年代设置，部分采用作品初版年。它也用来决定纸色和页边磨损。", "",
    "所有封面图片来自[克利夫兰艺术博物馆开放馆藏](https://www.clevelandart.org/open-access)。每件作品的馆藏记录均标注为 CC0。封面题字、装帧、取景和书脊由游戏排版。完整的作者、年代、原始图片来源和校验值见[图像清单](../../assets/bookshop/plates/credits.json)。", "",
    "表中“已售罄”表示本次未收录，包含未获授权、尚未核实特定译本或缺少必要图解的书。文本记录见[版次表](rights_manifest.json)。本次没有导入未经核实的现代译本或出版社封面。", "",
    "中文版只提供中文，英文版只提供英文。表格列出全部入库版本，当前语言缺书时显示已售罄。译本信息、核对范围和署名依据见[中文译本记录](TRANSLATIONS.md)。中英文选集篇目可能不同。", "",
    "|编号|书名|收录情况|文本年代|译者或版本|封面图像|", "|---|---|---|---|---|---|"
]
def verify_layouts(path, expected_sha, characters):
    # The Godot 4 store_var payload is a dictionary of six PackedInt32Arrays.
    binary = path.read_bytes()
    header = (expected_sha + "\n").encode("ascii")
    assert binary.startswith(header)
    pos = len(header)
    size, kind, count = struct.unpack_from("<III", binary, pos)
    pos += 12
    assert size == len(binary) - len(header) - 4 and kind == 27 and count == 6
    settings = set()
    pages = 0
    for _ in range(count):
        key_type, key, value_type, n = struct.unpack_from("<IIII", binary, pos)
        pos += 16
        assert key_type == 2 and value_type == 30 and n > 0
        settings.add(key)
        offsets = struct.unpack_from(f"<{n}I", binary, pos)
        pos += n * 4
        assert offsets[0] == 0 and offsets[-1] < characters
        assert all(a < b for a, b in zip(offsets, offsets[1:]))
        pages += n
    assert pos == len(binary) and settings == {214, 218, 244, 248, 274, 278}
    return pages


total_pages = 0
totals = Counter()
nchars = 0
nsections = 0
for record in records:
    key = record["book_id"]
    picture = credits[key]
    source = art / "rodin_1979_138.jpg" if key == "S06" else plates / (key + ".jpg.bin")
    assert picture["license"] == record["image_license"] == "CC0"
    assert picture["object"] == record["image_source"]
    assert source.read_bytes()[:2] == b"\xff\xd8" and sha(source) == picture["sha256"], key
    year = "—"
    note = record["translator"] or "—"
    if key in editions:
        meta = editions[key]
        path = library / (key + ".txt")
        assert record["status"] == "HISTORICAL_TEXT" and sha(path) == record["sha256"] == meta["sha256"], key
        total_pages += verify_layouts(library / (key + ".idx"), meta["sha256"], meta["length"])
        text = path.read_text("utf8")
        if meta["lang"] == "en":
            assert not re.search(r"[\u3400-\u9fff]", text), key
        assert len(text) == meta["length"] and "http://" not in text and "https://" not in text
        previous = -1
        for title, position in meta["sections"]:
            assert text.startswith(title, position) and position > previous, key
            previous = position
        nchars += len(text)
        nsections += bool(meta["sections"])
        lang = {"zh":"中文","en":"英文","de":"德文","it":"意大利文"}[meta["lang"]]
        totals[lang] += 1
        status = "[" + lang + "](" + record["text_source"] + ")"
        year = meta["year"] or "—"
        note = {"008":"传世四卷本","074":"文字本","077":"文字本","083":"文字本","093":"六十四则","053":"文字本，含七章与附注"}.get(key, note)
    elif key.startswith("S"):
        assert record["status"] == "PROJECT_ORIGINAL_DRAFT"
        totals["original"] += 1
        status = "小镇印本 · 中文及英文"
        note = "某生者 / Someone Alive" if key=="S06" else "小镇印本"
    else:
        assert record["status"] in ("PENDING_EDITION", "ORDER_ONLY") and not record["text_source"]
        totals["sold"] += 1
        status = "已售罄"
    if key + "-zh" in translations:
        cn = translations[key + "-zh"]
        status = f'[中文 · {cn["scope"]}]({cn["sources"][0]})' + (" / " + status if key in editions else "")
        year = str(cn["year"] or "—") + (f" / {year}" if key in editions else "")
        note = (cn["translator"] or "原文") + (f" / {note}" if key in editions else "")
    name = picture["artwork"].replace("|", "｜").replace("\r", " ").replace("\n", " ")
    output.append(f'|{key}|{record["title"]}|{status}|{year}|{note}|[{name}]({picture["object"]})|')
locales = read(library / "locales.json")
catalogue = (root / "scripts/bookshop/catalogue.gd").read_text("utf8")
books = {k: json.loads(v) for k, v in re.findall(r'^\s*"([SR]?\d+)": (\{.*\}),?$', catalogue, re.M)}
words = re.findall(r'^\s*"([\w.]+)": (\[.*\]),?$', catalogue, re.M)
assert set(locales) == set(credits) == set(books)
assert {k for k in books if k.startswith("S")} == {"S01", "S02", "S03", "S04", "S06", "S10"}
assert len(words) >= 355 and len(dict(words)) == len(words)
for name, pair in words:
    zh, en = json.loads(pair)
    assert zh.strip() and en.strip() and not re.search(r"[\u3400-\u9fff]", en), name
    tokens = r"\{[^{}]+\}"
    assert sorted(re.findall(tokens, zh)) == sorted(re.findall(tokens, en)), name
    assert not re.search("[a-zA-Z]{2}", re.sub(tokens, "", zh)), name
print("BILINGUAL", len(books), "UI", len(words), "REVIEWS", sum(bool(b["review"]) for b in books.values()))
for key, entry in locales.items():
    original = books[key]
    for field in ["title", "author", "review", "body"]:
        zh = entry.get("zh_" + field, original.get(field, ""))
        if field == "body":
            zh = zh.replace("Solmere", "小镇")
        en = entry.get(field, "")
        assert bool(zh.strip()) == bool(en.strip()), (key, field)
        assert not re.search("[a-zA-Z]{2}", zh) and not re.search(r"[\u3400-\u9fff]", en), (key, field)
    assert entry["title"] and entry["author"]
    assert not any("\u3400" <= c <= "\u9fff" for c in entry["title"] + entry["author"] + entry.get("body", ""))
    if key.startswith("S"):
        digest = hashlib.sha256(original["body"].encode()).hexdigest()
        assert digest == original["sha256"] == next(r["sha256"] for r in records if r["book_id"] == key), key
        assert hashlib.sha256(entry["body"].encode()).hexdigest() == entry["sha256"]
for binding, meta in translations.items():
    key = binding.removesuffix("-zh")
    assert binding == key + "-zh" and key in credits and (key not in editions or editions[key]["lang"] == "en")
    assert meta["lang"] == "zh" and meta["sources"]
    if key == "015":
        assert not meta["translator"] and len(meta["sections"]) == 33
    else:
        assert meta["translator"] and 0 < meta["died"] < 1976
    if binding in folios:
        path = library / (binding + ".folio")
        offsets = meta["folio"]
        assert sha(path) == meta["sha256"] and offsets[0] == 0 and offsets[-1] == path.stat().st_size
        assert len(offsets) == meta["length"] + 1 and len(meta["source_ranges"]) == len(meta["sources"])
        assert sum(b-a+1 for a,b in meta["source_ranges"]) - len(meta.get("source_blanks", [])) == meta["length"]
        with path.open("rb") as f:
            for a, b in zip(offsets, offsets[1:]):
                assert f.tell() == a and b > a
                page = f.read(b-a)
                assert page.startswith(b"\x89PNG\r\n\x1a\n") and page.endswith(b"IEND\xaeB`\x82")
                # Decode each grayscale scanline stream and verify CRCs, including interior pages.
                index = 8
                payload = bytearray()
                while index < len(page):
                    size, tag = struct.unpack_from(">I4s",page,index)
                    end = index + 8 + size
                    assert zlib.crc32(page[index+4:end]) == struct.unpack_from(">I",page,end)[0]
                    if tag == b"IDAT":
                        payload.extend(page[index+8:end])
                    index = end + 4
                width, height, depth, color = struct.unpack_from(">IIBB",page,16)
                assert index == len(page) and depth == 1 and color == 0
                assert len(zlib.decompress(payload)) == height * (1 + (width+7)//8)
        previous = -1
        for title, leaf in meta["sections"]:
            assert title and previous < leaf < meta["length"], binding
            previous = leaf
        totals["影印页"] += meta["length"]
        totals["影印本"] += 1
        continue
    path = library / (binding + ".txt")
    text = path.read_text("utf8")
    assert sha(path) == meta["sha256"] and len(text) == meta["length"] and meta["translator"] in text[:100]
    assert "http" not in text and "�" not in text
    previous = -1
    for title, position in meta["sections"]:
        assert text.startswith(title, position) and position > previous, binding
        previous = position
    total_pages += verify_layouts(library / (binding + ".idx"), meta["sha256"], len(text))
    nchars += len(text)
    totals["原文" if key == "015" else "中译本"] += 1
doc = review / "CATALOGUE.md"
table = "\n".join(output) + "\n"
if "--write" in sys.argv:
    doc.write_bytes(table.encode("utf8"))
assert doc.read_text("utf8") == table
print("LEAVES", total_pages, "CREDITS", len(credits), "TEXTS", len(editions) + len(translations), "CHARACTERS", nchars, "CONTENTS", nsections,
      json.dumps(totals, ensure_ascii=True))
