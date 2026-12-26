// Bake the uploaded webpage's own renderer, without changing its source.
// Usage: node tools/rig/export_substitution.cjs <Edge executable>
// Install playwright locally, or expose the bundled package through NODE_PATH.
const fs = require('node:fs/promises');
const path = require('node:path');
const {pathToFileURL} = require('node:url');
const {chromium} = require('playwright');

async function main() {
  const root = path.resolve(__dirname, '../..');
  const filename = path.join(root, 'tools/animation/outputs/ninja-substitution.html');
  const source = await fs.readFile(filename, 'utf8');
  const smoke = source.slice(source.indexOf('// Replacement smoke.'), source.indexOf('  const clamp ='));
  if (!smoke.includes('window.substitutionSmoke')) throw new Error('Original smoke renderer missing');
  const browser = await chromium.launch({headless: true, executablePath: process.argv[2]});
  try {
    const page = await browser.newPage();
    await page.goto(pathToFileURL(filename).href);
    await page.waitForFunction(() => document.querySelector('#position').value.endsWith(' s'));
    const images = await page.evaluate(async shader => {
      const save = canvas => canvas.toDataURL('image/png').split(',')[1];
      const result = {};
      // Use an independent context so exporting cannot advance the page's effect.
      const frame = document.createElement('iframe');
      document.body.append(frame);
      frame.contentWindow.eval(shader);
      for (const side of ['back', 'front']) {
        const atlas = document.createElement('canvas');
        atlas.width = 336 * 8;
        atlas.height = 288 * 6;
        const output = atlas.getContext('2d');
        for (let i = 0; i < 44; i++) {
          const canvas = document.createElement('canvas');
          canvas.width = 336;
          canvas.height = 288;
          const context = canvas.getContext('2d');
          const front = frame.contentWindow.substitutionSmoke(context, 168, 144, i / 60);
          if (side === 'front') {
            context.clearRect(0, 0, 336, 288);
            front();
          }
          output.drawImage(canvas, (i % 8) * 336, Math.floor(i / 8) * 288);
        }
        result[`assets/presentation/fx/substitution/${side}.png`] = save(atlas);
      }
      const wood = new Image();
      wood.src = encoded['sub-log'];
      await wood.decode();
      const log = document.createElement('canvas');
      log.width = wood.width;
      log.height = wood.height;
      log.getContext('2d').drawImage(wood, 0, 0);
      result['assets/presentation/fx/substitution/wood.png'] = save(log);
      const texturesDecoded = Object.fromEntries(await Promise.all(Object.entries(textures).map(async ([id, data]) => {
        const image = new Image();
        image.src = data.url;
        await image.decode();
        return [id, image];
      })));
      const sheet = document.createElement('canvas');
      sheet.width = sheet.height = 1024;
      const renderer = new Renderer(sheet, texturesDecoded);
      const body = drawables(rig, stockPose(rig, tracks.idle, 0), geometry);
      const tones = {35: 1, 14: 2, 20: 3};
      renderer.paint({pieces: body.pieces.filter(piece => ![11, 34].includes(piece.part.node)).map(piece => ({
        ...piece,
        tone: tones[piece.part.node] || 0,
        vertices: piece.mesh.vertices.map(vertex => [
          (vertex.uv[0] * W - origin) / viewScale,
          (ground - (1 - vertex.uv[1]) * H) / viewScale
        ])
      }))});
      result['assets/rigs/ninja_substitution.png'] = save(sheet);
      return result;
    }, smoke);
    for (const [relative, data] of Object.entries(images)) {
      const output = path.join(root, relative);
      await fs.mkdir(path.dirname(output), {recursive: true});
      await fs.writeFile(output, Buffer.from(data, 'base64'));
      console.log(relative);
    }
  } finally {
    await browser.close();
  }
}

main().catch(error => {console.error(error); process.exitCode = 1;});
