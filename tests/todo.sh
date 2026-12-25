#!/bin/sh
# Corre los tres grupos de pruebas a la vez. Sale con error si alguno falla.
cd "$(dirname "$0")/.."
r=0; ids=""
for g in fisica carrera datos; do godot --headless --script res://tests/correr.gd -- $g 2>&1 | grep -E "FALLA|pruebas,|SCRIPT ERROR|  at:" & done
wait
