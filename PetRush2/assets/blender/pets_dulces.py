"""
pets_dulces.py - Las 11 mascotas "dulces" originales de Pet Rush! en low-poly (mismo estilo que pets_navidad.py)

Mascotas:  gominola piruleta galletita | nubecita conejo_menta gatito_fresa | osito_choco
           unicornio_dulce pinguino_hielo | dragon_caramelo fenix_miel
Reglas:    menos de 1000 caras cada una, sombreado plano, origen en el suelo, ~4 unidades de alto,
           sin rutas absolutas (todo relativo a la carpeta de este archivo).

Reutiliza las funciones de pets_navidad.py (que debe estar en la misma carpeta).

Uso (Blender 5.x, sin interfaz):
  blender -b --python pets_dulces.py -- --out exports/mascotas --preview previews/mascotas
  blender -b --python pets_dulces.py -- --only gominola,fenix_miel --out exports/mascotas

Opciones tras "--": --out DIR, --preview DIR, --only a,b, --fbx-scale N, --samples N (como pets_navidad.py).
"""

import importlib.util
import math
import os
import sys

try:
    HERE = os.path.dirname(os.path.abspath(__file__))
except NameError:
    HERE = os.getcwd()

_spec = importlib.util.spec_from_file_location("pets_navidad", os.path.join(HERE, "pets_navidad.py"))
base = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(base)

hexrgb, material = base.hexrgb, base.material
sphere, cube, cone, cyl, torus = base.sphere, base.cube, base.cone, base.cyl, base.torus
rad = math.radians

WHITE = "#F4F8FF"
DARK = "#282A38"
PINK = "#FF96B8"
GOLD = "#FFC848"


def face(x, z, spread=0.4, size=0.13, mouth=True, cheeks=True):
    """Ojos con brillo, mejillas y sonrisa en la cara (mira hacia +X)."""
    dark = material("ojo_oscuro", hexrgb(DARK))
    white = material("ojo_blanco", hexrgb(WHITE))
    pink = material("mejilla", hexrgb(PINK))
    for sy in (-1, 1):
        sphere("ojo", (x, sy * spread, z), (size, size * 0.9, size * 1.3), dark, 6, 4)
        sphere("brillo", (x + size * 0.7, sy * spread + size * 0.2, z + size * 0.5), (size * 0.35,) * 3, white, 4, 3)
        if cheeks:
            sphere("mejilla", (x - 0.02, sy * (spread + 0.35), z - 0.3), (0.09, 0.14, 0.09), pink, 5, 3)
    if mouth:
        cube("sonrisa", (x + 0.02, 0, z - 0.3), (0.03, 0.18, 0.04), dark)


def base_by_rarity(rarity):
    """Peana plana y chispas segun la rareza (igual que las navideñas)."""
    if rarity == "comun":
        return
    if rarity == "rara":
        cyl("peana", (0, 0, 0.02), 1.9, 0.06, material("peana_rara", hexrgb("#2E9E6B")), verts=10)
    elif rarity == "epica":
        cyl("peana", (0, 0, 0.02), 1.9, 0.06, material("peana_epica", hexrgb(GOLD), emission=0.8), verts=10)
        for i in range(4):
            a = i / 4 * math.tau + 0.4
            cone("chispa", (math.cos(a) * 2.2, math.sin(a) * 2.2, 0.35), 0.1, 0.5, material("chispa", hexrgb("#FFF2B8"), emission=2.0), verts=4)
    elif rarity == "legendaria":
        torus("peana", (0, 0, 0.06), 1.9, 0.09, material("peana_leg", hexrgb(WHITE), emission=2.2))
        for i in range(6):
            a = i / 6 * math.tau
            cone("chispa", (math.cos(a) * 2.2, math.sin(a) * 2.2, 0.4), 0.1, 0.55, material("chispa_l", hexrgb("#FFF2B8"), emission=2.5), verts=4)


