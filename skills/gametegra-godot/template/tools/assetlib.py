"""Varlık üretici yardımcıları: WAV sentezi ve PIL dokuları. numpy ve Pillow ister.

Hazır ses ve model için önce ücretsiz kaynaklara bak (references/design.md "Ücretsiz varlık kaynakları");
bunlar bulunamayan küçük efektler ve simgeler içindir.
"""
import os
import wave

import numpy as np
from PIL import Image, ImageDraw

SR = 22050
rng = np.random.default_rng(7)


def save_wav(path, data):
    data = np.clip(data, -1, 1)
    pcm = (data * 32000).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def tt(sec):
    return np.arange(int(SR * sec)) / SR


def shaped_noise(n, lo, hi):
    """Frekans alaninda bant gecirgen gurultu (dairesel => kusursuz dongu)."""
    spec = np.fft.rfft(rng.normal(0, 1, n))
    f = np.fft.rfftfreq(n, 1 / SR)
    mask = np.exp(-((np.log(np.maximum(f, 1)) - np.log(np.sqrt(lo * hi))) ** 2) / (2 * (np.log(hi / lo) / 2.5) ** 2))
    out = np.fft.irfft(spec * mask, n)
    return out / (np.abs(out).max() + 1e-9)


def engine_loop(base=55, rough=0.55, sec=2.0, pulse=0):
    """Kusursuz donen motor sesi. Tum frekanslar 1/sec'in katlari olmali (dongu dikisi yok)."""
    n = int(SR * sec)
    t = np.arange(n) / SR
    q = lambda f: round(f * sec) / sec
    roar = shaped_noise(n, 150, 1400) * rough + shaped_noise(n, 2500, 7000) * 0.08
    hum = sum(np.sin(2 * np.pi * q(base * k) * t) * a for k, a in [(1, 0.35), (2, 0.2), (3, 0.1), (4, 0.05)])
    if pulse:
        hum = hum * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * q(pulse) * t)))
    wob = 1 + 0.08 * np.sin(2 * np.pi * q(3) * t)
    return (roar * wob + hum) * 0.5


def crash_snd(sec=1.4):
    t = tt(sec)
    n = len(t)
    body = shaped_noise(n, 60, 900) * np.exp(-t * 3)
    crackle = shaped_noise(n, 1500, 6000) * np.exp(-t * 7) * 0.4
    thump = np.sin(2 * np.pi * (70 - 30 * t) * t) * np.exp(-t * 5) * 0.8
    return (body + crackle + thump) * 0.85


def whoosh(sec=0.5, lo=400, hi=3000):
    t = tt(sec)
    env = np.sin(np.pi * np.clip(t / sec, 0, 1)) ** 2
    return shaped_noise(len(t), lo, hi) * env * 0.6


def blip(freqs, dur=0.09, decay=12, square=0.15):
    out = []
    for i, f in enumerate(freqs):
        t = tt(dur if i < len(freqs) - 1 else dur * 2.5)
        tone = np.sin(2 * np.pi * f * t) * 0.5 + np.sign(np.sin(2 * np.pi * f * t)) * square
        out.append(tone * np.exp(-t * decay) * np.minimum(1, t / 0.004))
    return np.concatenate(out) * 0.8


def click():
    t = tt(0.09)
    return (np.sin(2 * np.pi * 880 * t) * np.exp(-t * 60) + np.sin(2 * np.pi * 1760 * t) * np.exp(-t * 90) * 0.4) * 0.6


def coin():
    return blip([987.8, 1318.5], dur=0.07, decay=10)


def radial_glow(path, size=128):
    y, x = np.mgrid[0:size, 0:size]
    r = np.sqrt((x - size / 2 + 0.5) ** 2 + (y - size / 2 + 0.5) ** 2) / (size / 2)
    a = np.clip(1 - r, 0, 1) ** 2.2
    img = np.zeros((size, size, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(path)


def star_icon(path, fill, outline, size=128, points=5):
    import math
    S = size * 4
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = cy = S / 2
    pts = []
    for i in range(points * 2):
        r = S * 0.47 if i % 2 == 0 else S * 0.2
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + r * math.cos(a), cy + 0.04 * S + r * math.sin(a)))
    d.polygon(pts, fill=outline)
    inner = [(cx + (x - cx) * 0.8, cy + 0.02 * S + (y - cy) * 0.8) for x, y in pts]
    d.polygon(inner, fill=fill)
    im.resize((size, size), Image.LANCZOS).save(path)


def heart_icon(path, fill, outline, size=128):
    S = size * 4
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def heart(k, c):
        r = S * 0.25 * k
        cx, cy = S / 2, S * 0.42
        d.ellipse([cx - 2 * r + r * 0.05, cy - r, cx + r * 0.05, cy + r], fill=c)
        d.ellipse([cx - r * 0.05, cy - r, cx + 2 * r - r * 0.05, cy + r], fill=c)
        d.polygon([(cx - 1.93 * r, cy + r * 0.35), (cx + 1.93 * r, cy + r * 0.35), (cx, cy + 2.35 * r)], fill=c)

    heart(1.0, outline)
    heart(0.78, fill)
    im.resize((size, size), Image.LANCZOS).save(path)
