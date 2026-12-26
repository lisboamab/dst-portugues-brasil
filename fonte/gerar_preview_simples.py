"""Prévia simples da Workshop em JPG, PNG e GIF. Uso: gerar_preview_simples.py <pasta>"""
import sys
from PIL import Image, ImageDraw, ImageFont
n=1024; im=Image.new("RGB",(n,n),(0,130,60)); d=ImageDraw.Draw(im)
d.polygon([(512,130),(960,430),(512,730),(64,430)],fill=(250,210,30))
d.ellipse([332,250,692,610],fill=(20,50,120))
F="/mnt/c/Windows/Fonts/georgiab.ttf"
d.text((512,425),"PT",font=ImageFont.truetype(F,200),fill="white",anchor="mm")
d.text((512,860),"PT-BR",font=ImageFont.truetype(F,190),fill="white",anchor="mm")
im=im.resize((512,512),Image.LANCZOS)
im.save(sys.argv[1]+"/preview.jpg",quality=90)
im.save(sys.argv[1]+"/preview.png")
im.convert("P",palette=Image.ADAPTIVE).save(sys.argv[1]+"/preview.gif")
