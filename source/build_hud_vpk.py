import os, struct, zlib
from PIL import Image, ImageDraw

L4D2_ROOT = r"D:\Programs\Steam\steamapps\common\Left 4 Dead 2"
BUILD_DIR = r"C:\Users\Sitonai\.gemini\antigravity\scratch\_build_hud_vpk"
STAGE_DIR = os.path.join(BUILD_DIR, "vpk_stage")
OUT_VPK = r"C:\Users\Sitonai\.gemini\antigravity\scratch\L4D2-USB-8Players\pack\addons\usb_8player_hud.vpk"

def read_cstr(f):
    b = bytearray()
    while True:
        c = f.read(1)
        if not c or c == b"\x00":
            break
        b.extend(c)
    return b.decode("latin1")

def extract_from_vpk(vpk_dir, want):
    out = {}
    base_dir = os.path.dirname(vpk_dir)
    want = {w.lower() for w in want}
    with open(vpk_dir, "rb") as f:
        sig, ver, tree_size = struct.unpack("<III", f.read(12))
        if ver == 2:
            f.seek(28)
        while True:
            ext = read_cstr(f)
            if not ext:
                break
            while True:
                path = read_cstr(f)
                if not path:
                    break
                while True:
                    name = read_cstr(f)
                    if not name:
                        break
                    crc, preload_bytes, arch_idx, offset, length, term = struct.unpack("<IHHIIH", f.read(18))
                    preload = f.read(preload_bytes) if preload_bytes else b""
                    full = f"{path}/{name}.{ext}" if path != " " else f"{name}.{ext}"
                    if full.lower() in want:
                        data = bytearray(preload)
                        if length > 0:
                            arch = os.path.join(base_dir, f"pak01_{arch_idx:03d}.vpk")
                            with open(arch, "rb") as af:
                                af.seek(offset)
                                data.extend(af.read(length))
                        out[full.lower()] = bytes(data)
    return out

def rgb565(c):
    r = ((c >> 11) & 0x1F) * 255 // 31
    g = ((c >> 5) & 0x3F) * 255 // 63
    b = (c & 0x1F) * 255 // 31
    return (r, g, b)

