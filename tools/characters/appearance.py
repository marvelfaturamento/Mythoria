"""Mascaras de cor, olhos em alta definicao e couro cabeludo de cada modelo.

Gera assets/characters/aparencia/<modelo>_mascara.png (R cabelo, G pele,
B cabelo abaixo da nuca, que vira pele quando o cabelo e cortado) e
aparencia.json (olhos sobre a superficie e medidas do cranio).
"""
import json, os, sys
import bpy, numpy as np, mathutils
A = np.array
from mathutils.bvhtree import BVHTree
from PIL import Image
from scipy.ndimage import gaussian_filter, maximum_filter, minimum_filter, distance_transform_edt
from glb import Glb
from models import M, C
OUT = C + "aparencia/"; os.makedirs(OUT, exist_ok=True)
# cranio (centro, raios), pescoco (a, b, raio a, raio b), costas (centro, raios)
SCALP = {"humano_F": [(0, 1.612, -.007), (.0655, .088, .0905), (0, 1.56, -.035), (0, 1.43, -.045), .046, .056, (0, 1.33, -.045), (.14, .125, .066), 1.53],
         "velyriano_F": [(0, 1.688, .0), (.072, .083, .090), (0, 1.63, -.03), (0, 1.49, -.05), .046, .055, (0, 1.38, -.05), (.15, .135, .058), 1.60],
         "elfa_noturna_F": [(0, 1.690, -.012), (.070, .086, .092), (0, 1.63, -.035), (0, 1.49, -.045), .045, .054, (0, 1.39, -.05), (.14, .125, .066), 1.60],
         "orc_M": [(0, 1.985, .022), (.086, .086, .104), (0, 1.93, -.02), (0, 1.85, -.05), .078, .095, (0, 1.72, -.06), (.25, .16, .14), 1.90],
         "minotauro_M": [(0, 1.685, .030), (.098, .092, .112), (0, 1.62, -.03), (0, 1.47, -.07), .100, .125, (0, 1.33, -.07), (.25, .20, .145), 1.585],
         "minotauro_F": [(0, 1.822, .060), (.082, .084, .098), (0, 1.78, .0), (0, 1.60, -.05), .072, .088, (0, 1.46, -.055), (.19, .165, .072), 1.72]}
# lado, abertura (x, y, meia largura, meia altura), iris (x, y, raio), fenda da pupila
EYES = {"humano_F": [(0, -.029, 1.5708, .0128, .0060, -.029, 1.5722, .0063), (0, .0303, 1.5707, .0138, .0064, .0308, 1.5718, .0063)], "orc_M": [(0, -.0510, 1.9612, .0120, .0056, -.0510, 1.9614, .0056), (0, .0400, 1.9608, .0120, .0056, .0400, 1.9610, .0056)],
        "velyriano_F": [(0, -.0335, 1.6562, .0145, .0068, -.0330, 1.6568, .0070), (0, .0340, 1.6562, .0145, .0068, .0345, 1.6568, .0070)], "elfa_noturna_F": [(0, -.0330, 1.6490, .0130, .0062, -.0335, 1.6496, .0064), (0, .0325, 1.6490, .0130, .0062, .0330, 1.6496, .0064)],
        "minotauro_M": [(0, -.0427, 1.6248, .0088, .0052, -.0420, 1.6254, .0055), (0, .0511, 1.6260, .0092, .0052, .0515, 1.6265, .0055)],
        "corvo_M": [(1, .0605, 1.7185, .0098, .0092, .0605, 1.7187, .0098), (-1, .0605, 1.7185, .0098, .0092, .0605, 1.7187, .0098)], "minotauro_F": [(0, -.0500, 1.7945, .0090, .0060, -.0500, 1.7947, .0058), (0, .0618, 1.7945, .0090, .0060, .0618, 1.7947, .0058)],
        "kitsune_M": [(0, -.0715, 1.5603, .0108, .0078, -.0715, 1.5605, .0080), (0, .0085, 1.5603, .0108, .0078, .0085, 1.5605, .0080)]}


