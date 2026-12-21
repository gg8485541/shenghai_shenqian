'use strict'
// Replay in centiseconds. Player commands at a tick resolve before scheduled impacts.
const Matron=(()=>{
 const end=1400
 const presets={
  '完整融合':[[435,'chip']],
  '拆肩借招':[[435,'chip'],[1085,'cut'],[1170,'borrow']],
  '破韧救下':[[634,'stun']],
  '抓取拆颚':[[650,'cut']],
  '断臂融合':[[435,'pump']],
  '提前击杀':[[425,'kill']],
  '自由操作':[]
 }
 const actions={chip:'削颚 30',cut:'拆兽颚',stun:'破韧',pump:'拆泵臂',kill:'击杀猎犬',borrow:'借颚反咬',finish:'击杀圣母'}
 const events=[[152,'claw'],[358,'houndBite'],[500,'grab'],[700,'fuse'],[950,'swing'],[1000,'warn'],[1160,'bite'],[1250,'again']]
 const rank={finish:0,kill:1,cut:2,chip:2,pump:2,stun:3,borrow:4}
 function allowed(s,k){
  if(s.dead!=null)return false
  switch(k){
   case 'chip':case 'cut':return s.jaw.hp>0&&s.jaw.host!=null
   case 'stun':return s.grab
   case 'pump':return s.pump==null
   case 'kill':return s.dog
   case 'borrow':return s.cut!=null&&s.used==null
   case 'finish':return true
   default:return false
  }
 }
 function at(t,commands=[],spawn=true){
  const s={dog:spawn,grab:false,jaw:{uid:'H01/neck',host:spawn?'neck':null,hp:spawn?100:0,eligible:false},
   damage:0,log:[],hp:50,locked:spawn?'H01/neck':'body',spawn}
  const priority=k=>k==='grab'?-1:(rank[k]??5)
  const queue=events.concat(commands).sort(([a,k],[b,l])=>a-b||priority(k)-priority(l))
  for(const [u,k] of queue){
   if(u>t||s.dead!=null)break
   const j=s.jaw
   function emit(id,value=0){s.log.push({u,id,value});s.damage+=value}
   function stop(){
    if(s.grab){s.stop=u;s.grab=false}
   }
   if(k in rank&&!allowed(s,k))continue
   switch(k){
    case 'finish':stop();s.dead=u;s.hp=0;s.locked=null;s.warn=false;emit(k);break
    case 'kill':stop();s.killed=u;s.dog=false;j.host=null;s.locked='body';emit(k);break
    case 'chip':
    case 'cut':
     j.hp=k==='chip'?Math.max(0,j.hp-30):0
     if(j.hp){emit('chip');break}
     stop();s.cut=u;s.shoulderCut=j.host==='shoulder';s.locked=s.shoulderCut?'core':'body'
     j.host=null;s.warn=false;emit('cut');break
    case 'stun':stop();s.stun=u;emit(k);break
    case 'pump':s.pump=u;emit(k);break
    case 'borrow':s.used=u;s.hp-=s.shoulderCut&&u<s.cut+200?18:9;emit(k);break
    case 'claw':if(s.dog)emit(k,5);break
    case 'houndBite':if(s.dog&&j.hp)emit(k,10);break
    case 'grab':if(s.dog&&j.hp){s.grab=true;emit(k)}break
    case 'fuse':
     if(s.grab&&s.dog&&j.hp){
      s.grab=false;s.dog=false;s.fused=u;j.host='shoulder';emit(k)
     }
     break
    case 'swing':
     if(s.shoulderCut&&u<s.cut+200)break
     s.swing=s.pump==null?'pumpHit':'basic';emit(s.swing,s.swing==='basic'?5:8);break
    case 'warn':if(j.host==='shoulder'){s.warn=true;emit(k)}break
    case 'bite':if(s.warn&&j.host==='shoulder'){s.warn=false;s.bite=u;emit(k,12)}break
    case 'again':if(s.dog)emit(k,5);break
   }
  }
  s.exposed=s.dead==null&&s.shoulderCut&&t<s.cut+200
  if(s.locked==='core'&&!s.exposed)s.locked='body'
  return s
 }
 return {end,presets,actions,allowed,at}
})()
if(typeof module!=='undefined')module.exports=Matron
