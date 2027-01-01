"""Deixa o modelo careca de verdade.

1. tira da malha todos os triangulos do cabelo original;
2. completa o que o cabelo escondia: lado coberto pela tranca recebe o espelho
   do lado livre, cranio e nuca saem das medidas da raca, e um campo de
   distancia junta tudo numa pele continua (a humana ganha orelhas);
3. grava a pele nova com UV, cor, mascara, marcas e pesos proprios.
Saida: <modelo>_careca.bin/.json, _careca_cor.png, _careca_mascara.png, _careca_marcas.png
"""
import json, os, sys
import bpy, bmesh, numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from mathutils.bvhtree import BVHTree
import appearance as look
from glb import Glb
from models import M, C
A = np.array; OUT = look.OUT
# caixa do rosto que nunca pode sair: x maximo, y de-ate, z minimo
FACE = {"humano_F": (.046, 1.47, 1.576, .03), "elfa_noturna_F": (.048, 1.545, 1.690, .03), "velyriano_F": (.060, 1.55, 1.735, .03), "orc_M": (.085, 1.80, 2.02, .07), "minotauro_M": (.075, 1.50, 1.655, .095), "minotauro_F": (.070, 1.65, 1.835, .085)}
LOW = {"humano_F": 1.02, "elfa_noturna_F": 1.10, "velyriano_F": 1.12, "orc_M": 1.84, "minotauro_M": 1.18, "minotauro_F": 1.12}
GROW = {"humano_F": .006, "elfa_noturna_F": .0035, "velyriano_F": .004, "orc_M": .005, "minotauro_M": .006, "minotauro_F": .006}


# orelhas: pecas finas, ficam as originais mesmo soltas do corpo
EAR = {"elfa_noturna_F": (.066, 1.612, 1.72), "velyriano_F": (.066, 1.60, 1.90), "orc_M": (.088, 1.90, 2.06), "minotauro_M": (.095, 1.56, 1.95), "minotauro_F": (.088, 1.74, 2.05)}


