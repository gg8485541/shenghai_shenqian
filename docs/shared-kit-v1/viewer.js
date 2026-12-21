'use strict'
const $=id=>document.getElementById(id)
const canvas=document.querySelector('canvas'),g=canvas.getContext('2d',{alpha:false})
const state={mode:'arms',batch:1,host:2,faction:6,arm:'claw',motion:'idle',sec:0,paused:false}
const groups={}
function choice(key,items){
  groups[key]=items.map(([id,title,color])=>{
    const el=document.createElement('button')
    el.textContent=title
    if(color)el.style.setProperty('--t',color)
    el.onclick=()=>{
      state[key]=id
      if(key==='host'&&(id===2||!arms[state.arm]))state.arm='claw'
      if(key==='faction'&&id)state.batch=id>3?1:0
      if(key!=='faction')reset()
      if(state.motion==='cut'&&state.host===0&&state.arm==='claw')state.motion='idle'
      refresh()
    }
    $(key).append(el)
    return {el,id}
  })
}
function duration(){return state.host===0?3:6.5}
function reset(){state.sec=0;state.paused=false}
function refresh(){
  const {mode,host,arm,motion,paused}=state,all=mode==='all'||mode==='arms',fit=mode==='fit'
  for(const key in groups)for(const {el,id} of groups[key]){
    el.setAttribute('aria-pressed',state[key]===id)
    if(id==='cut'){
      el.disabled=host===0&&arm==='claw'
      el.textContent=host===2?'拆颚':'断腕'
      el.title=el.disabled?'选择肉钻或骨刃可测试断腕':''
    }
  }
  $('batch').hidden=mode==='arms'||fit
  $('controls').hidden=all
  $('faction').hidden=!fit
  $('transport').hidden=all
  $('motion').hidden=$('playback').hidden=!fit
  $('arm').hidden=host===2
  for(const {id,el} of groups.arm){
    el.hidden=host===1&&['drill','blade'].includes(id)
    if(id==='claw')el.textContent=host===1?'原生骨刃':'原生钳'
  }
  $('seek').max=duration()
  $('seek').hidden=$('clock').hidden=motion==='idle'
  $('pause').textContent=paused?(motion!=='idle'&&state.sec>=duration()?'重播':'播放'):'暂停'
  document.querySelector('figure').dataset.mode=mode
  $('hint').textContent=mode==='arms'?'点击任一武器组合查看动态试装。每列使用同一阵营和同一件臂器。':all?'点击任一只怪物，查看动态试装。每行采用相同姿势、武器和缩放比例。':
    !fit?'1600 × 900 画布，每格按 0.50× 绘制。虚线位于模拟读条下方 24 px，待机对照已隐藏蒸汽和孢子粒子。':
    arms[arm]?arms[arm].move+' · 腕部动作试演，断腕会取消出手。':
    host===0&&arm==='claw'?'切换肉钻或血电骨刃可测试断腕。':
    host===0&&arm==='blade'?'跨宿主试挂 · 复用哨兵骨刃与巨蟹肉钻的腕部动作，仅验证外观。':
    '点击攻击或破拆可重播，拖动时间轴可逐帧检查。'
  const w=all?1920:1600
  if(canvas.width!==w){canvas.width=w;canvas.height=all?1290:900}
  render()
}
function label(txt,x,y,size,color,align='center',font='"Microsoft YaHei"'){
  g.font=size+'px '+font
  g.fillStyle=color
  g.textAlign=align
  g.fillText(txt,x,y)
}
function line(x,y,x2,y2,color){
  g.strokeStyle=color
  g.beginPath();g.moveTo(x,y);g.lineTo(x2,y2);g.stroke()
}
function pool(cx,cy,rx,ry,color){
  g.save()
  g.translate(cx,cy);g.scale(rx,ry)
  const grd=g.createRadialGradient(0,0,0,0,0,1)
  grd.addColorStop(0,color);grd.addColorStop(1,color.slice(0,7)+'00')
  g.fillStyle=grd;g.fillRect(-1,-1,2,2);g.restore()
}
function cell(x,y,w,h,i,j,scale,floor){
  const f=factions[j],host=hosts[i],arm=state.mode==='all'?'claw':state.arm
  const cx=x+w/2,cy=y+floor
  g.save()
  g.beginPath();g.rect(x,y,w,h);g.clip()
  pool(cx,y+h*.57,w*.65,h*.57,f.color+'20')
  pool(cx,cy,w*.47,h*.084,'#00050ae0')
  line(x+14,cy,x+w-14,cy,'#73909632')
  renderRig(i,j,.5,'idle',arm,layers(),$('ink').checked)
  g.drawImage(buffer,cx-(origin[0]+host.center)*scale,cy-(origin[1]+host.floor)*scale,buffer.width*scale,buffer.height*scale)
  g.restore()
}
function layers(){
  if(['arms','all'].includes(state.mode))return {cap:true,crest:true,seam:true,particles:!$('ink').checked}
  return {cap:$('cap').checked,crest:$('crest').checked,seam:$('seam').checked,
          particles:state.mode!=='scale'&&!$('ink').checked}
}
const xs=144,cw=438,ys=185,rh=349
const variantAt=j=>j?j+state.batch*3:0
function armGallery(){
  g.fillStyle='#091115';g.fillRect(0,0,1920,1290)
  g.save();g.globalAlpha=.12;g.drawImage(hall,0,0,1920,1290);g.restore()
  label('圣 骸 深 潜    /    通用臂器试装',40,68,39,'#f3ead7','left','SimSun')
  label('两种底盘    /    四件可拆武器',1870,60,23,'#c6b89f','right')
  line(35,96,1885,96,'#746448')
  armIDs.forEach((id,j)=>{
    const w=arms[id],x=xs+j*cw,c=x+cw/2
    label(w.name,c-9,155,32,w.color,'right','SimSun')
    label(w.move,c+13,154,22,'#bbcccc','left')
    line(x+10,182,x+cw-10,182,w.color+'99')
    const [, ,rw,rh]=w.rect
    const size=146/rh
    g.drawImage(armAtlas,...w.rect,c-rw*size/2,203,rw*size,146)
    line(x+42,366,x+cw-42,366,'#344148')
    for(let i=0;i<2;i++){
      const y=ys+524*i,s=i?.54:.339,h=hosts[i]
      if(!j)label(h.name,80,y+(i?268:342),24,'#d7dbd3')
      pool(c,y+(i?270:340),250,252,w.color+'24')
      pool(c,y+(i?440:460),216,34,'#00050add')
      renderRig(i,w.faction,.5,'idle',id,layers(),$('ink').checked)
      g.drawImage(buffer,c-(origin[0]+h.center)*s,y+(i?441:461)-(origin[1]+h.floor)*s,buffer.width*s,buffer.height*s)
      line(x+8,y+517,x+cw-8,y+517,'#5b5545')
    }
  })
  label('母群锯盾    /    修会钟槌    /    渎神血镰    /    深海电鞭',40,1272,20,'#adbec1','left')
  label('SHARED  ARMS      •      01',1880,1272,18,'#c4a579','right','Georgia')
}
function overview(){
  g.fillStyle='#091115';g.fillRect(0,0,1920,1290)
  g.save();g.globalAlpha=.105;g.drawImage(hall,0,0,1920,1290);g.restore()
  label('圣 骸 深 潜',38,60,26,'#c4a579','left','SimSun')
  line(214,28,214,68,'#958369')
  label('阵营变异试装',244,64,40,'#f3ead7','left','SimSun')
  label('三种底盘    /    九件共享叠片',1880,58,23,'#c6b89f','right')
  line(35,94,1885,94,'#746448')
  for(let j=0;j<4;j++){
    const x=xs+cw*j,f=factions[variantAt(j)]
    label(f.name,x+cw/2-18,153,33,f.color,'right','SimSun')
    label(f.desc,x+cw/2+10,152,22,'#b1bdbe','left')
    line(x+15,181,x+cw-15,181,f.color+'a5')
    for(let i=0;i<3;i++){
      const h=hosts[i],y=ys+i*rh
      cell(x,y,cw,rh,i,variantAt(j),h.zoom,318)
      if(j===0){
        label('0'+(i+1),82,y+155,26,'#bf9c68','center','Georgia')
        label(h.name,82,y+193,24,'#d7dbd3')
      }
      if(i!==2)line(x+6,y+rh,x+cw-6,y+rh,'#354246')
    }
  }
  line(35,1242,1885,1242,'#746448')
  label('背脊轮廓   /   肩部护甲   /   接缝围边',38,1274,18,'#aebebd','left')
  label('SHARED  KIT      •      0'+(state.batch+1),1880,1274,17,'#c4a579','right','Georgia')
}
function compare(){
  g.fillStyle='#0a1319';g.fillRect(0,0,1600,900)
  for(let j=0;j<4;j++){
    const x=800*(j%2),y=j<2?0:450,f=factions[variantAt(j)]
    cell(x,y,800,450,state.host,variantAt(j),.5,state.host===0?414:424)
    g.fillStyle='#202d31';g.fillRect(x+314,y+12,172,8)
    g.fillStyle=f.color;g.fillRect(x+314,y+12,126,8)
    label(f.name,x+22,y+34,22,f.color,'left')
    g.setLineDash([4,6])
    line(x+150,y+44,x+650,y+44,'#cfbc8899')
    g.setLineDash([])
  }
  line(800,0,800,900,'#3a4348');line(0,450,1600,450,'#3a4348')
}
function fitting(){
  const {host:i,faction:j,sec,motion,arm}=state
  const f=factions[j],h=hosts[i],ink=$('ink').checked
  g.fillStyle='#071016';g.fillRect(0,0,1600,900)
  if(!ink){
    g.save();g.globalAlpha=.61;g.drawImage(hall,0,0,1600,900);g.restore()
  }
  const active=motion!=='idle',s=active?(i===2 ? .84 : .88):1
  const shiftX=active?80:800-h.center,shiftY=active?(i===2?116:96):20
  pool(shiftX+h.center*s,shiftY+h.floor*s,i?428:737,63,'#010507ec')
  renderRig(i,j,sec,motion,arm,layers(),ink,active)
  g.drawImage(buffer,shiftX-origin[0]*s,shiftY-origin[1]*s,buffer.width*s,buffer.height*s)
  label(h.name+'   /   '+f.name,44,60,32,f.color,'left','SimSun')
  label(arms[arm]?arms[arm].name+'　/　'+arms[arm].move:f.desc,46,98,21,'#d5d6cc','left')
  $('seek').value=sec
  $('clock').textContent=sec.toFixed(2)+' s'
}
function render(){
  g.imageSmoothingQuality='high'
  if(state.mode==='arms')armGallery()
  else if(state.mode==='all')overview()
  else if(state.mode==='scale')compare()
  else fitting()
}
function init(){
  choice('batch',[[1,'Ⅱ 母群 · 渎神 · 深海'],[0,'Ⅰ 修会 · 腐生 · 圣庭']])
  choice('mode',[['arms','臂器'],['all','全览'],['fit','动态试装'],['scale','战斗尺寸 0.50×']])
  choice('host',hosts.map((h,i)=>[i,h.name]))
  choice('faction',factions.map((f,j)=>[j,f.name,f.color]))
  choice('arm',[['claw','原生钳'],['drill','肉钻'],['blade','哨兵骨刃'],...armIDs.map(id=>[id,arms[id].name])])
  choice('motion',[['idle','待机'],['strike','攻击'],['cut','破拆']])
  const demo=document.createElement('button')
  demo.textContent='巨蟹重击'
  demo.onclick=()=>{
    Object.assign(state,{mode:'fit',host:0,arm:'bell',motion:'strike',faction:1,batch:0})
    for(const k of ['cap','crest','seam'])$(k).checked=true
    $('ink').checked=false
    reset();refresh()
  }
  $('mode').prepend(demo)
  $('pause').onclick=()=>{
    if(state.motion!=='idle'&&state.sec>=duration())reset()
    else state.paused=!state.paused
    refresh()
  }
  $('seek').oninput=()=>{state.sec=+$('seek').value;state.paused=true;refresh()}
  for(const k of ['ink','cap','crest','seam'])$(k).onchange=render
  canvas.onclick=e=>{
    if(!['all','arms'].includes(state.mode))return
    const box=canvas.getBoundingClientRect()
    const j=Math.floor(((e.clientX-box.left)*1920/box.width-xs)/cw)
    const gallery=state.mode==='arms'
    const i=Math.floor(((e.clientY-box.top)*1290/box.height-ys)/(gallery?524:rh))
    if(gallery&&i>1)return
    if(!hosts[i]||j<0||j>3)return
    Object.assign(state,{mode:'fit',host:i,faction:variantAt(j),arm:'claw',motion:'idle'})
    if(gallery){state.arm=armIDs[j];state.faction=arms[state.arm].faction;state.batch=state.faction>3?1:0}
    for(const k of ['cap','crest','seam'])$(k).checked=true
    reset();refresh()
  }
  refresh()
  $('status').hidden=true
  let prev=performance.now()
  function tick(now){
    const delta=(now-prev)/1000
    if(state.mode==='fit'&&!state.paused){
      state.sec+=Math.min(.1,delta)
      if(state.motion!=='idle'&&state.sec>=duration()){state.sec=duration();state.paused=true;refresh()}
      else render()
    }
    prev=now
    requestAnimationFrame(tick)
  }
  requestAnimationFrame(tick)
}
boot().then(init).catch(err=>{$('status').textContent=err.message;console.error(err)})
