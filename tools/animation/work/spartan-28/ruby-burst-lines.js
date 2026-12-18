// Hand-keyed 18_01 design, drawn from the MOD cels in screen space.
// Root (250,220). Neck, knees/heels/toe bearings, elbow/palm pairs,
// blade side, cloak fold and hem. Hidden limbs during the roll are inferred.
const dir=(a,b)=>Math.atan2(b[1]-a[1],b[0]-a[0]);
const addRay=(p,a,d)=>[p[0]+Math.cos(a)*d,p[1]+Math.sin(a)*d];
const drawings={
'003_00':[258,143,228,235,204,292,169,275,233,284,292,9,222,161,221,195,294,159,269,145,-1,201,173,164,239],
'003_01':[257,143,232,237,233,298,174,272,236,268,298,6,222,153,232,184,295,145,260,134,-1,196,163,170,227],
'431_00':[250,143,218,228,191,283,170,278,231,309,283,8,220,165,205,198,287,151,274,176,-1,187,181,127,203],
'431_02':[264,145,222,231,194,285,168,274,234,302,285,10,230,161,220,184,295,166,317,194,-1,199,164,139,202],
'431_03':[326,224,231,220,178,254,134,278,254,236,276,40,292,236,271,235,317,262,340,265,1,268,183,201,160],
'431_05':[316,182,231,224,180,258,153,277,247,229,231,173,284,204,278,215,337,151,353,151,1,245,163,151,158],
'431_06':[318,186,228,212,168,232,163,219,235,181,263,150,283,199,264,217,337,158,350,171,1,245,163,168,177],
'431_07':[326,205,232,197,170,202,169,229,235,172,250,148,294,218,273,230,344,172,360,199,1,251,162,176,150],
'431_08':[325,237,232,229,170,234,175,242,191,200,186,-151,307,205,289,200,343,269,359,211,-1,250,254,189,214],
'431_09':[326,207,231,223,170,214,179,238,194,204,178,153,296,188,268,180,350,232,371,196,-1,255,250,163,266],
'431_11':[178,247,228,194,195,139,-147,251,257,212,231,166,214,241,242,229,174,281,146,253,-1,190,182,96,194],
'431_12':[187,176,236,244,252,299,49,271,246,309,293,36,218,156,246,168,158,197,154,172,1,131,132,53,105],
'431_13':[211,154,215,235,267,255,55,286,219,335,256,9,240,133,272,153,194,183,176,187,1,139,117,45,125],
'431_17':[264,145,217,227,220,287,170,285,221,330,265,24,296,148,313,173,238,173,223,175,1,204,155,132,126],
'431_18':[249,143,221,230,192,285,172,275,232,309,285,8,282,157,296,189,212,153,217,174,1,187,178,111,190],
'601_04':[257,143,231,236,217,296,170,271,235,287,296,10,224,147,211,178,222,126,250,118,1,314,172,350,222],
'601_05':[257,143,223,232,204,291,171,273,235,294,291,9,293,137,272,112,228,121,245,81,1,312,142,365,192],
'601_06':[250,143,224,232,198,288,170,276,234,306,288,8,284,158,282,116,215,133,216,127,1,304,179,379,201]
};
function followCel(name,base,x,y){const row=drawings[base].slice();row.splice(-2,2,x,y);drawings[name]=row}
followCel('431_01','431_00',141,201);
followCel('431_04','431_03',188,164);
followCel('431_10','431_07',155,148);
followCel('431_14','431_13',54,102);
followCel('431_15','431_13',47,152);
followCel('431_16','431_13',60,173);
drawings['601_07']=[248,143,223,230,197,287,170,276,232,307,287,10,212,145,209,123,282,154,274,184,1,304,180,354,201];
drawings['601_08']=[250,143,218,229,190,284,165,277,231,307,284,7,216,156,192,184,282,155,276,182,1,177,149,107,191];
function sketch(id){
 const name=data.names[id].slice(3),r=drawings[name];
 if(!r||r.length!==25)throw Error('缺少火柴人姿态 '+name);
 const xy=i=>r.slice(i,i+2),hip=[250,220],neck=xy(0),body=dir(hip,neck);
 const head=addRay(neck,body,53),hands=[xy(14),xy(18)],axis=dir(hands[1],hands[0]);
 const center=hands[0].map((v,j)=>(v+hands[1][j])/2);
 const blade=addRay(center,axis,100),tail=addRay(center,axis,-113);
 const cape=xy(23),fold=xy(21),cloth=dir(neck,cape);
 const toes=[r[6],r[11]].map(v=>v*Math.PI/180);
 return {hip,neck,head,body,k1:xy(2),f1:xy(4),k2:xy(7),f2:xy(9),toes,elbows:[xy(12),xy(16)],hands,center,axis,blade,tail,face:r[20],cape,fold,cloth,airborne:id>=7&&id<=14};
}
function ink(c,id){
 const g=sketch(id),{hip,neck,head,k1,k2,f1,f2,elbows,hands,blade,tail,axis,face}=g;
 c.save();c.lineWidth=3.3;c.lineJoin=c.lineCap='round';
 function line(color,...pts){c.strokeStyle=color;c.beginPath();for(const p of pts)c.lineTo(...p);c.stroke()}
 const dark='#252736';
 line('#00867d',neck,g.fold,g.cape,hip);line(dark,neck,hip,k1,f1);line(dark,hip,k2,f2);
 for(const [j,a] of [f1,f2].entries()){
  const d=g.toes[j];line(dark,a,addRay(a,d+(Math.cos(d)<0?-2.2:2.2),6),addRay(a,d,16),a);
 }
 c.beginPath();c.arc(...head,40,0,7);c.stroke();
 line('#a01f40',tail,blade);
 c.beginPath();c.moveTo(...blade);c.quadraticCurveTo(...addRay(blade,axis+1.28*face,62),...addRay(blade,axis+2.28*face,94));c.stroke();
 for(let j=0;j<2;j++)line(j?'#12719c':'#d24a28',neck,elbows[j],hands[j]);
 for(const p of [hip,neck,k1,k2,f1,f2,...elbows,...hands]){c.beginPath();c.arc(...p,3.7,0,7);c.fillStyle='#fff';c.fill();c.strokeStyle=dark;c.stroke()}
 c.restore();
}
function showStudy(id){
 const canvas=el('study'),c=canvas.getContext('2d');
 if(canvas.dataset.cel===String(id))return;
 c.save();c.setTransform(1,0,0,1,0,0);c.clearRect(0,0,canvas.width,canvas.height);
 c.translate(520,370);c.scale(2,2);c.translate(-250,-185);ink(c,id);c.restore();
 el('studyName').textContent=data.names[id];canvas.dataset.cel=id;
}
