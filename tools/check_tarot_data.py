#!/usr/bin/env python3
"""Audit the offline tarot corpus. Run from any directory with Python 3.9+.

A clean result establishes data coverage, not reading quality or UI behaviour.
All diagnostics include the source key so copy can be reviewed in context.
"""
from collections import Counter, defaultdict
from difflib import SequenceMatcher
import json
from pathlib import Path
import re
import sys
from unicodedata import normalize

DATA = Path(__file__).resolve().parents[1] / "data" / "tarot_table"
TAGS = set(("不确定 停顿 公平 内省 冲击 分享 分歧 变化 合作 喜悦 回忆 回顾 坚持 失落 学习 安全 完成 希望 平衡 开始 "
            "束缚 清晰 温和 照料 独立 疲惫 练习 结束 结构 能力 行动 观察 认可 负担 资源 过度 连接 迟滞 选择 释放 错位").split())
DOMAINS = set("general love study career money friendship choice".split())
FILES = {"major": range(22), "wands_cups": range(22, 50), "swords_coins": range(50, 78)}

# Independent fixture: each stable question id binds a spread, horizon and focus.
QUESTIONS = {
    "general": """today:D:today:day tomorrow:D:tomorrow:outlook week:G:7d:rhythm seven_days:W:7d:changes
        month:G:1m:window quarter:M:3m:pace half_year:H:6m:review year:Y:12m:seasons luck:G:soon:opportunity
        caution:A:soon:risk turn:E:soon:opening""",
    "love": """outlook:G:soon:attraction quarter:M:3m:closeness meet:E:soon:meeting next:G:next:compatibility closer:F:soon:reciprocity
        impression:F:now:perception expect:F:now:needs now:R:now:bond barrier:A:now:friction future:F:ahead:path
        reconnect:F:soon:contact invest:F:ahead:effort caution:A:soon:boundaries""",
    "study": """outlook:G:soon:progress quarter:M:3m:practice exam:E:next:exam admission:E:next:application
        effort:E:ahead:feedback influence:A:now:conditions direction:A:now:direction""",
    "career": """outlook:G:soon:work quarter:M:3m:direction opening:E:soon:opening search:E:soon:search
        barrier:A:now:obstacle project:T:ahead:delivery direction:A:ahead:change long:C:long:endurance""",
    "money": "today:D:today:cash outlook:G:soon:resources month:G:1m:budget quarter:M:3m:balance chance:G:soon:opportunity caution:A:now:cost",
    "friendship": """outlook:G:soon:company meet:E:soon:introduction bond:R:now:bond impression:F:now:perception
        future:F:ahead:path conflict:A:now:friction caution:A:soon:tact""",
    "deep": """life:C:now:identity outlook:C:soon:direction quarter:C:3m:conditions love:C:ahead:attachment study:C:ahead:priorities
        career:C:ahead:scope difficulty:C:ahead:knot paths:B:ahead:tradeoff""",
}
DEEP_DOMAIN = {"love": "love", "study": "study", "career": "career", "paths": "choice"}

# Directed edges use zero-based indices, like the runtime. Only the cross may
# have an out-of-order time edge (the past at slot 3 precedes slot 1).
SPREADS = {
    "D": ("theme", ""),
    "T": ("past present future", "0-1-t 1-2-t 0-2-span"),
    "G": ("present chance challenge", "0-1-lift 1-2-test 0-2-test"),
    "A": ("present obstacle advice", "0-1-test 1-2-aid 0-2-aid"),
    "E": ("prep factor outcome", "0-1-context 1-2-t 0-2-span"),
    "R": ("view relation trend", "0-1-bond 1-2-t 0-2-span"),
    "F": ("self other bond obstacle trend", "0-1-bond 2-3-test 3-4-t 0-2-bond 1-2-bond"),
    "B": ("pivot path_a end_a path_b end_b", "1-2-t 3-4-t 1-3-cost 2-4-compare 0-1-choice 0-3-choice"),
    "C": ("present challenge past near above below advice external hopes outcome",
          "0-1-test 2-0-t 0-3-t 4-5-root 5-8-want 6-7-context 3-9-t 6-9-effect "
          "4-9-goal_check 1-6-aid 0-6-aid 7-9-context 7-4-aim"),
}
for code, unit, n in [("M", "month", 3), ("W", "day", 7), ("H", "month", 6), ("Y", "month", 12)]:
    SPREADS[code] = (" ".join(f"{unit}{i+1}" for i in range(n)),
                     " ".join(f"{i}-{i+1}-t" for i in range(n-1)) + f" 0-{n-1}-span")

