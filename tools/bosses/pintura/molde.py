"""Transforma a arte aprovada de um chefe em corpo 3D com juntas.

Entrada: pintura, recorte e profundidade (pasta ARTE). Cada camada vira um volume
fechado: a frente segue a profundidade medida na pintura, as costas sao infladas
pela largura da forma. A pintura veste a frente, uma versao sem rosto veste as
costas, e os lados continuam a cor da borda para dentro do volume.
Uso: python3 molde.py <chefe>
"""
import json, os, struct, sys
import numpy as np, cv2
from scipy import ndimage as nd
import fast_simplification

ARTE = os.environ.get("ARTE", "/home/claude/arte")
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
NAMES = ["pelve", "torso", "cabeca"] + [a + b for a in ["braco", "antebraco", "mao", "coxa", "canela", "pe"] for b in ["_e", "_d"]]
CELL = 4


def poly(shape, points):
    m = np.zeros(shape, "u1")
    if points: cv2.fillPoly(m, [np.array(points, "i4")], 1)
    return m > 0


def blur(a, s): return cv2.GaussianBlur(a.astype("f4"), (0, 0), s)


def inside(a, mask, s):
    """Borrado que nao mistura com o fundo."""
    w = blur(mask.astype("f4"), s); return blur(np.where(mask, a, 0), s) / np.maximum(w, 1e-4)


def spread(a, mask):
    """Leva o valor da borda para fora da mascara."""
    idx = nd.distance_transform_edt(~mask, return_distances=False, return_indices=True); return a[tuple(idx)]


def cutout(name, cfg, lum, dS):
    m = cv2.imread(f"{ARTE}/{name}_mask.png", 0).astype("f4") / 255; H, W = m.shape
    back = np.median(np.concatenate([dS[:, :12], dS[:, -12:]], 1), 1); back = nd.maximum_filter1d(nd.gaussian_filter1d(back, 9), 31)
    solid = (dS > back[:, None] + cfg.get("corte", .045)); limit = cfg.get("chao", H); solid[int(limit):] = False
    a = (m > cfg.get("alfa", .5)) | (solid & (blur(m, 14) > .22)); a[int(cfg.get("fim", H)):] = False
    for p in cfg.get("fora", []): a &= ~poly(a.shape, p)
    for p in cfg.get("dentro", []): a |= poly(a.shape, p)
    lab, n = nd.label(a); size = nd.sum(a, lab, range(1, n + 1)); keep = cfg.get("solto", 1500)
    for i, s in enumerate(size):
        if s < keep: a[lab == i + 1] = False
    hole, n = nd.label(~a); size = nd.sum(~a, hole, range(1, n + 1))
    for i, s in enumerate(size):
        if s < cfg.get("furo", 260): a[hole == i + 1] = True
    return a