def classes(k, p, c):
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; r, g, b = c.T; mx, mn = c.max(1), c.min(1); S = (mx - mn) / np.maximum(mx, 1e-3); L = c @ (.3, .59, .11); hair = np.zeros(len(p), bool); skin = np.zeros(len(p), bool)
    if k == "humano_F": hair = (L < .36) & (S > .36) & (y > 1.2) & ~((x < .049) & (y > 1.50) & (y < 1.593) & (z > .045)) & ((y > 1.43) | (p[:, 0] < -.083) | (z < -.035) | ((p[:, 0] < -.045) & (y > 1.34) & (S > .38) & (L < .36))); hair |= (p[:, 0] < -.008) & (x < .07) & (y > 1.5775) & (y < 1.60) & (z > .03) & (L < .34); hair |= (x > .047) & (y > 1.574) & (y < 1.60) & (z > .03) & (L < .34); hair |= (x < .075) & (y > 1.594) & (y < 1.69) & (z > .015) & (L < .50); skin = ~hair & ((L > .36) | (S > .34)) & ~((x < .046) & (np.abs(y - 1.571) < .0065) & (z > .04))
    if k == "velyriano_F":
        edge = np.interp(y, [1.2, 1.45, 1.50, 1.56, 1.62, 1.66, 1.70, 1.74, 1.78], [-.118, -.106, -.074, -.048, -.034, -.022, .010, .045, .07]); hair = (z < edge) & (x < .098) & (y > 1.20) & (S > .15) & (L > .20) & ~((x > .072) & (y > 1.60) & (y < 1.70) & (z > -.045)); horn = (y > 1.62) & ((x > .088) | ((y > 1.74) & (x > .035)) | ((z < -.01) & (y > 1.76))) ; hair &= ~horn; skin = ~hair & ~horn & (S > .18) & (L > .25)
    if k == "elfa_noturna_F": hair = (S < .215) & (L > .42) & (y > 1.28) & (x < .2) & ~((x > .115) & (z < .005) & (y < 1.505)) & ~((x < .056) & (y < 1.548) & (z > -.015)) & ~((x < .050) & (y > 1.52) & (y < 1.668) & (z > .03)) & ((y > 1.52) | (p[:, 0] < -.055) | (z < -.03)) & ~((p[:, 0] > -.10) & (y < 1.47) & (z > .0)); hair |= (S < .34) & (L > .48) & (y > 1.715) & (z > .02); hair |= (S < .32) & (L > .40) & ((p[:, 0] < -.102) | ((p[:, 0] < -.058) & (y > 1.475))) & (p[:, 0] > -.175) & (y > 1.28) & (y < 1.53) & ((z > .012) | ((p[:, 0] > -.118) & (y > 1.475) & (z > -.03))); hair |= (S < .32) & (L > .24) & (x > .060) & (x < .112) & (y > 1.488) & (y < 1.56) & (z > -.04); skin = ~hair & (r > g + .06) & (L > .30) & (S > .16)
    if k == "orc_M": hair = (S < .40) & (L < .33) & (y > 1.905) & ((z < .045) | (y > 2.035) | ((y > 1.975) & (x > .050) & (z < .090))) & ~((x > .088) & (y < 2.04) & (z > -.03)); skin = ~hair & (S > .22) & (L > .10) & (g > b)
    if k == "minotauro_F": edge = np.interp(y, [1.2, 1.55, 1.62, 1.66, 1.72, 1.80, 1.90, 1.93], [-.13, -.105, -.065, .005, .045, .045, .07, .16]); hair = (z < edge) & (L < .52) & (y > 1.22) & ~((x > .10) & (y > 1.755) & (y < 1.80) & (z > .02)) & ~((x > .15) & (z > -.10) & (y < 1.62)); hair |= (L < .28) & (y > 1.50) & (y < 1.70) & (x > .08) & (x < .20) & (z < .03); hair |= (y > 1.868) & (L < .40) & (x < .09); hair &= ~((x > .092) & (y > 1.80) & (z > .0)); skin = ~hair & (L < .62) & (L > .13) & (S > .36)
    if k == "minotauro_M":
        edge = np.interp(y, [1.25, 1.50, 1.56, 1.62, 1.66, 1.72, 1.78], [-.12, -.10, -.02, .050, .075, .125, .15]); hair = (z < edge) & (L < .30) & (y > 1.25) & (x < .21); hair |= (L < .24) & (y > 1.33) & (y < 1.60) & (x > .07) & (x < .135) & (z > .03); hair |= (L < .22) & (y > 1.44) & (y < 1.535) & (x < .05) & (z > .10)
        hair &= ~((x > .105) & (y > 1.625) & (z > -.05)) & ~((x > .10) & (y > 1.57) & (y < 1.64) & (z > -.02)); skin = ~hair & (r > b + .08) & (L < .60) & (L > .10) & ~((y > 1.60) & (x > .105)) & (y > .12)
    if k == "corvo_M": skin = (y > .12) & ~((z > .078) & (y > 1.60) & (S < .30))
    if k == "kitsune_M": skin = (S > .46) & (r > b + .12)
    return hair, skin


