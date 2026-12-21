(function(root){
'use strict'
const {sin,cos,PI,sqrt,atan2,hypot,exp,min,max}=Math,TAU=PI*2
const fract=x=>x-Math.floor(x),seed=n=>fract(sin(n*14.723+1.2)*42511)
const sat=x=>min(1,max(0,x)),ease=x=>sat(x)**2*(3-2*sat(x))
const ramp=(t,a,b)=>ease((t-a)/(b-a)),pulse=(t,a,b,c,d)=>ramp(t,a,b)*(1-ramp(t,c,d))
const mix=(a,b,f)=>a+(b-a)*f
const images=['core','leg','sac','bug','diver','hall']
// Atlas rectangles and pivots in original atlas coordinates
const regions={
 head:['core','头胸与毒牙',0,22,1024,845,902,200],
 body:['core','腹甲与囊床',0,874,1024,660,501,1190],
 piston:['leg','液压上节',0,54,1254,390,85,258],
 knee:['leg','护甲中节',0,478,1254,331,144,646],
 needle:['leg','针足',0,857,1254,383,88,1011],
 full:['sac','饱满囊膜',28,16,565,572,315,310],
 split:['sac','裂开囊口',652,15,584,589,935,305],
 spent:['sac','空囊',16,730,587,484,310,947],
 stump:['sac','步足断口',661,654,565,568,946,939],
 strideA:['bug','疾跑 · 左',12,150,595,353,321,320],
 strideB:['bug','疾跑 · 右',655,148,590,366,965,322],
 ready:['bug','弓背蓄势',80,763,490,365,323,944],
 jump:['bug','扑咬',641,702,610,407,932,888],
 guard:['diver','潜水员 · 警戒',0,72,723,862,139,882],
 vent:['diver','潜水员 · 放压',645,222,891,711,762,881]
}
function atlas(bank,create){
 const out={}
 for(const [k,[file,label,x,y,w,h,px,py]] of Object.entries(regions)){
  let bitmap=create(w,h),ctx=bitmap.getContext('2d')
  function cut(a,b,c,d){ctx.drawImage(bank[file],a,b,c,d,a-x,b-y,c,d)}
  if(k==='guard'){cut(0,72,723,531);cut(0,603,619,331)}
  else if(k==='vent'){cut(725,222,811,375);cut(645,597,891,336)}
  else cut(x,y,w,h)
  out[k]={bitmap,label,x:px-x,y:py-y}
 }
 return out
}
const start=.75,duration=6
const scenarios=[
 {title:'完整追咬',cut:Infinity,vent:Infinity},
 {title:'提前拆足',cut:1.43,vent:Infinity},
 {title:'中途拆足',cut:2.24,vent:Infinity},
 {title:'放压清群',cut:Infinity,vent:3.04},
 {title:'自由试招',cut:Infinity,vent:Infinity}
]
const releases=[2,2.45]
function status(plan,t){
 const broken=t>=plan.cut,vented=t>=plan.vent
 const groups=releases.map(r=>{
  const blocked=plan.cut<=r,issued=!blocked&&t>=r
  const swept=issued&&vented&&plan.vent>=r&&plan.vent<=r+1.8
  const hit=issued&&!swept&&t>=r+1.8
  return {r,issued,blocked,swept,hit,age:t-r}
 })
 const hits=groups.filter(q=>q.hit).length
 const active=groups.some(q=>q.issued&&!q.swept&&!q.hit)
 let label=t<0?'警戒':t<.35?'双抖预警':t<2?'腹囊蓄力':'幼虫离囊'
 if(broken&&!groups[0].issued)label='步足已断 · 停产'
 else if(groups.some(q=>q.swept)&&!active&&t>=2.45)label=hits?'清除后续虫群':'虫群已清除'
 else if(active&&t>2.65)label=t>3.45?'近身扑咬':'贴地奔袭'
 else if(broken&&active)label='截断第二拨'
 else if(hits&&!active)label=hits===1?'一拨命中':'两拨命中'
 if(vented&&t-plan.vent<.43)label=groups.some(q=>q.swept)?'放压拦截':'放压 · 未拦截'
 return {groups,broken,vented,hits,active,label,damage:hits*5}
}
// Eight independent chains: hip, knee, ankle, stance tip, weight.
const legs=[
 [966,365,713,264,608,473,536,652,.78],
 [1100,359,963,321,914,530,929,664,.73],
 [1210,359,1185,335,1123,501,1114,641,.76],
 [1253,335,1312,296,1304,465,1270,653,.81],
 [875,365,661,221,530,426,447,715,.97],
 [1285,337,1373,191,1475,426,1516,702,.94],
 [1344,339,1434,259,1452,512,1399,767,1],
 [863,416,908,217,873,487,816,774,1.11]
]
function motion(t,p){
 const b=t-p.cut
 const shake=sin(t*TAU*6)*pulse(t,0,.042,.26,.35)*(b<0?1:0)
 const wind=pulse(t,.28,1.93,2.41,2.9)*(1-ramp(b,0,.22))
 const kick=releases.reduce((s,r)=>s+(p.cut>r?pulse(t,r-.085,r+.02,r+.065,r+.29):0),0)
 const shock=b>=0?sin(b*32)*exp(-b*5.1):0
 const limp=ramp(b,0,.28)
 return {dx:sin(t*1.37)*4+shake*7+wind*18+shock*35,dy:sin(t*2.8)*8+shake*12-wind*45+kick*38+shock*19+limp*16,wind,kick,limp}
}
function chain(i,t,p){
 const [x,y,j,k,u,v,fx,fy,w]=legs[i],{dx,dy,wind,limp}=motion(t,p)
 const q=fract(t*.39+i*.376),lift=q<.17?sin(q/.17*PI)**2*24*(1-wind):0
 const X=x+dx,Y=y+dy,J=j+dx*.72,K=k+dy*.72+wind*(i%2?23:-11)+limp*8
 const F=fx+(fx<x?-1:1)*lift*.64,G=fy-lift
 // Bend toward the outside of each leg, solve the ankle with two link lengths.
 const reach=hypot(F-J,G-K),a=hypot(u-j,v-k),c=hypot(fx-u,fy-v)
 const l=(a*a-c*c+reach*reach)/(2*reach),h=sqrt(max(0,a*a-l*l))
 const side=Math.sign((fx-j)*(v-k)-(fy-k)*(u-j))
 return [X,Y,J,K,J+((F-J)*l-side*(G-K)*h)/reach,K+((G-K)*l+side*(F-J)*h)/reach,F,G,w]
}
function egg(i,m){
 const row=i>>2,j=i%4
 return [1056+j*92+row*3+m.dx,337-j*15+row*85+m.dy,1-.055*Math.abs(j-1.5)]
}
function position(i,t,plan){
 const r=releases[i>>2],j=i%4,age=t-r
 const [x,y]=egg(i,motion(r,plan)),z=730+52*seed(i+6)+(i>3?-44:0),sx=x-124+j*10
 const drop=sat(age/.25),d=1-(1-drop)**2
 const run=sat((age-.25)/1.2),track=run
 const wait=340+j*73+(i>3?28:0),jump=ramp(age,1.52+.019*j,1.8)
 const ground=z+sin(PI*track)*(i>3?-35:31)
 const stagger=sin(track*PI)*cos(i*2)*16
 const gait=sin(age*36+i*4)
 let bx=mix(x,sx,d)+(wait-sx)*run+stagger
 let by=mix(y+37,ground-20,drop*drop)
 if(age>.25&&age<.4)by-=14*sin((age-.25)/.15*PI)
 if(age>.4&&age<1.45)by-=Math.abs(gait)*7
 bx=mix(bx,223+13*j,jump)
 by-=jump*(47+seed(i+27)*73)+sin(PI*jump)*(49+seed(i+15)*68)
 const key=age<.28||age>1.52+j*.019?'jump':age>1.45?'ready':gait<0?'strideA':'strideB'
 return {x:bx,y:by,ground,key,angle:age<.25?(1-drop)*(i%2?3.1:-2.9):jump*1.06-.025}
}
function create(bank,makeCanvas){
 const sprites=atlas(bank,makeCanvas)
 function paint(g,t,plan,opts={}){
 const now=status(plan,t),m=motion(t,plan),{dx,dy,wind,kick,limp}=m
 const b=t-plan.cut,V=t-plan.vent,marks=[],blank=opts.blank
 const {broken,groups}=now
 const dot=(x,y)=>marks.push([x,y])
 function spr(k,x,y,s,sy=s,rot=0,alpha=1){
  const q=sprites[k]
  g.save();g.translate(x,y);g.rotate(rot);g.scale(s,sy);g.globalAlpha*=sat(alpha)
  g.drawImage(q.bitmap,-q.x,-q.y);g.restore()
 }
 function soft(x,y,rx,ry,color,op,light=false){
  if(op<=0)return
  g.save();g.globalAlpha*=sat(op);g.translate(x,y);g.scale(rx,ry)
  if(light)g.globalCompositeOperation='lighter'
  let gr=g.createRadialGradient(0,0,0,0,0,1);gr.addColorStop(0,color);gr.addColorStop(1,'rgba(0,0,0,0)')
  g.fillStyle=gr;g.fillRect(-1,-1,2,2);g.restore()
 }
 function glow(x,y,r,c,a){soft(x,y,r,r,c,a,true)}
 function ripple(x,y,r,a,c='#80dae6',aspect=.14){
  if(a<=0)return
  g.save();g.globalAlpha*=sat(a);g.lineWidth=1.6;g.strokeStyle=c;g.beginPath();g.ellipse(x,y,r,r*aspect,0,0,TAU);g.stroke();g.restore()
 }
 function segment(x,y,u,v,c,w,a){
  g.save();g.globalAlpha*=sat(a);g.strokeStyle=c;g.lineCap='round';g.lineWidth=w
  g.beginPath();g.moveTo(x,y);g.lineTo(u,v);g.stroke();g.restore()
 }
 function splash(x,y,s,n,c,scale=1){
  if(s<0||s>1)return
  for(let i=0;i<n;i++){
   let vx=(seed(i+9)-.5)*314*scale,vy=-(seed(i+19)*236+52)*scale
   let u=x+vx*s,v=y+vy*s+scale*283*s*s
   if(v>y+8)continue
   segment(u,v,u-vx*.024,v-(vy+scale*566*s)*.024,c,1+seed(i)*3,.92*(1-s))
  }
 }
 g.save();g.clearRect(0,0,1600,900)
 if(!blank){
  g.drawImage(bank.hall,0,0,1600,900)
  soft(1030,702,630,106,'#010711',.95)
  soft(1144,724,290,54,'#fa6508',.16+wind*.13,true)
  for(let i=0;i<37;i++){
   let q=fract(seed(i)+t*(.054+.05*seed(i+4)))
   glow(seed(i+11)*1600+17*sin(i+t*2),730-q*700,2+seed(i)*5,i%4?'#ff8340':'#5cd0e0',sin(PI*q)*.65)
  }
 }
 function bone(k,x,y,u,v,thick,mirror){
  let [px,py]=k==='piston'?[1081,-3]:k==='knee'?[1048,6]:[1109,180]
  const l=hypot(u-x,v-y),s=thick*mirror,span=sqrt(max(1,l*l-(py*s)**2))
  spr(k,x,y,span/px,s,atan2(v-y,u-x)-atan2(py*s,span))
 }
 function limb(i){
  let lost=i===7&&broken
  let [x,y,j,k,u,v,f,h,w]=chain(i,lost?plan.cut:t,plan)
  const side=f<x?-1:1
  if(lost&&b>.88)return
  if(!blank&&!lost){
   soft(f,h,68,13,'#050915',.88)
   let phase=fract(t*.86+i*.32)
   ripple(f,h,16+phase*48,.44*(1-phase))
   ripple(f,h,11+phase*28,.53*(1-phase))
  }
  g.save()
  if(i<4)g.globalAlpha=.71
  if(lost){
   const d=sat(b/.88)
   g.globalAlpha=1-ramp(d,.57,.97)
   g.translate(x-224*d,y+610*d*d-178*d);g.rotate(d*2.76);g.translate(-x,-y)
  }
  bone('piston',x,y,j,k,.244*w,side)
  bone('knee',j,k,u,v,.246*w,side)
  bone('needle',u,v,f,h,.221*w,side)
  if(!lost){dot(x,y);dot(j,k);dot(u,v);dot(f,h)}
  if(i===7&&!lost){
   const intensity=.38+wind*.56+.16*sin(t*13)
   glow(x,y,55,'#ff8913',intensity)
   if(wind>0){
    let q=fract(t*2.7)
    glow(mix(x,j,q),mix(y,k,q),26,'#ffd14b',wind*.93)
    ripple(x,y,45+q*20,.81*(1-q),'#ffda81',1)
   }
  }
  g.restore()
 }
 for(let i=0;i<5;i++)limb(i)
 spr('body',1180+dx,292+dy,.566,.559,.014*sin(t*2.8))
 const neckX=1031+dx,neckY=290+dy
 const headAngle=.026*sin(t*2.8)-.102*wind+.1*kick-.146*limp
 spr('head',neckX,neckY,.487,.485,headAngle)
 const ex=neckX-372*cos(headAngle)-184*sin(headAngle),ey=neckY-372*sin(headAngle)+184*cos(headAngle)
 glow(ex,ey,52,'#ff4605',.49+wind*.33)
 dot(neckX,neckY)
 for(let i=0;i<8;i++){
  const group=groups[i>>2],age=group.age,j=i%4
  const [x,y,size]=egg(i,m)
  const q=(1+.024*sin(3.8*t+i)+.084*wind+.034*wind*sin(14*t+i*.7))*.204*size
  const opened=group.issued
  const empty=opened?ramp(age,.21,.51):0
  const full=q*(1-.09*limp)
  soft(x,y-8,77,68,'#1a0500',.88)
  if(!opened){
   spr('full',x,y,full,full*1.05,.06*sin(i+t))
   const f=(.101+.008*sin(t*2.7+i))*size
   const move=wind*5*sin(16*t+i)
   g.save();g.globalCompositeOperation='multiply'
   spr((sin(9*t+i*2)>0?'strideA':'strideB'),x+move,y+8+move*.5,f*1.25,f*1.49,-.74+.13*sin(5*t+i),.74)
   g.restore()
   glow(x,y+24,54,'#ff8313',.17+.53*wind*(.5+.5*cos(11*t+i)))
  }else{
   if(empty<1)spr('split',x,y+6,q,1.1*q,.025,1-empty)
   if(empty>0)spr('spent',x,y-8,.192*size,.191*size,-.15,empty)
   if(age<.24){
    let bug=position(i,t,plan)
    segment(x+2,y+15,bug.x,bug.y,'#ffb749',1.5,1-age/.24)
    glow(x,y+33,76,'#ffa622',1-age/.24)
   }
  }
 }
 limb(5);limb(6);limb(7)
 if(broken){
  spr('stump',863+dx,416+dy,.202,.20,-.4)
  glow(862+dx,424+dy,104,'#ffa642',exp(-b*8))
  splash(862+dx,415+dy,b*1.7,30,'#ffb03a',2.2)
  if(b<.18)segment(392,678,862+dx,415+dy,'#ffd983',4,1-b/.18)
 }
 const cast=V>=0&&V<.62,hit=Math.max(...groups.map(q=>q.hit?pulse(q.age,1.8,1.86,1.91,2.12):0))
 if(!blank){
  soft(175,757,199,36,'#01080e',.86)
  ripple(121,766,53+sin(t*2)*12,.4);ripple(262,755,38+cos(t*2)*12,.42)
 }
 const casting=cast||(b>=0&&b<.3)
 if(casting)spr('vent',105,762,.401,.415,.015)
 else spr('guard',97,764,.437,.449+.004*sin(3.4*t),-hit*.108)
 if(hit){
  glow(220,663,120,'#ff4f0b',hit*.75)
  splash(226,666,hit*.55,15,'#ffa333',1)
 }
 if(b>=0&&b<.4)glow(392,678,64,'#ffd478',exp(-b*9))
 for(const group of groups){
  if(!group.issued)continue
  const age=group.age
  if(!group.swept&&age>=1.45&&age<1.8){
   const f=sat((age-1.45)/.35)
   ripple(298,753,119-82*f,1-f*.32,'#ff9938',.23)
  }
  for(let j=3;j>=0;j--){
   const i=(group.r===2?0:4)+j
   if(group.hit&&age>2.05)continue
   let {x,y,ground,key,angle}=position(i,group.swept?plan.vent:t,plan)
   const size=(.186-j*.009)*(i>3?.91:1)
   if(!blank&&age<1.88&&!group.swept)soft(x,ground+3,57,9,'#020307',.9)
   if(age>=.25&&age<.59&&(!group.swept||plan.vent-group.r>.25)){
    const X=position(i,group.r+.25,plan).x
    splash(X,ground,(age-.25)/.34,12,'#96e0e7',.68)
    ripple(X,ground,(age-.25)*230,.82*(1-(age-.25)/.34))
   }
   let opacity=1
   if(group.swept){
    const d=sat(V/.72)
    if(d>=1)continue
    x+=d*(130+seed(i)*236);y+=d*d*370-d*(429+154*seed(i))
    angle+=d*(6+seed(i+4)*5);opacity=1-ramp(d,.43,1);key='jump'
    glow(x,y,39,'#48f9ff',opacity*.63)
   }else if(group.hit){
    const d=sat((age-1.8)/.25)
    x+=d*47;y+=d*75;opacity=1-d
   }
   spr(key,x,y,size,size,angle,opacity)
   if(age>.32&&age<1.45&&!group.swept){
    glow(x+5,y-12,17,'#ff9b12',.44)
    if(!blank)ripple(x+13,ground,16+13*fract(age*6),.24)
   }
  }
 }
 if(V>=0&&V<.77){
  const d=sat(V/.77),opacity=1-ramp(d,.44,1)
  const x=373+1000*(1-(1-d)**2)
  g.save();g.globalAlpha*=opacity;g.globalCompositeOperation='lighter'
  glow(369,679,158,'#21cfe9',1-ramp(d,0,.47))
  soft((x+350)/2,753,max(1,(x-290)*.68),59,'#15d7d7',.56,true)
  soft(x-75,710,284,122,'#13a9ca',.65,true)
  for(let k=0;k<62;k++){
   const f=k/62,a=sin(f*PI)
   glow(x-42-175*f*f+34*sin(f*PI),773-211*f,44+14*a,'#109ed6',.088*a)
   const offset=seed(k+3)*83
   segment(x+14-offset-162*f*f,774-210*f,x+18-offset-162*f*f+39*f,783-210*f,'#caffff',.7+seed(k)*2,.5*a)
  }
  for(let i=0;i<25;i++){
   const z=seed(i),h=(173+109*z)*min(1,d*7),y=756+seed(i+27)*50
   const X=x-160*z
   g.beginPath();g.moveTo(X-226,y)
   g.bezierCurveTo(X+118,y,X+81,y-h*.55,X-121-z*196,y-h)
   g.strokeStyle=i%5===0?'#b6faff':'#16c5e5';g.globalAlpha=opacity*(1-z)*.87
   g.lineWidth=i%5===0?2:4+i%4;g.stroke()
  }
  for(let j=0;j<55;j++){
   let q=fract(seed(j)*3+d*1.5)
   let xx=x-359*q,yy=758-238*sin(q*PI)*seed(j+2)
   segment(xx,yy,xx-9-18*seed(j),yy-5,'#64eaf9',1.8,.88)
  }
  g.restore()
 }
 if(opts.pins)for(const [x,y] of marks){ripple(x,y,9,1,'#78fff3',1);ripple(x,y,3,1,'#fff',1)}
 g.restore()
 return now
 }
 return {paint,sprites}
}
root.Spider={regions,images,create,scenarios,start,duration,status,releases}
})(globalThis)

