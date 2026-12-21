'use strict'
const $=id=>document.getElementById(id),canvas=document.querySelector('canvas'),g=canvas.getContext('2d')
const organs=[
 {name:'骨膜腐翼',skill:'展翼扑风',color:'#f19ba0',ports:[0],rect:[15,0,495,472],pivot:[56,415]},
 {name:'肩眼神经束',skill:'凝视锁定',color:'#ff923c',ports:[1],rect:[1080,4,414,466],pivot:[206,433]},
 {name:'毒囊',skill:'双管喷毒',color:'#dbed54',ports:[2,3],rect:[12,505,489,465],pivot:[260,411]},
 {name:'修复腺',skill:'绽放修复',color:'#70f5cf',ports:[2,3],rect:[515,488,505,487],pivot:[238,435]},
 {name:'发条调律钟芯',skill:'三重共振',color:'#ffca6f',ports:[3,2],rect:[1060,476,449,519],pivot:[226,471]}
]
const sockets=[
 {name:'巨蟹背槽',key:'socket',host:0,s:1,rot:0},
 {name:'哨兵肩环',key:'shoulder_stump',host:1,s:.55,rot:.24},
 {name:'猎犬颈环',key:'neck_stump',host:2,s:.60,rot:-.97},
 {name:'哨兵颈环',key:'head',host:1,s:.46,rot:-.29}
]
const state={id:-1,port:0,mode:'cast',sec:0,paused:false}
const {sin,cos,PI}=Math
const sat=x=>Math.max(0,Math.min(1,x))
let art
function txt(t,x,y,size,color,align='center',font='Microsoft YaHei'){
 g.font=size+'px '+font;g.textAlign=align;g.fillStyle=color;g.fillText(t,x,y)
}
function arc(c,x,y,rx,ry,color,alpha,w=3){
 c.save();c.globalAlpha*=sat(alpha);c.strokeStyle=color;c.lineWidth=w
 c.beginPath();c.ellipse(x,y,rx,ry,0,0,2*PI);c.stroke();c.restore()
}
function stroke(c,x,y,u,v,color,alpha,w){
 c.save();c.globalAlpha*=sat(alpha);c.strokeStyle=color;c.lineWidth=w;c.lineCap='round'
 c.beginPath();c.moveTo(x,y);c.lineTo(u,v);c.stroke();c.restore()
}
function sprite(c,id){
 const {rect,pivot:[x,y]}=organs[id]
 c.drawImage(art,...rect,-x,-y,rect[2],rect[3])
}
function wings(c,t,charge,hit){
 const flap=.12*sin(3*t)+.36*charge-.59*hit
 c.drawImage(art,515,183,504,254,-252,-176,504,254)
 for(const side of [-1,1]){
   c.save();c.translate(side*102,-117);c.scale(side,1)
   c.rotate(.39-flap+.045*side)
   c.scale(.88+.15*hit,.75+.12*charge)
   sprite(c,0);c.restore()
 }
}
function organ(c,id,t,mode){
 const item=organs[id],col=item.color
 const age=mode==='cut'?t-1.04:-1
 const power=mode==='idle'?0:smoothStep(.32,1.38,t)*(1-smoothStep(1.4,id===0?1.53:1.69,t))
 const q=mode==='cast'?t-1.4:-1
 const hit=smoothStep(0,.14,q)*(1-smoothStep(.16,.58,q))
 if(age>=1)return
 c.save()
 if(age>=0){
   c.translate(470*age,-410*age+780*age*age);c.rotate(4*age)
   c.globalAlpha*=1-smoothStep(.5,1,age)
 }else if(id===1)c.rotate(.095*sin(t*2.7)-.18*power+.16*hit)
 else if(id===4)c.rotate((.02+power*.05)*sin(t*26)+hit*.12*sin(t*38))
 else if(id)c.scale(1+.085*power+hit*.12,1+.027*sin(t*3)+power*.13-.13*hit)
 if(id===0)wings(c,t,power,hit+.52*smoothStep(.68,.88,q)*(1-smoothStep(.88,1.25,q))-.46*sin(PI*sat((q-.39)/.37)))
 else sprite(c,id)
 const [x,y]=[[0,-100],[-150,-326],[25,-189],[22,-258],[0,-189]][id]
 luminance(c,x,y,id===1?92:150,col,.12+.08*sin(t*4)+power*.69+hit*.56)
 if(id===1&&power>0){
   arc(c,x,y,78+(1-power)*210,78+(1-power)*210,col,power,5)
   for(const dir of [-1,1]){
     stroke(c,x+dir*90,y,x+dir*150,y,col,power,5)
     stroke(c,x,y+dir*90,x,y+dir*150,col,power,5)
   }
 }
 if(q>=0&&q<2.4){
   if(id===0){
     for(let i=0;i<26;i++){
       const r=sat((q-.018*i)/.66),u=-185-i*12-590*r,v=-218+i*12+160*r
       stroke(c,u,v,u+125,v-19,col,sin(PI*r)*.83,2+i%4)
     }
   }else if(id===1){
     const a=1-smoothStep(.28,.74,q)
     stroke(c,x,y,x-1660,y+976,col,a,21);stroke(c,x,y,x-1660,y+976,'#fffaca',a,6)
     arc(c,x,y,57+q*195,57+q*195,col,a,5)
   }else if(id===2){
     // Both jets start at the painted openings. Compensate for the neck tilt.
     const m=c.getTransform(),angle=Math.atan2(m.b,m.a)
     for(let i=0;i<76;i++){
       const r=sat((q-i*.009)/1.03),v=i%2? -168:-278
       const travel=-1280*r,fall=630*r*r+sin(i*6.7)*110*r
       const dx=-204+travel*cos(angle)+fall*sin(angle)
       const dy=v-travel*sin(angle)+fall*cos(angle)
       luminance(c,dx,dy,19+i%7,col,(1-r)*.98)
       stroke(c,dx,dy,dx+16,dy+20-28*r,col,(1-r)*.83,8)
     }
   }else if(id===3){
     for(let i=0;i<36;i++){
       const r=sat((q-i*.023)/1.31)
       luminance(c,x+sin(i*9)*r*610,y+r*665+cos(i*6.5)*345*r,16+i%19,col,sin(PI*r)*.97)
     }
     luminance(c,125,60,465,col,.4*sin(q/2.4*PI))
     for(let j=0;j<3;j++){
       const f=sat((q-j*.32)/1.42)
       arc(c,20,490-650*f,500*sin(PI*f),116*sin(PI*f),col,.81*sin(PI*f),6)
     }
   }else for(let i=0;i<3;i++){
     const r=sat((q-i*.39)/1.26)
     if(r>0)arc(c,x,y,50+r*1410,50+r*1410,col,(1-r)*.95,13-7*r)
   }
 }
 c.restore()
}
function rig(id,port,t,mode,overlay=null){
 const mount=sockets[port],host=hosts[mount.host]
 const raw=ctx.drawImage.bind(ctx)
 ctx.setTransform(1,0,0,1,...origin)
 ctx.clearRect(-origin[0],-origin[1],buffer.width,buffer.height)
 const cut=mode==='cut'?t-1.04:-1
 ctx.drawImage=function(img,...args){
   const key=host.keys.get(img)
   if(key?.startsWith('diver_'))return
   if(overlay&&overlay.weapon(key,raw))return
   const wingMount=overlay&&port===0&&key==='shell'
   if(key!==mount.key&&!wingMount){
     raw(img,...args)
     if(overlay&&key)overlay.decorate(key)
     return
   }
   if(wingMount){
     const seat=host.rig.sprites.socket
     ctx.translate(58,-110);ctx.scale(.75,.77)
     raw(seat.tex,-seat.cx,-seat.cy)
   }else if(port!==3)raw(img,...args)
   else{
     const neck=hosts[2].rig.sprites.neck_stump
     raw(neck.bitmap,-neck.x,-neck.y)
   }
   const m=ctx.getTransform(),r=Math.atan2(m.b,m.a)+mount.rot,z=mount.s
   ctx.save()
   ctx.setTransform(z*cos(r),z*sin(r),-z*sin(r),z*cos(r),m.e,m.f)
   if(port===2)ctx.translate(0,-52)
   if(port===3)ctx.translate(-44,-48)
   if(cut>=0&&cut<.54){
     luminance(ctx,0,0,200,'#ff7744',Math.exp(-cut*10))
     for(let k=0;k<25;k++){
       const x=cos(k*7)*cut*540,y=sin(k*7)*cut*460+cut*cut*360
       stroke(ctx,x,y,x*1.13,y*1.13,'#ffab56',1-cut/.54,5)
     }
   }
   organ(ctx,id,t,mode)
   if(overlay)overlay.wound(cut)
   ctx.restore()
 }
 // Request the empty socket after the host's original severance animation has ended.
 const clock=mode==='idle'?-130+60*sin(t/60):t-130
 try{
   if(port===0)host.rig.paint(ctx,t,{form:overlay?'drill':'native',weapon:overlay?.arm,customArm:!!overlay,breakAt:overlay?-1:10,blank:true,attack:mode==='cast'?t-.83:-1})
   else host.rig.paint(ctx,clock,{arm:Infinity,jaw:port===3?Infinity:clock-15},{blank:true,replaceHead:port===3,customArm:!!overlay})
 }finally{delete ctx.drawImage}
}

