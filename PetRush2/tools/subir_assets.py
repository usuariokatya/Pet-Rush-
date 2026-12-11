#!/usr/bin/env python3
"""
subir_assets.py - UN solo comando: sube a Roblox (Open Cloud, Assets API) las FBX pendientes como Model y la
musica como Audio, guarda los assetId en un JSON local y escribe esos IDs en AssetIds.luau del juego.

La clave NO se escribe aqui: se lee de la variable de entorno ROBLOX_API_KEY y nunca se imprime ni se guarda.
Solo usa la libreria estandar de Python 3.

Permisos de la clave (Creator Hub -> Open Cloud -> API Keys): Assets API con "asset:read" y "asset:write",
y tu IP permitida (o 0.0.0.0/0 si no la restringes).

Por defecto es un SIMULACRO: lista lo que subiria y no sube nada. Para subir de verdad pasa --si-subir N,
donde N debe ser igual al numero que muestra el simulacro.

Uso (ejemplo con tus rutas):
  export ROBLOX_API_KEY="..."            # en tu terminal, nunca en un archivo
  python3 subir_assets.py --carpeta ../mascotas-fbx --musica ../musica --usuario 123 \
      --salida ../privado/assets-ids.json --luau RUTA/PetRush2/src/shared/AssetIds.luau
  (anade --si-subir N para subir de verdad, y --construir RUTA.rbxl para generar el .rbxl con Rojo al final)

Opciones:
  --carpeta DIR     carpeta con los .fbx (se suben como Model)
  --musica DIR      carpeta con .ogg/.mp3 (se suben como Audio)
  --usuario ID      tu userId de Roblox (creador del asset)
  --salida FILE     JSON local con los resultados (FUERA del repo o ignorado por git)
  --luau FILE       AssetIds.luau a escribir con los IDs (el juego los lee de ahi)
  --construir FILE  al terminar, ejecuta "rojo build" y deja el .rbxl en FILE (necesita Rojo instalado)
  --solo a,b        sube solo esos nombres (sin extension)
  --si-subir N      confirmacion: debe coincidir con el numero de archivos a subir; sin esto es simulacro
  --repetir         vuelve a subir aunque ya haya assetId en --salida
  --consultar       no sube nada: relee la moderacion de los assetId de --salida y reescribe --luau
  --solo-luau       no sube nada: solo reescribe --luau a partir de --salida
"""

import argparse
import json
import mimetypes
import os
import sys
import time
import urllib.error
import urllib.request
import uuid

BASE = "https://apis.roblox.com/assets/v1"


def api_key():
    key = os.environ.get("ROBLOX_API_KEY", "")
    if not key:
        sys.exit("Falta la variable de entorno ROBLOX_API_KEY (exportala en la terminal; no se guarda en archivos).")
    return key


