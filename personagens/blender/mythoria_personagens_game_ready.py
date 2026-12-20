"""
MYTHORIA v2 - personagens PRONTOS PARA JOGO (masculino + feminino) no Blender
Blender 3.x / 4.x

Cada personagem sai como:
  - UMA malha unica (corpo + chifres, orelhas, garras etc. fundidos), low/mid-poly
  - UV desdobrada (Smart UV Project)
  - materiais separados (pele, chifre, cabelo...)
  - esqueleto (armature) com ossos nomeados + pesos de vertice automaticos
  - pernas digitigradas (lobo, dragao, kitsune, minotauro, corvo, felino)
  - ossos de cauda quando a especie tem cauda
  - animacao "Idle" (respiracao + balanco da cauda), em loop
  - exportacao FBX / GLB pronta para Unity, Unreal ou Godot

COMO USAR
1. Blender > aba Scripting > Open > este arquivo > Run Script (Alt+P). Leva de 10 a 60 s.
2. Masculinos na fileira da frente, femininos atras. Personagens olham para -Y
   (tecla 1 do numpad = vista frontal).
3. Para exportar, preencha EXPORT_DIR (ex.: "C:/mythoria/export") e rode de novo.

Nomes dos ossos: Hips, Spine, Chest, Neck, Head, Shoulder.L, UpperArm.L, LowerArm.L,
Hand.L, UpperLeg.L, LowerLeg.L, Foot.L, Toes.L, Tail.001... (R para o lado direito).
"""
import bpy
import math
from mathutils import Vector

# ------------------------------- CONFIGURACAO --------------------------------
EXPORT_DIR = ""          # pasta de saida; vazio = nao exporta
EXPORT_FORMAT = "FBX"    # "FBX", "GLB" ou "BOTH"
SAVE_BLEND = ""          # ex.: "C:/mythoria/mythoria.blend"; vazio = nao salva
SUBDIV = 2               # suavidade do corpo antes da reducao
TARGET_TRIS = 10000      # triangulos do corpo (acessorios somam um pouco)
ADD_IDLE = True          # cria a animacao Idle
SPACING = 2.4

# ---------------------------------- ESPECIES ----------------------------------
# ears: pointy|fox|wolf|cat|bull|fin|none   horns: ram|bull|none
# snout=(comprimento, largura)  tail=(comprimento, espessura, tufo)
# digi=True -> perna digitigrada (pata de animal)   shin<1 -> canela mais fina
SPECIES = {
    "anao":      dict(h=1.40, bulk=1.50, legs=0.62, color=(0.78, 0.52, 0.40), beard=True,
                      ears="none", hair=(0.55, 0.22, 0.08)),
    "orc":       dict(h=2.10, bulk=1.50, legs=1.05, color=(0.45, 0.50, 0.17), tusks=True,
                      ears="pointy"),
    "lupareo":   dict(h=1.95, bulk=0.95, legs=1.08, color=(0.38, 0.38, 0.40), snout=(0.20, 0.06),
                      ears="wolf", tail=(0.55, 0.07, 0.6), claws=True, digi=True),
    "dragonide": dict(h=1.90, bulk=1.05, legs=1.05, color=(0.65, 0.30, 0.10), snout=(0.12, 0.05),
                      ears="none", horns="ram", tail=(0.95, 0.075, 0.0), spikes=True,
                      extra=(0.20, 0.17, 0.12), digi=True, claws=True),
    "kitsune":   dict(h=1.75, bulk=0.80, legs=1.10, color=(0.85, 0.40, 0.10), snout=(0.14, 0.04),
                      ears="fox", tail=(0.75, 0.07, 1.4), extra=(0.95, 0.88, 0.75), digi=True),
    "minotauro": dict(h=2.20, bulk=1.65, legs=1.00, color=(0.30, 0.14, 0.08), snout=(0.17, 0.07),
                      ears="bull", horns="bull", tail=(0.45, 0.025, 0.4), extra=(0.85, 0.80, 0.65),
                      digi=True, hooves=True),
    "driade":    dict(h=1.90, bulk=0.80, legs=1.08, color=(0.36, 0.26, 0.15), crown=True,
                      ears="pointy", extra=(0.20, 0.50, 0.12)),
    "golem":     dict(h=2.35, bulk=1.75, legs=1.00, color=(0.42, 0.43, 0.46), ears="none",
                      rough=0.95),
    "vampiro":   dict(h=1.88, bulk=0.75, legs=1.12, color=(0.82, 0.76, 0.78), ears="pointy",
                      hair=(0.06, 0.04, 0.05)),
    "corvo":     dict(h=1.90, bulk=1.00, legs=1.15, color=(0.05, 0.05, 0.14), beak=True,
                      ears="none", claws=True, digi=True, shin=0.55),
    "felino":    dict(h=1.85, bulk=0.95, legs=1.10, color=(0.80, 0.55, 0.22), snout=(0.09, 0.05),
                      ears="cat", tail=(0.85, 0.035, 0.2), claws=True, digi=True),
    "atlante":   dict(h=1.88, bulk=0.95, legs=1.10, color=(0.12, 0.55, 0.50), ears="fin",
                      hair=(0.05, 0.25, 0.30)),
}

