// Scoped to the original 28 model, independent of the ninja's 05 atlas.
async function prepareOpponent(){
/* RIG28 */
helmet=new Image();
helmet.src='spartan-28-helmet.png';
const [atlas]=await Promise.all([
  Promise.all(Object.entries(textures).map(async ([id,tex])=>{
    const image=new Image();image.src=tex.url;await image.decode();return [id,image];
  })),
  helmet.decode()
]);
const off=document.createElement('canvas');
off.width=W*2;off.height=H*2;
const renderer=new Renderer(off,Object.fromEntries(atlas));
const canvas=off.cloneNode(),ctx=canvas.getContext('2d');
ctx.scale(2,2);
return (time,hit=null,phase=0)=>{
  const f=hit ? drawables(rig,stockPose(rig,hit,phase*hit.length),geometry)
              : frame(time%tracks.Idle.length);
  const a=attach(f);
  ctx.clearRect(0,0,W,H);
  ctx.save();ctx.translate(...a.right[0]);
  ctx.rotate(-1.13+(a.right[1]-bind.right[1])*.45);
  ctx.scale(.86,.78);spearArt(ctx);ctx.restore();
  const pieces=f.pieces.filter(({part:{node:i}})=>i===2||i===5||(i>=47&&i<=54));
  renderer.paint({pieces});ctx.drawImage(off,0,0,W,H);
  dress(ctx,a,true);
  return canvas;
};
}
