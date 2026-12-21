'use strict'
const traitNames=['无特性','棘壳反震 Ⅲ','肉芽再生 Ⅲ']
const variants=[]
for(let faction=1;faction<=6;faction++){
 for(const [id,item] of organs.entries())for(const port of item.ports){
   const host=sockets[port].host
   for(const arm of host===2?['paw']:armIDs)for(let trait=0;trait<3;trait++){
     variants.push({host,faction,id,port,arm,trait,num:variants.length+1})
   }
 }
}
let traits,current,action='demo',time=0,paused=false
const colors=['#b2c5ca','#ffe1a0','#ff7480']
function eventAt(item,mode,t,blocked){
 const cut=mode==='break'||(mode==='demo'&&item.trait===2)
 const age=cut?t-1.04:-1
 const reflect=mode==='demo'&&item.trait===1
 const hit=reflect?t-1.45:-1
 const progress=blocked?0:sat((age-.24)/2.65)
 const shell=age<0?100:item.trait===2&&progress===1?35:0
 const pulse=reflect?smoothStep(.68,1.45,t)*(1-smoothStep(1.51,1.94,t)):0
 const title=mode==='cast'?organs[item.id].skill:
   age<0?(cut?'破拆预告':reflect?'棘壳待击':'普通受击'):
   item.trait!==2?'断口暴露':age<.24?'器官脱落':blocked?'再生暂停':shell?'甲壳恢复 35%':'肉芽搏动'
 return {age,hit,progress,pulse,shell,cut,blocked,title:hit>=0?'反震 · 10 点':title}
}
function mixLayers(item,t,e,mode){
 const {host,faction,arm,port,trait}=item,f=factions[faction],h=hosts[host]
 const layers={seam:true,charge:e.pulse,particles:false}
 function spikes(x,y,size,angle,single=false){
   const pop=1+e.pulse*.34
   ctx.save();ctx.translate(x,y);ctx.rotate(angle)
   ctx.scale(size/630,size*pop/630)
   if(single)ctx.drawImage(traits,775,0,337,622,-169,-542,337,622)
   else ctx.drawImage(traits,0,0,633,622,-316,-512,633,622)
   luminance(ctx,0,-181,251,'#ffb85e',.13+.53*e.pulse)
   if(e.hit>=0&&e.hit<.44){
     const k=e.hit/.44
     for(let n=-2;n<=2;n++){
       const x=sin(n*.55),y=-cos(n*.55)
       stroke(ctx,x*(190+k*440),y*(190+k*440),x*(290+k*605),y*(290+k*605),'#ffecc4',1-k,10)
     }
   }
   ctx.restore()
 }
 return {arm,spikes,
   weapon(key,raw){
     if(key!=='blade'&&key!=='drill')return false
     drawArm(ctx,raw,arm,host,mode==='cast'&&!host?t-.83:-1,t,false,f,true)
     return true
   },
   decorate(key){
     const thorn=trait===1&&e.shell>0
     if(key==='torso'){
       // The wing occupies the back socket and the eye needs clear space above its stalk.
       if(port===0){
         attachment(ctx,f,'cap',[325,28,284,290,.2],t,layers)
         if(thorn)spikes(-223,-68,288,-.65)
       }else if(port!==1){
         const [x,y,w,height,r]=f.mounts?.[host]||h.crest
         const k=host===1 ? .74:.93
         attachment(ctx,f,'crest',[x+(host===1?30:0),y,w*k,height*k,r],t,layers)
         if(thorn&&host===2)spikes(212,-90,225,.85)
       }
     }
     if(key===h.capBone&&host!==0&&(host!==2||ctx.globalAlpha>.99)){
       attachment(ctx,f,'cap',port===1?[78,119,209,231,-.2]:h.cap,t,layers)
       if(thorn){
         if(host===1)spikes(117,104,293,1.37)
         else spikes(83,25,174,1.07,true)
       }
     }
     if(thorn&&key==='far')spikes(-254,-91,177,-.27,true)
   },
   wound(age){
     if(age<0||trait!==2)return
     // Keep the bud oriented toward the viewer, regardless of the socket angle.
     ctx.save()
     const m=ctx.getTransform()
     ctx.rotate(-Math.atan2(m.b,m.a))
     const size=[302,270,253,295][port]
     const beat=sin(12*age)**8
     const amount=smoothStep(.13,.58,age)*(1-smoothStep(.88,1,e.progress))
     const mature=smoothStep(.24,.55,e.progress)
     const s=size*(.66+.4*e.progress+.08*beat)*amount
     ctx.translate(0,port===0?-26:0)
     if(s>0){
       ctx.save();ctx.globalAlpha*=1-mature
       ctx.drawImage(traits,12,736,602,428,-s*.5,-s*.52,s,s*.71);ctx.restore()
       ctx.save();ctx.globalAlpha*=mature
       ctx.drawImage(traits,627,630,625,623,-s/2,-s*.55,s,s);ctx.restore()
       luminance(ctx,0,0,s*.82,e.blocked?'#ff8527':'#ff193e',.21+.34*beat)
       arc(ctx,0,0,s*.62,s*.62,e.blocked?'#ffac4f':'#ff4266',.7,4)
     }
     if(e.shell>0){
       const k=sat((age-2.89)/.76)
       arc(ctx,0,0,size*(.52+k),size*(.52+k),'#97ffd6',1-k,6)
       luminance(ctx,0,0,size,'#88ffd9',.45*(1-k))
     }
     ctx.restore()
   }}
}
function paintMix(item,t,mode,blocked=false){
 const e=eventAt(item,mode,t,blocked)
 rig(item.id,item.port,t,e.cut?'cut':mode==='cast'?'cast':'idle',mixLayers(item,t,e,mode))
 return e
}

