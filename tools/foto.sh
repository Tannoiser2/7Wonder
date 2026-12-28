#!/bin/bash
# Fotografie dell'interfaccia: tools/foto.sh LARGxALT cartella scena [avversari] [seme]
cd "$(dirname "$0")/.."
xvfb-run -a -s "-screen 0 ${1%x*}x${1#*x}x24" godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto.gd -- "$@" 2>&1 | grep -E "SCRIPT|ERROR|foto " | grep -v -E "ALSA|vsync|audio|status < 0|rp_texture"
