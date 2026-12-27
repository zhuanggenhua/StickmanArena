/** Bake the mouth-local inflow. At 20 Hz, frame zero is cast time .40s. */
const { chromium } = require('playwright');
const fs = require('node:fs');
async function bake() {
  const browser = await chromium.launch({channel:'msedge',headless:true});
  try {
    const page = await browser.newPage();
    const png = await page.evaluate(() => {
      const sheet = document.createElement('canvas');
      sheet.width=480*6; sheet.height=400*6;
      const ctx=sheet.getContext('2d');
      let seed=197;
      function rand(){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return seed/4294967296}
      // Charge frames 0–3: in projected space the specks above and below
      // travel in opposite vertical directions. Some cross the visible disc.
      // Positions are relative to the ball, with the source shot mirrored.
      for (let i=0;i<75;i++) {
        const birth=Math.floor(i/2)-7, life=8+Math.floor(rand()*5);
        const sector=i%5;
        const angle=[-1.62,1.57,Math.PI,2.13,-2.35][sector]+(rand()-.5)*1.15;
        const distance=96+rand()*23;
        const x0=distance*Math.cos(angle), y0=distance*Math.sin(angle)*.86;
        const x1=rand()*43-16, y1=rand()*37-18;
        const size=1.65+rand()*1.25, blue=rand()<.58;
        for(let k=0;k<life;k++){
          const f=birth+k, u=k/life;
          if(f<0||f>=34)continue;
          const x=x0+(x1-x0)*u, y=y0+(y1-y0)*u;
          const r=size*(1-.32*u);
          ctx.save();
          ctx.translate(f%6*480+319,Math.floor(f/6)*400+200);
          ctx.scale(1.5,1.5);
          ctx.translate(x,y);
          ctx.globalAlpha=Math.min(.82,(f+1)/5,(34-f)/6,(k+1)/3,(life-k)/3);
          // Dark pigment with a soft blue rim. No specular highlights or trails.
          const g=ctx.createRadialGradient(0,0,0,0,0,r);
          const colors=blue?['#2d4878','#5485bc','#325484','#15203600']:
                            ['#581a12','#6a1b16','#410e10','#260b1300'];
          colors.forEach((c,j)=>g.addColorStop([0,.53,.78,1][j],c));
          ctx.fillStyle=g;ctx.beginPath();ctx.arc(0,0,r,0,Math.PI*2);ctx.fill();ctx.restore();
        }
      }
      return sheet.toDataURL().split(',')[1];
    });
    fs.writeFileSync('assets/presentation/fx/bijuu/inflow.png',Buffer.from(png,'base64'));
  } finally {await browser.close()}
}
bake().catch(e=>{console.error(e);process.exitCode=1});
