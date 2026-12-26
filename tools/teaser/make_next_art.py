from PIL import Image, ImageFilter, ImageDraw
import numpy as np
import sys
R='./'; S=sys.argv[1]+'/'      # run at the project's root: python3 tools/teaser/make_next_art.py <folder with sil_*.png from silhouettes.gd>
W,H=2080,879; rng=np.random.default_rng(3)
sky=Image.open(R+'assets/env/photo/sky.jpg').convert('RGB'); print(sky.size)
k=W/sky.width; sky=sky.resize((W,int(sky.height*k)),3)
if sky.height<H: sky=sky.resize((int(sky.width*H/sky.height),H),3)
sky=sky.crop((0,max(0,sky.height-H-0),W,max(H,sky.height)))
a=np.asarray(sky).astype(float)/255
yy,xx=np.mgrid[0:H,0:W]; sx,sy=0.40*W,0.60*H
lum=a.mean(2,keepdims=True); t=(yy/H)[...,None]
top=np.array([.20,.12,.30]); bot=np.array([1.0,.50,.22])
grade=top*(1-np.clip(t*1.5,0,1))+bot*np.clip(t*1.5,0,1)
a=(0.45*a+0.55*lum)*grade*1.35
d=np.hypot(xx-sx,(yy-sy))[...,None]
a+=np.array([1,.62,.28])*0.62*np.exp(-(d/300)**1.3)+np.array([1,.35,.15])*0.25*np.exp(-d/620)
disc=np.clip((176-d)/2.5,0,1); a=a*(1-disc)+disc*np.array([1,.86,.56])
img=Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))
def hills(f,col,y,h,x0,op=1.0):
    im=Image.open(R+f).convert('RGBA'); w=int(im.width*h/im.height); im=im.resize((w,h),3); al=np.asarray(im)[...,3]
    tone=np.asarray(im)[...,:3].mean(2)/255
    out=np.zeros((h,w,4)); out[...,:3]=np.array(col)*(0.80+0.45*tone[...,None]); out[...,3]=al*op
    lay=Image.fromarray(np.clip(out,0,255).astype('uint8'),'RGBA')
    x=x0
    while x<W: img.paste(lay,(x,y),lay); x+=int(w*.93); lay=lay.transpose(0)
hills('assets/env/photo/hills_a.webp',(168,84,70),int(.44*H),300,-300)
hills('assets/env/photo/hills_b.webp',(92,42,52),int(.55*H),300,-120)
def rider(n,h,col):
    m=Image.open(S+'sil_%d.png'%n).convert('L'); m=m.point(lambda v:255-v); b=m.getbbox(); m=m.crop(b); m=m.resize((int(m.width*h/m.height),h),3)
    return m
def ridge(y0,amp,col,seed):
    r=np.random.default_rng(seed); x=np.arange(W); y=np.full(W,float(y0))
    for f,am in ((1.3,1),(3.1,.4),(7.7,.12),(23,.04),(61,.02)): y+=amp*am*np.sin(x/W*6.28*f+r.uniform(0,6.28))
    return y
def ground(y,col,grass,seed):
    r=np.random.default_rng(seed); dr=ImageDraw.Draw(img)
    dr.polygon([(i,y[i]) for i in range(0,W,2)]+[(W,H),(0,H)],fill=col)
    for _ in range(grass):
        x=int(r.integers(4,W-20)); h=r.uniform(6,26); dr.line([(x,y[x]+3),(x+r.uniform(-8,8),y[x]-h)],fill=col,width=2)
far=ridge(.775*H,14,0,5); 
for x,n,h in ((980,4,92),(1090,4,88),(1190,4,94),(1310,4,90),(1420,4,86),(1530,4,90)):
    m=rider(n,h,0); py=int(far[x])-h+6; img.paste((58,24,38),(x,py),m)
    ImageDraw.Draw(img).line([(x+44,py+30),(x+38,py-46)],fill=(58,24,38),width=3); ImageDraw.Draw(img).polygon([(x+38,py-46),(x+4,py-38),(x+39,py-28)],fill=(58,24,38))
ground(far,(58,24,38),300,1)
fog=np.asarray(img).astype(float); g=np.exp(-((yy-.80*H)/60)**2)[...,None]*0.28; img=Image.fromarray((fog*(1-g)+np.array([190,92,62])*g).astype('uint8'))
near=ridge(.90*H,16,0,9); near-=26*np.exp(-((np.arange(W)-sx)/330)**2)
m=rider(4,560,0); px=int(sx-m.width*.47); py=int(near[int(sx)])-560+14
sil=Image.new('L',(W,H),0); sil.paste(m,(px,py)); 
rim=np.asarray(sil.filter(ImageFilter.GaussianBlur(2))).astype(float)/255
b=np.asarray(img).astype(float); s=np.asarray(sil).astype(float)[...,None]/255
b=b*(1-s)+np.array([15,7,14])*s; img=Image.fromarray(b.astype('uint8'))
ground(near,(13,6,12),900,2)
b=np.asarray(img).astype(float); glow=np.asarray(img.filter(ImageFilter.GaussianBlur(26))).astype(float)
b=255-(255-b)*(255-glow*.22)/255; b+=rng.normal(0,2.2,(H,W,1))
Image.fromarray(np.clip(b,0,255).astype('uint8')).save(R+'assets/ui/art/next.webp',quality=84); Image.fromarray(np.clip(b,0,255).astype('uint8')).save(S+'next.png')
