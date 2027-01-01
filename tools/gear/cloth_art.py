"""Arte dos tecidos: saia dos robes, calcas e camisas, por classe e familia.

Pinta por campos de distancia: cada bordado tem cor, brilho de metal e altura,
e a altura vira relevo. python3 cloth_art.py [filtro]
"""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "gear")
rgb = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
# tecido, painel, escuro, fio, brilho
INK = {"guerreiro": ("#4a3430", "#7a2c22", "#231a19", "#c8903a", "#ff6a1c"), "paladino": ("#5c6672", "#cdbf9f", "#39414b", "#d6a544", "#ffd56b"),
       "mago": ("#24408c", "#4a2f86", "#121c45", "#d9ac52", "#6fc6ff"), "cacador": ("#4d3c2a", "#2f6a5c", "#271e16", "#b9853c", "#4ff0d4"),
       "ladino": ("#332f3b", "#54407a", "#17151c", "#b9c4cf", "#9dff4a"), "sacerdote": ("#e6dcc4", "#2f4f96", "#8f7f5e", "#d8a944", "#ffd56b"),
       "bruxo": ("#4b2457", "#7a1f33", "#1c0d22", "#a58fc4", "#b45cff"), "druida": ("#4d3b27", "#456a2c", "#261c12", "#b9903f", "#7dffae"),
       "placas": ("#4b4036", "#5d3a2c", "#271f1a", "#a06b38", "#c8344a"), "malha": ("#534130", "#3f4a44", "#2a2018", "#a06b38", "#c8344a"),
       "couro": ("#3d2d22", "#5a3f2a", "#1e1611", "#8d8578", "#c8344a"), "tecido": ("#4d5a78", "#8d7f66", "#2a3145", "#b08a4e", "#59b6ff")}
sm = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))


