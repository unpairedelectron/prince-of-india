from PIL import Image, ImageDraw, ImageFont, ImageFilter
import sys, glob
F=__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'../../assets/ui/fonts/')
R=F+'rozha_one.woff2'
def text(o,xy,s,size,fill,anchor='lm'):
    f=ImageFont.truetype(R,size); sh=Image.new('RGBA',o.size,(0,0,0,0)); d=ImageDraw.Draw(sh)
    d.text((xy[0],xy[1]+size*.04),s,font=f,fill=(15,5,0,230),anchor=anchor); sh=sh.filter(ImageFilter.GaussianBlur(size*.09)); o.alpha_composite(sh); o.alpha_composite(sh)
    ImageDraw.Draw(o).text(xy,s,font=f,fill=fill,anchor=anchor)
def banner(src,out):
    # whole picture kept (nothing cropped, Kling's marks included); the left is carried on into dark for the title
    i=Image.open(src).convert('RGB'); k=2; W,H=1024*k,500*k; w=round(i.width*H/i.height); i=i.resize((w,H),Image.LANCZOS)
    o=Image.new('RGB',(W,H)); pad=W-w
    mir=i.crop((0,0,pad,H)).transpose(Image.FLIP_LEFT_RIGHT); r=Image.new('L',(pad,1)); r.putdata([int(255*max(0,1-(pad-1-x)/26)) for x in range(pad)])
    ext=mir.resize((pad,H)); soft=Image.new('RGB',(pad+200,H)); soft.paste(mir,(0,0)); soft.paste(i.crop((0,0,200,H)),(pad,0)); soft=soft.filter(ImageFilter.GaussianBlur(9)).crop((0,0,pad,H))
    o.paste(Image.composite(ext,soft,r.resize((pad,H))),(0,0)); o.paste(i,(pad,0))
    m=Image.new('L',(W,1)); m.putdata([int(215*max(0,1-x/(W*.52))**.8) for x in range(W)]); m=m.resize((W,H)); v=Image.new('L',(1,H)); v.putdata([int(255*min(1,max(.12,(y-60)/240))) for y in range(H)]); from PIL import ImageChops; m=ImageChops.multiply(m,v.resize((W,H))); o=Image.composite(Image.new('RGB',(W,H),(26,9,6)),o,m).convert('RGBA')
    text(o,(90,H*.45),'AJEYA',235,(255,236,196)); text(o,(98,H*.63),'Legends Who Never Bowed',66,(255,200,98))
    o.convert('RGB').resize((1024,500),Image.LANCZOS).save(out)
def poster(src,out):
    o=Image.open(src).convert('RGBA'); W,H=o.size
    text(o,(W/2,H*.105),'AJEYA',round(W*.235),(255,236,196),'mm'); text(o,(W/2,H*.18),'Legends Who Never Bowed',round(W*.062),(255,200,98),'mm')
    o.convert('RGB').save(out,quality=93)
globals()[sys.argv[1]](*sys.argv[2:])
