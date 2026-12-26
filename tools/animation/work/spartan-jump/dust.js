// PS5 F081–100. A short grey wake behind the leading heel, then a curl
// at the trailing toe. Read the two planted positions once, in model space.
function createJumpLanding(T,scene,study,units,camera){
  const root=new T.Group()
  scene.add(root)
  const at=dt=>study.poses[study.rows[study.landing+dt].index].joints
  const rearPose=study.poses[study.rows[study.landing+3].index]
  const front=at(0).legR[2][0],rear=(rearPose.support?.rear??at(3).legL[3])[0]
  const scale=units/study.modelPerHeight
  const grain=n=>Math.abs(Math.sin(n*249.48+12.16)*41819.15)%1
  const puff=new T.IcosahedronGeometry(1,1)
  const colors=['#eee9db','#c9c8bc','#c1c2b9','#ece9df','#a6abb0']
  const dust=[]
  // A lobe is several overlapping low-poly volumes. The near and far
  // fragments travel outwards in depth, while the wake trails towards -X.
  function lobe(count,from,to,start,end,size,travel,rise,flat=false){
    for(let j=0;j<count;j++){
      const i=dust.length,seed=grain(i+80),tint=grain(i+190)
      const m=new T.Mesh(puff,new T.MeshBasicMaterial({
        color:colors[i%colors.length],transparent:true,depthWrite:false,fog:false,toneMapped:false
      }))
      root.add(m)
      const side=j%2?-1:1
      dust.push({m,seed,tint,side,start,flat,
        last:end-(j%4?Math.floor(3*grain(i+239)):0),
        x0:from+(to-from)*grain(i),radius:size*(.52+.48*seed),
        drift:travel*(.67+.56*tint),lift:rise*(.25+.75*grain(i+410))})
    }
  }
  // F081–085. One low connected streak with two heavier ends, no burst
  // ahead of the toe. The source keeps exposing dust while the pose holds.
  lobe(14,front+3,front-19,0,7,11,35,6)
  lobe(10,front-14,rear+15,0,9,5,39,2)
  lobe(10,rear+18,rear+4,0,11,8,37,6)
  // F084 is the new planted stance. The back bank outlasts the first
  // footfall and splits into a flat trail and a few detached curls.
  lobe(13,rear+7,rear-11,3,16,11,43,10)
  // Keep a low dust skirt at the second contact until the foot unloads.
  lobe(9,rear+2,rear-12,3,10,6,6,1,true)
  lobe(10,rear-15,rear-28,5,20,8,53,7)
  lobe(7,rear-1,rear-19,7,19,4,42,22)
  function show(t,enabled,facing){
    const frame=t-study.landing
    root.visible=enabled&&frame>=0&&frame<20
    if(!root.visible)return
    root.scale.set(scale*facing,scale,scale)
    for(const {m,seed,tint,side,start,last,x0,radius,drift,lift,flat} of dust){
      m.visible=frame>=start&&frame<last
      if(!m.visible)continue
      const u=(frame-start)/(last-start),spread=1-(1-u)**2
      const r=radius*(1-.82*u*u)
      const x=x0-drift*spread
      const z=side*(4+seed*7+spread*(8+tint*16))
      const h=r*(flat ? .3 : .59)+Math.sin(Math.PI*u)*lift
      m.position.set(x,h,z)
      m.scale.set(r*(flat?2.55:1.48+.34*seed),r*(flat ? .3 : .44+.21*tint),r)
      m.rotation.set(.2*seed,side*(.18+.4*seed+u*.36),flat?0:.32*Math.sin(u*Math.PI))
      m.material.opacity=(.88-.29*seed)*(1-u*u)
      m.renderOrder=z*camera.position.z+x*facing*camera.position.x>0?110:90
    }
  }
  return {group:root,show}
}
