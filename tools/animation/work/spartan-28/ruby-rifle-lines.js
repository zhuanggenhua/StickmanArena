// Original MOD canvas. The rear arm is concealed by the sleeve.
const stance='M226 124L216 221 145 295 149 322 M251 123L311 211 345 303 373 325';
const exFeet=Array(4).fill([[137,316,156,324],[334,321,373,326]]);
const exSourceInk=[
 [229,25,'M225 48L236 113 M209 56L224 88 266 60 M229 58L266 72 326 64',stance,'M214 49C133 89 60 51 60 122Q61 155 126 172Q104 107 221 58','M249 48L409 59 401 83 322 79'],
 [222,25,'M217 48L230 112 M203 51L221 81 256 58 M222 56L261 68 319 60',stance,'M207 56Q62 18 0 53Q1 104 51 125Q64 73 152 77L212 58','M244 43L395 48 402 75 317 77'],
 [227,26,'M219 48L232 113 M207 54L219 81 253 57 M211 53L222 67 297 59',stance,'M211 45C118 123 99 10 15 46Q14 78 50 130Q152 116 211 45','M241 45L403 49 404 77 297 73'],
 [229,25,'M226 48L236 113 M210 53L224 83 265 57 M228 55L266 66 326 59',stance,'M216 46C93 137 87 44 26 60Q24 105 77 144Q185 151 216 46','M250 46L408 50 401 76 321 73']
];
// 18_01 adaptation keys: hip, shoulder, forearm contact, cloth angle and fold
const rifleKeys=[
 [248,238,245,158,179,-47,10],
 [245,238,233,158,172,-83,-6],
 [246,238,225,158,174,-68,14],
 [248,238,245,158,177,-51,8]
];
function riflePlan(i,angle,id){
 const [x,y,s,t,h,swing,fold]=rifleKeys[id];
 const grip=[297,287,289,297][id];
 return {i,angle,hip:[x,y],shoulder:[s,t],center:[grip,h],lag:0,
  cloth:[i,swing,fold],planted:true,nearSleeve:true,goals:[[s+72,h],[grip-18,h]],elbows:[]};
}