HAN = re.compile(r"[\u3400-\u9fff]")
LATIN = re.compile("[A-Za-z]")
BLOCK = re.compile(
    r"\b(?:TODO|TBD|FIXME|placeholder|lorem ipsum|undefined|NaN)\b|待填|待补|占位|示例文本|"
    r"\{[^}]*\}|\ufffd|[\x00-\x1f]|https?://|"
    r"必然|一定会|注定|包过|必胜|保证收益|稳赚|绝对会|宇宙给你|命运在向你|所有答案都在|"
    r"你(?:将|会|将会|快要|马上就会)(?:死亡|患病|怀孕|破产|暴富|被录取|通过考试|打赢官司)|"
    r"对方(?:其实|正在|肯定)(?:想|爱|出轨|背叛)|(?:建议|应该|立刻)(?:买入|卖出)|"
    r"\b(?:guaranteed?|destined|definitely|without a doubt|for certain|"
    r"(?:you|they|your partner) (?:will|must) (?:die|pass|win|fail|get pregnant|fall ill|cheat|buy|sell)|"
    r"you (?:are pregnant|will be admitted|will be accepted)|the universe (?:is telling|wants)|"
    r"your partner (?:is cheating|secretly wants))\b", re.I)
LIMITS = {"thread": (20, 68), "group": (10, 26), "role": (12, 24), "spread": (14, 32), "title": (28, 68),
          "lens": (70, 180), "detail": (52, 140), "unit": (44, 110), "rule": (120, 320)}


