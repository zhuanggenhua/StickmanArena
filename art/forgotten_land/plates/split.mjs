// Run node art/forgotten_land/plates/split.mjs from the project root (FFmpeg).
// Coordinates are contours measured on Clean.png and Design.png, in source pixels.
// Alpha only: no new illustration pixels are painted by this script.
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {join} from 'node:path';
import {writeFileSync} from 'node:fs';
const dir=fileURLToPath(new URL('.',import.meta.url));
const out=join(dir,'../../../assets/court/forgotten/terrace');
function read(name,w,h) {
  const pixels=execFileSync('ffmpeg',['-v','error','-i',join(dir,name+'.png'),'-f','rawvideo','-pix_fmt','rgba','-'],{maxBuffer:12e6});
  if (pixels.length!==w*h*4) throw Error('Unexpected '+name+' dimensions');
  return {pixels,w,h};
}
const clean=read('Clean',1670,942), design=read('Design',1670,941), hand=read('Hand',1122,1402);
const cuts={};
function slice(source,name,x,y,w,h,outline=null,test=null){
  if(x<0||y<0||x+w>source.w||y+h>source.h) throw Error(name);
  let data=Buffer.alloc(w*h*4), count=0;
  for(let j=0;j<h;j++){
    let start=((j+y)*source.w+x)*4;
    source.pixels.copy(data,j*w*4,start,start+w*4);
    let crossings=[];
    if(outline) for(let k=0;k<outline.length;k+=2){
      const a=outline[k],b=outline[k+1],c=outline[(k+2)%outline.length],d=outline[(k+3)%outline.length];
      if((b<=y+j)!=(d<=y+j)) crossings.push(a+(c-a)*(j+y-b)/(d-b));
    }
    crossings.sort((a,b)=>a-b);
    let idx=0;
    for(let i=0;i<w;i++){
      while(idx<crossings.length && x+i>=crossings[idx])idx++;
      const t=4*(j*w+i);
      if((outline && idx%2===0)||(test&&!test(x+i,y+j,data[t],data[t+1],data[t+2])))data[t+3]=0;
      if(data[t+3])count++;
    }
  }
  if(!count) throw Error('Empty '+name);
  execFileSync('ffmpeg',['-v','error','-y','-f','rawvideo','-pixel_format','rgba','-video_size',w+'x'+h,'-i','-','-frames:v','1',join(out,name+'.png')],{input:data});
  cuts[name]={x,y,w,h,count};
}
slice(clean,'Paving',0,321,1670,421);
slice(clean,'Plinth',0,740,1670,202);
// Trace the arch openings and columns separately from the figures in front.
slice(clean,'Viaduct',0,144,1670,184,null,(x,y)=>{
  if(x<550) {
    if(y<194||x>547||y>301||x<64||x>286&&x<415) return false;
    if(x>510||y<210) return true;
    if(x>414) return y<307-Math.sqrt(Math.max(0,97**2-(x-413)**2));
    return Math.hypot((x-204)/108,(y-302)/92)>=1;
  }
  if(x<1208) {
    if(x<657||x>1001||y<214||y>314) return false;
    return ![727,900].some(mid=>Math.hypot((x-mid)/75,Math.min(0,y-307)/78)<1);
  }
  if(y<152 || x>1470 || y>289 || x<1210) return false;
  return Math.hypot((x-1320)/83,Math.min(0,y-248)/82)>=1;
});
slice(clean,'Watchman',249,9,202,321,[251,320,267,284,276,248,287,165,280,134,284,102,307,83,303,71,316,65,320,38,339,19,364,15,382,26,392,41,394,64,389,79,399,92,415,106,427,146,419,156,397,160,418,193,407,200,426,287,441,314,441,329,253,329]);
slice(clean,'Warden',582,180,99,147,[584,325,590,286,598,281,605,238,599,211,614,199,622,187,630,183,642,185,648,199,657,209,657,235,652,236,664,285,674,289,673,325]);
slice(clean,'Stairs',1203,46,467,332,[1204,331,1237,304,1299,279,1310,273,1310,235,1336,235,1336,252,1361,241,1361,207,1388,207,1388,222,1412,206,1414,174,1439,175,1439,187,1463,167,1463,142,1486,142,1487,151,1498,143,1498,127,1516,127,1516,133,1528,119,1528,107,1546,107,1546,119,1660,48,1671,48,1671,374,1440,356]);
slice(clean,'Ribbon',943,196,252,151,[944,344,971,325,989,316,1008,316,1015,290,1008,286,1009,282,1019,282,1023,255,1029,247,1040,248,1052,242,1082,238,1107,220,1135,202,1193,201,1192,214,1152,220,1129,243,1112,258,1068,272,1032,274,1029,283,1039,285,1038,291,1027,290,1020,327,1045,313,1068,339,1032,346],(x,y,r,g,b)=>y>275||x<1040||r-g>18);
slice(clean,'Parapet',0,266,1670,84,[0,280,235,280,293,320,487,317,495,312,495,285,520,285,520,313,690,313,696,279,718,279,721,313,869,313,873,290,890,291,892,313,970,314,970,321,1054,321,1054,315,1192,317,1193,268,1222,268,1222,314,1420,341,1669,348,1669,350,1420,348,1210,327,355,328,220,341,0,348]);
slice(clean,'West',0,233,445,134,[0,266,66,269,78,303,137,317,135,250,144,237,165,237,172,247,185,311,208,283,218,303,256,298,258,284,302,281,309,301,321,282,334,310,406,314,443,326,432,335,310,338,303,354,218,363,138,353,48,366,0,366]);
slice(clean,'East',1390,196,280,226,[1392,349,1417,340,1421,294,1450,293,1453,336,1475,310,1505,303,1512,251,1531,249,1534,274,1586,270,1592,321,1602,227,1613,203,1646,204,1651,225,1640,339,1669,361,1670,419,1599,394,1540,387,1470,362]);
slice(clean,'WestWing',0,165,134,514,[0,166,55,169,57,190,72,191,73,209,65,210,62,237,53,238,51,430,62,442,55,505,60,531,83,478,81,531,127,503,107,561,52,571,64,595,66,624,112,603,132,660,0,678]);
slice(clean,'EastWing',1570,392,100,351,[1574,703,1597,577,1604,511,1595,461,1631,458,1650,398,1670,392,1670,743,1570,743]);
slice(clean,'Rubble',0,564,1670,378,[0,582,44,594,58,636,111,572,104,615,141,590,113,652,176,594,152,659,197,620,183,674,221,613,223,665,239,652,231,689,288,712,348,695,377,707,397,736,530,737,539,714,557,732,1185,738,1240,712,1284,719,1312,693,1341,717,1371,693,1394,714,1431,660,1441,688,1467,632,1470,673,1498,616,1516,650,1558,608,1578,642,1617,603,1670,610,1670,943,0,943]);
for(let i=0;i<4;i++)slice(hand,['Fist','Spiral','Shuriken','Guard'][i],(i%2)*561+3,Math.floor(i/2)*701+3,555,695);
for(let i=0;i<3;i++){
  const top=[750,810,868][i];
  slice(design,['Copies','Storm','Log'][i],36,top,152,55,[36,top+41,44,top+11,55,top+1,190,top+1,190,top+53,48,top+53]);
}
slice(design,'Pause',1582,23,69,40,[1584,61,1601,24,1649,24,1633,61]);
slice(design,'Advance',1588,859,36,35,null,(x,y,r,g)=>r-g>50);
slice(design,'Blade',1141,342,22,19,null,(x,y,r,g)=>r>135&&r-g>38);
writeFileSync(join(dir,'regions.json'),JSON.stringify(cuts,null,2)+'\n');
console.log(Object.keys(cuts).length,'slices checked');