# ----------------------------------------------------------------------------- comunes
def build_gominola():
    """Gominola verde: gelatina rechoncha con azucar por encima y hojita."""
    jelly = material("gominola", hexrgb("#78E678"))
    light = material("gominola_claro", hexrgb("#B4F5B4"))
    sugar = material("azucar", hexrgb(WHITE))
    sphere("cuerpo", (0, 0, 1.35), (1.6, 1.6, 1.35), jelly, 10, 7)
    sphere("cima", (0, 0, 2.55), (1.0, 1.0, 0.55), light, 8, 5)
    for i in range(7):
        a = i / 7 * math.tau
        sphere("azucar", (math.cos(a) * 1.15, math.sin(a) * 1.15, 1.9 + 0.35 * (i % 2)), (0.1, 0.1, 0.1), sugar, 4, 3)
    cone("hoja", (0, 0, 3.4), 0.28, 0.7, material("hoja", hexrgb("#2E9E6B")), verts=5)
    sphere("pie", (0.5, -0.8, 0.12), (0.5, 0.35, 0.22), jelly, 6, 4)
    sphere("pie", (0.5, 0.8, 0.12), (0.5, 0.35, 0.22), jelly, 6, 4)
    face(1.5, 1.75, spread=0.5, size=0.17)
    return 4.0


def build_piruleta():
    """Piruleta rosa: disco en espiral sobre palito, con piececitos y lazo."""
    pink = material("piruleta", hexrgb("#FF82AA"))
    white = material("espiral", hexrgb(WHITE))
    stick = material("palito", hexrgb("#F2E6D0"))
    cyl("palo", (0, 0, 1.4), 0.17, 2.8, stick, verts=6)
    cyl("disco", (0, 0, 3.0), 1.45, 0.5, pink, rot=(0, rad(90), 0), verts=14)
    for i, r in enumerate((0.55, 1.0, 1.4)):
        torus("espiral", (0.27, 0, 3.0), r, 0.06, white, rot=(0, rad(90), 0))
    for sy in (-1, 1):
        sphere("pie", (0.1, sy * 0.45, 0.15), (0.45, 0.3, 0.2), pink, 6, 4)
        cyl("brazo", (0.1, sy * 1.0, 1.7), 0.07, 0.8, stick, rot=(sy * rad(30), 0, 0), verts=5)
    face(0.35, 3.1, spread=0.45, size=0.15)
    return 4.45


def build_galletita():
    """Galletita: galleta redonda de pie con pepitas de chocolate, bracitos y piernitas."""
    dough = material("galleta", hexrgb("#D7A564"))
    edge = material("borde", hexrgb("#B8844C"))
    choc = material("pepita", hexrgb("#5C3A26"))
    cyl("galleta", (0, 0, 2.3), 1.7, 0.55, dough, rot=(0, rad(90), 0), verts=14)
    torus("borde", (0, 0, 2.3), 1.7, 0.1, edge, rot=(0, rad(90), 0))
    for y, z in ((-0.9, 3.2), (0.9, 3.2), (-1.1, 2.0), (1.1, 1.9), (0.0, 1.35), (-0.5, 3.45), (0.6, 2.7)):
        sphere("pepita", (0.3, y, z), (0.12, 0.2, 0.16), choc, 5, 3)
    for sy in (-1, 1):
        cyl("pierna", (0, sy * 0.6, 0.45), 0.22, 0.9, edge, verts=6)
        sphere("pie", (0.15, sy * 0.6, 0.12), (0.4, 0.3, 0.2), choc, 6, 4)
        cyl("brazo", (0, sy * 1.9, 2.3), 0.12, 0.8, edge, rot=(sy * rad(60), 0, 0), verts=5)
    face(0.35, 2.55, spread=0.55, size=0.17)
    return 4.0


