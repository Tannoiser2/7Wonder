#!/usr/bin/env python3
"""Riscrive in italiano le etichette delle carte originali di 7 Wonders (prima edizione), sulla grafica originale.

Ogni carta ha:
  - il nome in un cartiglio verticale in basso a sinistra (si legge dal basso in alto);
  - in basso a destra i cartigli delle costruzioni gratuite che sblocca (simbolo in basso, nome sopra);
  - in alto, accanto al costo, il cartiglio della costruzione che la rende gratuita (si legge dall'alto in basso).
Si trovano i cartigli cercando le strisce chiare, si ridipinge lo sfondo con i colori del cartiglio stesso
e si scrive il testo italiano con Cinzel (simile al carattere delle carte).
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FONT = None
def font(px):
    return ImageFont.truetype(FONT, px)

def luce(a):
    return a.mean(2)

def _strisce(col_luce, xmin, xmax, wmin, wmax):
    """Tratti consecutivi di colonne chiare fra xmin e xmax con larghezza fra wmin e wmax."""
    out, x = [], xmin
    while x < xmax:
        if col_luce[x]:
            x0 = x
            while x < xmax and col_luce[x]:
                x += 1
            if wmin <= x - x0 <= wmax:
                out.append((x0, x))
        x += 1
    return out

def trova_verticale(L, x0, x1, y_da, y_a, soglia=135):
    """Estensione verticale di un cartiglio fra le colonne x0..x1: guarda i bordi interni, dove non c'è testo."""
    e1 = slice(x0 + 2, x0 + 6)
    e2 = slice(x1 - 6, x1 - 2)
    passo = 1 if y_a > y_da else -1
    dentro = False
    inizio = fine = None
    buco = 0
    for y in range(y_da, y_a, passo):
        ok = L[y, e1].mean() > soglia and L[y, e2].mean() > soglia
        if ok:
            if not dentro:
                inizio = y
                dentro = True
            fine = y
            buco = 0
        elif dentro:
            buco += 1
            if buco > 7:
                break
    return inizio, fine

def profilo(a, L, x0, x1, ya, yb, soglia=130):
    """Colore del cartiglio colonna per colonna (mediana dei pixel chiari): serve a ridipingere lo sfondo."""
    reg = a[ya:yb, x0:x1].astype(float)
    lr = L[ya:yb, x0:x1]
    prof = []
    for j in range(x1 - x0):
        m = lr[:, j] > soglia
        prof.append(np.median(reg[m, j], axis=0) if m.sum() > 3 else np.array([215., 215., 210.]))
    return np.array(prof)

def testo_ruotato(t, alto, lungo_max, colore, verso):
    """Immagine RGBA con il testo ruotato: verso +1 dal basso in alto, -1 dall'alto in basso."""
    px = int(alto)
    while px > 8:
        f = font(px)
        b = f.getbbox(t)
        if b[2] - b[0] <= lungo_max:
            break
        px -= 1
    f = font(px)
    b = f.getbbox(t)
    w, h = b[2] - b[0] + 4, b[3] - b[1] + 4
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((2 - b[0], 2 - b[1]), t, font=f, fill=colore)
    return im.rotate(90 if verso > 0 else -90, expand=True, resample=Image.BICUBIC)

import cv2

