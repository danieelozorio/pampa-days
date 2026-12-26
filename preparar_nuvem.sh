# Prepara uma sessão do Claude Code na nuvem para o Pampa Days:
# Blender 5.3 como módulo Python (bpy) e Godot 4.8 com os modelos de exportação
# para Windows, Linux e Web. Cole este conteúdo no "Setup script" do ambiente
# (claude.ai/code → ambiente → Settings), com github.com,
# release-assets.githubusercontent.com e objects.githubusercontent.com liberados na rede.
set -e
pip3 install -q bpy==5.3.1 numpy scipy pillow   # scipy: sitio/lugares.py
if ! godot --version 2>/dev/null | grep -q "^4\.8\.stable"; then
  T=4.8-stable; U=https://github.com/godotengine/godot/releases/download/$T
  W=$(mktemp -d); cd "$W"
  curl -sSfL -o g.zip $U/Godot_v${T}_linux.x86_64.zip
  unzip -oq g.zip && install -m755 Godot_v${T}_linux.x86_64 /usr/local/bin/godot
  curl -sSfL -o t.tpz $U/Godot_v${T}_export_templates.tpz
  D=$HOME/.local/share/godot/export_templates/4.8.stable; mkdir -p "$D"
  unzip -oqj t.tpz 'templates/version.txt' 'templates/windows_*_x86_64*' \
    'templates/linux_*.x86_64' 'templates/web_nothreads_*' -d "$D"
  cd / && rm -rf "$W"
fi
