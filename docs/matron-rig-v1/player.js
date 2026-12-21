'use strict'
let tick=0,script=[],playing=true,rate=1,clock=0,scenario='',audio,source
function sync(){
 if(source){source.stop();source=null}
 if(!playing||!audio||$('sound').className!=='on'||tick>=Matron.end)return
 const buf=audio.createBuffer(1,44100*14,44100)
 buf.copyToChannel(score(Matron.at(1400,script)),0)
 source=audio.createBufferSource();source.buffer=buf;source.playbackRate.value=rate
 source.connect(audio.destination);source.start(0,tick/100)
}
function refresh(){
 const s=render(tick,script)
 $('time').textContent=(tick/100).toFixed(2)+' / 14 s'
 $('seek').value=tick
 $('play').textContent=playing?'暂停':'播放'
 for(const b of $('cases').children)b.className=b.textContent===scenario?'on':''
 for(const b of $('actions').children)b.disabled=!Matron.allowed(s,b.dataset.key)||tick===1400
}
function seek(n,play=false){
 tick=n;clock=n;playing=play;refresh();sync()
}
function choose(name){
 scenario=name;script=Matron.presets[name].slice();seek(0,true)
}
function use(key){
 if(!Matron.allowed(Matron.at(tick,script),key)||tick>=1400)return
 script=script.filter(([u])=>u<=tick)
 script.push([tick,key]);scenario='自由操作'
 seek(tick,playing)
}
function toggle(){seek(tick===1400?0:tick,!playing)}
function add(group,label,fn,key){
 const b=document.createElement('button');b.textContent=label;b.onclick=fn;b.dataset.key=key
 $(group).append(b)
}
let last
function frame(now){
 if(playing&&last!=null){
  clock=min(1400,clock+(now-last)*rate/10)
  if(clock===1400)playing=false
  if(Math.floor(clock)!==tick){tick=Math.floor(clock);refresh()}
 }
 last=now;requestAnimationFrame(frame)
}
boot().then(()=>{
 $('status').hidden=true
 for(const name in Matron.presets)add('cases',name,()=>choose(name))
 const keys=Object.keys(Matron.actions)
 keys.forEach((k,i)=>add('actions',(i+1)+' '+Matron.actions[k],()=>use(k),k))
 $('play').onclick=toggle
 $('reset').onclick=()=>seek(0,true)
 $('seek').oninput=e=>seek(+e.target.value)
 $('speed').onclick=()=>{rate=rate===1?.5:rate===.5?.25:1;$('speed').textContent=rate+'×';sync()}
 $('sound').onclick=()=>{
  audio??=new AudioContext();audio.resume()
  $('sound').textContent=$('sound').classList.toggle('on')?'关闭声音':'开启声音';sync()
 }
 document.addEventListener('keydown',e=>{
  if(e.repeat)return
  if(e.code==='Space'){e.preventDefault();toggle()}
  else if(keys[e.key-1])use(keys[e.key-1])
 })
 choose('完整融合');requestAnimationFrame(frame)
}).catch(e=>{$('status').textContent=e.message;console.error(e)})