# ----------------------------------------------------------------------------- raras
def build_nubecita():
    """Nubecita: nube blanca flotando, gotitas azules y estrella."""
    cloud = material("nube", hexrgb("#EBF5FF"))
    shade = material("nube_sombra", hexrgb("#C7DDF5"))
    drop = material("gota", hexrgb("#6FB6FF"))
    for x, y, z, s in ((0, 0, 2.5, 1.2), (-0.2, 1.0, 2.2, 0.85), (-0.2, -1.0, 2.2, 0.85), (-0.1, 0.55, 3.1, 0.8), (-0.1, -0.55, 3.1, 0.8)):
        sphere("nube", (x, y, z), (s, s, s * 0.9), cloud, 9, 6)
    sphere("panza", (0, 0, 1.6), (1.4, 1.5, 0.45), shade, 8, 4)
    for y in (-0.7, 0, 0.7):
        cone("gota", (0.2, y, 0.8), 0.14, 0.45, drop, rot=(rad(180), 0, 0), verts=5)
    cone("estrella", (0, 0, 4.2), 0.3, 0.7, material("estrella", hexrgb(GOLD), emission=1.0), verts=5)
    face(1.1, 2.7, spread=0.45, size=0.16)
    return 4.55


def build_conejo_menta():
    """Conejo Menta: conejo sentado verde menta con orejas largas, colita y hoja de menta."""
    mint = material("menta", hexrgb("#96F0D2"))
    deep = material("menta_oscuro", hexrgb("#5CD0AA"))
    white = material("blanco", hexrgb(WHITE))
    pink = material("rosa", hexrgb(PINK))
    sphere("cuerpo", (0, 0, 1.4), (1.1, 1.0, 1.3), mint, 9, 6)
    sphere("barriga", (0.75, 0, 1.25), (0.45, 0.6, 0.85), white, 7, 5)
    sphere("cabeza", (0.2, 0, 3.0), (0.95, 0.95, 0.8), mint, 9, 6)
    for sy in (-1, 1):
        sphere("oreja", (0.0, sy * 0.5, 4.3), (0.28, 0.2, 1.0), mint, 6, 5)
        sphere("oreja_dentro", (0.1, sy * 0.5, 4.3), (0.14, 0.12, 0.75), pink, 5, 4)
        sphere("pata", (0.7, sy * 0.55, 0.25), (0.55, 0.3, 0.25), deep, 6, 4)
    sphere("cola", (-1.1, 0, 1.1), (0.4, 0.4, 0.4), white, 6, 4)
    sphere("nariz", (1.1, 0, 2.95), (0.1, 0.12, 0.08), pink, 5, 3)
    cone("hoja_menta", (0.1, 0.8, 3.65), 0.2, 0.55, material("hoja", hexrgb("#2E9E6B")), rot=(rad(30), 0, 0), verts=5)
    face(1.1, 3.15, spread=0.4, size=0.14, mouth=False)
    return 5.3


