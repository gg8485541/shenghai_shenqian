(function(root){
'use strict'
const rate=44100

function cues(plan){
 const T=Hound.timings
 const ev=[]
 const launched=plan.jaw>T.launchStart
 const midAirCrash=plan.jaw>T.launchStart&&plan.jaw<=T.biteHit
 const biteBlocked=plan.jaw<=T.biteHit

 // Phase 1: Savage rearing roar + massive claw cleave + hit!
 ev.push([0,'roar'])
 ev.push([T.clawStrike,'slash'])
 ev.push([T.clawHit,'clawhit'])

 // Phase 2: Low crouch scrape + 3 throat slits
 if(plan.jaw>T.clawRecover)ev.push([T.clawRecover,'crouch'])
 T.slits.forEach((st,i)=>{
  if(plan.jaw>st)ev.push([st,'slit'+(i+1)])
 })
 if(Number.isFinite(plan.jaw))ev.push([plan.jaw,'cut'])

 // Phase 3: Explosive pounce -> clamp & violent thrash tear -> landing
 if(launched){
  ev.push([T.launchStart,'launch'])
  if(midAirCrash){
   ev.push([plan.jaw+.16,'crash'])
  }else if(!biteBlocked){
   ev.push([T.biteHit,'bite'])
   ev.push([T.biteHit+.18,'thrash'])
   ev.push([T.landBack,'land'])
  }
 }else if(Number.isFinite(plan.jaw)){
  // Phase 4: Jawless berserk double-claw frenzy!
  const fs=plan.jaw+1.05
  ev.push([fs+.38,'slash'])
  ev.push([fs+.88,'slash'])
  ev.push([fs+.96,'clawhit'])
 }
 return ev.sort((a,b)=>a[0]-b[0])
}

function synth(type){
 const data=new Float32Array(rate*1.2|0)
 let seed=7321
 function add(start,d,a,f,z,rough,lp=.2,atk=.004){
  let noise=0,phase=0
  const n=Math.min(data.length-(start*rate|0),d*rate|0)
  for(let i=0;i<n;i++){
   const u=i/(d*rate)
   seed=seed*16807%2147483647
   noise+=lp*(seed/1073741824-1-noise)
   phase+=6.283185*(f+(z-f)*u)/rate
   const env=Math.min(1,i/(atk*rate))*Math.exp(-3.4*u)*(1-u)
   data[(start*rate|0)+i]+=a*env*((1-rough)*Math.sin(phase)+rough*noise)
  }
 }
 if(type==='roar'){
  // Ferocious low beast snarl as it rears up to strike
  add(0,.46,.38,118,74,.62,.28,.025)
  add(.03,.38,.26,310,175,.82,.42,.02)
 }else if(type==='slash'){
  // Heavy rending air-whip of giant metallic-ivory claws!
  add(0,.28,.54,680,145,.82,.56,.004)
  add(.01,.24,.44,2100,480,.92,.72,.003)
  add(0,.24,.36,165,58,.38,.22,.004)
 }else if(type==='clawhit'){
  // Deep metal-rending claw impact + spark rip
  add(0,.32,.62,148,34,.42,.24,.002)
  add(.004,.22,.56,1880,520,.90,.68,.001)
  add(.03,.20,.30,720,240,.75,.52,.003)
 }else if(type==='crouch'){
  // Low guttural canine growl + claws scraping iron floor
  add(0,.42,.30,86,58,.58,.24,.025)
  add(.04,.28,.28,1280,460,.90,.58,.01)
 }else if(type==='slit1'||type==='slit2'||type==='slit3'){
  // Three escalating furnace throat-slit ignition chimes
  const k=type==='slit1'?0:type==='slit2'?1:2
  const base=290+k*105
  add(0,.28,.36,base,base*1.28,.18,.28,.006)
  add(.008,.22,.26,base*2.1,base*2.4,.52,.44,.005)
  add(0,.18,.24,120+k*24,72,.35,.22,.004)
 }else if(type==='launch'){
  // Explosive quadrupedal water explosion + predatory lunge howl
  add(0,.30,.52,195,64,.78,.44,.004)
  add(.01,.32,.38,1620,340,.94,.66,.003)
  add(.03,.28,.36,460,150,.82,.50,.006)
 }else if(type==='bite'){
  // Brutal bone-crushing ivory fang clamp!
  add(0,.38,.70,136,24,.44,.22,.001)
  add(.002,.18,.64,2450,580,.90,.76,.001)
  add(.02,.28,.40,520,165,.66,.46,.002)
 }else if(type==='thrash'){
  // Violent tearing & wrenching flesh/armor rip during head-shake!
  add(0,.34,.52,210,72,.78,.46,.006)
  add(.01,.28,.48,1750,380,.92,.68,.004)
  add(.10,.26,.42,320,95,.84,.54,.005)
 }else if(type==='land'){
  add(0,.24,.40,112,40,.58,.28,.004)
  add(.01,.26,.32,1380,380,.92,.60,.004)
 }else if(type==='crash'){
  add(0,.42,.62,92,24,.50,.22,.003)
  add(.01,.46,.46,1720,260,.96,.66,.004)
 }else if(type==='cut'){
  add(0,.48,.60,108,28,.22,.16,.003)
  add(.01,.36,.54,1900,140,.90,.65,.002)
  add(.04,.65,.18,760,210,.28,.32,.004)
  add(.24,.28,.35,168,42,.58,.28,.006)
 }
 // Cathedral hall echo
 for(let i=3180;i<data.length;i++)data[i]+=data[i-3180]*.17
 return data
}

root.HoundSound={rate,cues,synth}
})(globalThis)
