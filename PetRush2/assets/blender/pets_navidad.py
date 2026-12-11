"""
pets_navidad.py - Mascotas navideñas de Pet Rush! (low-poly, geometría distinta por especie)

Especies:  reno | muneco | gato_elfo | bola   (cuerpos distintos, no variantes de una esfera)
Rarezas:   comun | rara | epica | legendaria   (cambian paleta y accesorios)
Extras:    regalo | baston   (coleccionables)

Uso (Blender 5.x, sin interfaz):
  blender -b --python pets_navidad.py -- --out exports --preview previews
  blender -b --python pets_navidad.py -- --only reno:comun --out exports --preview previews

Opciones tras "--":
  --out DIR        carpeta de FBX (relativa a este script si no es absoluta). Sin --out no exporta.
  --preview DIR    carpeta de PNG 512x512 (misma regla). Sin --preview no renderiza.
  --only a:b,...   subconjunto, p. ej. reno:comun,bola:epica,regalo
  --fbx-scale N    escala de exportación FBX (por defecto 1.0; si en Studio salen enormes o
                   diminutos prueba 0.01 o 100)
  --samples N      muestras de Cycles para la vista previa (defecto 24)

Escala del modelo: ~4 unidades Blender de alto (1 unidad = 1 stud al importar con escala 1).
Sin rutas absolutas: todo es relativo a la carpeta de este archivo.
"""

import math
import os
import sys

import bpy

try:
    HERE = os.path.dirname(os.path.abspath(__file__))
except NameError:
    HERE = os.getcwd()


# ----------------------------------------------------------------------------- utilidades
def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1.0,)


_mat_cache = {}


def material(name, color, emission=0.0):
    key = (name, color, emission)
    if key in _mat_cache:
        return _mat_cache[key]
    mat = bpy.data.materials.new(name)
    try:  # Blender 5 ya no necesita use_nodes; en versiones previas sí
        mat.use_nodes = True
    except Exception:
        pass
    mat.diffuse_color = color
    tree = mat.node_tree
    if tree:
        bsdf = tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = color
            bsdf.inputs["Roughness"].default_value = 0.65
            if emission > 0:
                for key_name in ("Emission Color", "Emission"):
                    if key_name in bsdf.inputs:
                        bsdf.inputs[key_name].default_value = color
                        break
                if "Emission Strength" in bsdf.inputs:
                    bsdf.inputs["Emission Strength"].default_value = emission
    _mat_cache[key] = mat
    return mat


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials):
        for item in list(block):
            block.remove(item)
    _mat_cache.clear()


def _finish(obj, mat, shade_flat=True):
    obj.data.materials.append(mat)
    if shade_flat:
        for poly in obj.data.polygons:
            poly.use_smooth = False
    return obj


