// Exercise the actual timeline without rendering or taking any screenshots.
const fs=require('node:fs'), path=require('node:path'), vm=require('node:vm')
const {pathToFileURL,fileURLToPath}=require('node:url')
const src=path.resolve(__dirname,'../animation/vfx-web/outputs/remaining/warrior.js')
const seen={},window={}
class Image {
  set src(url) {
    const p=fileURLToPath(url)
    this.key=path.basename(p,'.webp')
    if(!fs.existsSync(p))throw Error(p)
    this.width=this.height=this.naturalWidth=1
    this.onload()
  }
}
vm.runInNewContext(fs.readFileSync(src,'utf8'),{URL,window,Image,document:{currentScript:{src:pathToFileURL(src)}}})
let frame
const noop=()=>{},gradient=()=>({addColorStop:noop})
const ctx=new Proxy({createLinearGradient:gradient,createRadialGradient:gradient,
  drawImage(image){seen[image.key]??=frame}},{get:(obj,k)=>obj[k]??noop})
for(frame=0;frame<=240;frame++){
  window.drawWarrior({ctx,x:220,target:740,y:360,mode:'hit',fighter:noop},process.argv[2],frame/60)
}
console.log(JSON.stringify(seen))
