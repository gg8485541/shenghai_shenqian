(function(root){
'use strict'
const rate=44100

function cues(plan){
 const T=Sentinel.timings
 const ev=[]
 const arcBlocked=plan.arm<=T.slashHit
 const wakeEligible=!arcBlocked&&plan.jaw>T.wakeStart
 const biteBlocked=!wakeEligible||plan.jaw<=T.biteHit

 // Blood Arc windup hum
 if(plan.arm>0)ev.push([0,'charge'])
 if(Number.isFinite(plan.arm))ev.push([plan.arm,'cut'])
 if(Number.isFinite(plan.jaw))ev.push([plan.jaw,'cut'])

 if(!arcBlocked){
  ev.push([T.slashRelease,'slash'])
  ev.push([T.slashHit,'hit'])
  ev.push([T.sheatheStart,'sheathe'])
 }
 if(wakeEligible){
  ev.push([T.wakeStart,'unfold'])
  T.slits.forEach((st,i)=>{
   if(plan.jaw>st)ev.push([st,'slit'+(i+1)])
  })
  if(!biteBlocked){
   ev.push([T.lungeStart,'lunge'])
   ev.push([T.biteHit,'bite'])
  }
 }
 return ev.sort((a,b)=>a[0]-b[0])
}

function synth(type){
 const data=new Float32Array(rate*1.2|0)
 let seed=9137
 function add(start,d,a,f,z,rough,lp=.2,atk=.004){
  let noise=0,phase=0
  const n=Math.min(data.length-(start*rate|0),d*rate|0)
  for(let i=0;i<n;i++){
   const u=i/(d*rate)
   seed=seed*16807%2147483647
   noise+=lp*(seed/1073741824-1-noise)
   phase+=6.283185*(f+(z-f)*u)/rate
   const env=Math.min(1,i/(atk*rate))*Math.exp(-3.8*u)*(1-u)
   data[(start*rate|0)+i]+=a*env*((1-rough)*Math.sin(phase)+rough*noise)
  }
 }
 if(type==='charge'){
  // Electric plasma hum rising on bone blade
  add(0,.72,.26,110,245,.32,.25,.08)
  add(.05,.62,.15,620,1420,.65,.45,.04)
 }else if(type==='slash'){
  // High-pressure crimson electric arc cleave
  add(0,.34,.55,480,92,.72,.52,.005)
  add(.01,.28,.36,1950,380,.88,.68,.003)
  add(0,.38,.42,155,44,.22,.16,.004)
 }else if(type==='hit'){
  add(0,.3,.52,132,34,.35,.22,.003)
  add(.004,.16,.44,1420,460,.86,.62,.002)
 }else if(type==='sheathe'){
  // Heavy iron/bone low-guard lock thud
  add(0,.28,.44,128,42,.38,.22,.005)
  add(.02,.22,.22,680,410,.45,.38,.004)
 }else if(type==='unfold'){
  // Wet tendons tearing & bone carapace plates flipping open
  add(0,.42,.36,190,74,.68,.32,.015)
  add(.06,.34,.32,540,1180,.78,.45,.02)
  add(.12,.45,.28,96,48,.25,.18,.02)
 }else if(type==='slit1'||type==='slit2'||type==='slit3'){
  // Three escalating furnace throat-slit ignition chimes!
  const k=type==='slit1'?0:type==='slit2'?1:2
  const base=290+k*105
  add(0,.28,.34,base,base*1.28,.18,.28,.006)
  add(.008,.22,.24,base*2.1,base*2.4,.52,.44,.005)
  add(0,.18,.22,120+k*24,72,.35,.22,.004)
 }else if(type==='lunge'){
  // Snarling rapid jaw extension
  add(0,.2,.42,320,120,.82,.48,.006)
  add(.02,.18,.28,820,260,.75,.55,.004)
 }else if(type==='bite'){
  // Violent ivory fang crunch!
  add(0,.32,.62,148,30,.42,.24,.002)
  add(.003,.14,.58,2150,620,.88,.72,.001)
  add(.028,.22,.32,520,185,.6,.45,.003)
 }else if(type==='cut'){
  // Heavy metallic + sinew limb severing crunch
  add(0,.48,.58,108,28,.22,.16,.003)
  add(.01,.36,.52,1900,140,.9,.65,.002)
  add(.04,.65,.18,760,210,.28,.32,.004)
  add(.24,.28,.35,168,42,.58,.28,.006)
 }
 // Short cathedral hall echo
 for(let i=3180;i<data.length;i++)data[i]+=data[i-3180]*.17
 return data
}

root.SentinelSound={rate,cues,synth}
})(globalThis)
