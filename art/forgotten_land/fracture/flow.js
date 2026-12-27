'use strict';
// This module owns journey state only. The web slice never writes to Godot saves.
const acts=[
  {key:'Arena',name:'空席角斗场',number:'一',floor:70.44,weather:'sparks',roads:['断像高台','炉火街'],routes:[['relic'],['market','forge']]},
  {key:'Station',name:'末班车站',number:'二',floor:69.85,weather:'rain',roads:['人行天桥','旧站台'],before:'ticket',routes:[['phone'],['case','seat']]},
  {key:'Sea',name:'纸海尽头',number:'三',floor:70,weather:'paper',roads:['灯塔航线','漂流海湾'],after:'port',routes:[['light'],['bottle','rack']]}
];
const scenes=typeof module!=='undefined'?acts.map(a=>require('./'+a.key.toLowerCase()+'_path.json')):journeyPaths;
const encounters={
  relic:['无名遗物','残影','gem','有人把自己的影子留在了石像脚下。你刚抬起手，它便跟着动了。',[
    ['带走残影','出拳时留下残影',0,0,'echo'],['取走铜环','旧币 +3',3,0]]],
  market:['流浪商人','交易','tent','“我也上过那座擂台。打输了，就留在这儿给后来的人缠拳带。”',[
    ['买下拳带','旧币 −2　力道 +1',-2,1],['替他看摊','旧币 +1',1,0]]],
  forge:['旧锻炉','强化','hammer','炉火还没熄。铁匠敲了敲你空着的手，示意你把拳头伸过来。',[
    ['铸造指虎','旧币 −2　力道 +2',-2,2],['借火淬拳','击中时迸出火星',0,0,'ember']]],
  ticket:['无人售票处','车票','ticket','窗口里伸出一只手。两张车票的终点都印着“末班车站”。',[
    ['领取旧车票','背面粘着两枚旧币',2,0],['交回纪念票','力道 +1',0,1]]],
  phone:['红色电话亭','来电','phone','“听见了吗？我就是错过了末班车的你。”话筒里传来一记迟了半拍的拳响。',[
    ['记住节拍','击中后多一次回响',0,0,'pulse'],['取出退币','旧币 +3',3,0]]],
  case:['无主行李','旧币','chest','箱里有一件演出服，袖口缝着几枚旧币。衣领上还留着名字。',[
    ['送到招领处','领取酬金 2 枚',2,0],['留下演出服','力道 +1',0,1]]],
  seat:['候车长椅','歇脚','seat','你坐下后，原本空荡的座椅上浮出一位拳手反复练习的痕迹。',[
    ['照着练一次','力道 +1',0,1],['追随他的身影','奔跑时留下残影',0,0,'echo']]],
  light:['折纸灯塔','引路','tower','守灯人折下一束光，问你想照亮舞台，还是照亮自己。',[
    ['点亮舞台','击中时散开纸片',0,0,'paper'],['点亮双拳','力道 +1',0,1]]],
  bottle:['漂流瓶','来信','bottle','瓶里装着一张欠条。有人用歪歪扭扭的字写着“欠你一场好戏”。',[
    ['拿走船钱','旧币 +2',2,0],['收下纸条','击中后多一次回响',0,0,'pulse']]],
  rack:['纸刃架','强化','hammer','一把纸刀，一对纸护腕。风从纸锋上掠过，听起来像刀剑出鞘。',[
    ['系上护腕','旧币 −2　力道 +2',-2,2],['折一把纸刀','击中时散开纸片',0,0,'paper']]],
  port:['帆下小摊','补给','tent','“上船之前，还想添点什么？过了这片海，这些钱就只是纸了。”',[
    ['买下压舱石','旧币 −3　力道 +2',-3,2],['接住一枚火种','击中时迸出火星',0,0,'ember']]]
};
const traits={echo:'残影',ember:'火星',pulse:'回响',paper:'飞纸'};
function start(act=0,carry){
  const bag=carry||{coins:4,power:1,fx:[]};
  return {act,bag,base:bag,side:null,done:[],event:null,mode:'map'};
}
function plan(s,side){
  const a=acts[s.act],m=scenes[s.act],path=side?m.lower:m.upper;
  const stops=a.routes[side].map((key,j)=>({key,index:m.stops[side][j],label:m.labels[side][j],side}));
  if(a.before)stops.unshift({key:a.before,index:m.commonIndex,label:m.commonLabel,side:null});
  if(a.after)stops.push({key:a.after,index:m.commonIndex[side],label:m.commonLabel,side:null});
  stops.push({key:'goal',index:path.length-1,label:m.goalLabel,side:null});
  return stops.map(q=>({...q,pos:path[q.index]}));
}
function target(s,side){
  if(s.mode!=='map'||(side!==0&&side!==1)||(s.side!==null&&s.side!==side))return null;
  return plan(s,side)[s.done.length];
}
function advance(s,side){
  const n=target(s,side);
  if(!n)return s;
  return {...s,side:s.side??n.side,event:n.key,mode:n.key==='goal'?'stage':'event'};
}
function resolveStop(s,index){
  if(s.mode!=='event')return s;
  const choice=encounters[s.event][4][index];
  if(!choice||choice[2]+s.bag.coins<0)return s;
  const [,,cost,gain,fx]=choice;
  const bag={coins:s.bag.coins+cost,power:s.bag.power+gain,fx:s.bag.fx.slice()};
  if(fx){if(bag.fx.includes(fx))bag.power++;else bag.fx.push(fx);}
  return {...s,mode:'map',event:null,bag,done:[...s.done,s.event]};
}
function nextAct(s){
  if(s.mode!=='stage')return s;
  return s.act===acts.length-1?start():start(s.act+1,s.bag);
}
if(typeof module!=='undefined')module.exports={acts,encounters,start,plan,target,advance,resolveStop,nextAct};
