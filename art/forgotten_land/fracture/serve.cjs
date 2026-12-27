// Usage: node serve.cjs [--build-only]  |  local preview and portable file
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const read = name => fs.readFileSync(path.join(__dirname,name),'utf8');
const images={};
for(const key of ['Arena','Station','Sea','Arena-route','Station-route','Sea-route','Plain','Spartan','Run','Strike','Recoil','ShieldHit'])images[key]=key;
const bundleName = 'Journey-Offline.html';
function build(){
  const media = {};
  const coords=['arena','station','sea'].map(k=>JSON.parse(read(k+'_path.json').trim()));
  const embedded='const journeyPaths='+JSON.stringify(coords)+';\n';
  fs.writeFileSync(path.join(__dirname,'paths.js'),embedded);
  for(const [key,file] of Object.entries(images)) {
    const png = fs.readFileSync(path.join(__dirname,file+'.png'));
    if(png.toString('ascii',1,4)!=='PNG'||png.toString('ascii',png.length-8,png.length-4)!=='IEND')throw Error('Incomplete asset '+file);
    media[key] = 'data:image/png;base64,'+png.toString('base64');
  }
  const html = read('index.html')
    .replace('<link rel="stylesheet" href="journey.css">',()=>'<style>'+read('journey.css')+'</style>')
    .replace('<script src="paths.js"></script>',()=>'<script>'+embedded+'</script>')
    .replace('<script src="flow.js"></script>',()=>'<script>'+read('flow.js')+'</script>')
    .replace('<script src="journey.js"></script>',()=>'<script>'+read('journey.js').replace('/*__MEDIA__*/{}',()=>JSON.stringify(media))+'</script>');
  fs.writeFileSync(path.join(__dirname,bundleName),html);
}
if(require.main===module){
  build();
  if(!process.argv.includes('--build-only')){
    // Read the bundle on each request to support rebuilding it during a review.
    const download='<a href="/'+bundleName+'" download title="保存离线版" aria-label="保存离线版"><svg><use href="#download"/></svg></a>';
    http.createServer((req,res)=>{
      const url=req.url.split('?')[0],asFile=url==='/'+bundleName;
      if(!['GET','HEAD'].includes(req.method))return res.writeHead(405).end();
      if(url!=='/'&&!asFile)return res.writeHead(404).end();
      const html=read(bundleName);
      const body=Buffer.from(asFile?html:html.replace('<!--download-->',download));
      res.writeHead(200,{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store',
        'Content-Length':body.length,'X-Content-Type-Options':'nosniff',
        ...(asFile?{'Content-Disposition':'attachment; filename="'+bundleName+'"'}:{})});
      res.end(req.method==='GET'?body:undefined);
    }).listen(8769,'127.0.0.1',()=>console.log('http://127.0.0.1:8769/'));
  }
}
