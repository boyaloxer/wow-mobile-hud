# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws a combo point: gem.tga (a drop of red glass, lit from above on the left), socket.tga (the dark hollow it lies in) and flare.tga (the light
when it arrives). python3 tools/make_gem.py (needs pillow, numpy)"""
import os
import numpy as np
from PIL import Image
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t[..., None]
def save(rgb, a, name, N, S): # drawn S times larger
    A = a.reshape(N, S, N, S).mean((1, 3)); C = (rgb * a[..., None]).reshape(N, S, N, S, 3).mean((1, 3)) / np.maximum(A, 1e-4)[..., None]
    Image.fromarray((np.dstack([C, A]).clip(0, 1) * 255).round().astype(np.uint8), "RGBA").save(os.path.join(HERE, name + ".tga"))
N, S = 32, 8; y, x = (np.mgrid[0:N * S, 0:N * S] + .5) / (N * S / 2) - 1; q = np.hypot(x, y); inside = step(1.0, .97, q)
c = lambda *v: np.array(v) / 255.
# the drop: deep red where the light comes in, brighter where it gathers on the far side, dark at its edge, and the lamp on it
far = np.exp(-(((x - .2) / .62) ** 2 + ((y - .42) / .46) ** 2)); deep = np.clip(.5 - .5 * (x * .45 + y * .9), 0, 1)
g = mix(np.broadcast_to(c(196, 22, 28), q.shape + (3,)), c(120, 6, 16), deep * .75); g = mix(g, c(255, 104, 74), far * .85); g = mix(g, c(52, 0, 8), step(.7, 1, q) * .8)
lamp = step(1, .55, np.hypot((x + .2) / .56, (y + .47) / .3)); g = mix(g, c(255, 226, 220), lamp * .82 * step(.1, -.75, y)); g = mix(g, c(255, 150, 130), np.exp(-((q - .84) / .06) ** 2) * step(.25, .9, x * .5 + y * .86) * .8)
save(g, inside, "gem", N, S)
# the hollow: shade under its upper lip, a little light on the lower one
s = mix(np.broadcast_to(c(20, 26, 31), q.shape + (3,)), c(3, 5, 7), step(.75, -.8, y + q * .1)); s = mix(s, c(190, 214, 226), np.exp(-((q - .9) / .06) ** 2) * (step(.1, 1, y) * .55 + .13))
save(s, inside * (.86 + .14 * step(.8, .9, q)), "socket", N, S)
f = np.exp(-(q / .42) ** 2) + .55 * np.exp(-((q - .5) / .1) ** 2); save(np.broadcast_to(np.array([1., .74, .66]), q.shape + (3,)), np.clip(f, 0, 1) * step(1, .7, q), "flare", N, S)
