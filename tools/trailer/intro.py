# Logo-Intro 2.2 s (66 Bilder), Aufprall bei Bild 42 (1.4 s)
import math, random
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
W,H=1080,1920; N=66; HIT=42
random.seed(3)
logo=Image.open('/home/user/kurvenfieber/assets/ui/logo.png').convert('RGBA')
lw=980; logo=logo.resize((lw,int(logo.height*lw/logo.width)),Image.LANCZOS)
streaks=[(random.uniform(0,W),random.uniform(0,H),random.uniform(200,900),random.uniform(3,10),random.choice([(255,150,40),(255,90,30),(80,170,255),(255,220,120)])) for _ in range(70)]
def ease(x): return 1-(1-x)**3
for f in range(N):
    t=f/30.0
    im=Image.new('RGB',(W,H),(6,6,12))
    # Hintergrund-Glühen
    g=Image.new('RGB',(W,H),(0,0,0)); d=ImageDraw.Draw(g)
    pulse=0.5+0.5*min(1,f/HIT)
    d.ellipse([W/2-700,H/2-500,W/2+700,H/2+500],fill=(int(90*pulse),int(30*pulse),int(10*pulse)))
    im=Image.blend(im,g.filter(ImageFilter.GaussianBlur(160)),0.9)
    # Speed-Streifen (zur Mitte hin, schneller vor dem Aufprall)
    lay=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(lay)
    sp=3000 if f<HIT else 900
    for (x,y,l,w,c) in streaks:
        yy=(y+t*sp*(0.6+w/10))%(H+l)-l
        a=int(200 if f<HIT else max(0,200-(f-HIT)*12))
        d.line([(x,yy),(x,yy+l)],fill=c+(a,),width=int(w))
    lay=lay.filter(ImageFilter.GaussianBlur(2))
    im=Image.alpha_composite(im.convert('RGBA'),lay)
    cx,cy=W/2,H/2-60
    sx=sy=0
    if f>=HIT:
        k=f-HIT
        # Schockwelle
        r=ease(min(1,k/14))*900; a=max(0,255-k*14)
        ring=Image.new('RGBA',(W,H),(0,0,0,0)); dr=ImageDraw.Draw(ring)
        dr.ellipse([cx-r,cy-r*0.55,cx+r,cy+r*0.55],outline=(255,190,90,a),width=14)
        im=Image.alpha_composite(im,ring.filter(ImageFilter.GaussianBlur(4)))
        sh=max(0,14-k*1.5); sx=random.uniform(-sh,sh); sy=random.uniform(-sh,sh)
        s=1.0+0.04*(1-math.exp(-k/12))  # langsames Nachziehen
        al=1.0
    else:
        p=f/HIT
        s=1+2.2*(1-ease(p)) ; al=min(1,p*1.6)
    L=logo.resize((int(logo.width*s),int(logo.height*s)),Image.LANCZOS)
    if al<1:
        L.putalpha(L.getchannel('A').point(lambda v:int(v*al)))
    # Glanz-Streif über das Logo nach dem Aufprall
    if HIT+6<=f<=HIT+20:
        p=(f-HIT-6)/14; band=Image.new('L',L.size,0); db=ImageDraw.Draw(band)
        x0=-300+p*(L.width+600); db.polygon([(x0,0),(x0+140,0),(x0+40,L.height),(x0-100,L.height)],fill=170)
        band=band.filter(ImageFilter.GaussianBlur(12))
        white=Image.new('RGBA',L.size,(255,255,255,0)); white.putalpha(Image.composite(band,Image.new('L',L.size,0),L.getchannel('A')))
        L=Image.alpha_composite(L,white)
    glow=L.filter(ImageFilter.GaussianBlur(30))
    gl=Image.new('RGBA',im.size,(0,0,0,0)); gl.paste(glow,(int(cx-L.width/2+sx),int(cy-L.height/2+sy)),glow)
    im=Image.alpha_composite(im,ImageEnhance.Brightness(gl).enhance(1.3) if f>=HIT else gl)
    im.paste(L,(int(cx-L.width/2+sx),int(cy-L.height/2+sy)),L)
    # Untertitel
    if f>=HIT+4:
        from PIL import ImageFont
        fn=ImageFont.truetype('/home/user/kurvenfieber/assets/fonts/SairaSemiCondensed-Bold.ttf',54)
        a=min(255,(f-HIT-4)*30); tl=Image.new('RGBA',im.size,(0,0,0,0)); dt=ImageDraw.Draw(tl)
        txt='CLOSED ALPHA · 23.12.'; tw=dt.textlength(txt,font=fn)
        dt.text((W/2-tw/2,cy+L.height/2+40),txt,font=fn,fill=(255,200,80,a))
        im=Image.alpha_composite(im,tl)
    im=im.convert('RGB')
    if f==HIT or f==HIT+1:
        im=Image.blend(im,Image.new('RGB',(W,H),(255,240,220)),0.75 if f==HIT else 0.35)
    im.save('/tmp/v2/intro/f%04d.png'%f)