class Cloth:
    def __init__(self, W, H, sx, sy, ink):
        y, x = np.mgrid[0:H, 0:W]; self.X, self.Y = (x + .5) / W * sx[1] + sx[0], (y + .5) / H * sy; self.px = sx[1] / W
        self.tec, self.pan, self.esc, self.fio, self.luz = map(rgb, ink); r = np.random.default_rng(4)
        big = np.asarray(Image.fromarray((r.random((9, 13)) * 255).astype("u1")).resize((W, H), 3)) / 255 - .5; fine = r.normal(size=(H, W)) * .018
        self.c = self.tec * (1 + .22 * big[..., None] + fine[..., None]); self.m = np.zeros((H, W)); self.g = np.zeros((H, W)); self.h = .12 * (np.sin(x * 1.9) * np.sin(y * 1.9)); self.a = np.zeros((H, W))
    def put(self, d, color, metal=0.0, high=.5, glow=0.0, shade=.35, a=1.0):
        """Aplica uma forma: d < 0 e dentro. Borda macia, luz no alto e sombra em volta."""
        k = np.clip(.5 - d / self.px / 1.6, 0, 1); drop = np.clip(1 - np.abs(d) / (self.px * 7), 0, 1) * (d > 0) * .42 * (high > 0)
        self.c *= (1 - drop * a)[..., None]; round_ = np.clip(-d / (self.px * 6), 0, 1); tone = 1 - shade + shade * 1.5 * round_; self.c = self.c * (1 - k * a)[..., None] + (np.asarray(color) * tone[..., None]) * (k * a)[..., None]
        self.m = self.m * (1 - k) + metal * k; self.g = self.g * (1 - k) + glow * k; self.h = self.h * (1 - k * .8) + k * high * (1 + 2 * round_); self.a = np.maximum(self.a, np.maximum(k * a, drop * .8))
    def thread(self, d, w=.010): self.put(np.abs(d) - w, self.fio, .9, .9)
    def save(self, name, overlay=False):
        c = np.clip(self.c, 0, 1); rgba = np.dstack([c, self.a if overlay else np.ones_like(self.a)]); Image.fromarray((rgba * 255).astype("u1")).save(os.path.join(OUT, name + "_cor.png"), optimize=True)
        if overlay: return
        gy, gx = np.gradient(gaussian_filter(self.h, 1.0)); n = np.dstack([-gx * 1.5, gy * 1.5, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
        Image.fromarray(((n * .5 + .5) * 255).astype("u1")).save(os.path.join(OUT, name + "_relevo.png"), optimize=True); Image.fromarray((np.dstack([self.g, .86 - .5 * self.m, self.m]) * 255).clip(0, 255).astype("u1")).save(os.path.join(OUT, name + "_orm.png"), optimize=True)


def circ(x, y, r): return np.hypot(x, y) - r
def rhomb(x, y, a, b): return (np.abs(x) / a + np.abs(y) / b - 1) * min(a, b) * .7
def star(x, y, n, r0, r1, turn=0):
    t = np.arctan2(x, -y) + turn; k = np.pi / n; u = np.abs((t + k) % (2 * k) - k) / k; return (np.hypot(x, y) - (r1 + (r0 - r1) * (1 - u) ** 1.4)) * .6
def seg(x, y, pts):
    d = np.full(np.shape(x), 9.0)
    for (a, b), (c, e) in zip(pts, pts[1:]): vx, vy = c - a, e - b; t = np.clip(((x - a) * vx + (y - b) * vy) / (vx * vx + vy * vy + 1e-9), 0, 1); d = np.minimum(d, np.hypot(x - a - vx * t, y - b - vy * t))
    return d
def arc(f, n=18): return [f(i / n) for i in range(n + 1)]
def spiral(cx, cy, r, turns, flip=1, a0=0): return arc(lambda t: (cx + flip * r * (1 - .85 * t) * np.cos(a0 + turns * 6.283 * t), cy + r * (1 - .85 * t) * np.sin(a0 + turns * 6.283 * t)), 26)


def emblem(q, cls, cx, cy, k):
    """Simbolo bordado da classe."""
    x, y = (q.X - cx) / k, (q.Y - cy) / k; ax = np.abs(x); P = lambda d, *a, **b: q.put(d * k, *a, **b); F, G = q.fio, q.luz
    if cls in ("paladino", "sacerdote"):
        for i in range(4): P(seg(ax, y, arc(lambda t: (.34 + (.62 - .07 * i) * t, .05 + .13 * i - (.62 - .15 * i) * t + .18 * t * t))) - .060 * (1 - .6 * np.clip((ax - .34) / .6, 0, 1)), F * (.95 - .08 * i), .8, .8)
        P(star(x, y, 12, .46, .27), F, .9, 1.0); P(circ(x, y, .20), q.esc, 0, .2); P(circ(x, y, .155), G, .1, 1.1, .8)
    elif cls == "mago":
        P(np.abs(circ(x, y, .78)) - .035, F, .9, .9); P(np.abs(circ(x, y, .60)) - .018, F, .9, .7)
        for i in range(8): a = i * .7854 + .39; P(rhomb(x - .69 * np.sin(a), y - .69 * np.cos(a), .06, .06), G, .1, .9, .8)
        P(star(x, y, 4, .98, .20), F, .9, 1.0); P(rhomb(x, y, .22, .40), q.esc, 0, .2); P(rhomb(x, y, .16, .32), G, .1, 1.2, 1.0)
    elif cls == "bruxo":
        P(seg(ax, y, arc(lambda t: (.20 + .55 * np.sin(t * 2.3), -.18 - .78 * t + .25 * np.sin(t * 3)))) - .085 * (1.05 - .8 * np.clip((-y - .2) / .8, 0, 1)), F, .7, 1.0)
        face = np.maximum(circ(x, y * .82, .46), ax - .40 + .42 * np.clip(y, 0, 1)); P(face, F * .8, .5, .9); P(rhomb(ax - .17, y + .04 + (ax - .17) * .5, .15, .085), q.esc, 0, .1); P(rhomb(ax - .17, y + .04 + (ax - .17) * .5, .10, .045), G, 0, 1.0, 1.0)
        for i in range(3): P(np.maximum(np.abs(ax - .05 - .09 * i) - .030, np.abs(y - .44 + .04 * i) - .11), q.esc, 0, .1)
    elif cls == "guerreiro":
        for s in (-1, 1): w = (x * .78 - s * y * .62); v = (s * x * .62 + y * .78); P(np.maximum(np.abs(w) - .065 * np.clip((v + 1) / .3, 0, 1), np.abs(v + .1) - .85), F * .95, .9, .9); P(np.maximum(np.abs(v - .50) - .05, np.abs(w) - .24), F, .9, 1.0)
        P(star(x, y, 6, .36, .22), q.esc, 0, .4); P(circ(x, y, .15), G, .1, 1.1, .8)
    elif cls == "ladino":
        for a in (0, 2.094, 4.189): u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a); P(np.maximum(np.abs(u + .16 * np.sin(v * 2)) - .13 * np.clip((.95 + v) / .7, 0, 1), np.maximum(v, -v - .95)), F, .9, .9)
        P(circ(x, y, .22), q.esc, 0, .4); P(rhomb(x, y, .11, .17), G, .1, 1.1, .9)
    elif cls in ("cacador", "druida"):
        for i in range(5):
            a = -1.1 + .55 * i; u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a); leaf = np.hypot(u / .15, (v + .55) / .42) - 1; P(leaf * .14, (q.pan * 1.5 if cls == "druida" else F).clip(0, 1), .3 if cls == "druida" else .8, .9); P(np.maximum(np.abs(u) - .012, np.abs(v + .5) - .4), q.esc, 0, .2)
        P(circ(x, y - .02, .17), F, .9, 1.0); P(circ(x, y - .02, .11), G, .1, 1.1, .9)
    else: P(rhomb(x, y, .6, .8), F, .8, .7); P(rhomb(x, y, .47, .64), q.esc, 0, .2); P(star(x, y, 4, .42, .13), F, .8, .9)


