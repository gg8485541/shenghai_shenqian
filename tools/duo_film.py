"""Encode combat and a half-speed replay from the same Godot frames."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg as ff
root=Path(sys.argv[1])
cases={
    'gun':('裂口钉爆','骨刃斩刀 × 三联铆钉铳','预热两斩，第三斩裂甲后，同靶六钉齐爆追加 18 破韧',187),
    'volley':('血引奔雷','追魂剑 × 群鸦短弓','主剑留印，伴飞鸦优先追击，第一道雷击伤害翻倍',223),
    'venom':('霜火催生','霜焰双剑 × 孢雾灯笼','预热冰火交替，迸裂后灯笼补 2 层孢蚀，随即汲取回血',187),
    'aegis':('剑瓷重铸','浮光剑阵 × 净秽圣盾','补入测试伤害，略去清算等待，直击破盾后重组基础值翻倍',423)}
tracks={k:[] for k in cases}
for row in (root/'frames.txt').read_text().splitlines():
    name,start,end,hp,ward,shell=row.split()
    key,t=name.split('_')
    tracks[key].append((int(t),name,int(start),int(end),hp,float(ward),shell))
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',n)
head,small=font(29),font(22)
ink,gold,light,grey='#091723','#ffd494','#83e4d9','#bed4dc'
v=ff.write_frames(str(root/'combat.mp4'),(1504,768),fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
next(v)
sheet=Image.new('RGB',(1504,768),ink)
for i,(k,(title,pair,desc,still)) in enumerate(cases.items()):
    frames=tracks[k]
    trigger=frames[-1][3]
    assert trigger>0 and len(frames)>=90
    for copies in (1,2):
        for t,name,start,end,hp,ward,shell in frames:
            if copies==2 and not trigger-54<=t<=trigger+67:continue
            with Image.open(root/(name+'.jpg')) as raw:
                page=Image.new('RGB',(1504,768),ink)
                page.paste(raw,(0,64))
            d=ImageDraw.Draw(page)
            d.text((26,11),title+'     /     '+pair,font=head,fill=gold)
            phase='联动触发' if end>=0 else ('等待接招' if start>=0 else '起手')
            speed='原速' if copies==1 else '慢放  0.5×'
            d.text((1476,15),f'+10 双专精     /     {phase}     /     {speed}',font=small,fill=light,anchor='ra')
            d.text((26,721),desc,font=small,fill=grey)
            metric={'gun':'目标韧性  '+shell,'volley':'伴飞雷鸦','venom':'生命  '+hp,'aegis':f'护膜  {ward:.1f}'}[k]
            d.text((1476,720),metric,font=small,fill=light,anchor='ra')
            if copies==1 and t==still:sheet.paste(page.resize((752,384),Image.Resampling.LANCZOS),(i%2*752,i//2*384))
            for _ in range(copies):v.send(page.tobytes())
v.close()
sheet.save(root/'overview.png')
print(ff.count_frames_and_secs(str(root/'combat.mp4')))
