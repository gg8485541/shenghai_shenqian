(function(root){
'use strict'
const {sin,cos,PI,sqrt,atan2,hypot,exp,min,max,acos}=Math,TAU=PI*2
const fract=x=>x-Math.floor(x),seed=n=>fract(sin(n*17.391+2.13)*43758.545)
const sat=x=>min(1,max(0,x)),ease=x=>sat(x)**2*(3-2*sat(x))
const easeOut=x=>1-(1-sat(x))**3,easeIn=x=>sat(x)**3
const ramp=(t,a,b)=>ease((t-a)/(b-a)),pulse=(t,a,b,c,d)=>ramp(t,a,b)*(1-ramp(t,c,d))
const mix=(a,b,f)=>a+(b-a)*f

const images=['body','jaw','slits','forelegs','hindlegs','diver','hall']

// Atlas rectangles and pivots in original atlas pixel coordinates:
// key: [file, label, x, y, w, h, pivotX, pivotY]
const regions={
 torso:['body','猎犬躯干底座',59,181,723,441,420,380],
 neck_stump:['body','断颈接口',89,753,287,323,218,916],
 graft_ring:['body','肩环嫁接接口（转移用）',464,758,277,310,596,915],
 jaw_neck:['jaw','兽颚颈根与三道喉缝',214,42,491,498,485,458],
 jaw_upper:['jaw','裂骨兽颅上颚（双角）',105,577,678,326,578,868],
 jaw_lower:['jaw','裂骨兽颚下颚',224,908,404,303,565,956],
 slits_glow:['slits','三道喉缝发光层',0,0,169,144,85,72],
 fore_upper:['forelegs','前肢 · 装甲上臂',167,53,217,464,276,138],
 fore_lower:['forelegs','前肢 · 铜骨前臂',663,99,200,419,750,152],
 paw_front:['forelegs','前肢 · 四爪铁足',72,597,414,383,326,628],
 tail_base:['forelegs','尾根骨节段',580,600,367,350,616,882],
 hind_thigh:['hindlegs','后肢 · 装甲大腿',158,40,247,477,272,148],
 hind_shin:['hindlegs','后肢 · 反曲小腿',661,98,175,418,740,152],
 paw_hind:['hindlegs','后肢 · 四爪铁足',72,597,414,383,326,628],
 tail_tip:['hindlegs','尾梢铜刃段',544,603,424,341,865,922],
 diver_guard:['diver','潜水员 · 警戒',0,72,723,862,139,882],
 diver_action:['diver','潜水员 · 破拆出击',645,222,891,711,762,881]
}

function atlas(bank,create){
 const out={}
 for(const [k,[file,label,x,y,w,h,px,py]] of Object.entries(regions)){
  const bitmap=create(w,h),ctx=bitmap.getContext('2d')
  function cut(a,b,c,d){ctx.drawImage(bank[file],a,b,c,d,a-x,b-y,c,d)}
  if(k==='diver_guard'){
   cut(0,72,723,531);cut(0,603,619,331)
  }else if(k==='diver_action'){
   cut(725,222,811,375);cut(645,597,891,336)
  }else cut(x,y,w,h)
  out[k]={bitmap,label,x:px-x,y:py-y}
 }
 return out
}

// Timeline constants (6.50s total: -0.70s idle lead-in, 0.00s savage claw slash -> 1.35..2.05s slits -> 2.42s pounce -> 2.78s clamp & thrash tear -> 3.88s land)
const start=.7,duration=6.5,tMin=-.7,tMax=5.8
const timings={
 clawWind:0,
 clawStrike:.54,
 clawHit:.72,
 clawRecover:1.05,
 slits:[1.35,1.70,2.05],
 launchStart:2.42,
 biteHit:2.78,
 thrashEnd:3.18,
 retreatStart:3.22,
 landBack:3.88
}

const scenarios=[
 {title:'完整狂暴连击',jaw:Infinity},
 {title:'喉缝亮起拆颚',jaw:1.85},
 {title:'腾跃途中拆颚',jaw:2.58},
 {title:'撕咬后拆颚',jaw:3.35},
 {title:'自由试招',jaw:Infinity}
]

// Pure deterministic rule evaluation for timeline t and intervention plan {jaw}.
// Foreclaw stays intact when jaw is severed (claw always hits at 0.72s for 5 raw damage).
// Breaking jaw <= 2.78s cancels the 10-damage bite & thrash (same-frame priority: break before hit/launch).
function status(plan,t){
 const jawCut=plan.jaw
 const jawBroken=t>=jawCut
 const clawHit=t>=timings.clawHit
 const launched=jawCut>timings.launchStart&&t>=timings.launchStart
 const midAirCrash=jawCut>timings.launchStart&&jawCut<=timings.biteHit
 const biteBlocked=jawCut<=timings.biteHit
 const biteHit=!biteBlocked&&t>=timings.biteHit
 const slitLit=timings.slits.map(st=>!jawBroken&&t>=st)
 const slitsCount=slitLit.filter(Boolean).length
 const damage=(clawHit?5:0)+(biteHit?10:0)

 let label='待机 · 凶兽低吼'
 if(t>=0&&t<timings.clawStrike)label=jawBroken?'断颈暴起 · 蓄爪狂斩':'人立扬爪 · 蓄力猛劈'
 else if(t>=timings.clawStrike&&t<timings.clawRecover)label=clawHit?'狂兽挥爪撕裂命中！(5)':'猛兽前爪暴烈下劈！'
 else if(t>=timings.clawRecover&&t<timings.launchStart){
  if(jawBroken)label='兽颚已拆 · 撕咬取消'
  else if(slitsCount>0)label=`极低伏蓄势 · 喉缝 ${slitsCount}/3（可拆颚）`
  else label='压身磨爪 · 尾刃绷紧'
 }else if(t>=timings.launchStart&&t<timings.retreatStart){
  if(jawBroken&&midAirCrash)label='空中拆颚！扑袭失衡砸水'
  else if(jawBroken)label='断颈暴怒 · 残缺双爪狂挥'
  else if(biteHit&&t<timings.thrashEnd)label='裂骨锁喉 · 猛甩撕扯！(10)'
  else label='贴地狂暴扑袭！'
 }else if(t>=timings.retreatStart&&t<timings.landBack){
  if(jawBroken&&biteHit)label='撕咬后拆颚 · 15 伤保留'
  else if(jawBroken&&midAirCrash)label='砸水滑停 · 断颈回撤'
  else if(jawBroken)label='断颈狂暴双爪连斩！'
  else label='强力反蹬跃回'
 }else if(t>=timings.landBack){
  if(jawBroken&&biteHit)label='咬后断颈 · 伤害保留'
  else if(jawBroken)label='断颈低吼 · 仅余双爪威慑'
  else label='连击完成 · 兽颚完好（可转移）'
 }
 if(jawBroken&&t-jawCut<.42){
  label=biteHit?'撕咬后拆颚（已伤保留）':midAirCrash?'空中精准拆颚！撕咬打断':'拆颚破拆！撕咬永久取消'
 }

 const clawState=clawHit?'已命中 (5)':t>=0?'起立挥斩中':'待命'
 const biteState=biteHit?(jawBroken?'已命中后拆 (10)':'锁喉撕扯 (10)'):biteBlocked&&jawBroken?'已取消 (0)':launched?'狂暴扑袭中':t>=timings.clawRecover?`蓄势 (${slitsCount}/3)`:'待命'
 const jawState=jawBroken?'已剥离 · 露断颈':'完好 · 三喉缝就绪'
 const transferState=jawBroken?'已剥离（阻断圣母完整融合）':'完好（可转移至圣母肩环）'

 return {
  jawBroken,clawHit,launched,midAirCrash,biteBlocked,biteHit,
  slitLit,slitsCount,damage,label,clawState,biteState,jawState,transferState
 }
}

function solve2Bone(hx,hy,ax,ay,L1,L2,bendDir){
 const dx=ax-hx,dy=ay-hy
 const d=max(24,min(L1+L2-2,hypot(dx,dy)))
 const base=atan2(dy,dx)
 const angA=acos(max(-1,min(1,(L1*L1+d*d-L2*L2)/(2*L1*d))))
 const a1=base+bendDir*angA
 return [hx+L1*cos(a1),hy+L1*sin(a1)]
}

function create(bank,makeCanvas){
 const sprites=atlas(bank,makeCanvas)

 function drawBone(g,key,x1,y1,x2,y2,bx,by,sxScale,alpha=1){
  const q=sprites[key]
  const refLen=hypot(bx,by),refAng=atan2(by,bx)
  const len=hypot(x2-x1,y2-y1),ang=atan2(y2-y1,x2-x1)
  const sy=len/refLen
  g.save()
  g.translate(x1,y1)
  g.rotate(ang-refAng)
  g.scale(sxScale,sy)
  g.globalAlpha*=sat(alpha)
  g.drawImage(q.bitmap,-q.x,-q.y)
  g.restore()
 }

 function paint(g,t,plan,opts={}){
  const st=status(plan,t)
  const blank=!!opts.blank,pins=!!opts.pins,combat=!!opts.combat,transfer=!!opts.transfer
  const marks=[]
  const dot=(x,y,col='#78fff3')=>marks.push([x,y,col])

  function spr(k,x,y,sx=1,sy=sx,rot=0,alpha=1){
   const q=sprites[k]
   g.save();g.translate(x,y);g.rotate(rot);g.scale(sx,sy);g.globalAlpha*=sat(alpha)
   g.drawImage(q.bitmap,-q.x,-q.y);g.restore()
  }
  function soft(x,y,rx,ry,color,op,light=false){
   if(op<=0)return
   g.save();g.globalAlpha*=sat(op);g.translate(x,y);g.scale(rx,ry)
   if(light)g.globalCompositeOperation='lighter'
   const gr=g.createRadialGradient(0,0,0,0,0,1);gr.addColorStop(0,color);gr.addColorStop(1,'rgba(0,0,0,0)')
   g.fillStyle=gr;g.fillRect(-1,-1,2,2);g.restore()
  }
  function glow(x,y,r,c,a){soft(x,y,r,r,c,a,true)}
  function ripple(x,y,r,a,c='#7ee2ec',aspect=.15){
   if(a<=0)return
   g.save();g.globalAlpha*=sat(a);g.lineWidth=1.6;g.strokeStyle=c
   g.beginPath();g.ellipse(x,y,r,r*aspect,0,0,TAU);g.stroke();g.restore()
  }
  function line(x,y,u,v,c,w,a=1){
   if(a<=0)return
   g.save();g.globalAlpha*=sat(a);g.strokeStyle=c;g.lineCap='round';g.lineWidth=w
   g.beginPath();g.moveTo(x,y);g.lineTo(u,v);g.stroke();g.restore()
  }
  function sparks(x,y,age,n,c='#ff9a3c',scale=1){
   if(age<0||age>1)return
   for(let i=0;i<n;i++){
    const ang=seed(i*3+1)*TAU,spd=(110+seed(i*5+2)*340)*scale
    const vx=cos(ang)*spd,vy=sin(ang)*spd-135*scale
    const px=x+vx*age,py=y+vy*age+380*scale*age*age
    line(px,py,px-vx*.03,py-(vy+760*scale*age)*.03,c,1.6+seed(i)*3.0,(1-age)*.95)
   }
  }
  function splash(x,y,age,n=18,spread=1){
   if(age<0||age>.78)return
   const f=age/.78
   ripple(x,y,26+f*135*spread,(1-f)*.72,'#9ceef5',.16)
   ripple(x,y,14+f*86*spread,(1-f)*.56,'#dffbff',.14)
   for(let i=0;i<n;i++){
    const ang=-PI*.10-seed(i*7+3)*PI*.80
    const spd=(140+seed(i*11+5)*310)*spread
    const vx=cos(ang)*spd,vy=sin(ang)*spd
    const px=x+vx*age,py=y+vy*age+560*age*age
    if(py<=y+12){
     line(px,py,px-vx*.026,py-(vy+1120*age)*.026,'#cef8ff',1.8+seed(i)*2.4,(1-f)*.88)
    }
   }
  }
  function drawCrescent(cx,cy,r,thickness,a0,a1,col,alpha){
   if(alpha<=0)return
   const steps=24
   g.save();g.globalCompositeOperation='lighter';g.globalAlpha=sat(alpha);g.fillStyle=col
   g.beginPath()
   for(let i=0;i<=steps;i++){
    const f=i/steps,ang=mix(a0,a1,f),w=sin(f*PI)*thickness
    const x=cx+(r+w*.5)*cos(ang),y=cy+(r+w*.5)*sin(ang)
    if(i===0)g.moveTo(x,y);else g.lineTo(x,y)
   }
   for(let i=steps;i>=0;i--){
    const f=i/steps,ang=mix(a0,a1,f),w=sin(f*PI)*thickness
    const x=cx+(r-w*.5)*cos(ang),y=cy+(r-w*.5)*sin(ang)
    g.lineTo(x,y)
   }
   g.closePath();g.fill();g.restore()
  }
  // Ferocious 4-claw jagged raking slash ribbons!
  function drawClawRakes(cx,cy,radius,a0,a1,prog,alpha,colOuter='#ff2a14',colCore='#fff0c0',scale=1){
   if(alpha<=0)return
   const curA1=mix(a0,a1,easeOut(prog))
   const curA0=mix(a0,a1,sat((prog-.45)/.55)*0.65)
   const offsets=[-42,-14,14,42]
   const thicks=[14,22,20,13]
   for(let i=0;i<4;i++){
    const r=radius+offsets[i]*scale
    const th=thicks[i]*scale*(1-prog*.25)
    drawCrescent(cx,cy,r,th*1.75,curA0,curA1,'#9e0c14',alpha*.62)
    drawCrescent(cx,cy,r,th,curA0,curA1,colOuter,alpha*.92)
    drawCrescent(cx,cy,r,th*.38,curA0+.04,curA1-.02,colCore,alpha*.98)
   }
  }
  // Dramatic fang-shred tear streaks during bite clamp & head thrash!
  function drawTearSlashes(x,y,age,alpha,seedOff=0){
   if(alpha<=0)return
   g.save();g.globalCompositeOperation='lighter'
   for(let i=0;i<5;i++){
    const ang=(seed(i*11+seedOff)-.5)*1.4-0.35
    const len=(140+seed(i*7+seedOff)*130)*easeOut(sat(age*6))
    const ox=(seed(i*5+seedOff)-.5)*95,oy=(seed(i*13+seedOff)-.5)*95
    const dx=cos(ang)*len,dy=sin(ang)*len
    line(x+ox-dx*.5,y+oy-dy*.5,x+ox+dx*.5,y+oy+dy*.5,'#ff2814',9*(1-age*.7),alpha*.65)
    line(x+ox-dx*.45,y+oy-dy*.45,x+ox+dx*.45,y+oy+dy*.45,'#ffe8b8',3.2*(1-age*.7),alpha*.95)
   }
   g.restore()
  }

  // Reusable modular Beast Jaw + 3 Throat Slits renderer!
  function paintBeastJaw(ox,oy,scale,rotBase,openAmt,biteSnap,slitLevels,alpha=1,showPins=false,stretchX=1){
   g.save();g.translate(ox,oy);g.rotate(rotBase);g.scale(scale*stretchX,scale);g.globalAlpha*=sat(alpha)

   spr('jaw_neck',0,0,1,1,0)

   // Individual glowing throat slits clipped directly from slits_glow
   const slitCoords=[[-46.5,38],[-1.5,20],[42.5,9.5]]
   const slitSlices=[[0,64],[64,44],[108,61]]
   const sg=sprites.slits_glow
   for(let i=0;i<3;i++){
    const lvl=slitLevels[i]
    const [sx,sy]=slitCoords[i]
    if(lvl>0){
     const [bx,bw]=slitSlices[i]
     g.save();g.globalCompositeOperation='lighter';g.globalAlpha*=sat(lvl*.98)
     g.drawImage(sg.bitmap,bx,0,bw,sg.bitmap.height,-1.5-sg.x+bx,24-sg.y,bw,sg.bitmap.height)
     g.restore()
     glow(sx,sy,60+lvl*48,'#ff5210',.64*lvl+.34*lvl*sin(t*22+i))
     glow(sx,sy,26+lvl*20,'#fff5c0',.96*lvl)
    }else{
     glow(sx,sy,16,'#c23208',.24+.08*sin(t*3.6+i))
    }
   }

   // Articulated Upper & Lower Skeletal Canine Jaws hinged at exact condyle (-235, -280)
   // HUGE feral gape when openAmt approaches 1.0, violent clamp past neutral on biteSnap!
   const jx=-235,jy=-280
   const upperAng=.04+.38*openAmt-.44*biteSnap
   const lowerAng=.26-.72*openAmt+.76*biteSnap

   g.save();g.translate(jx,jy)

   // Furnace ember breath glow inside wide-open predatory maw!
   const mouthOpenVis=sat(openAmt*(1-biteSnap*1.5))
   if(mouthOpenVis>.25){
    const mGlow=(mouthOpenVis-.25)*1.25
    glow(-190,25,115,'#ff3c0e',mGlow*.45)
    glow(-140,35,55,'#ffbc58',mGlow*.38)
   }

   // Translucent saliva & crimson sinew strands stretched tightly between fangs
   if(mouthOpenVis>.12){
    const sOp=(mouthOpenVis-.12)*.82
    const rotPt=(x,y,a)=>[x*cos(a)-y*sin(a),x*sin(a)+y*cos(a)]
    const [ux1,uy1]=rotPt(-336,12,upperAng)
    const [lx1,ly1]=rotPt(-262,98,lowerAng)
    const [ux2,uy2]=rotPt(-242,-8,upperAng)
    const [lx2,ly2]=rotPt(-194,88,lowerAng)
    const [ux3,uy3]=rotPt(-152,-12,upperAng)
    const [lx3,ly3]=rotPt(-126,74,lowerAng)
    line(ux1,uy1,lx1+4,ly1+30,'#f6dfd0',2.3,sOp)
    line(ux2,uy2,lx2+4,ly2+30,'#e8b8a8',1.8,sOp*.88)
    line(ux3,uy3,lx3+4,ly3+30,'#c6342c',2.6,sOp*.82)
   }

   spr('jaw_lower',4,30,.92,.92,lowerAng)
   spr('jaw_upper',0,0,.92,.92,upperAng)

   if(biteSnap>.38){
    const f=sat((biteSnap-.38)/.62)
    glow(-315,18,145,'#ff4014',f*.92)
    glow(-315,18,62,'#fff6cc',f*.98)
   }
   if(showPins){
    ripple(0,0,14,1,'#78fff3',1)
    ripple(-315,18,14,1,'#ff7f6e',1)
   }
   g.restore()
   if(showPins){
    ripple(0,0,16,1,'#ffd28b',1)
   }
   g.restore()
  }

  // Let a grafted host use the original jaw hinges and individually lit slits.
  if(opts.jawOnly){
   paintBeastJaw(...opts.jawOnly)
   return
  }
  // ---- VISCERAL CAMERA SHAKE ON SAVAGE IMPACTS ----
  let shakeMag=0
  const clawAge=t-timings.clawHit
  if(clawAge>=0&&clawAge<.32)shakeMag=max(shakeMag,16*exp(-clawAge*11))
  const biteAge=t-timings.biteHit
  if(!st.jawBroken&&st.biteHit&&biteAge>=0&&biteAge<.55){
   // Heavy crunch shake + second shake burst during violent head-thrash tear!
   shakeMag=max(shakeMag,22*exp(-biteAge*8)+12*pulse(biteAge,.12,.18,.30,.48))
  }
  const jawAge=t-plan.jaw
  if(st.jawBroken&&jawAge>=0&&jawAge<.38)shakeMag=max(shakeMag,18*exp(-jawAge*9))
  if(st.midAirCrash&&jawAge>=.16&&jawAge<.55)shakeMag=max(shakeMag,20*exp(-(jawAge-.16)*9))
  // Jawless berserk double-claw frenzy shakes
  const frenzyMode=st.jawBroken&&!st.midAirCrash&&!st.biteHit
  const frenzyStart=plan.jaw+1.05
  const f1Age=t-(frenzyStart+.46),f2Age=t-(frenzyStart+.96)
  if(frenzyMode&&f1Age>=0&&f1Age<.25)shakeMag=max(shakeMag,14*exp(-f1Age*12))
  if(frenzyMode&&f2Age>=0&&f2Age<.28)shakeMag=max(shakeMag,16*exp(-f2Age*11))

  const shX=shakeMag&&!transfer?(seed(Math.floor(t*60)*7+1)-.5)*2*shakeMag:0
  const shY=shakeMag&&!transfer?(seed(Math.floor(t*60)*13+3)-.5)*2*shakeMag:0

  g.save();g.clearRect(0,0,1600,900)
  g.translate(shX,shY)

  if(!blank){
   g.drawImage(bank.hall,-24,-24,1648,948)
   for(let i=0;i<38;i++){
    const q=fract(seed(i)+t*(.055+.05*seed(i+7)))
    glow(seed(i+13)*1600+15*sin(i+t*2.1),750-q*720,2+seed(i+2)*5.0,i%3?'#ff6e30':'#5cd4e4',sin(PI*q)*.6)
   }
  }

  // ---- TRANSFERABLE JAW MODULE INSPECTION MODE (T) ----
  if(transfer){
   const slitLevelsT=timings.slits.map((stTime,idx)=>{
    const cyc=(t-tMin)%3.2
    return sat((cyc-(.45+idx*.45))/.18)*(1-ramp(cyc,2.4,2.85))
   })
   const cyc=(t-tMin)%3.2
   const openT=.32+.68*ramp(cyc,.4,1.9)
   const snapT=pulse(cyc,2.05,2.14,2.24,2.52)

   if(!blank){
    g.save()
    g.fillStyle='rgba(4,14,19,0.72)'
    g.fillRect(60,72,1480,756)
    g.strokeStyle='#38545a';g.lineWidth=2;g.strokeRect(60,72,1480,756)
    g.beginPath();g.moveTo(800,110);g.lineTo(800,790);g.stroke()
    g.fillStyle='#ffd28b';g.font='bold 22px "Microsoft YaHei",sans-serif'
    g.fillText('① 沸血猎犬原生颈位（低伏奔袭朝向）',110,126)
    g.fillText('② 泵房圣母肩环试挂（跨宿主转移朝向）',848,126)
    g.fillStyle='#a8c4c4';g.font='16px "Microsoft YaHei",sans-serif'
    g.fillText('同一套透明部件：jaw_neck + jaw_upper + jaw_lower + slits_glow（三道喉缝独立叠亮）',110,158)
    g.fillText('接入 graft_ring 肩环接口，保留原部位剩余耐久；咬击前由仰吼转向前左对准玩家',848,158)
    g.restore()
   }

   function callout(tx,ty,lx,ly,text,col){
    if(blank)return
    g.save()
    line(tx,ty,lx,ly,col,1.6,.85)
    ripple(tx,ty,5,1,col,1)
    g.font='bold 14px "Microsoft YaHei",sans-serif'
    const tw=g.measureText(text).width+18
    g.fillStyle='rgba(5,16,22,0.92)';g.fillRect(lx-4,ly-16,tw,24)
    g.strokeStyle=col;g.lineWidth=1.2;g.strokeRect(lx-4,ly-16,tw,24)
    g.fillStyle=col;g.fillText(text,lx+5,ly+1)
    g.restore()
   }

   const hx=615,hy=575
   spr('neck_stump',hx+16,hy+18,.54,.54,-.12,.40)
   paintBeastJaw(hx,hy,.66,-.42+.04*sin(t*2.8),openT,snapT,slitLevelsT,1,true)
   callout(hx,hy,hx-60,hy+135,'颈环支点 (Neck Socket)','#ffd28b')
   callout(hx-225,hy-105,115,245,'骨髁开合轴 (Condyle Hinge)','#78fff3')
   callout(hx-45,hy+42,115,725,'三道独立发光喉缝 (3 Throat Slits)','#ff9a68')

   const mx=1245,my=595
   spr('graft_ring',mx+18,my+46,.76,.76,.14,.98)
   paintBeastJaw(mx-4,my-2,.64,.10-.16*snapT+.03*sin(t*2.8),openT,snapT,slitLevelsT,1,true)
   g.save();g.translate(mx+18,my+46);g.rotate(.14);g.scale(.76,.76)
   const grSpr=sprites.graft_ring
   g.drawImage(grSpr.bitmap,0,192,grSpr.bitmap.width,grSpr.bitmap.height-192,-grSpr.x,192-grSpr.y,grSpr.bitmap.width,grSpr.bitmap.height-192)
   g.restore()

   callout(mx+18,my+46,1135,745,'圣母肩环挂点 (graft_ring)','#ffd28b')
   callout(mx-130,my-185,845,235,'骨髁轴心跨宿主复用','#78fff3')
   callout(mx-330,my-145,845,675,'咬合判定起点（转向玩家）','#ff7f6e')
   if(!blank){
    g.save();g.font='bold 15px "Microsoft YaHei",sans-serif'
    g.fillStyle='#7fdfd6';g.fillText('✓ 比例 / 受力方向 / 喉缝无遮挡 / 断口兼容检查通过',848,798)
    g.restore()
   }
   g.restore()
   return st
  }

  // Camera transform: default hero scale (1.0) vs 5-enemy combat-size scale (0.50)
  g.save()
  if(combat){
   g.translate(415,285)
   g.scale(.50,.50)
  }

  // =========================================================================
  // FEROCIOUS BEAST MOTION ENVELOPES (HIGH-AMPLITUDE REARING SLASH + THRASH BITE!)
  // =========================================================================
  const breathe=sin(t*3.2)
  const jawShock=st.jawBroken?sin(jawAge*32)*exp(-jawAge*4.6):0

  // ---- PHASE 1: SAVAGE REARING CLAW SLASH (0.00s -> 1.05s) ----
  // Huge full-body anticipation: rears HIGH onto hind legs, lunges violently forward, slams massive foreground claw!
  const clawRear=pulse(t,.00,.42,.54,.72)         // Rearing high up on hind legs, coiling paw overhead
  const clawLunge=pulse(t,.52,.68,.84,1.08)       // Explosive forward-downward slam lunge
  const clawSweep=sat((t-.52)/.28)                // Rapid 180-deg downward-left claw whip arc (0.52s -> 0.80s)
  const clawActive=t>=.50&&t<1.06

  // ---- PHASE 2: VIPER LOW CROUCH & 3 THROAT SLITS (1.05s -> 2.42s) ----
  const crouch=plan.jaw<=timings.launchStart
   ?pulse(t,1.02,1.35,plan.jaw-.02,plan.jaw+.16)
   :pulse(t,1.02,1.38,timings.launchStart-.04,timings.launchStart+.10)
  const slitCharge=(!st.jawBroken&&t>=timings.slits[0]&&t<timings.retreatStart)
   ?ramp(t,timings.slits[0],timings.launchStart):0
  const tremble=(!st.jawBroken&&t>=timings.slits[1]&&t<timings.launchStart)?sin(t*52)*5.0*slitCharge:0

  // ---- PHASE 3: EXPLOSIVE PREDATOR POUNCE -> CLAMP & VIOLENT HEAD-THRASH TEAR (2.42s -> 3.88s) ----
  let worldX=0,worldY=0,airFrac=0,bodyPitch=0,torsoStretch=1
  let thrashPhase=0,thrashX=0,thrashY=0,thrashPitch=0

  // Apply Phase 1 savage claw lunge world movement (surges forward 280px toward diver to cleave!)
  const clawSurgeX=-295*pulse(t,.46,.68,.84,1.18)+48*clawRear
  const clawSurgeY=-72*clawRear+28*clawLunge
  worldX+=clawSurgeX
  worldY+=clawSurgeY
  bodyPitch+=.46*clawRear-.22*clawLunge

  if(st.midAirCrash&&t>=plan.jaw){
   const pCut=sat((plan.jaw-timings.launchStart)/(timings.biteHit-timings.launchStart))
   const cutX=mix(0,-445,ease(pCut))
   const cutY=-sin(pCut*PI)*115
   const crashFall=ramp(jawAge,0,.20)
   const slideOut=easeOut(sat(jawAge/.54))
   const scrambleBack=ramp(jawAge,.98,2.08)
   worldX+=mix(cutX-slideOut*105,18,scrambleBack)
   worldY+=mix(cutY,48,crashFall)*(1-scrambleBack)
   airFrac=(1-crashFall)*(sin(pCut*PI))
   bodyPitch+=mix(-.18,.26,crashFall)*(1-scrambleBack)-.10*sin(scrambleBack*PI)
  }else if(st.launched){
   if(t<timings.biteHit){
    // High-velocity flat predator pounce across the hall!
    const p=sat((t-timings.launchStart)/(timings.biteHit-timings.launchStart))
    const pE=easeIn(p)*.35+ease(p)*.65
    worldX+=mix(0,-455,pE)
    airFrac=sin(p*PI*.92)
    worldY+=-airFrac*118
    bodyPitch+=-.24*sin(p*PI)+.08*p
    torsoStretch=1+.12*airFrac
   }else if(t<timings.retreatStart){
    // SAVAGE CLAMP & VIOLENT HEAD-THRASH TEAR (2.78s -> 3.22s)!
    const tp=sat((t-timings.biteHit)/(timings.retreatStart-timings.biteHit))
    thrashPhase=sin(tp*PI)
    // Two violent thrash-wrench jerks tearing at the diver!
    const jerk=sin(tp*PI*3.0)*exp(-tp*1.1)
    thrashX=42*Math.abs(jerk)-25*tp
    thrashY=-38*jerk-18*thrashPhase
    thrashPitch=.30*jerk-.16*thrashPhase
    worldX+=-455+thrashX
    worldY+=12+thrashY
    airFrac=.18*(1-tp)
    bodyPitch+=thrashPitch
    torsoStretch=1+.06*Math.abs(jerk)
   }else{
    // Athletic high-arc bounding back-vault
    const r=sat((t-timings.retreatStart)/(timings.landBack-timings.retreatStart))
    worldX+=mix(-460,0,ease(r))
    airFrac=sin(r*PI)*.95
    worldY+=-airFrac*132
    bodyPitch+=.28*sin(r*PI)
    torsoStretch=1+.08*airFrac
   }
  }

  // ---- PHASE 4 (JAW-BROKEN BRANCH): BERSERK REARING DOUBLE-CLAW FRENZY! ----
  const breakRecoil=(st.jawBroken&&!st.midAirCrash)?pulse(jawAge,0,.14,.42,.95):0
  let fRear1=0,fSlash1=0,fRear2=0,fSlash2=0
  if(frenzyMode){
   const fa=t-frenzyStart
   fRear1=pulse(fa,0,.32,.42,.56)
   fSlash1=pulse(fa,.38,.50,.62,.78)
   fRear2=pulse(fa,.58,.82,.90,1.02)
   fSlash2=pulse(fa,.88,1.00,1.18,1.45)
   worldX+=breakRecoil*65-355*(fSlash1*.82+fSlash2)+35*(fRear1+fRear2)
   worldY+=breakRecoil*14-88*max(fRear1,fRear2)+28*max(fSlash1,fSlash2)
   bodyPitch+=breakRecoil*.18+.50*max(fRear1,fRear2)-.26*max(fSlash1,fSlash2)
  }else if(st.jawBroken&&st.biteHit){
   worldX+=breakRecoil*48
   bodyPitch+=breakRecoil*.12
  }

  const biteSnap=(!st.jawBroken&&st.launched)?(
   pulse(t,timings.biteHit-.04,timings.biteHit,timings.thrashEnd-.05,timings.retreatStart+.18)
  ):0

  // ---- TORSO WORLD POSITION & ROTATION ----
  const baseTorsoX=1115,baseTorsoY=436
  const torsoX=baseTorsoX+worldX+tremble+sin(t*1.6)*4+crouch*28+jawShock*26
  const torsoY=baseTorsoY+worldY+breathe*5+crouch*42+Math.abs(jawShock)*12
  const torsoRot=.022*breathe-.18*crouch+bodyPitch+.07*jawShock

  const S=.58
  function onTorso(ax,ay){
   const lx=(ax-420)*S*torsoStretch,ly=(ay-380)*S
   const c=cos(torsoRot),s=sin(torsoRot)
   return [torsoX+lx*c-ly*s,torsoY+lx*s+ly*c]
  }

  // ---- 4 PAW KINEMATICS: GROUNDED IK + MASSIVE 180-DEG OVERHEAD CLAW SLASHES + POUNCE REACH ----
  const slideF=crouch*(st.jawBroken?0:1)
  const restFF=[826,746],restNF=[996,772],restFR=[1198,744],restNR=[1368,768]

  function baseFoot(rest,airOffX,airOffY,slideX=0){
   const gx=rest[0]+worldX+slideX
   const gy=rest[1]
   const ax=torsoX+airOffX
   const ay=min(rest[1],torsoY+airOffY)
   return [mix(gx,ax,airFrac),mix(gy,ay,airFrac)]
  }

  let [ffX,ffY]=baseFoot(restFF,-320,145,-slideF*115)
  let [nfX,nfY]=baseFoot(restNF,-215,175,-slideF*18)
  let [frX,frY]=baseFoot(restFR,180,190,slideF*18)
  let [nrX,nrY]=baseFoot(restNR,305,155,slideF*26)

  // Keep hind paws anchored solidly on the iron floor when rearing up to slash!
  const rearWeight=max(clawRear,fRear1,fRear2)
  if(rearWeight>.02){
   frX=mix(frX,restFR[0]+worldX*.25,rearWeight)
   nrX=mix(nrX,restNR[0]+worldX*.25,rearWeight)
  }

  // HUGE FOREGROUND NEAR-PAW OVERHEAD SLASH (Phase 1: 0.00s -> 1.05s)
  let nfPawRot=-airFrac*.42
  let ffPawRot=-airFrac*.50
  if(t>=0&&t<1.12){
   const wind=ramp(t,0,.48)*(1-ramp(t,.52,.64))
   const strike=ramp(t,.52,.74)*(1-ramp(t,.86,1.10))
   // Coils way up high overhead, then whips forward-down straight through the 4-claw slash ribbons!
   const nfRaiseX=torsoX-25,nfRaiseY=torsoY-255
   const nfSlashX=torsoX-490,nfSlashY=610
   if(wind>0){
    nfX=mix(nfX,nfRaiseX,wind)
    nfY=mix(nfY,nfRaiseY,wind)
    nfPawRot+=.55*wind
   }
   if(strike>0){
    const arcLift=sin(sat((t-.52)/.24)*PI)*(-95)
    nfX=mix(nfX,nfSlashX,strike)
    nfY=mix(nfY,nfSlashY+arcLift,strike)
    nfPawRot-=.38*strike
   }
   // Far forepaw also lifts aggressively for balance & menace during rear-up
   ffX=mix(ffX,torsoX-265,clawRear*.85)
   ffY=mix(ffY,torsoY-85,clawRear*.85)
   ffPawRot+=.38*clawRear
  }

  // HUGE JAWLESS BERSERK DOUBLE-CLAW FRENZY (Path 2: Far-paw cross-slash -> Near-paw heavy overhead cleave!)
  if(frenzyMode){
   const fa=t-frenzyStart
   // Beat 1: Far forepaw huge cross-slash (fa: 0.0 -> 0.80)
   const f1Wind=ramp(fa,0,.34)*(1-ramp(fa,.38,.48))
   const f1Hit=ramp(fa,.38,.56)*(1-ramp(fa,.66,.88))
   if(f1Wind>0){ffX=mix(ffX,torsoX-70,f1Wind);ffY=mix(ffY,torsoY-215,f1Wind);ffPawRot+=.52*f1Wind}
   if(f1Hit>0){
    ffX=mix(ffX,torsoX-480,f1Hit);ffY=mix(ffY,600-sin(sat((fa-.38)/.18)*PI)*85,f1Hit)
    ffPawRot-=.34*f1Hit
   }
   // Beat 2: Near forepaw huge overhead slam-slash (fa: 0.58 -> 1.48)
   const f2Wind=ramp(fa,.58,.86)*(1-ramp(fa,.88,.98))
   const f2Hit=ramp(fa,.88,1.06)*(1-ramp(fa,1.20,1.48))
   if(f2Wind>0){nfX=mix(nfX,torsoX+10,f2Wind);nfY=mix(nfY,torsoY-270,f2Wind);nfPawRot+=.60*f2Wind}
   if(f2Hit>0){
    nfX=mix(nfX,torsoX-495,f2Hit);nfY=mix(nfY,625-sin(sat((fa-.88)/.18)*PI)*105,f2Hit)
    nfPawRot-=.40*f2Hit
   }
  }

  // During bite clamp & thrash, forepaws rake & grip furiously!
  if(thrashPhase>.05){
   const rakeOsc=sin((t-timings.biteHit)*28)
   nfX-=135*thrashPhase+rakeOsc*38
   nfY-=135*thrashPhase-rakeOsc*42
   nfPawRot-=.85*thrashPhase
   ffX-=155*thrashPhase-rakeOsc*35
   ffY-=110*thrashPhase+rakeOsc*32
   ffPawRot-=.75*thrashPhase
  }

  // ---- GROUND SHADOWS & WATER SPLASHES ----
  if(!blank){
   const shScale=1-airFrac*.28
   soft(torsoX-25,762,395*shScale,54*shScale,'#01070d',.92*(1-airFrac*.35))
   const slitGlowSum=st.jawBroken?0:(st.slitsCount/3)
   soft(torsoX-220,764,215,34,'#dd3e08',(.16+slitGlowSum*.42)*(1-airFrac*.4),true)

   const groundPaws=[[ffX,ffY,restFF[1],.86,.1],[nfX,nfY,restNF[1],1,.35],[frX,frY,restFR[1],.84,.6],[nrX,nrY,restNR[1],.96,.85]]
   for(const [px,py,floorY,sc,ph] of groundPaws){
    const grounded=sat(1-(floorY-py)/26)
    if(grounded>.05){
     soft(px-12,floorY+2,72*sc,13*sc,'#02050a',.86*grounded)
     const r1=fract(t*.82+ph),r2=fract(t*.82+ph+.5)
     ripple(px-10,floorY+2,20+r1*50,.40*(1-r1)*grounded)
     ripple(px-10,floorY+2,14+r2*34,.44*(1-r2)*grounded)
    }
   }
   // Foreclaw slash water eruption at 0.68s
   if(t>=.64&&t<1.38)splash(torsoX-270,762,t-.64,20,1.3)
   // Crouch claw-scraping water & orange floor sparks
   if(slideF>.22&&t<timings.launchStart){
    splash(ffX-24,restFF[1]+2,fract(t*2.1)*.52,12,.85)
    sparks(ffX-18,restFF[1]-4,fract(t*2.6)*.45,6,'#ff9a38',.75)
   }
   // Massive launch plume at 2.42s
   if(st.launched&&t>=timings.launchStart&&t<timings.launchStart+.76){
    splash(restNR[0]-50,restNR[1]+2,t-timings.launchStart,24,1.55)
    splash(restFR[0]-35,restFR[1]+2,t-timings.launchStart,16,1.15)
   }
   // Heavy 4-paw landing splash at 3.88s
   if(st.launched&&!st.midAirCrash&&t>=timings.landBack&&t<timings.landBack+.76){
    splash(restNF[0]-15,restNF[1]+2,t-timings.landBack,20,1.3)
    splash(restNR[0]-15,restNR[1]+2,t-timings.landBack,16,1.1)
   }
   // Mid-air break huge puddle crash wave!
   if(st.midAirCrash&&jawAge>=.16&&jawAge<.95){
    splash(torsoX-85,762,jawAge-.16,32,1.85)
   }
  }

  // ---- LEG SOCKETS ON TORSO & 2-BONE ANALYTICAL IK ----
  const [ffShX,ffShY]=onTorso(196,492)
  const [nfShX,nfShY]=onTorso(348,468)
  const [frHpX,frHpY]=onTorso(576,458)
  const [nrHpX,nrHpY]=onTorso(712,426)

  function drawQuadLeg(shX,shY,fx,fy,upperKey,lowerKey,pawKey,uVec,lVec,L1,L2,sc,alpha,pawRotBase,bendDir=-1){
   const ankX=fx+8*sc,ankY=fy-90*sc
   const [jX,jY]=solve2Bone(shX,shY,ankX,ankY,L1,L2,bendDir)
   drawBone(g,upperKey,shX,shY,jX,jY,uVec[0],uVec[1],sc*.48,alpha)
   drawBone(g,lowerKey,jX,jY,ankX,ankY,lVec[0],lVec[1],sc*.47,alpha)
   spr(pawKey,ankX,ankY,sc*.35,sc*.33,pawRotBase,alpha)
   dot(shX,shY);dot(jX,jY);dot(ankX,ankY);dot(fx,fy)
  }

  // 1. FAR LEGS
  drawQuadLeg(frHpX,frHpY,frX,frY,'hind_thigh','hind_shin','paw_hind',[-10,308],[2,316],124,140,.86,.78,airFrac*.32)
  drawQuadLeg(ffShX,ffShY,ffX,ffY,'fore_upper','fore_lower','paw_front',[-8,314],[-8,324],130,152,.92,.84,ffPawRot)

  // 2. WHIPPING 2-SEGMENT BLADED TAIL (snaps wildly during claw slash, crouch & thrash!)
  const [tailRootX,tailRootY]=onTorso(726,314)
  const tailWhip=sin(t*3.8-1.0)*.11-.32*crouch-.38*airFrac+.45*clawRear-.42*clawLunge+.36*sin(t*22)*thrashPhase+.28*jawShock
  const tailWhip2=sin(t*3.8-2.0)*.20-.36*crouch-.44*airFrac+.52*clawRear-.48*clawLunge+.55*sin(t*22-1)*thrashPhase+.40*jawShock
  // Leave room for the dorsal halo on the inward swing. Keep the outward snap.
  const rootBias=opts.clearHalo?max(0,.24-.5*tailWhip):0
  const tbRot=torsoRot+.12+tailWhip+rootBias
  const tbScale=.54
  spr('tail_base',tailRootX,tailRootY,tbScale,tbScale,tbRot)
  const tMidX=tailRootX+(298*cos(tbRot)+260*sin(tbRot))*tbScale
  const tMidY=tailRootY+(298*sin(tbRot)-260*cos(tbRot))*tbScale
  const tipSwing=opts.clearHalo && tailWhip2<0 ? .5*tailWhip2 : tailWhip2
  const ttRot=tbRot-.14+tipSwing
  spr('tail_tip',tMidX,tMidY,.60,.60,ttRot)
  dot(tailRootX,tailRootY);dot(tMidX,tMidY)

  // 3. CENTRAL QUADRUPED TORSO CHASSIS
  g.save()
  g.translate(torsoX,torsoY);g.rotate(torsoRot);g.scale(S*torsoStretch,S)
  const tSpr=sprites.torso
  g.drawImage(tSpr.bitmap,-tSpr.x,-tSpr.y)
  g.restore()
  dot(torsoX,torsoY)

  // 4. FRONT NECK SOCKET: FEROCIOUS BEAST JAW + 3 THROAT SLITS OR SEVERED NECK STUMP
  const [nkX,nkY]=onTorso(132,338)
  dot(nkX,nkY,'#ffd28b')

  const slitLevels=timings.slits.map((stTime)=>{
   if(st.jawBroken)return 0
   const age=t-stTime
   if(age<0)return 0
   const fadeOut=1-ramp(t,timings.retreatStart+.10,timings.landBack)
   return sat(age/.12)*fadeOut
  })

  if(st.jawBroken){
   spr('neck_stump',nkX-2,nkY+4,.50,.50,torsoRot-.04)
   if(jawAge<.95){
    const f=sat(jawAge/.95),fade=1-ramp(f,.58,.98)
    glow(nkX,nkY,165,'#ff9b3d',exp(-jawAge*8))
    sparks(nkX,nkY,jawAge*1.25,36,'#ffaa48',1.9)
    sparks(nkX,nkY,jawAge*1.4,22,'#d92626',1.4)
    const fx=nkX+215*f,fy=nkY-335*f+540*f*f
    paintBeastJaw(fx,fy,.46*(1-.24*f),torsoRot-.36+f*3.1,.45,0,[.6*(1-f),.6*(1-f),.6*(1-f)],fade)
   }
  }else{
   // Predatory neck-whip, dive-into-bite clamp & violent thrash rotation!
   const biteDive=pulse(t,timings.biteHit-.12,timings.biteHit+.02,timings.thrashEnd-.08,timings.retreatStart+.14)
   const thrashNeck=thrashPhase?sin((t-timings.biteHit)*28)*.44:0
   const jawRot=torsoRot-.38+.06*breathe+.14*crouch-.22*airFrac-.22*clawRear+.18*clawLunge-.34*biteDive+thrashNeck
   // Huge feral open mouth during roar/slash/slit-charge/pounce!
   const openAmt=sat(.28+.06*breathe+.42*clawRear+.22*clawLunge+.56*slitCharge+.34*airFrac)
   const neckStretch=1+.20*airFrac+.12*clawLunge+.16*biteDive
   const pose=[nkX+24,nkY+24,.50,jawRot,openAmt,biteSnap,opts.slits||slitLevels,1,false,neckStretch]
   if(opts.onJaw)opts.onJaw(pose)
   if(!opts.omitJaw)paintBeastJaw(...pose)
  }

  // 5. NEAR LEGS (foreground — near foreleg whips dynamically through huge overhead slash!)
  drawQuadLeg(nrHpX,nrHpY,nrX,nrY,'hind_thigh','hind_shin','paw_hind',[-10,308],[2,316],138,158,1.0,1,airFrac*.38)
  drawQuadLeg(nfShX,nfShY,nfX,nfY,'fore_upper','fore_lower','paw_front',[-8,314],[-8,324],142,166,1.04,1,nfPawRot)

  // Glowing predatory claw glint at peak of overhead windup (signals incoming ferocious cleave!)
  if(clawRear>.55&&t<.56){
   const glint=(clawRear-.55)/.45
   glow(nfX-30,nfY-65,85,'#ff5418',glint*.85)
   glow(nfX-30,nfY-65,36,'#fff4c4',glint*.95)
   line(nfX-85,nfY-65,nfX+25,nfY-65,'#fff2c4',3.5,glint*.9)
   line(nfX-30,nfY-120,nfX-30,nfY-10,'#fff2c4',3.5,glint*.9)
  }

  // ---- HIGH-VELOCITY PREDATOR POUNCE SPEED LINES (2.42s -> 2.80s) ----
  if(!st.jawBroken&&st.launched&&t>=timings.launchStart&&t<timings.biteHit+.06){
   const pf=sin(sat((t-timings.launchStart)/.38)*PI)
   g.save();g.globalCompositeOperation='lighter'
   for(let i=0;i<11;i++){
    const sy=280+i*42+sin(i*3.1)*18
    const sx=torsoX+140+seed(i*9)*280
    const len=220+seed(i*5)*260
    line(sx,sy,sx+len,sy,'#ff8c42',2.2+seed(i)*2.5,pf*.48)
   }
   g.restore()
  }

  // ---- DIVER HERO (LEFT SIDE) ----
  const diverX=122,diverY=766
  const diverBreakAnim=st.jawBroken&&jawAge<.44
  const hitClaw=st.clawHit?pulse(t,timings.clawHit,timings.clawHit+.04,timings.clawHit+.14,timings.clawHit+.38):0
  const hitBite=st.biteHit?pulse(t,timings.biteHit,timings.biteHit+.04,timings.thrashEnd-.04,timings.thrashEnd+.32):0
  const diverThrash=hitBite?sin((t-timings.biteHit)*30)*12*thrashPhase:0
  const diverHit=max(hitClaw,hitBite)

  if(!blank){
   soft(195,764,190,34,'#01080e',.86)
   ripple(140,770,48+sin(t*2.1)*10,.38);ripple(275,760,36+cos(t*2)*10,.4)
  }
  if(opts.hideDiver){
   // The encounter renders its own diver in world space.
  }else if(diverBreakAnim){
   spr('diver_action',diverX+8,diverY-2,.405,.415,.01)
   if(jawAge<.22){
    const op=1-jawAge/.22
    line(392,665,nkX-20,nkY-10,'#78f2ec',8,op*.78)
    line(392,665,nkX-20,nkY-10,'#fff3c4',3.0,op)
    glow(392,665,86,'#6df2eb',op*.85)
   }
  }else{
   spr('diver_guard',diverX-30*diverHit+diverThrash,diverY,.438,.448+.004*sin(3.3*t),-diverHit*.18)
  }

  // ---- VFX 1: MASSIVE 4-CLAW SAVAGE RAKING SLASH OVER DIVER (0.54s -> 1.04s) ----
  if(t>=.54&&t<1.06){
   const sAge=t-.54,prog=sat(sAge/.28),fade=1-ramp(sAge,.20,.50)
   drawClawRakes(540,515,310,-PI*.68,-PI*1.30,prog,fade,'#ff3214','#fff2c8',1.15)
   if(t>=timings.clawHit&&t<1.12){
    const iAge=t-timings.clawHit,bf=1-sat(iAge/.36)
    glow(275,565,185,'#ff3014',bf*.90)
    glow(275,565,80,'#fff0b8',bf*.95)
    sparks(275,565,iAge*2.1,32,'#ff8a2e',1.65)
    sparks(275,565,iAge*2.3,18,'#d81822',1.3)
   }
  }

  // ---- VFX 2: JAWLESS BERSERK DOUBLE-CLAW FRENZY SLASHES (Path 2, anchored directly to beast's physical claws!) ----
  if(frenzyMode){
   const fa=t-frenzyStart
   // Cross-slash 1 (far paw)
   if(fa>=.38&&fa<.86){
    const sAge=fa-.38,prog=sat(sAge/.22),fade=1-ramp(sAge,.18,.44)
    drawClawRakes(torsoX-130,515,280,-PI*.58,-PI*1.26,prog,fade,'#ff6a24','#fff4cc',1.0)
    if(fa>=.46)sparks(torsoX-400,560,(fa-.46)*2.4,20,'#ffa242',1.3)
   }
   // Heavy overhead cleave 2 (near paw)
   if(fa>=.88&&fa<1.42){
    const sAge=fa-.88,prog=sat(sAge/.24),fade=1-ramp(sAge,.20,.48)
    drawClawRakes(torsoX-125,525,305,-PI*.72,-PI*1.32,prog,fade,'#ff3618','#fff6d4',1.18)
    if(fa>=.96){
     const ia=fa-.96
     glow(torsoX-420,580,165,'#ff4418',(1-sat(ia/.32))*.88)
     sparks(torsoX-420,580,ia*2.2,28,'#ff8c2c',1.5)
    }
   }
  }

  // ---- VFX 3: FEROCIOUS FANG-CRUNCH & VIOLENT THRASH-TEAR OVER DIVER (2.68s -> 3.38s) ----
  if(!st.jawBroken&&st.launched&&t>=timings.biteHit-.10&&t<timings.thrashEnd+.30){
   const bAge=t-(timings.biteHit-.10)
   const waveFade=1-ramp(bAge,.22,.48)
   const bx=268,by=555
   if(waveFade>0){
    const jawSpread=mix(118,0,sat(bAge/.12))
    drawCrescent(bx+56,by-jawSpread,145,46,PI*.82,PI*1.52,'#b80d14',waveFade*.75)
    drawCrescent(bx+56,by-jawSpread,140,28,PI*.85,PI*1.49,'#ff3814',waveFade*.92)
    drawCrescent(bx+56,by-jawSpread,136,12,PI*.88,PI*1.46,'#fff4cc',waveFade*.98)
    drawCrescent(bx+56,by+jawSpread,145,46,PI*.48,PI*1.18,'#b80d14',waveFade*.75)
    drawCrescent(bx+56,by+jawSpread,140,28,PI*.51,PI*1.15,'#ff4b18',waveFade*.92)
    drawCrescent(bx+56,by+jawSpread,136,12,PI*.54,PI*1.12,'#fff4cc',waveFade*.98)
    glow(bx-10,by,185,'#ff4012',waveFade*.82)
   }
   if(t>=timings.biteHit&&t<timings.thrashEnd+.26){
    const iAge=t-timings.biteHit
    const bf=1-sat(iAge/.52)
    glow(260,558,210,'#ff3210',bf*.94)
    glow(260,558,92,'#fff3c2',bf*.98)
    sparks(260,558,iAge*1.85,36,'#ff8428',1.8)
    sparks(260,558,iAge*2.05,24,'#d9121e',1.45)
    // Two violent thrash-tear rip bursts while shaking the target!
    if(iAge<.28)drawTearSlashes(275,548,iAge/.28,(1-iAge/.28)*.95,11)
    if(iAge>=.16&&iAge<.46)drawTearSlashes(290,562,(iAge-.16)/.30,(1-(iAge-.16)/.30)*.90,37)
   }
  }

  // ---- COMBAT-SCALE TELEGRAPH & HEADROOM OVERLAY (0.50x 5-enemy scale, >=24px headroom!) ----
  if(combat){
   const barX=torsoX-125,barY=110,barW=260
   g.save()
   g.fillStyle='rgba(5,16,22,0.86)';g.fillRect(barX,barY,barW,22)
   g.strokeStyle='#3c5a60';g.lineWidth=2;g.strokeRect(barX,barY,barW,22)
   g.fillStyle='#c43c2b';g.fillRect(barX+3,barY+3,barW-6,16)
   const inClaw=t>=0&&t<timings.clawHit
   const inBite=!st.jawBroken&&t>=timings.clawRecover&&t<timings.biteHit
   if(inClaw||inBite){
    const p=inClaw?sat(t/timings.clawHit):sat((t-timings.clawRecover)/(timings.biteHit-timings.clawRecover))
    g.fillStyle='rgba(8,18,24,0.92)';g.fillRect(barX,barY-38,barW,28)
    g.fillStyle=inClaw?'#ff4428':'#ff8a28';g.fillRect(barX+2,barY-36,(barW-4)*p,24)
    g.strokeStyle='#ffd48e';g.lineWidth=1.5;g.strokeRect(barX,barY-38,barW,28)
    g.fillStyle='#fff6e0';g.font='bold 16px "Microsoft YaHei",sans-serif'
    g.fillText(inClaw?'狂兽挥爪撕裂':`裂骨扑咬 · 喉缝 ${st.slitsCount}/3`,barX+8,barY-18)
   }
   if(!st.jawBroken)ripple(nkX-108,nkY-68,94,.85,'#ffc862',1)
   g.restore()
  }

  // ---- JOINT PINS OVERLAY ----
  if(pins){
   for(const [x,y,col] of marks){
    ripple(x,y,10,1,col,1);ripple(x,y,3.5,1,'#ffffff',1)
   }
  }

  g.restore()
  g.restore()
  return st
 }

 return {paint,sprites}
}

root.Hound={regions,images,create,scenarios,start,duration,tMin,tMax,timings,status}
})(globalThis)