def saia(cls):
    q = Cloth(1536, 768, (-1.15, 2.30), 1.0, INK[cls]); X, Y = q.X, q.Y; ax = np.abs(X); rich = cls != "tecido"; q.c *= (1.10 - .40 * Y)[..., None]
    cell = .46; gx = (ax - .46) % cell - cell / 2; side = ax > .36
    # gomos laterais: losango acolchoado e fio na costura
    lat = np.minimum(np.abs(((X + Y * .6) * 11) % 1 - .5), np.abs(((X - Y * .6) * 11) % 1 - .5)) / 11; q.put(np.where(side, lat - .0016, 1), q.esc, 0, -.3, 0, .1, .65)
    q.put(np.where(side, np.abs(np.abs(gx) - cell / 2) - .010, 1), q.fio * .9, .8, .7)
    # barra
    q.put(.80 - Y + .030 * np.abs(np.sin(X * np.pi / .23)), q.esc, 0, .25); q.thread(.80 - Y + .030 * np.abs(np.sin(X * np.pi / .23)), .009); q.put(np.abs(Y - .975) - .024, q.fio, .9, 1.0); q.put(np.abs(Y - .975) - .005, q.esc, 0, .1)
    bx = (X + .115) % .23 - .115
    if rich:
        d = np.minimum(seg(np.abs(bx), Y, spiral(.055, .885, .040, 1.3, 1, 2.6)), seg(np.abs(bx), Y, [(.0, .945), (.03, .925), (.055, .925)])); q.put(d - .0055, q.fio, .9, .8); q.put(rhomb(bx, Y - .862, .020, .032), q.luz, .1, 1.0, .9)
        for cx in (-.69, .69): emblem(q, cls, cx, .60, .125)
    else: q.put(rhomb(bx, Y - .89, .07, .05), q.fio, .8, .7)
    # painel da frente
    w = .175 + .085 * Y; pan = ax - w; q.put(np.maximum(pan, -1), q.pan * (1.05 - .25 * Y)[..., None], 0, .5, 0, .12); flow = np.minimum(np.abs(((X + Y) * 9) % 1 - .5), np.abs(((X - Y) * 9) % 1 - .5)) / 9; q.put(np.where(pan < -.03, flow - .0016, 1), q.esc, 0, -.3, 0, .1, .45)
    q.put(np.abs(pan) - .020, q.fio, .9, 1.1); q.put(np.abs(pan) - .004, q.esc, 0, .2); q.thread(pan + .045, .0045)
    if rich:
        for y0 in (.10, .24): q.put(np.maximum(seg(ax, Y, spiral(.085, y0, .050, 1.35, 1, 3.3)) - .0065, pan + .05), q.fio, .9, .8); q.put(rhomb(X, Y - y0, .022, .045), q.luz, .1, 1.0, .9)
        emblem(q, cls, 0, .52, .165); q.put(np.maximum(seg(ax, Y, spiral(.10, .80, .060, 1.4, 1, 3.3)) - .0070, pan + .05), q.fio, .9, .8); q.put(rhomb(X, Y - .84, .032, .070), q.luz, .1, 1.0, .9)
    else: emblem(q, cls, 0, .5, .12)
    q.put(np.maximum(.965 - Y, pan), q.fio, .9, 1.0); q.save("saia_" + cls)