def build(name, cfg):
    img = cv2.imread(f"{ARTE}/{name}.png"); H, W = img.shape[:2]; big = cv2.imread(f"{ARTE}/{name}_2x.png"); lum = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype("f4") / 255
    dL = np.load(f"{ARTE}/{name}_dL.npy"); dS = np.load(f"{ARTE}/{name}_dS.npy"); alpha = cutout(name, cfg, lum, dS)
    unit = cfg["altura"] / (cfg["pe"] - cfg["topo"]); x0, y0 = cfg["meio"], cfg["pe"]
    yy, xx = np.mgrid[:H, :W].astype("f4")
    # Profundidade: forma geral do modelo grande, desenho fino do modelo nitido, sem a inclinacao da camera.
    core = nd.binary_erosion(alpha, iterations=4); fit = np.linalg.lstsq(np.stack([dS[core], np.ones(core.sum())], 1), dL[core], rcond=None)[0]; mix = .5 * dL + .5 * (dS * fit[0] + fit[1])
    main = core & (np.abs(xx - x0) < cfg.get("coluna", 200)); g = np.polyfit(yy[main], mix[main], 1); flat = mix - np.polyval(g, yy); flat -= np.median(flat[main])
    # A borda da profundidade mistura com o fundo: usa o valor de dentro da forma.
    firm = nd.binary_erosion(alpha, iterations=7); dist, idx = nd.distance_transform_edt(~firm, return_indices=True); flat = np.where(alpha & (dist < 16), flat[tuple(idx)] * .8 + flat * .2, flat)
    lim = cfg.get("limite", .32); relief = lim * np.tanh(flat * cfg.get("fundo", 1.6) / lim); measured = relief
    # Arma e cajado sao retos: trocam a profundidade medida por um plano.
    for p in cfg.get("retos", []):
        r = poly(alpha.shape, p) & alpha; c = np.linalg.lstsq(np.stack([xx[r], yy[r], np.ones(r.sum())], 1), relief[r], rcond=None)[0]; plane = c[0] * xx + c[1] * yy + c[2]; relief = np.where(poly(alpha.shape, p), plane + np.clip(relief - plane, -.02, .02), relief)
    rear = behind(name, alpha, cfg); layers = []; taken = np.zeros_like(alpha)
    for L in cfg.get("camadas", []):
        m = np.zeros_like(alpha)
        for p in L["forma"]: m |= poly(alpha.shape, p)
        m &= alpha; layers.append((L, m)); root = np.zeros_like(alpha)
        for p in L.get("raiz", []): root |= poly(alpha.shape, p)
        taken |= m & ~root
    body = alpha & ~taken; body = nd.binary_opening(body, iterations=2) | (body & ~nd.binary_dilation(taken, iterations=8)); body |= nd.binary_dilation(body, iterations=3) & alpha; under = np.zeros_like(alpha)
    for p in cfg.get("por_baixo", []): under |= poly(alpha.shape, p)
    hidden = taken & under
    front = big.copy()
    if hidden.any():
        small = cv2.inpaint(img, (nd.binary_dilation(hidden, iterations=5)).astype("u1") * 255, 7, cv2.INPAINT_TELEA); body |= hidden
    else: small = img
    ok = body & ~nd.binary_dilation(hidden, iterations=3); deep = np.where(hidden, spread(inside(measured, ok, 6), ok) - .02, measured)
    everything = [({"nome": "corpo", **cfg.get("corpo", {})}, body, deep, small)] + [(L, m, relief, img) for L, m in layers]
    verts, faces, weights, shade = [], [], [], []; base = 0; joints = cfg["juntas"]
    atlas = []
    for L, m, z, pic in everything:
        same = L.get("tras") == "frente" or "junta" in L; v, f, w, c = volume(m, z, L, cfg, joints, unit, x0, y0, H, W, None if same else rear); verts.append(v); faces.append(f + base); weights.append(w); base += len(v)
        c[:, 3] = len(atlas); ax = np.clip(v[:, 0] / unit + x0, 0, W - 1).astype(int); ay = np.clip(y0 - v[:, 1] / unit, 0, H - 1).astype(int); c[:, 2] = 1.0 if same else (sum(poly((H, W), p) for p in cfg["retos"])[ay, ax] > 0 if name == "kaelvar" and len(atlas) == 1 else 0.0); shade.append(c); atlas.append((m, pic)); print(name, L["nome"], "pontos", len(v), "faces", len(f), flush=True)
    V = np.concatenate(verts); F = np.concatenate(faces); B = np.concatenate(weights); C = np.concatenate(shade)
    normals = np.zeros_like(V); t = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    for i in range(3): np.add.at(normals, F[:, i], t)
    normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
    # Perto da borda a espessura e quase zero: a direcao da face decide entre frente e costas.
    thin = np.clip(C[:, 1] * W * unit / .07, 0, 1); C[:, 0] = C[:, 0] * thin + (.5 + .5 * np.clip(normals[:, 2] * 1.8, -1, 1)) * (1 - thin)
    uv = np.stack([V[:, 0] / unit + x0, y0 - V[:, 1] / unit], 1) / [W, H]
    # Patas vistas em perspectiva: estica cada uma ate o mesmo chao.
    px, py = np.clip(uv[:, 0] * W, 0, W - 1).astype(int), np.clip(uv[:, 1] * H, 0, H - 1).astype(int)
    for p, floor in cfg.get("pes", []):
        hit = poly((H, W), p)[py, px] & (C[:, 3] < .5); top = (y0 - cfg["pes_topo"]) * unit; V[hit, 1] = top - (top - V[hit, 1]) * (cfg["pe"] - cfg["pes_topo"]) / (floor - cfg["pes_topo"])
    out = f"{REPO}/assets/bosses/{name}"; os.makedirs(out, exist_ok=True)
    order = np.argsort(-B, 1)[:, :4]; top = np.take_along_axis(B, order, 1); top /= top.sum(1, keepdims=True)
    with open(f"{out}/corpo.bin", "wb") as fh:
        fh.write(struct.pack("<4sII", b"MYTB", len(V), len(F)))
        for a, t in [(V, "<f4"), (normals, "<f4"), (uv, "<f4"), (C, "<f4"), (order, "<i4"), (top, "<f4"), (F[:, [0, 2, 1]], "<i4")]: fh.write(a.astype(t).tobytes())
    spots = {k: [round(float((p[0] - x0) * unit), 4), round(float((y0 - p[1]) * unit), 4), round(float(p[2]) if len(p) > 2 else 0., 4)] for k, p in joints.items()}
    json.dump({"juntas": spots, "altura": cfg["altura"]}, open(f"{out}/pintura.json", "w"))
    textures(name, cfg, img, big, small, hidden, alpha, body, layers, relief, lum, out, rear); return V, F


