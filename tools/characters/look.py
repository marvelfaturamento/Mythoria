"""Foto ortografica crua: python3 look.py saida x0 x1 y0 y1 lado arquivo"""
import sys, bpy, numpy as np, mathutils
from mathutils.bvhtree import BVHTree
from PIL import Image
from glb import Glb
def shot(g, x0, x1, y0, y1, side=0, W=500, col=None):
    t = BVHTree.FromPolygons(g.P.tolist(), g.F.tolist()); H = int(W * (y1 - y0) / (x1 - x0)); o = np.zeros((H, W, 3)); tri = {}
    for j in range(H):
        for i in range(W):
            a = x0 + (x1 - x0) * (i + .5) / W; b = y1 - (y1 - y0) * (j + .5) / H
            p, d = {0: ((a, b, 3), (0, 0, -1)), 1: ((-3, b, a), (1, 0, 0)), 2: ((-a, b, -3), (0, 0, 1))}[side]; h = t.ray_cast(p, d)
            if h[0] is None: continue
            A, B, C = (g.P[k] for k in g.F[h[2]]); q = np.array(h[0]); v0, v1, v2 = B - A, C - A, q - A; d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1; D = d00 * d11 - d01 * d01 or 1e-12; v = (d11 * d20 - d01 * d21) / D; w = (d00 * d21 - d01 * d20) / D
            uv = (1 - v - w) * g.U[g.F[h[2]][0]] + v * g.U[g.F[h[2]][1]] + w * g.U[g.F[h[2]][2]]; o[j, i] = (col or g.color)(uv[None])[0] * (.55 + .45 * abs(h[1].z if side != 1 else h[1].x))
    return Image.fromarray((o * 255).astype("u1"))
