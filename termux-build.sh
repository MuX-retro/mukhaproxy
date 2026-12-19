#!/data/data/com.termux/files/usr/bin/bash
# Запуск в Termux из папки, куда распакован zip:  bash termux-build.sh
set -e
cd "$(dirname "$0")"

pkg install -y git gh unzip

if ! gh auth status >/dev/null 2>&1; then
  echo "Сейчас войдём в GitHub: выбери GitHub.com, HTTPS, Login with a web browser."
  gh auth login
fi
gh auth setup-git

git config --global user.name  "${GIT_NAME:-mukhaproxy}"
git config --global user.email "${GIT_EMAIL:-mukhaproxy@users.noreply.github.com}"

REPO=mukhaproxy
if [ ! -d .git ]; then
  git init -b main
  git add .
  git commit -m "MukhaProxy: сборка"
  gh repo create "$REPO" --public --source=. --push
else
  git add .
  git commit -m "обновление" || true
  git push
fi

echo "Запускаю сборку на GitHub…"
gh workflow run build.yml
sleep 8
RUN=$(gh run list --workflow=build.yml --limit 1 --json databaseId -q '.[0].databaseId')
gh run watch "$RUN" --exit-status || { echo "Сборка упала. Лог: gh run view $RUN --log-failed | tail -60"; exit 1; }

OUT="$HOME/storage/downloads/MukhaProxy"
mkdir -p "$OUT" 2>/dev/null || OUT="$HOME/MukhaProxy"
gh run download "$RUN" -n MukhaProxy-apk -D "$OUT"
echo "Готово. APK тут: $OUT"
find "$OUT" -name '*.apk'
