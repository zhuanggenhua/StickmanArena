// Run after ninja05.py. Exercise the actual embedded preview rig without a DOM.
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const html = fs.readFileSync(path.join(__dirname,'../../outputs/ninja-amaterasu.html'),'utf8');
const js = html.split('</script><script>').pop();
const end = js.indexOf('// Archived cast');
if (end < 0 || !html.includes('value="v6"')) throw Error('Rebuild the preview first');
const frames=[], topology={};
vm.runInNewContext(js.slice(0,end)+'\n('+check.toString()+')()', {console,frames,topology});
if(process.argv.includes('--pixels')){
  const run=require('node:child_process').spawnSync('python',['-X','utf8',path.join(__dirname,'check-knees.py')],{
    input:JSON.stringify({frames,topology}),stdio:['pipe','inherit','inherit']});
  if(run.error)throw run.error;
  if(run.status!==0)process.exit(1);
}

function check(){
  const geo = castGeometry(Object.fromEntries(Object.entries(meshes).map(([k,m])=>[k,meshData(m,textures[m.texture])])));
  const feet = new Map();
  const angle=([x,y],[X,Y])=>Math.atan2(X-x,Y-y)/radians;
  let maxError=0, maxSlip=0,maxGap=0;
  for(let i=0;i<=300;i++){
    const t=i/60;
    const f=drawables(rig,ninjaCast(t,true,true,true,true,true),geo);
    const legs=f.pieces.filter(o=>o.part.node>=39&&o.part.node<=42);
    if(!i)for(const {part,mesh} of legs){
      topology[part.node]={indices:mesh.indices,uv:mesh.vertices.map(v=>
        v.uv.map((value,j)=>value*textures[mesh.texture].size[j]-mesh.rect[j]))};
    }
    frames.push(Object.fromEntries(legs.map(o=>[o.part.node,o.vertices.map(screen)])));
    for(const [,a,b] of kneeCaps){
      const [x,y]=screen(a(f.world)),[u,v]=screen(b(f.world));
      maxGap=Math.max(maxGap,Math.hypot(x-u,y-v));
    }
    // Midpoints between opposite edges of the original 05_03 leg meshes.
    function center(id,a,b){
      const vs=f.pieces.find(o=>o.part.node===id).vertices;
      return screen(vs[a].map((v,k)=>(v+vs[b][k])/2));
    }
    const pts=legStudy(t);
    for(const side of [0,1]){
      const thigh=39+side, shin=42-side, k=side*8;
      const shoe=legs.find(o=>o.part.node===shin);
      const [a,b,c,d]=shoe.vertices.slice(-4).map(screen);
      const length=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
      const size=[length(a,b),length(b,c),length(c,d),length(d,a),length(a,c),length(b,d)];
      if(!feet.has(shin))feet.set(shin,size);
      const dir=Math.atan2(b[1]-a[1],(side?1:-1)*(b[0]-a[0]));
      if(size.some((v,j)=>Math.abs(v-feet.get(shin)[j])>.001) ||
         Math.abs(dir-legPlan(t,side).pitch)>.001)throw Error('Foot shape or axis drift at '+t);
      const upper=angle(center(thigh,10,15),center(thigh,5,20));
      const lower=angle(center(shin,9,14),center(shin,4,19));
      const expected=[angle(pts.slice(k),pts.slice(k+2)),angle(pts.slice(k+2),pts.slice(k+4))];
      const [x,y]=screen(point(f.world[ankles05[side].id],0,0));
      maxSlip=Math.max(maxSlip,Math.abs(x-(side?289:227)),Math.abs(y-legPlan(t,side).y));
      maxError=Math.max(maxError,Math.abs(upper-expected[0]),Math.abs(lower-expected[1]));
      if(i===48||i===120) console.log(t,side,[upper,lower],expected);
    }
  }
  console.log({maxError,maxSlip,maxGap});
  if(!(maxError<1 && maxSlip<0.01 && maxGap<0.01)) throw Error('Stance regression');
}
