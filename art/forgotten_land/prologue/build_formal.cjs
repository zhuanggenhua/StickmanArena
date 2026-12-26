// Rebuild after an isolated formal_review.gd capture and 24 fps H.264 encode.
const fs=require('node:fs'),path=require('node:path');
const root=__dirname, media=path.join(root,'review-stills');
const file=path.join(root,'references.html');
const src=name=>fs.readFileSync(path.join(media,'formal-'+name)).toString('base64');
const phases=[['opening','手牌全景'],['clones','影分身'],['target','锁定目标'],['clash','交锋特写'],['next','次轮回气']];
const panel=`<!-- formal-start -->
<section id="formal">
<style>
#formal{display:none}
body:has(#formal:target)>:not(#formal){display:none!important}
body:has(#formal:target){margin:0;padding:0;background:#0a131e;max-width:none;overflow:auto}
#formal:target{display:block;color:#f5eddc;width:min(96%,1280px);margin:auto;padding:20px 0 44px;font:16px/1.55 "Microsoft Yahei UI",sans-serif}
#formal .fh{display:flex;align-items:center;justify-content:space-between;gap:15px;flex-wrap:wrap;padding:0 0 14px}
#formal h1{font:600 clamp(18px,2.4vw,28px) serif;margin:0;color:#ffe3aa}
#formal a{color:#ebd6ab}#formal p{color:#bac7d3;margin:14px 0}
#formal button{font:inherit;padding:6px 14px;color:#d3e2ec;background:#172331;border:1px solid #48515a;cursor:pointer}
#formal button[aria-pressed=true]{color:#101a26;background:#edd298}
#formal video,#formal img{width:100%;height:auto;aspect-ratio:16/9;object-fit:contain;max-height:75vh;background:#080e15;border:none;display:block}
#formal [hidden]{display:none}
#formal .ft{display:flex;gap:8px;flex-wrap:wrap;margin-top:12px}
</style>
<div class="fh"><h1>遗忘之地　/　忍者初战</h1><div>Godot　·　战场试作　　<a href="#gate-board">旧战场对照</a>　<a href="#catalog">参考图集</a></div></div>
<video controls muted playsinline preload="metadata" poster="data:image/jpeg;base64,${src('opening.jpg')}" src="data:video/mp4;base64,${src('turn.mp4')}"></video>
<img hidden alt="实机关键帧">
<div class="ft"><button aria-pressed="true">回合录像</button>${phases.map(([k,label])=>'<button data-still="data:image/jpeg;base64,'+src(k+'.jpg')+'">'+label+'</button>').join('')}</div>
<p>忍者召出两个分身，使用螺旋丸。首个分身跟击后目标退场，另一分身保留储气。剩余两名迷失之人依次行动。</p>
<p>仅供观察机位和出牌流程。录像无声，牌值、回气与动作仍在试验。可在 Godot 中运行 formal/stage/stage.tscn 亲自操作。</p>
<script>
(()=>{
 const section=document.getElementById('formal'),v=section.querySelector('video'),im=section.querySelector('img'),buttons=section.querySelectorAll('button');
 for(const b of buttons)b.onclick=()=>{
   v.pause();v.hidden=!!b.dataset.still;im.hidden=!v.hidden;
   if(v.hidden){im.src=b.dataset.still;im.alt=b.textContent}
   for(const other of buttons)other.setAttribute('aria-pressed',String(b===other));
 };
 window.addEventListener('hashchange',()=>{if(location.hash!=='#formal')v.pause()});
})();
</script>
</section>
<!-- formal-end -->`;
let book=fs.readFileSync(file,'utf8').replace(/<!-- formal-start -->[\s\S]*?<!-- formal-end -->\s*/,'');
if(!book.includes('</body>'))throw Error('No gallery');
if(!book.includes('id="formal-link"'))book=book.replace('<body><header>','<body><header><a id="formal-link" href="#formal">新版战场实机　↗</a>　');
fs.writeFileSync(file,book.replace('</body>',()=>panel+'\n</body>'));
