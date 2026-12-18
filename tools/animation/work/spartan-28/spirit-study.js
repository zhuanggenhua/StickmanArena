// Hand-plotted 05 pose targets from goku-spirit-context/source/stage-00..03.
// Screen left/right. Arm ends are the palm and outside fingertip.
const spiritKeys=[
 {f:12,name:'起手',head:[257,106],hip:[254,207],arms:[[237,140,201,134,205,94,211,85],[275,140,312,133,308,94,302,85]],legs:[[251,210,223,240,199,274,191,288],[257,210,290,237,306,263,321,270]]},
 {f:26,name:'托举',head:[257,90],hip:[258,191],arms:[[240,125,206,96,187,51,174,46],[275,125,305,93,321,47,333,40]],legs:[[255,195,229,234,216,271,209,287],[261,195,284,232,283,270,295,283]]},
 {f:88,name:'后仰',head:[241,80],hip:[271,177],arms:[[230,121,194,92,180,49,166,44],[263,108,292,76,293,30,303,23]],legs:[[268,181,236,211,220,257,216,273],[274,181,288,220,275,252,286,266]]},
 {f:113,name:'下压',head:[301,163],hip:[244,204],arms:[[264,152,258,197,279,233,289,244],[299,152,334,191,313,232,305,245]],legs:[[241,207,209,232,194,276,184,290],[248,207,297,207,342,246,357,256]]}
];
function spiritStudy(t){
 const f=t*60,blend=sealEase(.035,.2,t)*(1-sealEase(2.32,2.94,t));
 const [a,b,c,d]=spiritKeys;
 const mix=(x,y,u)=>Array.isArray(x)?x.map((v,i)=>mix(v,y[i],u)):x+(y-x)*u;
 // The brief forward pass keeps both hands outside the face on release.
 const swing={head:[281,102],hip:[264,185],arms:[[252,144,283,153,326,146,339,142],[285,132,325,111,367,112,379,117]],legs:c.legs};
 const pass={head:[265,94],hip:[267,182],arms:[[243,134,248,95,284,66,298,60],[276,122,312,95,351,72,363,68]],legs:c.legs};
 const [from,to,u]=f<26?[a,b,sealEase(12,26,f)]:f<103?[b,c,.18*sealEase(26,72,f)+.82*sealEase(72,88,f)]:
   f<106?[c,pass,sealEase(103,106,f)]:f<108?[pass,swing,(f-106)/2]:f<113?[swing,d,sealEase(108,113,f)]:[d,d,1];
 const index=f<19?0:f<81?1:f<108?2:3;
 // Near arm crosses the face. Keep its sleeve and arm in one depth plane.
 const result={blend,index,k:-1,nearCrossing:f>=104.5 && f<109};
 for(const key of ['head','hip','arms','legs'])result[key]=mix(from[key],to[key],u);
 return result;
}
