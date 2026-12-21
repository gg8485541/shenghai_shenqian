'use strict'
const seats=[
 [649,769,.332,422],[1190,769,.334,422],
 [562,388,.29,73],[982,388,.29,73],[1390,388,.285,73]
]
let battle,auto=false,playing=false,speed=1,held=false
const gold='#ffcd82',sea='#83efe6',red='#ff825e'
const sec=n=>(n/60).toFixed(1)
function box(x,y,w,h,color){g.fillStyle=color;g.fillRect(x,y,w,h)}
function text(t,x,y,size=18,color='#ebeddf',align='left'){txt(t,x,y,size,color,align)}
function bar(x,y,w,h,k,c){
 box(x,y,w,h,'#283338');box(x,y,w*sat(k),h,c)
}
function ground(x,y,w,r,color){
 g.save();g.translate(x,y);g.scale(w,r)
 const l=g.createRadialGradient(0,0,0,0,0,1)
 l.addColorStop(0,color);l.addColorStop(1,'#02080a00');g.fillStyle=l;g.fillRect(-1,-1,2,2);g.restore()
}
function unitArt(b,u){
 const [x,y,s]=seats[u.i],h=hosts[u.host],now=b.t/60
 const since=(b.t-u.release)/60,broken=u.cut>=0,age=(b.t-u.cut)/60
 const delay=u.id>=0?1.4:u.host===0?1.42:1.65
 const near=u.cast?(u.cast-b.t)/60:Infinity
 const mode=broken?'cut':near<=delay||since<1.57?'strike':'idle'
 const t=broken?age+(u.id>=0?1.04:u.host===0?1.08:1.25):mode==='idle'?now+u.i:delay+(u.cast?-near:since)
 if(u.id>=0){
   const phase=broken?'cut':mode==='strike'?'cast':'idle'
   const e=eventAt(u,broken?'break':phase,t,false)
   e.progress=sat((age-.25)/3.65)
   if(!broken)e.progress=0
   e.shell=u.shell
   rig(u.id,u.port,t,phase,mixLayers(u,t,e,phase))
 }else{
   const layers={crest:true,cap:true,seam:true,particles:true}
   if(u.trait===1&&u.shell){
     const hit=(b.t-u.rebound)/60
     const {spikes}=mixLayers(u,t,{hit,pulse:1-sat(hit/.45)},mode)
     layers.afterCap=()=>u.host?spikes(117,104,280,1.37):spikes(386,-39,313,.94)
   }
   renderRig(u.host,u.faction,t,mode,u.arm,layers,false)
 }
 const jab=sat((b.t-u.jab)/22),flash=sat((b.t-u.flash)/13)
 const xx=x-30*sin(jab*PI)+14*sin(flash*PI)
 const size=u.host===0?207:138,ring=u.i===b.lock
 ground(x,y,size*1.22,35,'#000c')
 if(u.id>=0)arc(g,x,y,size*.78,15,'#ae91ef',.65,2)
 if(ring){
   arc(g,x,y,size,24,gold,.86,3)
   arc(g,x,y,size-7,20,gold,.34,2)
 }
 const dx=xx-(origin[0]+h.center)*s,dy=y-(origin[1]+h.floor)*s
 g.drawImage(buffer,dx,dy,s*buffer.width,s*buffer.height)
 if(u.cast){
   const p=1-(u.cast-b.t)/u.wind
   const at=u.id>=0?[x-(u.host===2?81:0),y-159]:[x-29,y-63]
   luminance(g,...at,58,red,.17+p*.48)
   g.save();g.strokeStyle=red;g.lineWidth=4;g.beginPath()
   g.arc(...at,37,-PI/2,-PI/2+PI*2*p);g.stroke();g.restore()
 }
 if(flash<1)luminance(g,x-30,y-105,96,gold,(1-flash)*.78)
 if(u.trait===1&&u.shell){
   const q=sat((b.t-u.rebound)/24)
   arc(g,x+80,y-111,33+80*q,33+80*q,gold,1-q,3)
 }
}
function tag(b,u){
 const [x,y,,top]=seats[u.i],w=278,a=x-w/2,sel=b.lock===u.i
 const f=factions[u.faction],k=u.cast?(u.cast-b.t)/u.wind:0
 box(a-2,top-2,w+4,57,sel?'#b68b4c':'#304147')
 box(a,top,w,53,u.cast?'#482017':'#081319')
 box(a,top,4,53,f.color)
 text(u.slot,a+12,top+23,17,sel?gold:sea)
 const name=u.cut>=0?(u.trait===2&&!u.shell?'再生 '+sec(u.cut+234-b.t)+' s':'已拆 · '+u.part):f.name+' · '+hosts[u.host].name
 text(u.cast?'！'+u.skill:name,a+50,top+23,18,u.cast?'#ffbd90':f.color)
 text(u.cast?sec(u.cast-b.t)+' s':u.hp+'/'+u.max,a+w-9,top+22,16,'#e0e7e2','right')
 bar(a+11,top+30,w-22,7,u.hp/u.max,'#d76858')
 bar(a+11,top+41,w-22,5,u.shell/100,'#75c5ce')
 for(let i=1;i<5;i++)box(a+11+(w-22)*i/5,top+41,2,5,'#0b1a21')
 if(u.cast){
   bar(a,top+48,w,6,1-k,'#ff9464')
 }
}
function point(i){return i===-1?[203,547]:[seats[i][0],seats[i][1]-100]}
function effects(b){
 for(const f of b.fx){
   const k=(b.t-f.birth)/f.life,[x,y]=point(f.from),[u,v]=point(f.to)
   if(f.kind==='number'){
     text((f.value>0?'+':'')+f.value,u+52,v-24-k*85,27,f.value>=0?sea:'#fff0c1','center');continue
   }
   const source=b.units[f.from]
   const tint=source&&(organs[source.id]||arms[source.arm]).color
   const color={cut:gold,shot:sea,bolt:f.value>6?tint:'#f79f79',heal:'#77ffb3',reflect:gold}[f.kind]
   if(f.kind==='cut'||f.kind==='shot'||f.kind==='heal'){
     stroke(g,x,y,u,v,color,(1-k)*.87,f.kind==='cut'?9:3)
     luminance(g,u,v,85,color,1-k)
   }else{
     const at=r=>[x+(u-x)*r,y+(v-y)*r-86*sin(PI*r)]
     stroke(g,...at(Math.max(0,k-.112)),...at(k),color,.78,f.value>6?7:4)
     luminance(g,...at(k),28,color,.92)
   }
 }
}
function draw(b){
 g.drawImage(hall,0,0,1600,900)
 box(0,0,1600,900,'#03090d4a')
 const hero=hosts[1].rig.sprites[b.t-b.last<16?'diver_action':'diver_guard']
 ground(219,681,180,36,'#000e')
 const stun=sat((b.t-b.hit)/18)
 g.save();g.translate(160-29*sin(PI*stun),680);g.scale(.345,.35+.004*sin(b.t*.044))
 g.drawImage(hero.bitmap,-hero.x,-hero.y);g.restore()
 if(stun<1)luminance(g,202,549,140,red,(1-stun)*.82)
 for(const i of [2,3,4,0,1]){
   const u=b.units[i]
   if(u.hp)unitArt(b,u)
   else if(b.t-u.dead<25){
     g.save();const q=(b.t-u.dead)/25;g.globalAlpha=1-q;g.translate(0,90*q*q);unitArt(b,u);g.restore()
   }
 }
 effects(b)
 for(const u of b.units)if(u.hp)tag(b,u)
 box(0,0,1600,63,'#051013ef')
 text('圣 骸 深 潜',34,41,25,gold)
 text('Ⅴ    /    五席遭遇战',226,40,21,'#d2e2e0')
 text('高危蓄力  '+charging(b).length+' / 2',733,40,19,charging(b).length?red:sea)
 text(guarded(b)?'护卫在场   ·   后排减伤 30%':'后排已暴露',954,40,19,guarded(b)?sea:gold)
 text('种子  '+b.seed+'     /     '+sec(b.t)+' s',1568,40,18,'#b7c8ca','right')
 box(32,100,300,197,'#061218e8')
 box(32,100,4,197,'#bc9858')
 text('造躯师',53,136,23,gold);text(b.hp+' / 240',309,136,18,'#ebebe4','right')
 bar(54,151,255,10,b.hp/240,sea)
 text('后排       3    4    5',55,198,18,'#b5cbcc')
 text('前排       1    2',55,234,18,'#b5cbcc')
 text('紫环 · 嫁接体',55,274,16,'#c6acf5')
 text('打断  '+b.interrupts,308,274,17,gold,'right')
 const u=b.units[b.lock]
 box(0,809,1600,91,'#061116f7')
 text('锁定  '+u.slot+'    '+factions[u.faction].name+' · '+hosts[u.host].name,38,846,23,gold)
 text(u.part+'    /    '+traitNames[u.trait],38,880,18,'#c6d4d6')
 text(b.t<b.until?b.log:u.cut>=0?'部位已拆除 · 仅可轻攻':u.cast?'蓄力中 · 破拆可打断':'招牌技   /   '+u.skill,790,863,22,b.t<b.until?sea:'#e5e1d1','center')
 for(const [x,cd,d,key] of [[1144,b.shoot,28,'E   射击'],[1362,b.blade,264,'Q   破拆']]){
   text(key,x,852,20,cd>b.t?'#8c9a9c':gold)
   text(cd>b.t?sec(cd-b.t)+'s':'就绪',x+176,852,18,'#d6e5df','right')
   bar(x,866,176,6,1-(cd-b.t)/d,sea)
 }
 if(b.result){
   box(0,320,1600,175,'#061018eb')
   text(b.result,800,398,47,gold,'center')
   text('用时 '+sec(b.t)+' 秒    /    打断 '+b.interrupts+' 次    /    剩余生命 '+b.hp,800,450,22,'#e4efe8','center')
 }
}
function refreshUI(){
 const b=battle
 $('start').textContent=b.result?'再来一局':playing?'暂停':b.t?'继续':'开始战斗'
 $('auto').setAttribute('aria-pressed',auto)
 $('speed').textContent=speed+'×'
 $('cut').disabled=!!b.result||b.t<b.blade||b.units[b.lock].cut>=0
 $('shoot').disabled=!!b.result
 for(const el of $('keys').children){
   const u=b.units[+el.value]
   el.disabled=!u.hp||!!b.result
   el.setAttribute('aria-pressed',b.lock===u.i)
   el.textContent=(u.i+1)+'  '+u.slot+' '+(u.hp?factions[u.faction].name:'已击败')
 }
}
function reset(seed){
 auto=playing=held=false
 battle=makeSquad(seed)
 $('seed').value=seed;draw(battle);refreshUI()
}
function control(i){
 if(!battle.units[i]?.hp||battle.result)return
 auto=false;battle.lock=i;draw(battle);refreshUI()
}
function attack(cut){
 if(battle.result)return
 auto=false;playing=true
 command(battle,cut);draw(battle);refreshUI()
}
function toggle(){
 if(battle.result)reset(battle.seed)
 playing=!playing;held=false;refreshUI()
}
async function initBattle(){
 ;[art,traits]=await Promise.all([loadImage('shared_organs.png'),loadImage('traits.png')])
 await boot()
 for(let i=0;i<5;i++){
   const el=document.createElement('button');el.value=i;el.onclick=()=>control(i);$('keys').append(el)
 }
 $('reset').onclick=()=>reset(Math.min(999999,Math.max(1,Math.trunc(+$('seed').value)||1)))
 $('seed').onkeydown=e=>{if(e.key==='Enter')$('reset').click()}
 $('roll').onclick=()=>reset(1+Math.floor(Math.random()*999999))
 $('start').onclick=toggle
 $('auto').onclick=()=>{
   if(battle.result)reset(battle.seed)
   held=false;auto=!auto;playing=true;refreshUI()
 }
 $('speed').onclick=()=>{speed=speed===1?.5:speed===.5?2:1;refreshUI()}
 $('shoot').onclick=()=>attack(false)
 $('cut').onclick=()=>attack(true)
 canvas.onclick=e=>{
   const r=canvas.getBoundingClientRect(),x=(e.clientX-r.left)*1600/r.width,y=(e.clientY-r.top)*900/r.height
   const i=seats.findIndex(([cx,cy,,top],i)=>Math.abs(x-cx)<(i===0?235:178)&&y>=top-7&&y<=cy+40)
   if(i>=0)control(i)
 }
 window.onkeydown=e=>{
   if(e.target.tagName==='INPUT'||e.ctrlKey||e.metaKey||e.altKey)return
   if(e.code==='Space')e.preventDefault()
   if(e.repeat)return
   if(/^[1-5]$/.test(e.key))control(+e.key-1)
   if(e.code==='KeyQ')attack(true)
   if(e.code==='KeyE'){held=true;attack(false)}
   if(e.code==='Space')toggle()
 }
 window.onkeyup=e=>{if(e.code==='KeyE')held=false}
 window.onblur=()=>{held=false}
 reset(1357);$('status').hidden=true
 let last=performance.now(),acc=0
 function tick(now){
   if(playing&&!battle.result){
     acc+=Math.min(.12,(now-last)/1000)
     while(acc>=1/(60*speed)&&!battle.result){
       step(battle,auto,held);acc-=1/(60*speed)
     }
     draw(battle);refreshUI()
   }else acc=0
   last=now;requestAnimationFrame(tick)
 }
 requestAnimationFrame(tick)
}
initBattle().catch(e=>{$('status').textContent=e.message;console.error(e)})