PARTS = []   # (objeto, grupo/osso) dos acessorios do personagem atual


# ---------------------------------- UTILIDADES ---------------------------------
def make_mat(name, color, rough=0.6):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1)
    bsdf.inputs["Roughness"].default_value = rough
    return m


def _reg(o, grp, mat, name):
    o.name = name
    o.data.materials.append(mat)
    PARTS.append((o, grp))
    return o


def sphere(loc, scale, mat, grp, name="parte"):
    bpy.ops.mesh.primitive_uv_sphere_add(location=loc, segments=16, ring_count=8)
    o = bpy.context.active_object
    o.scale = scale
    return _reg(o, grp, mat, name)


def cone_between(a, b, r1, r2, mat, grp, name="parte"):
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(location=(a + b) / 2, vertices=12,
                                    radius1=r1, radius2=r2, depth=1)
    o = bpy.context.active_object
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    o.scale = (1, 1, d.length)
    return _reg(o, grp, mat, name)


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def set_active(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)


# ------------------------------ CORPO (Skin modifier) --------------------------
def build_skeleton_data(sp, fem):
    """Devolve (V, E, P, info) em coordenadas locais sem escala."""
    legs = sp.get("legs", 1.0)
    dz = 0.92 * (legs - 1.0)
    b = sp.get("bulk", 1.0) * (0.85 if fem else 1.0)
    sw = 0.20 * (0.82 if fem else 1.0) * (1 + 0.15 * (b - 1))
    hw = 0.10 * (1.22 if fem else 1.0)
    waist = 0.14 * (0.80 if fem else 1.0) * (0.6 + 0.4 * b)
    bust = 1.18 if fem else 1.0
    pz = 0.92 + dz

    V, E = [], []

    def v(n, p, r):
        V.append((n, p, r))

    def e(a, c):
        E.append((a, c))

    v("pelvis", (0, 0, pz), (0.15 * (1.1 if fem else 1) * (0.7 + 0.3 * b), 0.11))
    v("spine", (0, 0, 1.12 + dz), (waist, 0.10))
    v("chest", (0, 0, 1.35 + dz), (0.17 * (0.6 + 0.4 * b), 0.12 * bust))
    v("neck", (0, 0, 1.55 + dz), (0.06 * b ** 0.5, 0.06 * b ** 0.5))
    v("head", (0, 0, 1.68 + dz), (0.095, 0.105))
    e("pelvis", "spine"); e("spine", "chest"); e("chest", "neck"); e("neck", "head")

    digi = sp.get("digi", False)
    shin = sp.get("shin", 1.0)
    hipz = pz - 0.02
    for S, sg in (("L", 1), ("R", -1)):
        v("sh" + S, (sg * sw, 0, 1.46 + dz), (0.07 * b, 0.07 * b))
        v("el" + S, (sg * (sw + 0.19), 0, 1.18 + dz), (0.05 * b, 0.05 * b))
        v("wr" + S, (sg * (sw + 0.32), 0, 0.96 + dz), (0.035 * b ** .5, 0.035 * b ** .5))
        v("hd" + S, (sg * (sw + 0.36), 0, 0.82 + dz), (0.045, 0.022))
        v("hip" + S, (sg * hw, 0, hipz), (0.085 * b ** .7, 0.085 * b ** .7))
        e("chest", "sh" + S); e("sh" + S, "el" + S)
        e("el" + S, "wr" + S); e("wr" + S, "hd" + S)
        e("pelvis", "hip" + S)
        if digi:
            v("kn" + S, (sg * 0.11, -0.07, hipz * 0.62), (0.065 * b ** .6, 0.065 * b ** .6))
            v("ank" + S, (sg * 0.11, 0.09, hipz * 0.34),
              (0.042 * b ** .4 * shin, 0.042 * b ** .4 * shin))
            v("ball" + S, (sg * 0.11, -0.08, 0.045), (0.035 * shin, 0.035 * shin))
            v("toe" + S, (sg * 0.11, -0.15, 0.025), (0.035, 0.03))
            e("hip" + S, "kn" + S); e("kn" + S, "ank" + S)
            e("ank" + S, "ball" + S); e("ball" + S, "toe" + S)
        else:
            v("kn" + S, (sg * 0.11, -0.005, hipz * 0.55), (0.065 * b ** .6, 0.065 * b ** .6))
            v("ank" + S, (sg * 0.11, 0, 0.08), (0.04 * b ** .4, 0.04 * b ** .4))
            v("toe" + S, (sg * 0.11, -0.14, 0.03), (0.04, 0.03))
            e("hip" + S, "kn" + S); e("kn" + S, "ank" + S); e("ank" + S, "toe" + S)

    tail_names = []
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
            tail_names.append(name)

    P = {n: Vector(p) for n, p, _ in V}
    info = dict(dz=dz, sw=sw, b=b, pz=pz, tail=tail_names, digi=digi)
    return V, E, P, info


