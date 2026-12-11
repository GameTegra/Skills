#!/usr/bin/env bash
# GameTegra native paketi -> build/<klasör-adı>.zip
#
#   tools/build.sh                 # godot PATH'te değilse: GODOT=/yol/Godot tools/build.sh
#
# Temiz bir kopyada (addons/, dev/, tools/ olmadan) Godot 4.6.1 ile .pck üretir, içeriğini denetler ve
# paketi kurar:
#   miniapp.yaml
#   bundles/android/game.pck
#   bundles/ios/game.pck
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="$(basename "$ROOT")"
GODOT="${GODOT:-godot}"
OUT="$ROOT/build"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/${NAME}-stage.XXXXXX")"
trap 'rm -rf "${STAGE:?}"' EXIT

command -v "$GODOT" >/dev/null 2>&1 || { echo "HATA: Godot bulunamadı ($GODOT). GODOT=/yol/Godot ile ver." >&2; exit 1; }
ver="$("$GODOT" --version)"
case "$ver" in
  4.6.1.*) ;;
  *) echo "HATA: Godot 4.6.1 gerekli, bulunan: $ver" >&2; exit 1 ;;
esac
[ -f "$ROOT/miniapp.yaml" ] || { echo "HATA: miniapp.yaml yok" >&2; exit 1; }

echo "==> Temiz kopya: $STAGE"
rsync -a --exclude addons --exclude dev --exclude tools --exclude build --exclude .godot \
  --exclude '*.zip' --exclude .DS_Store --exclude 'logo.png*' --exclude README.md "$ROOT/" "$STAGE/"
# Paketteki project.binary masaüstü çalıştırıcısını göstermesin
python3 - "$STAGE/project.godot" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = re.sub(r"(?m)^run/main_scene=.*$", 'run/main_scene="res://game/main.tscn"', s)
open(p, "w", encoding="utf-8").write(s)
PY

echo "==> Import"
"$GODOT" --headless --path "$STAGE" --import >/dev/null 2>&1 || true

mkdir -p "$STAGE/_out" "$OUT"
fail=0
check() {  # $1 = pck: içinde ne var, ne olmamalı
  python3 "$ROOT/tools/pck_list.py" "$1" > "$STAGE/_out/list.txt"
  cat "$STAGE/_out/list.txt"
  if grep -E '\.(gd|gdc|cs|so|dll|dylib|exe|sh|apk|gdextension)$' "$STAGE/_out/list.txt"; then echo "HATA: yasaklı dosya" >&2; fail=1; fi
  if grep -qE '^ *[0-9]+  (res://)?kernel/' "$STAGE/_out/list.txt"; then echo "HATA: kernel/ pakete girmiş" >&2; fail=1; fi
  # giriş sahnesi ve sahnedeki her lua_path pakette olmalı (yoksa oyun boş açılır: include_filter="*.lua")
  local luas f
  luas=$(grep -o 'lua_path = "res://game/[^"]*"' "$ROOT/game/main.tscn" | sed 's#.*res://game/##; s#"##')
  [ -n "$luas" ] || { echo "HATA: main.tscn'de lua_path yok" >&2; fail=1; }
  for f in main.tscn $luas; do
    grep -qE "^ *[0-9]+  (res://)?game/$f\$" "$STAGE/_out/list.txt" || { echo "HATA: res://game/$f pakette yok" >&2; fail=1; }
  done
  # varlıklar game/ dışında olmamalı (motorun .godot/ ve project.binary dosyaları hariç)
  if grep -vE '^ *[0-9]+  (res://)?(game/|\.godot/|project\.binary$)|^godot ' "$STAGE/_out/list.txt"; then echo "HATA: game/ dışında dosya" >&2; fail=1; fi
}

PKG="$STAGE/_pkg"
mkdir -p "$PKG"
cp "$ROOT/miniapp.yaml" "$PKG/"
made=0
for pair in Android:android iOS:ios; do
  preset="${pair%%:*}"; dir="${pair##*:}"
  echo "==> Export PCK ($preset)"
  if "$GODOT" --headless --path "$STAGE" --export-pack "$preset" "$STAGE/_out/$dir.pck" >"$STAGE/_out/$dir.log" 2>&1 \
     && [ -s "$STAGE/_out/$dir.pck" ]; then
    check "$STAGE/_out/$dir.pck"
    mkdir -p "$PKG/bundles/$dir"                       # boş platform klasörü paketi reddettirir: yalnız çıkan girer
    cp "$STAGE/_out/$dir.pck" "$PKG/bundles/$dir/game.pck"
    made=$((made + 1))
  else
    echo "UYARI: $preset dışa aktarılamadı; bu platform pakete girmiyor. Çıktının sonu:" >&2
    tail -n 5 "$STAGE/_out/$dir.log" >&2 || true
  fi
done
[ "$made" -gt 0 ] || { echo "HATA: hiçbir platform dışa aktarılamadı; paket yok" >&2; exit 1; }
[ $fail -eq 0 ] || exit 1

echo "==> Zip"
(cd "$PKG" && zip -qr -X "$STAGE/_out/paket.zip" miniapp.yaml bundles)
mv -f "$STAGE/_out/paket.zip" "$OUT/$NAME.zip"
size=$(wc -c < "$OUT/$NAME.zip")
echo "==> Hazır: $OUT/$NAME.zip ($((size / 1024)) KB, $made platform)"
unzip -l "$OUT/$NAME.zip"
