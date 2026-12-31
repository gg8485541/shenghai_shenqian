"""Show the +10 branches with their independent combat values."""
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg as ff
root=Path(sys.argv[1])
cases={
 'toxic':('霜焰双剑 A','毒火爆燃','预置三孢   /   交替四击，消耗一层火引爆全部孢蚀',56,70,'#d2ee82'),
 'thermal':('霜焰双剑 B','骤冷热爆','预热一轮并预置三孢   /   冰火同时破碎，削去当前 35% 韧性，保留孢蚀',46,60,'#88e6ff'),
 'spread':('孢雾灯笼 A','孢衣汲取','负伤并预置两孢   /   主击凑足四孢，吸收三层回血，三秒后孢囊扩散',339,357,'#a2efb5'),
 'brood':('孢雾灯笼 B','脓血溃烂','负伤并预置两孢与流血   /   双噬保留孢蚀，末噬满四层引发传染与双虫回咬',271,283,'#ffb77a')}
rows={k:[] for k in cases}
for line in (root/'frames.txt').read_text().splitlines():
    key,*rest=line.split()
    k,t=key.split('_')
    rows[k].append((int(t),key,*map(int,rest)))
assert sum(map(len,rows.values()))==341
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',n)
title,label=font(29),font(21)
ink='#091723'
v=ff.write_frames(str(root/'combat.mp4'),(1504,768),fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
next(v)
sheet=Image.new('RGB',(1504,768),ink)
for idx,(k,(name,skill,desc,event,still,hue)) in enumerate(cases.items()):
    assert rows[k][-1][2]==event
    for copies in (1,3):
        for tick,key,when,hp,shell,spores,ice,fire,other in rows[k]:
            if copies>1 and not event-32<=tick<=event+58:continue
            page=Image.new('RGB',(1504,768),ink)
            with Image.open(root/(key+'.jpg')) as im:page.paste(im,(0,64))
            d=ImageDraw.Draw(page)
            d.text((26,11),name+'     /     '+skill,font=title,fill=hue)
            speed='原速' if copies==1 else '0.33× 慢放'
            d.text((1476,16),f'+10 靶场     /     {speed}      {tick/100:.2f} s',font=label,fill='#c1dbe7',anchor='ra')
            d.text((26,720),desc,font=label,fill='#dbebf4')
            data=f'霜 {ice}    火 {fire}    孢蚀 {spores}    韧性 {shell}' if idx<2 else f'生命 {hp}    宿主孢蚀 {spores}'
            if k=='spread':data+=f'    后排孢蚀 {other}'
            d.text((1475,720),data,font=label,fill=hue,anchor='ra')
            if copies==1 and tick==still:sheet.paste(page.resize((752,384),Image.Resampling.LANCZOS),(idx%2*752,idx//2*384))
            for _ in range(copies):v.send(page.tobytes())
v.close()
sheet.save(root/'overview.png')
print(ff.count_frames_and_secs(str(root/'combat.mp4')))