def make_body(key, sex, V, E, mat):
    idx = {n: i for i, (n, _, _) in enumerate(V)}
    mesh = bpy.data.meshes.new(f"{key}_{sex}_mesh")
    mesh.from_pydata([p for _, p, _ in V], [(idx[a], idx[c]) for a, c in E], [])
    mesh.update()
    body = bpy.data.objects.new(f"Mythoria_{key}_{sex}_Mesh", mesh)
    bpy.context.collection.objects.link(body)
    set_active(body)
    bpy.ops.object.modifier_add(type='SKIN')
    for i, (_, _, r) in enumerate(V):
        mesh.skin_vertices[0].data[i].radius = r
    mesh.skin_vertices[0].data[0].use_root = True
    body.modifiers["Skin"].branch_smoothing = 0.6
    sub = body.modifiers.new("Subdivision", 'SUBSURF')
    sub.levels = SUBDIV
    sub.render_levels = SUBDIV
    bpy.ops.object.modifier_apply(modifier="Skin")
    bpy.ops.object.modifier_apply(modifier="Subdivision")
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    if tris > TARGET_TRIS:
        d = body.modifiers.new("Decimate", 'DECIMATE')
        d.ratio = TARGET_TRIS / tris
        bpy.ops.object.modifier_apply(modifier="Decimate")
    body.data.materials.append(mat)
    return body