def sdf(k, p):
    a, ra, n0, n1, r0, r1, c, rc, nape = [np.array(v) if isinstance(v, tuple) else v for v in SCALP[k]]
    def ell(p, c, r): q = (p - c) / r; l = np.linalg.norm(q, axis=1); g = np.linalg.norm((p - c) / r ** 2, axis=1); return np.where(g > 1e-9, l * (l - 1) / np.maximum(g, 1e-9), -r.min())
    h = np.clip(((p - n0) @ (n1 - n0)) / ((n1 - n0) @ (n1 - n0)), 0, 1); nk = np.linalg.norm(p - n0 - h[:, None] * (n1 - n0), axis=1) - (r0 + (r1 - r0) * h); d = ell(p, a, ra)
    for o, s in ((nk, .03), (ell(p, c, rc), .035)): t = np.clip(.5 + .5 * (o - d) / s, 0, 1); d = o * (1 - t) + d * t - s * t * (1 - t)
    return d


def cropped(k, p):
    q = p.copy()
    for _ in range(22):
        d = sdf(k, q); e = 1e-4; n = np.stack([sdf(k, q + e * np.eye(3)[i]) - d for i in range(3)], 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); q -= n * ((d - .0022) * .9)[:, None]
    return q


def welded(g, h):
    """Classe por vertice, sem ilhas soltas (costuras de UV repetem vertices)."""
    _, idx = np.unique(np.round(g.P, 5), axis=0, return_inverse=True); idx = idx.ravel(); n = idx.max() + 1; F = idx[g.F]; v = (np.bincount(idx, h.astype(float), n) / np.bincount(idx, minlength=n) >= .5).astype(float)
    for _ in range(6):
        t = np.zeros(n); c = np.zeros(n)
        for a, b in ((0, 1), (1, 2), (2, 0)): t += np.bincount(F[:, a], v[F[:, b]], n) + np.bincount(F[:, b], v[F[:, a]], n); c += np.bincount(F[:, a], minlength=n) + np.bincount(F[:, b], minlength=n)
        m = t / np.maximum(c, 1); v = np.where(m > .6, 1, np.where(m < .34, 0, v))
    return v[idx] > .5


