#!/usr/bin/env bash
# Deponun kendi denetimi: değişiklikten sonra çalıştır. Çıkış kodu 0 = temiz.
#   tools/check.sh
set -uo pipefail
cd "$(dirname "$0")/.."
G=skills/gametegra-godot
U=skills/gametegra-unity
L=skills/gametegra-lead
V=skills/gametegra-visual-design
ROLES="$L skills/gametegra-game-design $V skills/gametegra-test"
bad=0
fail() { echo "HATA: $*" >&2; bad=1; }

LUAC="$(command -v luac5.4 || command -v luac || true)"
LUA="$(command -v lua5.4 || command -v lua || true)"
if [ -n "$LUAC" ] && "$LUAC" -v 2>&1 | grep -q 'Lua 5\.4'; then
  for f in "$G"/template/game/*.lua "$G"/template/dev/*.lua tools/*.lua; do
    "$LUAC" -p "$f" || fail "Lua sözdizimi: $f"
  done
else
  echo "atlandı: Lua 5.4 derleyicisi (luac5.4) yok, sözdizimi denetlenmedi"
fi
if [ -n "$LUA" ] && "$LUA" -v 2>&1 | grep -q 'Lua 5\.4'; then
  "$LUA" tools/mock_test.lua || fail "SDK taklidinin testleri"
else
  echo "atlandı: Lua 5.4 (lua5.4) yok, SDK taklidinin testleri koşmadı"
fi

for f in skills/*/scripts/*.py "$G"/template/tools/*.py; do
  python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1])' "$f" \
    || fail "Python sözdizimi: $f"
done
for f in skills/*/scripts/*.sh "$G"/template/tools/*.sh tools/*.sh; do
  bash -n "$f" || fail "kabuk sözdizimi: $f"
done

# Ortak dosyalar altı beceride de aynı kopya olmalı (asıl: Godot becerisi).
for s in "$U" $ROLES; do
  for f in references/sdk.md references/multiplayer.md references/offline.md references/depth.md \
           references/design.md references/performance.md scripts/kenney.py scripts/polyhaven.py scripts/sheet.py; do
    cmp -s "$G/$f" "$s/$f" || fail "ortak kopya farklı: $s/$f"
  done
done
# Rol becerilerinde motora özgü dosyaların yerinde kısa bir yönlendirme durur;
# görsel tasarım becerisi iki motorun 3B başvurusunu da taşır.
for s in $ROLES; do
  cmp -s "$L/references/platform.md" "$s/references/platform.md" || fail "yönlendirme farklı: $s/references/platform.md"
done
for s in skills/gametegra-game-design skills/gametegra-test; do
  cmp -s "$L/references/3d.md" "$s/references/3d.md" || fail "yönlendirme farklı: $s/references/3d.md"
done
cmp -s "$G/references/3d.md" "$V/references/3d-godot.md" || fail "kopya farklı: $V/references/3d-godot.md"
cmp -s "$U/references/3d.md" "$V/references/3d-unity.md" || fail "kopya farklı: $V/references/3d-unity.md"

python3 - <<'PY' || bad=1
import os, re, sys
bad = 0
def err(msg):
    global bad
    print("HATA: " + msg, file=sys.stderr); bad = 1

# Her beceri skills/<ad>/ klasörüdür ve kökünde SKILL.md durur. Başka yerde SKILL.md olmaz: beceri okuyan
# araçlar en yakın SKILL.md'nin klasörünü beceri sayar, kökteki bir SKILL.md bütün depoyu sahiplenirdi.
names = sorted(d for d in os.listdir("skills") if os.path.isdir(os.path.join("skills", d)))
found = sorted(os.path.join(r, n) for r, _, fs in os.walk(".") if ".git" not in r.split(os.sep)
               for n in fs if n == "SKILL.md")
if found != sorted(os.path.join(".", "skills", d, "SKILL.md") for d in names):
    err(f"SKILL.md yerleri beklenenden farklı: {found}")
for d in names:
    root = os.path.join("skills", d)
    path = os.path.join(root, "SKILL.md")
    if not os.path.exists(path):
        continue
    head = re.match(r'---\nname: ([a-z0-9][a-z0-9-]{0,63})\ndescription: "([^"\\\n]+)"\n---\n',
                    open(path, encoding="utf-8").read())
    if not head:
        err(f"SKILL.md başlığı bozuk (ad: küçük harf, rakam, tire; açıklama: tek satır, çift tırnak): {path}")
        continue
    if head.group(1) != d:
        err(f"beceri adı klasör adıyla aynı değil: {path}")
    if len(head.group(2)) > 1024:
        err(f"açıklama 1024 karakteri aşıyor ({len(head.group(2))}): {path}")
    files = [os.path.join(r, n) for r, _, fs in os.walk(root) for n in fs]
    if len(files) > 100:
        err(f"beceri 100 dosyayı aşıyor ({len(files)}): {root}")
    size = sum(os.path.getsize(f) for f in files)
    if size > 1 << 20:
        err(f"beceri 1 MiB'ı aşıyor ({size} bayt): {root}")
    for f in files:
        if os.path.basename(f).startswith(".") or len(os.path.relpath(f, root)) > 200:
            err(f"dosya adı uygun değil: {f}")

# Göreli bağlantılar var olan dosyaya gitmeli, beceri klasörünün dışına çıkmamalı; anılan betik becerinin içinde olmalı.
for root, _, files in os.walk("."):
    parts = root.split(os.sep)
    if ".git" in parts:
        continue
    skill = os.path.join(*parts[:3]) if len(parts) >= 3 and parts[1] == "skills" else None
    for name in files:
        if not name.endswith(".md"):
            continue
        path = os.path.join(root, name)
        text = open(path, encoding="utf-8").read()
        for target in re.findall(r"\]\(([^)#\s]+)(?:#[^)]*)?\)", text):
            if re.match(r"[a-z]+://|mailto:", target):
                continue
            if ".." in target.split("/") and root != ".":
                err(f"beceri dışına bağlantı: {path} -> {target}")
            if not os.path.exists(os.path.join(root, target)):
                err(f"kırık bağlantı: {path} -> {target}")
        if skill:
            for script in sorted(set(re.findall(r"(?<![\w/])(?:<skill>/)?scripts/([\w-]+\.(?:py|sh))", text))):
                if not os.path.exists(os.path.join(skill, "scripts", script)):
                    err(f"beceride olmayan betik anılıyor: {path} -> scripts/{script}")
sys.exit(bad)
PY

[ "$bad" = 0 ] && echo "denetim: temiz"
exit "$bad"
