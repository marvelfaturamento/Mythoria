"""Escultura por campos de distancia, com reducao e gravacao de detalhe.

Cada peca e uma lista de volumes (material, funcao, caixa). Os volumes viram uma
malha de alta resolucao; dela sai uma malha leve que recebe cor, relevo, metal e
brilho gravados em textura.
"""
import math, os, tempfile
import bpy, bmesh
import numpy as np
from mathutils import Vector as V
from skimage.measure import marching_cubes
from kit import PALETTE, paint

A = np.array
PALETTE.update({"obsidiana": ("#41404f", .7, .42, 0), "chifre": ("#4a3a30", .0, .55, 0), "osso_velho": ("#cbb58a", 0, .62, 0),
                "lava": ("#ff6a1c", 0, .5, 1.0), "aco_forjado": ("#8c97a6", .9, .34, 0), "couro_rubro": ("#5a231c", 0, .8, 0),
                "ouro_velho": ("#c8903a", .92, .36, 0), "marfim": ("#ece2cc", .05, .5, 0), "sol": ("#ffd56b", 0, .4, 1.0),
                "nevoa": ("#9dff4a", 0, .4, 1.0), "aco_roxo": ("#6d5b96", .85, .34, 0), "gelo": ("#6fc6ff", 0, .25, 1.0), "azul_real": ("#27479a", .55, .42, 0), "casca": ("#6b5236", 0, .85, 0), "folhagem": ("#5f9a34", 0, .7, 0), "ventania": ("#4ff0d4", 0, .35, 1.0), "luar": ("#7dffae", 0, .3, 1.0), "abismo": ("#b45cff", 0, .35, 1.0), "demonio": ("#6e2233", .05, .55, 0), "couro_noite": ("#2e2630", 0, .8, 0), "pluma": ("#2f8f86", 0, .75, 0)})


def length(p): return np.sqrt((p ** 2).sum(-1))
def ball(p, c, r): return length((p - A(c)) / A(r)) * np.min(r) - np.min(r) if np.ndim(r) else length(p - A(c)) - r
def cone(p, a, b, ra, rb):
    a, b = A(a, float), A(b, float); ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return length(p - a - t[..., None] * ab) - (ra + (rb - ra) * t)
def curve(p, pts, rad, squash=None, ridges=0, depth=0.0):
    """Tubo conico por uma curva; ridges desenha aneis de chifre."""
    pts = [A(q, float) for q in pts]; best = None; acc = 0.0; total = sum(np.linalg.norm(b - a) for a, b in zip(pts, pts[1:]))
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        ab = b - a; L = np.linalg.norm(ab); t = np.clip(((p - a) @ ab) / (L * L), 0, 1); q = p - a - t[..., None] * ab
        d = length(q * A(squash) if squash else q); s = (acc + t * L) / total; r = np.interp(s, np.linspace(0, 1, len(rad)), rad)
        if ridges: r = r * (1 - depth * (np.abs((s * ridges) % 1 - .5) * 2) ** 3)
        e = d - r; best = e if best is None else smin(best, e, .004); acc += L
    return best
def box(p, c, h, r=.0):
    q = np.abs(p - A(c)) - A(h) + r; return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def mirror(p): q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q
def poly(p, pts):
    """Distancia 2D com sinal ate um contorno (x, y)."""
    pts = A(pts, float); x = p[..., 0]; y = p[..., 1]; d = np.full(x.shape, 1e9); s = np.ones(x.shape)
    for i in range(len(pts)):
        a, b = pts[i], pts[i - 1]; e = b - a; wx, wy = x - a[0], y - a[1]; t = np.clip((wx * e[0] + wy * e[1]) / (e @ e), 0, 1)
        d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2); c1, c2, c3 = y >= a[1], y < b[1], e[0] * wy > e[1] * wx
        s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)