def always(k, p):
    """Regioes que so tinham cabelo: saem sem depender da cor."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    if k == "elfa_noturna_F": return ((y > 1.702) & (x < .066)) | ((x > .032) & (x < .066) & (y > 1.676) & (z > .0)) | ((x > .050) & (x < .067) & (y > 1.612) & (y < 1.705)) | ((x > .060) & (x < .080) & (z > .004) & (y > 1.600) & (y < 1.700)) | ((x > .051) & (x < .084) & (y > 1.570) & (y < 1.632) & (z < .03)) | ((p[:, 0] < -.060) & (y > 1.60) & (y < 1.73))
    if k == "orc_M": return (y > 2.020) | ((y > 1.985) & (x > .066) & (x < .088) & (z < .085) & (z > .02)) | ((y > 1.995) & (x > .076) & (x < .092) & (z < -.002))
    if k == "velyriano_F": return ((y > 1.506) & (y < 1.606) & (x > .0505) & (x < .11) & (z < .012)) | ((y > 1.50) & (y < 1.63) & (x > .044) & (x < .075) & (z < -.022)) | ((y > 1.50) & (y < 1.645) & (x > .041) & (x < .062) & (z < -.032)) | ((y > 1.762) & (x < .040))
    if k == "humano_F": return (y > 1.640)
    return np.zeros(len(p), bool)


def relax(V, known):
    """Membrana: preenche o que falta com a solucao de Laplace, do grosso ao fino."""
    levels = [(V, known)]
    while min(levels[-1][0].shape) > 24:
        a, m = levels[-1]; a = np.where(m, a, 0); pad = [(0, n % 2) for n in a.shape]; a, m = np.pad(a, pad), np.pad(m.astype(np.float32), pad); f = lambda q: q.reshape(q.shape[0] // 2, 2, q.shape[1] // 2, 2, q.shape[2] // 2, 2).sum((1, 3, 5)); c = f(m); levels.append((f(a) / np.maximum(c, 1), c > 0))
    sol = None
    for n, (a, m) in enumerate(levels[::-1]):
        if sol is None: sol = np.where(m, a, a[m].mean())
        else:
            for x in range(3): sol = np.repeat(sol, 2, x)
            sol = sol[:a.shape[0], :a.shape[1], :a.shape[2]]
        sol = np.where(m, a, sol).astype(np.float32); free = ~m
        for _ in range(300 if n < 3 else 90 if n < len(levels) - 1 else 40):
            q = np.pad(sol, 1, mode="edge"); avg = (q[2:, 1:-1, 1:-1] + q[:-2, 1:-1, 1:-1] + q[1:-1, 2:, 1:-1] + q[1:-1, :-2, 1:-1] + q[1:-1, 1:-1, 2:] + q[1:-1, 1:-1, :-2]) / 6; sol[free] = avg[free]
    return sol


def sample(P, F, attrs, step, rng):
    """Pontos espalhados por area; attrs sao valores por vertice."""
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]; area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2; n = rng.poisson(area / step ** 2 + .15); i = np.repeat(np.arange(len(F)), n); r = rng.random((len(i), 2)); s = np.sqrt(r[:, :1]); w = np.hstack([1 - s, s * (1 - r[:, 1:]), s * r[:, 1:]])
    return [(w[:, :, None] * v[F[i]]).sum(1) for v in [P] + attrs], i


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def field(X, pts, nrm, wide, k=14):
    """Distancia com sinal por media movel dos planos tangentes vizinhos."""
    t = cKDTree(pts); out = []
    for a in range(0, len(X), 150000):
        x = X[a:a + 150000]; d, i = t.query(x, k, workers=-1); h = np.maximum(d[:, k // 2] * .8, wide)[:, None]; w = np.exp(-(d / h) ** 2) + 1e-12; out.append((((x[:, None] - pts[i]) * nrm[i]).sum(-1) * w).sum(1) / w.sum(1))
    return np.concatenate(out)


def ear(p, c, s):
    """Orelha humana: concha, helice, anti-helice e lobulo. p em coordenadas do lado direito."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "gear")); from sculpt import curve, smooth, ball, smin, smax, cone
    q = (p - A(c)) / s; t = np.radians(24); x, z = q[:, 0] * np.cos(t) + q[:, 2] * np.sin(t), -q[:, 0] * np.sin(t) + q[:, 2] * np.cos(t); q = np.stack([x, q[:, 1], z], 1)  # z para a frente, x para fora
    plate = smax(ball(q, (.000, .004, -.006), (.0085, .030, .0175)), -ball(q, (.0105, .003, -.003), (.0080, .0205, .0105)), .003)
    rim = curve(q, smooth([(.002, .006, .008), (.006, .020, .010), (.009, .030, .001), (.010, .027, -.014), (.010, .010, -.0215), (.008, -.009, -.0165), (.005, -.021, -.006)], 6), [.0026, .0032, .0034, .0034, .0032, .0030, .0030])
    anti = curve(q, smooth([(.006, .019, -.006), (.0075, .006, -.0125), (.0065, -.009, -.010), (.005, -.014, -.002)], 5), [.0022, .0030, .0030, .0022]); lobe = ball(q, (.004, -.024, .0005), (.0050, .0080, .0070)); trag = ball(q, (.003, -.003, .0095), (.0042, .0060, .0035))
    return smin(smin(smin(smin(plate, rim, .003), anti, .0025), lobe, .004), trag, .003) * s


