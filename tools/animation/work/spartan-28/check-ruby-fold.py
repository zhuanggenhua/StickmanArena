"""Check the 8766 entry, shared sampling, actual skinned grip and fixed wardrobe."""
from playwright.sync_api import sync_playwright
from ruby_motion import sample
from ruby18 import forest

def verify():
    source = sample(forest)['clip']
    errors = []
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel='chrome',headless=True,
                                     args=['--enable-unsafe-swiftshader','--mute-audio'])
        hub = browser.new_page(viewport={'width':1460,'height':838})
        hub.set_default_timeout(10000)
        hub.on('pageerror',lambda error:errors.append(str(error)))
        hub.goto('http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/costume')
        hub.locator('#action').select_option(label='收镰变枪 · 骨骼')
        hub.wait_for_url('**#ruby/fold')
        hub.frame_locator('iframe[src*="ruby-18-fold.html"]').locator('#sample').get_by_text('49 帧').wait_for()
        frame = next(f for f in hub.frames if 'ruby-18-fold.html' in f.url)
        hub.locator('#transport-play').click()
        assert frame.locator('#play').inner_text()=='播放'
        # Reconstruct the published pose and compare every left-hand draw with
        # its source, including visibility, order and animated mesh geometry.
        result = frame.evaluate("""async ref=>{
          const m=await createFold(),seen=new Set();
          let maxGrip=0,maxStep=0,prev=null,minimum=Infinity;
          const canvas=document.querySelector('#left canvas'),ctx=canvas.getContext('2d');
          const isolated=document.createElement('canvas');
          isolated.width=canvas.width;isolated.height=canvas.height;
          const prop=isolated.getContext('2d',{willReadFrequently:true});
          prop.scale(2,2);
          const atlas={};
          for(const key of ['rubyDress','rubySleeve']){
            const im=new Image();im.src=textures[key].url;await im.decode();atlas[key]=im;
          }
          const cloth=document.createElement('canvas');
          cloth.width=canvas.width;cloth.height=canvas.height;
          const painter=new Renderer(cloth,atlas);
          function mask(piece){
            painter.paint({pieces:[piece]});
            prop.clearRect(0,0,W,H);prop.drawImage(cloth,0,0,W,H);
            return prop.getImageData(360,220,300,260).data;
          }
          let leastOverlap=Infinity;
          function checkCloth(f){
            const items=outfit(f),body=mask(items.find(o=>o.part===dress));
            for(const [slot,count] of [['rubyTucked',1],['rubyEyes',1],['rubyPants',2],['rubyBoots',2]]){
              const parts=items.filter(o=>o.mesh.texture===slot);
              if(parts.length!==count||parts.some(o=>!o.vertices.flat().every(Number.isFinite)))
                throw Error('invalid trial attachment '+slot+' '+f.i);
            }
            items.filter(o=>o.mesh.texture==='rubyBoots').forEach((o,j)=>{
              const socket=f.world[j===0?26:22];
              const local=o.vertices.map(v=>point(inverse(socket),...v));
              if(Math.abs(local[0][0]-2.34)>.05||local[1][1]<=local[0][1]||
                 Math.abs(local[0][0]-local[3][0]-2.20428)>.001)throw Error('boot alignment '+f.i);
            });
            const sleeve=node=>items.find(o=>o.sleeve&&o.part.node===node);
            const bodyIndex=items.findIndex(o=>o.part===dress);
            if(!(items.indexOf(sleeve(37))<bodyIndex&&bodyIndex<items.indexOf(sleeve(38))))
              throw Error('sleeve order '+f.i);
            for(const node of [35,36]){
              const upper=mask(sleeve(node)),lower=mask(sleeve(node+2));
              let shoulder=0,elbow=0;
              for(let k=3;k<upper.length;k+=4)if(upper[k]>127){
                if(body[k]>127)shoulder++;
                if(lower[k]>127)elbow++;
              }
              if(!shoulder||!elbow)throw Error('seam '+f.i+' '+node+' '+shoulder+'/'+elbow);
              leastOverlap=Math.min(leastOverlap,shoulder,elbow);
              const [x,y]=palm(f,node+2,f.goals ? .09 : undefined);
              if(f.goals&&lower[4*(300*(Math.round(2*y)-220)+Math.round(2*x)-360)+3]>127)
                throw Error('covered grip '+node+' '+f.i);
            }
          }
          for(let i=0;i<60;i++){
            const idle=drawables(rig,stockPose(rig,clip,i/60),geometry);
            idle.i=i;checkCloth(idle);
          }
          let maxShoulder=0,maxElbow=0,maxBendStep=0,maxGuideError=0,lastElbows=null;
          for(const [i,src] of ref.frames.entries()){
            const f=m.poseAt(i/ref.fps),draws=src.draws.filter(d=>d.equipmentRole==='weapon');
            checkCloth(f);
            if(draws.length!==f.parts.draws.length)throw Error('part count '+i);
            for(const [j,d] of f.parts.draws.entries()){
              const r=draws[j];
              if(d.node!==r.node || d.texture!==r.texture || d.geometryId!==r.geometryId ||
                d.transform.some((v,k)=>v!==r.transform[k]))throw Error('source mismatch '+i);
              if(!seen.has(d.geometryId)){
                const geo=ref.meshGeometries[d.geometryId];
                for(const k of Object.keys(geo)){
                  if(geo[k].length!==d[k].length||geo[k].some((v,n)=>v!==d[k][n]))throw Error(k+' '+i);
                }
                seen.add(d.geometryId);
              }
            }
            const palms=[38,37].map(n=>palm(f,n,.09));
            prop.clearRect(0,0,W,H);
            m.equipment(prop,f);
            // A mathematically stable target is useless if the visible prop
            // misses it. Check actual rendered alpha at both hands.
            for(const [x,y] of palms){
              if(prop.getImageData(Math.round(2*x),Math.round(2*y),1,1).data[3]<128)
                throw Error('visible contact '+i);
            }
            const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
            const cap=(n,start)=>screen(armCap(f.pieces.find(o=>o.part.node===n),start));
            const stock=drawables(rig,stockPose(rig,clip,i/ref.fps),geometry);
            const elbows=[cap(36,false),cap(35,false)];
            for(let j=0;j<2;j++){
              const socket=screen(armCap(stock.pieces.find(o=>o.part.node===36-j),true));
              maxShoulder=Math.max(maxShoulder,dist(socket,cap(36-j,true)));
              maxElbow=Math.max(maxElbow,dist(elbows[j],cap(38-j,true)));
              maxGuideError=Math.max(maxGuideError,dist(elbows[j],f.elbows[j]));
              if(lastElbows)maxBendStep=Math.max(maxBendStep,dist(elbows[j],lastElbows[j]));
              maxGrip=Math.max(maxGrip,dist(palms[j],f.goals[j]));
              if(prev)maxStep=Math.max(maxStep,dist(palms[j],prev[j]));
            }
            prev=palms;lastElbows=elbows;
            const range=el('timeline');range.value=i;range.dispatchEvent(new Event('input'));
            if(!el('sample').textContent.startsWith((i+1)+' /'))throw Error('seek '+i);
            const pixels=ctx.getImageData(0,0,canvas.width,canvas.height).data;
            let count=0;for(let j=3;j<pixels.length;j+=16)if(pixels[j]>100)count++;
            minimum=Math.min(minimum,count);
          }
          return {leastOverlap,maxGuideError,maxShoulder,maxElbow,maxBendStep,maxGrip,maxStep,minimum,meshCount:seen.size}
        }""",source)
        assert result['maxGuideError']<3,result
        assert result['leastOverlap']>0,result
        frame.evaluate("""()=>{
          const c=document.querySelector('#left canvas');
          const read=()=>c.getContext('2d').getImageData(0,0,c.width,c.height).data;
          for(const id of ['hair','eyes','pants','boots']){
            const before=read();
            el(id).click();
            if(!read().some((v,i)=>Math.abs(v-before[i])>32))throw Error('invisible '+id);
            el(id).click();
            // Repainting translucent edges can round channels by one level.
            if(read().some((v,i)=>Math.abs(v-before[i])>1))throw Error('restore '+id);
          }
        }""")
        assert result['maxShoulder']<.05 and result['maxElbow']<.05 and result['maxBendStep']<6,result
        assert result['maxGrip']<.05 and result['maxStep']<6 and result['minimum']>2000, result
        hub.locator('#transport-next').click()
        assert frame.locator('#timeline').input_value()=='0'
        hub.locator('#transport-prev').click()
        assert frame.locator('#timeline').input_value()=='48'
        hub.locator('#transport-loop').uncheck()
        hub.locator('#transport-play').click()
        frame.wait_for_function("el('timeline').value==='48' && el('play').textContent==='播放'")
        frame.locator('#hood').check()
        frame.evaluate("""()=>{
          const range=el('timeline'), c=el('left').querySelector('canvas');
          const pixels=()=>c.getContext('2d').getImageData(0,0,c.width,c.height).data;
          for(const i of [0,12,24,36,48]){
            range.value=i;range.dispatchEvent(new Event('input'));
            const withHair=pixels();el('hair').click();const bare=pixels();el('hair').click();
            let visible=0;
            for(let k=0;k<bare.length;k+=4){
              if(Math.abs(withHair[k+3]-bare[k+3])>1)throw Error('hood silhouette '+i);
              if(Math.abs(withHair[k]-bare[k])>30)visible++;
            }
            if(!visible)throw Error('missing hood fringe '+i);
          }
        }""")
        frame.locator('#cape').uncheck()
        assert frame.locator('#hood').is_disabled()
        hub.locator('#action').select_option(label='露比舞装 · 骨骼待机')
        hub.wait_for_url('**#ruby/costume')
        hub.frame_locator('iframe[src*="ruby-18.html"]').locator('#gear').wait_for()
        assert not errors,errors
        print(result)
        browser.close()

if __name__=='__main__':
    verify()
