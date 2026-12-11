#!/usr/bin/env python3
"""
revisar_glifos.py - Busca simbolos que la fuente de Roblox suele dibujar como recuadro blanco.

Heuristica: marca los caracteres de los bloques de simbolos/dingbats (U+2190-U+2BFF), el selector de
variacion U+FE0F y los emoji "nuevos" (U+1F6D0 en adelante salvo el bloque de banderas y U+1F900+).
Uso:  python3 revisar_glifos.py [carpeta]      (por defecto ../src). Sale con codigo 1 si encuentra alguno.
"""
import glob
import os
import sys

raiz = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
malos = 0
for ruta in sorted(glob.glob(os.path.join(raiz, "**", "*.luau"), recursive=True)):
    with open(ruta, encoding="utf-8") as f:
        for n, linea in enumerate(f, 1):
            for ch in linea:
                o = ord(ch)
                if 0x2190 <= o <= 0x2BFF or o == 0xFE0F or 0x1F6D0 <= o <= 0x1F6FF or o >= 0x1F900:
                    print(f"{os.path.relpath(ruta, raiz)}:{n}: U+{o:04X} {ch!r}")
                    malos += 1
print("Simbolos de riesgo:", malos)
sys.exit(1 if malos else 0)