def build(k, step=.0022, debug=True):
    g = Glb(M[k]); rng = np.random.default_rng(3); P, F = g.P, g.F; low = LOW[k]; N = 1024; mask = np.asarray(Image.open(OUT + k + "_mascara.png"))[:, :, 0]; uv = g.U % 1; raw = mask[(uv[:, 1] * 1024).astype(int).clip(0, 1023), (uv[:, 0] * 1024).astype(int).clip(0, 1023)] > 110
    hair = look.welded(g, raw); fx, y0, y1, fz = FACE[k]; face = (np.abs(P[:, 0]) < fx) & (P[:, 1] > y0) & (P[:, 1] < y1) & (P[:, 2] > fz); e = look.EYES[k]; mid = (e[0][1] + e[1][1]) / 2
    S = [np.array(v) if isinstance(v, tuple) else v for v in look.SCALP[k]]; near, _ = cKDTree(P[hair]).query(P, workers=-1); gone = ((near < np.where(P[:, 1] < S[-1] - .05, max(GROW[k], .011), GROW[k])) & ~face) | (hair & ~face); ears = np.zeros(len(P), bool)
    if k in EAR: ex, e0, e1 = EAR[k]; ears = (np.abs(P[:, 0]) > ex) & (P[:, 1] > e0) & (P[:, 1] < e1) & ~hair
    gone |= always(k, P); gone &= (P[:, 1] > low) & ~(ears & ~always(k, P))
    drop = gone[F].any(1); print(k, "triangulos de cabelo", drop.sum(), "de", len(F))
    _, weld = np.unique(np.round(P, 5), axis=0, return_inverse=True); weld = weld.ravel(); S = [np.array(v) if isinstance(v, tuple) else v for v in look.SCALP[k]]
    near_cut = .022 if k == "elfa_noturna_F" else .016
    lo = A((-.24 if "orc" not in k and "minotauro_M" not in k else -.34, low - .06, P[:, 2].min() - .02)); hi = A((-lo[0], P[:, 1].max() + .03, P[:, 2].max() + .02)); ax = [np.arange(lo[i], hi[i], step) for i in range(3)]; shape = tuple(map(len, ax))
    for turn in range(2):
        # Ilhas soltas que sobraram (fios separados do corpo) tambem saem.
        K = F[~drop]; w = weld[K]; n = weld.max() + 1; graph = coo_matrix((np.ones(len(w) * 2), (np.r_[w[:, 0], w[:, 1]], np.r_[w[:, 1], w[:, 2]])), (n, n)); _, lab = connected_components(graph, False); big = np.bincount(lab[w[:, 0]]).argmax(); loose = np.zeros(len(F), bool); loose[~drop] = lab[w[:, 0]] != big; cent = P[F].mean(1); reach, _ = cKDTree(P[hair]).query(cent, distance_upper_bound=.05, workers=-1); loose &= ~ears[F].all(1) & np.isfinite(reach) & (cent[:, 1] > low); drop |= loose
        (kp, kn, kc), _ = sample(P, F[~drop], [g.N, g.color(g.U)], .0016, rng); sel = (kp[:, 1] > low - .08) & (np.abs(kp[:, 0]) < hi[0] + .03); kp, kn, kc = kp[sel], unit(kn[sel]), kc[sel]; (hp, _n), _ = sample(P, F[drop], [g.N], .003, rng); ht = cKDTree(hp)
        if turn == 0:  # primeira volta: so confia no que esta longe do corte
            sure = ht.query(kp, distance_upper_bound=near_cut, workers=-1)[0]; on_ear = (np.abs(kp[:, 0]) > EAR[k][0]) & (kp[:, 1] > EAR[k][1]) & (kp[:, 1] < EAR[k][2]) if k in EAR else np.zeros(len(kp), bool); fb = (np.abs(kp[:, 0]) < fx * .72) & (kp[:, 1] > y0) & (kp[:, 1] < y1) & (kp[:, 2] > fz); sure = ~np.isfinite(sure) | on_ear | fb; kp, kn, kc = kp[sure], kn[sure], kc[sure]
        kt = cKDTree(kp)
        mp = kp * (-1, 1, 1) + (2 * mid, 0, 0); mn = kn * (-1, 1, 1); d, _ = kt.query(mp, workers=-1); dh, _ = ht.query(mp, distance_upper_bound=.05, workers=-1); ok = (d > .007) & np.isfinite(dh)
        if k in EAR and k != "elfa_noturna_F": ok &= ~((np.abs(mp[:, 0]) > EAR[k][0] - .01) & (mp[:, 1] > EAR[k][1] - .01) & (mp[:, 1] < EAR[k][2]))
        if k == "orc_M": ok &= mp[:, 1] > 9
        mp, mn, mc = mp[ok], mn[ok], kc[ok]
        # Medidas de cranio, nuca e costas onde nem o espelho alcanca.
        gx = np.stack(np.meshgrid(*[np.arange(lo[i], hi[i], .006) for i in range(3)], indexing="ij"), -1); v = look.sdf(k, gx.reshape(-1, 3)).reshape(gx.shape[:3]); pv, pf, _, _ = marching_cubes(v, 0); pv = pv * .006 + lo; eps = 1e-4; pn = unit(np.stack([look.sdf(k, pv + eps * np.eye(3)[i]) - look.sdf(k, pv - eps * np.eye(3)[i]) for i in range(3)], 1)); (sp, sn), _ = sample(pv, pf, [pn], .003, rng); sn = unit(sn)
        every = cKDTree(np.vstack([kp, mp])); d, i = every.query(sp, workers=-1); dh, _ = ht.query(sp, distance_upper_bound=.07, workers=-1); alln = np.vstack([kn, mn]); allp = np.vstack([kp, mp]); inside = ((sp - allp[i]) * alln[i]).sum(1) < -.004; neck = sp[:, 1] < S[-1] + .02; ok = (d > np.where(neck, .024, .020)) & np.isfinite(dh) & ~(inside & (d < .05) & neck) & (sp[:, 1] > (1.31 if k == "minotauro_M" else low if "minotauro" in k else S[-1] - {"orc_M": -.045, "velyriano_F": -.050, "elfa_noturna_F": .10}.get(k, 9))); sp, sn = sp[ok], sn[ok]
        if k == "elfa_noturna_F":  # macas do rosto e canto do maxilar, que a mecha cobria dos dois lados
            u = rng.normal(size=(60000, 3)); u = unit(u); cr = A((.0635, .066, .066)); cp = u * cr + A((mid, 1.634, .016)); cn = unit(u / cr); side = (np.abs(cp[:, 0] - mid) > .043) & (cp[:, 1] < 1.675) & (cp[:, 1] > 1.592) & (every.query(cp, workers=-1)[0] > .006); sp, sn = np.vstack([sp, cp[side]]), np.vstack([sn, cn[side]])
        pts, nrm = np.vstack([kp, mp, sp]), np.vstack([kn, mn, sn])
        V = np.full(np.prod(shape), np.nan); X = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3); d, i = cKDTree(pts).query(X, distance_upper_bound=.0065, workers=-1); far = ~np.isfinite(d); band = np.where(~far)[0]; val = field(X[band], pts, nrm, .0028); V[band] = val
        V = V.reshape(shape); known = np.isfinite(V); V = np.clip(V, -.02, .02)
        for side in ((0, slice(None), slice(None)), (-1, slice(None), slice(None)), (slice(None), -1, slice(None)), (slice(None), slice(None), 0), (slice(None), slice(None), -1)): free = ~known[side]; V[side] = np.where(free, .02, V[side]); known[side] = True
        V = relax(V.astype(np.float32), known); real = np.ones(shape, bool); real[tuple(np.clip(((np.vstack([kp, mp]) - lo) / step).round().astype(int), 0, A(shape) - 1).T)] = False
        away = np.clip((distance_transform_edt(real) * step - .004) / .012, 0, 1); V = V * (1 - away) + gaussian_filter(V, 3.0) * away
        if k in ("humano_F", "elfa_noturna_F"):  # fecha o degrau entre a maca do rosto e o cranio
            R = .034; fat = distance_transform_edt(V > 0) * step <= R; full = distance_transform_edt(fat) * step > R; shut = gaussian_filter((distance_transform_edt(~full) - distance_transform_edt(full)) * step, 1.6); floor_y, wide = (1.540, .075) if k == "humano_F" else (1.606, .064)
            hy = np.clip((ax[1] - floor_y) / .012, 0, 1)[None, :, None]; hx = np.clip((wide - np.abs(ax[0] - mid)) / .006, 0, 1)[:, None, None]; w = np.clip(away * 1.6, 0, 1) * hy * hx; V = V * (1 - w) + np.minimum(V, shut) * w
        # Sobras de cabelo: o que ficou para fora da pele nova, perto do corte.
        cent = P[F].mean(1); q = (cent - lo) / step; out = np.abs(map_coordinates(V, q.T, order=1, mode="nearest")); dh, _ = ht.query(cent, distance_upper_bound=near_cut, workers=-1); calm = (np.abs(cent[:, 0]) < fx * .72) & (cent[:, 1] > y0) & (cent[:, 1] < y1) & (cent[:, 2] > fz); grad = unit(np.stack([map_coordinates(np.gradient(V, axis=a), q.T, order=1, mode="nearest") for a in range(3)], 1)); flat = unit(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])); bent = (flat * grad).sum(1) < .80; extra = ~drop & np.isfinite(dh) & ((out > .0030) | bent) & ~calm & ~ears[F].any(1) & (cent[:, 1] > low)
        if turn: extra &= False
        print("  volta", turn, "ilhas", loose.sum(), "sobras", extra.sum(), "espelho", len(mp), "cranio", len(sp), flush=True); drop |= extra
    X = X.reshape(shape + (3,))
    if k == "humano_F":
        for s in (-1, 1):
            c = A((.0625, 1.572, -.006)); q = X.reshape(-1, 3) * (s, 1, 1); b = np.linalg.norm(q - c, axis=1) < .05; e = ear(q[b], c, 1.0); f = V.reshape(-1); h = np.clip(.5 + .5 * (e - f[b]) / .004, 0, 1); f[b] = e * (1 - h) + f[b] * h - .004 * h * (1 - h); V = f.reshape(shape)
    v, f, _, _ = marching_cubes(V, 0); v = v * step + lo; f = f[:, ::-1] if (np.cross(v[f[0, 1]] - v[f[0, 0]], v[f[0, 2]] - v[f[0, 0]]) @ A([map_coordinates(np.gradient(V, axis=a), ((v[f[0, 0]] - lo) / step)[:, None], order=1)[0] for a in range(3)])) < 0 else f
    return g, drop, dict(v=v, f=f, V=V, lo=lo, step=step, kp=kp, kn=kn, kc=kc, mp=mp, mn=mn, mc=mc, sp=sp, mid=mid, ht=ht)


