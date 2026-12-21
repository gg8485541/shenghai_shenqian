'use strict'
// Fixed 60 Hz simulation. Each slot owns its timer, cast and one detachable part.
function makeSquad(seed){
 let r=seed
 function rand(n){r=(Math.imul(1664525,r)+1013904223)>>>0;return Math.floor(r*n/4294967296)}
 const take=pool=>pool.splice(rand(pool.length),1)[0]
 const fs=[1,2,3,4,5,6],weapons=['saw','bell','hook']
 const support=take([1,3,4]),rear=['gun','toxin']
 const regen=2+rand(3),thorn=rand(2)
 const units=['guard','fighter',take(rear),take(rear),'support'].map((role,i)=>{
   const id=role==='support'?support:role==='toxin'?2:-1
   const host=role==='guard'?0:role==='toxin'?2:1
   const port=id===1?1:host===2?2:3
   const arm=host===2?'paw':i<2?take(weapons):role==='gun'?'lash':take(weapons)
   const trait=i===regen?2:i===thorn?1:0
   const max=[232,198,168,168,155][i]
   return {role,id,port,host,arm,trait,faction:take(fs),i,slot:['F1','F2','B1','B2','B3'][i],
     max,hp:max,shell:100,cut:-1,cast:0,due:[30,66,83,96,108][i],light:195+i*40,
     skill:id>=0?organs[id].skill:arms[arm].move,part:id>=0?organs[id].name:arms[arm].name,
     wind:96+rand(7)*6,period:390+rand(6)*18,
     release:-999,flash:-999,rebound:-999,jab:-999,dead:-999}
 })
 return {seed,units,t:0,hp:240,lock:0,shoot:0,blade:0,next:0,last:-999,hit:-999,fx:[],result:'',log:'',until:0,interrupts:0}
}
const guarded=b=>b.units[0].hp>0&&b.units[0].shell>0
const charging=b=>b.units.filter(u=>u.hp&&u.cast)
function note(b,text){b.log=text;b.until=b.t+99}
function effect(b,kind,from,to,life,value=0){b.fx.push({kind,from,to,birth:b.t,life,value})}
function hurt(b,d){
 b.hp=Math.max(0,b.hp-d);b.hit=b.t;effect(b,'number',-1,-1,40,-d)
 if(!b.hp)b.result='造躯师倒下'
}
function command(b,cut){
 const u=b.units[b.lock]
 if(b.result||!u.hp||b.t<(cut?b.blade:b.shoot)||cut&&u.cut>=0)return false
 if(cut){
   b.blade=b.t+264;u.cut=b.t;u.shell=0
   if(u.cast)b.interrupts++
   note(b,u.slot+'  '+u.part+(u.cast?' · 打断 '+u.skill:' · 已拆除'))
   u.cast=0
 }else b.shoot=b.t+28
 b.last=b.t;u.flash=b.t
 effect(b,cut?'cut':'shot',-1,u.i,cut?17:10)
 const hit=cut?22:Math.round(22*(u.i>=2&&guarded(b) ? .7 : 1))
 u.hp=Math.max(0,u.hp-hit)
 effect(b,'number',u.i,u.i,34,-hit)
 if(!u.hp){
   u.dead=b.t;u.cast=0
   const next=b.units.find(x=>x.hp)
   if(next)b.lock=next.i
   else b.result='清场完成'
 }
 if(!cut&&u.trait===1&&u.shell&&b.t-u.rebound>=50){
   u.rebound=b.t;effect(b,'reflect',u.i,-1,18);hurt(b,10)
 }
 return true
}
function step(b,auto=false,fire=false){
 if(b.result)return
 b.t++
 b.fx=b.fx.filter(f=>b.t-f.birth<f.life)
 if(auto){
   const danger=charging(b).sort((x,y)=>x.cast-y.cast)[0]
   if(danger&&danger.cast-b.t<=34&&b.t>=b.blade){
     b.lock=danger.i;command(b,true)
   }else if(b.t>=24&&b.t>=b.shoot){
     const pick=b.units.find(u=>u.hp&&u.cut>=0)||b.units.find(u=>u.hp&&u.trait!==1)||b.units.find(u=>u.hp)
     b.lock=pick.i;command(b,false)
   }
 }else if(fire)command(b,false)
 if(b.result)return
 // Previously launched attacks are independent of their source's current state.
 for(const f of b.fx)if(f.kind==='bolt'&&b.t===f.birth+f.life-1){
   hurt(b,f.value);if(b.result)return
 }
 for(const u of b.units){
   if(!u.hp)continue
   if(u.trait===2&&u.cut>=0&&b.t-u.cut===234)u.shell=35
   if(u.cast&&b.t>=u.cast){
     u.release=b.t;u.cast=0;u.due=b.t+u.period
     if(u.id===3){
       const ally=b.units.filter(x=>x.hp).sort((x,y)=>x.hp/x.max-y.hp/y.max)[0]
       const gain=Math.min(36,ally.max-ally.hp);ally.hp+=gain
       effect(b,'heal',u.i,ally.i,42);effect(b,'number',ally.i,ally.i,43,gain)
     }else effect(b,'bolt',u.i,-1,22,[19,17,14,14,13][u.i])
   }
   if(!u.cast&&b.t>=u.light&&b.t-u.release>=60&&b.t-u.cut>=44){
     u.light=b.t+285+u.i*12;u.jab=b.t;effect(b,'bolt',u.i,-1,23,u.cut<0?5:3)
   }
 }
 const waiting=b.units.filter(u=>u.hp&&u.cut<0&&!u.cast&&u.due<=b.t).sort((x,y)=>x.due-y.due)[0]
 if(waiting&&b.t>=b.next&&charging(b).length<2){
   waiting.cast=b.t+waiting.wind;b.next=b.t+48
 }
}
