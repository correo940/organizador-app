#!/bin/sh
# Juega las batallas de prueba en 4 procesos y escribe tools/equilibrio.md.
# Uso: GODOT=/ruta/godot tools/equilibrio.sh [guardar]
# Para probar valores sin tocar el juego: AJUSTES='{"milicia":{"dmg":9}}'
cd "$(dirname "$0")/.." || exit 1
run() { "${GODOT:-godot}" --headless --fixed-fps 30 --path . res://tools/sim.tscn -- "$@"; }
pids=""
for i in 0 1 2 3; do
	run "parte=$i/4" ${AJUSTES:+"ajustes=$AJUSTES"} > /dev/null 2>&1 &
	pids="$pids $!"
done
for p in $pids; do wait "$p" || { echo "Ha fallado una parte de la simulación"; exit 1; }; done
run informe=4 "$@"
