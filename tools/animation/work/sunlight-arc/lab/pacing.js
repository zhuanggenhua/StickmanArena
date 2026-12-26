// [Godot pose, presentation tick]. Both clocks sample at 60 Hz. Only the
// presentation is stretched. Keep camera cuts and the strike short.
const keys=[
  [0,0],[14,14],[31,39],[38,60],[41,82],[42,83],[50,115],[62,171],
  [63,172],[68,194],[74,222],[76,231],[80,240],[83,249],[84,250],
  [88,257],[89,258],[90,279],[91,283],[92,288],[96,296],[108,357],[115,383],[116,384],
  [121,408],[135,474],[145,504],[175,559],[216,600]
]
export function makeClock(long,contact){
  const cues=long?keys:[[0,0],[216,216]]
  const marks=[],samples=[]
  for(let n=1;n<cues.length;n++){
    const [a,t]=cues[n-1], [b,u]=cues[n]
    for(let f=a;f<=b;f++)marks[f]=Math.round(t+(f-a)*(u-t)/(b-a))
  }
  for(let f=0;f<marks.length;f++){
    const count=f===216?1:marks[f+1]-marks[f]
    for(let k=0;k<count;k++){
      // A held pre-contact pose may span several presentation ticks.
      // Keep every one of them before the first captured hit pose.
      const span=Math.min(1,contact>f?contact-f:1)
      samples.push({pose:f,phase:f+span*k/count,seconds:samples.length/60})
    }
  }
  return {samples,marks,last:samples.length-1}
}
