"""Kenney (kenney.nl, bütün kitler CC0) kitlerini önbelleğe açar ve içinden model seçer.

Bu betik siteden İNDİRMEZ: kenney.nl otomatik erişime izin vermiyor (robots.txt). Kiti bir insan tarayıcıdan
indirir (kenney.nl/assets/<kit> sayfasındaki Download); betik o zip'i önbelleğe bir kez açar:
~/.cache/gametegra-assets/kenney/<kit>/        (indirilenler repoya girmez)

    python3 kenney.py car-kit ~/Downloads/kenney_car-kit.zip    # bir kez: açar, klasörü ve modelleri yazar
    python3 kenney.py car-kit [fbx|glb|obj]                     # sonra: klasör ve model adları

    import kenney
    fbx = kenney.model("car-kit", "sedan")                   # model dosyasının yolu (.fbx)
    glb = kenney.model("car-kit", "sedan", "glb")            # başka biçim: glb | obj (kitte varsa)
    tex = kenney.colormap("car-kit")                         # modellerin kullandığı palet dokusu (yoksa None)
    kenney.copy("car-kit", "sedan", "game/models", "araba")  # araba.fbx + araba.png (palet)
    d = kenney.kit("interface-sounds")                       # ses paketi: klasörünü döndürür

Kit adı önbellekteki klasör adıdır; sitedeki adı kullan (car-kit, mini-characters, tower-defense-kit, ...).
Kitin küçük resimleri açılan klasörün Previews/ alt klasöründedir.
"""
import glob
import os
import re
import shutil
import sys
import zipfile

CACHE = os.path.expanduser("~/.cache/gametegra-assets/kenney")


def _path(name):
    if not re.fullmatch(r"[a-z0-9-]+", name):
        raise SystemExit("kenney: kit adı küçük harf, rakam ve tire olmalı: " + name)
    return os.path.join(CACHE, name)


def add(name, zip_path):
    """Elle indirilmiş kit zip'ini önbelleğe açar, klasörünü döndürür."""
    d = _path(name)
    os.makedirs(d, exist_ok=True)
    with zipfile.ZipFile(zip_path) as arsiv:
        arsiv.extractall(d)
    return d


def kit(name):
    """Kitin önbellekteki klasörü; kit eklenmemişse nasıl ekleneceğini söyleyip durur."""
    d = _path(name)
    if not os.path.isdir(d) or not os.listdir(d):
        raise SystemExit("kenney: '%s' önbellekte yok. kenney.nl/assets/%s sayfasından zip'i tarayıcıyla indir, sonra:\n"
                         "  python3 kenney.py %s <indirilen.zip>" % (name, name, name))
    return d


def _dir(name, ext):
    """Models/ altında bu uzantıdaki modelleri tutan klasör (ör. 'FBX format'); yoksa None."""
    hits = sorted(glob.glob(os.path.join(kit(name), "Models", "*", "*." + ext)))
    return os.path.dirname(hits[0]) if hits else None


def models(name, ext="fbx"):
    d = _dir(name, ext)
    return sorted(os.path.splitext(os.path.basename(p))[0] for p in glob.glob(os.path.join(d, "*." + ext))) if d else []


def model(name, item, ext="fbx"):
    d = _dir(name, ext)
    p = os.path.join(d, item + "." + ext) if d else ""
    if not os.path.exists(p):
        raise SystemExit("kenney: model yok: %s/%s.%s (liste: python3 kenney.py %s %s)" % (name, item, ext, name, ext))
    return p


def colormap(name, ext="fbx"):
    d = _dir(name, ext)
    p = sorted(glob.glob(os.path.join(d, "Textures", "*.png"))) if d else []
    return p[0] if p else None


def copy(name, item, dest, new_name=None):
    """FBX'i dest/<ad>.fbx, kitin paletini dest/<ad>.png olarak kopyalar; FBX yolunu döndürür.
    Kitlerin paletleri aynı adı taşıdığı için palet model adıyla kopyalanır. glb / obj dosyası dokusuna
    göreli yolla başvurabilir: onlarda model() yolunu al ve klasörün Textures/ alt klasörünü yanında taşı."""
    os.makedirs(dest, exist_ok=True)
    out = os.path.join(dest, (new_name or item) + ".fbx")
    shutil.copyfile(model(name, item), out)
    tex = colormap(name)
    if tex:
        shutil.copyfile(tex, os.path.splitext(out)[0] + ".png")
    return out


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    ad, ek = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "fbx"
    if ek.lower().endswith(".zip"):
        add(ad, ek)
        ek = "fbx"
    klasor = kit(ad)
    print(klasor)
    adlar = models(ad, ek)
    print(", ".join(adlar) if adlar else "bu uzantıda model yok; klasörde: " + ", ".join(sorted(os.listdir(klasor))))