def splat(P, Nn, col, x0, x1, y0, y1, side, W):
    """Foto rapida por pontos com profundidade."""
    H = int(W * (y1 - y0) / (x1 - x0)); a, z = {0: (P[:, 0], P[:, 2]), 1: (P[:, 2], -P[:, 0]), 2: (-P[:, 0], -P[:, 2]), 3: (P[:, 0] * .707 - P[:, 2] * .707, P[:, 0] * .707 + P[:, 2] * .707), 4: (P[:, 0] * .707 + P[:, 2] * .707, -P[:, 0] * .707 + P[:, 2] * .707)}[side]; i = ((a - x0) / (x1 - x0) * W).astype(int); j = ((y1 - P[:, 1]) / (y1 - y0) * H).astype(int); ok = (i >= 0) & (i < W) & (j >= 0) & (j < H); o = np.argsort(z[ok]); im = np.zeros((H, W, 3)); L = unit(A((.35, .5, .8)) if side != 2 else A((-.35, .5, -.8))); sh = .35 + .65 * np.clip(Nn[ok] @ L, 0, 1); im[j[ok][o], i[ok][o]] = (col[ok] * sh[:, None])[o]; return Image.fromarray((im.clip(0, 1) * 255).astype("u1"))


def hairline(k, p):
    """1 no couro cabeludo, 0 na pele, com fios soltos na borda."""
    c, ra = A(look.SCALP[k][0]), A(look.SCALP[k][1]); q = (p - c) / ra; turn = np.degrees(np.abs(np.arctan2(q[:, 0], q[:, 2]))); up = np.degrees(np.arctan2(q[:, 1], np.hypot(q[:, 0], q[:, 2]))); front = {"velyriano_F": 35, "orc_M": 30}.get(k, 21); edge = np.where(turn < 104, front - (front + 10) * (turn / 104) ** 1.3, -10 - 16 * np.clip((turn - 104) / 30, 0, 1)); a = np.arctan2(q[:, 0], q[:, 2]); wisp = 1.6 * np.sin(a * 61) + 1.3 * np.sin(a * 143 + 1) + 1.1 * np.sin(a * 307 + 2)
    return np.clip((up - edge + wisp) / 5 + .5, 0, 1) * np.clip((1.16 - np.linalg.norm(q, axis=1)) / .05, 0, 1)


