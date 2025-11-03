from PIL import Image, ImageOps, ImageFilter

# -------- AJUSTES RÁPIDOS --------
SRC = "assets/images/quitok_icon_src.png"   # logo fuente, con transparencia
DST = "assets/images/quitok_icon.png"       # icono final (1024x1024)
SIZE = 1024
FILL = (91, 45, 168, 255)  # #5B2DA8 (R,G,B,A)
ALPHA_THRESHOLD = 40       # 0..255 (sube si hay halos/sombras)
SCALE_FRACTION = 0.97      # 0.92..0.99 (sube si aún queda pequeño)
EXTRA_SHRINK = 2           # px para comer bordes tras recorte (0..8)
MAKE_PREVIEWS = True       # guarda previews 180x180 y 120x120

def smart_bbox(img_rgba):
    # Usa ALPHA_THRESHOLD para ignorar transparencias suaves (halos)
    alpha = img_rgba.split()[-1]
    # Opcional: suaviza ruido antes de umbral
    a = alpha.filter(ImageFilter.MedianFilter(size=3))
    mask = a.point(lambda v: 255 if v >= ALPHA_THRESHOLD else 0, mode='1')
    bbox = mask.getbbox()
    if not bbox:
        return (0, 0, img_rgba.width, img_rgba.height)
    # Come un pelín más por los lados (EXTRA_SHRINK)
    l, t, r, b = bbox
    l = max(0, l + EXTRA_SHRINK)
    t = max(0, t + EXTRA_SHRINK)
    r = min(img_rgba.width,  r - EXTRA_SHRINK)
    b = min(img_rgba.height, b - EXTRA_SHRINK)
    return (l, t, r, b)

def main():
    img = Image.open(SRC).convert("RGBA")
    # 1) Recorte inteligente
    bbox = smart_bbox(img)
    img = img.crop(bbox)

    # 2) Lienzo final con color de marca
    canvas = Image.new("RGBA", (SIZE, SIZE), FILL)

    # 3) Escala para ocupar SCALE_FRACTION del lado
    target = int(SIZE * SCALE_FRACTION)
    w, h = img.size
    scale = min(target / w, target / h)
    nw, nh = int(w * scale), int(h * scale)
    img = img.resize((nw, nh), Image.LANCZOS)

    # 4) Centrado
    x = (SIZE - nw) // 2
    y = (SIZE - nh) // 2
    canvas.paste(img, (x, y), img)

    # 5) Sin alfa para iOS
    final_rgb = canvas.convert("RGB")
    final_rgb.save(DST, format="PNG", optimize=True)
    print(f"✔ Generado: {DST} ({SIZE}x{SIZE})")

    # 6) Previews (para que lo veas sin reinstalar)
    if MAKE_PREVIEWS:
        for px in (180, 120):
            prev = final_rgb.resize((px, px), Image.LANCZOS)
            prev.save(f"assets/images/preview_{px}.png")
        print("✔ Previews: assets/images/preview_180.png y preview_120.png")

if __name__ == "__main__":
    main()
