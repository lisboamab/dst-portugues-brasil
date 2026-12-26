"""Desenha o ícone original do mod e a imagem de prévia da Workshop. Uso: gerar_icone.py <pasta do mod> <pasta workshop>"""
import sys, io, struct, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
MOD, WS = sys.argv[1:3]
F = "/mnt/c/Windows/Fonts/"
random.seed(7)
INK=(28,22,18); PAPEL=(222,202,160); VERDE=(63,107,62); AMARELO=(214,170,62); AZUL=(44,66,98)

def tremido(pts, a=5, passo=14):
    out=[]
    for (x0,y0),(x1,y1) in zip(pts, pts[1:]+pts[:1]):
        n=max(1,int(math.hypot(x1-x0,y1-y0)/passo))
        out += [(x0+(x1-x0)*i/n+random.uniform(-a,a), y0+(y1-y0)*i/n+random.uniform(-a,a)) for i in range(n)]
    return out
def forma(d, pts, cor, larg=12, a=5):
    p=tremido(pts,a); d.polygon(p, fill=cor); d.line(p+p[:2], fill=INK, width=larg, joint="curve")
def circ(cx,cy,r,n=40): return [(cx+r*math.cos(2*math.pi*i/n), cy+r*math.sin(2*math.pi*i/n)) for i in range(n)]
def fundo(w,h):
    im=Image.new("RGB",(w,h),PAPEL); d=ImageDraw.Draw(im)
    for _ in range(w*h//900):
        x,y=random.random()*w,random.random()*h; c=random.randint(-14,8)
        d.line([(x,y),(x+random.uniform(-40,40),y+random.uniform(-12,12))], fill=tuple(v+c for v in PAPEL), width=2)
    v=Image.new("L",(w,h),0); ImageDraw.Draw(v).ellipse([-w*.12,-h*.12,w*1.12,h*1.12],fill=255)
    return Image.composite(im, Image.new("RGB",(w,h),(96,74,50)), v.filter(ImageFilter.GaussianBlur(w//9)))
def emblema(d, cx, cy, e, a=4):
    forma(d,[(cx-430*e,cy-290*e),(cx+430*e,cy-290*e),(cx+430*e,cy+290*e),(cx-430*e,cy+290*e)],VERDE,int(26*e),a)
    forma(d,[(cx,cy-245*e),(cx+375*e,cy),(cx,cy+245*e),(cx-375*e,cy)],AMARELO,int(20*e),a)
    forma(d,circ(cx,cy,168*e),AZUL,int(20*e),a*.6)
    f=ImageFont.truetype(F+"georgiab.ttf",int(205*e)); d.text((cx,cy-8*e),"PT",font=f,fill=(240,230,205),anchor="mm")
# ícone
im=fundo(1024,1024); d=ImageDraw.Draw(im); emblema(d,512,440,1.05)
d.text((512,870),"BRASIL",font=ImageFont.truetype(F+"georgiab.ttf",190),fill=INK,anchor="mm")
im.resize((512,512),Image.LANCZOS).save(WS+"/icone.png")
# prévia da Workshop (quadrada, < 1 MB)
im=fundo(1024,1024); d=ImageDraw.Draw(im); emblema(d,512,350,.88)
d.text((512,735),"Português",font=ImageFont.truetype(F+"georgiab.ttf",150),fill=INK,anchor="mm")
d.text((512,860),"do Brasil",font=ImageFont.truetype(F+"georgiab.ttf",96),fill=INK,anchor="mm")
im.resize((512,512),Image.LANCZOS).save(WS+"/preview.png")
# modicon.tex: KTEX, DXT5, 2D, 8 mips, de cabeça para baixo como o jogo espera
base=Image.open(WS+"/icone.png").convert("RGBA").transpose(Image.FLIP_TOP_BOTTOM)
mips=[]
for i in range(8):
    n=128>>i; m=base.resize((max(n,4),)*2,Image.LANCZOS); b=io.BytesIO(); m.save(b,"DDS",pixel_format="DXT5")
    mips.append((n,b.getvalue()[128:]))
with open(MOD+"/modicon.tex","wb") as f:
    f.write(b"KTEX"+struct.pack("<I",0xFFF10220))
    for n,dat in mips: f.write(struct.pack("<HHHI",n,n,0,len(dat)))
    for _,dat in mips: f.write(dat)
open(MOD+"/modicon.xml","w").write('<Atlas><Texture filename="modicon.tex" /><Elements><Element name="modicon.tex" u1="0.00390625" u2="0.99609375" v1="0.00390625" v2="0.99609375" /></Elements></Atlas>\n')
