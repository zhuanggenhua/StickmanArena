// One unit is the distance to contact. The visual front keeps travelling
// while the contact event and its explosion stay at the opponent.
export const releaseFrame=80
export function travel(frame,contactFrame){
  const leg=contactFrame-releaseFrame
  if(!(leg>0))throw Error('命中必须晚于放出')
  const approach=Math.max(0,(frame-releaseFrame)/leg)
  // Reverse cut replays the approach from the receiving side. Only the
  // presentation rewinds here. The combat clock still crosses contact once.
  if(frame<89)return 1-Math.pow(1-Math.min(approach,1),1.78)
  const u=Math.max(0,(frame-89)/(contactFrame-89))
  return u<1?u*u:1+2.65*(approach-1)
}