# ------------------------------------ ESQUELETO --------------------------------
def make_bones(P, info):
    bones = []

    def bone(n, h, t, par=None):
        bones.append((n, Vector(h), Vector(t), par))

    bone("Hips", P["pelvis"], P["spine"])
    bone("Spine", P["spine"], P["chest"], "Hips")
    bone("Chest", P["chest"], P["neck"], "Spine")
    bone("Neck", P["neck"], P["head"], "Chest")
    bone("Head", P["head"], P["head"] + Vector((0, 0, 0.16)), "Neck")
    for S in ("L", "R"):
        bone("Shoulder." + S, P["chest"], P["sh" + S], "Chest")
        bone("UpperArm." + S, P["sh" + S], P["el" + S], "Shoulder." + S)
        bone("LowerArm." + S, P["el" + S], P["wr" + S], "UpperArm." + S)
        bone("Hand." + S, P["wr" + S], P["hd" + S], "LowerArm." + S)
        bone("UpperLeg." + S, P["hip" + S], P["kn" + S], "Hips")
        bone("LowerLeg." + S, P["kn" + S], P["ank" + S], "UpperLeg." + S)
        ball = P["ball" + S] if info["digi"] else (P["ank" + S] + P["toe" + S]) / 2
        bone("Foot." + S, P["ank" + S], ball, "LowerLeg." + S)
        bone("Toes." + S, ball, P["toe" + S], "Foot." + S)
    prev, ppos = "Hips", P["pelvis"]
    for i, tn in enumerate(info["tail"], 1):
        name = f"Tail.{i:03d}"
        bone(name, ppos, P[tn], prev)
        prev, ppos = name, P[tn]
    return bones


def make_armature(name, bones):
    data = bpy.data.armatures.new(name)
    arm = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(arm)
    set_active(arm)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = {}
    for n, h, t, par in bones:
        b = data.edit_bones.new(n)
        b.head = h
        b.tail = t
        if par:
            b.parent = eb[par]
            b.use_connect = (h - eb[par].tail).length < 1e-5
        eb[n] = b
    bpy.ops.object.mode_set(mode='OBJECT')
    return arm


def weight_body(body, bones):
    for n, _, _, _ in bones:
        body.vertex_groups.new(name=n)
    groups = {n: body.vertex_groups[n] for n, _, _, _ in bones}
    for vtx in body.data.vertices:
        p = vtx.co
        cand = []
        for n, h, t, _ in bones:
            if n.endswith(".L") and p.x < -0.03:
                continue
            if n.endswith(".R") and p.x > 0.03:
                continue
            cand.append((seg_dist(p, h, t), n))
        cand.sort()
        top = cand[:3]
        ws = [1.0 / (d + 0.01) ** 3 for d, _ in top]
        tot = sum(ws)
        for (d, n), w in zip(top, ws):
            if w / tot > 0.03:
                groups[n].add([vtx.index], w / tot, 'REPLACE')


def weight_parts():
    for o, grp in PARTS:
        vg = o.vertex_groups.new(name=grp)
        vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')


