#!/usr/bin/env bash
# Yeni GameTegra Godot oyunu iskeleti.
#
#   <skill>/scripts/new_game.sh <hedef-klasör> "Görünen Ad"
#   örnek: new_game.sh ~/oyunlar/kule-savunma "Kule Savunma"
#
# Hedef klasörde çalışır halde bir proje kurar: kernel kalıbı, masaüstü çalıştırıcısı (dev/), paketleme ve
# denetim araçları (tools/), şablon sahne + Main.lua, miniapp.yaml. Godot PATH'teyse import eder.
#
# Masaüstü çalıştırıcısı üçüncü taraf bir eklenti ister: Lua GDExtension 0.8.2 (MIT, github.com/gilzoide/lua-gdextension).
# Eklenti yalnız geliştirme içindir, pakete girmez. Betik onu yayın sayfasından indirir ve sha256 özetini denetler;
# indirmesini istemiyorsan elindeki kopyayı ver:  LUA_ADDON=/yol/addons/lua-gdextension new_game.sh ...
set -euo pipefail

DEST="${1:?hedef klasör gerekli (örnek: ~/oyunlar/kule-savunma)}"
TITLE="${2:?görünen ad gerekli (örnek: \"Kule Savunma\")}"
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
ADDON_URL="https://github.com/gilzoide/lua-gdextension/releases/download/0.8.2/lua-gdextension.zip"
ADDON_SHA256="51f012dd8f53b2c8e44c6910a5d675614e3151f85f61055d24a9dce9eb0f2443"

[ -e "$DEST" ] && { echo "HATA: $DEST zaten var" >&2; exit 1; }
case "$TITLE" in *'"'*|*'\'*) echo "HATA: görünen adda çift tırnak ya da ters bölü olamaz" >&2; exit 1 ;; esac
if [ -n "${LUA_ADDON:-}" ] && [ ! -f "$LUA_ADDON/luagdextension.gdextension" ]; then
  echo "HATA: LUA_ADDON bir lua-gdextension klasörü değil: $LUA_ADDON" >&2; exit 1
fi
mkdir -p "$DEST"
DEST="$(cd "$DEST" && pwd)"
cp -R "$SKILL/template/." "$DEST/"
mkdir -p "$DEST/game/textures" "$DEST/game/sounds" "$DEST/game/fonts" "$DEST/addons"
TITLE="$TITLE" python3 - "$DEST/project.godot" <<'PY'
import os, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read().replace("__NAME__", os.environ["TITLE"])
open(p, "w", encoding="utf-8").write(s)
PY
chmod +x "$DEST/tools/"*.sh "$DEST/tools/"*.py

cat > "$DEST/miniapp.yaml" <<YAML
name: "$TITLE"
orientation: "portrait"
runtime:
  kind: native
  name: godot
  engine: "4.6"
  api: 2
  entry: "main.tscn"
YAML

if [ -n "${LUA_ADDON:-}" ]; then
  cp -R "$LUA_ADDON" "$DEST/addons/lua-gdextension"
else
  TMP="$(mktemp -d)"
  trap 'rm -rf "${TMP:?}"' EXIT
  echo "Lua GDExtension 0.8.2 indiriliyor (yaklaşık 56 MB)…"
  curl -fsSL -o "$TMP/l.zip" "$ADDON_URL"
  got="$( (sha256sum "$TMP/l.zip" 2>/dev/null || shasum -a 256 "$TMP/l.zip") | cut -d' ' -f1)"
  [ "$got" = "$ADDON_SHA256" ] || { echo "HATA: indirilen eklentinin özeti beklenenle uyuşmuyor ($got); kullanılmadı" >&2; exit 1; }
  unzip -q "$TMP/l.zip" -d "$TMP"
  cp -R "$TMP/addons/lua-gdextension" "$DEST/addons/"
fi

if command -v "$GODOT" >/dev/null 2>&1; then
  # İlk import'ta eklenti kaydolurken Godot çökebiliyor (4.6.1'de görüldü); ikinci import temiz geçer
  ( "$GODOT" --headless --path "$DEST" --import || true ) >/dev/null 2>&1
  ( "$GODOT" --headless --path "$DEST" --import || true ) >/dev/null 2>&1
else
  echo "UYARI: Godot bulunamadı ($GODOT); import edilmedi. GODOT=/yol/Godot ile yeniden çalıştır ya da kendin import et." >&2
fi
echo "Hazır: $DEST"
echo "Çalıştır: $GODOT --path \"$DEST\" -- --size=540x1200"
echo "Paket:    \"$DEST/tools/build.sh\""
