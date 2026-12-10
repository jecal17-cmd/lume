from PIL import Image, ImageDraw, ImageFilter
import math, os
A = os.path.expanduser('~/lume/assets/art')

def save(im, name):
    im.save(os.path.join(A, name))

# --- Lume (bird spirit) 96x96, facing right ---
im = Image.new('RGBA', (96,96), (0,0,0,0))
d = ImageDraw.Draw(im)
# glow lamp behind
glow = Image.new('RGBA', (96,96), (0,0,0,0))
gd = ImageDraw.Draw(glow)
gd.ellipse((8,30,46,68), fill=(140,230,150,110))
glow = glow.filter(ImageFilter.GaussianBlur(7))
im.alpha_composite(glow)
d = ImageDraw.Draw(im)
# body
d.ellipse((26,28,74,72), fill=(255,196,80,255))
# belly
d.ellipse((34,44,66,72), fill=(255,226,150,255))
# wing
d.ellipse((30,40,56,62), fill=(230,150,50,255))
# head tuft
d.polygon([(60,30),(72,14),(70,32)], fill=(255,196,80,255))
# beak
d.polygon([(74,42),(90,48),(74,54)], fill=(240,120,40,255))
# eye
d.ellipse((60,38,68,46), fill=(40,30,20,255))
d.ellipse((62,39,65,42), fill=(255,255,255,255))
# lamp (held below-left)
d.rectangle((14,52,26,70), fill=(90,90,110,255))
d.ellipse((15,44,25,56), fill=(170,255,180,255))
save(im, 'lume_placeholder.png')

# --- Beetle 64x40 ---
im = Image.new('RGBA', (64,40), (0,0,0,0))
d = ImageDraw.Draw(im)
for lx in (10,22,34,46):
    d.line((lx,30,lx-4,38), fill=(60,40,80,255), width=3)
d.ellipse((6,8,54,34), fill=(80,50,120,255))
d.ellipse((44,12,58,30), fill=(60,35,95,255))
d.ellipse((50,17,55,22), fill=(255,80,80,255))
d.arc((10,10,50,32), 200, 340, fill=(120,80,170,255), width=3)
save(im, 'beetle_placeholder.png')

# --- Flame icon 32x32 ---
im = Image.new('RGBA', (32,32), (0,0,0,0))
d = ImageDraw.Draw(im)
d.polygon([(16,2),(26,14),(24,24),(16,30),(8,24),(6,14)], fill=(255,150,40,255))
d.polygon([(16,10),(21,17),(16,26),(11,17)], fill=(255,230,120,255))
save(im, 'flame_icon.png')

# --- Pouso (stone lamp) 64x96 ---
im = Image.new('RGBA', (64,96), (0,0,0,0))
d = ImageDraw.Draw(im)
d.polygon([(20,96),(26,40),(38,40),(44,96)], fill=(110,110,125,255))
d.rectangle((14,88,50,96), fill=(90,90,105,255))
d.rectangle((18,28,46,42), fill=(110,110,125,255))
d.ellipse((24,8,40,28), fill=(200,255,210,255))
save(im, 'pouso_placeholder.png')

# --- Sleeping platform 96x24 ---
im = Image.new('RGBA', (96,24), (0,0,0,0))
d = ImageDraw.Draw(im)
d.rounded_rectangle((0,4,96,22), 8, fill=(120,120,140,255))
d.line((8,13,88,13), fill=(90,90,110,255), width=2)
save(im, 'platform_sleep_placeholder.png')

# --- Echo glyph 96x96 (spiral) ---
im = Image.new('RGBA', (96,96), (0,0,0,0))
d = ImageDraw.Draw(im)
pts=[]
for t in range(0, 720, 8):
    r = 4 + t/720.0*36
    a = math.radians(t*2)
    pts.append((48+r*math.cos(a), 48+r*math.sin(a)))
d.line(pts, fill=(140,240,255,255), width=5)
save(im, 'echo_placeholder.png')

# --- Feather item 40x56 ---
im = Image.new('RGBA', (40,56), (0,0,0,0))
d = ImageDraw.Draw(im)
d.polygon([(20,4),(34,24),(26,48),(20,52),(14,48),(6,24)], fill=(235,240,250,255))
d.line((20,8,20,52), fill=(180,190,210,255), width=2)
save(im, 'pena_placeholder.png')

# golden feather (planar pickup)
im = Image.new('RGBA', (40,56), (0,0,0,0))
d = ImageDraw.Draw(im)
d.polygon([(20,4),(34,24),(26,48),(20,52),(14,48),(6,24)], fill=(255,210,90,255))
d.line((20,8,20,52), fill=(220,160,60,255), width=2)
save(im, 'pena_dourada_placeholder.png')

# --- Vine 32x96 ---
im = Image.new('RGBA', (32,96), (0,0,0,0))
d = ImageDraw.Draw(im)
pts=[(16+6*math.sin(y/12.0), y) for y in range(0,96,4)]
d.line(pts, fill=(70,160,80,255), width=6)
for y in range(8,96,24):
    d.ellipse((16+6*math.sin(y/12.0), y, 16+6*math.sin(y/12.0)+12, y+8), fill=(90,190,100,255))
save(im, 'vine_placeholder.png')

# --- Backgrounds 960x540 ---
def grad(c1, c2, name, blobs=None):
    im = Image.new('RGB', (960,540))
    px = im.load()
    for y in range(540):
        t = y/539.0
        for x in range(0,960,4):
            c = tuple(int(c1[i]+(c2[i]-c1[i])*t) for i in range(3))
            for dx in range(4): px[x+dx,y]=c
    im = im.convert('RGBA')
    if blobs:
        ov = Image.new('RGBA', im.size, (0,0,0,0))
        od = ImageDraw.Draw(ov)
        for (bx,by,br,col) in blobs:
            od.ellipse((bx-br,by-br,bx+br,by+br), fill=col)
        ov = ov.filter(ImageFilter.GaussianBlur(40))
        im.alpha_composite(ov)
    save(im, name)

grad((8,18,14),(20,44,32),'bg_far.png',
     blobs=[(200,420,120,(20,60,40,120)),(700,380,150,(16,50,38,120))])
grad((0,0,0),(0,0,0),'bg_mid.png')
# redraw mid: transparent with dark root silhouettes
im = Image.new('RGBA',(960,540),(0,0,0,0))
d = ImageDraw.Draw(im)
for i,(x,w,h) in enumerate([(60,90,540),(300,60,420),(520,120,540),(760,70,380),(900,50,300)]):
    d.polygon([(x,540),(x+w//3,540-h*0.5),(x+w//2,540-h),(x+2*w//3,540-h*0.4),(x+w,540)], fill=(10,26,18,200))
save(im,'bg_mid.png')

# --- Question mark for ending 64x64 ---
im = Image.new('RGBA',(64,64),(0,0,0,0))
d = ImageDraw.Draw(im)
d.arc((14,6,50,36), 140, 400, fill=(255,230,140,255), width=8)
d.line((38,28,34,44), fill=(255,230,140,255), width=8)
d.ellipse((30,52,38,60), fill=(255,230,140,255))
save(im,'pergunta_placeholder.png')
print('art done:', sorted(os.listdir(A)))
