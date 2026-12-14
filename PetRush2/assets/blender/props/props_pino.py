"""
props_pino.py - Pino navideno low-poly para Pet Rush! (2 variantes), con una atlas de paleta de 128 x 128.

  * PinoNevado   : 3 pisos con mucha nieve y chorretones, bola de nieve en la punta.
  * PinoDecorado : verde mas claro, nieve solo arriba, 9 bolas (rojo, dorado, azul) y estrella.

Escala: 1 unidad de Blender = 1 stud de Roblox. Mide unos 11,5 studs de alto y 9,2 de ancho, como el pino de
piezas de MapBuilder/Props.luau con s = 1 (mismo radio 4,6 en la base). Pivote en el centro de la base (z = 0).
Geometria cerrada por piezas (tronco, pisos, bolas, estrella), sin n-gons (cuadrilateros y triangulos).
Colores: una sola textura PNG de 128 x 128 con 16 cuadros de color de Theme.Colors; cada cara apunta (UV) al
centro de su cuadro. Material con muestreo "Closest" para que el color sea exacto.

Creacion propia (Katya con ayuda de IA), sin modelos ni texturas de terceros.

Uso sin interfaz (no hace falta para el juego; es para poder regenerarlo):
  Blender -b --python PetRush2/assets/blender/props/props_pino.py -- --out CARPETA [--paleta CARPETA_PALETA]
Genera en CARPETA: pino_nevado.fbx, pino_decorado.fbx y pinos.blend; la paleta pino_paleta.png va a
CARPETA_PALETA (por defecto, la misma CARPETA). En el repo: --out props --paleta paletas (y el .blend a fuentes/).
"""

import math
import os
import sys

import bmesh
import bpy

# Paleta (sRGB 0-255), mismos valores que PetRush2/src/shared/Theme.luau. Indice = cuadro de la atlas (4 x 4).
PALETTE = [
    ("Pine", (22, 88, 58)),
    ("PineLight", (38, 128, 80)),
    ("PineDark", (14, 62, 42)),  # derivado de Pine para la parte de abajo de las ramas
    ("Snow", (244, 248, 255)),
    ("SnowShade", (214, 228, 248)),
    ("Wood", (122, 80, 50)),
    ("WoodDark", (92, 58, 38)),
    ("Red", (200, 34, 46)),
    ("RedDark", (142, 24, 38)),
    ("Gold", (255, 200, 72)),
    ("GoldDark", (214, 150, 40)),  # derivado de Gold para los lados de la estrella
    ("Blue", (90, 160, 255)),
    ("Cream", (242, 226, 194)),
    ("Pink", (255, 150, 184)),
    ("Mint", (122, 214, 172)),
    ("Charcoal", (40, 42, 56)),
]
IDX = {name: i for i, (name, _) in enumerate(PALETTE)}
ATLAS = 128
CELLS = 4


def uv_of(name):
    i = IDX[name]
    col, row = i % CELLS, i // CELLS
    return ((col + 0.5) / CELLS, (row + 0.5) / CELLS)