def smooth(pts, n=6, closed=False):
    """Catmull-Rom: transforma poucos pontos numa curva macia."""
    P = [A(q, float) for q in pts]; out = []; m = len(P); last = m if closed else m - 1
    for i in range(last):
        a, b, c, d = (P[(i - 1) % m] if closed or i else P[0]), P[i], P[(i + 1) % m], (P[(i + 2) % m] if closed or i + 2 < m else P[-1])
        for k in range(n):
            t = k / n; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out if closed else out + [P[-1]]
def line2(p, pts, w):
    d = np.full(p.shape[:-1], 1e9)
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        ex, ey = bx - ax, by - ay; wx, wy = p[..., 0] - ax, p[..., 1] - ay; t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey + 1e-9), 0, 1)
        d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t))
    return d - w
def noise(p, f, seed=0):
    q = p * f; r = np.random.default_rng(seed); out = 0
    for k in range(6):
        d = r.normal(size=3); d /= np.linalg.norm(d); out = out + np.sin((q @ d) * (1 + k * .55) + r.uniform(0, 6.28) + 1.3 * np.sin((q @ np.roll(d, 1)) * .8 + k))
    return out / 6
def slab(p, outline, thick, slope, bevel=0.0, groove=None):
    """Lamina: contorno 2D, fio nas bordas e miolo com espessura."""
    d = poly(p, outline); inner = np.clip(-d * slope, 0, thick)
    if bevel: inner = np.minimum(inner, thick * (1 - .35 * np.exp(-((-d - bevel) / (bevel * .22)) ** 2)))
    if groove is not None: inner = inner - groove
    return np.maximum(d, (np.abs(p[..., 2]) - inner) * .7), inner
def spin(p, deg, axis=2):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a); i, j = [(1, 2), (2, 0), (0, 1)][axis]; q = p.copy()
    q[..., i] = p[..., i] * c + p[..., j] * s; q[..., j] = -p[..., i] * s + p[..., j] * c; return q


def skull(p, s=1.0, jaw=True):
    """Cranio de fera de frente para +Z, centrado na testa; s = escala."""
    q = mirror(p / s)
    d = ball(q, (0, .02, -.02), (.098, .092, .105)); d = smin(d, cone(q, (0, -.03, .03), (0, -.085, .125), .062, .040), .035)
    d = smin(d, cone(q, (.055, -.012, .052), (.082, -.04, -.02), .024, .020), .02); d = smin(d, cone(q, (.012, .038, .075), (.078, .052, .035), .022, .017), .018)
    d = smax(d, -ball(q, (.044, .008, .098), (.028, .023, .040)), .010); d = smax(d, -cone(q, (.012, -.062, .150), (.018, -.040, .115), .010, .013), .006)
    d = smax(d, -cone(q, (.075, -.030, .045), (.050, -.075, .060), .016, .012), .012)
    d = d + .0035 * np.clip(noise(q, 60, 3), -.4, 1) + .004 * np.exp(-(q[..., 0] / .004) ** 2) * (q[..., 1] > .03)
    for i, x in enumerate((.012, .026, .038)): d = np.minimum(d, cone(q, (x, -.100 + i * .004, .148 - i * .020), (x * 1.05, -.140 + i * .012, .152 - i * .020), .0088, .0015))
    if jaw:
        j = curve(q, smooth([(.070, -.045, -.01), (.062, -.115, .02), (.036, -.158, .085), (0, -.165, .118)], 3), [.020, .019, .017, .018])
        for i, x in enumerate((.014, .032)): j = np.minimum(j, cone(q, (x, -.150, .115 - i * .02), (x, -.118, .120 - i * .02), .008, .0015))
        d = np.minimum(d, j)
    return d * s