def calca(cls):
    """u atravessa a frente da perna (1 = lado de fora); v vai do quadril ao pe."""
    q = Cloth(512, 1024, (0, 1.0), 2.0, INK[cls]); q.a[:] = 0; X, Y = q.X, q.Y; rich = cls in list(INK)[:8]; fade = (np.minimum(Y, 2 - Y) * 14).clip(0, 1)
    lat = np.minimum(np.abs(((X * 1.2 + Y) * 5) % 1 - .5), np.abs(((X * 1.2 - Y) * 5) % 1 - .5)) / 5; q.put(np.where(X < .70, lat - .004, 1), q.esc, 0, -.3, 0, .1, .55)
    # brocado: florzinhas nos cruzamentos, visiveis em qualquer vao das placas
    gx, gy = (X * 6) % 1 - .5, ((Y * 5 + .5 * (np.floor(X * 6) % 2)) % 1) - .5; q.put(np.where(X < .70, star(gx / 6, gy / 5, 4, .034, .011), 1), q.fio * .9, .6, .6)
    for y0 in (.84, 1.06): q.put(np.abs(Y - y0) - .052, q.pan, 0, .6, 0, .15); q.put(np.abs(np.abs(Y - y0) - .052) - .011, q.fio, .9, 1.0); q.put(rhomb((X + .07) % .14 - .07, Y - y0, .050, .034), q.fio, .8, .9); q.put(rhomb((X + .07) % .14 - .07, Y - y0, .026, .018), q.luz if rich else q.esc, .1, .9)
    st = np.abs(X - .82); q.put(st - .105, q.pan, 0, .5, 0, .15); q.thread(st - .105, .013); by = (Y + .11) % .22 - .11; q.put(rhomb(X - .82, by, .062, .085), q.fio, .8, .8); q.put(rhomb(X - .82, by, .034, .052), q.luz if rich else q.esc, .1, .9)
    q.put(np.minimum(seg(X, Y, arc(lambda t: (.14 + .52 * t, .22 + .16 * np.sin(t * 3.14)))), seg(X, Y, arc(lambda t: (.14 + .52 * t, .29 + .16 * np.sin(t * 3.14))))) - .011, q.fio, .9, .8)
    if rich: q.put(np.minimum(seg(X, Y, spiral(.24, .58, .11, 1.4, 1, 3.5)), seg(X, Y, spiral(.56, .58, .11, 1.4, -1, 3.5))) - .012, q.fio, .9, .8); emblem(q, cls, .40, .62, .17)
    else: emblem(q, cls, .40, .60, .10)
    for k in range(4): q.put(np.minimum(seg(X, Y, [(.32, 1.20 + .15 * k), (.50, 1.28 + .15 * k)]), seg(X, Y, [(.50, 1.20 + .15 * k), (.32, 1.28 + .15 * k)])) - .010, q.fio * .8, .3, .7)
    q.a *= fade; q.save("calca_" + cls, True)