def make_palette(path):
    img = bpy.data.images.get("pino_paleta")
    if img:
        bpy.data.images.remove(img)
    img = bpy.data.images.new("pino_paleta", ATLAS, ATLAS, alpha=False)
    cell = ATLAS // CELLS
    px = [0.0] * (ATLAS * ATLAS * 4)
    for y in range(ATLAS):
        for x in range(ATLAS):
            i = (y // cell) * CELLS + (x // cell)
            r, g, b = PALETTE[i][1]
            k = (y * ATLAS + x) * 4
            px[k], px[k + 1], px[k + 2], px[k + 3] = r / 255, g / 255, b / 255, 1.0
    img.pixels[:] = px
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def make_material(img):
    mat = bpy.data.materials.get("M_Pino_Paleta") or bpy.data.materials.new("M_Pino_Paleta")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    bsdf.inputs["Roughness"].default_value = 0.8
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def v(self, x, y, z):
        return self.bm.verts.new((x, y, z))

    def f(self, verts, color):
        face = self.bm.faces.new(verts)
        u, w = uv_of(color)
        for loop in face.loops:
            loop[self.uv].uv = (u, w)
        return face

    # tronco: cilindro de 8 lados, algo mas estrecho arriba
    def trunk(self, h=2.6, r0=0.6, r1=0.45, n=8):
        bottom = [self.v(r0 * math.cos(2 * math.pi * i / n), r0 * math.sin(2 * math.pi * i / n), 0) for i in range(n)]
        top = [self.v(r1 * math.cos(2 * math.pi * i / n), r1 * math.sin(2 * math.pi * i / n), h) for i in range(n)]
        cb, ct = self.v(0, 0, 0), self.v(0, 0, h)
        for i in range(n):
            j = (i + 1) % n
            self.f([bottom[i], bottom[j], top[j], top[i]], "Wood" if i % 2 == 0 else "WoodDark")
            self.f([bottom[j], bottom[i], cb], "WoodDark")
            self.f([top[i], top[j], ct], "WoodDark")

    # un piso del arbol: cono con borde en picos que cuelgan, 4 anillos y fondo un poco hundido
    def tier(self, z0, h, R, n, rot, seed, mode):
        spec = [(1.0, 0.0), (0.72, 0.30), (0.46, 0.58), (0.22, 0.82)]
        rings = []
        for ri, (rf, zf) in enumerate(spec):
            ring = []
            for i in range(n):
                a = rot + 2 * math.pi * i / n
                if ri == 0:
                    r = R * (1.0 if i % 2 == 0 else 0.84)
                    z = z0 + (0.0 if i % 2 == 0 else 0.28)
                else:
                    r = R * rf * (1 + 0.04 * math.sin(i * 1.7 + seed))
                    z = z0 + h * zf + 0.04 * h * math.sin(i * 2.3 + seed + ri)
                ring.append(self.v(r * math.cos(a), r * math.sin(a), z))
            rings.append(ring)
        apex = self.v(0, 0, z0 + h)
        under = self.v(0, 0, z0 + 0.45)
        for b in range(3):
            for i in range(n):
                j = (i + 1) % n
                if mode == "nevado":
                    if b == 0:
                        color = "SnowShade" if i % 5 == 0 else "Pine"  # chorretones de nieve
                    else:
                        color = "Snow" if (i + b) % 3 else "SnowShade"
                else:
                    color = ("Pine", "PineLight", "Snow")[b]
                self.f([rings[b][i], rings[b][j], rings[b + 1][j], rings[b + 1][i]], color)
        for i in range(n):
            j = (i + 1) % n
            self.f([rings[3][i], rings[3][j], apex], "Snow")
            self.f([rings[0][j], rings[0][i], under], "PineDark")

    # bola baja en poligonos (polos en triangulo, resto cuadrilateros)
    def ball(self, cx, cy, cz, r, color, us=8, vs=5):
        top, bot = self.v(cx, cy, cz + r), self.v(cx, cy, cz - r)
        rings = []
        for k in range(1, vs):
            t = math.pi * k / vs
            ring = []
            for i in range(us):
                a = 2 * math.pi * i / us
                ring.append(self.v(cx + r * math.sin(t) * math.cos(a), cy + r * math.sin(t) * math.sin(a), cz + r * math.cos(t)))
            rings.append(ring)
        for i in range(us):
            j = (i + 1) % us
            self.f([rings[0][i], rings[0][j], top], color)
            self.f([rings[-1][j], rings[-1][i], bot], color)
            for k in range(len(rings) - 1):
                self.f([rings[k + 1][i], rings[k + 1][j], rings[k][j], rings[k][i]], color)

    # estrella de 5 puntas con un poco de volumen, mirando hacia -Y
    def star(self, cz, ro=0.95, ri=0.42, t=0.16):
        pts = []
        for i in range(10):
            a = math.pi / 2 + math.pi * i / 5
            r = ro if i % 2 == 0 else ri
            pts.append((r * math.cos(a), cz + r * math.sin(a)))
        front = [self.v(x, -t, z) for x, z in pts]
        back = [self.v(x, t, z) for x, z in pts]
        cf, cb = self.v(0, -t - 0.12, cz), self.v(0, t + 0.12, cz)
        for i in range(10):
            j = (i + 1) % 10
            self.f([front[j], front[i], cf], "Gold")
            self.f([back[i], back[j], cb], "Gold")
            self.f([front[i], front[j], back[j], back[i]], "GoldDark")

    def finish(self, name, mat):
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(mat)
        return bpy.data.objects.new(name, me)


TIERS = [(2.0, 4.2, 4.6), (4.6, 3.8, 3.6), (7.0, 3.6, 2.5)]  # (base z, alto, radio)


def build(variant, mat):
    b = Builder()
    b.trunk()
    for t, (z0, h, R) in enumerate(TIERS):
        b.tier(z0, h, R, n=24, rot=t * 0.26, seed=t * 1.9 + (0 if variant == "nevado" else 4), mode=variant)
    top = TIERS[-1][0] + TIERS[-1][1]
    if variant == "nevado":
        b.ball(0, 0, top + 0.1, 0.5, "Snow")
        return b.finish("PinoNevado", mat)
    colors = ["Red", "Gold", "Blue"]
    k = 0
    for t, (z0, h, R) in enumerate(TIERS):
        for m in range(3):
            a = t * 0.26 + 2 * math.pi * m / 3 + t * 1.05 + 0.13
            zf = 0.16
            rr = R * (1 - 0.28 * zf / 0.30) + 0.22
            b.ball(rr * math.cos(a), rr * math.sin(a), z0 + h * zf + 0.1, (0.48, 0.42, 0.36)[t], colors[k % 3], us=6, vs=4)
            k += 1
    b.star(top + 0.55)
    return b.finish("PinoDecorado", mat)


def check(obj):
    """Datos para el informe: triangulos, n-gons, aristas abiertas, normales hacia fuera y medidas."""
    me = obj.data
    me.calc_loop_triangles()
    bm = bmesh.new()
    bm.from_mesh(me)
    open_edges = sum(1 for e in bm.edges if not e.is_manifold)
    ngons = sum(1 for f in bm.faces if len(f.verts) > 4)
    quads = sum(1 for f in bm.faces if len(f.verts) == 4)
    # normales: cada cara mira hacia fuera del centro de su pieza
    bm.verts.ensure_lookup_table()
    seen, inward = set(), 0
    for f0 in bm.faces:
        if f0 in seen:
            continue
        stack, comp = [f0], []
        seen.add(f0)
        while stack:
            f = stack.pop()
            comp.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g not in seen:
                        seen.add(g)
                        stack.append(g)
        verts = {v for f in comp for v in f.verts}
        c = sum((v.co for v in verts), bm.verts[0].co * 0) / len(verts)
        for f in comp:
            if f.normal.dot(f.calc_center_median() - c) < -1e-6:
                inward += 1
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    bm.free()
    return {
        "triangulos": len(me.loop_triangles),
        "caras": len(me.polygons),
        "cuadrilateros": quads,
        "ngons": ngons,
        "aristas_abiertas": open_edges,
        "caras_hacia_dentro": inward,
        "ancho_x": round(max(xs) - min(xs), 2),
        "fondo_y": round(max(ys) - min(ys), 2),
        "alto_z": round(max(zs) - min(zs), 2),
        "z_minima": round(min(zs), 3),
    }


def strip_paths(path):
    """Quita del FBX las rutas absolutas del ordenador (carpeta del usuario) sin cambiar el tamano del archivo.

    Cada ruta absoluta (texto que empieza por "/Users/", "/home/" o "C:") se cambia por una ruta relativa de la
    MISMA longitud: "././././nombre.ext" (equivale a "nombre.ext"). La textura va incrustada en el FBX, asi que
    el nombre basta. Como la longitud no cambia, la estructura binaria del FBX sigue siendo valida.
    """
    import re

    data = open(path, "rb").read()

    def same_length(m):
        full = m.group(0)
        name = full.replace(b"\\", b"/").split(b"/")[-1]
        pad = len(full) - len(name)
        prefix = b"./" * (pad // 2) + (b"/" if pad % 2 else b"")
        return prefix + name

    data = re.sub(rb"(?:/Users/|/home/|[A-Z]:\\)[^\x00\"]*?\.(?:blend|png|fbx)", same_length, data)
    open(path, "wb").write(data)


def export_fbx(obj, path):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    old = obj.location.copy()
    obj.location = (0, 0, 0)
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        object_types={"MESH"},
        global_scale=1.0,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
        path_mode="COPY",
        embed_textures=True,
    )
    obj.location = old
    strip_paths(path)


def run(out_dir, scene, palette_dir=None):
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(palette_dir or out_dir, exist_ok=True)
    img = make_palette(os.path.join(palette_dir or out_dir, "pino_paleta.png"))
    mat = make_material(img)
    objs = [build("nevado", mat), build("decorado", mat)]
    col = bpy.data.collections.new("Pinos")
    scene.collection.children.link(col)
    report = {}
    for i, o in enumerate(objs):
        col.objects.link(o)
        report[o.name] = check(o)
    for i, o in enumerate(objs):
        export_fbx(o, os.path.join(out_dir, ("pino_nevado.fbx", "pino_decorado.fbx")[i]))
        o.location = (-6 + 12 * i, 0, 0)
    img.pack()
    return objs, report


if __name__ == "__main__" and "--" in sys.argv:
    args = sys.argv[sys.argv.index("--") + 1 :]
    out = args[args.index("--out") + 1] if "--out" in args else "."
    paleta = args[args.index("--paleta") + 1] if "--paleta" in args else None
    sc = bpy.context.scene
    run(out, sc, paleta)
    bpy.data.libraries.write(os.path.join(out, "pinos.blend"), {sc}, path_remap="NONE")
