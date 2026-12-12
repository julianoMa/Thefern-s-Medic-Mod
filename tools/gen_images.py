# -*- coding: utf-8 -*-
"""
Génère les images PROVISOIRES de l'imagerie (bases + calques + bruit) et les sons.
Ce sont des schémas procéduraux cohérents (bonne zone, bon côté, bonne densité),
pas de vraies images médicales : à remplacer par des dessins définitifs en gardant
les mêmes noms et tailles.

  python3 tools/gen_images.py        (depuis la racine du dépôt)

Conventions (voir tools/imagerie.py) :
 - bases 512x512 : materials/medic/img/<examen>/<zone>_<vue>[_<fenetre>|_<frame>].png
 - calques       : materials/medic/img/calques/<id>_<variante>.png, à la taille de l'ancre
 - radio / scanner / IRM : le côté DROIT du patient est à GAUCHE de l'image
"""
import json, math, os, wave, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IMG = os.path.join(RACINE, "materials", "medic", "img")
SON = os.path.join(RACINE, "sound", "medic")
D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "medic_blessures.json"), encoding="utf-8"))["imagerie"]
S = 512


def sauver(img, chemin):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    img.save(chemin, optimize=True)


def flou(img, r):
    return img.filter(ImageFilter.GaussianBlur(r))


def ell(d, cx, cy, rx, ry, fill, outline=None, width=1):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=outline, width=width)


def bruit_np(shape, amp, rng):
    return rng.normal(0, amp, shape)


def vers_rgb(gris):
    return Image.merge("RGB", (gris, gris, gris))


# --------------------------------------------------------------------------- RADIO
def radio(zone, rng):
    im = Image.new("L", (S, S), 8)
    d = ImageDraw.Draw(im)
    if zone == "thorax":
        ell(d, 256, 300, 230, 260, 70)                      # tronc
        for cx in (150, 362):                               # poumons (noirs)
            ell(d, cx, 250, 92, 170, 22)
        d.rectangle([228, 60, 284, 460], fill=150)          # médiastin
        ell(d, 280, 330, 95, 80, 160)                       # cœur (débord à gauche du patient)
        for i in range(9):                                  # côtes
            y = 110 + i * 34
            for sgn in (-1, 1):
                d.arc([256 + sgn * 10 - (200 if sgn < 0 else 0), y - 30, 256 + sgn * 10 + (200 if sgn > 0 else 0), y + 50],
                      200 if sgn < 0 else 270, 340 if sgn < 0 else 340, fill=200, width=6)
        d.line([(110, 95), (240, 110)], fill=220, width=10)  # clavicules
        d.line([(402, 95), (272, 110)], fill=220, width=10)
        for i in range(14):
            d.rectangle([244, 40 + i * 30, 268, 62 + i * 30], fill=190)
    elif zone == "tete":
        ell(d, 256, 230, 170, 200, 90)
        ell(d, 256, 230, 170, 200, None, outline=230, width=18)
        ell(d, 196, 260, 40, 34, 30)
        ell(d, 316, 260, 40, 34, 30)
        d.polygon([(256, 280), (236, 340), (276, 340)], fill=40)
        d.arc([140, 300, 372, 470], 10, 170, fill=220, width=16)
    elif zone == "cou":
        d.rectangle([150, 0, 400, 512], fill=70)
        for i in range(7):
            d.rounded_rectangle([210, 40 + i * 64, 300, 92 + i * 64], 8, fill=200)
        d.rectangle([310, 0, 340, 512], fill=25)             # trachée
    elif zone == "abdomen":
        ell(d, 256, 256, 230, 250, 80)
        for i in range(8):
            d.rectangle([236, 30 + i * 60, 276, 78 + i * 60], fill=190)
        for _ in range(18):
            ell(d, rng.integers(120, 400), rng.integers(140, 380), rng.integers(10, 26), rng.integers(8, 18), 35)
        d.arc([60, 380, 220, 560], 180, 300, fill=200, width=14)
        d.arc([292, 380, 452, 560], 240, 360, fill=200, width=14)
    elif zone == "bassin":
        ell(d, 256, 256, 240, 220, 80)
        d.arc([60, 120, 250, 360], 150, 330, fill=215, width=24)   # ailes iliaques
        d.arc([262, 120, 452, 360], 210, 30, fill=215, width=24)
        ell(d, 256, 300, 110, 90, None, outline=210, width=18)       # détroit
        ell(d, 150, 380, 38, 38, 215)
        ell(d, 362, 380, 38, 38, 215)
        d.rectangle([226, 150, 286, 260], fill=200)                  # sacrum
    else:  # bras, jambe
        d.rectangle([150, 0, 362, 512], fill=70)
        if zone == "bras":
            ell(d, 256, 40, 60, 50, 215)
            d.rectangle([236, 60, 276, 470], fill=210)
            d.rectangle([246, 70, 266, 460], fill=170)
        else:
            ell(d, 256, 30, 55, 45, 215)
            d.rectangle([236, 40, 276, 250], fill=210)
            ell(d, 256, 265, 50, 28, 215)
            d.rectangle([226, 290, 262, 512], fill=210)
            d.rectangle([272, 300, 290, 512], fill=190)
    im = flou(im, 3)
    a = np.asarray(im).astype(float) + bruit_np((S, S), 4, rng)
    return vers_rgb(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))


