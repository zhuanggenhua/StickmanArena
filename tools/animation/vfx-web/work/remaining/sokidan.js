/* Reference-driven control commands. A direction is issued before its flight leg. */
(()=>{
  const root=new URL("art/",document.currentScript.src),art={};
  const asset=name=>{const url=new URL(name,root);url.searchParams.set("v",window.remainingRevision);return url;};
  const names=["shield","ki-gold-strip"];
  let motion;
  async function load(name,file=name+".webp") {const im=art[name]=new Image();im.src=asset(file);await im.decode();}
  window.sokidanReady=new URLSearchParams(location.search).get("id")!=="112"?Promise.resolve():(async()=>{
    motion=await fetch(asset("sokidan/motion.json")).then(r=>r.json());
    const frames=[...Object.keys(motion.poses),...motion.prep.map((_,i)=>"prep-"+String(i).padStart(2,"0")),
      ...motion.transitions.flatMap(([a,b])=>[1,2,3].map(i=>`between-${a}-${b}-${i}`))];
    await Promise.all([...names.map(n=>load(n)),...frames.map(n=>load(n,"sokidan/"+n+".webp"))]);
  })();
  const sat=v=>Math.max(0,Math.min(1,v)),mix=(a,b,u)=>a+(b-a)*u;
  const smooth=v=>{v=sat(v);return v*v*(3-2*v);};
  function solve(s,time){
    const dir=s.target>=s.x?1:-1,speed=2500,release=1,lead=.04,dt=1/240;
    const hits=[],commands=[],trail=[];
    function foe(at){
      let x=s.target,y=s.y;
      if(!hits.length){
        if(s.targetMotion==="jump")y-=94*Math.sin(Math.PI*sat((at-.95)/1.12));
        if(s.targetMotion==="run")x+=dir*46*Math.sin(Math.max(0,at-.8)*4);
        if(s.mode==="miss")y-=92*Math.sin(Math.PI*sat((at-release+.18)/.9));
      }else{
        const age=at-hits[0].at;
        y-=57*Math.sin(Math.PI*sat(age/1.75));
        for(const hit of hits){const a=at-hit.at;if(a>=0){x+=hit.dx*9*(1-Math.exp(-a/.025))*Math.exp(-a/.32);y-=5*(1-Math.exp(-a/.025))*Math.exp(-a/.25);}}
        if(hits.length===6){const a=at-hits[5].at;x+=dir*60*(1-Math.exp(-a/.14));}
      }
      return {x,y};
    }
    let p={x:s.x+dir*50,y:s.y-66},v={x:dir,y:0},pending=null,turn=null,leg="strike",aim=null,misses=0,done=false,lastHit=-10;
    const command=(at,kind,to)=>{
      const dx=to.x-p.x,dy=to.y-p.y,n=Math.hypot(dx,dy)||1;
      const pose=Math.abs(dy)>Math.abs(dx)*.45?(dy<0?"up":"down"):"cast";
      const cmd={at,activate:at+lead,kind,to:{...to},v:{x:dx/n,y:dy/n},pose};
      commands.push(cmd);pending=cmd;
    };
    const victim=foe(release);
    command(release-lead,"strike",{x:victim.x-dir*12,y:victim.y-65});
    trail.push({...p,at:release});
    const slots=[[85,-16],[-100,-160],[110,-155],[-116,-120],[-125,-65]];
    for(let at=release;at<time-1e-8;){
      const step=Math.min(dt,time-at),next=at+step;
      if(pending&&at>=pending.activate-1e-8){
        leg=pending.kind;aim=pending.to;
        turn={at,from:Math.atan2(v.y,v.x)};pending=null;trail.length=0;
      }
      if(turn){
        const desired=Math.atan2(aim.y-p.y,aim.x-p.x),delta=Math.atan2(Math.sin(desired-turn.from),Math.cos(desired-turn.from));
        const u=smooth((at-turn.at)/.022),angle=turn.from+delta*u;v={x:Math.cos(angle),y:Math.sin(angle)};
        if(u===1){turn=null;trail.length=0;}
      }
      const nx=p.x+v.x*speed*step,ny=p.y+v.y*speed*step,f=foe(next),before=foe(at);
      if(!done&&!pending&&leg==="strike"&&s.mode!=="miss"&&at-lastHit>.06){
        const block=s.mode==="block",cx=f.x-dir*(block?34:12),cy=f.y-(block?53:65),rx=block?42:29,ry=block?48:29;
        const ax=(p.x-(before.x-dir*(block?34:12)))/rx,ay=(p.y-(before.y-(block?53:65)))/ry;
        const dx=(nx-cx)/rx-ax,dy=(ny-cy)/ry-ay,A=dx*dx+dy*dy,B=2*(ax*dx+ay*dy),C=ax*ax+ay*ay-1,D=B*B-4*A*C;
        const u=C<=0?0:A>0&&D>=0?(-B-Math.sqrt(D))/(2*A):Infinity;
        if(u>=0&&u<=1){
          const when=at+step*u,px=mix(p.x,nx,u),py=mix(p.y,ny,u);
          hits.push({at:when,x:px+v.x*14,y:py+v.y*14,angle:Math.atan2(v.y,v.x),dx:v.x});lastHit=when;
          if(block){done=true;p={x:px,y:py};break;}
          if(hits.length===6){done=true;leg="exit";v={x:dir,y:0};}
          else{const q=slots[hits.length-1];command(when,"position",{x:f.x+dir*q[0],y:Math.max(78,f.y+q[1])});}
        }
      }
      p={x:nx,y:ny};at=next;trail.push({...p,at});while(trail.length>1&&trail[0].at<at-.075)trail.shift();
      if(!done&&!pending&&!turn&&leg==="position"&&aim){
        const passed=(aim.x-p.x)*v.x+(aim.y-p.y)*v.y;
        if(passed<8){const f=foe(at);command(at,"strike",{x:f.x-dir*12,y:f.y-65});}
      }else if(!done&&!pending&&!turn&&leg==="strike"&&aim&&hits.length<6&&s.mode!=="miss"){
        const passed=(aim.x-p.x)*v.x+(aim.y-p.y)*v.y;
        if(passed< -42&&at-lastHit>.1&&misses<1){misses++;const f=foe(at);command(at,"strike",{x:f.x-dir*12,y:f.y-65});}
      }
      if(p.x< -110||p.x>1070||p.y< -90||p.y>470)break;
    }
    return {p,v,hits,commands,trail,foe:foe(time),dir,release};
  }
  window.drawSokidan=(s,t)=>{
    const {ctx:c,x,y}=s,q=solve(s,t),{dir,hits,commands}=q;
    s.sokidanHits=hits.map(h=>h.at);s.sokidanCommands=commands;s.effectEvents={thirdContact:hits[2]?.at??Infinity,fourthContact:hits[3]?.at??Infinity,fifthContact:hits[4]?.at??Infinity,prepare:.15,release:q.release,firstContact:hits[0]?.at??Infinity,secondContact:hits[1]?.at??Infinity,contact:hits[5]?.at??Infinity,impactEnd:hits[5]?hits[5].at+.22:Infinity};
    function body(name,px,py,face=dir,flash=0){
      if(name==="idle"){s.fighter(px,py,"idle",{flip:face<0,flash});return;}
      const im=art[name];c.save();c.translate(px,py);c.scale(face,1);
      c.drawImage(im,-75.6,-150.78,151.2,151.2);
      if(flash>0){c.globalAlpha=flash;c.filter="brightness(0) invert(1)";c.drawImage(im,-75.6,-150.78,151.2,151.2);}c.restore();
    }
    function glowBall(px,py,w){
      const f=Math.floor(t*24)%21;c.save();c.shadowColor="#ffc12e";c.shadowBlur=9;
      c.drawImage(art["ki-gold-strip"],f*192,0,192,192,px-w/2,py-w*126/192,w,w);c.restore();
    }
    function comet(px,py,angle,size=1){
      c.save();c.translate(px,py);c.rotate(angle);c.scale(size,size);
      c.shadowColor="#ffbd27";c.shadowBlur=14;c.fillStyle="#ff9e1b";
      c.beginPath();c.moveTo(-48,0);c.bezierCurveTo(-15,-5,-8,-18,7,-14);c.bezierCurveTo(27,-11,27,12,7,15);c.bezierCurveTo(-10,17,-15,4,-48,0);c.fill();
      c.fillStyle="#fff5ba";c.beginPath();c.moveTo(-38,0);c.bezierCurveTo(-10,-3,-4,-12,8,-11);c.bezierCurveTo(23,-8,22,10,7,11);c.bezierCurveTo(-6,12,-9,3,-38,0);c.fill();
      c.fillStyle="#fff";c.beginPath();c.moveTo(-22,0);c.bezierCurveTo(-3,-3,0,-9,8,-8);c.bezierCurveTo(19,-7,19,7,8,8);c.bezierCurveTo(0,9,-4,3,-22,0);c.fill();c.restore();
    }
    function between(a,b,u){
      if(a===b||u>=1)return b;if(u<=0)return a;
      return `between-${a}-${b}-${Math.min(3,Math.floor(u*4)+1)}`;
    }
    const reaction=i=>i===0?"hit-front":i===1?"hit-up":i===3?"hit-side":i===5?"blown":"hit-down";
    const recent=hits.at(-1),age=recent?t-recent.at:Infinity;
    const final=hits.length===6,stunned=recent&&(!final||age<.55),f=q.foe;
    let targetPose="idle";
    if(recent){
      const from=hits.length>1?reaction(hits.length-2):"idle",to=reaction(hits.length-1);
      targetPose=between(from,to,age/.075);
      if(final&&age>=.5)targetPose=age<.65?between("blown","land",(age-.5)/.15):between("land","idle",(age-.65)/.18);
    }
    if(!hits.length&&f.y<y-.5)targetPose="jump";
    if(!hits.length&&s.targetMotion==="run"&&t>.8)targetPose=Math.floor(t*10)%2?"run-a":"run-b";
    if(s.mode==="block")targetPose="idle";
    body(targetPose,f.x,f.y,-dir,recent?.at<=t&&age<.06?.18*(1-age/.06):0);
    if(s.mode==="block"){const w=55,h=w*156/128;c.drawImage(art.shield,f.x-dir*34-w/2,f.y-53-h/2,w,h);}
    const endTime=final?recent.at+.52:s.mode==="block"&&recent?recent.at+.5:s.mode==="miss"?1.8:Infinity;
    let pose="idle",prepIndex=Math.min(30,Math.floor(t*30));
    if(t<q.release)pose=t===0?"idle":"prep-"+String(prepIndex).padStart(2,"0");
    else if(t>=endTime)pose=between(commands.at(-1)?.pose??"cast","idle",(t-endTime)/.15);
    else{
      const cmd=commands.at(-1),prev=commands.at(-2);
      pose=cmd?between(prev?.pose??"cast",cmd.pose,(t-cmd.at)/.055):"cast";
    }
    body(pose,x,y);
    if(t>=.24&&t<q.release){
      const wrist=motion.prep[prepIndex].wrist;
      const px=x+dir*((wrist[0]-360)*.21+4),py=y+(wrist[1]-718)*.21-14,w=mix(10,54,smooth((t-.24)/.16));
      glowBall(px,py,w);
    }
    if(t>=q.release&&s.mode!=="block"||t>=q.release&&!hits.length){
      const points=q.trail;
      if(q.p.x>-90&&q.p.x<1050&&q.p.y>-60&&q.p.y<450){
        if(points.length>1&&!commands.some(cmd=>t>=cmd.activate&&t<cmd.activate+.035)){
          for(const [width,color] of [[6,"#ff9f2866"],[2,"#fff9dccc"]]){
            c.beginPath();c.moveTo(points[0].x,points[0].y);for(const p of points.slice(1))c.lineTo(p.x,p.y);c.strokeStyle=color;c.lineWidth=width;c.lineCap="round";c.stroke();
          }
        }
        comet(q.p.x,q.p.y,Math.atan2(q.v.y,q.v.x));
      }
    }
    for(let i=0;i<hits.length;i++){
      const h=hits[i],a=t-h.at;if(a<0||a>.17)continue;
      const u=a/.17,power=Math.sin(Math.PI*Math.min(1,u*1.6))*(1-u*.4),big=i===5?1.7:1;
      c.save();c.translate(h.x,h.y);c.rotate(h.angle);c.globalAlpha=1-u;
      c.scale(big,big);c.fillStyle="#fffdf0";c.shadowColor="#ffb52d";c.shadowBlur=18;
      c.beginPath();c.moveTo(-30,-3);c.bezierCurveTo(-8,-1,10,-5,40,-12);
      c.bezierCurveTo(21,1,10,6,-20,6);c.bezierCurveTo(-8,2,-16,1,-30,-3);c.fill();
      c.strokeStyle="#ff8b1d";c.lineWidth=7*(1-u);c.beginPath();c.moveTo(-28,-6);c.bezierCurveTo(-10,-22,13,-26,31,-18);c.stroke();
      c.strokeStyle="#fff7cf";c.lineWidth=3.2*(1-u);c.beginPath();c.moveTo(-19,5);c.bezierCurveTo(-5,20,12,23,28,18);c.stroke();
      c.shadowColor="#ffb52d";c.shadowBlur=9;
      for(const [end,bend,w] of [[[-52,-32],[-21,-5],5],[[63,-19],[22,-3],6],[[49,36],[15,3],4]]){
        const k=.65+u;c.beginPath();c.moveTo(0,0);c.quadraticCurveTo(bend[0]*k,bend[1]*k,end[0]*k,end[1]*k);c.strokeStyle=i===5?"#fff7c5":"#ffe89b";c.lineWidth=w*(1-u);c.stroke();
      }
      c.restore();
    }
  };
})();
