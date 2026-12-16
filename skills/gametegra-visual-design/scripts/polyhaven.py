"""Poly Haven (polyhaven.com, bütün varlıklar CC0) indirici. İndirilenler repoya girmez; önbellek:
~/.cache/gametegra-assets/polyhaven/<ad>/

    import polyhaven as ph
    gltf = ph.model("chess_set", "2k")             # .gltf yolu (bin ve dokular yanında)
    maps = ph.texture("dark_wood", "1k")           # {"diff": yol, "nor_gl": yol, "rough": yol, "arm": yol, ...}
    hdr = ph.hdri("studio_small_08", "1k")         # .hdr yolu

Ad aramak:  python3 polyhaven.py models|textures|hdris [kategori]    (en çok indirilen 60 kayıt)

API herkese açık ve ücretsizdir (koşulları: github.com/Poly-Haven/Public-API, ToS.md). Varlıkların kaynağını
oyunun stil dosyasına yaz.
"""
import json
import os
import sys
import urllib.request

CACHE = os.path.expanduser("~/.cache/gametegra-assets/polyhaven")
API = "https://api.polyhaven.com"
UA = {"User-Agent": "gametegra-skills/1.0"}      # API koşulu: istekler yazılımın adını taşır; çatallarsan kendi adını yaz


def _get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=180).read()


def _files(slug):
    d = os.path.join(CACHE, slug)
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, "files.json")
    if not os.path.exists(p):
        with open(p, "wb") as f:
            f.write(_get(f"{API}/files/{slug}"))
    with open(p) as f:
        return d, json.load(f)


def _fetch(url, path):
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(_get(url))
    return path


def model(slug, res="2k"):
    d, f = _files(slug)
    g = f["gltf"][res]["gltf"]
    out = _fetch(g["url"], os.path.join(d, os.path.basename(g["url"])))
    for rel, inc in g.get("include", {}).items():
        rel = os.path.normpath(rel)
        if os.path.isabs(rel) or rel.startswith(".."):       # ağdan gelen yol klasörün dışına çıkmasın
            raise SystemExit("polyhaven: beklenmeyen dosya yolu: " + rel)
        _fetch(inc["url"], os.path.join(d, rel))
    return out


def texture(slug, res="1k", fmt="jpg"):
    d, f = _files(slug)
    out = {}
    for key, v in f.items():
        if isinstance(v, dict) and res in v and fmt in v[res]:
            url = v[res][fmt]["url"]
            out[key.lower()] = _fetch(url, os.path.join(d, os.path.basename(url)))
    out.setdefault("diff", out.get("diffuse"))                # yaygın ad: Diffuse -> diff
    return out


def hdri(slug, res="1k"):
    d, f = _files(slug)
    url = f["hdri"][res]["hdr"]["url"]
    return _fetch(url, os.path.join(d, os.path.basename(url)))


if __name__ == "__main__":
    kind = sys.argv[1] if len(sys.argv) > 1 else "models"
    q = f"{API}/assets?t={kind}" + (f"&c={sys.argv[2]}" if len(sys.argv) > 2 else "")
    items = json.loads(_get(q))
    print("Kaynak: Poly Haven (polyhaven.com), CC0")
    for k, v in sorted(items.items(), key=lambda kv: -kv[1].get("download_count", 0))[:60]:
        print(f"{k:34s} {v.get('polycount', ''):>8} {', '.join(v.get('tags', [])[:6])}")
