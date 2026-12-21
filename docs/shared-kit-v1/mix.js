'use strict'
function scene(){
 const item=current,f=factions[item.faction],col=colors[item.trait]
 const e=paintMix(item,time,action,$('block').checked)
 g.fillStyle='#071016';g.fillRect(0,0,1600,900)
 g.globalAlpha=.49;g.drawImage(hall,0,0,1600,900);g.globalAlpha=1
 const s=[.77,.88,.91,.89][item.port],center=[800,1050,1020,1050][item.port]
 const wave=action==='demo'&&item.trait!==2?time-1.45:-1
 const kick=wave>=0?Math.exp(-wave*9)*sin(34*wave)*35:0
 const dx=800-s*(center+origin[0])+kick,dy=795-s*(790+origin[1])
 g.save();g.translate(790,795);g.scale(item.host?442:632,46)
 const pool=g.createRadialGradient(0,0,0,0,0,1)
 pool.addColorStop(0,'#000a');pool.addColorStop(1,'#0000');g.fillStyle=pool;g.fillRect(-1,-1,2,2);g.restore()
 g.drawImage(buffer,dx,dy,s*buffer.width,s*buffer.height)
 const [ux,uy]=[[575,502],[675,428],[669,501]][item.host]
 if(wave>=-.25&&wave<.08&&action==='demo'&&item.trait!==2){
   const d=sat(1+wave*4)
   stroke(g,20+(ux-20)*d*.68,630+(uy-630)*d*.68,20+(ux-20)*d,630+(uy-630)*d,'#c2efff',d,7)
   luminance(g,ux,uy,96,'#ffe6a0',d*.48)
 }
 if(e.hit>=0&&e.hit<.65){
   const k=e.hit/.65
   for(let n=-2;n<=2;n++){
     const x=ux-723*k,y=uy+(n*112+82)*k
     stroke(g,x,y,x+93,y-(n*112+82)*.13,'#ffce70',1-k,5)
     luminance(g,x,y,30,'#ffbf49',(1-k)*.7)
   }
 }
 txt(f.name+' · '+hosts[item.host].name,46,62,35,f.color,'left','SimSun')
 txt(organs[item.id].name+'  /  '+(arms[item.arm]?.name||'原生爪'),46,103,22,'#d1dcda','left')
 txt(traitNames[item.trait],1550,62,31,col,'right')
 txt(e.title,1550,101,22,'#e6ded2','right')
 g.fillStyle='#0a141aee';g.fillRect(0,839,1600,61)
 txt('装配 '+String(item.num).padStart(3,'0')+'     /     '+sockets[item.port].name,42,878,22,'#ccd8d9','left')
 txt('甲壳 '+e.shell+'%',1550,879,22,'#cee6dc','right')
 g.fillStyle='#354649';g.fillRect(1020,862,375,11)
 g.fillStyle='#7ed4c6';g.fillRect(1020,862,e.shell*3.75,11)
 if(e.age>=0&&item.trait===2&&e.progress<1){
   txt(e.blocked?'灼烧 / 腐蚀阻断':'再生 '+Math.floor(e.progress*100)+'%',960,878,22,col,'right')
   g.fillStyle=col;g.fillRect(1020,862,e.progress*375,11)
 }
 $('seek').value=time;$('clock').textContent=time.toFixed(2)+' s'
}
function play(mode){
 action=mode;time=0;paused=false
 for(const key of ['cast','demo','break'])$(key).setAttribute('aria-pressed',key===mode)
 $('pause').textContent='暂停'
 $('burn').hidden=current.trait!==2||mode==='cast'
 $('hint').textContent=mode==='cast'?'器官动作 · 仅演示视觉效果':mode==='break'&&current.trait!==2?'破拆后移除器官，保留宿主的阵营叠片。':
 ['无特性 · 对照受击动作','甲壳完好时受击，向攻击来源反震。','普通怪破甲演示 · 加速再生，仅恢复甲壳，器官保持拆除。'][current.trait]
 scene()
}
function options(name,rows,val){
 const el=$(name)
 el.replaceChildren(...rows.map(([value,title])=>new Option(title,value)))
 el.value=val;el.disabled=rows.length===1
}
function loadMix(item){
 current=item
 $('code').value=item.num
 options('host',hosts.map((h,i)=>[i,h.name]),item.host)
 options('faction',factions.slice(1).map((f,i)=>[i+1,f.name]),item.faction)
 options('trait',traitNames.map((n,i)=>[i,n]),item.trait)
 options('part',organs.flatMap((o,i)=>o.ports.some(p=>sockets[p].host===item.host)?[[i,o.name]]:[]),item.id)
 options('arm',item.host===2?[['paw','原生爪']]:armIDs.map(a=>[a,arms[a].name]),item.arm)
 $('block').checked=false
 $('demo').textContent=['受击对照','触发反震','破拆再生'][item.trait]
 play('demo')
}
function configure(){
 const host=+$('host').value
 const choices=variants.filter(v=>v.host===host&&v.faction===+$('faction').value&&v.trait===+$('trait').value)
 const score=v=>2*(v.id===+$('part').value)+(v.arm===$('arm').value)
 loadMix(choices.sort((a,b)=>score(b)-score(a))[0])
}
function pause(){
 paused=true;$('pause').textContent=time>=5?'重播':'播放'
}
async function initMix(){
 ;[art,traits]=await Promise.all([loadImage('shared_organs.png'),loadImage('traits.png')])
 await boot()
 $('code').max=variants.length
 $('go').onclick=()=>{
   const item=variants[Number($('code').value)-1]
   if(item)loadMix(item);else $('code').value=current.num
 }
 $('code').onkeydown=e=>{if(e.key==='Enter')$('go').click()}
 $('random').onclick=()=>loadMix(variants[(current.num+Math.floor(Math.random()*(variants.length-1)))%variants.length])
 for(const key of ['host','faction','part','arm','trait'])$(key).onchange=configure
 for(const key of ['demo','cast','break'])$(key).onclick=()=>play(key)
 $('block').onchange=()=>play(action)
 $('seek').oninput=()=>{time=+$('seek').value;pause();scene()}
 $('pause').onclick=()=>{
   if(!paused){pause();return}
   if(time>=5)time=0
   paused=false;$('pause').textContent='暂停'
 }
 loadMix(variants.find(x=>x.faction===6&&x.id===1&&x.arm==='lash'&&x.trait===1))
 $('status').hidden=true
 let last=performance.now()
 function tick(ts){
   if(!paused){
     time=Math.min(5,time+Math.min(.1,(ts-last)/1000))
     if(time>=5)pause()
     scene()
   }
   last=ts;requestAnimationFrame(tick)
 }
 requestAnimationFrame(tick)
}
initMix().catch(e=>{$('status').textContent=e.message;console.error(e)})

