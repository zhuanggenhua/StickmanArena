(() => {
  'use strict';
  const clamp=x=>Math.max(0,Math.min(1,x));
  const smooth=(a,b,t)=>{const u=clamp((t-a)/(b-a));return u*u*(3-2*u);};
  const layout={casterX:245,targetX:749,ground:318};
  function createTrack(initialX=layout.targetX){
    let points=[{time:0,x:initialX}],revision=0;
    return {
      at(time){let x=points[0].x;for(const p of points){if(p.time>time)break;x=p.x;}return {x,ground:layout.ground,z:18};},
      set(time,x){if(!Number.isFinite(time)||!Number.isFinite(x))return;
        points=points.filter(p=>p.time<time);if(!points.length&&time>0)points.push({time:0,x:initialX});
        points.push({time:Math.max(0,time),x:Math.max(330,Math.min(840,x))});revision++;},
      reset(){points=[{time:0,x:initialX}];revision++;},
      get revision(){return revision;},get points(){return points.map(p=>({...p}));},
    };
  }
  function createCast({targetAt,igniteAt=.72,releaseAt=2.65,ignitionFlash=false}={}){
    if(typeof targetAt!=='function')throw Error('A target resolver is required');
    let release=releaseAt,revision=0;
    return {
      sample(time){
        const age=time-igniteAt,origin=targetAt(igniteAt),target=targetAt(time);
        const growth=smooth(0,.14,age),end=smooth(release,release+.66,time);
        const canceled=release<=igniteAt;
        const power=canceled?0:growth*(1-end);
        const residue=canceled?0:growth*(1-smooth(release+.30,release+1.30,time));
        const flash=canceled||!ignitionFlash?0:smooth(.10,.14,age)*(1-smooth(.24,.34,age));
        return {time,age,igniteAt,releaseAt:release,power,residue,flash,exit:end,
          body:[target.x,target.ground,target.z],ground:[origin.x,origin.ground,origin.z],
          target,active:power>.001||residue>.001};
      },
      stop(time){release=Math.min(release,time);revision++;},
      reset(){release=releaseAt;revision++;},
      get revision(){return revision;},
    };
  }
  window.AmaterasuModel={layout,createTrack,createCast,duration:4.6,
    phases:[{time:0,label:'准备'},{time:.72,label:'目标起燃'},{time:1.2,label:'包裹成形'},
      {time:1.65,label:'持续燃烧'},{time:2.65,label:'解除状态'},{time:3.15,label:'火舌破散'},{time:4.5,label:'残焰消退'}]};
})();
