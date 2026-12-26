// Both events are anchored at the take-off spot in world space.
// Front/back order is determined again when the arena camera rotates.
function createJumpLanding(T,scene,study,units,studyCamera){
  const group=new T.Group()
  scene.add(group)
  group.scale.setScalar(units/1.9)
  const noise=i=>Math.abs(Math.sin(44.31+i*128.471)*23816.94)%1
  const puff=new T.IcosahedronGeometry(1,0)
  const point=new T.BufferGeometry()
  point.setAttribute('position',new T.Float32BufferAttribute([
    -1,0,0, 1,0,0, .28,1,0, 0,0,-.8, 0,0,.8, .28,1,0
  ],3))
  const parts=[]
  function add(geo,color,update){
    const mat=new T.MeshBasicMaterial({color,transparent:true,depthWrite:false,
      side:T.DoubleSide,fog:false,toneMapped:false})
    const mesh=new T.Mesh(geo,mat)
    group.add(mesh)
    parts.push({mesh,update})
  }
  // F18–24. Irregular fans with a low opaque centre and narrow tips.
  for(let i=0;i<44;i++){
    const a=i*2.4,x=Math.cos(a),z=Math.sin(a),h=21+noise(i)*40
    add(point,i%3?'#ffffff':'#c7d0dc',(m,k)=>{
      if(k<0||k>6)return false
      const second=k>=4
      m.position.set(x*(second?49:21),1,z*(second?39:14))
      m.rotation.set(.55*z,0,-.72*x)
      m.scale.set(second?5:10,(second?.63:1)*h,8)
      m.material.opacity=second?.82:.98
      return true
    })
  }
  // F25–30. The solid wedges break into small grey and white puffs.
  for(let i=0;i<60;i++){
    const a=i*2.4,x=Math.cos(a),z=Math.sin(a),v=noise(i+100)
    add(puff,i%4?'#fffefa':'#b8c4d4',(m,k)=>{
      if(k<7||k>13)return false
      const fade=k>=11
      const r=59+v*18+(fade?7:0)
      m.position.set(r*x,6+Math.pow(Math.abs(x),5)*v*32+noise(i)*8,z*r*.84)
      m.scale.setScalar((4+noise(i)*6)*(fade?.57:1))
      m.material.opacity=fade?.76:.93
      return true
    })
  }
  // F72 (first by presentation timestamp) through F83. Broken, shallow
  // gold arcs grow at the toes, fray, then vanish. No vertical column.
  for(let i=0;i<148;i++){
    const a=i*2.4,x=Math.cos(a),z=Math.sin(a),v=noise(i+600),u=noise(i+900)
    add(puff,i%3?'#fff3c3':'#efb361',(m,k,j)=>{
      if(j<0||j>=15)return false
      const phase=j<2?0:j<6?1:j<11?2:3
      if(v<([.66,.46,.16,.72][phase])*(1.45-.98*x*x))return false
      const r=[82,92,102,112][phase]+u*7
      const fade=phase===3?.58:1
      m.position.set(r*x,2+Math.pow(x,6)*u*(phase===2?30:17),r*z*.91)
      m.rotation.set(0,-a,0)
      m.scale.set(1+v*2,1+u*3.6,fade*(1+v*5))
      m.material.opacity=fade
      return true
    })
  }
  for(let i=0;i<38;i++){
    const side=i%2?1:-1,v=noise(1523+i),z=noise(536+i)
    add(point,i%4?'#fff5cf':'#ffbb71',(m,k,j)=>{
      if(j<0||j>=11||j<2&&v<.67)return false
      const spread=j<2?79:j<6?88:97
      m.position.set(side*(spread+7*v-10*z),1,98*(z-.5))
      m.rotation.z=-side*(.53+v*.44)
      m.scale.set(1+v,4+v*(j<6?18:30),1.5)
      m.material.opacity=.9
      return true
    })
  }
  return {group,show(t,enabled,facing){
    group.visible=enabled
    if(!enabled)return
    group.scale.x=Math.abs(group.scale.x)*facing
    for(const {mesh,update} of parts){
      mesh.visible=update(mesh,t-study.lift,t-study.landing)
      const yaw=studyCamera.rotation.y
      mesh.renderOrder=mesh.position.z*Math.cos(yaw)+mesh.position.x*facing*Math.sin(yaw)>0?110:90
    }
  }}
}
