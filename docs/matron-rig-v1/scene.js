'use strict'
const $=id=>document.getElementById(id),canvas=document.querySelector('canvas'),g=canvas.getContext('2d')
const {sin,cos,PI,min,max,atan2,hypot,exp}=Math
const clamp=x=>min(1,max(0,x)),smooth=x=>clamp(x)**2*(3-2*clamp(x))
const rise=(x,a,b)=>smooth((x-a)/(b-a)),wave=(x,a,b,c,d)=>rise(x,a,b)*(1-rise(x,c,d))
const mix=(a,b,k)=>a+(b-a)*k,lerp=([x,y],[u,v],k)=>[mix(x,u,k),mix(y,v,k)]
const seed=n=>(sin(n*35.79)*3571.4%1+1)%1,ice='#8dfff4',gold='#ffd18c',fire='#ff613c'
const surface=(width,height)=>Object.assign(document.createElement('canvas'),{width,height})
const layer=surface(1600,900),ctx=layer.getContext('2d'),art={},bank={}
let rig
async function boot(){
 async function read(map,k,path){
  const im=new Image();im.src=path
  try{await im.decode()}catch{throw Error('读取失败 '+path)}
  map[k]=im
 }
 await Promise.all([...Hound.images.map(k=>read(bank,k,'../hound-rig-v1/art/'+k+'.png')),
 ...['body','upper','pump','grip','open'].map(k=>read(art,k,'parts/'+k+'.png')),
 read(art,'bell','../shared-kit-v1/organ-parts/tuning_bell.png'),
 read(art,'seam','../shared-kit-v1/atlas.png')])
 rig=Hound.create(bank,surface)
}
function local([x,y],a,z,draw,opacity=1){
 g.save();g.translate(x,y);g.rotate(a);g.scale(z,z);g.globalAlpha*=clamp(opacity);draw();g.restore()
}
function sprite(id,p,z,a=0,opacity=1){
 const q=rig.sprites[id]
 local(p,a,z,()=>g.drawImage(q.bitmap,-q.x,-q.y),opacity)
}
function glow([x,y],r,c,v){
 if(!(v>0))return
 g.save();g.globalCompositeOperation='lighter';g.globalAlpha*=clamp(v)
 const grad=g.createRadialGradient(x,y,0,x,y,r);grad.addColorStop(0,c);grad.addColorStop(1,c+'00')
 g.fillStyle=grad;g.fillRect(x-r,y-r,r*2,r*2);g.restore()
}
function line(p,q,c,w,alpha=1){
 g.save();g.globalAlpha*=clamp(alpha);g.strokeStyle=c;g.lineWidth=w;g.lineCap='round'
 g.beginPath();g.moveTo(...p);g.lineTo(...q);g.stroke();g.restore()
}
function oval(p,r,h,c,alpha=1,w=2,start=0,end=2*PI){
 g.save();g.globalAlpha*=clamp(alpha);g.strokeStyle=c;g.lineWidth=w
 g.beginPath();g.ellipse(...p,r,h,0,start,end);g.stroke();g.restore()
}
function sparks(p,age,c,n=34){
 if(!(age>=0&&age<1))return
 for(let i=0;i<n;i++){
  const a=seed(i)*PI*2,d=age*(150+360*seed(i+5)),x=p[0]+cos(a)*d,y=p[1]+sin(a)*d+age*age*310
  line([x,y],[x+cos(a)*12,y+sin(a)*12+age*12],c,1+3*seed(i+3),1-age)
 }
}
function focus(p,r,c,t){
 for(let i=0;i<4;i++){
  const a=i*PI/2+t*.46
  oval(p,r,r,c,.96,3,a-.39,a+.39)
  line([p[0]+cos(a)*r,p[1]+sin(a)*r],[p[0]+cos(a)*(r+10),p[1]+sin(a)*(r+10)],c,3)
 }
}
function text(str,x,y,size,c=gold,align='left',font='Microsoft YaHei'){
 g.save();g.shadowColor='#000';g.shadowBlur=6;g.fillStyle=c;g.textAlign=align;g.font='bold '+size+'px '+font;g.fillText(str,x,y);g.restore()
}
function bone(id,p,q,z,opacity=1){
 const [x,y,w]=id==='upper'?[47,146,526]:[38,150,522]
 local(p,atan2(q[1]-p[1],q[0]-p[0]),1,()=>{
  g.scale(hypot(q[0]-p[0],q[1]-p[1])/w,z);g.drawImage(art[id],-x,-y)
 },opacity)
}
function elbow([x,y],[u,v],len,bend){
 const d=hypot(u-x,v-y)||1,h=Math.sqrt(max(0,len**2-d**2/4))*bend
 return [(x+u)/2-(v-y)*h/d,(y+v)/2+(u-x)*h/d]
}
function jaw(p,z,angle,open,snap,slits,alpha=1,time=0){
 rig.paint(g,time,{jaw:Infinity},{jawOnly:[...p,z,angle,open,snap,slits,alpha]})
}
function hall(t){
 g.drawImage(bank.hall,-24,-24,1648,948)
 g.fillStyle='#04091768';g.fillRect(-24,-24,1648,948)
 const grad=g.createLinearGradient(0,0,0,900)
 for(const [k,c] of [[0,'#050508ee'],[.25,'#08081039'],[.73,'#081b2000'],[1,'#040b11ee']])grad.addColorStop(k,c)
 g.fillStyle=grad;g.fillRect(-20,-20,1640,940)
 for(let i=0;i<70;i++){
  const f=(seed(i)+t*.07)%1
  glow([seed(i+7)*1600+12*sin(i+t),805-730*f],3+seed(i+3)*6,i%4?fire:ice,.74*sin(f*PI))
 }
 for(const [x,w] of [[190,140],[1170,270]]){
  for(let i=0;i<3;i++){const a=(t*.52+i/3)%1;oval([x,785],w*(.82+a*.4),12+a*14,'#8bd5de',.31*(1-a))}
 }
}
function render(tick,cmd,spawn=true){
 const s=Matron.at(tick,cmd,spawn),t=min(tick,s.dead??Infinity)/100,age=k=>t-s[k]/100
 const hit=s.log.filter(e=>e.value).at(-1),hurt=hit?exp(-8*(t-hit.u/100)):0
 const act=s.log.filter(e=>e.id in Matron.actions).at(-1),since=act?t-act.u/100:99
 const impact=max(hurt,since<.4?exp(-since*9):0,s.fused?exp(-(t-7)*7):0)
 g.save();g.translate(impact*12*sin(t*195),impact*9*cos(t*167));hall(t)
 const release=s.stop!=null?rise(age('stop'),0,.56):0
 const grabT=min(t,(s.stop??Infinity)/100)
 const grab=s.grab||s.stop!=null||s.fused
 const reach=grab?wave(grabT,5,5.78,7.18,8.36)*(1-release):0
 const grip=grab?wave(grabT,5.72,6.04,7.15,7.56)*(1-release):0
 const lift=grab?rise(grabT,5.93,7)*(1-release):0
 const absorb=s.fused?rise(t,7,7.62):0
 const tilt=s.shoulderCut?wave(age('cut'),0,.32,1.56,2.18):0
 const stagger=s.stun?wave(age('stun'),0,.21,.48,1.16):0
 const biting=s.bite!=null||s.warn
 const flight=s.shoulderCut?min(t,s.cut/100):t
 const extension=biting||s.shoulderCut?wave(flight,11.23,11.6,11.73,12.52):0
 const lunge=extension*(s.shoulderCut?1-rise(age('cut'),0,.35):1)
 const basic=s.swing==='basic'||(s.pump!=null&&t<9.5)
 const attack=wave(t,8.38,9.14,9.16,9.53),bash=wave(t,9.12,9.5,9.55,10.05)
 const swing=t>=9.5?Number(!!s.swing):s.exposed?0:1
 const base=[1132+sin(t*2)*5-lunge*225-bash*90*swing,787+4*sin(t*2.8)+tilt*38]
 const rot=-.15*reach+.14*stagger-.24*tilt-.22*lunge+.08*attack*swing-.19*bash*swing
 const anchor=(x,y)=>[base[0]+.56*((x-170)*cos(rot)-(y-1230)*sin(rot)),base[1]+.56*((x-170)*sin(rot)+(y-1230)*cos(rot))]
 const core=anchor(155,430),socket=anchor(394,489),root=anchor(294,396),far=anchor(144,408)
 const pulse=s.grab?.52+.46*cos((t-5)*PI*3):0
 const pumpAge=age('pump')
 const muzzle=anchor(-181-attack*80-bash*338,825-attack*245-bash*147)
 const joint=elbow(far,muzzle,195,1)
 if(s.pump==null||pumpAge<.88){
  const d=s.pump==null?0:pumpAge
  local([-180*d,520*d*d],0,1,()=>{
   bone('upper',far,joint,.39);bone('pump',muzzle,joint,.41)
   glow(muzzle,100,fire,attack*.72);sparks(muzzle,t-9.24,fire)
  },1-rise(d,.38,.88))
 }
 // Shared tuning bell signals the grapple. The jaw sits on its own anterior ring.
 const bell=anchor(488,440)
 local(bell,.19+.06*sin(3*t)+pulse*.08,.43,()=>g.drawImage(art.bell,-226,-471))
 glow([bell[0]+34,bell[1]-87],92,gold,pulse)
 local(base,rot,.56,()=>g.drawImage(art.body,-170,-1230))
 glow(core,86+tilt*83,fire,.34+.2*sin(t*4)+.64*tilt+.58*lift)
 if(tilt){focus(core,55,ice,t);glow(core,48,gold,tilt)}
 if(s.pump!=null)sprite('neck_stump',far,.27)
 // Freeze the body pose at the transfer tick, then draw the detached jaw separately.
 const dogT=min(t,(s.killed??Infinity)/100,s.fused?7:Infinity),dogBase=[716+lift*164,580-235*lift-235*(1-rise(dogT,0,.46))]
 const dogPos=lerp(dogBase,core,absorb)
 const dogScale=.6*(1-.93*absorb),spin=.29*lift+absorb*1.55
 const dogWorld=([x,y])=>[dogPos[0]+dogScale*((x-1060)*cos(spin)-(y-435)*sin(spin)),dogPos[1]+dogScale*((x-1060)*sin(spin)+(y-435)*cos(spin))]
 let neck=dogWorld([970,430]),pose
 if(s.spawn&&(!s.fused||t<8.23)&&!(age('killed')>.58)){
  const again=dogT>11.22
  const clock=again?min(dogT-11.78,1.14):dogT-.8
  const dogCut=s.cut!=null&&!s.shoulderCut?(again?clock-(dogT-s.cut/100):(s.cut-80)/100):Infinity
  rig.paint(ctx,clock,{jaw:dogCut},{blank:true,hideDiver:true,omitJaw:!!s.fused,
    onJaw:q=>pose=q,slits:s.grab?[pulse,pulse,pulse]:null})
  if(pose)neck=dogWorld(pose)
  const dying=s.killed!=null?rise(age('killed'),0,.58):0
  local([dogPos[0],dogPos[1]+80*dying],spin-dying*.68,dogScale,()=>g.drawImage(layer,-1060,-435),1-absorb-dying)
  sparks([711,746],t-.42,ice,24)
  if(s.dog&&!s.grab)oval([716,784],197,17,ice,.24)
  if(s.killed!=null)sparks(dogPos,age('killed'),fire)
 }
 if(s.grab){
  line(neck,socket,gold,2,.6)
  for(let i=0;i<6;i++)glow(lerp(neck,socket,(t*1.7+i/6)%1),12,gold,.95)
  glow(neck,78,fire,pulse)
 }
 // Grasping arm with a hinged elbow, piston forearm and two hand silhouettes.
 const rest=anchor(615+sin(t*2.2)*45,926+sin(t*3)*54)
 const target=lerp([865,513],[980,317],lift)
 const wrist=lerp(rest,target,reach)
 const mid=elbow(root,wrist,215,-1)
 bone('upper',root,mid,.418);bone('pump',wrist,mid,.43)
 const clawRot=mix(-.7+.13*sin(t*3),-.34,reach)
 local(wrist,clawRot,.387,()=>{
  g.globalAlpha=1-grip;g.drawImage(art.open,-550,-140)
  g.globalAlpha=grip;g.drawImage(art.grip,-449,-136)
 })
 if(s.fused){
  sparks(core,t-7,gold,50)
  for(let i=0;i<4;i++){
   const f=clamp((t-7-i*.085)*1.9)
   oval(core,210*(1-f),170*(1-f),fire,sin(f*PI),5)
  }
 }
 sprite('graft_ring',socket,.39+.048*reach,.16)
 glow(socket,95,gold,pulse)
 const slits=[10,10.46,10.92].map(mark=>biting?wave(t,mark,mark+.14,11.6,11.85):0)
 let aim=s.jaw.host==='neck'?neck:core
 if(s.fused&&(!s.shoulderCut||age('cut')<1)){
  const snap=s.bite?wave(t,11.595,11.66,11.77,11.95):0
  const f=rise(t,7,8.23)
  const launch=lerp(socket,[427,613],extension)
  if(lunge>0){
   for(let i=0;i<14;i++){
    const p=lerp(socket,launch,i/14);p[1]-=40*sin(i*PI/17)
    sprite('neck_stump',p,.336,-.47,lunge);glow(p,34,fire,.32*lunge)
   }
  }
  const from=[880+.6*((pose?.[0]??970)-1060)*cos(.29)-.6*((pose?.[1]??430)-435)*sin(.29),
              345+.6*((pose?.[0]??970)-1060)*sin(.29)+.6*((pose?.[1]??430)-435)*cos(.29)]
  const p=lerp(from,launch,f);p[1]-=60*sin(PI*f)
  if(f<1){
   glow(p,124,gold,.62);line(p,socket,gold,2,.62)
  }
  let angle=mix((pose?.[3]??-.38)+.29,-.945+.47*rot+.06*sin(t*3)+.38*extension,f)
  const fall=s.shoulderCut?age('cut'):0
  if(s.shoulderCut){
   p[0]-=fall*356;p[1]+=950*fall*fall-236*fall;angle-=fall*3
   sparks(socket,fall,ice,44)
  }
  jaw(p,.30+.095*f,angle,.28+.42*sin(PI*f)+.61*slits[1],snap,slits,1-rise(fall,.53,.92),t)
  aim=p
  if(f===1&&!s.shoulderCut){
   local(socket,.18,.274,()=>g.drawImage(art.seam,0,937,411,270,-182,35,364,151))
   for(let i=0;i<3;i++){
    const x=socket[0]+75+20*i,y=socket[1]-20
    line([x,y+18],[x+8,y-10],slits[i]>.4?gold:'#854739',9)
    glow([x,y],30,fire,slits[i])
   }
  }
 }
 if(s.jaw.host&&s.dead==null)focus(aim,42,ice,t)
 // The diving suit stays in world space while the hound is lifted.
 const hero=[153-28*hurt,780]
 const shooting=since<.28
 sprite(shooting?'diver_action':'diver_guard',hero,shooting?.27:.284,-hurt*.24+.014*sin(t*3))
 if(shooting){
  const dest=({pump:muzzle,kill:dogPos,stun:core,finish:core,borrow:core})[act.id]||((s.fused?aim:neck))
  line([305,699],dest,ice,10,1-since*4);line([305,699],dest,'#fffedf',3,1-since*4)
  glow(dest,107,ice,1-since*4);sparks(dest,since,ice)
 }
 if(s.used!=null&&age('used')<.83){
  const a=age('used'),p=lerp([268,660],core,rise(a,0,.34))
  glow(p,174,ice,.6);local(p,0,1,()=>{g.scale(-1,1)
   jaw([0,0],.35,-.43,.95,rise(a,.29,.38),[1,1,1],.86*(1-rise(a,.38,.8)),t)
  });sparks(core,a-.33,ice)
 }
 if(swing&&t>9.2&&t<9.75){
  const f=rise(t,9.21,9.5),p=lerp(basic?core:muzzle,[179,676],f),v=1-rise(t,9.5,9.75)
  glow(p,140,fire,v)
  for(let i=-4;i<=4;i++)line([p[0],p[1]+i*11],[p[0]+150,p[1]+i*16-55],i%2?gold:fire,5,v*.66)
 }

 if(hit){
  const a=t-hit.u/100
  sparks([193,690],a,fire);glow([193,690],150,fire,.68*hurt)
  if(a<.7)text('−'+hit.value,179,552-93*a,44,'#ff9669','center')
 }
 g.restore()
 hud(s,t,tick,slits)
 return s
}
function hud(s,t,tick,slits){
 function box(x,y,w,h,c){g.fillStyle=c;g.fillRect(x,y,w,h)}
 const j=s.jaw
 text('深 潜   /   泵 房',49,53,20,'#c7ac85')
 text('半血阶段',49,90,26,'#f8ebcb')
 text('泵 房 圣 母',800,48,34,'#ffebcb','center','SimSun')
 box(486,65,628,9,'#593033');box(486,65,628*s.hp/100,9,'#f56140')
 text(s.hp+'%',1130,78,20,'#ffb08b')
 text(s.pump!=null?'泵臂已断':'泵臂完好',1544,55,22,s.pump!=null?ice:gold,'right')
 text((tick/100).toFixed(2)+' s',1544,89,18,'#d1b18e','right','monospace')
 let title='半血召唤',hint='沸血猎犬入场，锁定裂骨兽颚',col=gold
 if(!s.spawn){title='召唤失败';hint='没有可抓取目标，圣母独立行动'}
 else if(t>.76){title='猎犬连击';hint=t<1.93?'前爪下劈，随后压身蓄力':t<3.58?'喉缝依次点亮，拆颚可中断扑咬':'猎犬回撤，圣母准备伸爪'}
 if(s.grab){
  title='抓取同伴';hint='破韧打断圣母，或拆掉猎犬兽颚';col='#ff9464'
  const f=(t-5)/2
  box(490,100,620,44,'#1a090be8');box(490,144,620,6,'#64221d');box(490,144,620*f,6,'#ff4f2e')
  text('吞噬融合    '+(7-t).toFixed(2)+' s',800,131,24,'#ffbba0','center')
 }
 if(s.fused){
  title=t<7.6?'吞噬融合':t<8.26?'器官转移':t<10?(s.pump==null?'泵臂轰击':'本体普攻'):t<11.6?'肩颚蓄力':'追咬命中'
  hint=t<8.26?'猎犬退出战场，锁定与耐久随兽颚转移':t<10?'肩环接管兽颚，收招后追加一次侧咬':t<11.6?'喉缝 '+slits.filter(v=>v>.25).length+' / 3　现在拆肩颚可取消追咬':'已结算 12 点追咬伤害'
  if(s.warn){
   col='#ff9863';box(490,99,620,44,'#210c0ee8');box(490,143,620*((t-10)/1.6),6,'#ff552a')
   text('裂骨追咬    '+(11.6-t).toFixed(2)+' s',800,130,24,'#ffbba0','center')
  }
 }
 if(s.stun!=null){title='破韧打断';hint='猎犬仍在场，本战不再抓取';col=ice}
 if(s.killed!=null){title='猎犬已死';hint='失去吞噬目标，圣母独立行动';col=ice}
 if(s.cut!=null&&s.killed==null){
  title=s.shoulderCut?(s.exposed?'炉心暴露':'肩颚已拆'):'猎犬断颚';col=ice
  hint=s.shoulderCut?(s.bite?'追咬已命中，伤害保留':'追咬取消，肩颚不会再生'):'无法融合，猎犬仍可爪击'
  hint+=s.used!=null?'  ·  已借招一次':'  ·  可借招一次'
  if(s.exposed)text('破绽    '+(2-t+s.cut/100).toFixed(2)+' s',800,124,26,ice,'center')

 }
 if(t>=11.78&&t<=12.92&&s.dog){title='猎犬再击';hint='抓取失败，猎犬仍可独立行动'}
 if(s.dead!=null){box(0,0,1600,900,'#02050882');title='圣母战败';hint='终止后续攻击与转移，召唤颚不重复结算'}
 box(0,814,1600,86,'#060d13ee');box(0,814,1600,2,'#835e40')
 text(title,43,869,33,col);text(hint,217,868,23,'#ebdec6')
 text('承伤   '+s.damage,1546,868,24,'#f8af8a','right')
 const label=j.host==='neck'?'猎犬颈部':j.host==='shoulder'?'圣母肩环':s.cut!=null?'已破拆':'无目标'
 text('裂骨兽颚   /   '+label,1024,851,21,ice)
 text((j.host?j.hp:0)+' / 100',1358,850,19,ice,'right','monospace')
 box(1025,866,333,6,'#254042');box(1025,866,j.host?3.33*j.hp:0,6,ice)
}
