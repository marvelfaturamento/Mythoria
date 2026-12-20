"""
MYTHORIA - gerador de bases 3D (masculino + feminino) para o Blender
Testado para Blender 3.x / 4.x

COMO USAR
1. Abra o Blender > aba "Scripting" > "Open" > escolha este arquivo > "Run Script" (Alt+P).
2. Os 12 personagens aparecem em duas fileiras: masculinos (frente) e femininos (atrás).
   Os personagens olham para -Y: aperte 1 no teclado numérico para a vista frontal.
3. Para exportar FBX/GLB automaticamente, preencha EXPORT_DIR abaixo (ex.: "C:/mythoria/").

O QUE É: malhas-base estilizadas (modificador Skin + Subdivision), proporções e
traços de cada espécie (chifres, focinho, cauda, orelhas, presas...). Servem de
base para esculpir/retopologizar, rigar (Rigify) e texturizar. Não são
réplicas fotorrealistas das imagens de referência.
"""
import bpy
import math
from mathutils import Vector

EXPORT_DIR = ""          # ex.: "C:/mythoria/"  (vazio = não exporta)
EXPORT_FORMAT = "FBX"    # "FBX" ou "GLB"
SPACING = 2.2

# ----------------------------------------------------------------------------
# ESPÉCIES
# h=altura(m) bulk=massa muscular legs=proporção das pernas
# ears: pointy | fox | wolf | cat | bull | fin | none
# horns: ram | bull | none     snout: (comprimento, largura) ou None
# ----------------------------------------------------------------------------
SPECIES = {
    "anao":      dict(h=1.40, bulk=1.50, legs=0.62, color=(0.78, 0.52, 0.40), beard=True,
                      ears="none", hair=(0.55, 0.22, 0.08)),
    "orc":       dict(h=2.10, bulk=1.50, legs=1.05, color=(0.45, 0.50, 0.17), tusks=True,
                      ears="pointy"),
    "lupareo":   dict(h=1.95, bulk=0.95, legs=1.08, color=(0.38, 0.38, 0.40), snout=(0.20, 0.06),
                      ears="wolf", tail=(0.55, 0.07, 0.6), claws=True),
    "dragonide": dict(h=1.90, bulk=1.05, legs=1.05, color=(0.65, 0.30, 0.10), snout=(0.12, 0.05),
                      ears="none", horns="ram", tail=(0.95, 0.075, 0.0), spikes=True,
                      extra=(0.20, 0.17, 0.12)),
    "kitsune":   dict(h=1.75, bulk=0.80, legs=1.10, color=(0.85, 0.40, 0.10), snout=(0.14, 0.04),
                      ears="fox", tail=(0.75, 0.07, 1.4), extra=(0.95, 0.88, 0.75)),
    "minotauro": dict(h=2.20, bulk=1.65, legs=1.00, color=(0.30, 0.14, 0.08), snout=(0.17, 0.07),
                      ears="bull", horns="bull", tail=(0.45, 0.025, 0.4), extra=(0.85, 0.80, 0.65)),
    "driade":    dict(h=1.90, bulk=0.80, legs=1.08, color=(0.36, 0.26, 0.15), crown=True,
                      ears="pointy", extra=(0.20, 0.50, 0.12)),
    "golem":     dict(h=2.35, bulk=1.75, legs=1.00, color=(0.42, 0.43, 0.46), ears="none",
                      rough=0.95),
    "vampiro":   dict(h=1.88, bulk=0.75, legs=1.12, color=(0.82, 0.76, 0.78), ears="pointy",
                      hair=(0.06, 0.04, 0.05)),
    "corvo":     dict(h=1.90, bulk=1.00, legs=1.15, color=(0.05, 0.05, 0.14), beak=True,
                      ears="none", claws=True),
    "felino":    dict(h=1.85, bulk=0.95, legs=1.10, color=(0.80, 0.55, 0.22), snout=(0.09, 0.05),
                      ears="cat", tail=(0.85, 0.035, 0.2), claws=True),
    "atlante":   dict(h=1.88, bulk=0.95, legs=1.10, color=(0.12, 0.55, 0.50), ears="fin",
                      hair=(0.05, 0.25, 0.30)),
}

# ----------------------------------------------------------------------------
# UTILIDADES
# ----------------------------------------------------------------------------
def make_mat(name, color, rough=0.6):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1)
    bsdf.inputs["Roughness"].default_value = rough
    return m


def finish(obj, root, mat):
    obj.parent = root
    if mat:
        obj.data.materials.append(mat)
    return obj