# --------------------------------------------------------------------------- SCANNER
def scanner(zone, vue, fen, rng):
    # densités "parenchyme" ; les fenêtres os / poumon remappent ensuite
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    AIR, GRAISSE, EAU, TISSU, SANG, OS = 0, 70, 100, 125, 145, 250
    if zone == "tete":
        ell(d, 256, 256, 200, 235, OS)
        ell(d, 256, 256, 182, 217, TISSU)
        if vue == "axial_haut":
            ell(d, 230, 240, 18, 60, EAU)
            ell(d, 282, 240, 18, 60, EAU)
            d.line([(256, 50), (256, 470)], fill=EAU, width=3)
        else:
            ell(d, 200, 130, 45, 40, GRAISSE)
            ell(d, 312, 130, 45, 40, GRAISSE)
            ell(d, 256, 110, 30, 50, AIR)
            ell(d, 256, 300, 40, 50, TISSU + 10)
            ell(d, 150, 330, 50, 25, OS)
            ell(d, 362, 330, 50, 25, OS)
    elif zone == "cou":
        d.rectangle([90, 0, 420, 512], fill=GRAISSE)
        d.rectangle([110, 0, 400, 512], fill=TISSU)
        for i in range(7):
            d.rounded_rectangle([250, 40 + i * 64, 320, 94 + i * 64], 6, fill=OS)
        d.rectangle([326, 0, 338, 512], fill=EAU)
        d.rectangle([150, 0, 190, 512], fill=AIR)
    elif zone in ("thorax", "abdomen", "bassin"):
        ell(d, 256, 270, 240, 190, GRAISSE)
        ell(d, 256, 270, 220, 172, TISSU)
        ell(d, 256, 420, 34, 34, OS)
        if zone == "thorax":
            ell(d, 150, 260, 95, 135, AIR)
            ell(d, 362, 260, 95, 135, AIR)
            if vue == "axial_bas":
                ell(d, 290, 240, 85, 70, SANG)
            else:
                ell(d, 256, 220, 40, 40, SANG)
                ell(d, 296, 330, 22, 22, SANG)
            for i in range(10):
                ang = math.pi * (0.1 + 0.08 * i)
                for sgn in (-1, 1):
                    x = 256 + sgn * 230 * math.cos(ang)
                    y = 270 + 175 * math.sin(ang) * (1 if i > 5 else -1)
                    ell(d, x, y, 8, 8, OS)
        elif zone == "abdomen":
            if vue == "axial_haut":
                ell(d, 170, 230, 120, 110, TISSU + 15)   # foie (droit du patient = gauche image)
                ell(d, 380, 250, 55, 70, TISSU + 10)     # rate
                ell(d, 300, 190, 50, 40, AIR)            # estomac
            else:
                ell(d, 170, 330, 34, 50, TISSU + 20)
                ell(d, 342, 330, 34, 50, TISSU + 20)
                for _ in range(10):
                    ell(d, rng.integers(170, 340), rng.integers(170, 300), 22, 16, AIR if rng.random() < 0.4 else EAU)
            ell(d, 280, 370, 16, 16, SANG)
        else:
            d.arc([60, 140, 260, 420], 120, 300, fill=OS, width=26)
            d.arc([252, 140, 452, 420], 240, 60, fill=OS, width=26)
            ell(d, 256, 230, 60, 48, EAU)
    else:
        d.rectangle([140, 0, 372, 512], fill=GRAISSE)
        d.rectangle([156, 0, 356, 512], fill=TISSU)
        d.rectangle([236, 30, 276, 490], fill=OS)
        d.rectangle([246, 40, 266, 480], fill=GRAISSE)
    im = flou(im, 1.6)
    a = np.asarray(im).astype(float) + bruit_np((S, S), 3, rng)
    if fen == "os":
        a = np.clip((a - 90) * 1.6, 0, 255) * 0.55 + (a > 220) * 110
    elif fen == "poumon":
        a = np.where(a < 30, 40 + a * 1.5, np.clip(160 + a * 0.4, 0, 255))
        for _ in range(140):  # vaisseaux pulmonaires
            x, y = rng.integers(60, 450), rng.integers(100, 420)
            if a[y, x] < 120:
                a[max(0, y - 2):y + 2, max(0, x - 2):x + 2] = 140
    else:
        a = np.clip((a - 40) * 1.4, 0, 255)
    return vers_rgb(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))


