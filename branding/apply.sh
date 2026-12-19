#!/usr/bin/env bash
# Подменяет название и иконку в исходниках ByeByeDPI. Запуск: bash apply.sh <папка с исходниками>
set -euo pipefail

ROOT="$1"
BR="$(cd "$(dirname "$0")" && pwd)"
RES="$ROOT/app/src/main/res"
MANIFEST="$ROOT/app/src/main/AndroidManifest.xml"
NAME="MukhaProxy"

sudo apt-get install -y librsvg2-bin >/dev/null

# 1. Название приложения
files=$(grep -rlE 'name="app_name"' "$RES" || true)
for f in $files; do
  sed -i -E "s#(<string name=\"app_name\"[^>]*>)[^<]*(</string>)#\1${NAME}\2#" "$f"
done
echo "Название заменено в: $(echo "$files" | wc -w) файлах"

# 2. Какие иконки использует манифест (mipmap или drawable)
icons=$(grep -oE 'android:(icon|roundIcon)="@(mipmap|drawable)/[A-Za-z0-9_]+"' "$MANIFEST" \
        | sed -E 's#.*@([a-z]+)/([A-Za-z0-9_]+)"#\1 \2#' | sort -u || true)
if [ -z "$icons" ]; then
  echo "В манифесте иконки не найдены, беру mipmap ic_launcher"
  icons="mipmap ic_launcher"
fi
echo "Иконки манифеста: $icons"

mkdir -p "$RES/drawable" "$RES/drawable-nodpi"
cp "$BR/mukha_bg.xml" "$RES/drawable/mukha_bg.xml"
rsvg-convert -w 432 -h 432 "$BR/fly_fg.svg" -o "$RES/drawable-nodpi/mukha_fg.png"

declare -A DENS=([mdpi]=48 [hdpi]=72 [xhdpi]=96 [xxhdpi]=144 [xxxhdpi]=192)

while read -r type name; do
  [ -z "$name" ] && continue
  # убрать старые файлы иконки с этим именем
  find "$RES" -type f -path "*/${type}*" \( -name "${name}.xml" -o -name "${name}.png" -o -name "${name}.webp" \) -delete

  # адаптивная иконка для Android 8+
  mkdir -p "$RES/${type}-anydpi-v26"
  cat > "$RES/${type}-anydpi-v26/${name}.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/mukha_bg"/>
    <foreground android:drawable="@drawable/mukha_fg"/>
</adaptive-icon>
XML

  # обычные PNG для старых версий
  for d in "${!DENS[@]}"; do
    mkdir -p "$RES/${type}-${d}"
    rsvg-convert -w "${DENS[$d]}" -h "${DENS[$d]}" "$BR/fly_full.svg" -o "$RES/${type}-${d}/${name}.png"
  done
done <<< "$icons"

echo "Готово: название и иконка заменены."
