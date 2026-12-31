"""Encode the 30 fps Godot fixture and replay the four live events."""
import sys
from pathlib import Path
import imageio_ffmpeg as ff
from PIL import Image,ImageDraw,ImageFont
root=Path(sys.argv[1])
rows=[]
for line in (root/'frames.txt').read_text().splitlines():
    left,right=line.split('|')
    key,roles=left.split(' ')
    rows.append((int(key.split('_')[1]),key,roles.split(',') if roles else []))
assert len(rows)==300 and rows[218][2]==['blood','arc','rot']
colors={'plain':'#cab1ff','blood':'#ff818c','arc':'#5bd9ff','rot':'#b4f879','guard':'#ffd369'}
titles={'plain':'普通鸦','blood':'血鸦','arc':'雷鸦','rot':'腐鸦','guard':'守墓反击'}
events=[(0,'plain','主箭造成伤害积羽，集齐五羽召唤一只伴飞鸦',0),
        (216,'blood','箭雨挂流血，第一只鸦优先追猎流血目标',223),
        (466,'arc','测试施加 4 霜，第二只鸦消耗 2 霜，电弧击中同排双靶',473),
        (716,'rot','测试施加 3 层孢蚀，第三只鸦传孢，宿主保留原层数',727),
        (816,'guard','测试直击打破护膜，一只鸦临时俯冲，额外造成 6 破韧',827)]
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',n)
head,body=font(29),font(22)
ink='#091723'
sheet=Image.new('RGB',(1504,768),ink)
writer=ff.write_frames(str(root/'combat.mp4'),(1504,768),fps=30,quality=8,macro_block_size=1,output_params=['-preset','veryfast','-movflags','+faststart'])
next(writer)
for index,(at,role,desc,still) in enumerate(events):
    for tick,key,roles in rows:
        if index and not at-30<=tick<=at+63:continue
        _,r,detail,_=events[max(i for i,e in enumerate(events) if e[0]<=tick)] if not index else events[index]
        page=Image.new('RGB',(1504,768),ink)
        with Image.open(root/(key+'.jpg')) as frame:page.paste(frame,(0,64))
        d=ImageDraw.Draw(page)
        d.text((26,11),'群鸦短弓    /    '+titles[r],fill=colors[r],font=head)
        d.text((1478,15),'靶场    /    +10 鸦影箭雨    /    '+('0.33× 回放' if index else '原速'),anchor='ra',font=body,fill='#a6e4e4')
        d.text((26,719),detail,font=body,fill='#dbecf3')
        for i,k in enumerate(roles):d.text((1120+i*122,719),titles[k],font=body,fill=colors[k])
        if index and tick==still:sheet.paste(page.resize((752,384),Image.Resampling.LANCZOS),((index-1)%2*752,(index-1)//2*384))
        for _ in range(3 if index else 1):writer.send(page.tobytes())
writer.close()
sheet.save(root/'overview.png')
print(ff.count_frames_and_secs(str(root/'combat.mp4')))