def export(k):
    import tempfile
    g, drop, r = build(k); v, f, rng = r["v"], r["f"], np.random.default_rng(5); kept = cKDTree(r["kp"]); d, _ = kept.query(v, workers=-1); need = (d > .0028) & (v[:, 1] > LOW[k] - .01); fm = need[f].any(1)
    for _ in range(3): on = np.zeros(len(v), bool); on[f[fm].ravel()] = True; fm = on[f].any(1)
    n = len(v); w = f[fm]; _, lab = connected_components(coo_matrix((np.ones(len(w) * 2), (np.r_[w[:, 0], w[:, 1]], np.r_[w[:, 1], w[:, 2]])), (n, n)), False); cnt = np.bincount(lab[w[:, 0]], need[w].any(1).astype(float)); fm[np.where(fm)[0][cnt[lab[w[:, 0]]] < 90]] = False; f = f[fm]; used = np.unique(f); back = np.full(n, -1); back[used] = np.arange(len(used)); v, f = v[used], back[f]
    # Suaviza o miolo e enfia a borda 0,7 mm por baixo da pele original.
    n = len(v); e = np.r_[f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]; adj = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr(); adj.data[:] = 1; deg = np.maximum(A(adj.sum(1)).ravel(), 1)
    for s in (.5, -.53) * 6: v = v + s * (adj @ v / deg[:, None] - v)
    def normals(v, f): fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); m = np.zeros_like(v); [np.add.at(m, f[:, a], fn) for a in range(3)]; return unit(m)
    d, i = kept.query(v, workers=-1); m = normals(v, f); v = v - m * (.0008 * np.clip(1 - (d - .0012) / .0022, 0, 1))[:, None]
    # Malha mais leve e UV proprio, feitos no Blender.
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new("careca"); me.from_pydata(v.tolist(), [], f.tolist()); o = bpy.data.objects.new("careca", me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True); md = o.modifiers.new("d", "DECIMATE"); md.ratio = min(1, 15000 / len(f)); bpy.ops.object.modifier_apply(modifier="d"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.006); bpy.ops.object.mode_set(mode="OBJECT"); me = o.data; me.calc_loop_triangles()
    lv = A([me.loops[l].vertex_index for t in me.loop_triangles for l in t.loops]); uv = A([me.uv_layers[0].data[l].uv[:] for t in me.loop_triangles for l in t.loops]); uv[:, 1] = 1 - uv[:, 1]; co = A([q.co[:] for q in me.vertices]); m = normals(co, lv.reshape(-1, 3)); d, i = kept.query(co, k=6, workers=-1); close = np.clip(1 - (d[:, 0] - .001) / .006, 0, 1)[:, None]; m = unit(m * (1 - close) + unit(r["kn"][i].sum(1)) * close)
    key = np.hstack([lv[:, None], np.round(uv * 8192).astype(int)]); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P, Nn, U, F = co[lv[first]], m[lv[first]], uv[first], inv.reshape(-1, 3); print("  pele nova:", len(P), "pontos", len(F), "triangulos", flush=True)
    # Pesos: herdados da pele vizinha que ficou.
    left = np.unique(g.F[~drop]); W = np.zeros((len(left), len(g.joints))); np.add.at(W, (np.repeat(np.arange(len(left)), 4), g.J[left].ravel()), g.W[left].ravel()); dk, ik = cKDTree(g.P[left]).query(co, k=24, workers=-1); q = 1 / (dk + .002) ** 2; wv = (W[ik] * q[..., None]).sum(1) / q.sum(1)[:, None]; tri = lv.reshape(-1, 3); e = np.r_[tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]; adj = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (len(co),) * 2).tocsr(); deg = np.maximum(A(adj.sum(1)).ravel(), 1)
    for _ in range(12): a = (np.clip((dk[:, 0] - .004) / .01, 0, 1) * .6)[:, None]; wv = wv * (1 - a) + (adj @ wv / deg[:, None]) * a
    wv = wv[lv[first]]; J = np.argsort(-wv, 1)[:, :4]; W4 = np.take_along_axis(wv, J, 1); W4 /= W4.sum(1, keepdims=True)
    # Cor: perto do corte vem da pele vizinha, no lado coberto vem do espelho, no cranio se espalha.
    N = 1024; t = Glb.__new__(Glb); t.P, t.U, t.F = P, U, F; pos = t.raster(N).reshape(-1, 3); ok = ~np.isnan(pos[:, 0]); p = pos[ok]; info = json.load(open(OUT + "aparencia.json")); tone = A(info[k]["skin"]); lum = lambda c: c @ A((.3, .59, .11))
    good = (np.abs(lum(r["kc"]) / lum(tone[None]) - 1) < .62) & (np.linalg.norm(r["kc"] / np.maximum(lum(r["kc"]), .02)[:, None] - tone / lum(tone[None]), axis=1) < .55); gt = cKDTree(r["kp"][good][::3]); gc = r["kc"][good][::3]; c = np.zeros_like(p)
    for a in range(0, len(p), 60000): dd, ii = gt.query(p[a:a + 60000], k=120, workers=-1); h = dd[:, 60:61] + .004; q = np.exp(-(dd / h) ** 2); c[a:a + 60000] = (gc[ii] * q[..., None]).sum(1) / q.sum(1)[:, None]
    # Longe do corte a cor se espalha de toda a borda, sem linha de divisa.
    few = np.random.default_rng(4).choice(len(gc), min(2500, len(gc)), False); wide = np.zeros_like(p)
    for a in range(0, len(p), 20000): dd = ((p[a:a + 20000, None] - A(gt.data)[few]) ** 2).sum(-1); q = 1 / (dd + .0006) ** 1.6; wide[a:a + 20000] = q @ gc[few] / q.sum(1)[:, None]
    far = np.clip((gt.query(p, workers=-1)[0] - .003) / .022, 0, 1)[:, None]; far = far * far * (3 - 2 * far); c = c * (1 - far) + (wide * .8 + tone * .2) * far
    if len(r["mp"]): dm, im = cKDTree(r["mp"]).query(p, k=4, workers=-1); q = 1 / (dm + 5e-4); cm = (r["mc"][im] * q[..., None]).sum(1) / q.sum(1)[:, None]; cloth = np.clip((np.abs(lum(cm) / lum(tone[None]) - 1) - .45) / .1, 0, 1); a = np.clip(1 - (dm[:, 0] - .003) / .006, 0, 1); dn = kept.query(p, workers=-1)[0]; a = (a * np.maximum(np.clip((dn - .001) / .006, 0, 1), cloth))[:, None]; c = c * (1 - a) + cm * a
    cord = np.zeros(len(p), bool)
    if k == "elfa_noturna_F":  # o colar dava a volta por baixo do cabelo: completa o cordao
        h = p[:, 1] - 1.487 - (.020 - p[:, 2]) * .46; cord = (np.abs(h) < .0024) & (p[:, 2] < .030) & (np.abs(p[:, 0]) < .075); turn = np.sin(np.arctan2(p[:, 0], -p[:, 2]) * 70 + h * 900); c[cord] = (A((.46, .42, .43)) * (.78 + .25 * turn)[:, None])[cord]
    grid = np.random.default_rng(2).normal(size=(N, N)); grain = gaussian_filter(grid, 1.2) * 2.2 + gaussian_filter(grid[::-1], 5) * 6; c *= (1 + .020 * grain.reshape(-1)[ok])[:, None]
    fill = distance_transform_edt(~ok.reshape(N, N), return_distances=False, return_indices=True); put = lambda a: np.zeros((N * N,) + a.shape[1:]).astype(float) if a is None else (lambda z: (z.__setitem__(ok, a), z.reshape((N, N) + a.shape[1:])[fill[0], fill[1]])[1])(np.zeros((N * N,) + a.shape[1:]))
    Image.fromarray((put(c).clip(0, 1) * 255).astype("u1")).save(OUT + k + "_careca_cor.png", optimize=True); sk = np.clip(1 - (np.abs(lum(c) / lum(tone[None]) - 1) - .40) / .15, 0, 1); sk[cord] = 0; scalp = hairline(k, p); Image.fromarray((put(np.stack([scalp, sk, 0 * sk], 1)) * 255).astype("u1")).save(OUT + k + "_careca_mascara.png", optimize=True)
    full = np.full((N * N, 3), 9.0); full[ok] = p; marks = look.paint(k, full, ok); Image.fromarray((put(np.stack([a[ok] for a in marks], 1)).clip(0, 1) * 255).astype("u1")).save(OUT + k + "_careca_marcas.png", optimize=True)
    weld = np.unique(np.round(g.P, 5), axis=0, return_inverse=True)[1].ravel(); stay = np.zeros(weld.max() + 1, bool); stay[weld[g.F[~drop]].ravel()] = True; gone = np.unique(np.round(g.P[~stay[weld]], 6).astype("f4"), axis=0)
    # Na borda que ficou, a luz passa a seguir a pele nova e nao a raiz do fio.
    V, lo, step = r["V"], r["lo"], r["step"]; left = np.unique(g.F[~drop]); dg = cKDTree(gone).query(g.P[left], distance_upper_bound=.016, workers=-1)[0]; rim = left[np.isfinite(dg)]; a = np.clip(1.25 - dg[np.isfinite(dg)] / .016, 0, 1)[:, None]; q = ((g.P[rim] - lo) / step).T; gn = unit(np.stack([map_coordinates(gaussian_filter(np.gradient(V, axis=x), 1.2), q, order=1, mode="nearest") for x in range(3)], 1)); rn = unit(unit(g.N[rim]) * (1 - a) + gn * a)
    head = json.dumps({"rim": len(rim), "cut": len(gone), "verts": len(P), "index": F.size, "bones": g.joints}).encode(); head += b" " * (-len(head) % 4)
    with open(OUT + k + "_careca.bin", "wb") as o: o.write(np.uint32(len(head)).tobytes() + head + b"".join(a.astype(t).tobytes() for a, t in ((gone, "<f4"), (g.P[rim], "<f4"), (rn, "<f4"), (P, "<f4"), (Nn, "<f4"), (U, "<f4"), (W4, "<f4"), (J, "<i4"), (F, "<i4"))))
    # Conferencia: pele original que ficou + pele nova.
    (q, m1, c1), _ = sample(g.P, g.F[~drop], [g.N, g.color(g.U)], .0007, rng); img = put(c); (q2, m2, u2), _ = sample(P, F, [Nn, U], .0007, rng); c2 = img[(u2[:, 1] * N).astype(int).clip(0, N - 1), (u2[:, 0] * N).astype(int).clip(0, N - 1)]; top = look.SCALP[k][0][1] + .13; im = Image.new("RGB", (2000, 400)); q, m1, c1 = np.r_[q, q2], unit(np.r_[m1, m2]), np.r_[c1, c2]
    for s in range(5): im.paste(splat(q, m1, c1, -.2, .2, top - .4, top, s, 400), (s * 400, 0))
    im.save("/tmp/careca_%s.png" % k)


