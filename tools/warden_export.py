"""Run from the project root after the two Godot Movie Maker captures."""
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build' / 'warden'
FF = shutil.which("ffmpeg")
if not FF:
    from imageio_ffmpeg import get_ffmpeg_exe
    FF = get_ffmpeg_exe()

def encode(name, *args):
    subprocess.run([FF, '-loglevel','error','-y', *args,
                    '-c:v','libx264','-preset','veryfast','-crf','16','-pix_fmt','yuv420p',
                    '-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709',
                    '-c:a','aac','-b:a','224k','-movflags','+faststart',name+'.mp4'],
                   cwd=OUT, check=True)

def label(text, x, size, color, on=None):
    enabled = f":enable='between(n,{on[0]},{on[1]})'" if on else ''
    return (r"drawtext=fontfile='C\:/Windows/Fonts/msyhbd.ttc':text='"+text+
            f"':x={x}:y=(72-text_h)/2:fontsize={size}:fontcolor=0x{color}"+enabled)

def panel(i, title, accent, letters='AB'):
    chain=['scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709',
           'format=yuv420p','crop=1600:568:0:128','pad=1600:640:0:72:color=0x08151a',
           f'drawbox=x=0:y=0:w=10:h=72:c=0x{accent}:t=fill',
           label(letters[i],40,31,accent), label(title,95,32,accent),
           'drawbox=x=240:y=20:w=2:h=32:c=0x3c5357:t=fill',
           label('铆骨司闸官   /   夺钻反杀',274,26,'e7e4d5')]
    for j,(text,start,end) in enumerate([('对峙',0,83),('巨钻蓄力',84,294),('破拆',295,336),
                                         ('接驳蓄力',337,466),('贯穿',467,489),('反杀',490,590)]):
        x=[740,841,997,1100,1259,1360][j]
        chain.extend([label(text,x,24,'819197'),label(text,x,24,accent,(start,end)),
                      f"drawbox=x={x}:y=64:w={len(text)*24}:h=4:color=0x{accent}:t=fill:enable='between(n,{start},{end})'"])
    chain.append(label("60 FPS",1470,20,'91a4a8'))
    return f'[{i}:v]'+','.join(chain)+f'[p{i}]'

if __name__ == '__main__':
    def events(take):
        lines=(OUT/(take+'.log')).read_text(encoding='utf-8').splitlines()
        return [s for s in lines if s.startswith(('EVENT','CUE','DONE','TIME'))]
    stylized='--stylized' in sys.argv
    a,b=('directed','stylized') if stylized else ('original','directed')
    track=events(a)
    assert track==events(b) and 'CUE 296 tick 296 perfect part 4' in track
    assert 'CUE 491 tick 476 reversal part 4' in track and track[-1].startswith('DONE 591 ')
    vf='scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p'
    af='volume=4dB,afade=t=out:st=9.66:d=0.18'
    for name in ([b] if stylized else [a,b]):
        encode(name,'-i',name+'.avi','-vf',vf,'-af',af)
    labels=('上一版','风格化','BC') if stylized else ('原版','优化版','AB')
    graph=';'.join([panel(0,labels[0],'f2cb8a',labels[2]),panel(1,labels[1],'64efda',labels[2]),
                    '[p0][p1]vstack=inputs=2[out]'])
    encode('compare-bc' if stylized else 'compare','-i',a+'.avi','-i',b+'.avi','-filter_complex',graph,
           '-map','[out]','-map','1:a','-af',af)
