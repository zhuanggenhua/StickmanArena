// Sample the executable shadow-clone webpage, including its finger strokes.
const fs = require('node:fs/promises');
const path = require('node:path');
const {chromium} = require('playwright');
async function main() {
    const root = path.resolve(__dirname, '../..');
    const output = process.argv[3];
    if (!output) throw Error('Usage: export_clone.cjs <Edge executable> <external output directory>');
    await fs.mkdir(output, {recursive:true});
    const source = await fs.readFile(path.join(root, 'tools/animation/outputs/ninja-clone.html'), 'utf8');
    const anchor = 'const pose=clonePose(t),f=drawables(rig,pose,geometry);';
    if (source.split(anchor).length !== 2) throw Error('Review clone webpage pose anchor');
    const instrumented = source.replace(anchor, anchor+'window.__clonePose={world:f.world,order:f.pieces.filter(o=>![11,34].includes(o.part.node)).map(o=>o.part.node),sign:pose.sign||[]};');
    const browser = await chromium.launch({headless:true, executablePath:process.argv[2]});
    try {
        const page = await browser.newPage();
        await page.route('**/ninja-clone.html?export=1', route=>route.fulfill({contentType:'text/html', body:instrumented}));
        await page.goto('http://127.0.0.1:8766/outputs/ninja-clone.html?export=1', {waitUntil:'domcontentloaded'});
        await page.waitForFunction(()=>typeof document.querySelector('#timeline').oninput==='function');
        const poses = {paths:await page.evaluate(()=>rig.nodes.map(n=>n.path)), frames:[], orders:[], signs:[]};
        for (let i=0; i<162; i++) {
            const pose = await page.evaluate(i=>{
                const bar=document.querySelector('#timeline');
                bar.value=i;bar.dispatchEvent(new Event('input'));
                return window.__clonePose;
            }, i);
            poses.frames.push(pose.world.map(([a,b,c,d,x,y])=>[a,-b,c,-d,x,-y].map(v=>v*68)));
            poses.orders.push(pose.order);
            poses.signs.push(pose.sign.map(pair=>pair.map(p=>[p[0]-254,p[1]-307])));
        }
        const rig=JSON.parse(await fs.readFile(path.join(root,'assets/rigs/martial/rig.json'),'utf8'));
        if (JSON.stringify(poses.paths)!==JSON.stringify(rig.paths)) throw Error('Bone paths differ');
        const ids = new Map(rig.parts.map((p,i)=>[p.node,i]));
        const floats = new Float32Array(poses.frames.flat(2));
        if (floats.length!==162*136*6 || !floats.every(Number.isFinite)) throw Error('Invalid samples');
        const clip = {source:'ninja-clone.html original clonePose and drawSealDigits, 60 Hz', loop:false, seconds:2.7,
            orders:poses.orders.map(row=>row.filter(n=>ids.has(n)).map(n=>ids.get(n))), signs:poses.signs,
            frames:Buffer.from(floats.buffer).toString('base64')};
        await fs.writeFile(path.join(output,'poses.json'),JSON.stringify(poses));
        await fs.writeFile(path.join(root,'assets/rigs/ninja_clone.json'),JSON.stringify(clip));
        console.log('Exported 162 original poses, drawable orders and finger strokes to assets/rigs/ninja_clone.json');
    } finally {await browser.close();}
}
main().catch(error=>{console.error(error);process.exitCode=1;});