# --------------------------------------------------------------------------- IRM (pondération T2)
def irm(zone, rng):
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    if zone == "tete":
        ell(d, 256, 256, 200, 235, 60)
        ell(d, 256, 256, 186, 221, 120)
        ell(d, 256, 256, 150, 185, 95)
        ell(d, 230, 240, 18, 60, 240)
        ell(d, 282, 240, 18, 60, 240)
    elif zone in ("cou", "thorax", "abdomen"):
        d.rectangle([60, 0, 452, 512], fill=70)
        for i in range(8):
            d.rounded_rectangle([200, 20 + i * 62, 280, 70 + i * 62], 8, fill=110)
        d.rectangle([286, 0, 300, 512], fill=235)            # LCR
        d.rectangle([304, 0, 312, 512], fill=235)
        d.rectangle([296, 0, 306, 512 if zone != "abdomen" else 300], fill=120)  # moelle
    else:
        d.rectangle([130, 0, 382, 512], fill=90)
        d.rectangle([236, 30, 276, 490], fill=30)
        d.rectangle([244, 40, 268, 480], fill=170)
        d.line([(300, 0), (300, 512)], fill=150, width=6)
    im = flou(im, 2)
    a = np.asarray(im).astype(float) + bruit_np((S, S), 5, rng)
    return vers_rgb(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))


# --------------------------------------------------------------------------- ÉCHO
def secteur():
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    d.pieslice([-200, -420, 712, 520], 55, 125, fill=255)
    return m


MASQUE = None


def echo(zone, vue, frame, rng):
    global MASQUE
    if MASQUE is None:
        MASQUE = secteur()
    base = rng.normal(60, 22, (S, S))
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    d = ImageDraw.Draw(im)
    k = math.sin(frame / 4 * 2 * math.pi)
    if vue == "pericarde":
        ell(d, 256, 300, 150, 120, 150)
        for cx, cy, r in ((200, 270, 55), (320, 270, 60), (210, 370, 45), (320, 370, 50)):
            ell(d, cx, cy, r * (1 + 0.08 * k), r * (1 + 0.08 * k), 10)
    elif vue == "pleural":
        for x in (110, 400):
            d.rectangle([x - 40, 120, x + 40, 150], fill=200)
            d.rectangle([x - 40, 150, x + 40, 512], fill=20)
        d.line([(60, 190 + frame), (452, 190 - frame)], fill=230, width=6)
        for i in range(4):
            d.line([(60, 250 + i * 60), (452, 250 + i * 60)], fill=110, width=3)
    elif vue in ("morison", "splenorenal"):
        ell(d, 220, 160, 200, 120, 95)
        ell(d, 290, 330, 110, 60, 120)
        ell(d, 290, 330, 70, 30, 180)
        d.line([(160, 260), (400, 250)], fill=170, width=4)
    elif vue == "pelvien":
        ell(d, 256, 180, 120, 90, 8)
        ell(d, 256, 330, 80, 50, 90)
    elif vue == "onsd":
        ell(d, 256, 120, 120, 110, 10)
        d.rectangle([236, 230, 276, 430], fill=25)
    elif vue == "cou":
        ell(d, 200, 250, 40, 40, 10)
        ell(d, 320, 250, 60, 45 + 5 * k, 15)
    else:  # membre
        d.line([(40, 340), (472, 340)], fill=240, width=8)
        d.rectangle([40, 345, 472, 512], fill=15)
        for i in range(5):
            d.line([(40, 160 + i * 30), (472, 160 + i * 30)], fill=110, width=2)
    a = np.asarray(im).astype(float)
    a = a * (np.asarray(MASQUE).astype(float) / 255)
    return vers_rgb(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))


