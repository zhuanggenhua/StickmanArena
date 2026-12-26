// Run without rendering. The selector owns presentation only. Deliberately
// give it no access to the player's clock, camera, canvas or transport.
const {test}=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const vm=require('node:vm')
const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8')
const script=read('comparison.js')

function mount(order){
  const picker={children:[],append(button){this.children.push(button)}}
  const grid={children:order.map(pane=>({dataset:{pane}}))}
  const main={dataset:{},querySelector:key=>({'.jump-grid':grid,'[data-layout-picker]':picker})[key]}
  const document={
    querySelector:key=>key==='main'?main:null,
    createElement:()=>({setAttribute(key,value){this[key]=value}})
  }
  document.currentScript={src:'http://localhost/work/rig-preview/comparison.js'}
  vm.runInNewContext(script+'\nmountComparison()', {document,URL})
  return {main,buttons:picker.children}
}

for(const folder of ['spartan-jump/board','ninja-jump','martial-jump']){
  test(folder+' opens on full stage first, original last, with a single selection',()=>{
    const html=read('../'+folder+'/index.html')
    const options=html.match(/<select id="view"[^>]*>([\s\S]*?)<\/select>/)[1]
    const views=[...options.matchAll(/<option value="([^"]+)"([^>]*)>/g)]
    assert.equal((views.find(m=>m[2].includes('selected'))||views[0])[1],'front')
    const order=[...html.matchAll(/data-pane="([^"]+)"/g)].map(m=>m[1])
    assert.deepEqual(order,['battle','stage','rig','trace','source'])
    const {main,buttons}=mount(order)
    assert.equal(main.dataset.layout,'all')
    for(const value of ['pair','stage','all']){
      buttons.find(b=>b.value===value).onclick()
      assert.equal(main.dataset.layout,value)
      assert.deepEqual(buttons.filter(b=>b['aria-pressed']==='true').map(b=>b.value),[value])
    }
  })
}

test('the former source-first board cannot silently replace the stage',()=>{
  assert.throws(()=>mount(['source','trace','rig','stage']),/顺序不符/)
})
