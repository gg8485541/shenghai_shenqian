'use strict'
// Atlas boxes in source pixels. There are intentionally different gutters on each row.
const factions=[
  {name:'原生',desc:'底盘对照',color:'#adc3ca'},
  {name:'修会',desc:'机巧超频',color:'#efb35e',id:'brass_order',
   crest:[12,5,390,433],cap:[12,444,390,452],seam:[0,937,411,270]},
  {name:'腐生',desc:'孢蚀禁疗',color:'#59e5db',id:'rot_garden',
   crest:[411,5,418,433],cap:[422,444,407,480],seam:[414,937,417,272]},
  {name:'圣庭',desc:'圣膏审判',color:'#ffebad',id:'bone_court',
   crest:[831,0,423,438],cap:[840,445,412,455],seam:[837,937,417,270]},
  {name:'母群',desc:'养料产卵',color:'#ffb636',id:'brood_hive',
   crest:[24,8,396,417],cap:[6,426,395,479],seam:[0,912,415,304],
   mounts:[[12,-117,694,490,-.04],[164,-140,487,500,.12],[-113,-77,566,423,.12]]},
  {name:'渎神',desc:'血咒狂怒',color:'#ff6245',id:'heretic_lab',
   crest:[437,0,397,428],cap:[410,430,426,475],seam:[417,910,411,298],
   mounts:[[8,-110,641,550,-.11],[168,-146,451,495,.08],[-78,-79,548,548,.02]]},
  {name:'深海',desc:'麻痹控场',color:'#69caff',id:'deep_abyss',
   crest:[834,0,420,425],cap:[842,425,406,480],seam:[829,910,425,315],
   mounts:[[95,-127,650,515,.04],[224,-158,474,486,.11],[-24,-84,515,470,.05]]}
]
// Anchors are local to each drawn bone's pivot, after the parent IK transform.
// [x, y, width, height, angle in radians]. Use different mounts on each body.
const hosts=[
  {name:'巨蟹',dir:'crab',engine:Crab,center:805,floor:793,zoom:.34,
   crestBone:'shell',crest:[34,-130,618,522,-.08],halo:[-15,-130,622,563,-.08],
   capBone:'shell',cap:[313,-7,344,371,.19]},
  {name:'血电哨兵',dir:'sentinel',engine:Sentinel,center:1050,floor:782,zoom:.391,
   crestBone:'torso',crest:[196,-161,487,532,.38],halo:[-36,-82,705,628,.02],
   capBone:'main_arm',cap:[45,29,261,299,.07]},
  {name:'沸血猎犬',dir:'hound',engine:Hound,center:1060,floor:778,zoom:.403,
   crestBone:'torso',crest:[-30,-90,525,564,.29],halo:[-38,-91,561,579,.15],
   capBone:'fore_upper',cap:[10,-14,315,346,.1]}
]
function surface(w,h){
  return Object.assign(document.createElement('canvas'),{width:w,height:h})
}
async function loadImage(url){
  const im=new Image()
  im.src=url
  try{await im.decode()}catch{throw Error('读取失败 · '+url)}
  return im
}
let atlasA, atlasB, hall
const sheet=f=>f.mounts?atlasB:atlasA
async function boot(){
  armAtlas=await loadImage("shared_arms.png")
  ;[atlasA,atlasB,hall]=await Promise.all([loadImage('atlas.png'),loadImage('atlas-b.png'),loadImage('../hound-rig-v1/art/hall.png')])
  for(const h of hosts){
    const engine=h.engine
    const bank={}
    await Promise.all((engine.images||engine.sources).filter(k=>k!=='hall').map(async k=>{
      bank[k]=await loadImage('../'+h.dir+'-rig-v1/art/'+k+'.png')
    }))
    h.rig=(engine.create||engine.makeRig)(bank,surface)
    h.keys=new Map(Object.entries(h.rig.sprites).map(([k,v])=>[v.bitmap||v.tex,k]))
  }
}
function luminance(g,x,y,r,color,opacity){
  g.save()
  g.globalCompositeOperation='lighter'
  const light=g.createRadialGradient(x,y,0,x,y,r)
  light.addColorStop(0,color)
  light.addColorStop(1,color+'00')
  g.fillStyle=light
  g.globalAlpha*=opacity
  g.fillRect(x-r,y-r,r*2,r*2)
  g.restore()
}
function attachment(g,f,slot,anchor,time,layers){
  const [x,y,w,h,r]=anchor,top=slot==='crest'
  const bob=(Math.sin(time*3)+1)/2
  g.save()
  g.translate(x,y)
  const fin=top&&f.id==='deep_abyss'
  g.rotate(r+(fin ? .035*Math.sin(time*2.7):0))
  g.scale(w,h)
  if(fin)g.translate(.14,0)
  if(!top&&f.id==='brood_hive')g.scale(.98,1+.035*Math.sin(time*3))
  g.drawImage(sheet(f),...f[slot],-.5,top?-.855:-.48,1,1)
  if(top&&layers.seam)g.drawImage(sheet(f),...f.seam,fin ? -.45 : -.345,-.15,.69,.295)
  if(top){
    if(f.id==='heretic_lab'){
      luminance(g,-.03,-.35,.38,f.color,.12+.48*layers.charge)
    }else if(f.id==='deep_abyss'){
      luminance(g,.04,-.49,.35,f.color,.1+.18*bob)
    }else if(f.id==='brood_hive'){
      luminance(g,-.13,-.18,.28,f.color,.08+.2*bob)
    }else if(f.id==='rot_garden'){
      luminance(g,0,-.54,.28,f.color,.13+.17*bob)
      for(let i=0;layers.particles&&i<10;i++){
        const p=(time*.38+i*.317)%1
        const u=.34*Math.sin(i*7.29+time*.45),v=-.47-p*.55
        luminance(g,u,v,.018,f.color,.86*Math.sin(p*Math.PI))
      }
    }else if(f.id==='brass_order'){
      luminance(g,-.13,-.38,.19,'#ff790d',.17+.18*bob)
      for(let i=0;layers.particles&&i<8;i++){
        const p=(time*.54+i*.053)%1
        if(p>.55)continue
        const x=-.22-p*.23+.035*Math.sin(11*p+i*.45),y=-.68-p*.73
        luminance(g,x,y,.105+p*.16,'#b0ccce',.13*Math.sin(p*5.7))
      }
    }else luminance(g,.09,-.64,.16,f.color,.11+.25*bob**6)
  }else{
    if(f.id==='deep_abyss')luminance(g,0,-.29,.26,f.color,.32+.35*Math.sin(time*16)**2)
    if(f.id==='heretic_lab')luminance(g,-.05,-.07,.36,f.color,.12+.64*layers.charge)
    if(f.id==='brood_hive')luminance(g,.04,.09,.38,f.color,.1+.22*bob)
    const pt=f.id==='bone_court'?[-.24,-.11]:[-.15,-.08]
    luminance(g,...pt,.23,f.color,.09+.19*bob)
  }
  g.restore()
}

