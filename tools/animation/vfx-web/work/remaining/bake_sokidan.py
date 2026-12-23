"""Recolour the original Bo cells into the reference's gold/white energy palette."""
from pathlib import Path
from PIL import Image
HERE=Path(__file__).resolve().parent
im=Image.open(HERE/"anime-refs/112-strip.png").convert("RGBA")
pixels=[]
for r,g,b,a in list(im.getdata()):
    white=min(r,g,b)/255
    pixels.append((255,round(165+90*white),round(24+231*white),a))
im.putdata(pixels)
im.save(HERE/"art/ki-gold-strip.webp",lossless=True,exact=True)