def volume(m, z, L, cfg, joints, unit, x0, y0, H, W, rear=None):
    """Camada fechada: frente medida, costas infladas."""
    m = nd.binary_fill_holes(m) if L.get("cheio") else m; out = nd.distance_transform_edt(m) * unit; cap = np.full(m.shape, L.get("grosso", .17), "f4")
    for p, r in L.get("grossos", []): cap[poly(m.shape, p)] = r
    cap = blur(cap, 14); near = nd.distance_transform_edt(~m) * unit; reach = CELL * 1.5 * unit
    d = np.minimum(out, cap); half = np.sqrt(np.maximum(cap ** 2 - (cap - d) ** 2, 0)); half = np.where(m, np.maximum(half, 0), 0); half = blur(half, 2.5)
    soft = spread(inside(z, m, L.get("maciez", 22)), m); fine = spread(np.clip(np.where(m, z, 0) - soft, -.16, .16) * m, m) * np.clip(out / .055, 0, 1)
    front = soft + half * L.get("frente", .75) + fine * L.get("detalhe", 1.0); back = soft - half * L.get("costas", 1.0)
    if rear is not None:
        # Relevo proprio das costas, medido na arte de costas.
        zb = rear[1]; low = inside(zb, m, 20); back = back - np.clip(np.where(m, zb - low, 0), -.10, .10) * np.clip(out / .055, 0, 1) * L.get("detalhe", 1.0)
    ys = np.arange(0, H - 1, CELL); xs = np.arange(0, W - 1, CELL); near_s = near[np.ix_(ys, xs)]; use = near_s <= reach
    _, (ny, nx) = nd.distance_transform_edt(~m, return_indices=True); gy, gx = np.where(use); index = -np.ones(use.shape, "i8"); index[gy, gx] = np.arange(len(gy)); n = len(gy)
    # A borda da malha encosta exatamente no contorno da pintura.
    py, px = ny[ys[gy], xs[gx]], nx[ys[gy], xs[gx]]; X = (px - x0) * unit; Y = (y0 - py) * unit; P = np.concatenate([np.stack([X, Y, front[py, px]], 1), np.stack([X, Y, back[py, px]], 1)])
    a, b, c, d2 = index[:-1, :-1], index[:-1, 1:], index[1:, :-1], index[1:, 1:]; full = (a >= 0) & (b >= 0) & (c >= 0) & (d2 >= 0)
    q = np.stack([a[full], b[full], c[full], d2[full]], 1); up = np.concatenate([q[:, [0, 2, 1]], q[:, [1, 2, 3]]]); dn = np.concatenate([q[:, [0, 1, 2]], q[:, [1, 3, 2]]]) + n
    edges = np.sort(np.concatenate([up[:, [0, 1]], up[:, [1, 2]], up[:, [2, 0]]]), 1); raw = np.concatenate([up[:, [0, 1]], up[:, [1, 2]], up[:, [2, 0]]]); _, inv, cnt = np.unique(edges, axis=0, return_inverse=True, return_counts=True); rim = raw[cnt[inv.ravel()] == 1]
    wall = np.concatenate([np.stack([rim[:, 1], rim[:, 0], rim[:, 0] + n], 1), np.stack([rim[:, 1], rim[:, 0] + n, rim[:, 1] + n], 1)]); F = np.concatenate([up, dn, wall])
    used = np.unique(F); remap = -np.ones(len(P), "i8"); remap[used] = np.arange(len(used)); P = P[used].astype("f4"); F = remap[F].astype("i4")
    target = L.get("faces", 26000)
    if len(F) > target: P, F = fast_simplification.simplify(P, F, target_count=target, agg=4)
    px = np.clip(P[:, 0] / unit + x0, 0, W - 1).astype(int); py = np.clip(y0 - P[:, 1] / unit, 0, H - 1).astype(int)
    fz, bz = front[py, px], back[py, px]; side = np.clip((P[:, 2] - bz) / np.maximum(fz - bz, 1e-4), 0, 1); C = np.stack([side, np.maximum(fz - bz, 0) / unit / W, np.zeros(len(P)), np.zeros(len(P))], 1)
    return P, F, skin(m, L, cfg, joints, px, py), C