def build_gatito_fresa():
    """Gatito Fresa: gatito rojo con semillitas amarillas y corona de hojas de fresa."""
    red = material("fresa", hexrgb("#FF5F78"))
    leaf = material("hoja", hexrgb("#2E9E6B"))
    seed = material("semilla", hexrgb("#FFE9A0"))
    white = material("blanco", hexrgb(WHITE))
    pink = material("rosa", hexrgb(PINK))
    sphere("cuerpo", (0, 0, 1.3), (1.0, 0.9, 1.2), red, 9, 6)
    sphere("barriga", (0.7, 0, 1.15), (0.4, 0.5, 0.8), white, 7, 5)
    sphere("cabeza", (0.2, 0, 3.0), (1.0, 1.05, 0.8), red, 9, 6)
    for sy in (-1, 1):
        cone("oreja", (0.1, sy * 0.75, 3.85), 0.35, 0.8, red, rot=(sy * rad(-15), 0, 0), verts=5)
        cone("oreja_dentro", (0.18, sy * 0.75, 3.8), 0.18, 0.55, pink, rot=(sy * rad(-15), 0, 0), verts=5)
        sphere("pata", (0.6, sy * 0.45, 0.3), (0.35, 0.25, 0.3), red, 6, 4)
        cyl("bigote", (1.1, sy * 0.55, 2.85), 0.015, 0.8, white, rot=(rad(90), 0, sy * rad(15)), verts=4)
    for i in range(6):
        a = i / 6 * math.tau
        cone("hoja_corona", (0.2 + math.cos(a) * 0.35, math.sin(a) * 0.35, 3.95), 0.14, 0.55, leaf, rot=(math.sin(a) * rad(35), -math.cos(a) * rad(35), 0), verts=4)
    for i, (x, y, z) in enumerate(((0.8, -0.5, 1.7), (0.8, 0.5, 1.3), (0.5, 0.0, 0.8), (-0.3, -0.8, 1.9), (-0.3, 0.8, 1.5), (-0.9, 0.0, 1.2))):
        sphere("semilla", (x, y, z), (0.08, 0.06, 0.11), seed, 4, 3)
    for k, (x, z, rz) in enumerate(((-1.0, 0.8, 40), (-1.5, 1.5, 70), (-1.5, 2.2, 100))):
        cyl("cola", (x, 0, z), 0.16, 0.8, red, rot=(0, rad(rz), 0), verts=5)
    sphere("punta_cola", (-1.45, 0, 2.7), (0.2, 0.2, 0.2), leaf, 5, 3)
    sphere("nariz", (1.2, 0, 2.95), (0.09, 0.07, 0.06), pink, 5, 3)
    face(1.05, 3.15, spread=0.42, size=0.14, mouth=False)
    return 4.55


# ----------------------------------------------------------------------------- epicas
def build_osito_choco():
    """Osito Choco: osito de chocolate con churretón de chocolate blanco, orejas redondas y chuche."""
    choc = material("chocolate", hexrgb("#7A4B32"))
    dark = material("chocolate_oscuro", hexrgb("#5C3A26"))
    cream = material("crema", hexrgb("#EBD2B0"))
    white = material("blanco", hexrgb(WHITE))
    sphere("cuerpo", (0, 0, 1.5), (1.2, 1.1, 1.4), choc, 9, 6)
    sphere("barriga", (0.85, 0, 1.4), (0.45, 0.75, 0.95), cream, 7, 5)
    sphere("cabeza", (0.15, 0, 3.3), (1.1, 1.1, 0.95), choc, 9, 6)
    sphere("hocico", (1.05, 0, 3.05), (0.5, 0.5, 0.35), cream, 7, 4)
    sphere("nariz", (1.5, 0, 3.15), (0.13, 0.18, 0.1), dark, 5, 3)
    for sy in (-1, 1):
        sphere("oreja", (0.0, sy * 0.95, 4.1), (0.38, 0.38, 0.38), choc, 7, 5)
        sphere("oreja_dentro", (0.15, sy * 0.95, 4.1), (0.2, 0.2, 0.2), cream, 5, 3)
        sphere("brazo", (0.55, sy * 1.35, 1.7), (0.4, 0.35, 0.8), dark, 6, 4)
        sphere("pata", (0.55, sy * 0.65, 0.3), (0.6, 0.45, 0.3), dark, 6, 4)
    for x, y, z, s in ((0.1, 0.4, 4.2, 0.28), (0.1, -0.35, 4.3, 0.22), (0.1, 0.0, 4.55, 0.18)):
        sphere("choco_blanco", (x, y, z), (s, s, s * 0.8), white, 5, 4)
    cube("tableta", (1.15, 0.0, 1.0), (0.1, 0.4, 0.55), material("tableta", hexrgb("#9A5A3E")))
    cube("papel", (1.2, 0.0, 1.3), (0.05, 0.42, 0.2), material("papel", hexrgb("#C8222E")))
    face(1.15, 3.55, spread=0.42, size=0.14, mouth=False)
    return 4.6