def camisa(cls):
    """Metade esquerda: tronco de frente. Direita: manga (u = volta a partir de fora, v = ombro ao punho)."""
    q = Cloth(1024, 1024, (0, 2.0), 1.0, INK[cls]); q.a[:] = 0; rich = cls in list(INK)[:8]; X, Y = q.X, q.Y; x = np.abs(X - .5); T = X < .985
    lat = np.minimum(np.abs(((X + Y) * 10) % 1 - .5), np.abs(((X - Y) * 10) % 1 - .5)) / 10; q.put(np.where(T, lat - .0025, 1), q.esc, 0, -.3, 0, .1, .5)
    gx, gy = (X * 12) % 1 - .5, ((Y * 11 + .5 * (np.floor(X * 12) % 2)) % 1) - .5; q.put(star(gx / 12, gy / 11, 4, .017, .0055), q.fio * .9, .6, .6)
    neck = Y - .10 - .55 * np.clip(.20 - x, 0, 1); q.put(np.where(T, np.abs(neck) - .020, 1), q.fio, .9, .9); q.put(np.where(T, np.maximum(np.abs(x) - .055, .18 - Y), 1), q.pan, 0, .5); q.put(np.where(T, np.maximum(np.abs(x - .055) - .009, .18 - Y), 1), q.fio, .9, .8)
    a = (X - 1.0); M = X > 1.015; cut = lambda d: np.where(M, d, 1); lat2 = np.minimum(np.abs(((a * .8 + Y) * 9) % 1 - .5), np.abs(((a * .8 - Y) * 9) % 1 - .5)) / 9; q.put(cut(lat2 - .0028), q.esc, 0, -.3, 0, .1, .5)
    q.put(cut(a - .17), q.pan, 0, .5, 0, .15); q.put(cut(np.abs(a - .17) - .013), q.fio, .9, .9); by = (Y + .06) % .12 - .06; q.put(cut(rhomb(a, by, .11, .050)), q.fio, .8, .8); q.put(cut(rhomb(a, by, .062, .030)), q.luz if rich else q.esc, .1, .9)
    for y0 in (.30, .44, .93): q.put(cut(np.abs(Y - y0) - .016), q.fio, .9, 1.0); q.put(cut(np.abs(Y - y0) - .004), q.esc, 0, .2)
    if rich: q.put(cut(seg(a, (Y - .37), spiral(.36, .0, .045, 1.3)) - .008), q.fio, .9, .8); q.put(cut(seg(a, (Y - .37), spiral(.58, .0, .045, 1.3, -1)) - .008), q.fio, .9, .8)
    edge = np.where(T, np.minimum(np.minimum(X, 1 - X), np.minimum(Y, 1 - Y)) * 30, np.minimum(1, np.minimum(Y, 1 - Y) * 30 )).clip(0, 1); q.a *= edge; q.save("camisa_" + cls, True)


if __name__ == "__main__":
    want = sys.argv[1] if len(sys.argv) > 1 else ""
    for name, f, who in (("saia", saia, ("mago", "sacerdote", "bruxo", "tecido")), ("calca", calca, INK), ("camisa", camisa, INK)):
        for c in who:
            if want in name + "_" + c: f(c); print(name, c, flush=True)
