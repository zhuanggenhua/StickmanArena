// Compile the selected Godot captures into the shared reference book.
const fs=require('node:fs'),path=require('node:path');
const read=f=>fs.readFileSync(path.join(__dirname,f),'utf8');
const past=[["G","原始选角石拱","最初的三名舞装共用一片天空。","Cast"],["H","光门台地","保留上层平台、下层宝箱与金色门框。","Vista"],["I","遗迹初稿","断桥和石像之间的环形台地。","Ruins"],["J","纸上映幕","以一本翻开的舞台册表现路线。","Playbill"],["K","断崖","远景包围的悬空台地与独木桥。","Chasm"],["L","铁道","两条轨道经过不同建筑后汇合。","Rail"],["M","早期长路","遗忘之地的分层路线原稿。","Journey"],["N","薄雾","减少远处信息的遮罩试验。","Veiled"],["O","登场","英雄石像前的正面台地。","Arrival"],["P","碎片岔路","断裂台面与两侧空间的衔接。","Crossroads"],["Q","角斗场","事件场景的夕阳圆台。","Arena"],["R","竞技场重建","另一版石砌竞技场体量研究。","Amphitheatre"]];
const names=['origin0','tear0','oval0','Preview',...past.map(a=>a[3])];
for(const key of ['single','triple','rift'])for(let i=0;i<=3;i++)names.push(key+i);
for(const key of ['old','new'])for(const view of ['front','select','charge','side','wide'])names.push(key+view);
const photos={};
for(const name of names){
  const bytes=fs.readFileSync(path.join(__dirname,'review-stills',name+'.jpg'));
  if(bytes[0]!==255||bytes[1]!==216||bytes.at(-1)!==217)throw Error('Broken still '+name);
  photos[name]='data:image/jpeg;base64,'+bytes.toString('base64');
}
const html=read('gate-board.html').replace('__PHOTOS__',()=>JSON.stringify(photos)).replace('__PAST__',()=>JSON.stringify(past));
let page=read('references.html').replace(/<!-- gate-board-start -->[\s\S]*?<!-- gate-board-end -->\s*/,'');
if(!page.includes('id="gate-board-link"'))page=page.replace('<body><header>','<body><header><a id="gate-board-link" href="#gate-board">查看传送门选稿与战场对照　↗</a>　');
if(!page.includes('</body>'))throw Error('Reference body missing');
page=page.replace('</body>',()=>html+'\n</body>');
fs.writeFileSync(path.join(__dirname,'references.html'),page);
console.log('Compiled',names.length,'review stills');