def build_unicornio_dulce():
    """Unicornio Dulce: unicornio rosa de cuatro patas con cuerno en espiral dorado y crin de colores."""
    rose = material("unicornio", hexrgb("#FFBEF0"))
    gold = material("cuerno", hexrgb(GOLD), emission=1.0)
    white = material("blanco", hexrgb(WHITE))
    dark = material("oscuro", hexrgb(DARK))
    cols = [material(f"crin{i}", hexrgb(c)) for i, c in enumerate(("#FF6FA8", "#B16CFF", "#6FB6FF", "#7EE6B0"))]
    sphere("cuerpo", (0, 0, 1.8), (1.6, 0.85, 0.9), rose, 10, 6)
    cyl("cuello", (1.3, 0, 2.7), 0.45, 1.3, rose, rot=(0, rad(-25), 0), verts=7)
    sphere("cabeza", (1.7, 0, 3.55), (0.65, 0.5, 0.55), rose, 8, 6)
    sphere("hocico", (2.25, 0, 3.4), (0.35, 0.33, 0.28), white, 6, 4)
    for i, r in enumerate((0.2, 0.15, 0.1)):
        cone("cuerno", (1.75 + i * 0.03, 0, 4.15 + i * 0.35), r, 0.45, gold, verts=5)
    for sy in (-1, 1):
        cone("oreja", (1.4, sy * 0.4, 4.0), 0.14, 0.4, rose, verts=4)
    for i, (x, z) in enumerate(((1.2, 3.9), (0.9, 3.5), (0.7, 3.0), (0.5, 2.5))):
        sphere("crin", (x, 0, z), (0.28, 0.2, 0.3), cols[i], 5, 4)
    for x in (-1.0, 1.0):
        for sy in (-0.5, 0.5):
            cube("pata", (x, sy, 0.6), (0.17, 0.17, 0.6), rose)
            cube("pezuna", (x, sy, 0.08), (0.2, 0.2, 0.1), gold)
    for i in range(4):
        sphere("cola", (-1.7 - i * 0.12, 0, 2.3 - i * 0.35), (0.32, 0.22, 0.32), cols[i], 5, 4)
    for sy in (-1, 1):
        sphere("ojo", (2.0, sy * 0.35, 3.7), (0.1, 0.09, 0.13), dark, 5, 4)
    sphere("estrella", (0.3, 0.8, 2.2), (0.15, 0.04, 0.15), gold, 4, 3)
    return 5.0


def build_pinguino_hielo():
    """Pinguino Hielo: pinguino azul hielo con barriga blanca, bufanda y corona de cristales."""
    ice = material("hielo", hexrgb("#78C8FF"))
    deep = material("hielo_oscuro", hexrgb("#4A9AE0"))
    white = material("blanco", hexrgb(WHITE))
    orange = material("pico", hexrgb("#FF8C28"))
    scarf = material("bufanda", hexrgb("#C8222E"))
    crystal = material("cristal", hexrgb("#D8F4FF"), emission=1.2)
    sphere("cuerpo", (0, 0, 1.9), (1.3, 1.15, 1.8), ice, 10, 7)
    sphere("barriga", (0.75, 0, 1.7), (0.6, 0.85, 1.35), white, 8, 6)
    sphere("cabeza", (0.1, 0, 3.7), (0.95, 0.95, 0.85), ice, 9, 6)
    cone("pico", (1.05, 0, 3.55), 0.2, 0.55, orange, rot=(0, rad(90), 0), verts=5)
    for sy in (-1, 1):
        sphere("aleta", (0, sy * 1.35, 2.1), (0.3, 0.2, 1.0), deep, 6, 4)
        sphere("pie", (0.6, sy * 0.5, 0.15), (0.6, 0.4, 0.15), orange, 6, 3)
    torus("bufanda", (0.1, 0, 3.0), 0.9, 0.17, scarf)
    cube("cola_bufanda", (0.6, 0.55, 2.55), (0.12, 0.1, 0.4), scarf, rot=(0, 0, rad(-20)))
    for i in range(5):
        a = i / 5 * math.tau
        h = 0.55 + 0.25 * (i % 2)
        cone("cristal", (0.1 + math.cos(a) * 0.5, math.sin(a) * 0.5, 4.5 + h * 0.3), 0.13, h, crystal, verts=4)
    face(0.95, 3.85, spread=0.4, size=0.14, mouth=False)
    return 5.0