def paint(k, p, ok):
    """Pinturas de guerra desenhadas pela posicao no corpo: faixa, garras e runas."""
    rng = np.random.default_rng(7); e = EYES[k]; side = e[0][0] != 0; cx = 0 if side else (e[0][1] + e[1][1]) / 2; ey = e[0][2]; gap = .034 if side else abs(e[1][1] - e[0][1]) / 2; u = gap / .034; top = ey * 1.0; H = ey
    x, y, z = p[:, 0] - cx, p[:, 1], p[:, 2]; ax = np.abs(x); wav = lambda f, a: a * (np.sin(x * f) + .6 * np.sin(x * f * 2.3 + 1.7) + .5 * np.sin(z * f * 1.7)); near = ok & (np.abs(y - ey) < .30 * u); front = z > np.percentile(z[near], 45)
    s = lambda d, w=.0016: np.clip(.5 - d / w, 0, 1); head = (np.abs(y - ey) < .11 * u) & (ax < .12 * u)
    band = s(np.abs(y - ey + .001 * u) - (.0115 * u + wav(160, .0016 * u)), .002 * u) * (front & head)
    claw = np.zeros(len(p))
    for i in range(3):  # tres garras por face, do olho ao queixo
        t = np.clip((ey - .010 * u - y) / (.050 * u), 0, 1); c = (.020 + .0125 * i) * u + .007 * u * t; w = .0042 * u * np.sin(np.pi * np.clip(t * .92 + .06, 0, 1)) ** .7; claw = np.maximum(claw, s(np.abs(ax - c) - w, .0014 * u) * (front & head) * (t > 0) * (t < 1))
    seg = lambda a, b: (lambda A, B: (lambda t: np.hypot(ax - A[0] - t * (B[0] - A[0]), y - A[1] - t * (B[1] - A[1])))(np.clip(((ax - A[0]) * (B[0] - A[0]) + (y - A[1]) * (B[1] - A[1])) / ((B[0] - A[0]) ** 2 + (B[1] - A[1]) ** 2), 0, 1)))(a, b)
    f = H / 1.62; chest = (y > .68 * H) & (y < .93 * H) & (z > 0); arm = (ax > .155 * f) & (y > .42 * H) & (y < .90 * H)
    for a, b in (((.00, .865), (.075, .895)), ((.075, .895), (.13, .865)), ((.02, .835), (.085, .862)), ((.085, .862), (.125, .825)), ((.0, .80), (.05, .828))): claw = np.maximum(claw, s(seg((a[0] * f, a[1] * H), (b[0] * f, b[1] * H)) - .0055 * f, .002) * chest * (ax < .15 * f))
    rune = np.zeros(len(p)); yy = y / H
    for c, w in ((.845, .004), (.832, .0016), (.765, .004), (.752, .0016), (.655, .004), (.642, .0016), (.575, .0035)): rune = np.maximum(rune, s((np.abs(yy - c - .008 * np.abs(((z * 26 / f) % 1) * 2 - 1)) - w) * H, .002) * arm)
    ring = np.hypot(x, y - .855 * H); ang = np.arctan2(y - .855 * H, x); rays = np.abs(((ang / (2 * np.pi) * 8) % 1) - .5)
    emblem = np.minimum(np.abs(ring - .038 * f) - .0024 * f, np.maximum(np.maximum(.040 * f - ring, ring - .066 * f), (.066 * f - ring) * -.25 + (rays - .16) * .06 * f)); emblem = np.minimum(emblem, np.maximum(np.abs(np.abs(x) + np.abs(y - .855 * H) - .020 * f) - .0024 * f, -1)); rune = np.maximum(rune, s(emblem, .0016) * chest)
    brow = np.maximum(np.abs(ax - .006 * u) - .0016 * u, np.abs(y - ey - .034 * u) - .016 * u); brow = np.minimum(brow, np.abs(np.hypot(x, y - ey - .034 * u) - .0135 * u) - .0016 * u); rune = np.maximum(rune, s(brow, .0012 * u) * (front & head)); drop = np.maximum(np.abs(ax - gap) - .0024 * u, np.abs(y - ey + .028 * u) - .016 * u); rune = np.maximum(rune, s(drop, .0012 * u) * (front & head))
    return band, claw, rune


