#!/bin/sh
# Corre todas las pruebas a la vez. Sale con error si alguno falla.
cd "$(dirname "$0")/.."
r=0; ids=""
for g in fisica carrera datos; do godot --headless --script res://tests/correr.gd -- $g 2>&1 | grep -E "FALLA|pruebas,|ofertas de|SCRIPT ERROR|  at:" & done
godot --headless --script res://tests/calidad.gd 2>&1 | grep -E "MAL|fallas|SCRIPT ERROR|  at:" &
wait
