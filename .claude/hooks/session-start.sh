#!/bin/bash
# Começo de cada sessão na nuvem: garante Blender e Godot e traz o main mais recente,
# para cada um ver na hora o que o outro já juntou no main.
set -uo pipefail
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}"

# Ferramentas (o setup script do ambiente já faz isso; aqui é a rede de segurança)
if ! godot --version 2>/dev/null | grep -q "^4\.8\.stable" || ! python3 -c 'import bpy, scipy' 2>/dev/null; then
  bash preparar_nuvem.sh >/dev/null 2>&1 \
    || echo "Aviso: preparar_nuvem.sh falhou; rode 'bash preparar_nuvem.sh' para ver o erro."
fi

# Trazer o main
if ! git fetch -q origin main 2>/dev/null; then
  echo "Aviso: não consegui buscar o origin/main. Faça git fetch origin main antes de mexer."
  exit 0
fi
novos=$(git log --no-merges --format='%h %an: %s' HEAD..origin/main | head -20)
[ -z "$novos" ] && { echo "Branch em dia com o main."; exit 0; }
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "O main tem mudanças novas, mas há mudanças locais sem commit; não juntei. Novidades do main:"
  echo "$novos"
elif git merge -q --no-edit origin/main >/dev/null 2>&1; then
  echo "Juntei o main mais recente neste branch. Novidades:"
  echo "$novos"
else
  git merge --abort 2>/dev/null
  echo "O main tem mudanças que conflitam com este branch; não juntei. Resolva com git merge origin/main. Novidades:"
  echo "$novos"
fi
exit 0