// Use a private render surface for compositing. Only this context gets a draw hook.
// The three original rigs keep their own animation, draw order, IK and break logic.
const buffer=surface(2000,1250),ctx=buffer.getContext('2d')
const origin=[180,230]
function renderRig(index,variant,sec,action,arm,layers,ink,hero=false){
  const host=hosts[index],f=factions[variant],idle=action==='idle'
  const t=idle? sec%3600-3600 : sec-.7
  const peak=[.56,.8,.5][index]
  layers.charge=idle?0:Math.max(0,1-Math.abs(t-peak)/peak,index===2&&action==='strike'?1-Math.abs(t-2.42)/.95:0)
  const cut=action==='cut',form=arm==='claw'?'native':'drill'
  const customArm=index<2&&!!arms[arm]
  const raw=ctx.drawImage.bind(ctx)
  ctx.setTransform(1,0,0,1,...origin)
  ctx.clearRect(-origin[0],-origin[1],buffer.width,buffer.height)
  const behindHead=index===1&&variant===3
  function decorate(key){
    if(!variant)return
    if(key===host.crestBone&&layers.crest&&!behindHead){
      attachment(ctx,f,'crest',f.mounts?.[index]??(variant===3?host.halo:host.crest),sec,layers)
    }
    if(key===host.capBone&&layers.cap&&(index!==2||ctx.globalAlpha>.99)){
      attachment(ctx,f,'cap',host.cap,sec,layers)
      layers.afterCap?.()
    }
  }
  ctx.drawImage=function(img,...args){
    const key=host.keys.get(img)
    if((!hero||customArm)&&(key==='diver_guard'||key==='diver_action'))return
    if(key==='torso'&&layers.crest&&behindHead)attachment(ctx,f,'crest',host.halo,sec,layers)
    if(customArm&&(key==='blade'||key==='drill')){
      drawArm(ctx,raw,arm,index,t,sec,cut,f,layers.seam)
      return
    }
    if(key==='drill'&&arm==='blade'){
      const b=hosts[1].rig.sprites.blade
      ctx.save()
      ctx.scale(1/.656,1/.49)
      ctx.rotate(.30)
      ctx.scale(1.17,1.08)
      raw(b.bitmap,-b.x,-b.y)
      ctx.restore()
    }else raw(img,...args)
    if(key==='drill'&&variant&&layers.seam){
      ctx.save()
      ctx.rotate(-.52)
      raw(sheet(f),...f.seam,-133,-105,258,188)
      ctx.restore()
    }
    if(key==='blade'&&variant&&layers.seam){
      ctx.save()
      ctx.rotate(.37)
      raw(sheet(f),...f.seam,-83,-46,166,112)
      ctx.restore()
    }
    if(key)decorate(key)
  }
  try{
    if(index===0){
      host.rig.paint(ctx,sec,{form,weapon:arm,customArm:customArm||arm==='blade',blank:true,attack:idle?-1:t,breakAt:cut?t-.38:-1})
    }else{
      const clearHalo=index===2&&f.id==='bone_court'&&layers.crest
      host.rig.paint(ctx,t,{arm:cut ? .55 : Infinity,jaw:cut&&index===2 ? 1.85 : Infinity},{blank:true,customArm,clearHalo})
    }
  }finally{delete ctx.drawImage}
  if(ink){
    ctx.save()
    ctx.globalCompositeOperation='source-in'
    ctx.fillStyle='#d6e2db'
    ctx.fillRect(-origin[0],-origin[1],buffer.width,buffer.height)
    ctx.restore()
  }
  return buffer
}
