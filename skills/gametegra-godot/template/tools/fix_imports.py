#!/usr/bin/env python3
"""Import ayarlarini sabitler (godot --import sonrasi calistir, sonra tekrar import).

- Dokular (game/textures/*): kayipsiz (VRAM sikistirma yok) + mipmap. Kucuk UI ikonlari
  icin iyi; tek .pck hem iOS hem Android'de ayni veriyi kullanir.
- BUYUK dokular (game/textures/vram/*): VRAM sikistirma (compress/mode=2, ETC2/ASTC). Tam
  ekran arka plan, atlas, >= 512 px dokular buraya. Android'de VRAM/fill-rate kazandirir;
  duz renkte bant riski dusuktur. Ayrinti: references/performance.md "Doku yukleme ve VRAM".
- Adinda "loop" ya da "engine" gecen WAV: kusursuz dongu (loop_mode=2).
"""
import glob
import os
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game")
changed = 0


def patch(path, repl):
    global changed
    s = open(path).read()
    o = s
    for k, v in repl.items():
        s = re.sub(rf"^{re.escape(k)}=.*$", f"{k}={v}", s, flags=re.M)
    if s != o:
        open(path, "w").write(s)
        changed += 1


# Kucuk UI dokulari: kayipsiz. (vram/ alt klasoru haric)
for p in glob.glob(os.path.join(ROOT, "textures", "*.png.import")):
    patch(p, {"compress/mode": "0", "mipmaps/generate": "true", "detect_3d/compress_to": "0"})
# Buyuk dokular: VRAM sikistirma (opsiyonel; game/textures/vram/ altina koyulanlar).
for p in glob.glob(os.path.join(ROOT, "textures", "vram", "*.png.import")):
    patch(p, {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0"})
for p in glob.glob(os.path.join(ROOT, "sounds", "*.wav.import")):
    if "loop" not in os.path.basename(p) and "engine" not in os.path.basename(p):
        continue
    patch(p, {"edit/loop_mode": "2", "edit/loop_begin": "0", "edit/loop_end": "-1"})
print("guncellenen .import:", changed)
