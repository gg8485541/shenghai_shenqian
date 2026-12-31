"""python tools/showcase_film.py build/showcase_final [build/showcase_pre]"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg as ff

root=Path(sys.argv[1])
levels=['0','3','5','10a','10b','15a','15b']
families={
    'gun':('三联铆钉铳','三发铆钉','热铆钉','五联穿甲簇','转轮连射','聚束钉枪','过载八连发','强化重钉'),
    'cleaver':('骨刃斩刀','横斩','横断筋膜','裂地回锋','裂浪弧斩','断骨重劈','逆向回锋','深潜断头式'),
    'volley':('群鸦短弓','雷鸦分射','鸦羽淬毒','鸦群齐袭','鸦影箭雨','幽鸦连射','雷鸦追落','穿盾末箭'),
    'venom':('孢雾灯笼','孢蚀','腐蚀脓疮','寄生吸取','孢囊寄主','母孢孵化','孢囊扩散','强化双噬'),
    'aegis':('净秽圣盾','净化护膜','洗礼回春','纯白屏障','圣光护阵','净秽圣印','圣光补膜','圣裁刻印')}
def count(k,l):
    if len(l)==3:
        if k=='venom':return 112 if l[-1]=='a' else 92
        if k=='aegis':return 94 if l[-1]=='a' else 52
    return 39
def path(k,l,i):return root/f'{k}{l}_{i:03}.jpg'
def frame(k,l,i):
    with Image.open(path(k,l,i)) as pic:
        assert pic.size==(1504,640)
        return pic.convert('RGB')
def label(k,l):
    return families[k][0]+'    /    +'+l.upper()+'    '+families[k][1+levels.index(l)]
def encode(name,size):
    writer=ff.write_frames(str(root/name),size,fps=30,quality=7,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
    next(writer)
    return writer

records=(root/'frames.txt').read_text().splitlines()
keys=[path(k,l,i).stem for k in families for l in levels for i in range(count(k,l))]
assert [r.split()[0] for r in records]==keys
if len(sys.argv)>2:
    base=Path(sys.argv[2])
    assert (base/'frames.txt').read_text().splitlines()==records
    for key in keys:
        with Image.open(base/(key+'.jpg')) as pic:pic.verify()
    print('Matched frames and records',len(keys))
title=ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',26)
small=ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',20)
gold,mint,ink='#ffdaa1','#92ebd9','#0b1821'
gallery=Image.new('RGB',(1424,1740),ink)
pen=ImageDraw.Draw(gallery)
for j,k in enumerate(families):
    for b,l in enumerate(['15a','15b']):
        x=10+708*b
        y=348*j
        pen.text((x+8,y+7),label(k,l),font=title,fill=mint if b else gold)
        img=frame(k,l,[(5,4),(5,9),(16,18),(41,42),(26,9)][j][b])
        gallery.paste(img.resize((696,296),Image.Resampling.LANCZOS),(x,y+44))
gallery.save(root/'overview.png')
v=encode('growth.mp4',(1504,704))
for k in families:
    for l in levels:
        page=Image.new('RGB',(1504,704),ink)
        d=ImageDraw.Draw(page)
        d.text((24,12),label(k,l),font=title,fill=gold)
        tag='靶场原速'
        if l.startswith('15'):
            tag+='   /   '+('净化三层后' if k=='aegis' else '第四次出手' if k=='gun' and l=='15b' else '第三次出手')
        if k=='cleaver':tag+='   /   主靶流血'
        if k=='aegis':tag+='   /   自身燃烧'
        d.text((1480,17),tag,font=small,fill=mint,anchor='ra')
        for j in range(7):d.rectangle((j*215,58,(j+1)*215-4,62),fill=mint if j==levels.index(l) else '#27404a')
        for i in range(count(k,l)):
            page.paste(frame(k,l,i),(0,64))
            v.send(page.tobytes())
v.close()
v=encode('branches.mp4',(1504,1408))
for k in families:
    page=Image.new('RGB',(1504,1408),ink)
    d=ImageDraw.Draw(page)
    for b,l in enumerate(['15a','15b']):
        d.text((24,12+704*b),label(k,l),font=title,fill=gold if b==0 else mint)
    for i in range(count(k,'15a')):
        for b,l in enumerate(['15a','15b']):
            if i<count(k,l):page.paste(frame(k,l,i),(0,64+704*b))
            d.rectangle((1050,704*b,1504,63+704*b),fill=ink)
            tag='靶场    /    0.5×' if i<count(k,l) else '本段结束    /    定格'
            d.text((1480,17+704*b),tag,font=small,fill=mint,anchor='ra')
        raw=page.tobytes()
        for _ in range(2):v.send(raw)
v.close()
for name in ['growth.mp4','branches.mp4']:print(name,ff.count_frames_and_secs(str(root/name)))
