"""The hand-drawn salutation on Anne's last letter.

Coordinates are in paper pixels. Each cubic ends with the pen width at its
destination. The pen is lifted between strokes. Red stores the instant the nib
first touched the paper and green stores the fraction of each pixel in ink.
"""

from math import ceil

import numpy as np
from PIL import Image, ImageDraw


_SIZE = (2200, 350)
_SS = 4

# Start x, y, nib width, then cubic controls, destination and nib width.
# The left side of the D is laid down before the return around the bowl.
_STROKES = (
    (
        (171, 44, 2),
        (164, 75, 145, 117, 130, 146, 16),
        (110, 185, 95, 221, 78, 256, 13),
        (73, 267, 69, 273, 65, 275, 1),
    ),
    (
        (37, 104, 2),
        (50, 79, 117, 50, 179, 45, 8),
        (247, 39, 292, 64, 288, 118, 15),
        (284, 174, 238, 218, 181, 244, 13),
        (142, 263, 91, 274, 57, 270, 8),
        (35, 268, 25, 259, 30, 248, 6),
        (37, 232, 77, 235, 115, 254, 4),
        (128, 260, 137, 268, 143, 273, 1),
    ),
    # e
    (
        (256, 247, 2),
        (284, 238, 368, 206, 377, 176, 5),
        (383, 155, 359, 155, 339, 168, 9),
        (313, 185, 291, 218, 296, 242, 15),
        (301, 266, 323, 271, 346, 264, 6),
        (377, 255, 403, 222, 417, 201, 4),
    ),
    # a and r
    (
        (493, 184, 1),
        (496, 164, 479, 155, 455, 166, 9),
        (425, 179, 395, 225, 398, 249, 15),
        (400, 268, 419, 265, 438, 252, 6),
        (468, 231, 493, 188, 509, 161, 6),
        (499, 182, 482, 216, 478, 240, 14),
        (475, 262, 489, 266, 505, 258, 6),
        (531, 246, 571, 184, 583, 158, 6),
        (579, 178, 551, 234, 540, 260, 13),
        (562, 217, 608, 157, 634, 157, 6),
        (654, 157, 633, 187, 651, 189, 10),
        (661, 190, 673, 182, 682, 174, 1),
    ),
    # S
    (
        (936, 127, 2),
        (961, 109, 984, 86, 986, 67, 11),
        (988, 45, 960, 34, 921, 39, 7),
        (857, 47, 799, 84, 803, 117, 13),
        (801, 142, 846, 159, 876, 179, 17),
        (898, 193, 910, 207, 901, 229, 12),
        (881, 276, 788, 295, 749, 265, 8),
        (722, 244, 760, 211, 791, 205, 5),
        (809, 202, 823, 201, 837, 201, 1),
    ),
    # Lowercase letters in Somewhere run together without a lift.
    (
        (1028, 176, 2),
        (1027, 154, 997, 151, 970, 175, 10),
        (941, 200, 926, 240, 944, 256, 15),
        (960, 271, 992, 254, 1011, 233, 6),
        (1037, 204, 1047, 165, 1027, 163, 7),
        (1013, 162, 1009, 182, 1028, 191, 10),
        (1046, 199, 1076, 179, 1094, 156, 5),
        (1089, 175, 1062, 234, 1053, 260, 14),
        (1087, 204, 1123, 155, 1149, 155, 6),
        (1174, 155, 1131, 222, 1120, 256, 14),
        (1146, 220, 1192, 156, 1218, 155, 6),
        (1246, 154, 1209, 204, 1201, 231, 14),
        (1192, 261, 1212, 267, 1236, 254, 6),
        (1275, 232, 1371, 194, 1363, 165, 5),
        (1359, 149, 1333, 158, 1313, 176, 10),
        (1292, 194, 1275, 222, 1282, 244, 15),
        (1289, 266, 1310, 265, 1330, 257, 6),
        (1369, 241, 1399, 191, 1413, 160, 5),
        (1404, 188, 1379, 234, 1387, 253, 14),
        (1395, 273, 1430, 230, 1449, 203, 5),
        (1462, 185, 1471, 168, 1473, 165, 6),
        (1466, 187, 1448, 228, 1456, 249, 14),
        (1465, 272, 1496, 257, 1524, 219, 6),
        (1544, 192, 1556, 154, 1544, 154, 6),
        (1529, 154, 1530, 187, 1554, 193, 9),
        (1596, 204, 1673, 76, 1665, 45, 5),
        (1659, 23, 1621, 82, 1603, 130, 14),
        (1580, 190, 1565, 230, 1554, 261, 13),
        (1581, 215, 1625, 155, 1655, 156, 5),
        (1684, 157, 1642, 218, 1644, 242, 15),
        (1646, 259, 1657, 267, 1679, 255, 6),
        # Up from the h and around the next e.
        (1723, 231, 1808, 194, 1798, 165, 5),
        (1793, 151, 1769, 158, 1746, 178, 10),
        (1723, 198, 1708, 230, 1716, 249, 15),
        (1725, 270, 1746, 268, 1769, 257, 6),
        (1802, 241, 1839, 181, 1850, 157, 5),
        (1844, 182, 1817, 233, 1807, 261, 14),
        (1834, 213, 1874, 156, 1902, 159, 6),
        (1924, 161, 1890, 224, 1934, 221, 7),
        (1977, 218, 2051, 184, 2034, 160, 4),
        (2025, 147, 1997, 161, 1975, 182, 10),
        (1954, 202, 1937, 230, 1944, 248, 15),
        (1952, 269, 1975, 273, 2003, 262, 7),
        (2047, 245, 2092, 200, 2143, 191, 3),
        (2153, 189, 2164, 188, 2173, 189, 1),
    ),
    # Comma, after a breath.
    (
        (2114, 257, 5),
        (2117, 248, 2124, 248, 2124, 258, 18),
        (2124, 276, 2100, 301, 2075, 313, 1),
    ),
)


