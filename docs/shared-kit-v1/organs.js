'use strict'
function scene(){
 const {id,port,mode,sec}=state, item=organs[id],mount=sockets[port]
 const s=[.77,.91,.97,.94][port],cx=[800,1050,1020,1050][port]
 g.fillStyle='#071016';g.fillRect(0,0,1600,900)
 g.globalAlpha=.54;g.drawImage(hall,0,0,1600,900);g.globalAlpha=1
 const bottom=815
 const shadow=g.createRadialGradient(0,0,0,0,0,1)
 shadow.addColorStop(0,'#000a');shadow.addColorStop(1,'#0000')
 g.save();g.translate(800,bottom);g.scale(port===0?650:440,58);g.fillStyle=shadow;g.fillRect(-1,-1,2,2);g.restore()
 rig(id,port,sec,mode)
 g.drawImage(buffer,800-(cx+origin[0])*s,bottom-(origin[1]+790)*s,buffer.width*s,buffer.height*s)
 txt(item.name,48,65,36,item.color,'left','SimSun')
 txt(mount.name,48,105,22,'#d8ddd6','left')
 const note=mode==='idle'?'待机':mode==='cut'&&sec>=1.04?'破拆 · 释放取消':sec<.32?'待命':sec<1.4?'蓄力':sec<3.65?item.skill:'收势'
 txt(note,1554,62,24,item.color,'right')
 $('clock').textContent=sec.toFixed(2)+' s'
 $('seek').value=sec
}
function gallery(){
 g.fillStyle='#091115';g.fillRect(0,0,2100,1140)
 g.globalAlpha=.12;g.drawImage(hall,0,0,2100,1140);g.globalAlpha=1
 txt('圣 骸 深 潜    /    通用器官试装',40,77,40,'#f1e4ce','left','SimSun')
 txt('背槽   /   肩环   /   颈环',2050,72,24,'#d1b58b','right')
 stroke(g,40,110,2060,110,'#a38150',.8,1)
 organs.forEach((item,id)=>{
   const x=230+410*id,p=item.ports[0],s=[.29,.52,.423,.423,.52][id]
   txt(item.name,x,177,33,item.color,'center','SimSun')
   txt(item.skill,x,221,21,'#b2c1bf')
   g.save();g.translate(x,486)
   if(id===0){g.scale(.28,.44);wings(g,.4,.86,0)}
   else {g.scale(.5,.5);sprite(g,id)}
   g.restore()
   stroke(g,x-185,541,x+185,541,item.color,.55,1)
   const mid=[800,1050,1020,1050][p]
   rig(id,p,.4,'idle')
   g.drawImage(buffer,x-(mid+origin[0])*s,993-(790+origin[1])*s,buffer.width*s,buffer.height*s)
   txt(sockets[p].name,x,1060,23,'#dfd5c4')
 })
 stroke(g,40,1090,2060,1090,'#a38150',.8,1)
 txt('SHARED  ORGANS      /      01',2050,1124,17,'#cca873','right','Georgia')
}
function refresh(){
 const {id,mode,paused}=state,all=id<0
 $('controls').hidden=all
 document.querySelector('figure').dataset.mode=all?'organs':'fit'
 $('hint').textContent=all?'点击任一列查看释放与破拆。毒囊、修复腺、钟芯可切换宿主。':'拖动时间轴定格。破拆在释放前触发，仅演示外观与动作。'
 $('seek').hidden=$('clock').hidden=mode==='idle'
 $('pause').textContent=paused?(mode!=='idle'&&state.sec>=4?'重播':'播放'):'暂停'
 $('all').setAttribute('aria-pressed',all)
 for(const b of document.querySelectorAll('button[data-group]')){
   b.setAttribute('aria-pressed',String(state[b.dataset.group])===b.dataset.value)
   if(b.dataset.group==='port')b.hidden=all||!organs[id].ports.includes(+b.dataset.value)
 }
 if(canvas.width!==(all?2100:1600)){canvas.width=all?2100:1600;canvas.height=all?1140:900}
 g.imageSmoothingQuality='high'
 if(all)gallery();else scene()
}
function choose(group,value){
 state[group]=value
 if(group==='id'&&value>=0){state.port=organs[value].ports[0];state.mode='cast'}
 state.sec=0;state.paused=false;refresh()
}
function button(area,group,value,name,color){
 const b=document.createElement('button')
 b.textContent=name;b.dataset.group=group;b.dataset.value=value
 b.onclick=()=>choose(group,value)
 if(color)b.style.setProperty('--t',color)
 $(area).append(b)
}
async function start(){
 art=await loadImage('shared_organs.png')
 await boot()
 organs.forEach((o,i)=>button('select','id',i,o.name,o.color))
 sockets.forEach((o,i)=>button('ports','port',i,o.name))
 for(const [id,name] of [['idle','待机'],['cast','释放'],['cut','破拆']])button('actions','mode',id,name)
 $('all').onclick=()=>choose('id',-1)
 $('pause').onclick=()=>{if(state.mode!=='idle'&&state.sec>=4)state.sec=0;state.paused=!state.paused;refresh()}
 $('seek').oninput=()=>{state.paused=true;state.sec=+$('seek').value;refresh()}
 canvas.onclick=e=>{
   if(state.id>=0)return
   const box=canvas.getBoundingClientRect()
   choose('id',Math.min(4,Math.max(0,Math.floor(((e.clientX-box.left)*2100/box.width-25)/410))))
 }
 refresh();$('status').hidden=true
 let last=performance.now()
 function tick(ts){
   if(state.id>=0&&!state.paused){
     state.sec+=Math.min(.1,(ts-last)/1000)
     if(state.sec>=4&&state.mode!=='idle'){state.sec=4;state.paused=true;refresh()}
     else scene()
   }
   last=ts;requestAnimationFrame(tick)
 }
 requestAnimationFrame(tick)
}
start().catch(e=>{$('status').textContent=e.message;console.error(e)})

