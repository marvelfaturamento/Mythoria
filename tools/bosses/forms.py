"""Volumes que os chefes usam alem dos de tools/gear/sculpt.py."""
import os, sys
import bpy, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "gear"))
import kit
from sculpt import *
kit.LIGHT[:] = [1.0, .30]; kit.SMOOTH.add("pele_cinza")
PALETTE.update({"bronze_velho": ("#9a6a38", .82, .46, 0), "bronze_claro": ("#d09a52", .9, .34, 0), "verdete": ("#46705a", .15, .78, 0), "ferro_negro": ("#2c2d33", .8, .5, 0), "nucleo": ("#ff8f22", 0, .3, 1.0),
                "rocha": ("#6f6d68", 0, .88, 0), "rocha_clara": ("#98938a", 0, .85, 0), "musgo": ("#5d7f2e", 0, .95, 0), "tronco": ("#5b4029", 0, .86, 0), "tronco_claro": ("#8a6740", 0, .8, 0), "seiva": ("#8dff5a", 0, .3, 1.0), "cogumelo": ("#c9673a", 0, .6, 0), "folha_clara": ("#8fbf3f", 0, .7, 0),
                "placa_noite": ("#2a2a38", .85, .4, 0), "fio_prata": ("#9aa4b5", .92, .3, 0), "limiar": ("#a04dff", 0, .3, 1.0), "pano_noite": ("#1f1a2b", 0, .92, 0), "pele_cinza": ("#c4a596", 0, .48, 0), "cabelo_cinza": ("#55525c", 0, .6, 0), "pano_rubro": ("#5a1626", 0, .9, 0)})


def turn(p, c, pts):
    """Peca torneada: contorno (raio, altura) girado no eixo Y."""
    q = p - A(c); return poly(np.stack([np.hypot(q[..., 0], q[..., 2]), q[..., 1]], -1), pts)
def drum(p, c, axis, r, h, bev=.004):
    q = np.roll(p - A(c), {0: 2, 1: 0, 2: 1}[axis] * 0, -1); a = q[..., axis]; o = [i for i in range(3) if i != axis]; d = np.stack([np.hypot(q[..., o[0]], q[..., o[1]]) - r + bev, np.abs(a) - h + bev], -1)
    return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - bev
def torus(p, c, axis, R, r):
    q = p - A(c); o = [i for i in range(3) if i != axis]; return np.hypot(np.hypot(q[..., o[0]], q[..., o[1]]) - R, q[..., axis]) - r
def gear(p, c, axis, R, n, h, tooth=.16, hole=.34):
    q = p - A(c); o = [i for i in range(3) if i != axis]; x, y = q[..., o[0]], q[..., o[1]]; r = np.hypot(x, y); t = np.arctan2(y, x); w = np.clip(np.cos(t * n) * 2.6, -1, 1); d = r - R * (1 - tooth * .5 + tooth * .5 * w)
    d = np.maximum(d, hole * R * .45 - r); arms = np.abs(np.sin(t * 2.5)) * r - R * .11; ring = np.maximum(R * .66 - r, 0); d = np.maximum(d, np.where((r < R * .68) & (r > R * hole), arms, -1)); return np.maximum(d, np.abs(q[..., axis]) - h)
def studs(p, pts, r): return np.min([ball(p, c, r) for c in pts], axis=0)
def around(c, axis, R, n, start=0.0, off=0.0):
    o = [i for i in range(3) if i != axis]; out = []
    for k in range(n): t = math.tau * k / n + start; q = [0, 0, 0]; q[axis] = off; q[o[0]] = R * math.cos(t); q[o[1]] = R * math.sin(t); out.append(tuple(A(c) + A(q)))
    return out
def crust(body, seed, f, cut, lift=.0025):
    """Mancha colada na superficie (verdete, musgo), so onde o ruido passa do corte."""
    return lambda p: np.maximum(np.abs(body(p)) - lift, (cut - noise(p, f, seed) - .45 * noise(p, f * 2.7, seed + 9)) * .02)
def rough(d, p, f, amount, seed=0): return d + amount * (noise(p, f, seed) + .5 * noise(p, f * 2.3, seed + 5))
def boulder(p, c, r, seed, cuts=11, k=.72):
    """Bloco de pedra: elipsoide cortado por planos, como rocha lascada."""
    rng = np.random.default_rng(seed); q = (p - A(c)) / A(r); d = length(q) - 1
    for _ in range(cuts): n = rng.normal(size=3); n /= np.linalg.norm(n); d = smax(d, q @ n - rng.uniform(k, .97), .03)
    d = d * np.min(r); return d + .010 * np.min(r) / .15 * (np.abs(noise(p, 16 / max(np.min(r) * 4, .3), seed)) ** .7 - .2) + .0025 * noise(p, 90, seed + 1)
def bark(d, p, axis_dir, seed=0, depth=.008, f=70):
    """Sulcos de casca ao longo do galho."""
    a = A(axis_dir, float); a /= np.linalg.norm(a); u = np.cross(a, [0, 0, 1]); u = u if np.linalg.norm(u) > .1 else np.cross(a, [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(a, u); s = (p @ a); w = .6 * noise(p, 9, seed); t = np.arctan2(p @ v, p @ u); g = np.sin((p @ u) * f + 3 * w + 1.5 * np.sin(s * 14)) * np.sin((p @ v) * f * .8 + 4 * w); return d + depth * (np.abs(g) ** .5 - .5) + depth * .5 * noise(p, 40, seed + 3)
def strands(a, b, r, n, twist, wob, seed, taper=.6):
    """Feixe de raizes torcidas entre dois pontos."""
    a, b = A(a, float), A(b, float); ax = b - a; L = np.linalg.norm(ax); ax /= L; u = np.cross(ax, [0, 0, 1]); u = u if np.linalg.norm(u) > .2 else np.cross(ax, [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(ax, u); rng = np.random.default_rng(seed); out = []
    for k in range(n):
        f = rng.uniform(0, math.tau); R = r * (.62 if k else 0); pts = []; w = rng.uniform(.35, .55) * r * (1.25 if k == 0 else 1)
        for i in range(8): t = i / 7; g = f + twist * t; rr = R * (1 - (1 - taper) * t) * (1 + wob * rng.uniform(-.5, .5)); pts.append(a + ax * L * t + (u * math.cos(g) + v * math.sin(g)) * rr)
        out.append((pts, [w, w * .95, w * .9, w * taper]))
    return out
def bundle(p, rows, k=.012):
    d = None
    for pts, rad in rows: e = curve(p, pts, rad); d = e if d is None else smin(d, e, k)
    return d
