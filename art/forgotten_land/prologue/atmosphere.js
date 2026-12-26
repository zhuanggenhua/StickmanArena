// Blender plates and hand-animated silhouettes share the original 6720 x 1080 art space.
// Keep the baked panorama available until both new layers have actually decoded.
function createCoast(canvas,base){
  const ctx=canvas.getContext('2d');
  let current=null,previousCamera=-1,previousTime=-1;
  function change(scene){
    if(current?.scene===scene)return;
    canvas.hidden=true;base.style.opacity='';current=null;previousCamera=-1;
    const urls=coastPlates[scene]?.slice();
    if(urls)urls[1]=lensArt[scene];
    if(!urls||!ctx)return;
    const item=current={scene,ready:false};
    Promise.all(urls.map(async url=>{
      const picture=document.createElement('img');picture.src=url;
      await picture.decode();return picture;
    })).then(([far,land])=>{
      if(current!==item)return;
      Object.assign(item,{far,land,ready:true});
      paint(reduced?0:performance.now()/1000);
    }).catch(()=>{if(current===item){current=null;canvas.hidden=true;base.style.opacity=''}});
  }
  const tau=Math.PI*2;
  const fleets=[
    [[710,357,94],[812,326,48],[971,414,207],[1270,372,86],[1390,329,33],[3130,360,81],[3540,407,192],[3900,349,62],[5000,373,95],[5180,317,53],[5370,354,85],[5650,434,203],[5890,380,126],[6015,328,80]],
    [[622,354,74],[1297,342,54],[1465,307,26],[2964,366,91],[3765,334,69],[5024,337,37],[5126,396,113],[5989,331,53]]
  ];
  for(let k=0;k<2;k++){
    const clusters=k?[609,879,1388,3120,3710,5108,5317,5970]:[560,970,1360,3170,3610,3810,5110,5400,5770,5990];
    for(const x of clusters)for(let i=0;i<(k?3:6);i++){
      const h=(x*13+i*23)%36;
      fleets[k].push([x-149+i*55+Math.sin(x+i)*24,292+h,15+h*.76]);
    }
    fleets[k].sort((a,b)=>a[1]-b[1]);
  }
  function shape(color,...points){
    ctx.fillStyle=color;ctx.beginPath();ctx.moveTo(points[0],points[1]);
    for(let i=2;i<points.length;i+=2)ctx.lineTo(points[i],points[i+1]);
    ctx.closePath();ctx.fill();
  }
  function ship(x,y,size,t,s){
    const phase=x*.03+t*(1.1+s*.7+size*.002),wind=Math.sin(phase);
    ctx.save();
    ctx.translate(x+Math.sin(x+t*.16)*(14+size*.13),y+wind*size*(s?.043:.019));
    ctx.scale(size,size);
    ctx.globalAlpha=Math.min(.88,.45+size*.003);
    ctx.fillStyle=s?'#152837':'#422f21';
    for(let j=0;j<5;j++)ctx.fillRect(-.41+j*.046+.05*Math.sin(t*3+j),.008+j*.021,.8-j*.114,.011);
    ctx.rotate(wind*(s?.097:.036));
    shape(s?'#203442':'#3a2519',-.56,-.18,-.37,-.11,.41,-.11,.55,-.21,.45,-.04,.32,0,-.36,0);
    shape('#c89d63',-.53,-.155,-.36,-.105,.42,-.105,.54,-.184,.41,-.085,-.36,-.085);
    ctx.fillRect(-.015,-.74,.018,.65);
    if(size>45){
      shape('#922e17',0,-.73,-.24,-.69+.02*wind,-.13,-.68+.016*wind,0,-.69);
      for(let j=0;j<9;j++)shape('#382820',-.31+j*.078,-.088,-.375+j*.078,.021,-.29+j*.078,-.088);
    }
    shape(s?'#904034':'#a55023',-.028,-.65,-.17,-.44+.014*wind,-.41,-.2,-.03,-.17);
    shape(s?'#532f28':'#833817',-.028,-.65,-.17,-.44+.014*wind,-.03,-.17);
    shape(s?'#a6b5b8':'#fff0c8',.015,-.63,.26,-.32+wind*.022,.405,-.21,.016,-.18);
    shape(s?'#697d86':'#d5b587',.015,-.63,.26,-.32+wind*.022,.016,-.18);
    ctx.restore();
  }
  function flag(x,y,h,t,s){
    // A travelling fold is pinned at the pole. Each ribbon panel has two lit faces.
    const a=t*(4.6+s*2.4)+x, gust=Math.sin(a*.34);
    function point(u,v){
      const phase=a-u*9+v*.64;
      const tear=v>.2&&v<.76?Math.pow((v-.2)/.56,1.1):0;
      const w=12.3+gust*.7-1.65*Math.sin(phase)*u*.48-tear*2.8*u**8;
      return [x-u*w*h,y+h*(v*(8-1.7*u)+u*(-.69+gust*.45)+(.38+u*(.66+s*.53))*Math.sin(phase)*Math.min(1,u*3))];
    }
    for(let j=0;j<28;j++){
      const u=j/28,v=(j+1.13)/28,light=Math.cos(a-u*9);
      const fill='rgb('+Math.round(138+light*43-s*16)+','+Math.round(15+9*light)+',13)';
      shape(fill,...point(u,0),...point(v,0),...point(v,.53),...point(u,.53));
      shape(fill,...point(u,.51),...point(v,.51),...point(v,1),...point(u,1));
      for(const r of [.013,.898])shape('#d49846',...point(u,r),...point(v,r),...point(v,r+.019),...point(u,r+.019));
    }
  }
  function paint(t){
    if(!current?.ready)return;
    if(previousCamera===camera&&Math.abs(t-previousTime)<.024)return;
    previousCamera=camera;previousTime=t;
    const s=Number(current.scene==='StormGates'),near=camera/zoom,w=1920/zoom;
    const far=reduced?near:near*.92+(6720-w)*.04;
    const {far:water,land}=current;
    ctx.setTransform(zoom,0,0,zoom,-far*zoom,-trimY);
    ctx.drawImage(water,0,0);
    // Animate only the water below the shoreline. The alpha of the front pass occludes all wakes.
    const rough=1+s*1.3;
    for(let y=282;y<616;y+=4){
      const f=(y-282)/334;
      const d=rough*(.65+f*3.7)*(Math.sin(.093*y+2.4*t)+.58*Math.sin(.198*y-t*3));
      ctx.drawImage(water,far+d,y,w,4,far,y,w,4.44);
    }
    for(let i=0;i<520;i++){
      const x=(i*2837)%6720;
      if(x<far-120||x>far+w+70)continue;
      const f=(i*.61803+t*(.21+.018*(i%5))*rough)%1;
      const y=285+((i*157)%276)+f*(12+14*s);
      const a=Math.sin(f*Math.PI),width=(4+i%17)*(1+2*s)*(y-243)/150;
      ctx.globalAlpha=a*(.25+.12*(i%4));
      ctx.fillStyle=s?'#d0f9ff':'#fff3cc';
      ctx.fillRect(x-f*45,y,width*a,.55+a*1.29);
      if(s)ctx.fillRect(x+14-f*45,y+3,width*.44*a,1.4);
    }
    ctx.globalAlpha=1;
    for(const [x,y,h] of fleets[s])if(x>far-195&&x<far+w+195)ship(x,y,h,t,s);
    for(let i=0;i<11;i++){
      const x=((817+i*47+Math.sin(i)*91+t*37-far+7410)%2470)-120;
      const y=197+Math.sin(t*.88+i)*13+Math.abs(i-5)*9,flap=Math.sin(i+t*4.6)*6;
      ctx.fillStyle='#3e3530';ctx.globalAlpha=.64;ctx.beginPath();
      for(const side of [-1,1]){
        const u=far+x;ctx.moveTo(u,y+3);
        ctx.quadraticCurveTo(u+side*5,y-5,u+side*13,y+flap);
        ctx.quadraticCurveTo(u+side*7,y-2,u,y+5);
      }
      ctx.fill();
    }
    ctx.globalAlpha=1;
    ctx.setTransform(zoom,0,0,zoom,-camera,-trimY);
    ctx.drawImage(land,0,0);
    // Slowly moving cloud cover. Keep silhouettes, paths and typography out of this pass.
    ctx.save();ctx.translate(near,0);ctx.transform(1,0,-.48,1,0,0);
    for(let n=0;n<2;n++){
      const x=(((n*1950+2800-t*(s?96:51)-near)%3900+3900)%3900)-850;
      const shade=ctx.createLinearGradient(x-526,0,x+526,0);
      shade.addColorStop(0,'#15213700');shade.addColorStop(.43,s?'#08182849':'#2e1c1b32');
      shade.addColorStop(.63,s?'#09162835':'#2e1c1b28');shade.addColorStop(1,'#15213700');
      ctx.fillStyle=shade;ctx.fillRect(x-526,0,1052,1080);
    }
    ctx.restore();
    const standards=[[555,305,13.8],[2684,247,16.4],[5421,295,15.4],[5872,344,10.2]];
    for(const [i,[ox,oy,h]] of standards.entries()){
      const [x,y]=lensData[current.scene].flags[i];
      if(x<near-4||x>=near+w+248)continue;
      ctx.save();ctx.translate(x,y);
      ctx.transform(1,0,-(x-3360)*Math.tan(27*Math.PI/180)/7200,1,0,0);
      flag(0,0,h,t+i*.27,s);ctx.restore();
    }
    if(canvas.hidden){canvas.hidden=false;base.style.opacity='0'}
  }
  return {change,paint};
}

