const {chromium}=require('playwright-core');
const fs=require('node:fs'),path=require('node:path'),os=require('node:os'),{spawn}=require('node:child_process'),{once}=require('node:events');
(async()=>{
  const outputFlag=process.argv.indexOf('--output');
  if(outputFlag>=0&&!process.argv[outputFlag+1])throw Error('--output requires a directory');
  const output=path.resolve(outputFlag>=0?process.argv[outputFlag+1]:path.join(os.tmpdir(),'xubodang-vfx-planet-export'));
  fs.mkdirSync(output,{recursive:true});
  console.log('Export directory: '+output);
  const browser=await chromium.launch({headless:true,executablePath:process.env.VFX_CHROME||'C:/Program Files/Google/Chrome/Application/chrome.exe',args:['--use-gl=angle','--use-angle=d3d11']});
  try{
    const history=process.argv.includes('--history');
    const takes=history?[{name:'arena',view:'arena'},{name:'study',view:'study'},{name:'story',view:'story'},{name:'arena-right',view:'arena',approach:'right'}]:
      [{name:'meteor-arena',view:'arena'},{name:'meteor-study',view:'study'},{name:'meteor-story',view:'story'}];
    for(const take of takes){
      const {name:view}=take;
      const page=await browser.newPage({reducedMotion:'reduce'}),errors=[];
      page.on('pageerror',error=>errors.push(error.message));
      page.on('console',message=>{if(message.type()==='error')errors.push(message.text());});
      await page.goto('http://127.0.0.1:8819/planet-collision.html?view='+take.view+'&spell='+(history?'planet':'meteor')+(take.approach?'&approach='+take.approach:'')+'&paused=1');
      await page.evaluate(()=>PlanetPreview.ready);
      const encoder=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-framerate','30','-vcodec','png','-i','pipe:0','-an','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart',path.join(output,view+'.mp4')],{stdio:['pipe','ignore','inherit']});
      const done=once(encoder,'close');
      const timing=await page.evaluate(()=>({contact:PlanetCollision.contact,arrivals:PlanetCollision.arrivals,duration:PlanetCollision.duration}));
      const frames=Math.round(timing.duration*30);
      const marks=history?{39:'approach',[Math.round(timing.contact*30)]:'contact',
        [Math.round((timing.contact+.2)*30)]:'spray',[Math.ceil((Math.max(...timing.arrivals)+.04)*30)]:'wave',99:'breakup',119:'clear'}:
        {39:'approach',[Math.round(timing.contact*30)]:'contact',
        [Math.round((timing.contact+.13)*30)]:'fracture',
        [Math.round((timing.contact+.38)*30)]:'peak',
        [Math.ceil((Math.max(...timing.arrivals)+.04)*30)]:'wave',
        [Math.round((timing.contact+.75)*30)]:'breakup',[frames-4]:'clear'};
      if(take.view==='story')marks[15]='wide';
      for(let i=0;i<frames;i++){
        const raw=await page.evaluate(t=>{PlanetPreview.seek(t);return document.getElementById('arena').toDataURL().split(',')[1];},i/30);
        const png=Buffer.from(raw,'base64');
        if(marks[i])fs.writeFileSync(path.join(output,view+'-'+marks[i]+'.png'),png);
        if(!encoder.stdin.write(png))await once(encoder.stdin,'drain');
      }
      encoder.stdin.end();const [code]=await done;
      if(code||errors.length)throw Error([code,...errors].join('\n'));
      await page.close();console.log(view+' '+frames+' frames');
    }
  }finally{await browser.close();}
})().catch(error=>{console.error(error);process.exitCode=1;});