def sphere(name, loc, scale, mat, segments=10, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return _finish(obj, mat)


def cube(name, loc, scale, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return _finish(obj, mat)


def cone(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=8, radius2=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=radius2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, mat)


def cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, mat)


def torus(name, loc, major, minor, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=14, minor_segments=6, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, mat)


MAX_CARAS = 1000  # mismo presupuesto que la version 1 (maximo previo: 971 caras)


# ----------------------------------------------------------------------------- paletas
RARITY = {
    # color principal del cuerpo por rareza y especie
    "comun":      {"label": "Común",      "tint": 0.0},
    "rara":       {"label": "Rara",       "tint": 1.0},
    "epica":      {"label": "Épica",      "tint": 2.0},
    "legendaria": {"label": "Legendaria", "tint": 3.0},
}

BODY = {
    "reno":      ["#9A6A3E", "#B8844C", "#7A4A8A", "#F2C14E"],
    "muneco":    ["#F4F8FF", "#CFE8FF", "#E7D5FF", "#FFF2B8"],
    "gato_elfo": ["#2E9E6B", "#3FB6A8", "#C8222E", "#F26BA6"],
    "bola":      ["#C8222E", "#2E6FE0", "#8E3FD0", "#FFC848"],
}
ACCENT = {
    "comun": "#C8222E", "rara": "#2E9E6B", "epica": "#FFC848", "legendaria": "#FFFFFF",
}


def body_color(species, rarity):
    return hexrgb(BODY[species][int(RARITY[rarity]["tint"])])


# (x, z de la cabeza/cuello, z de lo más alto, radio del lazo) por especie
ACC_POS = {
    "reno": (1.9, 3.2, 3.5, 0.45),
    "muneco": (0.0, 2.85, 4.65, 0.62),
    "gato_elfo": (0.0, 2.3, 3.75, 0.6),
    "bola": (0.0, 3.5, 3.85, 0.5),
}


def add_rarity_accessory(species, rarity):
    """Accesorio por rareza: rara = lazo verde al cuello, épica = estrellas, legendaria = corona de oro."""
    x, neck_z, top_z, r = ACC_POS[species]
    gold = material("oro", hexrgb("#FFC848"), emission=1.5)
    if rarity == "rara":
        torus("lazo", (x, 0, neck_z - 0.5), r, 0.12, material("lazo", hexrgb(ACCENT["rara"])))
    elif rarity == "epica":
        for i in range(5):
            a = i / 5 * math.tau
            cone("estrella", (x + math.cos(a) * 0.9, math.sin(a) * 0.9, top_z + 0.3), 0.16, 0.5, gold, verts=4)
    elif rarity == "legendaria":
        for i in range(6):
            a = i / 6 * math.tau
            cone("punta_corona", (x + math.cos(a) * 0.55, math.sin(a) * 0.55, top_z + 0.35), 0.17, 0.6, gold, verts=4)
        torus("aro_corona", (x, 0, top_z + 0.08), 0.55, 0.1, gold)


def add_rarity_base(species, rarity):
    """Peana plana por rareza (silueta distinta de un vistazo): comun = nada, rara = disco verde,
    epica = disco dorado con 4 chispas, legendaria = anillo blanco brillante con 6 chispas."""
    x = {"reno": 0.0, "muneco": 0.0, "gato_elfo": 0.0, "bola": 0.0}[species]
    if rarity == "comun":
        return
    if rarity == "rara":
        cyl("peana", (x, 0, 0.02), 1.9, 0.06, material("peana_rara", hexrgb("#2E9E6B")), verts=10)
    elif rarity == "epica":
        cyl("peana", (x, 0, 0.02), 1.9, 0.06, material("peana_epica", hexrgb("#FFC848"), emission=0.8), verts=10)
        for i in range(4):
            a = i / 4 * math.tau + 0.4
            cone("chispa", (x + math.cos(a) * 2.2, math.sin(a) * 2.2, 0.35), 0.1, 0.5, material("chispa", hexrgb("#FFF2B8"), emission=2.0), verts=4)
    elif rarity == "legendaria":
        torus("peana", (x, 0, 0.06), 1.9, 0.09, material("peana_leg", hexrgb("#FFFFFF"), emission=2.2))
        for i in range(6):
            a = i / 6 * math.tau
            cone("chispa", (x + math.cos(a) * 2.2, math.sin(a) * 2.2, 0.4), 0.1, 0.55, material("chispa_l", hexrgb("#FFF2B8"), emission=2.5), verts=4)


# ----------------------------------------------------------------------------- especies
def build_reno(rarity):
    """Cuadrúpedo alargado: cuerpo-caja, cuello, cabeza con hocico, astas ramificadas, 4 patas."""
    fur = material("reno_pelo", body_color("reno", rarity))
    dark = material("reno_oscuro", hexrgb("#5C3A26"))
    nose = material("reno_nariz", hexrgb("#E02A2A"), emission=2.0)
    white = material("blanco", hexrgb("#F4F8FF"))
    cube("cuerpo", (0, 0, 1.6), (1.5, 0.8, 0.7), fur)
    cube("pecho_blanco", (0.7, 0, 1.45), (0.7, 0.7, 0.6), white)
    cube("cuello", (1.55, 0, 2.3), (0.4, 0.4, 0.8), fur, rot=(0, math.radians(-20), 0))
    sphere("cabeza", (1.95, 0, 3.05), (0.62, 0.55, 0.52), fur, 8, 6)
    sphere("mejilla_reno", (2.35, 0.0, 2.75), (0.3, 0.42, 0.18), white, 6, 4)
    sphere("cascabel_reno", (1.75, 0, 2.5), (0.13, 0.13, 0.13), material("cascabel_r", hexrgb("#FFC848"), emission=1.0), 6, 4)
    cube("hocico", (2.55, 0, 2.95), (0.45, 0.35, 0.3), white)
    sphere("nariz", (3.05, 0, 3.0), (0.26, 0.26, 0.26), nose)
    for sy in (-1, 1):
        sphere("ojo", (2.3, sy * 0.35, 3.25), (0.12, 0.12, 0.14), dark, 6, 4)
        sphere("brillo_ojo", (2.38, sy * 0.35 + 0.02, 3.3), (0.04, 0.04, 0.04), white, 4, 3)
        cone("oreja", (1.75, sy * 0.55, 3.45), 0.18, 0.5, fur, rot=(sy * math.radians(60), 0, 0))
        # asta: tronco inclinado + dos ramas
        cyl("asta", (1.75, sy * 0.4, 3.9), 0.07, 1.0, dark, rot=(sy * math.radians(-20), 0, 0))
        cyl("rama1", (1.95, sy * 0.55, 4.15), 0.05, 0.6, dark, rot=(sy * math.radians(-50), math.radians(25), 0))
        cyl("rama2", (1.55, sy * 0.55, 4.25), 0.05, 0.6, dark, rot=(sy * math.radians(-50), math.radians(-25), 0))
    for x in (-1.1, 1.1):
        for sy in (-0.55, 0.55):
            cube("pata", (x, sy, 0.6), (0.18, 0.18, 0.6), fur)
            cube("pezuna", (x, sy, 0.08), (0.22, 0.22, 0.1), dark)
    sphere("cola", (-1.65, 0, 1.95), (0.22, 0.2, 0.26), white, 6, 4)
    cyl("manta", (0, 0, 2.3), 0.9, 0.12, material("manta", hexrgb(ACCENT["comun"] if rarity == "comun" else "#2E6FE0")), rot=(math.radians(90), 0, 0), verts=8)
    return 4.4


def build_muneco(rarity):
    """Torre de tres esferas con sombrero de copa, bufanda, brazos de ramita y nariz de zanahoria."""
    snow = material("nieve", body_color("muneco", rarity))
    coal = material("carbon", hexrgb("#282A38"))
    carrot = material("zanahoria", hexrgb("#FF8C28"))
    scarf = material("bufanda", hexrgb(ACCENT["comun"] if rarity == "comun" else ACCENT[rarity]))
    wood = material("rama", hexrgb("#5C3A26"))
    sphere("base", (0, 0, 0.95), (1.05, 1.05, 0.95), snow, 9, 6)
    sphere("medio", (0, 0, 2.25), (0.8, 0.8, 0.75), snow, 9, 6)
    sphere("cabeza", (0, 0, 3.35), (0.6, 0.6, 0.55), snow, 9, 6)
    for sy in (-1, 1):
        sphere("mejilla_muneco", (0.5, sy * 0.38, 3.2), (0.08, 0.1, 0.08), material("mej", hexrgb("#FF96B8")), 4, 3)
    for i in range(3):
        a = (i - 1) * 0.5
        sphere("sonrisa_muneco", (0.56, math.sin(a) * 0.3, 3.1 - abs(a) * 0.12), (0.045, 0.045, 0.045), coal, 4, 3)
    cone("nariz", (0.68, 0, 3.3), 0.1, 0.65, carrot, rot=(0, math.radians(90), 0), verts=6)
    for sy in (-0.2, 0.2):
        sphere("ojo", (0.5, sy, 3.5), (0.07, 0.07, 0.07), coal)
    for i, z in enumerate((2.45, 2.05, 1.65)):
        sphere("boton", (0.78 - i * 0.0, 0, z), (0.09, 0.09, 0.09), coal)
    torus("bufanda", (0, 0, 2.85), 0.58, 0.14, scarf)
    cube("cola_bufanda", (0.4, -0.45, 2.55), (0.12, 0.08, 0.35), scarf, rot=(0, 0, math.radians(20)))
    cyl("ala_sombrero", (0, 0, 3.85), 0.75, 0.08, coal, verts=10)
    cyl("copa", (0, 0, 4.25), 0.45, 0.8, coal, verts=10)
    torus("cinta", (0, 0, 3.98), 0.46, 0.06, material("cinta", hexrgb("#C8222E")))
    for sy in (-1, 1):
        cone("mano_dedo", (0, sy * 1.75, 2.9), 0.04, 0.3, wood, rot=(sy * math.radians(20), 0, 0), verts=4)
    for sy in (-1, 1):
        cyl("brazo", (0, sy * 1.15, 2.45), 0.05, 1.3, wood, rot=(sy * math.radians(65), 0, 0), verts=5)
    return 4.7


def build_gato_elfo(rarity):
    """Gato sentado de cuerpo alargado: cabeza ancha con orejas puntiagudas de elfo, gorro con cascabel, cola larga."""
    fur = material("gato_pelo", body_color("gato_elfo", rarity))
    red = material("gorro", hexrgb("#C8222E"))
    white = material("blanco", hexrgb("#F4F8FF"))
    gold = material("cascabel", hexrgb("#FFC848"), emission=1.0)
    dark = material("oscuro", hexrgb("#282A38"))
    pink = material("rosa", hexrgb("#FF96B8"))
    sphere("cuerpo", (0, 0, 1.3), (0.9, 0.75, 1.25), fur, 9, 6)
    sphere("barriga", (0.55, 0, 1.15), (0.4, 0.5, 0.8), white, 8, 6)
    sphere("cabeza", (0.2, 0, 3.0), (0.95, 1.0, 0.75), fur, 9, 6)
    for sy in (-1, 1):
        # orejas de elfo: largas, horizontales y hacia arriba
        cone("oreja_elfo", (0.15, sy * 1.35, 3.2), 0.3, 1.2, fur, rot=(sy * math.radians(-80), 0, 0))
        cone("oreja_interior", (0.2, sy * 1.3, 3.2), 0.15, 0.9, pink, rot=(sy * math.radians(-80), 0, 0))
        sphere("ojo", (0.95, sy * 0.4, 3.15), (0.14, 0.12, 0.2), dark)
        sphere("brillo", (1.06, sy * 0.4 + 0.02, 3.25), (0.04, 0.04, 0.05), white, 4, 3)
        sphere("mejilla_gato", (1.0, sy * 0.7, 2.9), (0.1, 0.12, 0.08), pink, 5, 3)
        cyl("bigote", (1.05, sy * 0.55, 2.85), 0.015, 0.8, white, rot=(math.radians(90), 0, sy * math.radians(15)), verts=4)
        cube("pata_delantera", (0.65, sy * 0.4, 0.35), (0.22, 0.2, 0.35), fur)
        cube("pata_trasera", (-0.4, sy * 0.7, 0.2), (0.3, 0.22, 0.2), fur)
    sphere("nariz", (1.12, 0, 2.95), (0.09, 0.07, 0.06), pink)
    # gorro de Papá Noel inclinado con pompón y cascabel
    cone("gorro", (0.05, 0, 3.95), 0.7, 1.3, red, rot=(0, math.radians(14), 0), verts=8)
    torus("borde_gorro", (0.2, 0, 3.55), 0.68, 0.12, white, rot=(0, math.radians(14), 0))
    sphere("pompon", (-0.35, 0, 4.55), (0.2, 0.2, 0.2), white)
    sphere("cascabel", (0.95, 0, 2.45), (0.14, 0.14, 0.14), gold)
    # cola larga curvada en tres tramos
    for i, (x, z, rz) in enumerate(((-0.9, 0.9, 40), (-1.4, 1.5, 70), (-1.5, 2.2, 100))):
        cyl("cola", (x, 0, z), 0.16, 0.8, fur, rot=(0, math.radians(rz), 0), verts=6)
    sphere("punta_cola", (-1.45, 0, 2.7), (0.2, 0.2, 0.2), white)
    return 4.9


def build_bola(rarity):
    """Bola de Navidad: esfera facetada brillante, tapón dorado con asa y bandas decorativas (sin patas)."""
    base = material("bola", body_color("bola", rarity), emission=0.0)
    gold = material("oro", hexrgb("#FFC848"), emission=1.2)
    white = material("blanco", hexrgb("#F4F8FF"))
    dark = material("oscuro", hexrgb("#282A38"))
    pink = material("rosa", hexrgb("#FF96B8"))
    sphere("bola", (0, 0, 1.9), (1.6, 1.6, 1.6), base, 10, 8)
    cyl("tapon", (0, 0, 3.6), 0.4, 0.45, gold, verts=10)
    cyl("cuello_tapon", (0, 0, 3.4), 0.5, 0.12, gold, verts=10)
    torus("asa", (0, 0, 4.1), 0.3, 0.06, gold, rot=(math.radians(90), 0, 0))
    torus("banda", (0, 0, 1.9), 1.64, 0.1, white)
    torus("banda_incl", (0, 0, 1.9), 1.62, 0.07, gold, rot=(math.radians(60), 0, 0))
    for sy in (-1, 1):
        sphere("ojo", (1.5, sy * 0.5, 2.1), (0.14, 0.12, 0.2), dark)
        sphere("mejilla", (1.45, sy * 0.95, 1.7), (0.18, 0.1, 0.12), pink)
    cube("sonrisa", (1.58, 0, 1.6), (0.04, 0.22, 0.05), dark)
    sphere("reflejo", (0.9, -0.9, 2.9), (0.3, 0.14, 0.2), white, 5, 3)
    for sy in (-1, 1):
        sphere("brillo_ojo_bola", (1.6, sy * 0.5 + 0.02, 2.2), (0.04, 0.04, 0.05), white, 4, 3)
    return 4.4


SPECIES = {
    "reno": build_reno,
    "muneco": build_muneco,
    "gato_elfo": build_gato_elfo,
    "bola": build_bola,
}


# ----------------------------------------------------------------------------- coleccionables
def build_regalo():
    box = material("regalo", hexrgb("#C8222E"))
    ribbon = material("cinta", hexrgb("#FFC848"), emission=0.6)
    cube("caja", (0, 0, 0.5), (0.5, 0.5, 0.5), box)
    cube("cinta_a", (0, 0, 0.5), (0.1, 0.52, 0.52), ribbon)
    cube("cinta_b", (0, 0, 0.5), (0.52, 0.1, 0.52), ribbon)
    torus("lazo_a", (-0.18, 0, 1.15), 0.2, 0.05, ribbon, rot=(math.radians(90), 0, math.radians(30)))
    torus("lazo_b", (0.18, 0, 1.15), 0.2, 0.05, ribbon, rot=(math.radians(90), 0, math.radians(-30)))
    return 1.4


def build_baston():
    red = material("rojo", hexrgb("#C8222E"))
    white = material("blanco", hexrgb("#F4F8FF"))
    for i in range(7):
        cyl("tramo", (0, 0, 0.2 + i * 0.3), 0.14, 0.3, red if i % 2 == 0 else white, verts=8)
    torus("gancho", (0.3, 0, 2.3), 0.3, 0.14, red, rot=(math.radians(90), 0, 0))
    return 2.7


EXTRAS = {"regalo": build_regalo, "baston": build_baston}


# ----------------------------------------------------------------------------- salida
def join_all(name):
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")  # origen en el suelo (el cursor está en 0,0,0)
    return obj


def resolve(path):
    if not path:
        return None
    path = path if os.path.isabs(path) else os.path.join(HERE, path)
    os.makedirs(path, exist_ok=True)
    return path


def setup_render(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "Standard"  # colores fieles, sin lavado
    except Exception:
        pass
    world = bpy.data.worlds.new("mundo")
    scene.world = world
    try:
        world.use_nodes = True
    except Exception:
        pass
    if world.node_tree:
        bg = world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs["Color"].default_value = hexrgb("#26356E")
            bg.inputs["Strength"].default_value = 0.8


def render_preview(path, height):
    scene = bpy.context.scene
    # suelo de nieve
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(material("suelo", hexrgb("#E8F0FF")))
    # cámara y luces
    d = max(6.0, height * 2.1)
    bpy.ops.object.camera_add(location=(d, -d * 0.9, height * 0.75))
    cam = bpy.context.active_object
    direction = bpy.context.scene.cursor.location.__class__((0, 0, height * 0.45)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    bpy.ops.object.light_add(type="SUN", location=(4, -6, 10))
    sun = bpy.context.active_object
    sun.data.energy = 3.2
    sun.data.color = hexrgb("#FFE6C0")[:3]
    sun.rotation_euler = (math.radians(50), 0, math.radians(35))
    bpy.ops.object.light_add(type="AREA", location=(-5, 5, 5))
    fill = bpy.context.active_object
    fill.data.energy = 250
    fill.data.color = hexrgb("#9CB8FF")[:3]
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def export_fbx(path, scale):
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, global_scale=scale, apply_unit_scale=True,
                             apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y",
                             mesh_smooth_type="FACE", add_leaf_bones=False)


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opts = {"out": None, "preview": None, "only": None, "fbx_scale": 1.0, "samples": 24}
    it = iter(argv)
    for a in it:
        if a == "--out": opts["out"] = next(it)
        elif a == "--preview": opts["preview"] = next(it)
        elif a == "--only": opts["only"] = set(next(it).split(","))
        elif a == "--fbx-scale": opts["fbx_scale"] = float(next(it))
        elif a == "--samples": opts["samples"] = int(next(it))
    return opts


def main():
    opts = parse_args()
    out_dir, prev_dir = resolve(opts["out"]), resolve(opts["preview"])
    jobs = []
    for sp in SPECIES:
        for ra in RARITY:
            jobs.append((f"{sp}_{ra}", f"{sp}:{ra}", lambda sp=sp, ra=ra: (SPECIES[sp](ra), add_rarity_accessory(sp, ra), add_rarity_base(sp, ra))[0]))
    for ex in EXTRAS:
        jobs.append((ex, ex, lambda ex=ex: EXTRAS[ex]()))
    if opts["only"]:
        jobs = [j for j in jobs if j[1] in opts["only"] or j[0] in opts["only"]]
    if not jobs:
        print("Nada que generar: revisa --only")
        return
    for name, _, build in jobs:
        clear_scene()
        height = build()
        obj = join_all(name)
        print(f"{name}: {len(obj.data.polygons)} caras, alto ~{height}")
        if len(obj.data.polygons) > MAX_CARAS:
            raise SystemExit(f"{name} supera el limite de {MAX_CARAS} caras")
        if out_dir:
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            export_fbx(os.path.join(out_dir, name + ".fbx"), opts["fbx_scale"])
        if prev_dir:
            setup_render(opts["samples"])
            render_preview(os.path.join(prev_dir, name + ".png"), height)
    print(f"Listo: {len(jobs)} modelos")


if __name__ == "__main__":
    main()
