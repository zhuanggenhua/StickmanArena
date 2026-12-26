const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
module.exports=function convert(dir,dest,count,source=false){
  fs.mkdirSync(dest,{recursive:true})
  const params=source?['-vf','crop=1225:875:342:177:exact=1,format=yuv444p,scale=1226:876']:[]
  execFileSync('ffmpeg',['-v','error','-y','-framerate','60','-i',path.join(dir,source?'%d.jpg':'%04d.png'),
    ...params,'-frames:v',String(count),'-c:v','libwebp','-quality',source?'92':'90','-compression_level','3',
    '-start_number','0',path.join(dest,'%04d.webp')])
  for(let i=0;i<count;i++)assert(fs.statSync(path.join(dest,String(i).padStart(4,'0')+'.webp')).size>0)
}