def rim_mask(k):
    """Onde o relevo da textura original ainda guarda a raiz do cabelo."""
    raw = open(OUT + k + "_careca.bin", "rb").read(); n = int(np.frombuffer(raw, "<u4", 1)[0]); head = json.loads(raw[4:4 + n]); gone = np.frombuffer(raw, "<f4", head["cut"] * 3, 4 + n).reshape(-1, 3); N = 1024; pos = Glb(M[k]).raster(N).reshape(-1, 3); ok = ~np.isnan(pos[:, 0]); d = cKDTree(gone).query(np.where(ok[:, None], pos, 9), distance_upper_bound=.02, workers=-1)[0]; a = np.where(np.isfinite(d), np.clip(1.5 - d / .010, 0, 1), 0) * ok
    fill = distance_transform_edt(~ok.reshape(N, N), return_distances=False, return_indices=True); Image.fromarray((gaussian_filter(a.reshape(N, N)[fill[0], fill[1]], 1.2) * 255).astype("u1")).save(OUT + k + "_careca_borda.png", optimize=True)


if __name__ == "__main__":
    if sys.argv[1:2] == ["borda"]: [rim_mask(k) for k in LOW]; sys.exit()
    for k in (sys.argv[1].split(",") if len(sys.argv) > 1 else LOW): export(k); rim_mask(k)
