function traceSource(ctx,idx){
 const p=trace.poses[trace.exposures[idx]]
 ctx.save();ctx.setTransform(530/94,0,0,750/133,35,0);ctx.lineJoin='round';ctx.lineCap='round'
 function path(color,points,dashed=false){
  ctx.setLineDash(dashed?[1.6,1.3]:[]);ctx.beginPath();ctx.moveTo(...points[0])
  for(const v of points.slice(1))ctx.lineTo(...v)
  ctx.strokeStyle='#091123dc';ctx.lineWidth=1.25;ctx.stroke();ctx.lineWidth=.62;ctx.strokeStyle=color;ctx.stroke()
  ctx.setLineDash([])
  for(const v of points){ctx.beginPath();ctx.arc(...v,1.04,0,2*Math.PI);ctx.fillStyle=color;ctx.fill();ctx.strokeStyle='#101522';ctx.lineWidth=.37;ctx.stroke()}
 }
 path('#fff',[p.head,p.neck,p.hip],true)
 path('#fff',[p.low[0],p.neck,p.high[0]],true)
 path('#ffe686',[p.hip,...p.left],true);path('#b7edff',[p.hip,...p.right],true)
 path('#ff9985',p.low.slice(0,2),true);path('#ff9985',p.low.slice(1))
 path('#78deff',p.high)
 ctx.restore()
}