def skin(m, L, cfg, joints, px, py):
    s = 4; small = m[::s, ::s] | (cv2.resize(m.astype("f4"), (m[::s, ::s].shape[1], m[::s, ::s].shape[0]), interpolation=cv2.INTER_AREA) > .05); h, w = small.shape; yy, xx = np.mgrid[:h, :w] * float(s)
    if "junta" in L: lab = np.full((h, w), NAMES.index(L["junta"]))
    else:
        ends = {"pelve": ["torso", "coxa_e", "coxa_d"], "torso": ["cabeca", "braco_e", "braco_d"]}; best = np.full((h, w), 1e9); lab = np.zeros((h, w), int); r = {"pelve": 1.3, "torso": 1.5, **cfg.get("raio", {})}
        for side in "ed":
            for a, b in [("braco", "antebraco"), ("antebraco", "mao"), ("coxa", "canela"), ("canela", "pe")]: ends[f"{a}_{side}"] = [f"{b}_{side}"]
        for i, k in enumerate(NAMES):
            if k.split("_")[0] in L.get("sem", []): continue
            a = np.array(joints[k][:2], float)
            for e in ends.get(k, [None]):
                b = np.array(joints[e][:2], float) if e else a + np.array(cfg.get("ponta", {}).get(k, [0, 60 if k != "cabeca" else -60]), float)
                ab = b - a; t = np.clip(((xx - a[0]) * ab[0] + (yy - a[1]) * ab[1]) / max(ab @ ab, 1), 0, 1); d = np.hypot(xx - a[0] - t * ab[0], yy - a[1] - t * ab[1]) / r.get(k, r.get(k.split("_")[0], 1.)); hit = d < best; best[hit] = d[hit]; lab[hit] = i
    for k, p in L.get("areas", cfg.get("areas", []) if "junta" not in L else []): lab[poly(m.shape, p)[::s, ::s]] = NAMES.index(k)
    full = np.zeros((len(NAMES), h, w), "f4"); idx = nd.distance_transform_edt(~small, return_distances=False, return_indices=True); g = small.astype("f4")
    for i in range(len(NAMES)):
        a = ((lab == i) & small).astype("f4")
        if not a.any(): continue
        for _ in range(L.get("mistura", cfg.get("mistura", 26))): a = np.where(small, cv2.blur(a * g, (5, 5)) / np.maximum(cv2.blur(g, (5, 5)), 1e-4), 0)
        full[i] = a[tuple(idx)]
    return np.maximum(full[:, np.clip(py // s, 0, h - 1), np.clip(px // s, 0, w - 1)].T, 1e-6)


def behind(name, alpha, cfg):
    """Arte de costas ja encaixada na silhueta da frente (ver casar.py)."""
    if not os.path.exists(f"{ARTE}/{name}_mapa_tras.npz"): return None
    g = np.load(f"{ARTE}/{name}_mapa_tras.npz"); mx, my = g["mx"], g["my"]; H, W = alpha.shape; pic = cv2.imread(f"{ARTE}/{name}_tras_2x.png")[:, ::-1]; X = cv2.resize(mx, (W * 2, H * 2)) * 2; Y = cv2.resize(my, (W * 2, H * 2)) * 2
    d = np.load(f"{ARTE}/{name}_tras_dS.npy"); raw = cutout(name + "_tras", {k: v for k, v in cfg.items() if k in ("corte", "alfa", "solto", "furo", "chao")}, None, d)[:, ::-1]; fit = np.ptp(np.percentile(np.load(f"{ARTE}/{name}_dL.npy")[alpha], [5, 95])) / max(np.ptp(np.percentile(d[:, ::-1][raw], [5, 95])), .05)
    depth = cv2.remap(np.ascontiguousarray(d[:, ::-1]) * min(fit, 2.0) * min(cfg.get("fundo", 1.), 1.2), mx, my, cv2.INTER_LINEAR); ok = cv2.remap(nd.binary_erosion(raw, iterations=3).astype("f4"), mx, my, cv2.INTER_LINEAR) > .6
    color = cv2.remap(np.ascontiguousarray(pic), X, Y, cv2.INTER_CUBIC); return color, spread(depth, ok & alpha), ok


def relief_map(path, tone, height, A, glow, k):
    L = cv2.cvtColor(tone, cv2.COLOR_BGR2GRAY).astype("f4") / 255; fine = (height - blur(height, 14)) * 60 + (L - blur(L, 5)) * k; gx = cv2.Sobel(blur(fine, 1.0), cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(blur(fine, 1.0), cv2.CV_32F, 0, 1, ksize=3)
    nx, ny = np.clip(-gx * .55, -1, 1), np.clip(-gy * .55, -1, 1); cv2.imwrite(path, np.clip(np.stack([glow * 255, (ny * .5 + .5) * 255, (nx * .5 + .5) * 255], -1), 0, 255).astype("u1"), [cv2.IMWRITE_WEBP_QUALITY, 92])


def shine(tone, cfg, size, shape, anywhere):
    hsv = cv2.cvtColor(tone, cv2.COLOR_BGR2HSV).astype("f4"); glow = np.zeros(size[::-1], "f4")
    for (h1, h2, s1, v1), areas in cfg.get("brilho", []):
        g = ((hsv[..., 0] >= h1) & (hsv[..., 0] <= h2)) * np.clip((hsv[..., 1] - s1) / 50, 0, 1) * np.clip((hsv[..., 2] - v1) / 70, 0, 1)
        if areas and not anywhere: g = g * (sum(cv2.resize(poly(shape, a).astype("f4"), size) for a in areas) > .5)
        glow = np.maximum(glow, g)
    return blur(glow, 1.5)


def textures(name, cfg, img, big, small, hidden, alpha, body, layers, relief, lum, out, rear=None):
    H, W = img.shape[:2]; S = 2; size = (W * S, H * S); up = lambda a: cv2.resize(a.astype("f4"), size, interpolation=cv2.INTER_LINEAR)
    def page(pic, mask):
        """Cor sem fundo preto na borda e com a luz da pintura suavizada."""
        safe = nd.binary_erosion(mask, iterations=2 * S); safe = safe if safe.any() else mask; idx = nd.distance_transform_edt(~safe, return_distances=False, return_indices=True); p = pic[tuple(idx)].astype("f4") / 255
        p = np.power(p, cfg.get("gama", .80)) * cfg.get("ganho", 1.12); return np.clip(p * 255, 0, 255).astype("u1")
    A = up(alpha) > .5; soft = cv2.GaussianBlur(up(alpha), (0, 0), 1.2); B2 = up(body) > .5
    color = np.where(up(hidden)[..., None] > .5, cv2.resize(small, size, interpolation=cv2.INTER_CUBIC), big); front = page(big, A); under = page(color, B2)
    back = big.copy()
    for area, src in ([] if rear is not None else cfg.get("costas", [])):
        # Cobre rosto e enfeites da frente com um pedaco da propria arte.
        m = poly((H, W), area); ys, xs = np.where(m); x1, x2, y1, y2 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; sx, sy, sw, sh = src; patch = big[sy * S:(sy + sh) * S, sx * S:(sx + sw) * S]; wide, high = (x2 - x1) * S, (y2 - y1) * S; n = max(1, int(round((x2 - x1) / (sw * cfg.get("dobra", 2.2))))); step = -(-wide // n)
        one = cv2.resize(patch, (step, high), interpolation=cv2.INTER_CUBIC); fill = np.concatenate([one if k % 2 == 0 else one[:, ::-1] for k in range(n)], 1)[:, :wide]
        f = np.clip(blur(up(m), 9)[y1 * S:y2 * S, x1 * S:x2 * S] * 1.6 - .3, 0, 1)[..., None]; back[y1 * S:y2 * S, x1 * S:x2 * S] = back[y1 * S:y2 * S, x1 * S:x2 * S] * (1 - f) + fill * f
    if rear is not None:
        color_b, _, ok = rear; far, near = nd.distance_transform_edt(~ok, return_indices=True); keep = alpha & (far > cfg.get("emenda", 26))
        for p in cfg.get("tras_frente", []): keep |= poly((H, W), p) & alpha
        okb = up(ok & ~keep) > .6; spot = nd.distance_transform_edt(~okb, return_distances=False, return_indices=True); filled = color_b[tuple(spot)].astype("f4"); k = np.clip(blur(up(keep), 2.0), 0, 1)[..., None]; back = np.clip(filled * (1 - k) + big * k, 0, 255).astype("u1")
        relief_map(f"{out}/mapa_costas.webp", back, up(rear[1]), A, shine(back, cfg, size, (H, W), name in ("kaelvar", "tharok", "vharzun", "inominavel")) * A * (1 if name not in ("seraphyne",) else .6), cfg.get("gravura", 2.2))
    back = page(back, A); q = [cv2.IMWRITE_WEBP_QUALITY, 90]
    cv2.imwrite(f"{out}/frente.webp", front, q); cv2.imwrite(f"{out}/costas.webp", back, q)
    if layers: cv2.imwrite(f"{out}/baixo.webp", under, q)
    # Relevo fino + brilho proprio + recorte, tudo num mapa so.
    L = cv2.cvtColor(big, cv2.COLOR_BGR2GRAY).astype("f4") / 255; fine = up(relief); fine = (fine - blur(fine, 14)) * 60 + (L - blur(L, 5)) * cfg.get("gravura", 2.2); gx = cv2.Sobel(blur(fine, 1.0), cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(blur(fine, 1.0), cv2.CV_32F, 0, 1, ksize=3); k = .55
    nx, ny = np.clip(-gx * k, -1, 1), np.clip(-gy * k, -1, 1); hsv = cv2.cvtColor(big, cv2.COLOR_BGR2HSV).astype("f4"); glow = np.zeros((H * S, W * S), "f4")
    for (h1, h2, s1, v1), areas in cfg.get("brilho", []):
        g = ((hsv[..., 0] >= h1) & (hsv[..., 0] <= h2)) * np.clip((hsv[..., 1] - s1) / 50, 0, 1) * np.clip((hsv[..., 2] - v1) / 70, 0, 1)
        if areas: g = g * (sum(up(poly((H, W), a)) for a in areas) > .5)
        glow = np.maximum(glow, g)
    glow = blur(glow, 1.5) * A; data = np.stack([glow * 255, (ny * .5 + .5) * 255, (nx * .5 + .5) * 255], -1); cv2.imwrite(f"{out}/mapa.webp", np.clip(data, 0, 255).astype("u1"), [cv2.IMWRITE_WEBP_QUALITY, 92])
    cut = [up(body)] + [up(m) for _, m in layers]; cut = (cut + [np.zeros_like(cut[0])] * 3)[:3]; cv2.imwrite(f"{out}/recorte.png", (np.stack([cv2.GaussianBlur(c, (0, 0), 1.0) for c in cut[::-1]], -1) * 255).astype("u1")[::2, ::2])


if __name__ == "__main__":
    from fichas import FICHAS
    for n in sys.argv[1:]: build(n, FICHAS[n])