# ------------------------------------ ACESSORIOS -------------------------------
def build_extras(key, sp, fem, info, skin_mat):
    dz, sw = info["dz"], info["sw"]
    hz = 1.68 + dz
    extra_mat = make_mat(f"M_{key}_extra", sp.get("extra", (0.85, 0.80, 0.70)), 0.5)
    dark_mat = make_mat(f"M_{key}_escuro", (0.03, 0.03, 0.03), 0.4)

    if sp.get("snout"):
        ln, wd = sp["snout"]
        sphere((0, -0.09 - ln * 0.5, hz - 0.025), (wd, ln * 0.9, wd * 0.8), skin_mat, "Head", "focinho")
        sphere((0, -0.09 - ln * 1.35, hz - 0.015), (0.018, 0.018, 0.014), dark_mat, "Head", "nariz")
    if sp.get("beak"):
        cone_between((0, -0.08, hz - 0.01), (0, -0.28, hz - 0.045), 0.05, 0.006, dark_mat, "Head", "bico")

    ears = sp.get("ears", "none")
    for sg in (1, -1):
        if ears == "pointy":
            cone_between((sg * 0.09, 0.01, hz), (sg * 0.20, 0.03, hz + 0.09), 0.025, 0.004, skin_mat, "Head", "orelha")
        elif ears == "fox":
            cone_between((sg * 0.055, 0.02, hz + 0.07), (sg * 0.10, 0.04, hz + 0.30), 0.05, 0.006, skin_mat, "Head", "orelha")
        elif ears == "wolf":
            cone_between((sg * 0.06, 0.02, hz + 0.07), (sg * 0.09, 0.03, hz + 0.24), 0.045, 0.008, skin_mat, "Head", "orelha")
        elif ears == "cat":
            cone_between((sg * 0.06, 0.01, hz + 0.07), (sg * 0.08, 0.01, hz + 0.15), 0.05, 0.03, skin_mat, "Head", "orelha")
        elif ears == "bull":
            cone_between((sg * 0.09, 0.02, hz + 0.02), (sg * 0.21, 0.04, hz + 0.045), 0.03, 0.012, skin_mat, "Head", "orelha")
        elif ears == "fin":
            cone_between((sg * 0.09, 0.02, hz), (sg * 0.20, 0.05, hz + 0.07), 0.035, 0.004, skin_mat, "Head", "nadadeira")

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
            cone_between(a, c, rr[i], rr[i + 1], extra_mat, "Head", "chifre")

    if sp.get("tusks"):
        for sg in (1, -1):
            cone_between((sg * 0.035, -0.10, hz - 0.075), (sg * 0.04, -0.12, hz + 0.01), 0.012, 0.003, extra_mat, "Head", "presa")

    if sp.get("beard"):
        hair_mat = make_mat(f"M_{key}_cabelo", sp["hair"], 0.8)
        sphere((0, -0.07, hz - 0.12), (0.10, 0.08, 0.17), hair_mat, "Head", "barba")
        sphere((0, 0.0, hz + 0.03), (0.105, 0.11, 0.07), hair_mat, "Head", "cabelo")
        for sg in (1, -1):
            cone_between((sg * 0.04, -0.12, hz - 0.20), (sg * 0.045, -0.13, hz - 0.45), 0.035, 0.012, hair_mat, "Head", "tranca")
    elif sp.get("hair"):
        hair_mat = make_mat(f"M_{key}_cabelo", sp["hair"], 0.7)
        sphere((0, 0.015, hz + 0.045), (0.105, 0.115, 0.08), hair_mat, "Head", "cabelo")
        if fem:
            sphere((0, 0.10, hz - 0.10), (0.09, 0.05, 0.19), hair_mat, "Head", "cabelo_longo")

    if sp.get("crown"):
        leaf = make_mat(f"M_{key}_folha", sp["extra"], 0.5)
        for k in range(8):
            ang = k * math.pi / 4
            x, y = 0.07 * math.cos(ang), 0.07 * math.sin(ang)
            cone_between((x, y, hz + 0.08), (x * 2.0, y * 2.0, hz + 0.20), 0.035, 0.004, leaf, "Head", "folha")
        for sg in (1, -1):
            for k in range(3):
                cone_between((sg * (sw + 0.02 + 0.04 * k), 0, 1.50 + dz),
                             (sg * (sw + 0.10 + 0.05 * k), -0.04, 1.58 + dz), 0.03, 0.004, leaf, "Chest", "folha_ombro")

    if sp.get("spikes"):
        for k in range(6):
            z = 1.50 + dz - k * 0.10
            cone_between((0, 0.10, z), (0, 0.18, z + 0.07), 0.025, 0.004, extra_mat,
                         "Chest" if k < 3 else "Spine", "espinho")

    for S, sg in (("L", 1), ("R", -1)):
        if sp.get("claws"):
            hx = sg * (sw + 0.36)
            for k in (-1, 0, 1):
                cone_between((hx + k * 0.02, -0.02, 0.80 + dz), (hx + k * 0.025, -0.06, 0.74 + dz),
                             0.008, 0.001, dark_mat, "Hand." + S, "garra")
                cone_between((sg * 0.11 + k * 0.025, -0.17, 0.03), (sg * 0.11 + k * 0.028, -0.21, 0.015),
                             0.008, 0.001, dark_mat, "Toes." + S, "garra_pe")
        if sp.get("hooves"):
            sphere((sg * 0.11, -0.10, 0.03), (0.06, 0.09, 0.04), dark_mat, "Toes." + S, "casco")
        if key == "atlante":
            fin = make_mat("M_atlante_membrana", (0.75, 0.55, 0.55), 0.4)
            sphere((sg * (sw + 0.40), 0, 0.77 + dz), (0.012, 0.07, 0.06), fin, "Hand." + S, "membrana_mao")
            sphere((sg * 0.11, -0.19, 0.02), (0.06, 0.09, 0.01), fin, "Toes." + S, "membrana_pe")


