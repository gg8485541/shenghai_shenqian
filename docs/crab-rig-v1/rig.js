// Local coordinates: 1600 x 900. Atlas regions are packed without changing source pixels.
(function(root){
'use strict'
const {sin,cos,PI,hypot,atan2,acos}=Math, tau=2*PI
const sat=n=>Math.max(0,Math.min(n,1))
const smooth=n=>sat(n)**2*(3-2*sat(n))
const ramp=(t,a,b)=>smooth((t-a)/(b-a))
const pulse=(t,a,b,c,d)=>ramp(t,a,b)*(1-ramp(t,c,d))
const frac=t=>t-Math.floor(t)
const seed=i=>frac(sin(i*144.63+7.05)*13645.3)
// source, name, atlas origin & dimensions, pivot in atlas pixels
const regions={
 torso:['body','完整底盘',0,165,1024,615,512,482],
 shell:['body','原生背甲',0,975,1024,378,530,1260],
 far:['limbs','远侧巨钳',0,40,631,560,590,334],
 upper:['pinch','近钳 · 固定指',0,0,1024,870,951,337],
 lower:['pinch','近钳 · 活动指',0,772,1024,714,936,916],
 thigh:['limbs','步足 · 上节',631,780,620,290,701,912],
 foot:['limbs','步足 · 下节',84,625,420,623,156,691],
 hive:['back','六联发条蜂巢',0,115,1024,608,512,612],
 lung:['back','孢子肺',0,785,1024,673,512,1330],
 drill:['drill','骨刃肉钻',0,0,1024,654,853,162],
 socket:['drill','背甲断口',0,610,1024,400,512,850],
 stump:['drill','前臂断口',201,1020,615,506,533,1260],
 spare:['limbs','近钳 · 整臂备选',634,38,620,550,686,268]
}
const sources=['body','pinch','limbs','back','drill','hall']
function parts(images,canvas){
 const sprites={}
 for(const [key,[file,name,x,y,w,h,cx,cy]] of Object.entries(regions)){
  const tex=canvas(w,h), g=tex.getContext('2d')
  // Adjacent atlas rows interlock at the pointed tips. Read only their cells.
  function rect(a,b,d,e){g.drawImage(images[file],a,b,d,e,a-x,b-y,d,e)}
  if(key==='upper'){rect(0,0,1024,715);rect(0,715,350,155)}
  else if(key==='lower'){rect(350,772,674,135);rect(0,907,1024,h-135)}
  else if(key==='drill'){rect(0,0,1024,600);rect(0,600,181,54)}
  else if(key==='socket'){rect(181,610,843,69);rect(0,679,1024,h-69)}
  else rect(x,y,w,h)
  sprites[key]={tex,name,cx:cx-x,cy:cy-y}
 }
 return sprites
}
const forms=['native','hive','drill','lung']
function sequence(t){
 t=frac(t/20)*20
 const ix=t<3.6?0:t<9.7?1:t<14.4?2:3
 const start=[0,3.6,9.7,14.4][ix],stop=[3.6,9.7,14.4,20][ix]
 const local=t-start, hit=[.85,1.15,.68,.82][ix], loss=[99,3.65,2.62,3.15][ix]
 return {form:forms[ix],attack:local-hit,breakAt:local-loss,fade:1-pulse(t,start,start+.28,stop-.32,stop)}
}
const legs=[
 // hip, joint rest, contact, thickness
 [720,562,604,513,508,693,.59],[901,566,1005,511,1106,688,.56],
 [654,550,525,482,424,720,.68],[965,564,1112,473,1205,720,.72],
 [600,532,391,496,222,735,.9],[1020,529,1258,444,1404,724,.85],
 [683,586,458,513,323,781,1],[978,582,1174,502,1320,791,1]
]
function solve([x,y,m,n,fx,fy,k],dx,dy,lift,step){
 const a=hypot(x-m,y-n),b=hypot(m-fx,n-fy),dir=fx<x?-1:1
 x+=dx;y+=dy;fy-=lift;fx+=step+dir*lift*.43
 const d=hypot(fx-x,fy-y)
 const angle=atan2(fy-y,fx-x)-dir*acos(Math.max(-1,Math.min(1,(a*a+d*d-b*b)/(2*a*d))))
 return [x,y,x+a*cos(angle),y+a*sin(angle),fx,fy,k,dir]
}
function makeRig(img,canvas){
 const sprites=parts(img,canvas)
 function paint(g,time,state={}){
  const t=time,{form='hive',attack=-1,breakAt=-1,fade=0,pins=false,blank=false}=state
  const broken=breakAt>=0, armed=form==='drill', onTop=form==='hive'||form==='lung'
  // Hold the interrupted pose at the instant of severance, then unload the legs.
  const stopped=broken&&armed&&attack>=breakAt
  const a=stopped?attack-breakAt:attack,b=breakAt
  const melee=!onTop,weapon=state.weapon||form
  const recover=stopped?1-ramp(b,0,.47):1
  const wind=melee?recover*pulse(a,0,.48,.53,.69):0
  const drive=melee?recover*pulse(a,.53,.72,.84,1.56):0
  const slam=melee?recover*pulse(a,.64,.74,.79,1.03):0
  const liftOff=melee?recover*pulse(a,.46,.61,.62,.73):0
  const settle=melee?recover*pulse(a,1.13,1.48,1.54,1.95):0
  const bell=weapon==='bell', hook=weapon==='hook', lash=weapon==='lash'
  const pitch=.095*wind-.105*slam+.045*settle
  const cx=cos(pitch),syaw=sin(pitch)
  const charge=pulse(a,0,.54,.58,.89),blast=pulse(a,.55,.70,.79,1.32)
  const impact=broken?Math.exp(-b*6)*sin(b*32):0
  const breathe=sin(t*2.65)
  const dx=4*sin(t*1.28)+wind*88-drive*(bell?152:198)+24*settle+impact*36+(onTop?charge*24:0)
  const dy=8*breathe+wind*(bell?12:53)-liftOff*37+slam*38-17*settle+impact*28+(onTop?charge*26:0)
  const points=[]
  const dot=(x,y)=>points.push([x,y])
  function sprite(key,x,y,sx=1,sy=sx,angle=0,opacity=1){
   const {tex,cx,cy}=sprites[key]
   g.save();g.translate(x,y);g.rotate(angle);g.scale(sx,sy);g.globalAlpha*=sat(opacity)
   g.drawImage(tex,-cx,-cy);g.restore()
  }
  function soft(x,y,rx,ry,color,alpha=1){
   g.save();g.translate(x,y);g.scale(rx,ry);g.globalAlpha*=sat(alpha)
   const grad=g.createRadialGradient(0,0,0,0,0,1);grad.addColorStop(0,color);grad.addColorStop(1,'rgba(0,0,0,0)')
   g.fillStyle=grad;g.fillRect(-1,-1,2,2);g.restore()
  }
  function light(x,y,r,color,alpha){
   if(alpha<=0)return
   g.save();g.globalCompositeOperation='lighter'
   soft(x,y,r,r,color,alpha);g.restore()
  }
  function line(x,y,u,v,c,w,alpha=1){
   g.save();g.globalAlpha*=sat(alpha);g.strokeStyle=c;g.lineWidth=w;g.lineCap='round'
   g.beginPath();g.moveTo(x,y);g.lineTo(u,v);g.stroke();g.restore()
  }
  function ring(x,y,rad,al,col='#82eeef',aspect=.15){
   g.save();g.globalAlpha*=sat(al);g.strokeStyle=col;g.lineWidth=1.6
   g.beginPath();g.ellipse(x,y,rad,rad*aspect,0,0,tau);g.stroke();g.restore()
  }
  function beam(key,x,y,u,v,thick,dir=1){
   const foot=key==='foot',len=foot?Math.hypot(298,531):489
   const angle=atan2(v-y,u-x)-(foot?atan2(531,298*dir):0)
   const s=hypot(v-y,u-x)/len
   if(foot)sprite(key,x,y,dir*thick,s,angle)
   else sprite(key,x,y,s,thick*dir,angle)
  }
  g.save();g.clearRect(0,0,1600,900)
  if(!blank){
   g.drawImage(img.hall,0,0,1600,900)
   for(let i=0;i<44;i++){
    const q=frac(seed(i)+t*(.04+.045*seed(i+4)))
    light(seed(i+3)*1600+10*sin(t+i),780-q*700,2+seed(i+6)*5,i%3===0?'#ff9f49':'#78c7cf',sin(PI*q)*.55)
   }
   soft(807,704,705,105,'#01090d',.97);soft(803,671,546,68,'#000506',.86)
   soft(866,798,370,75,'#903c20',.24)
  }
  // Vertical reaction is transferred to the two-bone legs. The stance feet stay pinned.
  for(let i=0;i<8;i++){
   const ph=frac(t*.29+i*.375)
   const delay=(i%2)*.14+(i%4<2 ? .055:0)
   const stride=ramp(a,.435+delay,.715+delay),backStep=ramp(a,1.01+delay,1.46+delay)
   const strideLength=(bell?125:166)*(i%2 ? .8:1)
   const step=melee?-strideLength*recover*(stride-backStep):0
   const lift=(ph<.14?sin(ph/.14*PI)**2*(i<4?10:17):0)
     +(melee?recover*(59*sin(PI*stride)+44*sin(PI*backStep)):0)
   const hx=legs[i][0]-819,hy=legs[i][1]-460
   let [x,y,m,n,u,v,k,dir]=solve(legs[i],dx+(cx-1)*hx-syaw*hy,dy+syaw*hx+(cx-1)*hy,lift,step)
   if(!blank){
    soft(u,v+lift,80*k,12*k,'#080609',.88)
    let rip=frac(t*.81+seed(i))
    soft(u+4,v+lift+22,13*k,44*k,'#622e17',.6)
    ring(u,v+lift,18+rip*74,.4*(1-rip));ring(u,v+lift,13+rip*46,.5*(1-rip))
   }
   g.save()
   if(i<4)g.globalAlpha=.82
   beam('thigh',x,y,m,n,.41*k,dir)
   // The foot's painted axis is diagonal. Keep its drawn point planted by solving its angle after scaling.
   const scale=hypot(u-m,v-n)/609,thick=scale*(.93+k*.19)
   const sy=Math.sqrt(Math.max(1,hypot(u-m,v-n)**2-(298*thick)**2))/531
   sprite('foot',m,n,dir*thick,sy,atan2(v-n,u-m)-atan2(531*sy,298*dir*thick))
   if(i<4)soft(m,n,154,150,'#03202b',.39)
   g.restore();dot(m,n);dot(u,v)
   // Splash at the actual contact, staggered from front legs to rear push-off.
   const q=(a-.715-delay)/.36
   if(melee&&!stopped&&i>=4&&q>0&&q<1){
    const px=legs[i][4]-strideLength,py=legs[i][5]
    ring(px,py,24+q*146,.73*(1-q),'#a3eeff',.095)
    for(let j=0;j<19;j++){
     const horiz=cos(j*2.7)*(55+seed(j)*168),h=45+98*seed(j+9)
     const tx=px+horiz*q,ty=py-4*h*q*(1-q)
     line(tx,ty,tx+horiz*.04,ty-17*(1-2*q),'#b5e9f3',1+j%4,(1-q)*.8)
    }
   }
  }
  const ox=819+dx,oy=460+dy
  g.save();g.translate(ox,oy);g.rotate(pitch)
  const p=(x,y)=>dot(ox+cx*x-syaw*y,oy+syaw*x+cx*y)
  // Far claw is occluded by the left shoulder.
  const farSwing=melee?.41*wind+.215*drive-.16*settle:-.13*charge+.15*blast
  sprite('far',-259,-5,.725,.695,.259+.046*sin(t*2.3)+farSwing)
  sprite('torso',0,0,.655,.536)
  p(-259,-5);p(259,2)
  light(-238,-12,31,'#ff4109',.47+.24*breathe+charge*.4)
  light(-85,-10,42,'#ff3b09',.5+.23*breathe+charge*.4)
  let back=onTop?form:'shell'
  const bx=42,by=-126
  const kick=form==='hive'&&a>.55&&a<1.35&&!broken?Math.exp(-frac((a-.55)/.12)*4):0
  const bs=back==='shell'?.638:back==='hive'?.5:.474
  const bh=back==='shell'?.57:back==='hive'?.46:.43*(1+.034*sin(t*3.35)+.13*charge-.1*blast)
  function module(x,y,rot,opacity=1,s=1){sprite(back,x,y,bs*s,bh*s,rot,opacity)}
  soft(bx,by+28,287,63,'#160a06',.93)
  if(!broken||armed){
   if(back==='shell')module(5,-61,.005)
   else module(bx+kick*8,by+kick*4,.009*sin(t*2.65)+kick*.018)
  }else sprite('socket',bx,by,.48,.438)
  p(bx,by)
  if(form==='hive'&&(!broken||a>=0)){
   const nozzles=[[222,241],[403,272],[576,303],[169,427],[352,460],[526,495]]
   nozzles.forEach(([x,y],i)=>{
    let u=bx+(x-512)*bs,v=by+(y-612)*bh,q=a-.55-i*.12
    if(broken&&q<=b)return
    if(!broken)light(u,v,46,'#ff6a02',.32+.15*sin(t*4+i)+.57*charge)
    if(q>=0&&q<.84){
     if(!broken)light(u,v,100,'#ff9e2a',Math.exp(-q*14))
     const px=u-1560*q,py=v-(376-16*i)*q+640*q*q
     for(let z=1;z<12;z++){
      let s=Math.max(0,q-z*.011),e=Math.min(q,s+.011)
      line(u-1560*e,v-(376-16*i)*e+640*e*e,u-1560*s,v-(376-16*i)*s+640*s*s,'#ff8b26',17-z,.88-z*.074)
      if(z<6)line(u-1560*e,v-(376-16*i)*e+640*e*e,u-1560*s,v-(376-16*i)*s+640*s*s,'#fff5bc',8-z,.99)
      if(!s)break
     }
     light(px,py,57,'#ff8100',1)
    }
   })
  }
  if(!broken&&form==='lung'){
   for(let i=0;i<85;i++){
    const f=frac(t*.62+seed(i+100)),q=i%2?1:0
    const x=bx+(q?156:-217)*bs,y=by-(q?497:335)*bh
    const dist=f*92+Math.max(0,a-.57)*790*f
    const px=x-dist+f*44*sin(5*i+t*2),py=y-f*65+f*f*Math.max(0,a-.57)*310+f*41*cos(4*i+t)
    light(px,py,(3+seed(i+7)*8)*(1+.73*blast),'#ffe968',sin(PI*f)*(.7+.26*blast)*(1-ramp(a,1.56,2.1)))
   }
   light(115,-261,157,'#bbff44',.1+.25*charge)
  }
  const reach=melee?recover*pulse(a,.545,.716,.82,1.32):0
  const brace=onTop?charge:0
  const wx=296+(bell?163:104)*wind-(bell?375:lash?365:428)*reach+28*settle+32*brace
  const wy=104+7*sin(t*2.65+.3)-(bell?352:lash?169:hook?167:117)*wind
     -(bell?48:hook?96:lash?88:63)*reach-79*liftOff+20*settle-26*brace
  const move=.033*sin(t*2.65+.7)+.39*wind+.15*reach-.075*settle+.27*brace
  // Actuated forearm seats over the lateral socket and independently carries a replaceable wrist.
  sprite('thigh',253,-12,.309,.589,1.34)
  beam('thigh',270,32,wx-46+58*reach,wy-3,.55,1)
  soft(wx-37,wy+33,150,117,'#100504',.58)
  if(armed){
   if(!broken){
    sprite('drill',wx,wy,.656,.49,move+.015+.035*blast*sin(a*92))
    if(!state.customArm)light(wx-188,wy+80,170,'#ff440a',.12+.48*charge)
    if(!state.customArm&&blast>0)for(let i=0;i<7;i++){
     let q=frac(i*.137+a*3)
     line(wx-112-432*q,wy+182*q+i*21,wx-31-432*q,wy+182*q+i*21-37,'#ffd7ad',2,blast*(1-q)*.6)
    }
   }else sprite('stump',wx,wy,.349,.34,.12)
  }else{
   const angle=move+.093
   const gap=.291+.041*sin(t*3.5)+.46*wind+.128*brace-.393*pulse(a,.546,.685,.94,1.44)*(form==='native'?1:.26)
   sprite('upper',wx,wy,.435,.37,angle)
   sprite('lower',wx,wy,.426,.383,angle-gap)
  }
  p(wx,wy)
  g.restore()
  if(broken){
   let x=armed?ox+cx*wx-syaw*wy:ox+(back==='shell'?5:bx),y=armed?oy+syaw*wx+cx*wy:oy+(back==='shell'?-61:by)
   const f=Math.min(1,b/.9),ix=x+(armed?391:490)*f,iy=y-(armed?430:455)*f+f*f*690
   const alpha=1-ramp(b,.58,.9)
   if(alpha>0){
    if(armed)sprite('drill',ix,iy,.656*(1-.47*f),.49*(1-.47*f),move+.015-3.8*f,alpha)
    else module(ix,iy,f*3.6,alpha,1-.52*f)
    light(x,y,185,'#ffaf5e',Math.exp(-b*12))
    for(let i=0;i<37;i++){
     const h=seed(i)*tau,d=(95+seed(i+20)*300)*f
     let sx=x+d*cos(h),sy=y+d*sin(h)+285*f*f
     line(sx,sy,sx+13*cos(h),sy+14*sin(h),'#ffb765',2+i%3,alpha)
    }
   }
  }
  if(pins)for(const [x,y] of points){
   ring(x,y,9,1,'#ffdfa4',1);ring(x,y,3,1,'#fff6c6',1)
  }
  if(fade){g.fillStyle='rgba(3,13,17,'+sat(fade)+')';g.fillRect(0,0,1600,900)}
  g.restore()
 }
 return {paint,sprites}
}
root.Crab={makeRig,sources,regions,sequence,forms}
})(globalThis)