# --------------------------------------------------------------------------- CALQUES
def calque(cid, C, A, v, rng):
    w, h = max(16, int(round(A[2] * S))), max(16, int(round(A[3] * S)))
    mode = C["mode"]
    examen = C["base"].split("/")[0]
    if mode == "mul":
        im = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    else:
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    n = cid
    clair = (235, 235, 235)
    sombre = (12, 12, 12)
    # densité "sang" selon l'examen
    sang = {"scanner": (175, 175, 175), "radio": (210, 210, 210), "irm": (240, 240, 240), "echo": (8, 8, 8)}[examen]

    def blob(couleur, alpha, nb=1, taille=0.35):
        for _ in range(nb):
            cx, cy = rng.uniform(0.3, 0.7) * w, rng.uniform(0.3, 0.7) * h
            pts = []
            for i in range(14):
                a = i / 14 * 2 * math.pi
                r = taille * rng.uniform(0.7, 1.15)
                pts.append((cx + math.cos(a) * r * w, cy + math.sin(a) * r * h))
            d.polygon(pts, fill=couleur + (alpha,))

    def fissures(nb, couleur, alpha, ep=3):
        for _ in range(nb):
            x0, y0 = rng.uniform(0.15, 0.85) * w, rng.uniform(0.15, 0.85) * h
            pts = [(x0, y0)]
            for _ in range(4):
                x0 += rng.uniform(-0.2, 0.2) * w
                y0 += rng.uniform(-0.12, 0.2) * h
                pts.append((x0, y0))
            d.line(pts, fill=couleur + (alpha,), width=ep)

    if "projectile" in n:
        cx, cy = rng.uniform(0.35, 0.65) * w, rng.uniform(0.35, 0.65) * h
        if examen == "scanner":
            for i in range(10):
                a = rng.uniform(0, math.pi)
                L = max(w, h)
                d.line([(cx - math.cos(a) * L, cy - math.sin(a) * L), (cx + math.cos(a) * L, cy + math.sin(a) * L)],
                       fill=(200, 200, 200, 70), width=2)
        ell(d, cx, cy, 0.07 * w + 4, 0.05 * h + 6, (255, 255, 255, 255))
        if "trajet" in n:
            d.line([(cx, cy), (rng.uniform(0, 1) * w, 0)], fill=(140, 140, 140, 200), width=6)
    elif "eclats" in n:
        for _ in range(rng.integers(8, 18)):
            x, y = rng.uniform(0.05, 0.95) * w, rng.uniform(0.05, 0.95) * h
            r = rng.uniform(1.5, 4)
            ell(d, x, y, r, r, (255, 255, 255, 255))
    elif any(k in n for k in ("pneumothorax", "pneumoperitoine", "pneumencephalie", "air_vasculaire", "emphyseme", "bulles")):
        if mode == "mul":
            if "emphyseme" in n or "bulles" in n or "air_vasculaire" in n or "pneumencephalie" in n:
                for _ in range(rng.integers(15, 35)):
                    x, y = rng.uniform(0.05, 0.95) * w, rng.uniform(0.05, 0.95) * h
                    r = rng.uniform(2, 6)
                    ell(d, x, y, r, r * 0.7, (30, 30, 30, 255))
            else:
                prof = 0.35 if "compressif" not in n else 0.75
                d.rectangle([0, 0, w * prof, h], fill=(10, 10, 10, 255))
        else:
            d.rectangle([0, 0, w * 0.4, h], fill=sombre + (220,))
            d.line([(w * 0.4, 0), (w * 0.4, h)], fill=clair + (255,), width=2)
    elif "hed" in n:
        d.chord([0, 0, w * 0.6, h], 90, 270, fill=sang + (230,))
    elif "hsd" in n:
        d.arc([0, 0, w * 1.6, h], 90, 270, fill=sang + (230,), width=max(6, int(w * 0.1)))
    elif any(k in n for k in ("hemothorax", "epanchement", "hemoperitoine", "douglas", "morison", "splenorenal", "perirenal",
                              "hemopericarde", "tamponnade", "retroperitoine", "hematome", "collection", "hemorragie")):
        if examen == "echo":
            blob(sombre, 240, 1, 0.42)
        elif "hemothorax" in n and examen == "radio":
            niveau = 0.55 if "massif" not in n else 0.1
            d.rectangle([0, h * niveau, w, h], fill=(205, 205, 205, 230))
        else:
            blob(sang, 200, 2, 0.32)
    elif any(k in n for k in ("blush", "extravasation")):
        blob((255, 255, 255), 255, 1, 0.15)
        blob((220, 220, 220), 160, 2, 0.25)
    elif "fracture" in n or "embarrure" in n or "volet" in n or "disjonction" in n or "corticale" in n or "rocher" in n:
        nb = 4 if ("comminutive" in n or "volet" in n) else (3 if "cotes" in n else 1)
        coul = sombre if examen in ("radio", "scanner") else clair
        fissures(nb, coul, 255, 4 if examen != "echo" else 3)
        if "comminutive" in n:
            for _ in range(5):
                x, y = rng.uniform(0.2, 0.8) * w, rng.uniform(0.2, 0.8) * h
                d.polygon([(x, y), (x + 8, y + 3), (x + 4, y + 12)], fill=(235, 235, 235, 255))
    elif "luxation" in n:
        ell(d, w * 0.65, h * 0.4, w * 0.22, h * 0.2, (230, 230, 230, 255))
    elif "amputation" in n:
        d.rectangle([0, h * 0.35, w, h], fill=(5, 5, 5, 255))
        d.rectangle([w * 0.4, h * 0.2, w * 0.6, h * 0.38], fill=(230, 230, 230, 255))
    elif any(k in n for k in ("drain", "sonde", "canule", "cathlon", "aiguille", "collier", "attelle", "ceinture", "iot")):
        if "collier" in n or "attelle" in n or "ceinture" in n:
            d.rectangle([0, 0, w, h], outline=(250, 250, 250, 200), width=6)
            d.line([(0, h * 0.5), (w, h * 0.5)], fill=(250, 250, 250, 160), width=3)
        else:
            pts = [(rng.uniform(0.1, 0.3) * w, 0)]
            for i in range(1, 5):
                pts.append((pts[-1][0] + rng.uniform(-0.1, 0.25) * w, i / 4 * h))
            d.line(pts, fill=(255, 255, 255, 255), width=5)
    elif any(k in n for k in ("contusion", "verre_depoli", "oedeme", "infiltration", "encombrement", "opacites", "lignes_b",
                              "silhouette", "mediastin_large", "lesions_axonales", "moelle", "ligament", "nerf", "ciel_etoile")):
        if "ciel_etoile" in n:
            for _ in range(30):
                x, y = rng.uniform(0.05, 0.95) * w, rng.uniform(0.05, 0.95) * h
                ell(d, x, y, 2.5, 2.5, (10, 10, 10, 255))
        elif "lignes_b" in n:
            for i in range(4):
                x = rng.uniform(0.1, 0.9) * w
                d.line([(x, 0), (x, h)], fill=(240, 240, 240, 200), width=6)
        else:
            for _ in range(rng.integers(5, 12)):
                x, y = rng.uniform(0.15, 0.85) * w, rng.uniform(0.15, 0.85) * h
                r = rng.uniform(0.08, 0.2) * min(w, h)
                ell(d, x, y, r, r, (225, 225, 225, 120))
    elif "deviation" in n:
        d.arc([0, 0, w * 1.4, h], 100, 260, fill=(230, 230, 230, 255), width=4)
    elif "trajet" in n:
        x0, y0, x1, y1 = rng.uniform(0, 0.3) * w, rng.uniform(0, 0.3) * h, rng.uniform(0.6, 1) * w, rng.uniform(0.6, 1) * h
        d.line([(x0, y0), (x1, y1)], fill=sang + (200,), width=10)
        for t in np.linspace(0, 1, 8):
            ell(d, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 3, 3, (10, 10, 10, 255))
    elif any(k in n for k in ("immobile", "aesp", "fibrillation", "hypokinesie")):
        d.rectangle([0, 0, w, h], outline=(255, 255, 255, 40), width=2)
    elif "globe" in n or "onsd" in n:
        ell(d, w / 2, h / 2, w * 0.4, h * 0.4, (8, 8, 8, 200))
    elif "corps_etranger" in n:
        d.line([(w * 0.3, h * 0.5), (w * 0.7, h * 0.5)], fill=(255, 255, 255, 255), width=6)
        d.rectangle([w * 0.3, h * 0.52, w * 0.7, h], fill=(0, 0, 0, 180))
    else:
        blob((220, 220, 220), 170, 1, 0.3)
    if mode != "mul":
        im = im.filter(ImageFilter.GaussianBlur(1.2 if "fracture" in n or "projectile" in n or "eclats" in n else 3))
    return im