# ----------------------------------------------------------------------------- legendarias
def build_dragon_caramelo():
    """Dragon Caramelo: dragoncito naranja de caramelo, alas, pinchos de piruleta y cola larga."""
    orange = material("caramelo", hexrgb("#FF7828"), emission=0.3)
    cream = material("crema", hexrgb("#FFE3B0"))
    wing = material("ala", hexrgb("#FFC848"), emission=0.6)
    stripe = material("raya", hexrgb(WHITE))
    dark = material("oscuro", hexrgb(DARK))
    horn = material("cuerno", hexrgb(WHITE))
    sphere("cuerpo", (0, 0, 1.9), (1.3, 1.0, 1.4), orange, 9, 6)
    sphere("barriga", (0.8, 0, 1.7), (0.5, 0.7, 1.0), cream, 7, 5)
    sphere("cabeza", (0.7, 0, 3.8), (1.0, 0.85, 0.75), orange, 9, 6)
    sphere("hocico", (1.5, 0, 3.6), (0.5, 0.45, 0.3), cream, 7, 4)
    for sy in (-1, 1):
        cone("cuerno", (0.5, sy * 0.5, 4.5), 0.16, 0.7, horn, rot=(sy * rad(-18), rad(-15), 0), verts=5)
        cube("ala", (-0.4, sy * 1.5, 2.9), (0.1, 0.85, 0.7), wing, rot=(sy * rad(25), rad(15), sy * rad(-15)))
        cone("ala_pico", (-0.5, sy * 2.2, 3.5), 0.22, 0.7, wing, rot=(sy * rad(-60), 0, 0), verts=4)
        sphere("pata", (0.5, sy * 0.7, 0.3), (0.6, 0.4, 0.3), orange, 6, 4)
        sphere("brazo", (0.7, sy * 1.15, 1.9), (0.3, 0.25, 0.55), orange, 5, 4)
    for i in range(5):
        cone("pincho", (-0.2 - i * 0.28, 0, 3.0 - i * 0.28), 0.16, 0.5, stripe, rot=(0, rad(-25 - i * 8), 0), verts=4)
    for i, (x, z, s) in enumerate(((-1.3, 1.2, 0.55), (-1.9, 0.8, 0.42), (-2.4, 0.55, 0.3))):
        sphere("cola", (x, 0, z), (s, s * 0.8, s * 0.8), orange, 6, 4)
    cone("punta_cola", (-2.8, 0, 0.5), 0.2, 0.5, stripe, rot=(0, rad(-90), 0), verts=4)
    torus("raya_caramelo", (0, 0, 1.9), 1.35, 0.07, stripe, rot=(rad(90), 0, 0))
    for sy in (-1, 1):
        sphere("ojo", (1.35, sy * 0.38, 3.95), (0.12, 0.11, 0.16), dark, 5, 4)
    cone("llama", (1.9, 0, 3.3), 0.13, 0.4, material("llamita", hexrgb("#FF3A20"), emission=2.5), rot=(0, rad(90), 0), verts=4)
    return 4.9