def decode_dxt(data, w, h, fmt):
    # fmt 13 = DXT1 (BC1), fmt 15 = DXT5 (BC3)
    img = Image.new("RGBA", (w, h))
    px = img.load()
    bs = 8 if fmt == 13 else 16
    bw, bh = w // 4, h // 4
    pos = 0
    for by in range(bh):
        for bx in range(bw):
            block = data[pos:pos + bs]
            pos += bs
            if fmt == 15:
                a0, a1 = block[0], block[1]
                abits = int.from_bytes(block[2:8], "little")
                atab = [a0, a1]
                if a0 > a1:
                    atab += [((6 - i) * a0 + (i + 1) * a1) // 7 for i in range(6)]
                else:
                    atab += [((4 - i) * a0 + (i + 1) * a1) // 5 for i in range(4)] + [0, 255]
                cblock = block[8:16]
            else:
                atab = None
                abits = 0
                cblock = block

            c0, c1, cidx = struct.unpack("<HHI", cblock)
            r0, g0, b0 = rgb565(c0)
            r1, g1, b1 = rgb565(c1)
            if c0 > c1 or fmt == 15:
                ctab = [
                    (r0, g0, b0, 255),
                    (r1, g1, b1, 255),
                    ((2 * r0 + r1) // 3, (2 * g0 + g1) // 3, (2 * b0 + b1) // 3, 255),
                    ((r0 + 2 * r1) // 3, (g0 + 2 * g1) // 3, (b0 + 2 * b1) // 3, 255),
                ]
            else:
                ctab = [
                    (r0, g0, b0, 255),
                    (r1, g1, b1, 255),
                    ((r0 + r1) // 2, (g0 + g1) // 2, (b0 + b1) // 2, 255),
                    (0, 0, 0, 0),
                ]
            for py in range(4):
                for px_i in range(4):
                    i = py * 4 + px_i
                    r, g, b, a = ctab[(cidx >> (2 * i)) & 3]
                    if atab is not None:
                        a = atab[(abits >> (3 * i)) & 7]
                    px[bx * 4 + px_i, by * 4 + py] = (r, g, b, a)
    return img

def decode_vtf_top(vtf_bytes):
    vsig, vmaj, vmin, hdr_sz, w, h, flags, frames, first_f = struct.unpack("<4sIIIHHIHH", vtf_bytes[:28])
    assert vsig == b"VTF\x00"
    hi_fmt = struct.unpack("<I", vtf_bytes[52:56])[0]
    size = (w * h // 2) if hi_fmt == 13 else (w * h)
    return decode_dxt(vtf_bytes[-size:], w, h, hi_fmt)

def make_card(portrait, accent_rgb):
    # 256x64 sleek dark-glass L4D2 HUD card with colored accent stripe & portrait rim
    cw, ch = 256, 64
    ar, ag, ab = accent_rgb
    card = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    draw = ImageDraw.Draw(card)

    # Smooth dark-slate translucent gradient (no mid-lines or groove boxes cutting text)
    for y in range(ch):
        t = y / (ch - 1)
        r = int(16 - 6 * t)
        g = int(20 - 7 * t)
        b = int(26 - 8 * t)
        a = int(220 + 12 * t)
        draw.line([(0, y), (cw - 1, y)], fill=(r, g, b, a))

    # Subtle outer border
    draw.rectangle([0, 0, cw - 1, ch - 1], outline=(110, 120, 135, 135), width=1)
    # Soft top highlight
    draw.line([(1, 1), (cw - 2, 1)], fill=(255, 255, 255, 32))

    # Left 4px solid accent stripe
    draw.rectangle([0, 0, 3, ch - 1], fill=(ar, ag, ab, 240))

    # Subtle soft tinted glow behind portrait area
    for gx in range(4, 66):
        alpha = max(0, int(36 * (1.0 - (gx - 4) / 62.0)))
        draw.line([(gx, 1), (gx, ch - 2)], fill=(ar, ag, ab, alpha))

    # Portrait (52x52 at x=8, y=6) with crisp colored frame rim
    p = portrait.convert("RGBA").resize((50, 50), Image.Resampling.LANCZOS)
    draw.rectangle([7, 5, 58, 56], fill=(8, 10, 14, 240), outline=(ar, ag, ab, 220), width=1)
    card.alpha_composite(p, (8, 6))

    return card

def encode_vtf_rgba8888(img):
    # VTF v7.2 uncompressed RGBA8888 (hi_fmt=0), 1 mipmap, CLAMPS|CLAMPT|NOMIP|NOLOD
    img = img.convert("RGBA")
    w, h = img.size
    hdr_sz = 80
    flags = 0x00000004 | 0x00000008 | 0x00000100 | 0x00000200
    header = bytearray(hdr_sz)
    struct.pack_into("<4sIIIHHIHH", header, 0, b"VTF\x00", 7, 2, hdr_sz, w, h, flags, 1, 0)
    # Padding + reflectivity (3 floats at 32..44) + bump scale (1.0 at 48)
    struct.pack_into("<fff", header, 32, 0.5, 0.5, 0.5)
    struct.pack_into("<f", header, 48, 1.0)
    # hiResImageFormat=0 (RGBA8888), mipmapCount=1, lowResImageFormat=0xFFFFFFFF, lowW=0, lowH=0, depth=1
    struct.pack_into("<IBIBBH", header, 52, 0, 1, 0xFFFFFFFF, 0, 0, 1)
    return bytes(header) + img.tobytes()

def make_vmt(tex_name):
    return (
        '"UnlitGeneric"\r\n'
        "{\r\n"
        f'\t"$basetexture" "vgui/hud/{tex_name}"\r\n'
        '\t"$translucent" "1"\r\n'
        '\t"$vertexcolor" "1"\r\n'
        '\t"$vertexalpha" "1"\r\n'
        '\t"$ignorez" "1"\r\n'
        '\t"$no_fullbright" "1"\r\n'
        "}\r\n"
    )

def write_vpk_v1(src_dir, out_vpk):
    # Collect all files grouped by ext -> path -> [(name, bytes)]
    tree = {}
    for root, _, files in os.walk(src_dir):
        for fn in sorted(files):
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, src_dir).replace("\\", "/").lower()
            if "." in os.path.basename(rel):
                base_rel, ext = rel.rsplit(".", 1)
            else:
                base_rel, ext = rel, " "
            if "/" in base_rel:
                p, n = base_rel.rsplit("/", 1)
            else:
                p, n = " ", base_rel
            with open(full, "rb") as f:
                data = f.read()
            tree.setdefault(ext, {}).setdefault(p, []).append((n, data))

    # Build directory tree & concatenate inline payloads after tree (arch_idx=0x7fff)
    tree_buf = bytearray()
    data_buf = bytearray()
    file_count = 0
    for ext in sorted(tree.keys()):
        tree_buf += ext.encode("latin1") + b"\x00"
        for p in sorted(tree[ext].keys()):
            tree_buf += p.encode("latin1") + b"\x00"
            for n, data in sorted(tree[ext][p]):
                crc = zlib.crc32(data) & 0xFFFFFFFF
                offset = len(data_buf)
                length = len(data)
                data_buf += data
                tree_buf += n.encode("latin1") + b"\x00"
                tree_buf += struct.pack("<IHHIIH", crc, 0, 0x7FFF, offset, length, 0xFFFF)
                file_count += 1
            tree_buf += b"\x00"
        tree_buf += b"\x00"
    tree_buf += b"\x00"

    header = struct.pack("<III", 0x55AA1234, 1, len(tree_buf))
    os.makedirs(os.path.dirname(out_vpk), exist_ok=True)
    with open(out_vpk, "wb") as f:
        f.write(header)
        f.write(tree_buf)
        f.write(data_buf)
    return file_count, os.path.getsize(out_vpk)

# 1. Extract Valve portraits
chars = [
    ("nick", "left4dead2", "materials/vgui/s_panel_gambler.vtf"),
    ("rochelle", "left4dead2", "materials/vgui/s_panel_producer.vtf"),
    ("coach", "left4dead2", "materials/vgui/s_panel_coach.vtf"),
    ("ellis", "left4dead2", "materials/vgui/s_panel_mechanic.vtf"),
    ("bill", "left4dead2_dlc2", "materials/vgui/s_panel_namvet.vtf"),
    ("zoey", "left4dead2_dlc2", "materials/vgui/s_panel_teenangst.vtf"),
    ("francis", "left4dead2_dlc2", "materials/vgui/s_panel_biker.vtf"),
    ("louis", "left4dead2_dlc2", "materials/vgui/s_panel_manager.vtf"),
    ("extra", "left4dead2", "materials/vgui/s_panel_random.vtf"),
]

vpk_cache = {}
for dlc in ("left4dead2", "left4dead2_dlc2"):
    want = [c[2] for c in chars if c[1] == dlc]
    vpk_cache[dlc] = extract_from_vpk(os.path.join(L4D2_ROOT, dlc, "pak01_dir.vpk"), want)

hud_mat_dir = os.path.join(STAGE_DIR, "materials", "vgui", "hud")
ui_dir = os.path.join(STAGE_DIR, "resource", "ui", "hud")
os.makedirs(hud_mat_dir, exist_ok=True)
os.makedirs(ui_dir, exist_ok=True)

accents = {
    "nick":     (90, 175, 255),
    "rochelle": (255, 105, 150),
    "coach":    (255, 175, 60),
    "ellis":    (245, 220, 75),
    "bill":     (110, 205, 110),
    "zoey":     (240, 85, 85),
    "francis":  (175, 120, 255),
    "louis":    (70, 220, 215),
    "extra":    (180, 190, 205),
}

preview = Image.new("RGBA", (264 * 3, 72 * 3), (35, 40, 48, 255))
for idx, (cname, dlc, path) in enumerate(chars):
    raw = vpk_cache[dlc][path]
    portrait = decode_vtf_top(raw)
    card = make_card(portrait, accents[cname])
    preview.alpha_composite(card, ((idx % 3) * 264 + 4, (idx // 3) * 72 + 4))
    tex_name = f"usb_card_{cname}"
    with open(os.path.join(hud_mat_dir, f"{tex_name}.vtf"), "wb") as f:
        f.write(encode_vtf_rgba8888(card))
    with open(os.path.join(hud_mat_dir, f"{tex_name}.vmt"), "w", encoding="utf-8", newline="\r\n") as f:
        f.write(make_vmt(tex_name))

preview.save(os.path.join(BUILD_DIR, "cards_preview.png"))

# 2. addoninfo.txt
with open(os.path.join(STAGE_DIR, "addoninfo.txt"), "w", encoding="utf-8", newline="\r\n") as f:
    f.write(
        '"AddonInfo"\r\n{\r\n'
        '\taddonSteamAppID\t\t550\r\n'
        '\taddontitle\t\t"L4D2 USB 8-Player Graphical HUD"\r\n'
        '\taddonversion\t\t1.0\r\n'
        '\taddonauthor\t\t"Capy USB Pack"\r\n'
        '\taddondescription\t"Hides stock 4-player teammate bar and displays sleek 8-12 survivor portrait cards."\r\n'
        '}\r\n'
    )

# 3. Hide stock 4-player teammate bar (TeamPlayer1..4)
hidden_team = ['"Resource/UI/HUD/TeamDisplayHud.res"', "{"]
for i in range(1, 5):
    hidden_team.append(f"""\t"TeamPlayer{i}"
\t{{
\t\t"ControlName"\t"TeammatePanel"
\t\t"fieldName"\t\t"TeamPlayer{i}"
\t\t"xpos"\t\t\t"9999"
\t\t"ypos"\t\t\t"9999"
\t\t"wide"\t\t\t"0"
\t\t"tall"\t\t\t"0"
\t\t"visible"\t\t"0"
\t\t"enabled"\t\t"0"
\t}}""")
hidden_team.append("}\r\n")
with open(os.path.join(ui_dir, "teamdisplayhud.res"), "w", encoding="utf-8", newline="\r\n") as f:
    f.write("\r\n".join(hidden_team))

# 4. Custom HudScriptedMode.res (keep all 15 Elem00..Elem14 + ElemVertBarBG/ElemVertBar)
slot_tex = [c[0] for c in chars[:8]] + ["extra"] * 7
hsm = ['"Resource/UI/HUD/HudScriptedMode.res"', "{"]
for s in range(15):
    ss = f"{s:02d}"
    tname = f"usb_card_{slot_tex[s]}"
    hsm.append(f"""\t"Elem{ss}Data"
\t{{
\t\t"fieldName"\t\t"Elem{ss}Data"
\t\t"xpos"\t\t\t"0"
\t\t"ypos"\t\t\t"0"
\t\t"wide"\t\t\t"128"
\t\t"tall"\t\t\t"32"
\t\t"textAlignment"\t"west"
\t\t"textinsetx"\t\t"62"
\t\t"textinsety"\t\t"0"
\t\t"font"\t\t\t"DefaultSmall"
\t\t"fgcolor_override"\t"116 232 78 255"
\t\t"zpos"\t\t\t"2"
\t\t"ControlName"\t"Label"
\t\t"visible"\t\t"0"
\t}}

\t"Elem{ss}Im"
\t{{
\t\t"fieldName"\t\t"Elem{ss}Im"
\t\t"xpos"\t\t\t"0"
\t\t"ypos"\t\t\t"0"
\t\t"wide"\t\t\t"128"
\t\t"tall"\t\t\t"32"
\t\t"image"\t\t\t"../vgui/hud/{tname}"
\t\t"scaleImage"\t"1"
\t\t"zpos"\t\t\t"-1"
\t\t"ControlName"\t"ImagePanel"
\t\t"visible"\t\t"0"
\t\t"enabled"\t\t"1"
\t\t"drawcolor"\t\t"255 255 255 255"
\t}}

\t"Elem{ss}Fl"
\t{{
\t\t"fieldName"\t\t"Elem{ss}Fl"
\t\t"xpos"\t\t\t"0"
\t\t"ypos"\t\t\t"0"
\t\t"wide"\t\t\t"128"
\t\t"tall"\t\t\t"32"
\t\t"zpos"\t\t\t"-2"
\t\t"scaleImage"\t"1"
\t\t"ControlName"\t"ImagePanel"
\t\t"visible"\t\t"0"
\t\t"enabled"\t\t"1"
\t\t"fillcolor"\t\t"0 0 0 0"
\t}}
""")
hsm.append("""\t"ElemVertBarBG"
\t{
\t\t"ControlName"\t"Label"
\t\t"fieldName"\t\t"ElemVertBarBG"
\t\t"xpos"\t\t\t"35"
\t\t"ypos"\t\t\t"70"
\t\t"zpos"\t\t\t"1"
\t\t"wide"\t\t\t"35"
\t\t"tall"\t\t\t"300"
\t\t"visible"\t\t"0"
\t\t"labelText"\t\t"VertBarBG"
\t\t"textAlignment"\t"west"
\t}

\t"ElemVertBar"
\t{
\t\t"ControlName"\t"Label"
\t\t"fieldName"\t\t"ElemVertBar"
\t\t"xpos"\t\t\t"35"
\t\t"ypos"\t\t\t"70"
\t\t"zpos"\t\t\t"1"
\t\t"wide"\t\t\t"35"
\t\t"tall"\t\t\t"300"
\t\t"visible"\t\t"0"
\t\t"labelText"\t\t"VertBar"
\t\t"textAlignment"\t"west"
\t}
}\r\n""")
with open(os.path.join(ui_dir, "hudscriptedmode.res"), "w", encoding="utf-8", newline="\r\n") as f:
    f.write("\r\n".join(hsm))

# 5. Pack VPK v1
cnt, sz = write_vpk_v1(STAGE_DIR, OUT_VPK)
print(f"VPK created: {OUT_VPK} ({cnt} files, {sz} bytes)")

# 6. Round-trip verify VPK header & file list
with open(OUT_VPK, "rb") as f:
    sig, ver, tsz = struct.unpack("<III", f.read(12))
    assert sig == 0x55AA1234 and ver == 1
    parsed = 0
    while True:
        ext = read_cstr(f)
        if not ext: break
        while True:
            p = read_cstr(f)
            if not p: break
            while True:
                n = read_cstr(f)
                if not n: break
                crc, pb, ai, off, ln, term = struct.unpack("<IHHIIH", f.read(18))
                assert ai == 0x7FFF and term == 0xFFFF
                parsed += 1
assert parsed == cnt, f"{parsed} != {cnt}"
print(f"VPK round-trip verified OK: {parsed} entries")
