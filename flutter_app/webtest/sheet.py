"""sheet.py <out.jpg> <columns> <width each> files... : contact sheet"""
import sys; from PIL import Image, ImageDraw
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); L=[Image.open(f).convert('RGB') for f in sys.argv[4:]]; L=[i.resize((w,int(i.height*w/i.width))) for i in L]; h=max(i.height for i in L); r=-(-len(L)//c); s=Image.new('RGB',(c*(w+4),r*(h+4)),(120,120,120))
for k,i in enumerate(L): s.paste(i,(k%c*(w+4),k//c*(h+4))); ImageDraw.Draw(s).text((k%c*(w+4)+4,k//c*(h+4)+3),str(k),fill=(255,0,0))
s.save(o,quality=86)