def build_fenix_miel():
    """Fenix Miel: ave dorada con cresta de llamas, alas abiertas y cola de plumas."""
    gold = material("miel", hexrgb("#FFCD3C"), emission=0.8)
    amber = material("ambar", hexrgb("#FF9A28"), emission=0.8)
    flame = material("llama", hexrgb("#FF5A20"), emission=2.2)
    beak = material("pico", hexrgb("#FF8C28"))
    dark = material("oscuro", hexrgb(DARK))
    sphere("cuerpo", (0, 0, 2.0), (1.0, 0.85, 1.35), gold, 9, 6)
    sphere("pecho", (0.55, 0, 1.9), (0.5, 0.65, 0.95), material("pecho", hexrgb("#FFE9A0"), emission=0.5), 7, 5)
    sphere("cabeza", (0.35, 0, 3.7), (0.75, 0.7, 0.7), gold, 9, 6)
    cone("pico", (1.05, 0, 3.6), 0.2, 0.6, beak, rot=(0, rad(90), 0), verts=5)
    for i, (dz, h) in enumerate(((0.0, 0.9), (0.15, 0.7), (-0.15, 0.7))):
        cone("cresta", (0.0 - abs(dz) * 0.4, dz * 1.6, 4.5 + h * 0.2), 0.16, h, flame, rot=(dz * 0.8, rad(-12), 0), verts=4)
    for sy in (-1, 1):
        for k in range(4):
            cone("pluma_ala", (-0.2 - k * 0.25, sy * (1.3 + k * 0.45), 2.8 + k * 0.35), 0.2, 1.1 - k * 0.1, amber if k % 2 else gold, rot=(sy * rad(-95), rad(10), 0), verts=4)
        cube("ala_base", (-0.1, sy * 1.0, 2.5), (0.12, 0.6, 0.45), gold, rot=(sy * rad(15), 0, 0))
        sphere("ojo", (0.9, sy * 0.3, 3.85), (0.1, 0.09, 0.13), dark, 5, 4)
        cyl("pata", (0.1, sy * 0.35, 0.65), 0.07, 1.0, beak, verts=5)
        cube("garra", (0.35, sy * 0.35, 0.1), (0.3, 0.12, 0.05), beak)
    for k in range(5):
        a = (k - 2) * rad(14)
        cone("pluma_cola", (-1.0 - math.cos(a) * 0.5, math.sin(a) * 0.9, 1.6 - abs(k - 2) * 0.12), 0.18, 1.5 - abs(k - 2) * 0.2, flame if k % 2 == 0 else amber, rot=(0, rad(-95), a), verts=4)
    return 5.0


# Nombre -> (constructor, rareza)
PETS = {
    "gominola": (build_gominola, "comun"),
    "piruleta": (build_piruleta, "comun"),
    "galletita": (build_galletita, "comun"),
    "nubecita": (build_nubecita, "rara"),
    "conejo_menta": (build_conejo_menta, "rara"),
    "gatito_fresa": (build_gatito_fresa, "rara"),
    "osito_choco": (build_osito_choco, "epica"),
    "unicornio_dulce": (build_unicornio_dulce, "epica"),
    "pinguino_hielo": (build_pinguino_hielo, "epica"),
    "dragon_caramelo": (build_dragon_caramelo, "legendaria"),
    "fenix_miel": (build_fenix_miel, "legendaria"),
}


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
    out_dir, prev_dir = base.resolve(opts["out"]), base.resolve(opts["preview"])
    names = [n for n in PETS if not opts["only"] or n in opts["only"]]
    if not names:
        print("Nada que generar: revisa --only")
        return
    for name in names:
        builder, rarity = PETS[name]
        base.clear_scene()
        height = builder()
        base_by_rarity(rarity)
        obj = base.join_all(name)
        faces = len(obj.data.polygons)
        print(f"{name}: {faces} caras, alto ~{height}")
        if faces > base.MAX_CARAS:
            raise SystemExit(f"{name} supera el limite de {base.MAX_CARAS} caras")
        if out_dir:
            base.bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            base.export_fbx(os.path.join(out_dir, name + ".fbx"), opts["fbx_scale"])
        if prev_dir:
            base.setup_render(opts["samples"])
            base.render_preview(os.path.join(prev_dir, name + ".png"), height)
    print(f"Listo: {len(names)} modelos")


if __name__ == "__main__":
    main()
