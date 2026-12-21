(function(root){
'use strict'
const {sin,cos,PI,sqrt,atan2,hypot,exp,min,max,acos}=Math,TAU=PI*2
const fract=x=>x-Math.floor(x),seed=n=>fract(sin(n*17.391+2.13)*43758.545)
const sat=x=>min(1,max(0,x)),ease=x=>sat(x)**2*(3-2*sat(x))
const ramp=(t,a,b)=>ease((t-a)/(b-a)),pulse=(t,a,b,c,d)=>ramp(t,a,b)*(1-ramp(t,c,d))
const mix=(a,b,f)=>a+(b-a)*f

const images=['body','arms','legs','pauldron','jaw','slits','diver','hall']

// Atlas rectangles and pivots in original atlas coordinates:
// key: [file, label, x, y, w, h, pivotX, pivotY]
const regions={
 torso:['body','躯干与肩胛底座',44,82,617,662,405,420],
 head:['body','哨兵头盔',283,813,276,354,425,1110],
 far_arm:['arms','远侧爪臂',82,44,368,450,392,118],
 main_arm:['arms','持刃上臂与前臂',614,63,300,410,682,138],
 blade:['arms','血电骨刃',24,563,465,410,416,614],
 arm_stump:['arms','断腕接口',614,628,301,317,826,704],
 thigh:['legs','支撑腿 · 大腿',168,63,201,454,295,145],
 shin:['legs','支撑腿 · 反曲小腿',648,63,222,453,758,152],
 foot:['legs','支撑腿 · 分趾铁爪',72,597,414,383,314,634],
 shoulder_stump:['legs','断肩接口',576,591,354,358,740,770],
 pauldron_closed:['pauldron','蜷缩护肩（待机）',167,66,499,365,518,225],
 plate_flap:['pauldron','反折骨片',231,464,434,463,628,865],
 ring_front:['pauldron','肩环前盖',207,904,431,255,526,1028],
 jaw_root:['jaw','寄生颚根',214,42,491,498,500,475],
 jaw_upper:['jaw','寄生上颚与长獠牙',105,574,607,329,570,862],
 jaw_lower:['jaw','寄生下颚',224,909,404,302,568,956],
 slits_glow:['slits','三道喉缝发光层',0,0,160,128,80,64],
 diver_guard:['diver','潜水员 · 警戒',0,72,723,862,139,882],
 diver_action:['diver','潜水员 · 破拆出击',645,222,891,711,762,881]
}

function atlas(bank,create){
 const out={}
 for(const [k,[file,label,x,y,w,h,px,py]] of Object.entries(regions)){
  const bitmap=create(w,h),ctx=bitmap.getContext('2d')
  function cut(a,b,c,d){ctx.drawImage(bank[file],a,b,c,d,a-x,b-y,c,d)}
  if(k==='plate_flap'){
   cut(x,y,w,902-y)
   cut(640,902,x+w-640,y+h-902)
  }else if(k==='diver_guard'){
   cut(0,72,723,531);cut(0,603,619,331)
  }else if(k==='diver_action'){
   cut(725,222,811,375);cut(645,597,891,336)
  }else cut(x,y,w,h)
  out[k]={bitmap,label,x:px-x,y:py-y}
 }
 return out
}

// Timeline constants (seconds, t = 0 is start of Blood Arc windup; -0.80s idle lead-in; ends at 5.70s)
const start=.8,duration=6.5,tMin=-.8,tMax=5.7
const timings={
 windStart:0,
 slashRelease:.85,
 slashHit:.95,
 sheatheStart:1.15,
 wakeStart:1.35,
 wakeDone:2.05,
 slits:[2.15,2.5,2.85],
 lungeStart:3.45,
 biteHit:3.6,
 retractEnd:4.2
}

const scenarios=[
 {title:'完整追咬',arm:Infinity,jaw:Infinity},
 {title:'血弧前断臂',arm:.55,jaw:Infinity},
 {title:'喉缝亮起拆颚',arm:Infinity,jaw:2.65},
 {title:'咬合后拆颚',arm:Infinity,jaw:4.05},
 {title:'自由试招',arm:Infinity,jaw:Infinity}
]

// Pure deterministic rule evaluation for timeline t and player intervention plan {arm, jaw}.
// Same-frame priority: break before hit/release (<=).
function status(plan,t){
 const armCut=plan.arm,jawCut=plan.jaw
 const armBroken=t>=armCut
 const jawBroken=t>=jawCut
 // Blood Arc hits at 0.95s unless main arm was severed at or before 0.95s
 const arcBlocked=armCut<=timings.slashHit
 const arcFired=!arcBlocked&&t>=timings.slashRelease
 const arcHit=!arcBlocked&&t>=timings.slashHit
 // High-pressure Blood Arc sheathe awakens shoulder jaw at 1.35s ONLY if arc actually happened AND jaw not already broken
 const wakeEligible=!arcBlocked&&jawCut>timings.wakeStart
 const jawAwake=wakeEligible&&t>=timings.wakeStart
 // Chase bite replaces next basic attack: no second blade slash ever settles!
 const slitLit=timings.slits.map(st=>jawAwake&&!jawBroken&&t>=st)
 const slitsCount=slitLit.filter(Boolean).length
 // Bite settles ONLY at 3.60s if jaw woke and was NOT severed at or before 3.60s
 const biteBlocked=!wakeEligible||jawCut<=timings.biteHit
 const biteHit=!biteBlocked&&t>=timings.biteHit
 const damage=(arcHit?8:0)+(biteHit?6:0)

 // Readable phase label
 let label='待机 · 副颚蜷缩'
 if(t>=0&&t<timings.slashRelease)label=armBroken?'主臂已断 · 血弧取消':'血弧蓄势 · 副颚收紧'
 else if(t>=timings.slashRelease&&t<timings.sheatheStart)label=arcBlocked?'主臂已断 · 无法血弧':'高压血弧挥斩'
 else if(t>=timings.sheatheStart&&t<timings.wakeStart)label=arcBlocked?'断臂僵直 · 副颚休眠':'收刀下沉'
 else if(t>=timings.wakeStart&&t<timings.slits[0]){
  if(arcBlocked)label='断臂复归 · 副颚未唤醒'
  else if(jawBroken)label='肩颚已拆 · 主臂完好'
  else label='收刀反折 · 副颚抬头（替普攻）'
 }else if(t>=timings.slits[0]&&t<timings.lungeStart){
  if(arcBlocked)label='断臂复归 · 副颚休眠'
  else if(jawBroken)label='追咬取消 · 主臂完好'
  else label=`喉缝预告 ${slitsCount}/3 · 可拆颚`
 }else if(t>=timings.lungeStart&&t<timings.retractEnd){
  if(arcBlocked)label='断臂待机 · 副颚休眠'
  else if(jawBroken&&!biteHit)label='追咬已取消 · 主臂可战'
  else if(jawBroken&&biteHit)label='咬后拆颚 · 伤害保留'
  else label=biteHit?'肩颚咬合命中':'肩颚前探扑咬'
 }else if(t>=timings.retractEnd){
  if(arcBlocked)label='断臂复归 · 无追咬'
  else if(jawBroken&&biteHit)label='咬后断肩 · 主臂完好'
  else if(jawBroken)label='断肩站稳 · 主臂仍可用'
  else label='收颚复归 · 追咬结算完成'
 }
 // Brief break callout override
 if(armBroken&&t-armCut<.38)label='断臂破拆！'
 if(jawBroken&&t-jawCut<.42)label=biteHit?'咬后拆颚（已伤保留）':'拆颚破拆！追咬取消'

 const arcState=arcHit?'已命中 (8)':arcBlocked&&t>=armCut?'已打断 (0)':arcFired?'挥斩中':t>=0?'蓄势中':'待命'
 const jawState=biteHit?(jawBroken?'已命中后拆 (6)':'已命中 (6)'):jawBroken?'已拆除 · 取消':arcBlocked&&t>=armCut?'未唤醒（需血弧）':jawAwake?(slitsCount?`喉缝 ${slitsCount}/3`:'反折苏醒'):'蜷缩护肩'
 const armState=armBroken?'已断腕':'完好可用'

 return {
  armBroken,jawBroken,arcBlocked,arcFired,arcHit,
  wakeEligible,jawAwake,slitLit,slitsCount,biteBlocked,biteHit,
  damage,label,arcState,jawState,armState
 }
}

// 2-bone analytical IK for reverse-jointed Sentinel legs.
// bendDir: +1 bends knee toward viewer-left for downward leg, -1 bends toward viewer-right.
function solve2Bone(hx,hy,ax,ay,L1,L2,bendDir){
 const dx=ax-hx,dy=ay-hy
 const d=max(24,min(L1+L2-3,hypot(dx,dy)))
 const base=atan2(dy,dx)
 const angA=acos(max(-1,min(1,(L1*L1+d*d-L2*L2)/(2*L1*d))))
 const a1=base+bendDir*angA
 return [hx+L1*cos(a1),hy+L1*sin(a1)]
}

function create(bank,makeCanvas){
 const sprites=atlas(bank,makeCanvas)

 // Draw a textured bone segment between (x1,y1) and (x2,y2) where sprite's painted bone vector is (bx,by)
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
  // Shared-arm art preview retains the arm motion but has no native blood arc or follow-up bite.
  if(opts.customArm)Object.assign(st,{arcHit:false,biteHit:false,wakeEligible:false,jawAwake:false})
  const blank=!!opts.blank,pins=!!opts.pins,combat=!!opts.combat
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
  function lightning(x1,y1,x2,y2,segs,amp,timeSeed,color='#ff4025',core='#ffd6b8',width=2.6,alpha=1){
   if(alpha<=0)return
   const pts=[[x1,y1]]
   const dx=x2-x1,dy=y2-y1,len=hypot(dx,dy)||1,nx=-dy/len,ny=dx/len
   const step=Math.floor(timeSeed*28)
   for(let i=1;i<segs;i++){
    const f=i/segs
    const jit=(seed(step*13+i*7)-.5)*2*amp*sin(f*PI)
    pts.push([x1+dx*f+nx*jit,y1+dy*f+ny*jit])
   }
   pts.push([x2,y2])
   g.save();g.globalCompositeOperation='lighter';g.lineCap='round';g.lineJoin='round'
   for(const [col,w,a] of [[color,width*2.5,alpha*.45],[color,width,alpha*.95],[core,width*.42,alpha]]){
    g.strokeStyle=col;g.lineWidth=w;g.globalAlpha=sat(a)
    g.beginPath();g.moveTo(pts[0][0],pts[0][1])
    for(let i=1;i<pts.length;i++)g.lineTo(pts[i][0],pts[i][1])
    g.stroke()
   }
   g.restore()
  }
  function sparks(x,y,age,n,c='#ff9a3c',scale=1){
   if(age<0||age>1)return
   for(let i=0;i<n;i++){
    const ang=seed(i*3+1)*TAU,spd=(85+seed(i*5+2)*290)*scale
    const vx=cos(ang)*spd,vy=sin(ang)*spd-95*scale
    const px=x+vx*age,py=y+vy*age+340*scale*age*age
    line(px,py,px-vx*.026,py-(vy+680*scale*age)*.026,c,1.3+seed(i)*2.6,(1-age)*.92)
   }
  }
  // Tapered painterly crescent blade slash wave
  function drawCrescent(cx,cy,r,thickness,a0,a1,col,alpha){
   if(alpha<=0)return
   const steps=22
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

  g.save();g.clearRect(0,0,1600,900)
  if(!blank){
   g.drawImage(bank.hall,0,0,1600,900)
   for(let i=0;i<34;i++){
    const q=fract(seed(i)+t*(.048+.045*seed(i+7)))
    glow(seed(i+13)*1600+15*sin(i+t*1.8),750-q*720,2+seed(i+2)*4.5,i%3?'#ff7538':'#5cd4e4',sin(PI*q)*.55)
   }
  }

  // Camera transform: default hero scale (1.0) vs 5-enemy combat-size scale (0.50)
  g.save()
  if(combat){
   g.translate(415,285)
   g.scale(.50,.50)
  }

  // ---- MOTION ENVELOPES ----
  const breathe=sin(t*2.4)
  const armAge=t-plan.arm,jawAge=t-plan.jaw
  const armShock=st.armBroken?sin(armAge*30)*exp(-armAge*5.2):0
  const jawShock=st.jawBroken?sin(jawAge*28)*exp(-jawAge*4.6):0

  // Blood Arc envelope (cancelled cleanly if arm broken before 0.95s)
  const windup=st.arcBlocked?pulse(t,0,.45,plan.arm-.02,plan.arm+.12):pulse(t,0,.62,.83,.93)
  const slash=st.arcBlocked?0:pulse(t,.83,.91,.99,1.18)
  // Sheathe heavy shoulder drop & awaken curve
  const sheatheDrop=st.arcBlocked?0:pulse(t,1.12,1.42,1.98,2.35)
  const wakeProg=st.wakeEligible?ramp(t,timings.wakeStart,timings.wakeDone):0
  // Jaw telegraph & lunge envelopes
  const jawActive=st.jawAwake&&!st.jawBroken
  const slitCharge=jawActive?ramp(t,timings.slits[0],timings.lungeStart):0
  const coil=jawActive?pulse(t,2.85,3.25,3.42,3.52):0
  const lunge=jawActive?pulse(t,3.43,3.57,3.66,4.08):0
  const biteSnap=jawActive?pulse(t,3.55,3.6,3.72,4.02):0

  // Post-jaw-break stagger toward missing right side, then steady recovery + intact blade flex
  const staggerRight=st.jawBroken?pulse(jawAge,0,.16,.52,1.15):0
  const bladeFlex=(st.jawBroken&&!st.armBroken)?pulse(jawAge,.85,1.25,1.8,2.45):0

  // Tall imposing hunched duelist stance matching 01-sentinel.png!
  const torsoX=1045+sin(t*1.2)*4+windup*34-slash*68+sheatheDrop*18-lunge*58+armShock*22+jawShock*26+staggerRight*48
  const torsoY=368+breathe*5+windup*14-slash*8+sheatheDrop*34+coil*10+lunge*24+Math.abs(jawShock)*12+staggerRight*18
  const torsoRot=.016*breathe+.10*windup-.15*slash+.07*sheatheDrop-.11*lunge+.095*staggerRight+.05*jawShock-.04*armShock

  // Transform point from torso atlas coordinates (px,py) into world coordinates
  const S=.55
  function onTorso(ax,ay){
   const lx=(ax-405)*S,ly=(ay-420)*S
   const c=cos(torsoRot),s=sin(torsoRot)
   return [torsoX+lx*c-ly*s,torsoY+lx*s+ly*c]
  }

  // ---- GROUND SHADOWS & WATER RIPPLES ----
  const fFootX=835,fFootY=770
  const bFootX=1240,bFootY=754
  if(!blank){
   soft(1038,762,400,56,'#01070d',.92)
   soft(1035,768,265,36,'#8d2208',.16+windup*.18+slash*.28+slitCharge*.15,true)
   for(const [fx,fy,sc,ph] of [[fFootX,fFootY,1,.1],[bFootX,bFootY,.86,.55]]){
    soft(fx-14,fy+2,92*sc,16*sc,'#02050a',.9)
    const r1=fract(t*.72+ph),r2=fract(t*.72+ph+.5)
    ripple(fx-10,fy+2,24+r1*58,.4*(1-r1))
    ripple(fx-10,fy+2,16+r2*38,.45*(1-r2))
   }
  }

  // ---- LEGS (2-BONE IK, TALL REVERSE-JOINTED STANCE PINNED TO FLOOR) ----
  const [farHipX,farHipY]=onTorso(378,595)
  const [nearHipX,nearHipY]=onTorso(536,608)
  const fAnkleX=fFootX+14,fAnkleY=fFootY-118
  const bAnkleX=bFootX+8,bAnkleY=bFootY-104
  const [fKneeX,fKneeY]=solve2Bone(farHipX,farHipY,fAnkleX,fAnkleY,194,198,1)
  const [bKneeX,bKneeY]=solve2Bone(nearHipX,nearHipY,bAnkleX,bAnkleY,182,186,-1)

  // Draw BACK (near-right / rear) leg
  drawBone(g,'thigh',nearHipX,nearHipY,bKneeX,bKneeY,-27,323,.48,.92)
  drawBone(g,'shin',bKneeX,bKneeY,bAnkleX,bAnkleY,-6,328,.45,.92)
  spr('foot',bAnkleX,bAnkleY,.38,.36,.03,.92)

  // Draw FRONT (viewer-left) leg
  drawBone(g,'thigh',farHipX,farHipY,fKneeX,fKneeY,-27,323,.52,1)
  drawBone(g,'shin',fKneeX,fKneeY,fAnkleX,fAnkleY,-6,328,.48,1)
  spr('foot',fAnkleX,fAnkleY,.42,.40,0,1)

  dot(farHipX,farHipY);dot(fKneeX,fKneeY);dot(fAnkleX,fAnkleY);dot(fFootX,fFootY)
  dot(nearHipX,nearHipY);dot(bKneeX,bKneeY);dot(bAnkleX,bAnkleY);dot(bFootX,bFootY)

  // ---- FAR LEFT CLAWED ARM (behind torso) ----
  const [farShX,farShY]=onTorso(175,295)
  const farArmRot=torsoRot+.05*sin(t*2.4+.6)+.24*windup-.28*slash+.12*sheatheDrop-.16*lunge-.12*staggerRight
  spr('far_arm',farShX,farShY,.56,.56,farArmRot)
  dot(farShX,farShY)

  // ---- CENTRAL TORSO CHASSIS ----
  spr('torso',torsoX,torsoY,S,S,torsoRot)
  dot(torsoX,torsoY)

  // ---- HELMET HEAD (100% readable inside gorget, clearly separated from shoulder jaw!) ----
  const [neckX,neckY]=onTorso(390,250)
  const headRot=torsoRot-.035*breathe-.08*windup+.09*slash+.06*sheatheDrop-.04*lunge+.11*staggerRight
  spr('head',neckX,neckY,.52,.52,headRot)
  // Glowing red visor bar
  const vx=neckX-18*cos(headRot)+50*sin(headRot),vy=neckY-18*sin(headRot)-50*cos(headRot)
  if(!opts.replaceHead)glow(vx,vy,34,'#ff2f0c',.56+.22*breathe+windup*.35+slash*.3)
  dot(neckX,neckY)

  // ---- SHOULDER-JAW PARASITE MOUNT POINT (viewer's right circular shoulder socket) ----
  const [shX,shY]=onTorso(586,282)
  dot(shX,shY,'#ffd28b')

  // Helper to paint the full articulated parasite jaw assembly cleanly ABOVE & RIGHT of helmet (matching 02-parasite.png!)
  function paintJawAssembly(ox,oy,scale,rotBase,openAmt,lungeStretch,slitLevels,flapOpen,alpha=1){
   g.save();g.translate(ox,oy);g.rotate(rotBase);g.scale(scale,scale);g.globalAlpha*=sat(alpha)

   // 1. Unfolding dorsal bone-chitin plate flap behind the jaw root (flips backward off shoulder during awakening)
   const flapAngle=mix(-.82,.04,flapOpen)-openAmt*.10
   spr('plate_flap',105,-55,.86,.86,flapAngle,sat(flapOpen*1.35))

   // 2. Muscular crimson jaw root ANCHORED cleanly at right shoulder ring, arching up-right so helmet stays 100% unobstructed AND all 3 throat slits shine clearly!
   const rootStretchX=1+lungeStretch*.34
   const rootStretchY=1+lungeStretch*.10
   const rootRot=.24-.34*lungeStretch-.04*openAmt+.035*sin(t*5.5)
   g.save();g.rotate(rootRot);g.scale(rootStretchX,rootStretchY)
   spr('jaw_root',0,0,.94,.94,0)

   // 3. Throat slit glow layer (3 sequential glowing slits directly on jaw_root's lower throat flank!)
   const slitCoords=[[-58,14],[-16,2],[25,-8]]
   const anyLit=slitLevels.some(v=>v>0)
   if(anyLit){
    const avgLit=(slitLevels[0]+slitLevels[1]+slitLevels[2])/3
    g.save();g.globalCompositeOperation='lighter'
    spr('slits_glow',-15,2,.94,.94,0,avgLit*.95)
    g.restore()
   }
   for(let i=0;i<3;i++){
    const lvl=slitLevels[i]
    const [sx,sy]=slitCoords[i]
    if(lvl>0){
     glow(sx,sy,52+lvl*38,'#ff5d14',.55*lvl+.45*lvl*sin(t*18+i))
     glow(sx,sy,24+lvl*16,'#fff2b0',.92*lvl)
    }else{
     glow(sx,sy,15,'#b82808',.16+.06*sin(t*3+i))
    }
   }

   // 4. Articulated Upper & Lower Skull Jaws hinged at jaw_root's upper-left neck socket (-172, -280)
   const jx=-172,jy=-280
   const aimRot=mix(.42,-.04,wakeProg)-.16*lungeStretch
   const upperAng=.06+.20*openAmt-.26*biteSnap
   const lowerAng=.34-.48*openAmt+.52*biteSnap

   g.save();g.translate(jx,jy);g.rotate(aimRot)

   // Thin translucent saliva & crimson tendon filaments connecting upper saber fangs directly to lower fangs!
   const mouthOpenVis=sat(openAmt*(1-biteSnap*1.45))
   if(mouthOpenVis>.15){
    const sOp=(mouthOpenVis-.15)*.78
    const rotPt=(x,y,a)=>[x*cos(a)-y*sin(a),x*sin(a)+y*cos(a)]
    const [ux1,uy1]=rotPt(-286,4,upperAng)
    const [lx1,ly1]=rotPt(-262,102,lowerAng)
    const [ux2,uy2]=rotPt(-205,-6,upperAng)
    const [lx2,ly2]=rotPt(-188,88,lowerAng)
    const [ux3,uy3]=rotPt(-125,-2,upperAng)
    const [lx3,ly3]=rotPt(-118,74,lowerAng)
    line(ux1,uy1,lx1+6,ly1+34,'#f4d8c8',2.1,sOp)
    line(ux2,uy2,lx2+6,ly2+34,'#e8b8a8',1.6,sOp*.85)
    line(ux3,uy3,lx3+6,ly3+34,'#c8362e',2.4,sOp*.75)
   }

   // Lower jaw pivots cleanly on bony condyle
   spr('jaw_lower',6,34,.86,.86,lowerAng)
   // Upper skull jaw pivots cleanly on same condyle
   spr('jaw_upper',0,0,.88,.88,upperAng)

   // Bite snap flash right at snapping fang tips
   if(biteSnap>.45){
    const f=sat((biteSnap-.45)/.55)
    glow(-265,12,115,'#ff4a1a',f*.85)
    glow(-265,12,48,'#fff3c4',f*.95)
   }
   g.restore() // end jaw hinge
   g.restore() // end jaw_root stretch
   g.restore()
  }

  // Compute throat slit illumination levels [0..1] for slits 1, 2, 3
  const slitLevels=timings.slits.map((stTime)=>{
   if(!jawActive)return 0
   const age=t-stTime
   if(age<0)return 0
   const fadeOut=1-ramp(t,3.72,4.18)
   return sat(age/.14)*fadeOut
  })

  // Render Shoulder Parasite (Dormant Pauldron vs Unfolding/Active Jaw vs Severed Shoulder Socket)
  if(st.jawBroken){
   // Exposed severed circular brass shoulder socket!
   spr('shoulder_stump',shX+10,shY-6,.44,.44,torsoRot-.06)
   if(jawAge<.95){
    const f=sat(jawAge/.95),fade=1-ramp(f,.55,.98)
    glow(shX,shY,145,'#ff9b3d',exp(-jawAge*9))
    sparks(shX,shY,jawAge*1.3,28,'#ffaa48',1.7)
    sparks(shX,shY,jawAge*1.45,16,'#d92626',1.2)
    const fx=shX+310*f,fy=shY-280*f+520*f*f
    if(st.wakeEligible&&plan.jaw>=timings.wakeStart){
     paintJawAssembly(fx,fy,.44*(1-.35*f),torsoRot+f*3.0,.25,0,[0,0,0],1,fade)
    }else{
     spr('pauldron_closed',fx,fy,.50*(1-.35*f),.50*(1-.35*f),torsoRot+f*3.3,fade)
    }
   }
  }else{
   const dormantAlpha=1-ramp(wakeProg,.12,.45)
   const awakeAlpha=ramp(wakeProg,.05,.36)
   if(awakeAlpha>0){
    const openAmt=sat(.22*ramp(wakeProg,.55,1)+.66*slitCharge+.12*coil)
    const jawScale=mix(.28,.43,ease(wakeProg))
    const jawLiftY=mix(10,-46,ease(wakeProg))
    const jawShiftX=mix(34,76,ease(wakeProg))
    paintJawAssembly(shX+jawShiftX,shY+jawLiftY,jawScale,torsoRot-.05*sheatheDrop,openAmt,lunge,slitLevels,wakeProg,awakeAlpha)
    // Circular brass clamping ring boss seated cleanly on the shoulder joint below the 3 glowing throat slits
    g.save()
    g.translate(shX+24,shY+16)
    g.rotate(torsoRot+.06-.04*sheatheDrop)
    g.globalAlpha*=sat(awakeAlpha)
    const rf=sprites.ring_front
    g.drawImage(rf.bitmap,210,0,rf.bitmap.width-210,rf.bitmap.height,(210-rf.x)*.46,-rf.y*.46,(rf.bitmap.width-210)*.46,rf.bitmap.height*.46)
    g.restore()
   }
   if(dormantAlpha>0){
    // Compact curled shoulder pauldron seated cleanly on viewer-right shoulder, NEVER covering helmet visor!
    const clampScale=.50*(1-.05*windup)
    const pRot=torsoRot+.12-.07*windup+.035*breathe+.24*wakeProg
    spr('pauldron_closed',shX+24,shY-18,clampScale,clampScale,pRot,dormantAlpha)
    const pGlow=.22+.12*sin(t*3.2)+windup*.35
    glow(shX-22,shY-36,38,'#ff4212',pGlow*dormantAlpha)
   }
  }

  // ---- MAIN BLADE ARM (FOREGROUND) ----
  const [armShX,armShY]=onTorso(576,332)
  const armRot=torsoRot
   +.035*sin(t*2.4+.3)
   -1.08*windup
   +1.16*slash
   +.24*sheatheDrop
   -.08*lunge
   +.16*staggerRight
   -.38*bladeFlex
   +.22*armShock

  const armScale=.58
  spr('main_arm',armShX,armShY,armScale,armScale,armRot)
  dot(armShX,armShY)

  const wxOff=142*armScale,wyOff=286*armScale
  const ac=cos(armRot),as=sin(armRot)
  const wristX=armShX+wxOff*ac-wyOff*as
  const wristY=armShY+wxOff*as+wyOff*ac
  dot(wristX,wristY,'#ff7f6e')

  const bladeRot=armRot-.06-.30*windup+.46*slash+.16*sheatheDrop-.24*bladeFlex
  const bladeScale=.82

  if(st.armBroken){
   spr('arm_stump',wristX,wristY,.52,.52,armRot+.06)
   if(armAge<.92){
    const f=sat(armAge/.92),fade=1-ramp(f,.55,.98)
    glow(wristX,wristY,135,'#ff6e38',exp(-armAge*9))
    sparks(wristX,wristY,armAge*1.35,28,'#ff9b42',1.6)
    sparks(wristX,wristY,armAge*1.4,15,'#d91e28',1.2)
    const bx=wristX+180*f,by=wristY-140*f+520*f*f
    spr('blade',bx,by,bladeScale*(1-.3*f),bladeScale*(1-.3*f),bladeRot-f*4.2,fade)
   }
  }else{
   spr('blade',wristX,wristY,bladeScale,bladeScale,bladeRot)
   if(!opts.customArm){
   function onBlade(ax,ay){
    const lx=(ax-416)*bladeScale,ly=(ay-614)*bladeScale
    const bc=cos(bladeRot),bs=sin(bladeRot)
    return [wristX+lx*bc-ly*bs,wristY+lx*bs+ly*bc]
   }
   const [p1x,p1y]=onBlade(262,742)
   const [p2x,p2y]=onBlade(346,650)
   const [tipX,tipY]=onBlade(32,968)
   const [midX,midY]=onBlade(215,795)

   // Living scarlet plasma fissure glow & electrode lightning
   const elecPower=.35+.12*sin(t*7)+windup*.95+slash*1.1+bladeFlex*.8
   glow(midX,midY,58+windup*55+bladeFlex*32,'#ff1d18',.32*elecPower)
   lightning(p1x,p1y,p2x,p2y,6,14+windup*18,t,'#ff2820','#ffe4d4',2.2+windup*1.5,.75+windup*.25)
   if(windup>.2||bladeFlex>.2){
    lightning(p1x,p1y,tipX,tipY,8,20,t+1.7,'#ff261e','#ffd8c2',2.4,max(windup,bladeFlex)*.9)
   }

   // ---- BLOOD ARC SLASH WAVE VFX (0.85s ~ 1.32s) ----
   if(st.arcFired&&t>=timings.slashRelease&&t<1.34){
    const sAge=t-timings.slashRelease
    const prog=sat(sAge/.28),fade=1-ramp(sAge,.18,.44)
    const arcX=mix(880,350,ease(prog)),arcY=mix(490,560,prog)
    drawCrescent(arcX+140,arcY,260,52*(1-prog*.25),PI*.66,PI*1.36,'#b80d14',fade*.65)
    drawCrescent(arcX+145,arcY,254,28*(1-prog*.25),PI*.70,PI*1.32,'#ff2b1c',fade*.9)
    drawCrescent(arcX+148,arcY,250,11*(1-prog*.25),PI*.74,PI*1.28,'#ffe3c8',fade*.95)
    glow(arcX-90,arcY,175,'#ff2214',fade*.72)
    lightning(arcX-72,arcY-175,arcX-86,arcY+170,11,36,t*1.7,'#ff2c20','#ffe9d4',3.2,fade)
   }
  }

  }
  // ---- DIVER HERO (LEFT SIDE) ----
  const diverX=122,diverY=766
  const diverBreakAnim=(st.armBroken&&armAge<.44)||(st.jawBroken&&jawAge<.44)
  const hitArc=st.arcHit?pulse(t,timings.slashHit,timings.slashHit+.05,timings.slashHit+.12,timings.slashHit+.34):0
  const hitBite=st.biteHit?pulse(t,timings.biteHit,timings.biteHit+.05,timings.biteHit+.12,timings.biteHit+.36):0
  const diverHit=max(hitArc,hitBite)

  if(!blank){
   soft(195,764,190,34,'#01080e',.86)
   ripple(140,770,48+sin(t*2.1)*10,.38);ripple(275,760,36+cos(t*2)*10,.4)
  }
  if(diverBreakAnim){
   spr('diver_action',diverX+8,diverY-2,.405,.415,.01)
   const isArmCut=st.armBroken&&armAge<.44&&(!st.jawBroken||armAge<=jawAge)
   const age=isArmCut?armAge:jawAge
   const tx=isArmCut?wristX:shX+30,ty=isArmCut?wristY:shY-30
   if(age<.22){
    const op=1-age/.22
    line(392,665,tx,ty,'#78f2ec',7,op*.7)
    line(392,665,tx,ty,'#fff3c4',2.6,op)
    glow(392,665,78,'#6df2eb',op*.8)
   }
  }else{
   spr('diver_guard',diverX-18*diverHit,diverY,.438,.448+.004*sin(3.3*t),-diverHit*.115)
  }
  if(hitArc>0){
   glow(250,595,140,'#ff2818',hitArc*.82)
   sparks(250,595,hitArc*.55,18,'#ff6036',1.25)
  }

  // ---- CHASE BITE PHANTOM JAW-ARC & SNAP IMPACT VFX (drawn OVER diver so jaws visibly bite the target!) ----
  if(jawActive&&t>=timings.lungeStart&&t<4.04){
   const lAge=t-timings.lungeStart
   const rush=sat(lAge/.16)
   const bx=mix(790,265,ease(rush)),by=mix(320,565,ease(rush))
   const waveFade=1-ramp(lAge,.20,.44)
   if(waveFade>0){
    const jawSpread=mix(76,2,sat((lAge-.08)/.11))
    // Upper snapping phantom fang arc
    drawCrescent(bx+40,by-jawSpread,108,30,PI*.86,PI*1.48,'#ff3814',waveFade*.82)
    drawCrescent(bx+40,by-jawSpread,104,12,PI*.90,PI*1.44,'#ffebb8',waveFade*.94)
    // Lower snapping phantom fang arc
    drawCrescent(bx+40,by+jawSpread,108,30,PI*.52,PI*1.14,'#ff4b18',waveFade*.82)
    drawCrescent(bx+40,by+jawSpread,104,12,PI*.56,PI*1.10,'#ffebb8',waveFade*.94)
    glow(bx-16,by,130,'#ff4a14',waveFade*.68)
   }
   if(t>=timings.biteHit&&t<4.02){
    const bAge=t-timings.biteHit,bf=1-sat(bAge/.38)
    glow(255,568,160,'#ff3d12',bf*.9)
    glow(255,568,70,'#fff0b8',bf*.95)
    sparks(255,568,bAge*2.0,26,'#ff832c',1.45)
    sparks(255,568,bAge*2.2,14,'#d81c24',1.15)
   }
  }

  // ---- COMBAT-SCALE TELEGRAPH & HEADROOM OVERLAY (only in 战斗尺寸 mode, >=24px clean headroom above jaw crest!) ----
  if(combat){
   const barX=930,barY=-110,barW=250
   g.save()
   g.fillStyle='rgba(5,16,22,0.85)';g.fillRect(barX,barY,barW,22)
   g.strokeStyle='#3c5a60';g.lineWidth=2;g.strokeRect(barX,barY,barW,22)
   g.fillStyle='#c43c2b';g.fillRect(barX+3,barY+3,barW-6,16)
   if((!st.arcBlocked&&t>=0&&t<timings.slashHit)||(jawActive&&t>=timings.wakeStart&&t<timings.biteHit)){
    const isJaw=jawActive&&t>=timings.wakeStart
    const p=isJaw?sat((t-timings.wakeStart)/(timings.biteHit-timings.wakeStart)):sat(t/timings.slashHit)
    const col=isJaw?'#ff9c38':'#ff382b'
    const txt=isJaw?`肩颚追咬 · 喉缝 ${st.slitsCount}/3`:'高压血弧'
    g.fillStyle='rgba(8,18,24,0.90)';g.fillRect(barX,barY-38,barW,28)
    g.fillStyle=col;g.fillRect(barX+2,barY-36,(barW-4)*p,24)
    g.strokeStyle='#ffd48e';g.lineWidth=1.5;g.strokeRect(barX,barY-38,barW,28)
    g.fillStyle='#fff6e0';g.font='bold 16px "Microsoft YaHei",sans-serif'
    g.fillText(txt,barX+8,barY-18)
   }
   if(!st.armBroken)ripple(wristX,wristY,64,.65,'#ff6d52',1)
   if(!st.jawBroken&&st.jawAwake)ripple(shX+10,shY-95,86,.85,'#ffc862',1)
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

root.Sentinel={regions,images,create,scenarios,start,duration,tMin,tMax,timings,status}
})(globalThis)