def cerca_cartiglio(a, xs, ys, wmin, wmax, hmin):
    """Il cartiglio più grande che contiene uno dei punti di prova (riempimento a colore simile).
    Restituisce (x0, y0, x1, y1, maschera) oppure None."""
    H, W = a.shape[:2]
    b = cv2.GaussianBlur(a, (5, 5), 0)
    meglio = None
    for tol in (30, 42):
        for y in ys:
            for x in xs:
                m = np.zeros((H + 2, W + 2), np.uint8)
                cv2.floodFill(b, m, (int(x), int(y)), (0, 0, 0), (tol,) * 3, (tol,) * 3,
                              cv2.FLOODFILL_MASK_ONLY | cv2.FLOODFILL_FIXED_RANGE | (255 << 8) | 4)
                m = m[1:-1, 1:-1]
                yy, xx = np.nonzero(m)
                if len(xx) < 50:
                    continue
                x0, x1, y0, y1 = xx.min(), xx.max(), yy.min(), yy.max()
                w, h = x1 - x0 + 1, y1 - y0 + 1
                if not (wmin <= w <= wmax and h >= hmin):
                    continue
                # il cartiglio è chiaro e poco colorato
                px = a[m > 0].astype(float)
                if px.mean() < 120:
                    continue
                riemp = len(xx) / (w * h)
                if riemp < .30:
                    continue
                v = len(xx)
                if meglio is None or v > meglio[0]:
                    meglio = (v, (int(x0), int(y0), int(x1), int(y1), m))
        if meglio:
            break
    return meglio[1] if meglio else None

def colori_colonne(a, m, x0, x1, y0, y1):
    reg = a[y0:y1, x0:x1].astype(float)
    mm = m[y0:y1, x0:x1] > 0
    prof = []
    ultimo = np.array([215., 215., 210.])
    for j in range(x1 - x0):
        k = mm[:, j]
        if k.sum() > 4:
            ultimo = np.median(reg[k, j], axis=0)
        prof.append(ultimo)
    return np.array(prof)

def dipingi(out, prof, x0, y0, y1, cappello=0):
    w = len(prof)
    arr = np.zeros((y1 - y0, w, 4), np.uint8)
    arr[:, :, :3] = np.clip(prof[None], 0, 255).astype(np.uint8)
    arr[:, :, 3] = 255
    if cappello:
        r = w / 2
        for yy in range(min(int(r), y1 - y0)):
            dy = r - yy - .5
            half = (max(0.0, r * r - dy * dy)) ** .5
            for xx in range(w):
                if abs(xx + .5 - r) > half:
                    arr[yy, xx, 3] = 0
    out.alpha_composite(Image.fromarray(arr, 'RGBA'), (x0, y0))

