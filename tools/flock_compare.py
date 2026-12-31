"""Same-tick comparison of two Godot flock_capture runs."""
import sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import imageio_ffmpeg as ff
old,new=map(Path,sys.argv[1:3])
for filename,n in [('audit.txt',1000),('frames.txt',300)]:
    a=(old/filename).read_bytes()
    assert a==(new/filename).read_bytes() and len(a.splitlines())==n
ticks=[int(x.split()[0].split('_')[1]) for x in (new/'frames.txt').read_text().splitlines()]
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',n)
h,b=font(33),font(25)
def source(root,tick):
    with Image.open(root/f'volley_{tick:04}.jpg') as im:return im.convert('RGB')
writer=ff.write_frames(str(new/'compare.mp4'),(1504,1440),fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
next(writer)
for title,at,color,desc in [('血鸦',216,'#ff96a0','振翅扑杀   /   交叉爪痕   /   回旋归队'),('腐鸦',716,'#b7f686','连吐五泡   /   毒雾绽开   /   孢子跳传')]:
    for copies in (1,4):
        for t in ticks:
            if not at-55<=t<=at+73:continue
            p=Image.new('RGB',(1504,1440),'#08151e')
            d=ImageDraw.Draw(p)
            d.text((26,15),title+'     /     改前',font=h,fill='#bccdd4')
            d.text((1478,21),('原速' if copies==1 else '0.25× 慢放')+'      ·      同步靶场',font=b,fill='#bddced',anchor='ra')
            p.paste(source(old,t),(0,80))
            d.text((26,735),title+'     /     改后',font=h,fill=color)
            d.text((1478,742),desc,font=b,fill=color,anchor='ra')
            p.paste(source(new,t),(0,800))
            for _ in range(copies):writer.send(p.tobytes())
writer.close()
print(ff.count_frames_and_secs(str(new/'compare.mp4')))
sheet=Image.new('RGB',(1504,770),'#08151e')
d=ImageDraw.Draw(sheet)
for i,(t,label,col) in enumerate([(207,'血鸦  /  扑杀','#ff9eab'),(230,'交叉撕裂','#ff9eab'),(710,'腐鸦  /  连吐毒泡','#bef784'),(733,'孢雾爆开','#bef784')]):
    x,y=i%2*752,i//2*385
    sheet.paste(source(new,t).resize((752,320),Image.Resampling.LANCZOS),(x,y+65))
    d.text((x+24,y+12),label,font=b,fill=col)
sheet.save(new/'attacks.png')
