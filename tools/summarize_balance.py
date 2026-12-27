"""Validate matched runs and generate the level report. Run from project root."""
from pathlib import Path
from collections import Counter,defaultdict
from statistics import median, mean
import csv,json,sys

Z=dict(reef='泄压肉渠',bell='骨钟工坊',furnace='炼血熔炉',spire='灵视菌塔',chamber='造物主心室')
B=dict(FIRE='锅炉',BROOD='母巢',ICE='冰系',ROT='菌蚀',GEAR='裂变')
M=dict(base='标准',none='关闭+8',left='全左',right='全右',empty='空位',main='主臂',dual='多臂',evolved='多臂质变',swords_only='只开剑阵A',disc_only='只开锯盾A',alt='双B')
D=['','常压','加压','超压','禁忌']
G=dict(levels='关卡',new='分支',arms='武器',ablation='质变拆分')
stages=[(1,0),(2,0),(2,3),(2,5),(3,5),(3,8),(4,8)]
round2='--round2' in sys.argv
def load(group,n):
    rows={}
    timed=set()
    for i in range(n):
        path=Path(f'build/{group}_{i}.jsonl')
        for f in [path,Path(str(path)+'.retry')]:
            if not f.exists():continue
            for line in f.read_text().splitlines():
                a=json.loads(line)
                key=tuple(a[:7])
                if f==path:
                    assert key not in rows,key
                    if any(r[-1] for r in a[-1].values()):timed.add(key)
                else:
                    assert key in timed,key
                    assert a[-1][rows[key][8]][0]>=12000
                # 战斗统计只在受击时更新最低生命，补入首尾快照，不推测帧间自损。
                for r in a[11].values():
                    r[3]=min(r[1],r[2],r[3])
                rows[key]=a
    print(group,len(rows),'initial timeouts',len(timed),'remaining',sum(any(r[-1] for r in a[-1].values()) for a in rows.values()))
    return [a+[k in timed] for k,a in sorted(rows.items())]
if round2:
    G=dict(levels='禁忌五章',new='冰系分支',arms='裂变配装',stress='禁忌扩测')
    stages=[(4,8)]
    allrows={g:load('r2_'+g,n) for g,n in [('levels',5),('new',4),('arms',4),('stress',6)]}
else:
    allrows={g:load(g,n) for g,n in [('levels',8),('new',12),('arms',8),('ablation',4)]}
    allrows['levels']+=load('entry',4)
    stages[1:1]=[(1,3),(1,5),(1,8)]
def sel(g,**kw):
    keys=['z','d','t','b','m','route','seed']
    return [a for a in allrows[g] if all(a[keys.index(k)]==v for k,v in kw.items())]
def wins(rows):return sum(a[7] for a in rows)
def pct(lst):return f'{mean(lst)*100:.1f}%' if lst else '—'
def hp(rows):return pct([a[10]/a[9] for a in rows if a[7]])
def med(lst):return f'{median(lst):.1f}' if lst else '—'
def rooms(rows,letters):return [r for a in rows for k,r in a[11].items() if k in letters]
def pace(rows):return ' / '.join(med([r[0]/100 for r in rooms(rows,x)]) for x in ['ABCDF','G','H'])
def fails(rows):
    return ' '.join(k+str(v) for k,v in Counter(a[8] for a in rows if a[8]).most_common()) or '—'
def secs(rows):
    return med([sum(r[0] for r in a[11].values())/100 for a in rows if a[7]])
def show():
    for z in Z:
        print(z,[(wins(l),len(l),hp(l)) for d,t in stages for l in [sel('levels',z=z,d=d,t=t)]])
        for d,t in stages:
            l=sel('levels',z=z,d=d,t=t)
            if not l:continue
            print(d,t,pace(l),[sum(a[7] for a in l if a[3]==b) for b in ['FIRE','BROOD']],fails(l))
    for g in ['new','arms']:
        for z in Z:
            for b in B:
                l=sel(g,z=z,b=b)
                if l:print(g,z,b,[(m,wins(x),len(x),secs(x),hp(x)) for m in M for x in [sel(g,z=z,b=b,m=m)] if x])
if '--preview' in sys.argv:
    show()
    sys.exit()
for g,n in zip(G,[160,96,256,144] if round2 else [1408,432,768,80]):
    assert len(allrows[g])==n
    buckets=defaultdict(set)
    for a in allrows[g]:
        buckets[tuple(a[:5])].add(tuple(a[5:7]))
        assert a[7]==(not a[8]) and ('H' in a[11] or not a[7])
        assert all(r[3]<=r[1] and r[3]<=r[2] and r[0]>0 for r in a[11].values()),a
        assert not any(r[-1] and r[0]<30000 for r in a[11].values()),a
    seeds=[42,509] if g=='stress' else [42,81,107,509]
    for values in buckets.values():assert values=={(path,s) for path in ['BE','BF','CE','CF'] for s in seeds}
