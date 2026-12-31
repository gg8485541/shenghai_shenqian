"""Encode tools/sword_capture.gd output. python tools/sword_film.py build/sword_final"""
import sys
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
import imageio_ffmpeg as ff

folder=Path(sys.argv[1])
def font(sz):
    return ImageFont.truetype("C:/Windows/Fonts/msyhbd.ttc",sz)
title,small=font(27),font(21)
gold,mint,ink='#ffdc9d','#84efe0','#0a1821'
levels=['0','3','5','10a','10b','15a','15b']
names={
    'swords':['浮光剑阵','三剑连击','起剑刻痕','万剑分光','万剑天坠','裁决合剑','天剑归宗','清算天剑'],
    'hunt':['追魂剑','高弧追猎','觅血剑尖','残月连斩','五剑蓄杀','绝命一剑','血月合剑','血月处决'],
    'seasons':['霜焰双剑','霜焰交击','冬至长寒','三剑霜焰','冰火剑雨','双极交锋','冰焰天幕','冬夏终章']}
def get(key,lv,j,i):
    with Image.open(folder/f'{key}{lv}_{j}_{i:02}.jpg') as src:
        return src.convert('RGB')
def store(key,lv):
    return key=='hunt' and lv.endswith('a')
def last(key,lv):
    return 4 if store(key,lv) else (2 if lv.startswith('15') else 0)
def label(key,lv):
    return names[key][0]+'    /    +'+lv.upper()+'    '+names[key][1+levels.index(lv)]
def movie(name,dims):
    out=ff.write_frames(str(folder/name),dims,fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
    next(out)
    return out

gallery=Image.new('RGB',(1528,1142),ink)
pen=ImageDraw.Draw(gallery)
for k,(key,lv,i,desc) in enumerate([('swords','15a',6,'双波剑雨'),('swords','15b',14,'五剑归一'),('hunt','10a',5,'第五次蓄满'),('hunt','15a',20,'血月贯刺'),('seasons','15a',6,'冰火交错'),('seasons','15b',21,'双极追斩')]):
    x=8+k%2*760
    y=k//2*380
    pen.text((x+8,y+11),label(key,lv),font=title,fill=gold)
    pen.text((x+742,y+15),desc,anchor='ra',fill=mint,font=small)
    gallery.paste(get(key,lv,last(key,lv),i).resize((752,320),Image.Resampling.LANCZOS),(x,y+54))
gallery.save(folder/'overview.png')
v=movie('growth.mp4',(1504,712))
for key in names:
    for lv in levels:
        for j in (range(5) if store(key,lv) else [last(key,lv)]):
            for i in range(36 if j==last(key,lv) else 17):
                im=Image.new('RGB',(1504,712),ink)
                im.paste(get(key,lv,j,i),(0,72))
                d=ImageDraw.Draw(im)
                d.text((24,16),label(key,lv),font=title,fill=gold)
                txt='靶场原速'
                if store(key,lv):txt+=f'   /   第 {j+1} 次出手   ·   省略冷却'
                elif lv.startswith('15'):txt+='   /   '+('两次有效清算后' if key=='swords' and lv=='15b' else '第三次出手')
                d.text((1480,20),txt,font=small,fill=mint,anchor='ra')
                for k in range(7):
                    d.rectangle((k*215,66,(k+1)*215-4,70),fill=mint if k==levels.index(lv) else '#28404a')
                v.send(im.tobytes())
v.close()
v=movie('compare.mp4',(1504,1576))
for key in names:
    for lv in ['15a','15b']:
        for i in range(36):
            page=Image.new('RGB',(1504,1576),ink)
            d=ImageDraw.Draw(page)
            for j,tag in enumerate(['0','10'+lv[-1],lv]):
                y=12+522*j
                page.paste(get(key,tag,last(key,tag),i).resize((1200,510),Image.Resampling.LANCZOS),(288,y))
                for line,word in enumerate([names[key][0],'+'+tag.upper(),names[key][1+levels.index(tag)],'第五次出手' if store(key,tag) else '']):
                    d.text((24,y+121+54*line),word,font=title,fill=gold if line==1 else mint if line==2 else '#edf6ff')
                d.text((24,y+363),'靶场    /    0.25×',font=small,fill='#9abac7')
            raw=page.tobytes()
            for _ in range(4):v.send(raw)
v.close()
for name in ['growth.mp4','compare.mp4']:print(name,ff.count_frames_and_secs(str(folder/name)))
