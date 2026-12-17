import sys, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
W,H=1080,1920; FPS=30; DUR=float(sys.argv[2]) if len(sys.argv)>2 else 6.5
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
LG='/mnt/project-files/grafik/logo/final/'
F='/home/user/kurvenfieber/assets/fonts/'
fr=lambda s: ImageFont.truetype(F+'RacingSansOne-Regular.ttf',s)
fb=lambda s: ImageFont.truetype(F+'SairaSemiCondensed-Bold.ttf',s)
key=Image.open(LG+'keyart_ohne_text.jpg').convert('RGB')
# Hochformat-Ausschnitt um den Kart
kh=key.height; kw=int(kh*W/H); x0=int(key.width*0.58-kw/2); x0=max(0,min(key.width-kw,x0))
bg0=key.crop((x0,0,x0+kw,kh)).resize((W,H),Image.LANCZOS)
bg0=bg0.filter(ImageFilter.GaussianBlur(6)); bg0=ImageEnhance.Brightness(bg0).enhance(0.38)
logo=Image.open(LG+'logo_hochformat_transparent.png').convert('RGBA')
LW=940; logo=logo.resize((LW,int(logo.height*LW/logo.width)),Image.LANCZOS)
la=np.array(logo).astype(np.float32)
glow=logo.split()[3].filter(ImageFilter.GaussianBlur(40))
def ease(x): x=max(0,min(1,x)); return 1-(1-x)**3
def back(x):
    x=max(0,min(1,x)); c=1.7; return 1+(c+1)*(x-1)**3+c*(x-1)**2
def text_img(txt,font,fill,stroke=0,sc=(0,0,0)):
    d=ImageDraw.Draw(Image.new('RGBA',(1,1)))
    b=d.textbbox((0,0),txt,font=font,stroke_width=stroke)
    im=Image.new('RGBA',(b[2]-b[0]+20,b[3]-b[1]+20),(0,0,0,0))
    ImageDraw.Draw(im).text((10-b[0],10-b[1]),txt,font=font,fill=fill,stroke_width=stroke,stroke_fill=sc)
    return im
t_ca=text_img('CLOSED ALPHA',fr(118),(255,150,40,255),4,(20,10,0))
t_dt=text_img('START 23.12. · 17 UHR',fb(70),(255,255,255,255))
t_bw=text_img('Jetzt bewerben auf',fb(54),(220,230,245,255))
t_url=text_img('kurvenfieber.eu',fr(104),(255,255,255,255),3,(10,30,60))
def paste_a(base,im,cx,cy,a=1.0,s=1.0):
    if a<=0: return
    if s!=1.0: im=im.resize((max(1,int(im.width*s)),max(1,int(im.height*s))),Image.LANCZOS)
    if a<1:
        r=np.array(im); r[...,3]=(r[...,3]*a).astype(np.uint8); im=Image.fromarray(r)
    base.alpha_composite(im,(int(cx-im.width/2),int(cy-im.height/2)))
N=int(DUR*FPS)
for f in range(N):
    t=f/FPS
    BGD=os.environ.get('BGDIR')
    if BGD:
        fl=sorted(x for x in os.listdir(BGD) if x.endswith('.png'))
        bg=Image.open(os.path.join(BGD,fl[min(f//2+int(os.environ.get('BGSTART','0')),len(fl)-1)])).convert('RGB').resize((W,H)).filter(ImageFilter.GaussianBlur(14))
    else:
        kf='/tmp/tr/kaf/k%04d.png'%min(f+1,len(os.listdir('/tmp/tr/kaf')))
        bg=Image.open(kf).convert('RGB')
    dk=0.75-0.3*ease((t-1.2)/1.0)
    bg=ImageEnhance.Brightness(bg).enhance(dk)
    # unten dunkler für Text
    grad=np.linspace(0,1,H)[:,None,None]
    ba=np.array(bg).astype(np.float32)*(1-0.45*np.clip((grad-0.45)/0.4,0,1))
    bg=Image.fromarray(ba.astype(np.uint8))
    fa=ease(t/0.6)
    base=Image.blend(Image.new('RGB',(W,H),(0,0,0)),bg,fa).convert('RGBA')
    # Logo: Einschlag
    lt=(t-0.25)/0.55
    if lt>0:
        s=1.0+0.9*(1-back(lt)) if lt<1 else 1.0+0.01*math.sin((t-0.8)*1.2)
        a=ease(lt*1.6)
        cy=560
        # Glühen
        ga=min(1,lt)*(0.55+0.45*max(0,1-(t-0.8)*1.5) if t>0.8 else min(1,lt))
        gl=Image.new('RGBA',logo.size,(255,140,40,0)); gl.putalpha(glow.point(lambda v:int(v*0.9*ga)))
        paste_a(base,gl,W/2,cy,1,s*1.08)
        # Lichtstreif über das Logo
        L=la.copy()
        st=(t-0.9)/0.7
        if 0<st<1:
            yy,xx=np.mgrid[0:L.shape[0],0:L.shape[1]]
            pos=(xx+yy*0.5)/(L.shape[1]+L.shape[0]*0.5)
            band=np.exp(-((pos-(st*1.4-0.2))/0.05)**2)*1.2
            L[...,:3]=np.minimum(255,L[...,:3]+band[...,None]*255)
        paste_a(base,Image.fromarray(L.astype(np.uint8)),W/2,cy,a,s)
    # Weißblitz beim Einschlag
    flash=max(0,1-abs(t-0.8)/0.12)*0.85 if t<1.0 else 0
    # Texte
    for im,t0,cy,dy in ((t_ca,1.5,1030,60),(t_dt,1.85,1145,50)):
        p=ease((t-t0)/0.45); paste_a(base,im,W/2,cy+dy*(1-p),p)
    p=ease((t-2.5)/0.45); paste_a(base,t_bw,W/2,1280+40*(1-p),p)
    p=ease((t-2.75)/0.5)
    if p>0:
        pulse=1+0.035*math.sin((t-3.3)*5.5)*(1 if t>3.3 else 0)
        pw,ph=int(860*pulse),int(170*pulse)
        pill=Image.new('RGBA',(pw+60,ph+60),(0,0,0,0)); d=ImageDraw.Draw(pill)
        d.rounded_rectangle((30,30,30+pw,30+ph),radius=ph//2,fill=(255,110,20,235),outline=(255,210,120,255),width=5)
        pill=pill.filter(ImageFilter.GaussianBlur(0.6))
        paste_a(base,pill,W/2,1415,p,0.6+0.4*back(p) if p<1 else 1)
        paste_a(base,t_url,W/2,1410,p,(0.6+0.4*back(p) if p<1 else 1)*pulse)
    img=base.convert('RGB')
    if flash>0: img=Image.blend(img,Image.new('RGB',(W,H),(255,245,230)),flash)
    # Ausblenden am Ende
    fo=ease((t-(DUR-0.5))/0.5)
    if fo>0: img=Image.blend(img,Image.new('RGB',(W,H),(0,0,0)),fo*0.0)
    img.save(f'{out}/e{f:04d}.png')