// Each exit is anchored in its own plate. Height and width are in projected pixels.
const doorways={
  ridge:[6322,451,274,91],storm:[6322,451,274,91],
  court:[6352,493,296,100],mist:[6346,437,201,88],
  sea:[6370,492,260,77],rail:[6288,486,245,88]
};
function paintDoor(t){
  const canvas=$('#rift');
  if(canvas.hidden)return;
  const c=canvas.getContext('2d'),[,,h,w]=doorways[state.story.id];
  const last=state.region===3;
  const color=last?'#ffb856':'#67eeff',light=last?'#fff0bc':'#c6faff';
  c.clearRect(0,0,480,520);c.save();c.translate(240,410);
  // Pivot around the ground contact, then discard the shear at frame end.
  const lens=lensData[state.story.image],x=nodePoint('threshold')[0]/zoom;
  c.transform(1,0,-(x-lens.width/2)*Math.tan(lens.angle*Math.PI/180)/lens.f,1,0,0);
  const awake=state.node==='summit'||state.node==='threshold';
  if(!awake){
    glow(c,0,-3,65,11,color,.48);
    glow(c,0,-26,19,43,light,.38);
    c.restore();return;
  }
  const a=reduced?1:Math.min(1,Math.max(0,(t-doorTime)*1.46));
  const open=1-(1-a)**3,breath=.94+.06*Math.sin(t*2.5);
  c.scale(.06+.94*open,.38+.62*open);
  glow(c,0,-h*.47,w*2.38,h*.99,color,breath*.78);
  glow(c,0,6,w*1.87,27,color,.82);
  glow(c,0,0,w*1.26,9,'#fffae0',.95);
  // Broken edges echo the first gate in the Verge, with both tips fixed in place.
  const left=[0,.23,.28,.52,.46,.63,.85,.7,.38,.31,0];
  const right=[0,.41,.44,.69,.81,.57,.68,.36,.29,.21,0];
  c.beginPath();c.moveTo(0,-h);
  for(const side of [1,-1])for(let i=1;i<=10;i++){
    const j=side>0?i:10-i,f=j/10;
    const x=w*((side>0?right[j]:-left[j])*breath+.069*Math.sin(4*t+j*1.81)*Math.sin(f*Math.PI));
    c.lineTo(x,h*(f-1));
  }
  const fill=c.createLinearGradient(0,-h,0,0);
  fill.addColorStop(0,'#ffffff');fill.addColorStop(.42,light);fill.addColorStop(.71,color+'b3');fill.addColorStop(1,'#ffffe6');
  c.globalAlpha=.95;c.fillStyle=fill;c.fill();
  c.lineWidth=2.4;c.strokeStyle='#fffde9';c.stroke();
  c.save();c.clip();
  glow(c,0,-h*.46,w*.37,h*.61,'#ffffff',.96);
  for(let i=0;i<13;i++){
    const f=(i*.47+t*.45)%1;
    c.globalAlpha=Math.sin(f*Math.PI)*.68;c.fillStyle='#ffffff';
    c.fillRect(Math.cos(14*i)*w*.51,-f*h,1+i%3,18+i%7*9);
  }
  c.restore();
  for(let i=0;i<31;i++){
    const f=(i*.381+t*(.26+i%4*.05))%1;
    const x=w*(1-f*.64)*Math.sin(i*6.96+t*.74);
    shard(c,x,-h*f,2+i%5,.12,light,Math.sin(f*Math.PI));
  }
  c.restore();
}
