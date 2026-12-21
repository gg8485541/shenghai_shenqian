const {at,end,allowed,presets}=require('./battle')
const assert=require('node:assert/strict')
const replay=(...entries)=>at(end,entries)
const cases=[
 ['grab window',()=>{assert(!at(499).grab);assert(at(500).grab);assert(at(699).grab);assert(!at(700).grab)}],
 ['transfer',()=>{
  const commands=presets['完整融合'],before=at(699,commands),after=at(700,commands)
  assert.equal(before.jaw.host,'neck');assert.equal(after.jaw.host,'shoulder')
  assert.equal(after.jaw.uid,before.jaw.uid);assert.equal(after.locked,before.locked)
  assert.equal(after.jaw.hp,70);assert(!after.dog);assert(!after.jaw.eligible)
  assert.equal(after.log.filter(e=>e.id==='kill').length,0)
 }],
 ['uninterrupted',()=>assert.equal(at(end).damage,35)],
 ['weak claw only',()=>assert.equal(at(499,[[358,'cut']]).damage,5)],
 ['interrupt at start',()=>assert.equal(replay([500,'stun']).stop,500)],
 ['stagger at commit',()=>{const s=replay([700,'stun']);assert(s.dog&&!s.fused&&s.damage===28)}],
 ['break at commit',()=>{const s=replay([700,'cut']);assert(s.dog&&!s.fused&&s.jaw.hp===0)}],
 ['death at commit',()=>{const s=replay([700,'kill']);assert(!s.dog&&!s.fused&&s.damage===23)}],
 ['boss death at commit',()=>assert(!replay([700,'finish']).fused)],
 ['boss death after commit',()=>assert.equal(replay([1030,'finish']).damage,23)],
 ['no spawn',()=>assert.equal(at(end,[],false).damage,8)],
 ['stun no retry',()=>assert(!replay([635,'stun']).fused)],
 ['no restored pump',()=>{const s=replay([420,'pump']);assert(s.fused&&s.swing==='basic'&&s.damage===32)}],
 ['no second borrow',()=>{const s=replay([1050,'cut'],[1130,'borrow'],[1200,'borrow']);assert.equal(s.hp,32);assert(!allowed(s,'borrow'))}],
 ['core window',()=>{const cmd=[[1060,'cut']];assert(at(1259,cmd).exposed);assert(!at(1260,cmd).exposed)}],
 ['break on hit',()=>assert.equal(replay([1160,'cut']).damage,23)],
 ['break after hit',()=>assert.equal(replay([1161,'cut']).damage,35)],
 ['cut by accumulated damage',()=>assert.equal(replay([450,'chip'],[600,'chip'],[801,'chip'],[1052,'chip']).cut,1052)],
 ['no duplicate',()=>assert.equal(replay([1085,'cut'],[1090,'cut']).log.filter(e=>e.id==='cut').length,1)],
 ['rewind',()=>{const c=presets['拆肩借招'];const before=at(610,c);at(end,c);assert.deepEqual(before,at(610,c))}]
]
for(const [name,test] of cases){test();console.log('OK',name)}
console.log(cases.length,'checks passed')
