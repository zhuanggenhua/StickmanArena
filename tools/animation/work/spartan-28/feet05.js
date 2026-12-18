// Extend the embedded project copy only. A neutral ankle reproduces the
// old shin transform exactly, including the original idle/walk/run clips.
function bindAnkles05(rigidToe=false){
  return [[42,25,'left'],[41,29,'right']].map(([node,parent,side])=>{
    const part=rig.draw.find(o=>o.node===node),mesh=meshes[part.mesh];
    if(part.targets.length!==2||part.targets[1]!==parent||mesh.bones.length!==2)
      throw Error('Unexpected 05_03 calf binding');
    const [a,b]=mesh.bones;
    const bind=compose(matrix(a.p,a.r),matrix(b.p,b.r));
    const origin=[19,25],offset=point(inverse(bind),...origin),rotation=-a.r-b.r;
    const id=rig.nodes.length,name=side+' ankle';
    rig.nodes.push({name,path:rig.nodes[parent].path+'/'+name,parent,
      p:offset.map(x=>x/mesh.ppu),r:rotation,s:[1,1],active:true});
    part.targets.push(id);
    mesh.bones.push({parent:1,p:offset,r:rotation});
    // Split the long calf-to-toe triangles at the ankle. Keep the original
    // UV boundary and let the forefoot turn as one piece.
    if(mesh.points.length!==25)throw Error('Unexpected calf topology');
    const edge=y=>[91+(37.989-91)*(y-5.617559)/(70.183-5.617559),y];
    mesh.points.push([38,25],[38,49],edge(25),edge(49));
    const triangles=[];
    for(let i=0;i<mesh.indices.length;i+=3){
      const face=mesh.indices.slice(i,i+3);
      switch(face.join(',')){
        case '0,3,1': triangles.push(0,25,1);break;
        case '0,21,3': triangles.push(0,21,25);break;
        case '3,21,20': triangles.push(3,26,20,26,25,20,25,21,20);break;
        case '1,3,2': triangles.push(1,25,27,1,27,2,25,26,28,25,28,27,26,3,28);break;
        default: triangles.push(...face);
      }
    }
    mesh.indices=triangles;
    mesh.points.forEach(([x,y],i)=>{
      if(y>=65)return;
      const blend=rigidToe?(x>40?1:(65-y)/34):(46-y)/38;
      const u=Math.max(0,Math.min(1,blend)),w=u*u*(3-2*u);
      mesh.weights[i]=w===1?[[2,1]]:[[1,1-w],[2,w]];
    });
    return {id,parent,side,mesh,origin};
  });
}
const ankles05=bindAnkles05();
function aimAnkle05(p,ankle,pitch){
  const m=inverse(worldOf(rig,p).world[ankle.parent]);
  const a=pitch*radians,x=(ankle.side==='left'?-1:1)*Math.cos(a),y=-Math.sin(a);
  p[ankle.id].r=Math.atan2(m[1]*x+m[3]*y,m[0]*x+m[2]*y)/radians;
}
// 05_03 uses a single shin/foot sprite on each side. Apply only to a
// fresh solved pose, before skinning. Screen directions assume unmirrored root.
function setFootFacing05(pose,{left=1,right=1}={}){
  for(const [bridge,side] of [[24,left],[28,right]]){
    if(side===1)continue;
    if(side!==-1)throw Error('Expected foot facing -1 or 1');
    const child=bridge+1;
    if(rig.nodes[child].parent!==bridge || Math.abs(pose[child].p[1])>1e-5)
      throw Error('Incompatible 05_03 shin binding');
    pose[bridge].s[1]*=-1;
    pose[child].r*=-1;
  }
}
