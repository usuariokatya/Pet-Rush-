#!/usr/bin/env python3
"""
subir_assets.py - Sube FBX a Roblox con Open Cloud (Assets API) y guarda los assetId en un archivo local.

La clave NO se escribe aqui: se lee de la variable de entorno ROBLOX_API_KEY y nunca se imprime ni se guarda.
Solo usa la libreria estandar de Python 3.

Permisos de la clave (Creator Hub -> Open Cloud -> API Keys): Assets API con "asset:read" y "asset:write",
y tu IP permitida (o 0.0.0.0/0 si no la restringes).

Uso (desde cualquier carpeta):
  export ROBLOX_API_KEY="..."            # en tu terminal, nunca en un archivo
  python3 subir_assets.py --carpeta RUTA/mascotas-fbx --usuario 123456789 --salida RUTA/assets-ids.json --solo gominola,reno_comun --si-subir 2
  python3 subir_assets.py --carpeta RUTA/mascotas-fbx --usuario 123456789 --salida RUTA/assets-ids.json --si-subir 27

Opciones:
  --carpeta DIR     carpeta con los .fbx
  --usuario ID      tu userId de Roblox (creador del asset)
  --salida FILE     JSON local con los resultados (ponlo FUERA del repo o en un archivo ignorado por git)
  --solo a,b        sube solo esos nombres (sin .fbx)
  --si-subir N      confirmacion: debe ser igual al numero de archivos que se van a subir; sin esto solo lista (simulacro)
  --repetir         vuelve a subir aunque ya haya assetId en --salida (por defecto se salta lo ya subido)
  --consultar       no sube nada: vuelve a leer el estado de moderacion de los assetId de --salida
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


def subir(ruta, usuario):
    nombre = os.path.splitext(os.path.basename(ruta))[0]
    peticion = {
        "assetType": "Model",
        "displayName": f"PetRush {nombre}"[:50],
        "description": "Mascota low-poly de Pet Rush! (modelo propio hecho en Blender).",
        "creationContext": {"creator": {"userId": str(usuario)}},
    }
    with open(ruta, "rb") as f:
        datos = f.read()
    cuerpo, tipo = multipart({"request": json.dumps(peticion)}, ("fileContent", os.path.basename(ruta), datos, "model/fbx"))
    return http("POST", f"{BASE}/assets", {"Content-Type": tipo}, cuerpo)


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


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--carpeta")
    ap.add_argument("--usuario")
    ap.add_argument("--salida", required=True)
    ap.add_argument("--solo")
    ap.add_argument("--si-subir", type=int)
    ap.add_argument("--repetir", action="store_true")
    ap.add_argument("--consultar", action="store_true")
    a = ap.parse_args()

    resultados = {}
    if os.path.exists(a.salida):
        with open(a.salida, encoding="utf-8") as f:
            resultados = json.load(f)

    if a.consultar:
        for nombre, r in resultados.items():
            if r.get("assetId"):
                estado, _ = moderacion(r["assetId"])
                r["moderacion"] = estado
                print(f"{nombre}: assetId={r['assetId']} moderacion={estado}")
        with open(a.salida, "w", encoding="utf-8") as f:
            json.dump(resultados, f, indent=2, ensure_ascii=False)
        return

    if not a.carpeta or not a.usuario:
        sys.exit("Faltan --carpeta y --usuario")
    archivos = sorted(f for f in os.listdir(a.carpeta) if f.lower().endswith(".fbx"))
    if a.solo:
        pedidos = set(a.solo.split(","))
        archivos = [f for f in archivos if os.path.splitext(f)[0] in pedidos]
    if not a.repetir:
        archivos = [f for f in archivos if not resultados.get(os.path.splitext(f)[0], {}).get("assetId")]

    print(f"Archivos a subir: {len(archivos)}")
    for f in archivos:
        print("  -", f)
    if a.si_subir is None:
        print("SIMULACRO: no se ha subido nada. Repite con --si-subir", len(archivos))
        return
    if a.si_subir != len(archivos):
        sys.exit(f"--si-subir {a.si_subir} no coincide con {len(archivos)} archivos. No se sube nada.")

    for f in archivos:
        nombre = os.path.splitext(f)[0]
        codigo, resp = subir(os.path.join(a.carpeta, f), a.usuario)
        if codigo != 200:
            resultados[nombre] = {"error": f"POST {codigo}: {resp.get('error', resp)}"}
            print(f"{nombre}: ERROR al subir ({codigo}) {resp.get('error', '')[:300]}")
            break  # si falla la primera subida lo normal es un problema de clave/permisos: paramos
        codigo, op = esperar(resp)
        if codigo != 200 or "error" in op:
            resultados[nombre] = {"error": f"operacion {codigo}: {op}"}
            print(f"{nombre}: ERROR en la operacion: {str(op)[:300]}")
            continue
        r = op.get("response") or {}
        asset_id = r.get("assetId")
        estado = (r.get("moderationResult") or {}).get("moderationState", "desconocido")
        resultados[nombre] = {"assetId": asset_id, "moderacion": estado, "respuestaCompleta": r}
        print(f"{nombre}: assetId={asset_id} moderacion={estado}")
        with open(a.salida, "w", encoding="utf-8") as fh:
            json.dump(resultados, fh, indent=2, ensure_ascii=False)

    with open(a.salida, "w", encoding="utf-8") as fh:
        json.dump(resultados, fh, indent=2, ensure_ascii=False)
    print("Resultados guardados en", a.salida)


if __name__ == "__main__":
    main()
