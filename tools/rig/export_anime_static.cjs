const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..'),file=path.join(root,'tools/animation/vfx-web/outputs/dragon-vfx/data.js');
const context=vm.createContext({window:{}});vm.runInContext(fs.readFileSync(file,'utf8'),context);
const actors=context.window.DragonData.actors,out=path.join(root,'assets/presentation/fx/anime-static');fs.mkdirSync(out,{recursive:true});
for(const name of ['idle','charge','recover']){
 const src=actors['normal-'+name];assert.equal(typeof src,'string');assert(src.startsWith('data:image/webp;base64,'));
 const bytes=Buffer.from(src.slice(src.indexOf(',')+1),'base64');assert(bytes.length>100);
 fs.writeFileSync(path.join(out,'kikoho-'+name+'.webp'),bytes);
}
console.log('ANIME_STATIC_ACTORS_OK three original data.js WebP bytes');