def _trace(stroke):
    """Sample a single pen-down run and slow the nib on tight turns."""
    x, y, width = stroke[0]
    trace = []
    for ax, ay, bx, by, end_x, end_y, end_width in stroke[1:]:
        control = np.array([(x, y), (ax, ay), (bx, by), (end_x, end_y)])
        bound = np.linalg.norm(np.diff(control, axis=0), axis=1).sum()
        t = np.linspace(0, 1, ceil(bound * 2) + 1)
        q = 1 - t
        basis = np.column_stack((q**3, 3*q*q*t, 3*q*t*t, t**3))
        points = basis @ control
        w = width + (end_width - width) * t*t*(3 - 2*t)
        start = 1 if trace else 0
        trace.append(np.column_stack((points, w))[start:])
        x, y, width = end_x, end_y, end_width

    x, y, w = np.concatenate(trace).T
    dx, dy = np.gradient(x), np.gradient(y)
    dist = np.hypot(dx, dy)
    arc = np.cumsum(dist)
    turn = np.abs(np.gradient(np.unwrap(np.arctan2(dy, dx))))
    elapsed = np.cumsum(dist * (1 + .014*w) + 4 * turn)
    elapsed -= elapsed[0]

    # Small variations in pressure and in the path of the moving wrist.
    w *= .87 + .044*np.sin(.071*arc) + .023*np.sin(.164*arc)
    x += .56*np.sin(.067*arc) + .14*np.sin(.169*arc)
    y += .63*np.sin(.041*arc) + .15*np.sin(.185*arc)
    return x, y, w, elapsed


def salutation() -> Image.Image:
    """Return the original hand-lettering mask as RGB time, coverage, zero."""
    strokes = [_trace(s) for s in _STROKES]
    pause = 14.
    duration = sum(trace[-1][-1] for trace in strokes[:-1])
    duration += pause * (len(strokes) - 2)
    body = 229 / duration
    clock = 0.
    pen = []
    for i, (x, y, w, elapsed) in enumerate(strokes):
        if i == len(strokes) - 1:
            red = 239 + 11 * elapsed / elapsed[-1]
        else:
            red = (clock + elapsed) * body
            clock += elapsed[-1] + pause
        pen.extend(zip(x, y, w, np.rint(red).astype(int)))

    # Reserve zero inside the high-resolution buffer for bare paper.
    # Work backwards. The first mark always wins at a crossing.
    width, height = _SIZE
    film = Image.new("L", (width*_SS, height*_SS))
    draw = ImageDraw.Draw(film)
    for x, y, w, time in reversed(pen):
        r = w * .5
        bounds = ((x-r)*_SS, (y-r)*_SS, (x+r)*_SS, (y+r)*_SS)
        draw.ellipse(bounds, int(time) + 1)

    film = np.array(film, dtype=np.uint8).reshape(height, _SS, width, _SS)
    rgb = np.zeros((height, width, 3), dtype=np.uint8)
    painted = film > 0
    count = painted.sum(axis=(1, 3))
    rgb[..., 1] = np.rint(count * (255 / _SS**2))
    film[~painted] = 255
    rgb[..., 0] = np.where(count, film.min(axis=(1, 3)) - 1, 0)
    return Image.fromarray(rgb)