class Audit:
    def __init__(self):
        self.errors = []
        self.warnings = []
        self.samples = defaultdict(list)
        self.counts = Counter()

    def check(self, ok, key, message):
        if not ok:
            self.errors.append(f"{key}: {message}")
        return ok

    def read(self, stem, kind=dict):
        def collect(items):
            result = {}
            for key, value in items:
                self.check(key not in result, stem, f"duplicate JSON key {key!r}")
                result[key] = value
            return result

        try:
            result = json.loads((DATA / (stem + ".json")).read_text("utf-8"), object_pairs_hook=collect)
        except (ValueError, OSError) as err:
            self.errors.append(f"{stem}: {err}")
            return kind()
        return result if self.check(isinstance(result, kind), stem, f"expected {kind.__name__}") else kind()

    def keys(self, obj, expected, path):
        if not self.check(isinstance(obj, dict), path, "expected object"):
            return {}
        expected = set(expected)
        if expected - obj.keys():
            self.errors.append(f"{path}: missing {sorted(expected - obj.keys())}")
        if obj.keys() - expected:
            self.errors.append(f"{path}: unexpected {sorted(obj.keys() - expected)}")
        return obj

    def pair(self, texts, path, category):
        if not self.check(isinstance(texts, list) and len(texts) == 2, path, "expected [zh,en]"):
            return
        for lang, text, limit in zip(("zh", "en"), texts, LIMITS[category]):
            key = f"{path}.{lang}"
            if not self.check(isinstance(text, str) and text.strip(), key, "empty or non-string"):
                continue
            self.check(len(text) <= limit, key, f"{len(text)} characters, limit {limit}")
            self.check(text == text.strip(), key, "leading or trailing whitespace")
            self.check(bool(HAN.search(text)) == (lang == "zh") and bool(LATIN.search(text)) == (lang == "en"),
                       key, f"language mismatch: {text!r}")
            match = BLOCK.search(text)
            if match:
                self.errors.append(f"{key}: check prohibited expression {match[0]!r} in {text!r}")
            if category in ("detail", "unit", "rule", "lens"):
                self.check(text[-1] in ("。！？…”」" if lang == "zh" else ".!?…”’"), key, f"unfinished: {text!r}")
            if category == "thread":
                self.check(not re.search(r"[。！？.!?]$", text) and (lang == "zh" or text[0].islower()), key, "expected a noun phrase")
            normalized = re.sub(r"[\W_]+", "", normalize("NFKC", text).casefold())
            pool = "prose" if category in ("detail", "unit", "rule", "lens") else category
            self.samples[lang, pool].append((normalized, key, text))

    def similar(self):
        # Only compare phrases with overlapping trigrams. Exact repeats are
        # errors. Similar short sentences need editorial judgement, not bans.
        for (lang, pool), lines in self.samples.items():
            exact = {}
            postings = defaultdict(list)
            for i, (s, key, text) in enumerate(lines):
                if s in exact:
                    self.errors.append(f"{key}: repeats {exact[s]}: {text!r}")
                    continue
                exact[s] = key
                if pool != "prose" or len(s) < (10 if lang == "zh" else 20):
                    continue
                hits = Counter()
                grams = {s[j:j+3] for j in range(len(s) - 2)}
                for gram in grams:
                    hits.update(postings[gram])
                    postings[gram].append(i)
                for j, count in hits.items():
                    other, prev, before = lines[j]
                    if count >= 0.55 * len(grams) and SequenceMatcher(None, s, other).ratio() >= 0.87:
                        self.warnings.append(f"{key} ~ {prev}: {text!r} / {before!r}")

    def cards(self):
        for source, field in (("cards_source", "name"), ("cards_solmere", "name_cn")):
            cards = self.read(source).get("cards")
            if not self.check(isinstance(cards, list) and len(cards) == 78, source, "expected 78 cards"):
                continue
            names = set()
            for i, card in enumerate(cards):
                key = f"{source}.{i}"
                if self.check(isinstance(card, dict), key, "invalid card reference"):
                    self.check(card.get("id") == str(i) and card.get(field), key, "missing name or ID mismatch")
                    label = card.get(field)
                    if isinstance(label, str):
                        self.check(label not in names, key, f"duplicate card name {label!r}")
                        names.add(label)
                        self.check(bool(HAN.search(label)) == (field == "name_cn"), key, "wrong card name locale")
                    else:
                        self.errors.append(f"{key}: expected a printable name")
                    if field == "name_cn":
                        for side in ("upright", "reversed"):
                            tags = card.get(side, {}).get("semantic_tags")
                            self.check(isinstance(tags, list) and bool(tags) and all(t in TAGS for t in tags),
                                       f"{key}.{side}", "missing or unknown tag")
                    if field == "name":
                        suit = "Major" if i < 22 else ("Wands", "Cups", "Swords", "Pentacles")[(i-22)//14]
                        self.check(card.get("suit") == suit, key, "suit mismatch")
                        if i >= 22:
                            ranks = "Ace Two Three Four Five Six Seven Eight Nine Ten Page Knight Queen King".split()
                            rank = (i - 22) % 14
                            self.check(card.get("rank") == ranks[rank] and card.get("court") is (rank >= 10),
                                       key, "rank or court mismatch")
                        if i in (8, 11):
                            self.check(card.get(field) == {8: "Strength", 11: "Justice"}[i], key, "RWS mismatch")
        for name, ids in FILES.items():
            records = self.keys(self.read(name), map(str, ids), name)
            for card_id, card in records.items():
                key = f"{name}.{card_id}"
                card = self.keys(card, ("image", "upright", "reversed"), key)
                self.counts["cards"] += 1
                self.pair(card.get("image"), key + ".image", "detail")
                for face in ("upright", "reversed"):
                    path = f"{key}.{face}"
                    fields = ["core", "shadow", "misread", "thread", "reply", "voice"]
                    if face == "reversed":
                        fields.append("alternative")
                    entry = self.keys(card.get(face), fields + ["domains"], path)
                    for f in fields:
                        self.pair(entry.get(f), f"{path}.{f}", "thread" if f == "thread" else "detail")
                    domains = self.keys(entry.get("domains"), DOMAINS, path + ".domains")
                    for domain, pair in domains.items():
                        k = f"{path}.{domain}"
                        if not self.check(isinstance(pair, list) and len(pair) == 2 and
                                          all(isinstance(p, list) and len(p) == 3 for p in pair),
                                          k, "expected two triples"):
                            continue
                        self.counts["triples"] += 1
                        for label, z, e in zip(("scene", "stakes", "action"), *pair):
                            self.pair([z, e], f"{k}.{label}", "unit")
                        for lang, items, limit in zip(("zh", "en"), pair, (110, 290)):
                            self.check(sum(len(str(t)) for t in items) <= limit, k, f"{lang} entry exceeds {limit}")

    def questions(self):
        doc = self.keys(self.read("questions"), ("version", "groups", "questions", "roles", "spreads"),
                        "questions.json")
        self.check(re.fullmatch(r"rws-[0-9]+(?:\.[0-9]+)+", str(doc.get("version"))),
                   "version", "expected RWS content version")
        groups = self.keys(doc.get("groups"), QUESTIONS, "groups")
        for group, text in groups.items():
            self.pair(text, "groups." + group, "group")
        roles = self.keys(doc.get("roles"), {r for s, _ in SPREADS.values() for r in s.split()}, "roles")
        for role, text in roles.items():
            self.pair(text, "roles." + role, "role")
            match = re.fullmatch(r"(day|month)([0-9]+)", role)
            if match:
                unit, number = match.groups()
                cn = "天" if unit == "day" else "个月"
                self.check(text == [f"第 {number} {cn}", f"{unit.title()} {number}"],
                           role, "wrong relative date label")
        spreads = self.keys(doc.get("spreads"), SPREADS, "spreads")
        self.counts["spreads"] = len(spreads)
        self.counts["roles"] = len(roles)
        types = defaultdict(set)
        for code, data in spreads.items():
            if code not in SPREADS:
                continue
            key = "spreads." + code
            data = self.keys(data, ("title", "slots", "edges"), key)
            self.pair(data.get("title"), key + ".title", "spread")
            names, links = SPREADS[code]
            self.check(data.get("slots") == names.split(), key, f"expected roles in order: {names}")
            edges = data.get("edges")
            if not self.check(isinstance(edges, list), key, "missing edge list"):
                continue
            actual = set()
            for i, e in enumerate(edges):
                if not self.check(isinstance(e, list) and len(e) == 3 and type(e[0]) is type(e[1]) is int
                                  and isinstance(e[2], str), f"{key}.edges.{i}", "malformed edge"):
                    continue
                a, b, mode = e
                actual.add(f"{a}-{b}-{mode}")
                types[code].add(mode)
            self.counts["edges"] += len(edges)
            expected = set(links.split())
            self.check(len(actual) == len(edges), key, "duplicate edge")
            self.check(actual == expected, key, f"missing {sorted(expected-actual)}, invalid {sorted(actual-expected)}")

        expected = {}
        for group, mappings in QUESTIONS.items():
            for row in mappings.split():
                name, spread, horizon, focus = row.split(":")
                domain = group if group != "deep" else DEEP_DOMAIN.get(name, "general")
                expected[f"{group}_{name}"] = group, domain, spread, horizon, focus
        questions = self.keys(doc.get("questions"), expected, "questions")
        self.counts["questions"] = len(questions)
        reached = defaultdict(set)
        for qid, q in questions.items():
            if qid not in expected:
                continue
            fields = ["group", "domain", "spread", "horizon", "focus"]
            q = self.keys(q, fields + ["title", "lens"], qid)
            self.pair(q.get("title"), qid + ".title", "title")
            self.pair(q.get("lens"), qid + ".lens", "lens")
            self.check(tuple(q.get(f) for f in fields) == expected[qid], qid,
                       f"expected group, domain, spread, horizon and focus {expected[qid]}")
            _, domain, code, _, _ = expected[qid]
            reached[domain].update(types[code])
        self.check(set(reached) == DOMAINS, "questions", "unreachable domain")
        return reached

    def combinations(self, reachable):
        rules = self.read("combinations", list)
        self.counts["rules"] = len(rules)
        unique = set()
        signatures = set()
        filters = Counter()
        for i, row in enumerate(rules):
            key = f"combinations[{i}]"
            row = self.keys(row, ("a", "b", "ordered", "domain", "edge", "text"), key)
            self.pair(row.get("text"), key + ".text", "rule")
            a, b = row.get("a"), row.get("b")
            if not self.check(all(isinstance(x, str) and re.fullmatch(r"(?:[0-9]|[1-6][0-9]|7[0-7])r?", x)
                                  for x in [a, b]), key, "expected ids 0–77 with optional lowercase r"):
                continue
            pair = tuple(sorted([a.rstrip("r"), b.rstrip("r")]))
            self.check(pair[0] != pair[1], key, "same physical card twice")
            unique.add(pair)
            edge, domain, ordered = row.get("edge"), row.get("domain"), row.get("ordered")
            if not self.check(isinstance(domain, str) and domain in DOMAINS | {"*"} and
                              isinstance(edge, str) and type(ordered) is bool, key, "invalid filters"):
                continue
            allowed = {tag for d, edges in reachable.items() if domain in ("*", d) for tag in edges}
            self.check(edge == "*" or edge in allowed, key, f"no {domain} question uses {edge}")
            self.check(ordered == (edge != "*"), key, "temporal/role links require direction, wildcard pairs do not")
            tag = (a, b) if ordered else tuple(sorted([a, b]))
            signature = (tag, edge, domain)
            self.check(signature not in signatures, key, f"duplicate rule {signature}")
            signatures.add(signature)
            filters[edge] += 1
            self.counts["reverse_rules"] += int(a.endswith("r") or b.endswith("r"))
            self.counts["domain_rules"] += int(domain != "*")
        for a, b, edge in [("16", "17", "t"), ("17", "16", "t"), ("16", "17r", "t"),
                           ("0", "4", "aid"), ("4", "0", "aid"), ("4", "0", "aim")]:
            self.check(((a, b), edge, "*") in signatures, "combinations", f"missing {a} -> {b} ({edge})")
        for d in ("love", "friendship", "career"):
            self.check((tuple(sorted(("6", "37"))), "*", d) in signatures, "combinations",
                       f"missing Lovers + Two of Cups in {d}")
        self.counts["pairs"] = len(unique)
        self.check(len(unique) >= 120, "combinations", "fewer than 120 distinct pairs ignoring order and orientation")
        print("Rule edges:", dict(sorted(filters.items())))

    def run(self):
        self.cards()
        self.combinations(self.questions())
        self.similar()
        expected_sizes = {"cards": 78, "triples": 1092, "questions": 60, "spreads": 13,
                          "roles": 46, "edges": 67, "rules": 146}
        for name, expected in expected_sizes.items():
            self.check(self.counts[name] == expected, name, f"expected {expected}, got {self.counts[name]}")
        print("Coverage:", "  ".join(f"{k}={v}" for k, v in self.counts.items()))
        for lang in ("zh", "en"):
            lines = [s for (code, _), rows in self.samples.items() if code == lang for _, _, s in rows]
            print(f"{lang}: {len(lines)} text units, longest {max(map(len, lines), default=0)} characters")
        for level, issues in [("ERROR", self.errors), ("REVIEW", self.warnings)]:
            for detail in issues:
                print(level, detail)
        print(f"{len(self.errors)} errors, {len(self.warnings)} near-duplicate candidates")
        return 1 if self.errors else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    sys.exit(Audit().run())