# --------------------------------------------------------------------------- SONS
def wav(nom, sig, sr=44100):
    os.makedirs(SON, exist_ok=True)
    s = np.clip(sig, -1, 1)
    with wave.open(os.path.join(SON, nom + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(sr)
        f.writeframes((s * 32000).astype("<i2").tobytes())


def sons():
    sr = 44100

    def t(d): return np.arange(int(sr * d)) / sr

    def env(x, a=0.005, r=0.03):
        n = len(x)
        e = np.ones(n)
        na, nr = int(sr * a), int(sr * r)
        e[:na] = np.linspace(0, 1, na)
        e[n - nr:] = np.linspace(1, 0, nr)
        return x * e
    wav("bip", env(0.5 * np.sin(2 * np.pi * 980 * t(0.08))))
    bip = env(0.45 * np.sin(2 * np.pi * 960 * t(0.12)))
    pause = np.zeros(int(sr * 0.08))
    wav("alarme_haute", np.concatenate([bip, pause, bip, pause, bip, np.zeros(int(sr * 0.25)), bip, pause, bip]))
    b2 = env(0.4 * np.sin(2 * np.pi * 700 * t(0.2)))
    wav("alarme_moyenne", np.concatenate([b2, np.zeros(int(sr * 0.15)), b2]))
    tt = t(3.0)
    f = 1200 + 3200 * tt / 3
    wav("charge", env(0.3 * np.sin(2 * np.pi * np.cumsum(f) / sr), 0.05, 0.1))
    rng = np.random.default_rng(3)
    tc = t(0.45)
    choc = (np.sin(2 * np.pi * 55 * tc) * 0.9 + rng.normal(0, 0.4, len(tc))) * np.exp(-tc * 12)
    wav("choc", choc)
    th = t(0.5)
    lub = np.sin(2 * np.pi * 48 * th) * np.exp(-((th - 0.05) / 0.03) ** 2)
    dub = 0.7 * np.sin(2 * np.pi * 60 * th) * np.exp(-((th - 0.28) / 0.025) ** 2)
    wav("coeur", 0.9 * (lub + dub))


def main():
    rng = np.random.default_rng(1234)
    n = 0
    E = D["examens"]
    for exam, Ex in E.items():
        for zone, vues in Ex["zones"].items():
            for vue in vues:
                if exam == "radio":
                    sauver(radio(zone, rng), f"{IMG}/radio/{zone}_{vue}.png"); n += 1
                elif exam == "scanner":
                    for fen in Ex["fenetres"]:
                        sauver(scanner(zone, vue, fen, np.random.default_rng(zlib.crc32(f"{zone}/{vue}".encode()))), f"{IMG}/scanner/{zone}_{vue}_{fen}.png"); n += 1
                elif exam == "irm":
                    sauver(irm(zone, rng), f"{IMG}/irm/{zone}_{vue}.png"); n += 1
                else:
                    for fr in range(1, 5):
                        sauver(echo(zone, vue, fr, rng), f"{IMG}/echo/{zone}_{vue}_{fr}.png"); n += 1
    for cid, C in sorted(D["calques"].items()):
        A = D["ancres"].get(C["base"], {}).get(C["ancre"])
        if not A:
            print("ancre manquante :", cid, C["base"], C["ancre"])
            continue
        for v in range(1, C["var"] + 1):
            r = np.random.default_rng(zlib.crc32(f"{cid}/{v}".encode()))
            sauver(calque(cid, C, A, v, r), f"{IMG}/calques/{cid}_{v}.png"); n += 1
    b = np.random.default_rng(9).integers(0, 255, (256, 256)).astype(np.uint8)
    sauver(vers_rgb(Image.fromarray(b)), f"{IMG}/bruit.png"); n += 1
    sons()
    print(n, "images générées")


if __name__ == "__main__":
    main()
