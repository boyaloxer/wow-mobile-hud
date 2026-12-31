# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws glow.tga: the light on a chosen icon, in the shape our icons have. python3 tools/make_glow.py (needs wow-mobile beside this repository)"""
import os, numpy as np, cv2
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); m = np.asarray(Image.open(os.path.join(here, "../../wow-mobile/Media/glass/tile_mask.tga")).convert("RGBA").resize((512, 512), Image.LANCZOS))[..., 3]
d = cv2.distanceTransform(np.pad((m > 127).astype(np.uint8), 1), cv2.DIST_L2, 5)[1:-1, 1:-1] / 4 # how far inside, in dots of 128
a = np.clip(d / 1.2, 0, 1) * (np.clip(1 - (d - 5) / 1.5, 0, 1) * .95 + np.exp(-np.maximum(d - 5, 0) / 9) * .45).clip(0, 1); a = np.where(m > 0, a, 0).reshape(128, 4, 128, 4).mean((1, 3))
Image.fromarray(np.dstack([np.full((128, 128, 3), 255, np.uint8), (a * 255).round().astype(np.uint8)]), "RGBA").save(os.path.join(here, "../glow.tga"))
