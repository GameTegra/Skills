"""tscn yazıcı yardımcıları: sahneyi elle değil, oyunun kendi üretici betiğiyle yaz.

    import scenelib as S
    S.add_ext("Script", "res://kernel/lua_behaviour.gd", "1_lb")
    S.node("Game", "Node3D")
    S.node("Cam", "Camera3D", ".", position=S.v3(0, 9, 12), current="true")
    S.write("game/main.tscn")

Kalıplar: add_ext / add_sub / node / ctrl / label / button / stylebox / mat / refs.
Özellik adında '/' varsa '__' ile yaz (theme_override_styles__panel).
"""
import os

ext, sub, nodes = [], [], []


def v3(x, y, z):
    return f"Vector3({x:g}, {y:g}, {z:g})"


def v2(x, y):
    return f"Vector2({x:g}, {y:g})"


def col(r, g, b, a=1.0):
    return f"Color({r:g}, {g:g}, {b:g}, {a:g})"


def rgb(h, a=1.0):
    """'#rrggbb' -> (r, g, b, a)"""
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def s(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def add_ext(kind, path, rid):
    ext.append(f'[ext_resource type="{kind}" path="{path}" id="{rid}"]')
    return f'ExtResource("{rid}")'


def add_sub(kind, rid, **props):
    # Godot: kaynak kimligi yalnizca harf/rakam/alt cizgi (ornek hata: "m_tip-1")
    assert rid.replace("_", "").isalnum(), f"gecersiz sub_resource id: {rid}"
    lines = [f'[sub_resource type="{kind}" id="{rid}"]']
    for k, v in props.items():
        lines.append(f"{k.replace('__', '/')} = {v}")
    sub.append("\n".join(lines))
    return f'SubResource("{rid}")'


def node(name, kind, parent=None, **props):
    head = f'[node name="{name}" type="{kind}"'
    if parent is not None:
        head += f' parent="{parent}"'
    head += "]"
    lines = [head]
    for k, v in props.items():
        lines.append(f"{k.replace('__', '/')} = {v}")
    nodes.append("\n".join(lines))


def mat(rid, color, rough=0.7, metal=0.0, unshaded=False, emit=None, emit_e=1.0, tex=None, uv=None, **extra):
    p = dict(albedo_color=col(*color))
    if unshaded:
        p["shading_mode"] = 0
    else:
        p.update(roughness=rough, metallic=metal)
    if emit:
        p.update(emission_enabled="true", emission=col(*emit[:3]), emission_energy_multiplier=emit_e)
    if tex:
        p.update(albedo_texture=tex, texture_filter=5)
    if uv:
        p["uv1_scale"] = v3(*uv)
    if len(color) > 3 and color[3] < 1:
        p["transparency"] = 1
    p.update(extra)
    return add_sub("StandardMaterial3D", rid, **p)


def label_settings(rid, font, size, color, outline=0, ocolor=(0, 0, 0, 0.85), shadow=0):
    p = dict(font=font, font_size=size, font_color=col(*color))
    if outline:
        p.update(outline_size=outline, outline_color=col(*ocolor))
    if shadow:
        p.update(shadow_size=shadow, shadow_color=col(0, 0, 0, 0.45), shadow_offset="Vector2(0, 4)")
    return add_sub("LabelSettings", rid, **p)


def stylebox(rid, bg, radius, border=0, bcolor=(1, 1, 1, 1), shadow=0):
    p = dict(bg_color=col(*bg))
    for c in ["top_left", "top_right", "bottom_right", "bottom_left"]:
        p[f"corner_radius_{c}"] = radius
    if border:
        for sde in ["left", "top", "right", "bottom"]:
            p[f"border_width_{sde}"] = border
        p["border_color"] = col(*bcolor)
    if shadow:
        p.update(shadow_color=col(0, 0, 0, 0.35), shadow_size=shadow, shadow_offset="Vector2(0, 6)")
    p["anti_aliasing"] = "true"
    return add_sub("StyleBoxFlat", rid, **p)


def ctrl(name, kind, parent, a=(0, 0, 1, 1), o=(0, 0, 0, 0), layout=1, **props):
    p = dict(layout_mode=layout, anchors_preset=-1 if layout == 1 else 15,
             anchor_left=a[0], anchor_top=a[1], anchor_right=a[2], anchor_bottom=a[3],
             offset_left=o[0], offset_top=o[1], offset_right=o[2], offset_bottom=o[3],
             grow_horizontal=2, grow_vertical=2)
    if kind in ("Control", "ColorRect", "Label", "TextureRect", "Panel"):
        p["mouse_filter"] = 2
    p.update(props)
    node(name, kind, parent, **p)


def label(name, parent, text, ls, a, o, **props):
    p = dict(text=s(text), label_settings=ls, horizontal_alignment=1, vertical_alignment=1)
    p.update(props)
    ctrl(name, "Label", parent, a, o, **p)


def button(name, parent, text, sb, ls, a, o, sub_text=None, ls_sub=None, **props):
    """Panel + Label. Tiklama Lua'da hit() ile."""
    ctrl(name, "Panel", parent, a, o, theme_override_styles__panel=sb, **props)
    if sub_text is not None:
        label("L", f"{parent}/{name}", text, ls, (0, 0, 1, 1), (0, -12, 0, -12))
        label("S", f"{parent}/{name}", sub_text, ls_sub, (0, 1, 1, 1), (0, -40, 0, -8))
    else:
        label("L", f"{parent}/{name}", text, ls, (0, 0, 1, 1), (0, 0, 0, 0))


def refs(d):
    body = ",\n".join(f'"{k}": NodePath("{v}")' for k, v in d.items())
    return "{\n" + body + "\n}"


def limb_tf(p0, p1):
    """Yerel +Y eksenini p0->p1 dogrultusuna ceviren (konum, euler YXZ, uzunluk)."""
    import math as _m
    dx, dy, dz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
    L = _m.sqrt(dx * dx + dy * dy + dz * dz)
    ux, uy, uz = dx / L, dy / L, dz / L
    pitch = _m.acos(max(-1.0, min(1.0, uy)))
    yaw = _m.atan2(ux, uz) if abs(_m.sin(pitch)) > 1e-6 else 0.0
    mid = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2)
    return mid, (pitch, yaw, 0.0), L


CENTER = (0.5, 0.5, 0.5, 0.5)
TOP = (0.5, 0, 0.5, 0)
BOTTOM = (0.5, 1, 0.5, 1)
Z = (0, 0, 0, 0)
FULL = (0, 0, 1, 1)


def write(out):
    with open(out, "w", encoding="utf-8") as f:
        f.write("[gd_scene format=3]\n\n")
        f.write("\n".join(ext) + "\n\n")
        f.write("\n\n".join(sub) + "\n\n")
        f.write("\n\n".join(nodes) + "\n")
    print("yazildi:", os.path.relpath(out), len(nodes), "dugum")
