#!/usr/bin/env python3
"""Revisa que cada pieza de la lista de shared/HudGroups.luau se registre en el cliente con
HUD.Register("Nombre", ...) y que no se registre nada que no este en la lista.
Uso (desde PetRush2/):  python3 tools/revisar_hud.py
"""
import pathlib
import re
import sys

raiz = pathlib.Path(__file__).resolve().parent.parent
lista = re.findall(r'\{ Name = "(\w+)", Group = "(\w+)" \}', (raiz / "src/shared/HudGroups.luau").read_text(encoding="utf-8"))
nombres = {n for n, _ in lista}
registrados = {}
for f in (raiz / "src/client").glob("*.luau"):
    for n in re.findall(r'HUD\.Register\("(\w+)"', f.read_text(encoding="utf-8")):
        registrados.setdefault(n, []).append(f.name)

errores = 0
for n in sorted(nombres - set(registrados)):
    print("FALTA registrar:", n)
    errores += 1
for n in sorted(set(registrados) - nombres):
    print("NO esta en la lista:", n, registrados[n])
    errores += 1
for n, fs in sorted(registrados.items()):
    if len(fs) > 1:
        print("Registrado mas de una vez:", n, fs)
        errores += 1
print(f"Piezas en la lista: {len(nombres)}, registradas: {len(registrados)}, errores: {errores}")
sys.exit(1 if errores else 0)
