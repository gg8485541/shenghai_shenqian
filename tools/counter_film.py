"""Show the +10 branches with their independent combat values."""
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg as ff
root=Path(sys.argv[1])
cases={
 'breach':('骨刃斩刀 × 三联铆钉铳','破口追击','预设 10 韧   /   主臂重劈破甲，副臂首枚铆钉接击，后续铆钉正常结算',127,137,'#ffb87c'),
 'bash':('净秽圣盾','圣盾反震','测试直击   /   每吸收 4 点蓄一格，满三格破膜，盾影冲撞追加 12 破韧',172,190,'#ffda71'),
 'fan':('净秽圣盾 × 浮光剑阵 A','碎盾分射','测试直击   /   三把剑依次升起，破膜后分别锁定三只敌人',172,200,'#7bf8e9'),
 'focus':('浮光剑阵 B × 圣盾 × 背臂铆钉铳','三臂集火','测试直击，后排预设 3 韧   /   背臂击穿后排，三剑追击，只有首剑获得破口加成',172,197,'#ffda95')}
rows={k:[] for k in cases}
for line in (root/'frames.txt').read_text().splitlines():
    key,*rest=line.split()
    k,t=key.split('_')
    rows[k].append((int(t),key,*rest))
assert sum(map(len,rows.values()))==324
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',n)
title,label=font(29),font(21)
ink='#091723'
v=ff.write_frames(str(root/'combat.mp4'),(1504,768),fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
next(v)
sheet=Image.new('RGB',(1504,768),ink)
for idx,(k,(name,skill,desc,event,still,hue)) in enumerate(cases.items()):
    assert len(rows[k])==81
    for copies in (1,3):
        for tick,key,charge,gaps,shots,hits,ward,shell in rows[k]:
            if copies>1 and not event-48<=tick<=event+78:continue
            page=Image.new('RGB',(1504,768),ink)
            with Image.open(root/(key+'.jpg')) as im:page.paste(im,(0,64))
            d=ImageDraw.Draw(page)
            d.text((26,11),name+'     /     '+skill,font=title,fill=hue)
            speed='原速' if copies==1 else '0.33× 慢放'
            d.text((1476,16),f'+10 靶场     /     {speed}      {tick/100:.2f} s',font=label,fill='#c1dbe7',anchor='ra')
            d.text((26,720),desc,font=label,fill='#dbebf4')
            data=f'蓄能 {charge} / 3     破口 {gaps}     命中 {hits}' if idx else f'剩余韧性 {shell}     破口 {gaps}     命中 {hits}'
            d.text((1475,720),data,font=label,fill=hue,anchor='ra')
            if copies==1 and tick==still:sheet.paste(page.resize((752,384),Image.Resampling.LANCZOS),(idx%2*752,idx//2*384))
            for _ in range(copies):v.send(page.tobytes())
v.close()
sheet.save(root/'overview.png')
print(ff.count_frames_and_secs(str(root/'combat.mp4')))
