#!/bin/bash
# Gera uma exportação só para captura, com o jogador em x,z e zoom.
# uso: build_captura.sh <projeto> <saida_web> x z zoom
set -e
P=$1; OUT=$2; X=$3; Z=$4; ZO=$5
rm -rf /tmp/shotproj && cp -r "$P" /tmp/shotproj
python3 -I - "$X" "$Z" <<'PY'
import json,sys
p='/tmp/shotproj/dados/mapa.json'; d=json.load(open(p))
d['player']['x']=float(sys.argv[1]); d['player']['z']=float(sys.argv[2])
json.dump(d,open(p,'w'))
PY
sed -i "s/^var zoom_u := 1.0/var zoom_u := $ZO/" /tmp/shotproj/scripts/main.gd
if [ -n "$6" ]; then sed -i "s/	var nome := (\"correr\" if corre else \"andar\") if mv else \"parado\"/	var nome := \"$6\"/" /tmp/shotproj/scripts/main.gd; grep -n "var nome :=" /tmp/shotproj/scripts/main.gd; fi
mkdir -p "$OUT"
sed -i "s|export_path=.*|export_path=\"$OUT/index.html\"|" /tmp/shotproj/export_presets.cfg
/tmp/godot --headless --path /tmp/shotproj --import >/dev/null 2>&1
/tmp/godot --headless --path /tmp/shotproj --export-release Web >/dev/null 2>&1
ls "$OUT" | wc -l
