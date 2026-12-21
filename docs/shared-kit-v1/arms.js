'use strict'
const arms={
 saw:{name:'重锯盾',move:'蓄势盾击',rect:[28,8,672,498],pivot:[588,187],size:.69,angle:-.24,wind:-.05,hit:.13,color:'#ffa646',faction:4},
 bell:{name:'液压钟槌',move:'举槌下砸',rect:[778,12,753,488],pivot:[657,176],size:.61,angle:-.23,wind:.37,hit:-.16,color:'#ffbe55',faction:1},
 hook:{name:'弯月血镰',move:'横扫回钩',rect:[10,517,733,500],pivot:[645,116],size:.65,angle:-.11,wind:-.39,hit:.47,color:'#ff463f',faction:5},
 lash:{name:'深海电须鞭',move:'蓄电甩击',rect:[757,534,779,467],pivot:[691,111],size:.71,angle:-.06,wind:-.14,hit:.38,color:'#57dfff',faction:6}
}
const armIDs=Object.keys(arms)
let armAtlas
function smoothStep(a,b,t){
 const u=Math.max(0,Math.min(1,(t-a)/(b-a)))
 return u*u*(3-2*u)
}
function drawArm(g,raw,id,host,t,sec,cut,f,seams){
 const w=arms[id], [sx,sy,width,height]=w.rect,[px,py]=w.pivot
 const start=host ? .83:.55, end=host ? .95:.72,loss=host ? .55:.38
 const age=cut?t-loss:-1, flight=Math.max(0,age)
 const clock=age>=0?loss:t
 const load=smoothStep(0,start,clock)*(1-smoothStep(start,end,clock))
 const strike=smoothStep(start,end,clock)*(1-smoothStep(end+.06,end+.52,clock))
 const recoil=id==='hook' ? .32*smoothStep(end+.1,end+.32,clock)*(1-smoothStep(end+.32,end+.7,clock)):0
 const sweep=host?0:({bell:.77,saw:.16,hook:-.12,lash:.64}[id]*load+
   {bell:.09,saw:.06,hook:.19,lash:.14}[id]*strike-recoil*.68)
 const a=w.angle+w.wind*load+w.hit*strike-recoil+sweep+.025*Math.sin(sec*2.65)-4.1*flight
 const scale=w.size*(host ? .9:1)*(1-.44*flight)
 const m=g.getTransform()
 g.save()
 g.setTransform(scale*Math.cos(a),scale*Math.sin(a),-scale*Math.sin(a),scale*Math.cos(a),m.e,m.f)
 const extend=id==='bell'?1+strike*.14:id==='saw'?1+strike*.09:1
 g.scale(extend,1)
 let offset
 if(id==='lash'){
   // Bend the free cable in short overlapping sections, leaving the cuff rigid.
   offset=x=>{
     const u=Math.max(0,(px-x-145)/(px-145))
     return u*(25+load*46+strike*70)*Math.sin(6*u-sec*6-5*strike)
   }
   for(let x=0;x<width;x+=6){
     const span=Math.min(6,width-x),y=offset(x)
     g.save();g.translate(x-px,y-py)
     g.transform(1,(offset(x+span)-y)/span,0,1,0,0)
     raw(armAtlas,sx+x,sy,span,height,0,0,span+.6,height);g.restore()
   }
   luminance(g,-582,225+offset(109),84,w.color,.35+load*.6)
 }else raw(armAtlas,sx,sy,width,height,-px,-py,width,height)
 if(seams&&f.seam)raw(sheet(f),...f.seam,-114,-72,210,165)
 const centers={saw:[-285,83],bell:[-460,222],hook:[-355,24],lash:[-134,34]}
 const [u,v]=centers[id]
 luminance(g,u,v,142,w.color,.09+.58*load+.23*strike)
 if(strike>0){
   g.save()
   g.strokeStyle=w.color;g.shadowColor=w.color;g.shadowBlur=12
   g.globalAlpha*=strike;g.lineWidth=7;g.lineCap='round'
   g.beginPath()
   if(id==='bell')g.ellipse(-480,300,196+85*strike,35+12*strike,-a,0,Math.PI*2)
   if(id==='hook')g.arc(-15,540,570,3.48,4.5)
   if(id==='saw')g.arc(-284,83,278,2.35,4.24)
   if(id==='lash'){
     g.moveTo(-584,225+offset(109))
     for(let k=1;k<=12;k++)g.lineTo(-584-19*k,225+offset(109)+k*7+32*Math.sin(k*64+Math.floor(sec*36)))
   }
   g.stroke();g.restore()
 }
 g.restore()
}
