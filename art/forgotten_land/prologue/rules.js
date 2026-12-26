'use strict';
// Persistent data for the prologue. Animation and camera state live in the view.
const journey=(()=>{
  const roles=[
    {id:'Spartan',name:'斯巴达',run:'GuardRun',idleMs:1000,runMs:500,mark:'helm',gift:'长矛 · 圆盾',color:'#ffb86a'},
    {id:'Martial',name:'武道服',run:'MartialRun',idleMs:660,runMs:700,mark:'gi',gift:'拳脚 · 气劲',color:'#ffe298'},
    {id:'Ninja',name:'忍者',run:'NinjaRun',idleMs:1200,runMs:433,mark:'wind',gift:'忍具 · 遁术',color:'#8defea'}
  ];
  const allRoles=[...roles,
    {id:'Navigator',name:'领航员',run:'NavigatorRun',idleMs:1000,runMs:1000,mark:'compass',color:'#a4eee0'},
    {id:'Conductor',name:'列车长',run:'ConductorRun',idleMs:1000,runMs:1000,mark:'rail',color:'#ffbd81'}
  ];
  const stages=[{
    owner:'Spartan',goal:'守住关口，找到旗手',labels:['海岸前哨','狭道伏兵','箭雨坡','海蚀洞','最后的盾墙','负伤的旗手'],
    intro:'我不打仗，只管补给。走山路得认记号，走上坡可得留神头顶。',
    id:'pass',name:'温泉关',market:'关隘补给摊',stall:'PassStall',closeup:'PassShop',
    goods:[
      {id:'water',name:'陶制水壶',cost:3,mark:'bottle',use:'给旗手送水，获赠红缨',line:'山泉水，今天刚灌的。上头那个举旗的，嗓子都快喊哑了。'},
      {id:'blade',name:'青铜短剑',cost:5,mark:'sword',use:'没有山脊信物也能打开洞中支路',line:'我只拿它割绳。洞里索子泡了海水，打的结比石头还硬。'},
      {id:'shield',name:'青铜圆盾',cost:4,mark:'shield',use:'在箭雨坡亲自救援，终战多得 2 枚旧币',line:'背带我重新缝过了。举高一点，还能给旁边的人也挡一挡。'}
    ],
    stories:[
      {id:'ridge',name:'山间小径',image:'HotGates',upper:['guide','scout'],lower:['pay','crate']},
      {id:'storm',name:'风暴余波',image:'StormGates',upper:['rope','sail'],lower:['wreck','cargo']}
    ]
  },{
    id:'court',owner:'Martial',name:'云庭武会',goal:'找到缺席的对手',labels:['入场试手','守擂弟子','红绸擂','临水茶亭','决胜擂台','空着的席位'],
    market:'场边茶铺',stall:'CourtStall',closeup:'CourtShop',intro:'今日头一场，两个擂主只来了一个。听说有人拿着另半张名帖去了池边。',
    goods:[
      {id:'tea',name:'回甘茶',cost:3,mark:'bottle',use:'终场请人喝茶，得武会印章',line:'我这一壶刚好两碗。找着那位没来的人，替我带一碗。'},
      {id:'scroll',name:'对阵卷轴',cost:5,mark:'book',use:'在临水茶亭查明对手的去向',line:'看清楚对阵表下面的小字。临时换场的人都写在那了。'},
      {id:'gloves',name:'红拳套',cost:4,mark:'gi',use:'陪小徒弟试招，终战多得 2 枚旧币',line:'拳头收着些。隔壁摊的茶碗就剩半套了。'}
    ],stories:[{id:'court',name:'缺席的对手',image:'Courtyard',upper:['invite','coach'],lower:['teaBox','fan']}]
  },{
    id:'mist',owner:'Ninja',name:'雾隐山道',goal:'把密函送到山门',labels:['竹径暗哨','村口拦截','月下追兵','雾中栈道','山门守卫','收信人'],
    market:'林间忍具摊',stall:'MistStall',closeup:'MistShop',intro:'有两拨人打听过你。一拨要信，另一拨问你受没受伤。',
    goods:[
      {id:'salve',name:'止血药',cost:3,mark:'bottle',use:'替信使包扎，得一枚竹哨',line:'给走夜路的人备的。塞子拔开就是药，别倒着拿。'},
      {id:'kunai',name:'苦无',cost:5,mark:'sword',use:'割开栈道上的机关，找到真信使',line:'刃背不反光。用它挑断丝线，铃铛就不会响。'},
      {id:'star',name:'手里剑',cost:4,mark:'wind',use:'陪信使过桥，终战多得 2 枚旧币',line:'朝那盏引路灯试试。失了光，追兵就看不清脚下了。'}
    ],stories:[{id:'mist',name:'两封密函',image:'MistPass',upper:['reed','monk'],lower:['raft','pack']}]
  },{
    id:'sea',owner:'Navigator',name:'纸海尽头',goal:'带迷航的船找到灯塔',labels:['浅滩来客','封港船队','逆风抢滩','潮汐暗渠','沉船湾','守灯人'],
    market:'码头杂货摊',stall:'SeaStall',closeup:'SeaShop',intro:'潮水一涨，地图上的墨迹就要散了。想抄近路，趁现在。',
    goods:[
      {id:'flask',name:'淡水瓶',cost:3,mark:'bottle',use:'给守灯人送水，换一枚海螺',line:'他在灯塔上守了三天，喝的都是雨水。'},
      {id:'atlas',name:'航海图',cost:5,mark:'book',use:'辨认潮汐暗渠里的航标',line:'别只看海岸线。把图翻过来，有人记下了退潮的时刻。'},
      {id:'lantern',name:'信号灯',cost:4,mark:'lamp',use:'沿岸牵船，终战多得 2 枚旧币',line:'雾里别喊，举高它。船长看得见。'}
    ],stories:[{id:'sea',name:'消失的航线',image:'PaperSea',upper:['pilot','shell'],lower:['pier','net']}]
  },{
    id:'rail',owner:'Conductor',name:'末班车站',goal:'让最后一名乘客上车',labels:['检票口','拦路货车','车厢追逐','废弃月台','最后一道闸','候车人'],
    market:'站台小卖部',stall:'RailStall',closeup:'RailShop',intro:'售票窗早关了。我这儿还有一张票。奇怪的是，每天打烊它都自己回来。',
    goods:[
      {id:'drink',name:'热饮',cost:3,mark:'bottle',use:'替候车人暖手，获赠纪念车票',line:'那孩子等了一宿，给他捂捂手吧。'},
      {id:'trainTicket',name:'车票',cost:5,mark:'book',use:'在废弃月台找到加停的车次',line:'上面印着昨天的日期。认票的那班车却还没开走。'},
      {id:'flashlight',name:'手电筒',cost:4,mark:'lamp',use:'帮旅客抬行李，终战多得 2 枚旧币',line:'穿过行李车的时候，记得照亮脚下。'}
    ],stories:[{id:'rail',name:'多停一分钟',image:'Terminus',upper:['porter','whistle'],lower:['parcel','case']}]
  }];
  const plain={id:'Plain',name:'抽象的人形',run:'Run',idleMs:1000,runMs:500,mark:'mark'};
  const relics={
    log:['潮汐表','book','潮汐暗渠'],conch:['海螺','compass','守灯人'],railNo:['旧站牌','rail','废弃月台'],stub:['纪念车票','rail','候车人'],
    seaTag:['码头货签','book','航海图减 2 枚旧币'],railTag:['行李签','book','车票减 2 枚旧币'],
    chart:['炭笔地图','book','山脊向导'],cord:['引路红绳','mark','巡山老兵'],
    rope:['救生绳','mark','守望人'],sail:['旧帆布','wind','落水的水手'],
    receipt:['摊主的货签','book','短剑减 2 枚旧币'],letter:['未寄出的信','book','海蚀洞'],
    invite:['半张名帖','book','观武廊'],knot:['师门绳结','mark','练拳师父'],stamp:['武会印章','gi','茶亭之约'],
    trail:['竹节暗号','wind','桥上信使'],bell:['止音铃','mark','守桥人'],whistle:['竹哨','wind','山门回礼'],
    plume:['盔上的红缨','helm','旗手的回礼'],teaTicket:['茶铺货签','book','卷轴减 2 枚旧币'],mistTicket:['忍具货签','book','苦无减 2 枚旧币']
  };
  const role=s=>roles.find(r=>r.id===s.costume)||plain;
  const ownerOf=id=>allRoles.find(r=>r.id===id);
  const home=id=>stages.find(a=>a.owner===id);
  const setting=s=>s.plans[Math.max(0,s.region-1)]?.stage;
  const stock=s=>setting(s)?.goods||[];
  const item=(s,id)=>{
    if(relics[id]){const [name,mark,source]=relics[id];return {name,mark,source}}
    for(const z of stages){
      const g=z.goods.find(o=>o.id===id);
      if(g)return {...g,source:z.market};
    }
  };
  const pick=(a,rng)=>a[Math.floor(rng()*a.length)];
  const local=['veteran','supplies'],later=['arrows','trace'];
  const second={veteran:'outlook',supplies:'roadside',arrows:'escort',trace:'cave'};
  const lane=k=>Object.keys(second).find(entry=>entry===k||second[entry]===k);
  function missed(s,k){
    if(k==='shop')return later.some(key=>s.history.includes(key));
    const entry=lane(k);
    if(!entry)return false;
    return (local.includes(entry)?local:later).some(other=>other!==entry&&s.history.includes(other));
  }
  const unknown=(s,k)=>k==='supplies'&&!!s.mystery;
  const rounds=[{id:'Plain',name:'新晋斗士',coins:2},{id:'Sentry',name:'持盾卫士',coins:3},{id:'Veteran',name:'角斗老兵',coins:5}];
  // Only encounters are sampled. The next destination has no value until the player confirms.
  function start(rng=Math.random,preview=''){
    const pool=stages.map(stage=>{
      const story=stage.stories.find(v=>v.id===preview)||pick(stage.stories,rng);
      return {stage,story,upper:pick(story.upper,rng),lower:pick(story.lower,rng),
        mystery:pick(['arena','purse','porterPay',null,null],rng)};
    });
    return {node:'start',region:0,costume:null,pool,plans:[],party:[],follower:null,
      coins:0,bag:[],history:[],journal:[],fights:0,ending:null,duel:null,won:0};
  }
  function dress(s,id){
    if(s.node!=='concept'||s.costume||!roles.some(r=>r.id===id))throw Error('请在光柱前选择初始舞装');
    return {...s,plans:[s.pool.find(p=>p.stage.owner===id)],party:[id],costume:id};
  }
  function offers(s){
    if(s.node!=='threshold'||s.region<1||s.region>=3)return [];
    // Fixed clockwise order from the current stage. A visited stage is permanently spent.
    const i=stages.indexOf(setting(s))+1;
    return stages.slice(i).concat(stages.slice(0,i)).filter(z=>!s.party.includes(z.owner)).slice(0,3);
  }
  function enter(s,id){
    if(!offers(s).some(z=>z.id===id))throw Error('请从传送门选择一个未到访的舞台');
    const plan=s.pool.find(p=>p.stage.id===id);
    return begin({...s,plans:s.plans.concat(plan),party:s.party.concat(plan.stage.owner)},plan);
  }
  function begin(s,plan){
    const {story,upper,lower,mystery}=plan;
    return {...s,node:'outpost',region:s.region+1,story,upper,lower,mystery,history:['outpost'],assisted:null,ending:null,won:0};
  }
  function next(s){
    if(s.duel)return [];
    if(!s.region)return ({start:['concept'],concept:s.costume?['fight']:[],fight:['gate']})[s.node]||[];
    if(s.node==='outpost')return [...local];
    if(Object.hasOwn(second,s.node))return [second[s.node]];
    if(local.some(k=>second[k]===s.node))return ['pass'];
    if(s.node==='pass')return ['shop',...later];
    if(s.node==='shop')return [...later];
    if(later.some(k=>second[k]===s.node))return ['last'];
    return ({last:['summit'],summit:['threshold']})[s.node]||[];
  }
  // One accepted duel per displayed round. A duplicate click for a stale round has no effect.
  function challenge(s,round){
    if(!s.duel||s.duel.round!==round||!rounds[round])return s;
    const bank=s.duel.bank+rounds[round].coins;
    return {...s,duel:{round:round+1,bank},fights:s.fights+1};
  }
  function collect(s){
    if(!s.duel)return s;
    return {...s,coins:s.coins+s.duel.bank,won:s.duel.round,duel:null};
  }
  const events={
    pilot:['搁浅的领港船','老人用桨柄挑起一张潮汐表。“见着水底的屋顶，就往东走。”','记下潮时','log'],
    shell:['贝壳里的钟声','你听见壳里有人报时，沙滩上的数字正好连成一张潮汐表。','记下潮时','log'],
    pier:['失物招领','码头贴着告示。招领的是一张失物告示，归还告示的人可以领取赏钱。','交还告示',null,3],
    net:['空网','渔网里没鱼，倒有一张干透的货签和两枚旧币。','解开渔网','seaTag',2],
    porter:['搬运工','搬运工撬下一块旧站牌。“拿好。今天是它最后一次派上用场了。”','接住站牌','railNo'],
    whistle:['报站声','广播念了一个地图上没有的站名。只有墙角的旧站牌知道那是哪儿。','取下站牌','railNo'],
    parcel:['寄错的包裹','你照着地址找过去，才发现失主就是面前这位不停问路的人。','领份谢礼',null,3],
    case:['无人认领的箱子','空箱只剩一张行李签。你抖了抖夹层，又掉出两枚旧币。','收好行李签','railTag',2],
    purse:['路边的钱袋','路牌背面系着一个钱袋。布面上写着“给下一个没带路费的人”。','带上盘缠',null,4],
    porterPay:['赶路的搬运工','一摞木箱摇摇欲坠。你扶了一把，搬运工腾出手，从口袋摸出两枚旧币。','收下谢礼',null,2],
    guide:['山路向导','“他们嫌我举不稳盾。可这座山，闭着眼睛我也能走。”他用一截木炭在你手里画了张地图，最后一笔穿过海蚀洞。','记住近路','chart'],
    scout:['巡山老兵','“又有人在问后山怎么走。”老兵把一根褪色的红绳塞给你。“洞里还有半截，顺着摸就能出去。”','接过红绳','cord'],
    rope:['守望人','山顶传来三声短哨。“听，下面有人回了两声。”守望人把救生绳的一头递过来，另一头仍紧紧绕在他腰间。','接过绳子','rope'],
    sail:['落水的水手','“船是没了，可船上的人还没数齐。”他撕下仅剩的半面船帆，打了两个结。“兜得住一个人。”','带走帆布','sail'],
    pay:['遗落的军饷','一只鼓鼓囊囊的钱袋压在断辐底下。解开来，里面全是用作计数的石子。只有三枚是钱。','捡起旧币',null,3],
    crate:['错送的木箱','箱子上写着“送往关口，勿倒置”。你把倒扣的箱子翻了个面，两枚旧币和一张补给摊的货签滑了出来。','收起货签','receipt',2],
    wreck:['退潮的残骸','海浪把一截船首推到岸上。木头雕成的兽嘴一张一合，每退一次潮，就吐出一枚旧币。第三次，它合上了嘴。','拾起旧币',null,3],
    cargo:['漂来的货篓','篓子里十几只陶壶全碎了。篓底还捆着一张补给摊货签，背面粘着两枚旧币。','收起货签','receipt',2],
    invite:['抄帖人','“这半张是你的。另一半么，刚被一只白鹤叼走了。”墨迹还没干，脚下一串湿爪印通向池边。','接下名帖','invite'],
    coach:['练拳师父','师父把绳结按在你掌心。“见到系同样绳结的人，就问他还记不记得当初怎么说的。”','收好绳结','knot'],
    teaBox:['摔碎的茶盏','茶客在桥上练拳，打翻了整盘茶。你接住最后一盏，他把茶钱和茶铺的货签一并塞给你。','替他付账','teaTicket',2],
    fan:['撂在桥头的扇子','扇上题着“全场第一”。你刚把扇子捡起，失主就跑来，塞给你三枚谢礼，叫你千万别打开。','收下谢礼',null,3],
    reed:['桥上信使','桥上那人递来一截竹子。三长一短的刻痕，跟你信封上的印迹一模一样。','记下暗号','trail'],
    monk:['守桥人','“只要听见铃声，下面的人就会跑。”守桥人用一团棉花裹住铃舌，示意你照着做。','带走铃铛','bell'],
    raft:['搁浅的竹筏','筏上只有一只装满石子的布袋，石子底下压着三枚旧币。吊牌写着“此路不通”。','捡起旧币',null,3],
    pack:['被树枝勾住的包裹','一个包裹在溪谷上方晃来晃去。你把它摘下，里面是两枚旧币和一张忍具摊的货签。','收起货签','mistTicket',2]
  };
  const aided=s=>s.history.includes('veteran')||s.bag.includes(stock(s)[1]?.id);
  const ticket=s=>({pass:'receipt',court:'teaTicket',mist:'mistTicket',sea:'seaTag',rail:'railTag'})[setting(s)?.id];
  const price=(s,g)=>g.cost-(g.id===stock(s)[1]?.id&&s.bag.includes(ticket(s))?2:0);
  const battle=(s,k)=>k==='fight'?2:k==='pass'?3:k==='last'?4+(s.assisted&&s.bag.includes(stock(s)[2]?.id)?2:0):0;
  // Each route pairs a decision with a short scene in the landscape.
  // The quiet stops have no loot table. Their dialogue follows what happened earlier.
  const beats={
    ridge:{
      outlook:['石缝里的哨兵','“别看海。你听，靴底的石子是从咱们背后滚下来的。”'],
      roadside:['磨刀人','“石洞口封了粗索。前面卖水的老头也卖刀，记得问。”'],
      trace:['半截红绳','石缝里露出绳结。摸过去，另一边有人轻轻拽了一下。','洞里传来脚步声，拦路的粗索绷得像弓弦。'],
      request:['掉队的伤员','一名断了鞋带的伤员靠在岩石下。箭雨稍停，他往山坡下指了指。“我认得路，借我一面盾，还是你陪我走？”','陪他穿过箭雨','替他引开弓手'],
      escort:['坡下的担架','他把担架推给了另一个人。“我还能走。你去管那些追兵。”','你在高处敲响盾牌。坡下的担架趁机滑进了岩缝。'],
      guard:'追击的弓手',detour:'山口伏兵'
    },
    storm:{
      outlook:['崖顶灯语','“看那盏灯，隔一会儿就灭一次。那船上还有人。”'],
      roadside:['补帆人','“想救人就先割帆。带把短剑，别拿牙咬。”'],
      trace:['搁浅的桅杆','桅杆下传出两声敲击。你朝水面回敲了两下。','翻起的船帆压住舱门。有人在黑暗里喊了一声。'],
      request:['没有桨的船夫','破浪里漂着一只小艇。船夫抓住你抛下的绳子，却把另一头递给了身后的水手。','拉他们上岸','跑去点亮岸灯'],
      escort:['礁石上的人影','最后一个人终于上岸。绳子一松，船夫坐在地上笑了。','小艇跟着岸上的火光，绕开了露头的暗礁。'],
      guard:'抢滩的前锋',detour:'烽火台守敌'
    },
    court:{
      outlook:['晒衣场','“这件练功服还在滴水。有人背着师父往池边去了。”'],
      roadside:['写帖人','“摊上的对阵卷轴翻到背面，那里记着换过的场地。”'],
      trace:['两只茶盏','桌上的两只茶盏还热着，水面映出池边的竹筏。','一串湿脚印在石阶上断了。亭子里空无一人。'],
      request:['临时替补','一个小徒弟在台边比划，拳套大得直往下掉。“能陪我练一轮吗？我还没敢站到台上去。”','陪他试招','带他去看高手'],
      escort:['擂台侧门','小徒弟把拳套系紧，抢在你前面跳上了台。','他看完一招，凑近你说：“我看出他落地时的破绽了。”'],
      guard:'替补擂主',detour:'水上推手'
    },
    mist:{
      outlook:['歇脚的信使','“要是听到两声铃响，就把信藏好。有人冒我的名。”'],
      roadside:['修伞匠','“栈道底下全是细线。我用忍具摊的苦无才挑得开。”'],
      trace:['林间铜铃','你按住铃舌，等到竹林里有人打出相同的暗号。','风停了，铃声却越来越近。'],
      request:['背着空箱的人','一个和你穿得一模一样的信使拦住你。“他们盯上了我这只空箱。咱们一起走，还是分头走？”','和他一起过桥','分头引开追兵'],
      escort:['无声的木桥','他将空箱推入溪中，脚步声紧追着水流远去。','两条小路上各留下一串脚印。追兵在原地吵了起来。'],
      guard:'桥头追兵',detour:'截信的暗哨'
    },
    sea:{
      outlook:['退潮的屋顶','“烟囱露出来才有路。别把那排屋脊认成浪花。”'],
      roadside:['折船的孩子','“摊主画的航海图要倒着看，才知道哪条街还没淹。”'],
      trace:['水下的街灯','潮水下降了半尺，街灯从海里一盏盏亮出来。','灯光在脚下晃动。水太深，根本分不清路。'],
      request:['逆风的纸船','一条纸船在风里原地打转。船上的人扯着缆绳问你：“走岸边那条窄路，还是借风冲过去？”','沿岸牵船','替他扯起风帆'],
      escort:['旧码头','船头擦着石阶停下，船夫把湿透的缆绳卷成了一个圈。','鼓起的帆突然松开，船头稳稳地转向了灯塔。'],
      guard:'拦船的私掠者',detour:'暗渠守卫'
    },
    rail:{
      outlook:['巡线人','“这块旧站牌还认得路。你听，广播刚才差点念出来。”'],
      roadside:['剪票员','“过期的票也有用。小卖部那张，刚好印着昨天的站名。”'],
      trace:['停摆的站钟','分针倒转了一格，锈住的门锁轻轻弹开。','秒针卡在了最后一格，门后传来敲玻璃的声音。'],
      request:['追车的旅客','一位旅客拖着箱子追在车后。“我买到了票，可行李还没上车！”车门就要关上了。','帮他抬行李','去前车厢拉铃'],
      escort:['行李架','箱子刚放稳，里面就传来一声猫叫。旅客有些不好意思。','铃声响过三遍。旅客终于挤上来，怀里多了只猫。'],
      guard:'巡车人偶',detour:'旧站检票员'
    }
  };
  const relief=(s,k)=>{
    const b=beats[s.story.id],line=b[k];
    const hasHelp=aided(s);
    const phrase=((k==='trace'&&!hasHelp)||(k==='escort'&&s.assisted===false))?line[2]:line[1];
    return {title:line[0],story:phrase,mark:k==='trace'?'eye':'book',quiet:true};
  };
  function opponent(s){
    const b=beats[s.story.id];
    return s.ending?b.detour:s.assisted?b.guard:setting(s).labels[4];
  }
  function encounter(s,k){
    if(!s.region)return null;
    if(['outlook','roadside','escort','trace'].includes(k))return relief(s,k);
    if(k==='arrows'){
      const [title,story,action,alternative]=beats[s.story.id].request;
      const g=stock(s)[2];
      return {title,story,action,assisted:true,mark:g.mark,
        reward:'随后迎战'+beats[s.story.id].guard+(s.bag.includes(g.id)?'　·　'+g.name+' 额外 +2 旧币':''),
        alt:{action:alternative+'　·　前往'+setting(s).labels[4],assisted:false}};
    }
    const e=storyEvent(s,k);
    if(k==='summit'&&s.ending){
      const after=storyEvent(s,'aftermath');
      return {...e,story:after.story+'\n'+e.story};
    }
    return e;
  }
  function storyEvent(s,k){
    const level=setting(s),court=level.id==='court',mist=level.id==='mist';
    const storm=s.story.id==='storm',fromHill=s.history.includes('veteran');
    if(unknown(s,k)){
      if(s.mystery==='arena')return {arena:true};
      const [title,story,action,,coins]=events[s.mystery];
      return {title,story,action,coins,mark:'coin',reward:'旧币 +'+coins};
    }
    if(k==='veteran'||k==='supplies'){
      const [title,story,action,prize,coins=0]=events[k==='veteran'?s.upper:s.lower];
      const effect=prize===ticket(s)?stock(s)[1].name+'减 2 枚':prize?item(s,prize).name+'　·　开启后段支路':'';
      return {title,story,action,prize,coins,mark:prize?item(s,prize).mark:'coin',
        reward:(coins?'旧币 +'+coins+(effect?'　·　':''):'')+effect};
    }
    if(level.id==='sea'||level.id==='rail'){
      const sea=level.id==='sea';
      if(k==='cave'){
        if(!aided(s))return {title:sea?'暗潮':'封住的站台',mark:'coin',coins:2,
          story:sea?'水下的屋脊已经看不见了。漂过来的船板上嵌着两枚旧币。':'门锁锈死了。一只手从窗口伸出来，退给你两枚旧币。',
          action:'继续赶路',reward:'旧币 +2'};
        return {title:sea?'退潮时刻':'临时停靠',mark:sea?'compass':'rail',ending:level.id,
          story:sea?'海水刚刚退到屋檐下。你看见两排从海里升起的烟囱，正好标出了安全的航线。':'旧时刻表上藏着一个小站。只要这里的灯还亮着，末班车就得再停一分钟。',
          action:sea?'沿航标领航':'点亮站灯',reward:sea?'穿过暗渠，避开沉船湾':'加停一站，绕过闸口',
          alt:{action:sea?'照常驶入沉船湾　·　旧币 +2':'直接过闸　·　旧币 +2',coins:2}};
      }
      if(k==='aftermath'&&s.ending)return {title:sea?'穿过纸城':'最后一分钟',mark:sea?'compass':'rail',coins:4,
        story:sea?'船穿过纸折的街道。两侧的窗户依次亮起，前面就是灯塔。':'车门又开了一次。月台尽头传来急促的脚步声。',
        action:sea?'靠岸':'扶住车门',reward:'旧币 +4'};
      if(k==='summit'){
        const gift=s.bag.includes(stock(s)[0].id),prize=gift?(sea?'conch':'stub'):null;
        return {title:sea?'守灯人':'候车人',mark:sea?'compass':'rail',prize,
          story:(sea?(s.ending?'纸城里新亮的灯像一条航线。守灯人吹响了手里的海螺。':'最后一艘船驶出了沉船湾。守灯人把它的名字记进日志。'):
            (s.ending?'小乘客从旧站台一跃上车。时刻表上，那个消失的站名又出现了。':'你挤过最后一道闸，把候车的小乘客送上了车。'))+
            (gift?(sea?'他喝了一口淡水，把海螺交给你。':'他捧着热饮，隔着车窗递出一张纪念票。'):''),
          action:sea?'向灯塔挥手':'目送列车',reward:gift?'获得'+item(s,prize).name:'本幕完成'};
      }
      return null;
    }
    if(court||mist){
      if(k==='cave'){
        if(!aided(s))return {title:court?'茶亭里的脚印':'走错的暗号',mark:'book',coins:2,
          story:court?'茶凉了，座位下有几串湿脚印。你在桌上留下字条，请那人到决胜擂见。':'信上只有几道刻痕。你认不出来，只好沿雾里的木栈道直奔山门。',
          reward:'拾得旧币 +2　·　继续前进',action:'继续前进'};
        return {title:court?'缺席的缘由':'两封相同的信',mark:'gate',ending:level.id,
          story:(fromHill?'你亮出'+item(s,events[s.upper][3]).name+'。':court?'卷轴落款处写着一行小字。':'苦无挑断了暗线。')+
          (court?'那位对手在水边背着受伤的师父，迟迟不肯放手。“能把擂台搬到这儿来吗？”':'受伤的信使递来一封一模一样的信。区别只在于，一封写给山门，一封写给追兵。'),
          reward:court?'改约水边　·　取消决胜擂台':'引开追兵　·　绕过山门守卫',action:court?'请师父作证':'交换信封',
          alt:{action:court?'仍去决胜擂台　·　旧币 +2':'直接送信　·　旧币 +2',coins:2}};
      }
      if(k==='aftermath'&&s.ending)return {title:court?'水上推手':'声东击西',mark:court?'gi':'wind',coins:4,
        story:court?'两人各踩一块浮板。谁先动手谁就落水。最后是师父先笑出了声，两个人一起掉进了池子。':'灯笼朝相反的方向亮了起来。最后一个追兵也从门前跑过，收信人正好推开了门。',
        reward:'另辟蹊径　·　旧币 +4',action:court?'相视一笑':'把信递进去'};
      if(k==='summit'){
        const gift=s.bag.includes(stock(s)[0].id),prize=gift?(court?'stamp':'whistle'):null;
        return {title:court?'同席而坐':'山门回音',mark:court?'gi':'wind',prize,
          story:(court?(s.ending?'水上这一场，在武会的名册上多占了一页。':'那位缺席的对手赶在散场前到了，留着你旁边的一张空凳。'):
           (s.ending?'信使从门后走出来，追兵还在找另一封信。':'真信使拿到了信，在天亮前关上了山门。'))+
           (gift?(court?'你倒了两碗茶，对方在你掌心盖了武会的印。':'你用止血药替他包扎。他留下一枚短短的竹哨。'):''),
          action:court?'向对手行礼':'告别信使',reward:gift?'获得'+item(s,prize).name:'本幕完成'};
      }
      return null;
    }
    if(k==='cave'&&!aided(s))return {
      title:'未寄出的信',mark:'book',prize:'letter',action:'把信送往盾墙',reward:'未寄出的信　·　前往盾墙',
      story:'洞里横着一排绷紧的粗索。你只够得着一封卡在石缝里的信。“回去的时候，别跟他们说，举旗那小子其实很怕黑。”'};
    if(k==='cave'&&!storm)return {
      title:'山道的另一头',mark:'gate',ending:'ridge',action:'赶去报信',reward:'改道山口　·　替换最后的盾墙',
      story:(fromHill?s.upper==='guide'?'照着炭笔地图，你从石壁背后钻了过去。':'你在黑暗里摸到了另一截红绳。':'你割开拦路的粗索，钻进一条石缝。')+
       '脚印从这里一直通向守军背后。山坡上的人还在看海，没人回头。'};
    if(k==='cave')return {
      title:'翻覆的船',mark:'wind',ending:'storm',action:'伸手救人',reward:'改道烽火台　·　替换最后的盾墙',
      story:'船底传来两下敲击声。'+(fromHill?s.upper==='rope'?'你系好救生绳，爬上倾斜的船身。':'你把旧帆布撑在裂开的船舷下。':'你割断缠死的渔网，拉开了舱盖。')+
        '里面的人刚露出头就朝远处指去。雨幕里还有一条船，正往暗礁上撞。'};
    if(k==='aftermath'&&s.ending)return storm?
      {title:'海崖烽火',mark:'wind',coins:4,action:'点燃烽火',reward:'船队靠岸　·　旧币 +4',story:'湿木头只肯冒烟。你拆下盾上的皮带，裹住火把。风把火吹得很低，海面上的帆却一面接一面地转了向。'}:
      {title:'合上山口',mark:'gate',coins:4,action:'合力封路',reward:'守住后路　·　旧币 +4',story:'你把消息带到山口。第一面盾转了过来，接着是第二面、第三面。等到脚步声逼近，窄道已经合得严严实实。'};
    if(k==='summit'){
      const water=s.bag.includes('water');
      const line=s.ending==='storm'?'“船上的人，一个也没少。”':s.ending==='ridge'?'“多亏你叫我们回头看了一眼。”':
        s.bag.includes('letter')?'“谁说我怕黑了？”他飞快地藏起那封信。':s.bag.includes('shield')?'“你盾下的伤员已经到营地了。”':'“旗还在，戏就还没演完。”';
      return {title:'负伤的旗手',mark:'helm',prize:water?'plume':null,action:'邀请旗手随行',
        reward:'普通随从 · 不占舞装位'+(water?'　·　获赠红缨':''),story:line+(water?'你递过水壶，他把头盔上的红缨系在你腕上。':'')+'他想替你扛旗，也愿意留下来，告诉后来者这里发生的事。',
        alt:{action:'请他留下传信　·　旧币 +3',coins:3}};
    }
    return null;
  }
  function visit(s,key,alternative=false){
    if(!next(s).includes(key))throw Error('当前不可前往 '+key);
    const earn=battle(s,key),main=encounter(s,key),e=alternative?main?.alt:main;
    if(alternative&&!e)throw Error('没有这个选项');
    const ended=key==='summit';
    const value={...s,node:key,history:s.history.concat(key),coins:s.coins+earn+(e?.coins||0),
      assisted:e?.assisted??s.assisted,ending:e?.ending||s.ending,bag:e?.prize?s.bag.concat(e.prize):s.bag,
      fights:s.fights+Number(Boolean(earn)),duel:e?.arena?{round:0,bank:0}:null,
      follower:ended&&setting(s).id==='pass'&&!alternative?'斯巴达旗手':s.follower};
    if(key==='gate')return begin(value,s.plans[0]);
    if(ended)value.journal=s.journal.concat({stage:setting(s).name,history:value.history,ending:s.ending,opponent:opponent(s),won:s.won});
    return value;
  }
  function buy(s,id){
    const g=stock(s).find(v=>v.id===id);
    if(s.node!=='shop'||!g||s.bag.includes(id)||s.coins<price(s,g))return s;
    return {...s,coins:s.coins-price(s,g),bag:s.bag.concat(id)};
  }
  return {roles,role,ownerOf,home,setting,stock,item,start,dress,next,enter,visit,battle,buy,price,
    encounter,aided,local,later,second,lane,missed,opponent,unknown,ticket,offers,rounds,challenge,collect};
})();
if(typeof module!=='undefined')module.exports=journey;