# --------------------------------- ANIMACAO / EXPORT ---------------------------
def add_idle(arm, n_tail):
    arm.animation_data_create()
    pb = arm.pose.bones
    for b in pb:
        b.rotation_mode = 'XYZ'
    frames = (1, 13, 25, 37, 49)
    breath = (0, 1, 0, 1, 0)
    sway = (0, 1, 0, -1, 0)
    for f, br, sy in zip(frames, breath, sway):
        for name, rx in (("Spine", 0.012), ("Chest", 0.03), ("Head", -0.02)):
            pb[name].rotation_euler = (rx * br, 0, 0)
            pb[name].keyframe_insert("rotation_euler", frame=f)
        for i in range(1, n_tail + 1):
            b = pb[f"Tail.{i:03d}"]
            b.rotation_euler = (0, 0, 0.07 * sy)
            b.keyframe_insert("rotation_euler", frame=f)
    if arm.animation_data.action:
        arm.animation_data.action.name = f"{arm.name}_Idle"
    bpy.context.scene.frame_set(1)


def export(arm, mesh):
    if not EXPORT_DIR:
        return
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = arm
    base = EXPORT_DIR.rstrip("/\\") + "/" + arm.name
    if EXPORT_FORMAT in ("FBX", "BOTH"):
        bpy.ops.export_scene.fbx(filepath=base + ".fbx", use_selection=True,
                                 object_types={'ARMATURE', 'MESH'},
                                 add_leaf_bones=False, bake_anim=ADD_IDLE,
                                 apply_scale_options='FBX_SCALE_ALL')
    if EXPORT_FORMAT in ("GLB", "BOTH"):
        bpy.ops.export_scene.gltf(filepath=base + ".glb", use_selection=True,
                                  export_format='GLB', export_animations=ADD_IDLE)


# ------------------------------------ PRINCIPAL --------------------------------
def build_character(key, sp, fem, offset):
    PARTS.clear()
    sex = "F" if fem else "M"
    V, E, P, info = build_skeleton_data(sp, fem)
    s = sp["h"] * (0.93 if fem else 1.0) / (1.8 + info["dz"])

    skin_mat = make_mat(f"M_{key}_pele", sp["color"], sp.get("rough", 0.6))
    body = make_body(key, sex, V, E, skin_mat)

    bones = make_bones(P, info)
    weight_body(body, bones)                    # pesos do corpo (blend por distancia)
    build_extras(key, sp, fem, info, skin_mat)  # acessorios (pesos rigidos)
    weight_parts()

    # funde tudo em uma malha
    bpy.ops.object.select_all(action='DESELECT')
    for o, _ in PARTS:
        o.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    bpy.ops.object.shade_smooth()

    # UV
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')

    # armature
    arm = make_armature(f"Mythoria_{key}_{sex}_Rig", bones)

    # escala real aplicada em malha e esqueleto
    for o in (body, arm):
        o.scale = (s, s, s)
        set_active(o)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    body.parent = arm
    mod = body.modifiers.new("Armature", 'ARMATURE')
    mod.object = arm
    arm.location = offset

    if ADD_IDLE:
        add_idle(arm, len(info["tail"]))
    export(arm, body)
    return arm


def main():
    for i, (key, sp) in enumerate(SPECIES.items()):
        for fem in (False, True):
            build_character(key, sp, fem, (i * SPACING, 3.0 if fem else 0.0, 0))
            print("OK:", key, "F" if fem else "M")
    bpy.ops.object.select_all(action='DESELECT')
    if SAVE_BLEND:
        bpy.ops.wm.save_as_mainfile(filepath=SAVE_BLEND)
    print("Mythoria: 24 personagens prontos.")


main()
