"""Encode the fixed-clock traits_capture.gd recording using only captured state."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg as ff

root=Path(sys.argv[1])
cases={
    'volley':('群鸦短弓','雷鸦伴飞','每 5 次主箭伤害召来一只雷鸦，独立放电，存续 8 秒',717),
    'gun':('三联铆钉铳','六钉齐爆','六枚铆钉集中引爆，碎片不重复造成伤害',73),
    'cleaver':('骨刃斩刀','三斩裂甲','同一目标第三斩追加 24 破韧，施加易伤',57),
    'seasons':('霜焰双剑','冷热迸裂','冰与火交替命中四次，双极剑印同时破碎',57),
    'venom':('孢雾灯笼','孢衣汲取','负伤时从宿主回收 3 层孢蚀，满血保留层数',57),
    'aegis':('净秽圣盾','碎瓷重组','主动护膜承受测试直击破碎，短效薄膜重组',83),
    'swords':('浮光剑阵','清算回护','刻印期补入测试伤害，清算后获得护膜，略去等待',347),
    'hunt':('追魂剑','收魂充压','主剑斩杀低血后排，回收 8 点压力',60),
    'mix':('三臂同放','协同观察','主臂群鸦短弓    /    副臂三联铆钉铳    /    背槽霜焰双剑',217)}
tracks={k:[] for k in cases}
for line in (root/'frames.txt').read_text().splitlines():
    name=line.split()[0]
    key,t=name.split('_')
    hp,ward,pressure,birds,marks=line.split(']')[-1].split()
    tracks[key].append((int(t),name,hp,ward,pressure,birds))
assert sum(map(len,tracks.values()))==769
assert [int(r[-1]) for r in tracks['volley'] if r[0] in [0,67,317,567,867,1117,1367]]==[0,1,2,3,2,1,0]
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',n)
head,small,caption=font(28),font(22),font(19)
ink,gold,light,grey='#091723','#ffd494','#83e4d9','#bed4dc'
def source(name):
    with Image.open(root/(name+'.jpg')) as image:
        assert image.size==(1504,640)
        return image.convert('RGB')
def encode(name):
    writer=ff.write_frames(str(root/name), (1504,768),fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
    next(writer)
    return writer
v=encode('combat.mp4')
r=encode('ravens.mp4')
overview=Image.new('RGB',(1440,1512),ink)
pen=ImageDraw.Draw(overview)
for j,(key,(weapon,title,detail,at)) in enumerate(cases.items()):
    page=Image.new('RGB',(1504,768),ink)
    d=ImageDraw.Draw(page)
    d.text((27,12),weapon+'      /      '+title,font=head,fill=gold)
    d.text((27,714),detail,font=small,fill=grey)
    copies=1 if key=='volley' else 2
    for t,name,hp,ward,pressure,birds in tracks[key]:
        im=source(name)
        page.paste(im,(0,64))
        status='靶场     /     +10     /     '+('原速' if copies==1 else '0.5×')
        d.rectangle((800,0,1504,62),fill=ink)
        d.text((1477,16),status,font=small,fill=light,anchor='ra')
        data={'volley':f'伴飞  {birds} / 3       {t/100:05.2f} s','venom':f'生命  {hp} / 100','aegis':f'护膜  {float(ward):.1f}','swords':f'护膜  {float(ward):.1f}','hunt':f'压力  {pressure}'}.get(key,f'{t/100:.2f} s')
        d.rectangle((1060,704,1504,767),fill=ink)
        d.text((1477,714),data,font=small,fill=light,anchor='ra')
        raw=page.tobytes()
        for _ in range(copies):v.send(raw)
        if key=='volley':r.send(raw)
        if key!='mix' and t==at:
            x=10+(j%2)*716
            y=378*(j//2)
            pen.text((x+7,y+13),weapon,font=head,fill=gold)
            pen.text((x+691,y+16),title,font=small,fill=light,anchor='ra')
            overview.paste(im.resize((702,299),Image.Resampling.LANCZOS),(x,y+58))
v.close()
r.close()
overview.save(root/'overview.png')
for name in ['combat.mp4','ravens.mp4']:print(name,ff.count_frames_and_secs(str(root/name)))