def main(only=""):
    path = OUT + "aparencia.json"; info = json.load(open(path)) if only and os.path.exists(path) else {}
    for k, src in M.items():
        if only and k not in only.split(","): continue
        g = Glb(src); N = 1024; im = g.img.resize((N, N), Image.BOX); col = np.asarray(im).reshape(-1, 3) / 255; P = g.raster(N).reshape(-1, 3); ok = ~np.isnan(P[:, 0]); p = np.where(ok[:, None], P, 9.0); hair, skin = classes(k, p, col); hair &= ok; skin &= ok
        fill = distance_transform_edt(~ok.reshape(N, N), return_distances=False, return_indices=True); spread = lambda a: a.reshape(N, N)[fill[0], fill[1]]
        keep = lambda q: (q[:, 2] > .10) & (q[:, 1] < 1.56) if k == "minotauro_M" else np.zeros(len(q), bool)
        low = np.zeros(N * N, bool)
        if k in SCALP: idx = np.where(hair & ~keep(p))[0]; q = cropped(k, p[idx]); low[idx[q[:, 1] < SCALP[k][-1]]] = True
        if k in ("humano_F", "elfa_noturna_F"):  # franja vira testa: linha do cabelo limpa
            c = (q - A(SCALP[k][0])) / A(SCALP[k][1]); turn = np.degrees(np.abs(np.arctan2(c[:, 0], c[:, 2]))); up = np.degrees(np.arctan2(c[:, 1], np.hypot(c[:, 0], c[:, 2]))); low[idx[(turn < 88) & (up < 33 - 43 * (turn / 104) ** 1.2 - 1 + 1.5 * np.sin(turn * .9))]] = True
            if k == "humano_F":  # a franja cobria a sobrancelha: refaz o desenho dela, espelhando o outro lado
                bx = np.clip(np.abs(q[:, 0]), .013, .060); by = np.interp(bx, [.013, .030, .046, .060], [1.5775, 1.5850, 1.5890, 1.5825]); w = np.interp(bx, [.013, .022, .046, .060], [.0020, .0032, .0026, .0008]); low[idx[(np.hypot(np.abs(q[:, 0]) - bx, q[:, 1] - by) < w) & (q[:, 2] > .03)]] = False
        ch = [gaussian_filter(spread(maximum_filter(a.reshape(N, N), 3) & ok.reshape(N, N)).astype(float), .8) for a in (hair, low)]; both = minimum_filter(maximum_filter(skin.reshape(N, N) | low.reshape(N, N), 9), 7); sk = gaussian_filter(spread(both & ~hair.reshape(N, N)).astype(float), .8) * (1 - ch[0]); mask = np.dstack([ch[0], sk, ch[1]]); Image.fromarray((mask * 255).astype("u1")).save(OUT + k + "_mascara.png", optimize=True)
        Image.fromarray((np.dstack([gaussian_filter(spread(a), .5) for a in paint(k, p, ok)]) * 255).astype("u1")).save(OUT + k + "_marcas.png", optimize=True)
        near = skin & (p[:, 2] < -.02) & (p[:, 1] < (SCALP[k][-1] if k in SCALP else 9) + .02) & (p[:, 1] > (SCALP[k][-1] if k in SCALP else 0) - .30); med = lambda m: np.median(col[m], 0).round(3).tolist()
        info[k] = {"nape": med(near if near.sum() > 200 else skin), "skin": med(skin), "hair": med(hair) if hair.sum() > 50 else [], "eyes": eyes(k, g), "cols": 15, "rows": 11, "scalp": [list(v) if isinstance(v, tuple) else v for v in SCALP[k]] if k in SCALP else []}
        if k in SCALP:  # posicao original -> posicao junto ao cranio, para o corte curto
            uv = g.U % 1; h = mask[(uv[:, 1] * N).astype(int).clip(0, N - 1), (uv[:, 0] * N).astype(int).clip(0, N - 1), 0] > .5; h = welded(g, h & ~keep(g.P)); a = np.unique(np.round(g.P[h], 6).astype("f4"), axis=0); q = cropped(k, a.astype(float)); e = 1e-4; n = np.stack([sdf(k, q + e * np.eye(3)[i]) - sdf(k, q - e * np.eye(3)[i]) for i in range(3)], 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            open(OUT + k + "_corte.bin", "wb").write(np.hstack([a, q.astype("f4"), n.astype("f4")]).tobytes())
        if k in JAW: info[k]["jaw"] = jaw(k, g)
        print(k, "cabelo %.3f pele %.3f" % (hair.sum() / ok.sum(), skin.sum() / ok.sum()), flush=True); json.dump(info, open(path, "w"), separators=(",", ":"))


# centro do maxilar, altura de cima (costeleta) e de baixo (sob o queixo)
JAW = {"orc_M": ((0, .040), 1.935, 1.822), "minotauro_M": ((0, .085), 1.560, 1.505)}
def jaw(k, g):
    t = BVHTree.FromPolygons(g.P.tolist(), g.F.tolist()); (cx, cz), y1, y0 = JAW[k]; out = []
    for j in range(7):
        y = y1 + (y0 - y1) * j / 6
        for i in range(19):
            a = np.radians(-95 + 190 * i / 18); d = np.array((np.sin(a), 0, np.cos(a))); o = np.array((cx, y, cz)) + d * .6; hit = t.ray_cast(o.tolist(), (-d).tolist()); q = hit[0] if hit[0] and (np.array(hit[0]) - np.array((cx, y, cz))) @ d > 0 else None; out.append(np.round(list(q) + list(hit[1]), 4).tolist() if q else [0] * 6)
    return out


def eyes(k, g):
    t = BVHTree.FromPolygons(g.P.tolist(), g.F.tolist()); out = []; cols, rows = 15, 11
    for side, ox, oy, w, h, ix, iy, r in EYES[k]:
        v = []; nn = []; a = []; b = []; cols, rows = 15, 11
        for j in range(rows):
            for i in range(cols):
                u, s = (i / (cols - 1) * 2 - 1) * 1.08, (j / (rows - 1) * 2 - 1) * 1.08; x, y = ox + u * w, oy + s * h; hit = t.ray_cast((side * 3, y, x) if side else (x, y, 3), (-side, 0, 0) if side else (0, 0, -1)); q, n = (hit[0], hit[1]) if hit[0] else (mathutils.Vector((0, y, x)) if side else mathutils.Vector((x, y, 0)), mathutils.Vector((side, 0, 0)) if side else mathutils.Vector((0, 0, 1)))
                v.append(np.array(q)); nn.append(np.array(n)); a.append([(x - ix) / r, (y - iy) / r]); b.append([u, s])
        v = np.array(v).reshape(rows, cols, 3); ax = 0 if side else 2
        # Suaviza a superficie do globo e empurra 0,5 mm para fora.
        d = v[..., ax]; med = np.median(d); d = np.clip(d, med - .006, med + .006); d = np.maximum(d, gaussian_filter(d, 1.6)); v[..., ax] = d + (.0006 * (side or 1)); gy, gx = np.gradient(d); ux, uy = 2.16 * w / (cols - 1), 2.16 * h / (rows - 1); m = np.dstack([-gx / ux, -gy / uy, np.ones_like(d)])
        if side: m = np.dstack([np.full_like(d, side), -gy / uy * side, -gx / ux * side])
        m /= np.linalg.norm(m, axis=2, keepdims=True); out.append({"v": np.round(v.reshape(-1, 3), 5).tolist(), "n": np.round(m.reshape(-1, 3), 3).tolist(), "iris": np.round(a, 3).tolist(), "lid": np.round(b, 3).tolist(), "flip": side < 0})
    return out


if __name__ == "__main__": main(sys.argv[1] if len(sys.argv) > 1 else "")
