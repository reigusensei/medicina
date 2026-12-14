#!/bin/bash
# Urcă Cognito pe GitHub, în trei depozite PRIVATE (Octopus, 14.12).
set -euo pipefail
M="$HOME/Desktop/Medicina"

gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git

urca() {
  local dir="$1" nume="$2"
  echo; echo "=== $nume ($dir) ==="
  cd "$dir"
  git add -A
  git diff --cached --quiet || git commit -q -m "Starea curentă, înainte de GitHub"
  if ! git remote get-url origin >/dev/null 2>&1; then
    gh repo create "$nume" --private --source=. --remote=origin
  fi
  git push -u origin --all
}

# 1. Aplicația: întâi starea din Tyto-nou (ramura interfata-noua), apoi ambele ramuri
cd "$M/Tyto-nou"; git add -A
git diff --cached --quiet || git commit -q -m "Starea curentă, înainte de GitHub"
urca "$M/Cognito/Aplicatia" cognito-aplicatia

# Bazele de date, ca text (copie doar pentru citire; se refac cu: sqlite3 X.db < X.sql)
T="$(mktemp -d)"
sqlite3 "$M/Cognito/Sistem/cognito.db" ".backup '$T/cognito.db'"
sqlite3 "$M/Cognito/Lucru/rtk/evidenta.db" ".backup '$T/evidenta.db'"
sqlite3 "$T/cognito.db" .dump > "$M/Cognito/Sistem/cognito.sql"
sqlite3 "$T/evidenta.db" .dump > "$M/Cognito/Sistem/rtk_evidenta.sql"
rm -rf "$T"
grep -q "ERROR" "$M/Cognito/Sistem/cognito.sql" && { echo "Copia bazei a eșuat"; exit 1; }
echo "Bazele salvate: $(du -h "$M/Cognito/Sistem/cognito.sql" "$M/Cognito/Sistem/rtk_evidenta.sql" | tr '\n' ' ')"

# 2. Sistemul (protocoale, scripturi, hartă, texte, date text și bazele ca .sql; fără Lucru/)
urca "$M/Cognito" cognito

# 3. Atelierul (coada, dirijorul, planul)
urca "$M/Atelier" cognito-atelier

# 4. Restul folderului Medicina (Biblioteca, copiile, testerii, imaginile)
cd "$M"
[ -d .git ] || git init -q -b main
cat > .gitignore <<'IGN'
# Depozitele proprii, urcate separat
Cognito/
Atelier/
Tyto-nou/
.claude/
.DS_Store
IGN
urca "$M" medicina

echo; echo "Gata. Depozitele tale:"; gh repo list --limit 10
