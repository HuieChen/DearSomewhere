Anne’s letter and the final salutation
31 December 2026

The original text is in scripts/ui/opening_cinematic.gd. The two files in
this directory record when ink first touches each point of that text.
They contain no music, dialogue, or font loader. The first line is UTF-8
JSON. The remaining bytes are a zlib stream with two channels per pixel,
the first contact time and the printed area, both in the range 0–255.

Chinese strokes in anne.bin
Copyright (C) 1999 Arphic Technology Co., Ltd.
https://github.com/skishore/makemeahanzi
https://github.com/chanind/hanzi-writer-data
125 characters and 941 strokes from hanzi-writer-data 2.0.1 were selected,
slanted, rasterized and timed along their stroke medians on 31 December
2026. These modified glyphs are freely available under the Arphic Public
License, provided verbatim in ARPHICPL.TXT, without warranty.

Latin letters in anne.bin
The Latin portion uses rasterized impressions of the existing Handlee
writing face with separately drawn paths for stroke timing. The original
font is unchanged. Copyright (c) 2011 Joe Prince, Vissol Ltd.
The font and SIL Open Font License 1.1 are in assets/fonts/handwriting/latin
(Handlee-Regular.ttf and handlee-OFL.txt).

The closing greeting in greeting.bin is original lettering. Its control
points, pressure and direction are in tools/anne_ink/title_paths.py.

To rebuild, install NumPy, Pillow and aggdraw. From the project root run
python -B tools/anne_ink/bake.py /path/to/hanzi-writer-data-2.0.1.tgz
The builder checks the original npm archive before reading its contents.
Its SHA-256 is 72baf3d82b114e60d6e40ea05f24d2262a05cd39d544e2f322ba2fceb7beff15.
No network access or generation step is needed during play.
