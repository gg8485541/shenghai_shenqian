'use strict'
function score(s){
 const samples=new Float32Array(44100*14)
 let seed=42
 function tone(start,f,d,v,noise=0,bend=0){
  let n=0
  for(let i=0,j=Math.round(start*44100);i<d*44100&&j<samples.length;i++,j++){
   seed=(Math.imul(seed,1664525)+1013904223)>>>0
   n=.78*n+.22*(seed/2147483648-1)
   const t=i/44100
   samples[j]+=Math.min(1,t*220)*v*Math.exp(-4*t/d)*(Math.sin(Math.PI*2*t*(f+bend*t/d))+noise*n)
  }
 }
 tone(.38,88,.64,.31,1,-40)
 for(const {u,id,value} of s.log){
  const t=u/100
  if(id==='grab'||id==='warn'){
   for(let i=0;i<3;i++){
    const at=u+i*(id==='grab'?66:46)
    if(s.cut<=at||s.stop<=at||s.dead<=at)break
    const hz=(id==='grab'?220:330)*[1,1.25,1.5][i]
    tone(at/100,hz,.81,.135);tone(at/100,hz*2.012,.53,.066)
   }
  }else if(id==='cut'||id==='pump'||id==='stun'){
   tone(t,178,.64,.28,1.9,-100);tone(t,913,.61,.115,.5,-200)
  }else if(id==='fuse'){
   tone(t,98,1.45,.37,1,-45);tone(t+.1,196,1.27,.16,.6,153)
   if(!(s.cut<=823||s.dead<=823))tone(t+1.22,440,.89,.19,.7)
  }else{
   tone(t,value?87:137,.7,.29,1.95,-45);tone(t,51,.92,.2)
  }
 }
 return samples
}
if(typeof module!=='undefined')module.exports=score