def nome_principale(img, nome, colore=(46, 46, 46, 255), fisso=None):
    """Il cartiglio del nome in basso a sinistra. Se il nome italiano è più lungo, il cartiglio si allunga verso l'alto.
    fisso: (x0, y0, x1, y1) in frazioni della carta, per le carte dove il cartiglio non si distingue dal bordo (i leader)."""
    a = np.asarray(img.convert('RGB'))
    H, W = a.shape[:2]
    r = None
    if fisso is None:
        r = cerca_cartiglio(a, range(int(W * .07), int(W * .19), 4), [int(H * .88), int(H * .80), int(H * .93)], int(W * .045), int(W * .11), int(H * .12))
    else:
        x0, y0, x1, y1 = int(fisso[0] * W), int(fisso[1] * H), int(fisso[2] * W), int(fisso[3] * H)
        L = a.astype(float).mean(2)
        m = np.zeros(L.shape, np.uint8)
        m[y0:y1, x0:x1] = (L[y0:y1, x0:x1] > 150).astype(np.uint8) * 255
        r = (x0, y0, x1, y1, m)
    if r is None:
        return img, False
    x0, yt, x1, yb, m = r
    larg = x1 - x0 + 1
    prof = colori_colonne(a, m, x0, x1 + 1, yt, yb)
    alto = larg * .68
    f = font(int(alto))
    b = f.getbbox(nome.upper())
    serve = (b[2] - b[0]) + larg * .62
    top = int(min(yt, yb - serve))
    top = max(top, int(H * .30))
    out = img.convert('RGBA')
    if top < yt:
        # cartiglio più lungo: ombra leggera e punta arrotondata come l'originale
        sh = Image.new('L', out.size, 0)
        ImageDraw.Draw(sh).rounded_rectangle([x0 + 2, top + 3, x1 + 2, yb], radius=larg // 2, fill=90)
        sh = sh.filter(ImageFilter.GaussianBlur(3))
        nero = Image.new('RGBA', out.size, (0, 0, 0, 0))
        nero.putalpha(sh)
        out = Image.alpha_composite(out, nero)
        dipingi(out, prof, x0, top, yb, cappello=1)
    else:
        dipingi(out, prof, x0 + 1, int(yt + larg * .45), yb - 2)
    t = testo_ruotato(nome.upper(), alto, yb - max(top, yt) - larg * .50, colore, +1)
    out.alpha_composite(t, (int(x0 + (larg - t.width) / 2 + 1), int(yb - larg * .20 - t.height)))
    return out.convert('RGB'), True

def cartigli_destra(img, nomi, colore=(50, 38, 28, 255)):
    """I cartigli delle costruzioni gratuite in basso a destra: si tiene il simbolo, si cambia il nome."""
    if not nomi:
        return img, 0
    a = np.asarray(img.convert('RGB'))
    H, W = a.shape[:2]
    af = a.astype(float)
    sat = af.max(2) - af.min(2)
    trovati = []
    x = int(W * .95)
    while x > W * .60 and len(trovati) < len(nomi):
        r = cerca_cartiglio(a, range(x - 50, x, 5), [int(H * .86), int(H * .82)], int(W * .035), int(W * .075), int(H * .10))
        if r is None:
            x -= 20
            continue
        trovati.append(r)
        x = r[0] - 4
    trovati.reverse()
    out = img.convert('RGBA')
    fatti = 0
    for r, nome in zip(trovati, nomi[-len(trovati):] if trovati else []):
        x0, yt, x1, yb, m = r
        w = x1 - x0 + 1
        cx = slice(x0 + w // 4, x1 - w // 4)
        # il simbolo sta in fondo: righe con colori accesi al centro
        yi = yb
        visto, buco = False, 0
        for y in range(yb - 2, yt + w, -1):
            if (sat[y, cx] > 60).mean() > .25:
                yi, visto, buco = y, True, 0
            elif visto:
                buco += 1
                if buco > 8:
                    break
            elif yb - y > w * 1.6:
                break
        sopra = yi - 4
        bordo = max(2, w // 10)
        xa, xb = x0 + bordo, x1 - bordo + 1
        prof = colori_colonne(a, m, xa, xb, yt, sopra)
        dipingi(out, prof, xa, int(yt + w * .35), sopra)
        t = testo_ruotato(nome.upper(), (xb - xa) * .78, sopra - yt - w * .45, colore, +1)
        out.alpha_composite(t, (int(xa + (xb - xa - t.width) / 2), int(sopra - 3 - t.height)))
        fatti += 1
    return out.convert('RGB'), fatti

def cartiglio_alto(img, nome, colore=(46, 46, 46, 255)):
    """Il cartiglio in alto accanto al costo: il nome della costruzione che rende gratuita questa carta."""
    a = np.asarray(img.convert('RGB'))
    H, W = a.shape[:2]
    r = cerca_cartiglio(a, range(int(W * .16), int(W * .30), 4), [int(H * .08), int(H * .12)], int(W * .03), int(W * .07), int(H * .07))
    if r is None:
        return img, False
    x0, yt, x1, yb, m = r
    w = x1 - x0 + 1
    bordo = max(2, w // 10)
    xa, xb = x0 + bordo, x1 - bordo + 1
    prof = colori_colonne(a, m, xa, xb, yt, yb)
    out = img.convert('RGBA')
    dipingi(out, prof, xa, yt + 3, yb - 3)
    t = testo_ruotato(nome.upper(), (xb - xa) * .80, yb - yt - 10, colore, -1)
    out.alpha_composite(t, (int(xa + (xb - xa - t.width) / 2), int(yt + 5)))
    return out.convert('RGB'), True
