// Standalone browser study. All pose coordinates use screen-space Y down.
(async () => {
  'use strict';
  const el=id=>document.getElementById(id), canvas=el('stage'), c=canvas.getContext('2d');
  const {meta,images}=window.DIVER_ASSETS, img={};
  await Promise.all(Object.entries(images).map(async ([name,src])=>{
    const part=img[name]=new Image();
    part.src=src;
    await part.decode();
  }));
  const {sin,cos,PI,atan2,hypot,sqrt}=Math;
  const add=([x,y],dx,dy)=>[x+dx,y+dy];
  const local=([x,y],r,u,v)=>[x+cos(r)*u-sin(r)*v,y+sin(r)*u+cos(r)*v];
  const ease=(a,b,t)=>{const u=Math.max(0,Math.min(1,(t-a)/(b-a)));return u*u*(3-2*u)};
  const pulse=(t,a,b,d,e)=>ease(a,b,t)-ease(d,e,t);
  function frame(p,r,sx,sy,fn){
    c.save();c.translate(...p);c.rotate(r);c.scale(sx,sy);fn();c.restore();
  }
  function draw(k,p,r=0,s=1,sx=s){
    const {px,py,w,h}=meta[k];
    frame(p,r,sx,s,()=>c.drawImage(img[k],-px,-py,w,h));
  }
  function haze(p,w,h,rgb,power){
    frame(p,0,w,h,()=>{
      let g=c.createRadialGradient(0,0,0,0,0,1);
      g.addColorStop(0,'rgba('+rgb+','+power+')');g.addColorStop(1,'rgba('+rgb+',0)');
      c.fillStyle=g;c.fillRect(-1,-1,2,2);
    });
  }
  function bar(a,b,w,color){
    c.strokeStyle=color;c.lineCap='round';c.lineWidth=w;
    c.beginPath();c.moveTo(...a);c.lineTo(...b);c.stroke();
  }
  function piston(a,b,w){
    const len=hypot(b[0]-a[0],b[1]-a[1]);
    if(len<1)return;
    frame(a,atan2(b[1]-a[1],b[0]-a[0]),1,1,()=>{
      const metal=c.createLinearGradient(0,-w/2,0,w/2);
      ['#2b1712','#ad6934','#ffeaba','#cca270','#785031','#221b17'].forEach((v,i)=>metal.addColorStop(i/5,v));
      bar([0,0],[len,0],w+4,'#221816');bar([0,0],[len,0],w,metal);
      for(let x=4;x<len-5;x+=15){
        bar([x,-w*.48],[x,w*.48],4,'#39281e');
        bar([x+2,-w*.43],[x+2,w*.43],1.6,'#e1af63');
      }
    });
  }
  // Map a subsection of an atlas sprite to two sockets. Only stretch along the bone.
  function bone(k,a,b,u,v,y0,y1,scale){
    let dx=v[0]-u[0],dy=v[1]-u[1], len=hypot(dx,dy);
    let angle=atan2(dy,dx);
    frame(a,atan2(b[1]-a[1],b[0]-a[0]),hypot(b[0]-a[0],b[1]-a[1])/len,scale,()=>{
      c.rotate(-angle);
      let w=meta[k].w;
      c.drawImage(img[k],0,y0,w,y1-y0,-u[0],y0-u[1],w,y1-y0);
    });
  }
  // Solve for the forward knee from the planted ankle. The spring takes up excess reach.
  function leg(hip,foot){
    const ankle=add(foot,-9,-40);
    const dx=ankle[0]-hip[0],dy=ankle[1]-hip[1],d=hypot(dx,dy);
    const shin=54, thigh=Math.max(96,d-shin+.6);
    const along=(thigh*thigh-shin*shin+d*d)/(2*d);
    const out=sqrt(Math.max(0,thigh*thigh-along*along));
    const knee=add(hip,(dx*along+dy*out)/d,(dy*along-dx*out)/d);
    bone('leg_boot',hip,knee,[66,55],[63,300],0,312,.39);
    bone('leg_boot',knee,ankle,[63,300],[66,437],264,447,.39);
    bone('leg_boot',ankle,foot,[66,437],[90,538],406,559,.39);
  }
  // Sleeve pivots measured at shoulder cap, elbow band and glove cuff.
  function sleeve(shoulder,upper,lower){
    const elbow=local(shoulder,upper,0,65), wrist=local(elbow,lower,0,51);
    bone('sleeve',shoulder,elbow,[102,65],[71,230],0,251,.38);
    bone('sleeve',elbow,wrist,[71,230],[94,348],201,368,.38);
    return wrist;
  }
  function scarf(neck,t,drive){
    frame(neck,.23+.13*drive,.47,.41,()=>{
      const m=meta.scarf;
      for(let x=0;x<m.w;x+=3){
        const a=Math.max(0,1-x/m.px);
        const y=a*a*(22*sin(t*3.4-a*5)+drive*17*sin(t*10-a*6));
        c.drawImage(img.scarf,x,0,3,m.h,x-m.px,-m.py+y,3.45,m.h);
      }
    });
  }
  const W=1280,H=720;
  function scene(t,yaw){
    c.setTransform(canvas.width/W,0,0,canvas.height/H,0,0);
    c.imageSmoothingQuality='high';
    c.drawImage(img.bg_far,-28-18*yaw,-12,W+56,H+22);
    c.drawImage(img.bg_mid,-12-8*yaw,-5,W+24,H+10);
    c.drawImage(img.bg_front,0,0,W,H);
    const g=c.createRadialGradient(590,335,130,600,335,745);
    g.addColorStop(0,'#04181d33');g.addColorStop(.63,'#03131970');g.addColorStop(1,'#020a0df5');
    c.fillStyle=g;c.fillRect(0,0,W,H);
    haze([519,300],365,358,'99,193,191',.14);
    for(let i=0;i<38;i++){
      let x=(i*791+48*sin(t*.5+i))%W, y=H-((i*119+t*(6+i%9))%H);
      c.fillStyle='rgba(255,216,142,'+(.22+.14*sin(i+t))+')';
      c.beginPath();c.arc(x,y,i%4*.42+.38,0,2*PI);c.fill();
    }
  }
  function pose(mode,u,t,view){
    const strike=mode==='thrust'?u:-1, block=mode==='guard'?u:-1, hurt=mode==='hit'?u:-1;
    const load=pulse(strike,0,.18,.18,.31);
    const push=pulse(strike,.17,.32,.39,.93);
    const reach=pulse(strike,.22,.32,.38,.69);
    const brace=pulse(block,0,.27,.79,1.27);
    const impact=pulse(block,.39,.46,.46,.72);
    const hit=pulse(hurt,0,.09,.12,.56), recover=pulse(hurt,.21,.55,.55,.91);
    const breathe=sin(t*2.6), yaw=view*.7+.23*sin(t*1.6)+push*.4-brace*.47;
    scene(t,yaw);
    c.translate(530,583);c.scale(1.04,1.04);
    const back=[-62,7],front=[60,-2];
    haze([18,4],192,24,'0,0,0',.86);
    for(const foot of [back,front])haze(add(foot,21,0),74,10,'0,0,0',1);
    const hip=[-16*load+32*push-11*brace-12*hit-7*impact, -182+2.4*breathe+15*load+13*push+19*brace+6*hit+8*recover];
    const tilt=.045-.14*load+.19*push+.06*brace-.1*impact-.22*hit+.08*recover;
    const socket=(x,y,z=0)=>local(hip,tilt,x+yaw*z,y);
    const neck=socket(3,-158,5),shoulder=socket(49,-122,-8),near=socket(-44,-120,10);
    leg(socket(27,-4,-5),front);
    haze(add(front,9,-94),94,118,'4,19,23',.46);
    leg(socket(-27,-4,5),back);
    scarf(neck,t,push+hit);
    draw('back_thruster',socket(-78,-87,-7),tilt-.12,.367);
    const hand=sleeve(shoulder,-.49-.99*push+.29*load+.26*brace+.22*hit,-1.25-.31*push+.38*brace+.12*hit+.032*breathe);
    const dir=-.32+.28*push+.52*brace-.14*load-.28*hit+.025*breathe;
    const end=local(hand,dir,9+68*reach,0);
    piston(hand,end,24);
    draw('arm_drill',end,dir-PI,.343);
    draw('suit',hip,tilt,.427);
    const core=socket(19,-81,10);
    draw('chest_furnace',core,tilt,.257);
    c.save();c.globalCompositeOperation='screen';
    haze(add(core,0,10),35,53,'255,121,19',.37+.12*breathe+.35*load);
    c.restore();
    // Seal the neck opening, then move the helmet and its three lenses as one.
    for(const [w,col,dy] of [[32,'#311918',5],[26,'#8b251d',5],[6,'#c34125',1]]){
      bar(local(neck,tilt,-41,dy),local(neck,tilt,36,dy+1),w,col);
    }
    const headTilt=.025+.035*sin(t*2)+.08*view+.12*load+.075*push-.18*hit+.09*brace;
    frame(neck,headTilt,1-.035*Math.abs(yaw),1,()=>{
      draw('helmet',[0,0],0,.445);
      draw('visor_eyes',[0,0]);
      c.globalCompositeOperation='screen';
      haze([37+view*2,-50],26,22,'76,238,225',.24+.18*reach);
    });
    const wrist=sleeve(near,.46+.57*push-.44*load-1.55*brace-.27*hit+.024*breathe,
      -.24+.48*push-.34*load-1.55*brace-.5*hit);
    const shield=add(wrist,2+80*brace-12*impact,-4+5*brace);
    piston(wrist,shield,22);
    const spin=.09*sin(t*1.9)+2*PI*ease(.09,1.15,block);
    frame(shield,0,.96-.14*brace+.035*yaw,1,()=>{
      draw('arm_shield',[0,0],spin,.333+.035*brace);
    });
    el('phase').textContent=mode==='thrust'?(u<.18?'沉肩蓄力':u<.40?'肉钻突刺':'收钻回位'):
      mode==='guard'?(u<.27?'提盾':u<.79?'锯盾格挡':'卸力收盾'):
      mode==='hit'?(u<.28?'受击后仰':'稳住重心'):'待机';
  }
  const duration={idle:2.4,thrust:1.24,guard:1.55,hit:1.18};
  const playlist=['idle','thrust','guard','hit'];
  duration.all=playlist.reduce((s,k)=>s+duration[k],0);
  let mode='all',time=1.56,clock=time,playing=true,slow=false,view=0,target=0,prev=0;
  function render(){
    let part=mode,u=time;
    if(mode==='all')for(let key of playlist){
      part=key;
      if(u<duration[key]||key==='hit')break;
      u-=duration[key];
    }
    pose(part,u,clock,view);
    el('clock').textContent=time.toFixed(2)+' s';
    el('seek').value=1000*time/duration[mode];
  }
  function play(on){playing=on;el('pause').textContent=on?'暂停':'播放'}
  el('modes').onclick=e=>{
    if(!e.target.dataset.mode)return;
    mode=e.target.dataset.mode;
    for(let b of el('modes').children)b.setAttribute('aria-pressed',b===e.target);
    time=clock=0;play(true);render();
  };
  el('pause').onclick=canvas.onclick=()=>play(!playing);
  el('slow').onclick=()=>{slow=!slow;el('slow').setAttribute('aria-pressed',slow)};
  el('seek').oninput=e=>{play(false);time=clock=duration[mode]*e.target.value/1000;render()};
  document.onkeydown=e=>{
    if(e.code==='Space'&&e.target.tagName!=='BUTTON'){e.preventDefault();play(!playing)}
  };
  canvas.onpointermove=e=>{target=2*e.offsetX/canvas.clientWidth-1};
  canvas.onpointerleave=()=>{target=0};
  function tick(now){
    const dt=prev?Math.min(.06,(now-prev)/1000):0;prev=now;
    if(playing){
      const step=dt*(slow ? .5 : 1);
      clock+=step;
      time=(time+step)%duration[mode];
      view+=(target-view)*(1-Math.exp(-dt*7));
      render();
    }
    requestAnimationFrame(tick);
  }
  render();requestAnimationFrame(tick);
})().catch(err=>{document.getElementById('phase').textContent='资源加载失败，请检查 V1 素材目录';console.error(err)});
