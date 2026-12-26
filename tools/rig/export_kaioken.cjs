// Export the existing webpage bone pose. Run with the local preview server.
const fs = require('node:fs/promises');
const path = require('node:path');
const {chromium} = require('playwright');
async function main() {
    const root = path.resolve(__dirname,'../..');
    const output = process.argv[3];
    if (!output) throw Error('Usage: export_kaioken.cjs <Edge executable> <external output directory>');
    await fs.mkdir(output,{recursive:true});
    const source = await fs.readFile(path.join(root,'tools/animation/outputs/kaioken-05.html'),'utf8');
    const instrumented = source.replace('const f=drawables(rig,pos,geometry);','const f=drawables(rig,pos,geometry);window.__kaiPose={world:f.world,order:giPieces(f.pieces,true).map(o=>o.part.node)};');
    const browser = await chromium.launch({headless:true,executablePath:process.argv[2]});
    try {
        const page = await browser.newPage();
        await page.route('**/kaioken-05.html?export=1',route=>route.fulfill({contentType:'text/html',body:instrumented}));
        await page.goto('http://127.0.0.1:8766/outputs/kaioken-05.html?export=1');
        await page.waitForFunction(()=>typeof document.querySelector('#timeline').oninput==='function');
        const poses={paths:await page.evaluate(()=>rig.nodes.map(n=>n.path)),frames:[],orders:[]};
        for(let i=0;i<288;i++){
            const mask=await page.evaluate(i=>{const bar=document.querySelector('#timeline');bar.value=i;bar.dispatchEvent(new Event('input'));return {pose:window.__kaiPose};},i);
            poses.frames.push(mask.pose.world.map(([a,b,c,d,x,y])=>[a,-b,c,-d,x,-y].map(v=>v*68)));
            poses.orders.push(mask.pose.order);
        }
        await fs.writeFile(path.join(output,'poses.json'),JSON.stringify(poses));
        console.log(output);
    } finally {await browser.close();}
}
main().catch(error=>{console.error(error);process.exitCode=1;});