base=Path('docs/balance-tuned-20261227' if round2 else 'docs/balance-20261227')
baseline=(base/'index.html').read_text(encoding='utf8')
before=json.loads(baseline.split('const data=',1)[1].split(';\n',1)[0])
out=Path('docs/balance-round2-20261227' if round2 else 'docs/balance-tuned-20261227')
out.mkdir(exist_ok=True)
with (out/'rooms.csv').open('w',encoding='utf-8-sig',newline='') as file:
    c=csv.writer(file)
    c.writerow('实验 章节 压强 阶级 流派 配置 路线 种子 整趟结果 失败房 生命上限 结束生命 复测 房间 秒 入场生命 出场生命 最低观测生命 受击扣血 护膜吸收 有效治疗 技能开始 技能结算 首读条秒 房间超时'.split())
    for g,rows in allrows.items():
        for z,d,t,b,m,path,sd,won,fail,mhp,end,rs,retest in rows:
            for key,r in rs.items():
                c.writerow([G[g],Z[z],D[d],t,B[b],M[m],path,sd,'通关' if won else ('超时' if rs[fail][-1] else '阵亡'),fail,mhp,end,int(retest),key,r[0]/100,*[round(v,3) for v in r[1:9]],r[9]/100 if r[9]>=0 else '',int(r[-1])])
html=Path('tools/balance_view.html').read_text(encoding='utf-8-sig')
payload=[[*a[:11],{k:[round(v,3) for v in r[:10]]+[r[10]] for k,r in a[11].items()},a[12],g] for g,rows in allrows.items() for a in rows]
def route_key(r):
    return (r[13], *r[:7])
if round2:
    needed=set(map(route_key,payload))
    before=[r for r in before if route_key(r) in needed]
    before.extend(json.loads((out/'stress-before.json').read_text(encoding='utf8')))
    html=html.replace('调参前后对照','第二轮调参对照').replace('种子 42、81、107、509','禁忌扩测仅用 42、509。其余使用种子 42、81、107、509')
assert len(set(map(route_key,before))) == len(before) == len(payload)
assert set(map(route_key,before)) == set(map(route_key,payload))
previous={route_key(r):r for r in before}
with (out/'changes.csv').open('w',encoding='utf-8-sig',newline='') as file:
    c=csv.writer(file)
    c.writerow('实验 章节 压强 阶级 流派 配置 路线 种子 调整前 调整后 原余血% 新余血% 原战斗秒 新战斗秒'.split())
    def result(r):
        return '通关' if r[7] else r[8]+('超时' if r[11][r[8]][10] else '阵亡')
    for row in payload:
        old=previous[route_key(row)]
        z,d,t,b,m,path,sd=row[:7]
        c.writerow([G[row[13]],Z[z],D[d],t,B[b],M[m],path,sd,result(old),result(row),
                    *[round(100*r[10]/r[9],1) for r in (old,row)],
                    *[sum(v[0] for v in r[11].values())/100 for r in (old,row)]])
html=html.replace('/*BEFORE*/[]',json.dumps(before,separators=(',',':')))
(out/'index.html').write_text(html.replace('/*DATA*/[]',json.dumps(payload,separators=(',',':'))),encoding='utf8')
lines=[]
def table(title,header,rows):
    lines.extend(['## '+title,'','| '+' | '.join(header)+' |','|'+'|'.join(['---']*len(header))+'|'])
    for row in rows:lines.append('| '+' | '.join(map(str,row))+' |')
    lines.append('')
table('五章通关数，每格 32 趟',['章节']+[D[d]+' +'+str(t) for d,t in stages],[[Z[z]]+[(wins(l) if l else '—') for d,t in stages for l in [sel('levels',z=z,d=d,t=t)]] for z in Z])
values=[]
for z in Z:
    for d,t in stages:
        l=sel('levels',z=z,d=d,t=t)
        if not l:continue
        normal=rooms(l,'ABCDF')
        values.append([Z[z],D[d]+' +'+str(t),*[wins(sel('levels',z=z,d=d,t=t,b=b)) for b in ['FIRE','BROOD']],hp(l),pace(l),pct([r[7]>0 for r in normal]),secs(l),fails(l)])
table('逐关节奏与失败位置',['章节','条件','锅炉 /16','母巢 /16','胜局余血','普通 / 精英 / 首领秒','普通预警','胜局总秒','未通关房间'],values)
comparisons=[('new','超压 +8 分支对照',['none','left','right']),('arms','加压 +3 武器对照',['empty','main','dual','evolved']),('ablation','熔炉母巢双持质变拆分',['dual','swords_only','disc_only','evolved','alt'])]
if round2:
    comparisons=[('new','超压 +8 冰系',['left','right']),comparisons[1],('stress','禁忌 +8 扩测',['left','right'])]
for g,title,opts in comparisons:
    values=[]
    for z in Z:
        for b in B:
            if not sel(g,z=z,b=b):continue
            values.append([Z[z],B[b]]+[f'{wins(l)}/{len(l)} · {secs(l)} · {hp(l)}' for m in opts for l in [sel(g,z=z,b=b,m=m)]])
    table(title+'（通关数 · 胜局总秒 · 胜局余血）',['章节','流派']+[M[m] for m in opts],values)
(out/'tables.md').write_text('# 关卡与配装实测表\n\n房间耗时为所有进入该房间的战斗中位秒数，胜局总秒只统计整趟通关的战斗时间中位数。余血为胜局平均生命百分比。未到达或没有胜局时显示横线。\n\n'+'\n'.join(lines),encoding='utf8')
print('rooms',sum(len(a[11]) for a in payload))
