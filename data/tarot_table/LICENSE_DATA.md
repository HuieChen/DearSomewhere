# Tarot data provenance

Imported 2026-09-27 from https://github.com/smallcat419/tarot-card-data
Pinned upstream commit: `b40718b33ea9de3a89dc65fc0e2c9a9a605e409e`.
The upstream README declares **CC0 1.0 Universal / Public Domain**:
https://creativecommons.org/publicdomain/zero/1.0/

`cards_source.json` normalizes IDs to strings and adds consistent arcana,
rank, suit and court fields; other upstream fields are retained. It records
the original file SHA-256. Runtime code never writes either source file.

Used: names, card identifiers, upright/reversed meanings, keywords, suit,
element, rank and arcana. Love/career/finance remain available as source
references. Upstream yes/no and literal predictive claims are **not** used
for game verdicts, personal predictions or investment guidance.

`cards_solmere.json` is a separately authored Chinese semantic layer,
normalized after inspecting all 156 source meanings. Concepts, contexts,
reversal mechanisms, reflection prompts and NPC language are editorial
interpretations, not factual additions to the upstream dataset.
Element assignments follow this specific dataset; Tarot traditions differ.

Secondary repository inspected: https://github.com/gokimedia/tarot-card-meanings
Its current JavaScript README describes 22 Major Arcana; no code or text
from it was copied. Dajeki/ekelen are not imported. No runtime network calls.

## Card illustrations

The 78 card fronts are Pamela Colman Smith's illustrations for the Rider–Waite–Smith deck, first published by Rider & Company in 1909. Scan restoration by Steve P. The source collection identifies this edition as public domain.

- [Scans and restoration](https://steve-p.org/cards/RWSa.html)
- [Image source and rights statement](https://github.com/mixvlad/TarotCards/blob/840b84d012c6b74dc1634fa2d00d1b21f5b28093/SOURCES.md)
- [Exact source images](https://github.com/mixvlad/TarotCards/tree/840b84d012c6b74dc1634fa2d00d1b21f5b28093/tarot/rider-waite/720px)

The game scales the complete prints into one atlas. Cells follow the reading data IDs, left to right in rows of 13. Major Arcana 0–21 come first, then Wands, Cups, Swords and Pentacles, each from Ace through King. The bird back and tablecloth are existing Dear Somewhere artwork.
