// Usage: node serve.cjs [--build-only]  |  local preview and portable file
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const read = name => fs.readFileSync(path.join(__dirname,name),'utf8');
const images={};
for(const id of ['Courtyard','MistPass','CourtShop','CourtStall','MistShop','MistStall','Verge','HotGates','StormGates','Sentry','Companion','PassShop','PassStall','GuardRun','Veteran','Martial','MartialRun','Ninja','NinjaRun'])images[id]=id;
for(const name of ['Spartan','Plain','Run'])images[name]='../fracture/'+name;
images.Pit='../fracture/Arena';
for(const name of ['Navigator','NavigatorRun','Conductor','ConductorRun','PaperSea','Terminus',
  'SeaStall','SeaShop','RailStall','RailShop','Overture'])images[name]=name;
const bundleName='Prologue-Offline.html';
// The optional local review book contains generated captures and video.
const fontFile=fs.existsSync(path.join(__dirname,'Title.ttf'))?'Title.ttf':'../../../assets/font/gudian.ttf';
const hasBook=fs.existsSync(path.join(__dirname,'references.html'));
const shell=()=>hasBook?read('index.html'):read('index.html').replace(/<a id="refs"[\s\S]*?<\/a>/,'');
const useLens=file=>!fs.existsSync(path.join(__dirname,file+'.png')) && fs.existsSync(path.join(__dirname,'Lens'+file+'.webp'));
function build(){
  const media = {};
  const g=JSON.parse(read('verge_path.json')),passage=JSON.parse(read('passage_path.json')),shop=JSON.parse(read('pass_shop_layout.json'));
  const plates={},lensData=JSON.parse(read('lens.json')),lensArt={};
  if(Object.keys(lensData).length!==7)throw Error('Missing perspective render');
  for(const name of [...Object.keys(lensData),'Arcade','Threshold']){
    const file=(lensData[name]?'Lens'+name:name)+'.webp';
    lensArt[name]='data:image/webp;base64,'+fs.readFileSync(path.join(__dirname,file)).toString('base64');
  }
  for(const name of ['HotGates','StormGates']){
    plates[name]=['data:image/webp;base64,'+fs.readFileSync(path.join(__dirname,name+'Sky.webp')).toString('base64')];
  }
  const embedded='const ground='+JSON.stringify(g)+',passage='+JSON.stringify(passage)+',coastStand='+JSON.stringify(shop)+',localStand='+read('shop_layout.json').trim()+',sources='+JSON.stringify(images)+';\n'+
    'const coastPlates='+JSON.stringify(plates)+',lensData='+JSON.stringify(lensData)+',lensArt='+JSON.stringify(lensArt)+';\n'+read('atmosphere.js')+'\n';
  fs.writeFileSync(path.join(__dirname,'layout.js'),embedded);
  for(const [key,file] of Object.entries(images)) {
    if(useLens(file)){media[key]=lensArt[file];continue;}
    const png = fs.readFileSync(path.join(__dirname,file+'.png'));
    if(png.toString('ascii',1,4)!=='PNG'||png.toString('ascii',png.length-8,png.length-4)!=='IEND')throw Error('Incomplete asset '+file);
    media[key] = 'data:image/png;base64,'+png.toString('base64');
  }
  const html = shell()
    .replace('<link rel="stylesheet" href="prologue.css">',()=>'<style>'+read('prologue.css').replace('Title.ttf',()=> 'data:font/ttf;base64,'+fs.readFileSync(path.join(__dirname,fontFile)).toString('base64'))+'</style>')
    .replace('<script src="layout.js"></script>',()=>'<script>'+embedded+'</script>')
    .replace('<script src="rules.js"></script>',()=>'<script>'+read('rules.js')+'</script>')
    .replace('<script src="prologue.js"></script>',()=>'<script>'+read('prologue.js').replace('/*__MEDIA__*/{}',()=>JSON.stringify(media))+'</script>');
  // A downloaded copy includes the same reference book. Reuse the in-memory coastline.
  if(!hasBook){fs.writeFileSync(path.join(__dirname,bundleName),html);return;}
  const book=JSON.stringify(read('references.html')).replace(/</g,'\\u003c');
  const initBook='<script>(()=>{const page='+book+'.replace("HotGates.png",()=>media.HotGates);'+
    'document.getElementById("refs").href=URL.createObjectURL(new Blob([page],{type:"text/html;charset=utf-8"}))})();</script>';
  fs.writeFileSync(path.join(__dirname,bundleName),html.replace('</body>',()=>initBook+'</body>'));
}
if(require.main===module){
  build();
  if(!process.argv.includes('--build-only')){
    // An explicit asset list keeps the local page small and never serves the project directory.
    const download='<a href="/'+bundleName+'" download title="保存离线版" aria-label="保存离线版"><svg><use href="#download"/></svg></a>';
    const assets=new Map(Object.entries(images).map(([key,file])=>['/'+key+'.png',useLens(file)?['Lens'+file+'.webp','image/webp']:[file+'.png','image/png']]));
    for(const file of ['rules.js','prologue.js','layout.js'])assets.set('/'+file,[file,'text/javascript; charset=utf-8']);
    assets.set('/prologue.css',['prologue.css','text/css; charset=utf-8']);
    if(hasBook)for(const url of ['/references','/references.html'])assets.set(url,['references.html','text/html; charset=utf-8']);
    assets.set('/Title.ttf',[fontFile,'font/ttf']);
    assets.set('/'+bundleName,[bundleName,'text/html; charset=utf-8']);
    assets.set('/',['index.html','text/html; charset=utf-8']);
    const online=Object.fromEntries(Object.keys(images).map(key=>[key,'/'+key+'.png']));
    http.createServer((req,res)=>{
      const url=req.url.split('?')[0],asFile=url==='/'+bundleName;
      if(!['GET','HEAD'].includes(req.method))return res.writeHead(405).end();
      if(!assets.has(url))return res.writeHead(404).end();
      const [file,type]=assets.get(url);
      let body;
      try{
        if(url==='/')body=Buffer.from(shell().replace('<!--download-->',download));
        else if(url==='/prologue.js')body=Buffer.from(read(file).replace('/*__MEDIA__*/{}',()=>JSON.stringify(online)));
        else body=fs.readFileSync(path.join(__dirname,file));
      }catch(e){return res.writeHead(500).end('Resource unavailable')}
      res.writeHead(200,{'Content-Type':type,'Cache-Control':'no-store',
        'Content-Length':body.length,'X-Content-Type-Options':'nosniff',
        ...(asFile?{'Content-Disposition':'attachment; filename="'+bundleName+'"'}:{})});
      res.end(req.method==='GET'?body:undefined);
    }).listen(8770,'127.0.0.1',()=>console.log('http://127.0.0.1:8770/'));
  }
}