def sphere(loc, scale, root, mat, name="part"):
    bpy.ops.mesh.primitive_uv_sphere_add(location=loc, segments=24, ring_count=12)
    o = bpy.context.active_object
    o.scale = scale
    o.name = name
    bpy.ops.object.shade_smooth()
    return finish(o, root, mat)


def cone_between(a, b, r1, r2, root, mat, name="part"):
    a, b = Vector(a), Vector(b)
    d = b - a
    length = d.length
    bpy.ops.mesh.primitive_cone_add(location=(a + b) / 2, vertices=16,
                                    radius1=r1, radius2=r2, depth=1)
    o = bpy.context.active_object
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    o.scale = (1, 1, length)
    o.name = name
    bpy.ops.object.shade_smooth()
    return finish(o, root, mat)


def mirror(p):
    return (-p[0], p[1], p[2])


# ----------------------------------------------------------------------------
# CONSTRUÇÃO DO PERSONAGEM
# ----------------------------------------------------------------------------
def build(key, sp, fem, offset):
    sex = "F" if fem else "M"
    bpy.ops.object.empty_add(type='PLAIN_AXES', location=offset)
    root = bpy.context.active_object
    root.name = f"{key}_{sex}"

    legs = sp.get("legs", 1.0)
    dz = 0.92 * (legs - 1.0)                      # ajuste de altura do tronco
    b = sp.get("bulk", 1.0) * (0.85 if fem else 1.0)
    s = sp["h"] * (0.93 if fem else 1.0) / (1.8 + dz)
    root.scale = (s, s, s)

    sw = 0.20 * (0.82 if fem else 1.0) * (1 + 0.15 * (b - 1))     # largura ombros
    hw = 0.10 * (1.22 if fem else 1.0)                            # largura quadril
    waist = 0.14 * (0.80 if fem else 1.0) * (0.6 + 0.4 * b)
    bust = 1.18 if fem else 1.0

    V = []   # (nome, posição, (rx, ry))
    E = []   # (nome_a, nome_b)

    def v(n, p, r):
        V.append((n, p, r))

    def e(a, c):
        E.append((a, c))

    pz = 0.92 + dz
    v("pelvis", (0, 0, pz), (0.15 * (1.1 if fem else 1) * (0.7 + 0.3 * b), 0.11))
    v("spine", (0, 0, 1.12 + dz), (waist, 0.10))
    v("chest", (0, 0, 1.35 + dz), (0.17 * (0.6 + 0.4 * b), 0.12 * bust))
    v("neck", (0, 0, 1.55 + dz), (0.06 * b ** 0.5, 0.06 * b ** 0.5))
    v("head", (0, 0, 1.68 + dz), (0.095, 0.105))
    e("pelvis", "spine"); e("spine", "chest"); e("chest", "neck"); e("neck", "head")

    for side, sg in (("L", 1), ("R", -1)):
        v("sh" + side, (sg * sw, 0, 1.46 + dz), (0.07 * b, 0.07 * b))
        v("el" + side, (sg * (sw + 0.19), 0, 1.18 + dz), (0.05 * b, 0.05 * b))
        v("wr" + side, (sg * (sw + 0.32), 0, 0.96 + dz), (0.035 * b ** .5, 0.035 * b ** .5))
        v("hd" + side, (sg * (sw + 0.36), 0, 0.82 + dz), (0.045, 0.022))
        v("hip" + side, (sg * hw, 0, pz - 0.02), (0.085 * b ** .7, 0.085 * b ** .7))
        v("kn" + side, (sg * 0.11, -0.005, (pz - 0.02) * 0.55), (0.065 * b ** .6, 0.065 * b ** .6))
        v("ank" + side, (sg * 0.11, 0, 0.08), (0.04 * b ** .4, 0.04 * b ** .4))
        v("toe" + side, (sg * 0.11, -0.14, 0.03), (0.04, 0.03))
        e("chest", "sh" + side); e("sh" + side, "el" + side)
        e("el" + side, "wr" + side); e("wr" + side, "hd" + side)
        e("pelvis", "hip" + side); e("hip" + side, "kn" + side)
        e("kn" + side, "ank" + side); e("ank" + side, "toe" + side)

    # cauda
    tail = sp.get("tail")
    if tail:
        L, th, tuft = tail
        n = 6
        prev = "pelvis"
        for i in range(1, n + 1):
            t = i / n
            name = f"t{i}"
            p = (0, 0.08 + L * t, pz - 0.12 - 0.25 * L * t + 0.2 * L * t * t)
            rad = th * (1 - 0.7 * t) * (1 + tuft * math.sin(math.pi * t))
            v(name, p, (rad, rad))
            e(prev, name)
            prev = name
    if sp.get("spikes") and not tail:
        pass

    # malha + skin
    idx = {n: i for i, (n, _, _) in enumerate(V)}
    mesh = bpy.data.meshes.new(f"{key}_{sex}_mesh")
    mesh.from_pydata([p for _, p, _ in V], [(idx[a], idx[c]) for a, c in E], [])
    mesh.update()
    body = bpy.data.objects.new(f"{key}_{sex}_corpo", mesh)
    bpy.context.collection.objects.link(body)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.modifier_add(type='SKIN')
    for i, (_, _, r) in enumerate(V):
        mesh.skin_vertices[0].data[i].radius = r
    mesh.skin_vertices[0].data[0].use_root = True
    body.modifiers["Skin"].branch_smoothing = 0.6
    sub = body.modifiers.new("Subdivision", 'SUBSURF')
    sub.levels = 2
    sub.render_levels = 2
    bpy.ops.object.shade_smooth()

    skin_mat = make_mat(f"{key}_pele", sp["color"], sp.get("rough", 0.6))
    finish(body, root, skin_mat)

    # ---------- detalhes ----------
    hz = 1.68 + dz
    extra_col = sp.get("extra", (0.85, 0.80, 0.70))
    extra_mat = make_mat(f"{key}_extra", extra_col, 0.5)
    dark_mat = make_mat(f"{key}_escuro", (0.03, 0.03, 0.03), 0.4)

    # focinho
    if sp.get("snout"):
        ln, wd = sp["snout"]
        sphere((0, -0.09 - ln * 0.5, hz - 0.025), (wd, ln * 0.9, wd * 0.8), root, skin_mat, "focinho")
        sphere((0, -0.09 - ln * 1.35, hz - 0.015), (0.018, 0.018, 0.014), root, dark_mat, "nariz")

    # bico
    if sp.get("beak"):
        cone_between((0, -0.08, hz - 0.01), (0, -0.28, hz - 0.045), 0.05, 0.006, root, dark_mat, "bico")

    # orelhas
    ears = sp.get("ears", "none")
    for sg in (1, -1):
        if ears == "pointy":
            cone_between((sg * 0.09, 0.01, hz), (sg * 0.20, 0.03, hz + 0.09), 0.025, 0.004, root, skin_mat, "orelha")
        elif ears == "fox":
            cone_between((sg * 0.055, 0.02, hz + 0.07), (sg * 0.10, 0.04, hz + 0.30), 0.05, 0.006, root, skin_mat, "orelha")
        elif ears == "wolf":
            cone_between((sg * 0.06, 0.02, hz + 0.07), (sg * 0.09, 0.03, hz + 0.24), 0.045, 0.008, root, skin_mat, "orelha")
        elif ears == "cat":
            cone_between((sg * 0.06, 0.01, hz + 0.07), (sg * 0.08, 0.01, hz + 0.15), 0.05, 0.03, root, skin_mat, "orelha")
        elif ears == "bull":
            cone_between((sg * 0.09, 0.02, hz + 0.02), (sg * 0.21, 0.04, hz + 0.045), 0.03, 0.012, root, skin_mat, "orelha")
        elif ears == "fin":
            cone_between((sg * 0.09, 0.02, hz + 0.0), (sg * 0.20, 0.05, hz + 0.07), 0.035, 0.004, root, extra_mat if False else skin_mat, "nadadeira")

    # chifres
    horns = sp.get("horns", "none")
    for sg in (1, -1):
        if horns == "ram":
            pts = [(0.07, 0.00, hz + 0.08), (0.12, 0.08, hz + 0.18), (0.10, 0.18, hz + 0.20), (0.07, 0.24, hz + 0.14)]
            rr = [0.03, 0.024, 0.016, 0.004]
        elif horns == "bull":
            pts = [(0.09, 0.0, hz + 0.04), (0.22, 0.0, hz + 0.07), (0.30, -0.04, hz + 0.18), (0.28, -0.10, hz + 0.32)]
            rr = [0.035, 0.028, 0.02, 0.004]
        else:
            continue
        for i in range(len(pts) - 1):
            a = (sg * pts[i][0], pts[i][1], pts[i][2])
            c = (sg * pts[i + 1][0], pts[i + 1][1], pts[i + 1][2])
            cone_between(a, c, rr[i], rr[i + 1], root, extra_mat, "chifre")

    # presas
    if sp.get("tusks"):
        for sg in (1, -1):
            cone_between((sg * 0.035, -0.10, hz - 0.075), (sg * 0.04, -0.12, hz + 0.01), 0.012, 0.003, root, extra_mat, "presa")

    # barba e tranças (anão)
    if sp.get("beard"):
        hair_mat = make_mat(f"{key}_cabelo", sp["hair"], 0.8)
        sphere((0, -0.07, hz - 0.12), (0.10, 0.08, 0.17), root, hair_mat, "barba")
        sphere((0, 0.0, hz + 0.03), (0.105, 0.11, 0.07), root, hair_mat, "cabelo")
        for sg in (1, -1):
            cone_between((sg * 0.04, -0.12, hz - 0.20), (sg * 0.045, -0.13, hz - 0.45), 0.035, 0.012, root, hair_mat, "trança")

    # cabelo simples
    elif sp.get("hair"):
        hair_mat = make_mat(f"{key}_cabelo", sp["hair"], 0.7)
        sphere((0, 0.015, hz + 0.045), (0.105, 0.115, 0.08), root, hair_mat, "cabelo")
        if fem:
            sphere((0, 0.10, hz - 0.10), (0.09, 0.05, 0.19), root, hair_mat, "cabelo_longo")

    # coroa de folhas (dríade)
    if sp.get("crown"):
        leaf = make_mat(f"{key}_folha", sp["extra"], 0.5)
        for k in range(8):
            ang = k * math.pi / 4
            x, y = 0.07 * math.cos(ang), 0.07 * math.sin(ang)
            cone_between((x, y, hz + 0.08), (x * 2.0, y * 2.0, hz + 0.20), 0.035, 0.004, root, leaf, "folha")
        for sg in (1, -1):
            for k in range(3):
                cone_between((sg * (sw + 0.02 + 0.04 * k), 0, 1.50 + dz),
                             (sg * (sw + 0.10 + 0.05 * k), -0.04, 1.58 + dz), 0.03, 0.004, root, leaf, "folha_ombro")

    # espinhos nas costas (dragonide)
    if sp.get("spikes"):
        for k in range(6):
            z = 1.50 + dz - k * 0.10
            cone_between((0, 0.10, z), (0, 0.18, z + 0.07), 0.025, 0.004, root, extra_mat, "espinho")

    # garras
    if sp.get("claws"):
        for sg in (1, -1):
            hx = sg * (sw + 0.36)
            for k in (-1, 0, 1):
                cone_between((hx + k * 0.02, -0.02, 0.80 + dz), (hx + k * 0.025, -0.06, 0.74 + dz), 0.008, 0.001, root, dark_mat, "garra")
            for k in (-1, 0, 1):
                cone_between((sg * 0.11 + k * 0.025, -0.17, 0.03), (sg * 0.11 + k * 0.028, -0.21, 0.015), 0.008, 0.001, root, dark_mat, "garra_pe")

    # nadadeiras nas mãos/pés (atlante)
    if key == "atlante":
        fin_mat = make_mat("atlante_membrana", (0.75, 0.55, 0.55), 0.4)
        for sg in (1, -1):
            sphere((sg * (sw + 0.40), 0, 0.77 + dz), (0.012, 0.07, 0.06), root, fin_mat, "membrana_mao")
            sphere((sg * 0.11, -0.19, 0.02), (0.06, 0.09, 0.01), root, fin_mat, "membrana_pe")

    # cascos (minotauro)
    if key == "minotauro":
        for sg in (1, -1):
            sphere((sg * 0.11, -0.05, 0.03), (0.06, 0.10, 0.04), root, dark_mat, "casco")

    return root


# ----------------------------------------------------------------------------
# EXECUÇÃO
# ----------------------------------------------------------------------------
def export(root):
    if not EXPORT_DIR:
        return
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for c in root.children_recursive:
        c.select_set(True)
    bpy.context.view_layer.objects.active = root
    path = EXPORT_DIR.rstrip("/\\") + "/" + root.name
    if EXPORT_FORMAT == "GLB":
        bpy.ops.export_scene.gltf(filepath=path + ".glb", use_selection=True, export_format='GLB')
    else:
        bpy.ops.export_scene.fbx(filepath=path + ".fbx", use_selection=True)


def main():
    for i, (key, sp) in enumerate(SPECIES.items()):
        for fem in (False, True):
            root = build(key, sp, fem, (i * SPACING, 3.0 if fem else 0.0, 0))
            export(root)
    bpy.ops.object.select_all(action='DESELECT')
    print("Mythoria: 24 personagens criados.")


main()
