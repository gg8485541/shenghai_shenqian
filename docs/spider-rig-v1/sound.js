(function(root){
'use strict'
const rate=44100
function cues(p){
 const ev=[[0,'knock'],[.174,'knock']]
 for(let i=1;i<=7;i++)if(i*.211+.27<p.cut)ev.push([i*.211+.27,'pulse'])
 if(Number.isFinite(p.cut))ev.push([p.cut,'cut'])
 if(Number.isFinite(p.vent))ev.push([p.vent,'vent'])
 for(const r of Spider.releases){
  if(p.cut<=r)continue
  ev.push([r,'split'])
  const end=p.vent>=r?p.vent:Infinity
  if(end>r+.25)ev.push([r+.25,'splash'])
  for(let i=0;i<15;i++){
   let k=r+.35+.074*i
   if(k<end)ev.push([k,'tick'])
  }
  if(end>r+1.8)ev.push([r+1.8,'bite'])
 }
 return ev.sort((a,b)=>a[0]-b[0])
}
function synth(type){
 const data=new Float32Array(rate*1.45|0)
 let seed=8569
 function add(start,d,a,f,z,rough,lp=.18,atk=.004){
  let noise=0,phase=0
  for(let i=0;i<d*rate;i++){
   const u=i/(d*rate)
   seed=seed*16807%2147483647
   noise+=lp*(seed/1073741824-1-noise)
   phase+=6.283185*(f+(z-f)*u)/rate
   const env=Math.min(1,i/(atk*rate))*Math.exp(-4*u)*(1-u)
   data[(start*rate|0)+i]+=a*env*((1-rough)*Math.sin(phase)+rough*noise)
  }
 }
 if(type==='knock'||type==='cut'){
  add(0,.36,.47,162,38,.26); add(0,.13,.36,1800,500,.9,.74)
  for(const h of [562,1040,2153])add(.012,.54,.064,h,h*.97,.12)
  if(type==='cut'){
   add(0,.54,.5,94,26,.12)
   add(.012,.38,.5,1800,100,.91,.63)
   add(.05,.92,.14,882,195,.22)
   add(.34,.3,.39,161,36,.61)
  }
 }else if(type==='vent'){
  add(0,.84,.61,144,18,.17,.08,.012)
  add(.015,1.14,1.25,450,56,1,.092,.079)
  add(.085,.64,.25,750,180,.91,.43,.036)
  add(.09,1.2,.068,1099,510,.21)
 }else if(type==='pulse'){
  add(0,.22,.125,135,55,.29)
 }else if(type==='split'){
  add(0,.23,.36,220,68,.26)
  for(let i=0;i<8;i++)add(i*.019,.073,.145,406+74*i,99,.49,.38)
  add(.03,.3,.36,360,166,.89,.33)
 }else if(type==='tick'){
  add(0,.03,.104,2736,916,.8,.68,.0009);add(.026,.048,.066,1720,712,.77,.6)
 }else if(type==='splash'){
  add(0,.34,.53,333,155,1,.48,.007)
  for(let i=0;i<6;i++)add(i*.017,.065,.064,370+i*130,760+i*155,.32)
 }else if(type==='bite'){
  add(0,.33,.5,135,32,.39);add(.004,.127,.51,1621,733,.86,.73)
  add(.036,.17,.19,454,219,.54)
 }
 for(let i=3319;i<data.length;i++)data[i]+=data[i-3319]*.16
 return data
}
root.BroodSound={rate,cues,synth}
})(globalThis)