def http(method, url, headers=None, body=None, intentos=5):
    """Peticion con reintentos para 429/5xx. Nunca imprime cabeceras (llevan la clave)."""
    headers = dict(headers or {})
    headers["x-api-key"] = api_key()
    espera = 2.0
    for n in range(intentos):
        req = urllib.request.Request(url, data=body, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                return resp.status, json.loads(resp.read().decode("utf-8") or "{}")
        except urllib.error.HTTPError as e:
            texto = e.read().decode("utf-8", "replace")[:600]
            if e.code in (429, 500, 502, 503, 504) and n < intentos - 1:
                time.sleep(espera)
                espera *= 2
                continue
            return e.code, {"error": texto}
        except urllib.error.URLError as e:
            if n < intentos - 1:
                time.sleep(espera)
                espera *= 2
                continue
            return 0, {"error": f"sin conexion: {e.reason}"}
    return 0, {"error": "reintentos agotados"}


def multipart(campos, archivo):
    """campos: dict nombre->texto. archivo: (nombre_campo, nombre_archivo, bytes, content_type)."""
    borde = "----petrush" + uuid.uuid4().hex
    partes = []
    for nombre, valor in campos.items():
        partes.append(f'--{borde}\r\nContent-Disposition: form-data; name="{nombre}"\r\n\r\n{valor}\r\n'.encode())
    campo, nombre_archivo, datos, tipo = archivo
    partes.append(
        f'--{borde}\r\nContent-Disposition: form-data; name="{campo}"; filename="{nombre_archivo}"\r\nContent-Type: {tipo}\r\n\r\n'.encode()
        + datos
        + b"\r\n"
    )
    partes.append(f"--{borde}--\r\n".encode())
    return b"".join(partes), f"multipart/form-data; boundary={borde}"


def subir(ruta, usuario, tipo):
    """tipo: 'Model' (FBX) o 'Audio' (ogg/mp3)."""
    nombre = os.path.splitext(os.path.basename(ruta))[0]
    ext = os.path.splitext(ruta)[1].lower()
    contenido = {".fbx": "model/fbx", ".ogg": "audio/ogg", ".mp3": "audio/mpeg"}[ext]
    descripcion = (
        "Mascota low-poly de Pet Rush! (modelo propio hecho en Blender)."
        if tipo == "Model"
        else "Musica navideña original de Pet Rush! (compuesta con Python, sin copyright)."
    )
    peticion = {
        "assetType": tipo,
        "displayName": f"PetRush {nombre}"[:50],
        "description": descripcion,
        "creationContext": {"creator": {"userId": str(usuario)}},
    }
    with open(ruta, "rb") as f:
        datos = f.read()
    cuerpo, ctype = multipart({"request": json.dumps(peticion)}, ("fileContent", os.path.basename(ruta), datos, contenido))
    return http("POST", f"{BASE}/assets", {"Content-Type": ctype}, cuerpo)


def esperar(operacion, max_seg=300):
    ruta = operacion.get("path") or f"operations/{operacion.get('operationId')}"
    fin = time.time() + max_seg
    while time.time() < fin:
        codigo, resp = http("GET", f"{BASE}/{ruta}")
        if codigo == 200 and resp.get("done"):
            return codigo, resp
        if codigo not in (200, 404):
            return codigo, resp
        time.sleep(2)
    return 0, {"error": "tiempo de espera agotado"}


def moderacion(asset_id):
    codigo, resp = http("GET", f"{BASE}/assets/{asset_id}")
    if codigo != 200:
        return "desconocido", resp
    estado = (resp.get("moderationResult") or {}).get("moderationState", "desconocido")
    return estado, resp


def escribir_luau(ruta, resultados):
    """Escribe AssetIds.luau con los assetId que existen y no estan rechazados."""
    modelos, audios = {}, {}
    for nombre, r in sorted(resultados.items()):
        asset_id = r.get("assetId")
        if not asset_id or "reject" in str(r.get("moderacion", "")).lower():
            continue
        (audios if r.get("tipo") == "Audio" else modelos)[nombre] = int(asset_id)

    def bloque(d):
        return "".join(f"\t\t{k} = {v},\n" for k, v in d.items())

    texto = (
        "-- AssetIds.luau\n"
        "-- IDs de Roblox de los modelos y la música subidos con Open Cloud.\n"
        "-- ARCHIVO GENERADO por herramientas/subir_assets.py (a partir de privado/assets-ids.json): no lo edites a mano.\n"
        "--   ByFbx: nombre del FBX sin \".fbx\" -> ID del Model (lo usa PetModels).\n"
        "--   Audio: nombre del audio sin extensión -> ID del Audio (lo usa Music).\n"
        "-- Mientras falte un ID, el juego usa la bola de color (mascotas) o no suena nada (música).\n\n"
        "return {\n\tByFbx = {\n" + bloque(modelos) + "\t},\n\tAudio = {\n" + bloque(audios) + "\t},\n}\n"
    )
    with open(ruta, "w", encoding="utf-8") as f:
        f.write(texto)
    print(f"AssetIds.luau escrito: {len(modelos)} modelos, {len(audios)} audios -> {ruta}")


def construir(luau, salida):
    """Ejecuta rojo build con el proyecto que hay junto a AssetIds.luau (PetRush2/default.project.json)."""
    import shutil
    import subprocess

    proyecto = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(luau)), "..", "..", "default.project.json"))
    if not shutil.which("rojo"):
        print("Rojo no esta instalado: ejecuta a mano  rojo build", proyecto, "-o", salida)
        return
    os.makedirs(os.path.dirname(os.path.abspath(salida)), exist_ok=True)
    codigo = subprocess.call(["rojo", "build", proyecto, "-o", salida])
    print("rojo build OK ->" if codigo == 0 else "rojo build FALLO ->", salida)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--carpeta")
    ap.add_argument("--musica")
    ap.add_argument("--usuario")
    ap.add_argument("--salida", required=True)
    ap.add_argument("--luau")
    ap.add_argument("--construir")
    ap.add_argument("--solo")
    ap.add_argument("--si-subir", type=int)
    ap.add_argument("--repetir", action="store_true")
    ap.add_argument("--consultar", action="store_true")
    ap.add_argument("--solo-luau", action="store_true")
    a = ap.parse_args()

    resultados = {}
    if os.path.exists(a.salida):
        with open(a.salida, encoding="utf-8") as f:
            resultados = json.load(f)

    def guardar():
        with open(a.salida, "w", encoding="utf-8") as fh:
            json.dump(resultados, fh, indent=2, ensure_ascii=False)

    if a.solo_luau or a.consultar:
        if a.consultar:
            for nombre, r in resultados.items():
                if r.get("assetId"):
                    estado, _ = moderacion(r["assetId"])
                    r["moderacion"] = estado
                    print(f"{nombre}: assetId={r['assetId']} moderacion={estado}")
            guardar()
        if a.luau:
            escribir_luau(a.luau, resultados)
        if a.construir and a.luau:
            construir(a.luau, a.construir)
        return

    if not a.usuario or not (a.carpeta or a.musica):
        sys.exit("Faltan --usuario y --carpeta y/o --musica")

    # Lista de trabajo: (ruta, tipo, nombre)
    trabajo = []
    if a.carpeta:
        trabajo += [(os.path.join(a.carpeta, f), "Model", os.path.splitext(f)[0]) for f in sorted(os.listdir(a.carpeta)) if f.lower().endswith(".fbx")]
    if a.musica:
        trabajo += [(os.path.join(a.musica, f), "Audio", os.path.splitext(f)[0]) for f in sorted(os.listdir(a.musica)) if f.lower().endswith((".ogg", ".mp3"))]
    if a.solo:
        pedidos = set(a.solo.split(","))
        trabajo = [t for t in trabajo if t[2] in pedidos]
    if not a.repetir:
        trabajo = [t for t in trabajo if not resultados.get(t[2], {}).get("assetId")]

    print(f"Archivos a subir: {len(trabajo)}  (FBX: {sum(t[1] == 'Model' for t in trabajo)}, musica: {sum(t[1] == 'Audio' for t in trabajo)})")
    for ruta, tipo, nombre in trabajo:
        print(f"  - {tipo}: {os.path.basename(ruta)}")
    if a.si_subir is None:
        print(f"SIMULACRO: no se ha subido nada. Para subir de verdad repite el comando anadiendo  --si-subir {len(trabajo)}")
        return
    if a.si_subir != len(trabajo):
        sys.exit(f"--si-subir {a.si_subir} no coincide con {len(trabajo)} archivos. No se sube nada.")

    for ruta, tipo, nombre in trabajo:
        codigo, resp = subir(ruta, a.usuario, tipo)
        if codigo != 200:
            resultados[nombre] = {"tipo": tipo, "error": f"POST {codigo}: {resp.get('error', resp)}"}
            print(f"{nombre}: ERROR al subir ({codigo}) {str(resp.get('error', ''))[:300]}")
            if not any(r.get("assetId") for r in resultados.values()) or codigo in (401, 403):
                break  # clave/permisos: no sigas intentando
            continue
        codigo, op = esperar(resp)
        if codigo != 200 or "error" in op:
            resultados[nombre] = {"tipo": tipo, "error": f"operacion {codigo}: {op}"}
            print(f"{nombre}: ERROR en la operacion: {str(op)[:300]}")
            continue
        r = op.get("response") or {}
        asset_id = r.get("assetId")
        estado = (r.get("moderationResult") or {}).get("moderationState", "desconocido")
        resultados[nombre] = {"tipo": tipo, "assetId": asset_id, "moderacion": estado, "respuestaCompleta": r}
        print(f"{nombre}: assetId={asset_id} moderacion={estado}")
        guardar()

    guardar()
    print("Resultados guardados en", a.salida)
    if a.luau:
        escribir_luau(a.luau, resultados)
        if a.construir:
            construir(a.luau, a.construir)
    else:
        print("Consejo: anade --luau RUTA/AssetIds.luau para escribir los IDs en el juego.")


if __name__ == "__main__":
    main()