class Sculpt:
    def __init__(self, name, tris=2600, size=1024, res=190): self.name, self.tris, self.size, self.res, self.parts = name, tris, size, res, []
    def add(self, mat, fn, lo, hi, share=1.0, res=None): self.parts.append((mat, fn, A(lo, float), A(hi, float), share, res or self.res)); return self

    def _mesh(self, fn, lo, hi, res):
        step = (hi - lo).max() / res
        # Passada grossa: esculpe so a regiao onde existe superficie.
        big = (hi - lo).max() / 56; m = np.ceil((hi - lo) / big).astype(int) + 1
        near = np.argwhere(fn(np.stack(np.meshgrid(*[lo[i] + np.arange(m[i]) * big for i in range(3)], indexing="ij"), -1)) < big * 1.3)
        if len(near): lo, hi = np.maximum(lo, lo + near.min(0) * big - big), np.minimum(hi, lo + near.max(0) * big + big)
        n = np.ceil((hi - lo) / step).astype(int) + 1
        gx, gy, gz = [lo[i] + np.arange(n[i]) * step for i in range(3)]; vals = np.empty(n, np.float32)
        for k in range(0, n[0], 24): vals[k:k + 24] = fn(np.stack(np.meshgrid(gx[k:k + 24], gy, gz, indexing="ij"), -1))
        v, f, _, _ = marching_cubes(vals, 0.0); return v * step + lo, f[:, ::-1]

    def build(self, out):
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; highs, lows = [], []; total = 0; made = []
        for mat, fn, lo, hi, share, res in self.parts:
            try: v, f = self._mesh(fn, lo, hi, res)
            except ValueError:  # detalhe mais fino que a grade: tenta de novo mais denso
                try: v, f = self._mesh(fn, lo, hi, int(res * 1.7))
                except ValueError: print("SEM SUPERFICIE", self.name, mat, flush=True); continue
            made.append((mat, v, f, share)); a = v[f]; total += share * np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=1).sum()
        mats = {}; flat = getattr(self, "flat", False)
        for i, (mat, v, f, share) in enumerate(made):
            me = bpy.data.meshes.new("h%d" % i); me.from_pydata(v.tolist(), [], f.tolist())
            for q in me.polygons: q.use_smooth = True
            if mat not in mats: mats[mat] = paint(mat, True)
            me.materials.append(mats[mat]); ob = bpy.data.objects.new("h%d" % i, me); sc.collection.objects.link(ob); highs.append(ob)
            if share == 0: continue  # gravura fina: so entra no relevo
            low = ob.copy(); low.data = me.copy(); sc.collection.objects.link(low)
            if flat:
                bm = bmesh.new(); bm.from_mesh(low.data); bmesh.ops.delete(bm, geom=[w for w in bm.verts if w.co.z < -.006], context="VERTS"); bm.to_mesh(low.data); bm.free()
            a = v[f]; area = share * np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=1).sum()
            d = low.modifiers.new("d", "DECIMATE"); d.ratio = min(1, max(60, self.tris * area / total) / max(1, len(low.data.polygons))); bpy.context.view_layer.objects.active = low
            bpy.ops.object.select_all(action="DESELECT"); low.select_set(True); bpy.ops.object.modifier_apply(modifier="d"); lows.append(low)
        def join(obs):
            bpy.ops.object.select_all(action="DESELECT")
            for o in obs: o.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); return obs[0]
        high = join(highs); low = join(lows); low.name = self.name; me = low.data
        if flat:
            # A peca sera curvada no corpo: nenhuma aresta pode ser longa demais.
            bm = bmesh.new(); bm.from_mesh(me)
            for _ in range(3):
                long = [e for e in bm.edges if (e.verts[0].co - e.verts[1].co).length > .115]
                if not long: break
                bmesh.ops.subdivide_edges(bm, edges=long, cuts=1)
            bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.to_mesh(me); bm.free()
        bpy.ops.object.select_all(action="DESELECT"); low.select_set(True); bpy.context.view_layer.objects.active = low
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.004, area_weight=.2); bpy.ops.uv.pack_islands(margin=.004); bpy.ops.object.mode_set(mode="OBJECT")
        for q in me.polygons: q.use_smooth = True
        # Pontas e fios continuam vivos na malha leve.
        bm = bmesh.new(); bm.from_mesh(me)
        for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(75)
        bm.to_mesh(me); bm.free()
        sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.view_settings.view_transform = "Standard"; sc.world = bpy.data.worlds.new("w")
        final = bpy.data.materials.new(self.name); final.use_nodes = True; t = final.node_tree; bsdf = t.nodes["Principled BSDF"]; maps = {}
        kinds = [k for k in ("cor", "relevo", "orm", "brilho") if k != "brilho" or any(PALETTE[m][3] for m in mats)]
        def source(kind):
            for m in mats.values(): m.node_tree.links.new(m.node_tree.nodes["pbr" if kind == "relevo" else kind].outputs[0], m.node_tree.nodes["saida"].inputs[0])
        r = sc.render.bake; r.cage_extrusion = .020; r.max_ray_distance = .06; how = lambda k: "NORMAL" if k == "relevo" else "EMIT"
        # 1) pintura da propria malha leve: cobre pontas e fios finos;
        # 2) detalhe da esculpida por cima, onde o raio a encontra.
        high.hide_render = True
        for kind in kinds:
            img = bpy.data.images.new(kind, self.size, self.size)
            if kind in ("relevo", "orm"): img.colorspace_settings.name = "Non-Color"
            maps[kind] = img
            for m in mats.values():
                T = m.node_tree; n = T.nodes.get("alvo") or T.nodes.new("ShaderNodeTexImage"); n.name = "alvo"; n.image = img; T.nodes.active = n
            source(kind); sc.cycles.samples = 6 if kind == "cor" else 2; r.use_selected_to_active = False; r.use_clear = True; r.margin = 6; bpy.ops.object.bake(type=how(kind))
        high.hide_render = False; me.materials.clear(); me.materials.append(final)
        for q in me.polygons: q.material_index = 0
        for k in ("diffuse", "glossy", "transmission", "volume_scatter", "shadow"): setattr(low, "visible_" + k, False)
        high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
        for kind in kinds:
            top = bpy.data.images.new(kind + "_det", self.size, self.size, alpha=True)
            if kind in ("relevo", "orm"): top.colorspace_settings.name = "Non-Color"
            node = t.nodes.new("ShaderNodeTexImage"); node.image = top; t.nodes.active = node
            source(kind); sc.cycles.samples = 10 if kind == "cor" else 4; r.use_selected_to_active = True; r.use_clear = True; r.margin = 0; bpy.ops.object.bake(type=how(kind))
            n = self.size * self.size * 4; det = np.empty(n, np.float32); top.pixels.foreach_get(det); det = det.reshape(-1, 4)
            img = maps[kind]; under = np.empty(n, np.float32); img.pixels.foreach_get(under); under = under.reshape(-1, 4)
            # Onde o raio erra (fios e pontas) fica a pintura da malha leve. O mapa
            # de cor, feito primeiro, decide os acertos para todos os outros.
            if kind == "cor": hit = (det[:, 3] > .5) & (det[:, :3].sum(1) > .004)
            good = hit & (det[:, 2] > .58) if kind == "relevo" else hit  # raio que pegou o lado de tras
            under[good, :3] = det[good, :3]; under[:, 3] = 1; img.pixels.foreach_set(under.ravel()); img.update()
            img.filepath_raw = os.path.join(tempfile.gettempdir(), f"{self.name}_{kind}.png"); img.file_format = "PNG"; img.save(); node.image = img; maps[kind] = node
        L = t.links; L.new(maps["cor"].outputs[0], bsdf.inputs["Base Color"]); sep = t.nodes.new("ShaderNodeSeparateColor"); L.new(maps["orm"].outputs[0], sep.inputs[0])
        L.new(sep.outputs[1], bsdf.inputs["Roughness"]); L.new(sep.outputs[2], bsdf.inputs["Metallic"]); nm = t.nodes.new("ShaderNodeNormalMap"); L.new(maps["relevo"].outputs[0], nm.inputs["Color"]); L.new(nm.outputs[0], bsdf.inputs["Normal"])
        if "brilho" in maps: L.new(maps["brilho"].outputs[0], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = 1
        bpy.data.objects.remove(high); bpy.ops.object.select_all(action="DESELECT"); low.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, self.name + ".glb"), export_format="GLB", export_yup=False, use_selection=True, export_image_format="JPEG", export_jpeg_quality=88, export_animations=False)
        print("PECA %s tri=%d" % (self.name, len(me.polygons)), flush=True)
