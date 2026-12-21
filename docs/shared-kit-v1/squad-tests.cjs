'use strict'
// Run with node squad-tests.cjs from any directory. Only data tables and the simulation are evaluated.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm')
const assert=require('node:assert/strict')
const read=name=>fs.readFileSync(path.join(__dirname,name),'utf8')
const script=read('arms.js')+'\n'+read('organ-core.js').split('const organs=')[1].split('const sockets=')[0].replace(/^/,'const organs=')+'\n'+read('squad-sim.js')
const {makeSquad,step,command,guarded}=vm.runInNewContext(script+'\n;({makeSquad,step,command,guarded})')
let wins=0,peak=0
for(let seed=1;seed<=1000;seed++){
 const b=makeSquad(seed),us=b.units
 assert.deepEqual(b,makeSquad(seed))
 assert.equal(us.length,5)
 assert.equal(new Set(us.map(x=>x.faction)).size,5)
 assert.equal(us.filter(u=>u.id>=0).length,2)
 assert.ok(us.filter(u=>u.id===3).length<=1)
 assert.equal(us.filter(u=>u.trait===2).length,1)
 let last=-99
 while(!b.result&&b.t<3600){
   step(b,true)
   let concurrent=0
   for(const u of us){
     if(!u.cast)continue
     assert.ok(u.cut<0&&u.hp>0)
     concurrent++
     if(u.cast-u.wind===b.t){assert.ok(b.t-last>=48);last=b.t}
   }
   peak=Math.max(peak,concurrent);assert.ok(concurrent<=2)
 }
 assert.ok(b.result)
 if(b.hp>0)wins++
}
const b=makeSquad(1357)
b.lock=2;command(b,false)
assert.equal(b.units[2].hp,153)
while(b.t<90)step(b)
b.lock=0;assert.ok(b.units[0].cast);command(b,true)
assert.equal(b.interrupts,1);assert.equal(guarded(b),false)
b.lock=2;command(b,false);assert.equal(b.units[2].hp,131)
while(b.t<360)step(b)
assert.equal(b.units[0].release,-999)
b.lock=0;assert.equal(command(b,true),false)
const late=makeSquad(1357)
while(late.units[0].release<0)step(late)
const hp=late.hp
command(late,true)
for(let k=0;k<22;k++)step(late)
assert.ok(late.hp<=hp-19)
const idle=makeSquad(1357)
while(!idle.result&&idle.t<3600)step(idle)
assert.equal(idle.hp,0)
console.log({seeds:1000,wins,peak,guard:true,interrupt:true,inFlight:true,defeat:true})
