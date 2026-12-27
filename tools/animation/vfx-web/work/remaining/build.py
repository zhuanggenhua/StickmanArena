"""Publish the numbered web moves, their source poses and frame-accurate reference player."""
from pathlib import Path
import hashlib
import json
import shutil

from PIL import Image, ImageSequence

here = Path(__file__).resolve().parent
work = here.parent
out = work.parent / "outputs"
dest = out / "remaining"
dest.mkdir(exist_ok=True)

names = {
    "common": "000砍 001跳 002挡 003蓄",
    "warrior": "010爱心盾 011挖地 012十字弩 013反射盾 020尖刺盾 021蓄力一击 022嗜血 023冲锋 030盾墙 032陷阱 040石中剑 041城墙 042化身斯巴达",
    "anime": "110遁 112操气弹 113波 120太阳拳 121写轮眼 122舞空术 133影分身 141赛亚人变身",
}

def stamp(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()[:12]

def copy_reference_if_changed(source, target):
    # Browsers may still be streaming the published reference. Identical bytes
    # need no write; changed or missing files must still copy (and surface errors).
    source, target = Path(source), Path(target)
    if target.is_file() and source.stat().st_size == target.stat().st_size:
        with source.open("rb") as left, target.open("rb") as right:
            for block in iter(lambda: left.read(262144), b""):
                if block != right.read(len(block)):
                    break
            else:
                if not right.read(1):
                    return str(target)
    return shutil.copy2(source, target)

def publish_tree(source, target, **options):
    options.setdefault("copy_function", copy_reference_if_changed)
    options.setdefault("ignore", shutil.ignore_patterns("__pycache__", "*.pyc"))
    return shutil.copytree(source, target, **options)

rules = {}
for line in (out/"vfx-worklist.md").read_text(encoding="utf-8").splitlines():
    cells = [v.strip() for v in line.strip("|").split("|")]
    if len(cells)==4 and cells[1].isdigit():
        rules[cells[1]]=cells[3]
rules["141"]="由黑发普通态聚气，金发形态从气焰中显现，随后维持强化。"
moves = {}
drawings = {}
publish_tree(here / "art", dest / "art", dirs_exist_ok=True)
stock = json.loads((here/"warrior-refs/stock.json").read_text(encoding="utf-8"))
effect_metadata = json.loads((here/"source-effects.json").read_text(encoding="utf-8"))
effect_names = {
    "hit":"命中碎光", "slash":"挥斩刀光", "ward":"盾面受击", "dust":"触地扬尘",
    "aura":"强化聚光", "charge":"汇聚能量", "parry":"弹开火花", "smoke":"替身与分身烟尘",
}
effect_recipes = {
    "000":[("slash",1.26,.39),("hit",1.34,.38)],"001":[("dust",.78,.30)],
    "002":[("hit",1.11,.28)],"003":[("charge",.53,1.58)],
    "010":[("ward",.39,.53)],"011":[("dust",.50,.51)],
    "012":[("hit",1.57,.44)],"013":[("parry",1.55,.35)],
    "020":[("parry",1.54,.40)],"021":[("charge",.42,.63),("slash",1.51,.32)],
    "022":[("aura",.30,.70),("hit",1.54,.46)],"023":[("dust",1,.57),("ward",.39,.53)],
    "030":[("ward",.39,.53)],"032":[("dust",1.54,.59)],
    "040":[("charge",.45,.79),("hit",1.62,.51)],"041":[("dust",.54,.72)],
    "042":[("aura",.42,.93)],"110":[("smoke",.70,.70)],
    "112":[("hit",1.98,.45)],"113":[("hit",1.98,.45)],
    "120":[("hit",.83,.41)],"121":[("hit",2.45,.45)],
    "122":[("smoke",.52,.52)],"133":[("smoke",.58,.68)],"141":[("hit",1.14,.49)],
}
effect_cache = {}

def effect_reference(name, start, duration):
    if name not in effect_cache:
        count, columns, rows = stock[name]
        relative = Path("source-effects")
        (dest/relative).mkdir(exist_ok=True)
        with Image.open(here/"warrior-refs"/("fx-"+name+".webp")) as atlas:
            w,h = atlas.width//columns,atlas.height//rows
            frames = []
            for i in range(count):
                x,y = i%columns*w,i//columns*h
                filename = relative/f"{name}-{i:02}.webp"
                atlas.crop((x,y,x+w,y+h)).save(dest/filename,lossless=True)
                frames.append([filename.as_posix(),effect_metadata[name]["seconds"]/count])
        effect_cache[name] = frames
    return dict(label="特效源 · "+effect_names[name],frames=effect_cache[name],start=start,
                duration=duration,url=effect_cache[name][0][0],
                source="原工程 assets/presentation/fx/"+name+".png · pixelfx 导出序列",
                note="保持源图集的逐帧顺序与原分辨率。阶段对照按候选事件对齐，原始时长沿用工程 pixelfx.json 的导出记录。此项用于核对特效自身形变。")

for group, entries in names.items():
    folder = group + "-refs"
    publish_tree(here / folder, dest / folder, dirs_exist_ok=True)
    refs = json.loads((here / folder / "refs.json").read_text(encoding="utf-8-sig"))
    for entry in entries.split():
        key = entry[:3]
        ref = refs[key].copy()
        src = here / folder / ref["file"]
        ref["url"] = folder + "/" + src.name
        if src not in drawings:
            with Image.open(src) as image:
                frames = []
                for i, frame in enumerate(ImageSequence.Iterator(image)):
                    if image.n_frames == 1:
                        frames.append([ref["url"], 0])
                        break
                    path = dest / folder / f"{src.stem}-frame-{i}.webp"
                    frame.convert("RGBA").save(path, lossless=True)
                    frames.append([folder + "/" + path.name, frame.info.get("duration", 100)/1000])
                drawings[src] = frames
        ref["frames"] = drawings[src]
        moves[key] = dict(name=entry[3:], group=group, rule=rules[key], reference=ref,
                         effects=[effect_reference(*recipe) for recipe in effect_recipes[key]])

sun_dir=here/"sun-reference"
publish_tree(sun_dir,dest/sun_dir.name,dirs_exist_ok=True,copy_function=copy_reference_if_changed)
moves["040"].update(duration=3.6,reviewFps=60,
    motionInfo="沿用网页战士的准备与挥出两张姿势。仅对照特效，角色与机位保持横版。",
    rule="光粒向剑身汇聚，挥出后金光沿场地推进。命中升起光柱，格挡在盾面散开，落空飞出。",
    reviewRefs=[dict(label="FGO · 金光聚集与宝具释放",sourceStart=0,
        source="Make a GIF · FGO 2020 宝具演出节选 · 320×180 / 25 fps",
        note="时间为节选内时码。阶段对照压缩特写与反打，命中段只对应命中模式。格挡与落空按游戏规则改编。",
        url="https://makeagif.com/gif/fgo-artoria-pendragon-saber-excalibur-2020-new-noble-phantasm-animation-_n7upA",
        frames=[[f"sun-reference/fgo-{i:03d}.webp",.04] for i in range(404)],
        sourceTimes=[i/25 for i in range(404)],
        eventMap=[[name,i/25+1e-7] for name,i in zip(("start","gather","ready","release","front","contact","flash","spire","fade","end"),(0,80,191,196,210,290,298,375,400,403))])])

flight_dir=here/"flight-reference"
publish_tree(flight_dir,dest/flight_dir.name,dirs_exist_ok=True,copy_function=copy_reference_if_changed)
moves["122"]["effects"][0]["label"]="旧版对照 · 脚下烟尘"
moves["122"].update(reviewFps=60,duration=4,
    motionInfo="沿用项目待机、旧蓄力和单张抬膝姿势。游戏机位固定，来袭气弹只用于检验躲避高度。",
    rule="离地时短风掠过，停稳后保留地面投影。可勾选「来袭演示」开启气弹，调整距离会改变气弹掠过脚下的时刻。",
    reviewRefs=[dict(label="电光火石！ZERO · 上升与悬停",sourceStart=51.1,
        url="https://rutube.ru/video/c7fcaa623c294f41c5d3f45f595c0f33/",
        source="Noob Parker · DRAGON BALL Sparking! ZERO · 640×360 / 60 fps",
        frames=[[f"flight-reference/zero-{i:03d}.webp",1/60] for i in range(144)],
        sourceTimes=[51.1+i/60 for i in range(144)],
        eventMap=[[name,51.1+i/60+1e-8] for name,i in zip(("ready","brace","rise","accelerate","climb","hover","still","end"),(0,20,26,32,53,72,95,143))],
        note="51.100–53.483 秒，教学 Ascend。离地后投影分离，上升时有短白流线，稳定后消退。按阶段模式延长悬停，原始时长模式保留原速。")])

# The wall uses digging and then crossbow aiming. Keep both original motions
# available, with the source identity changing at the same stage boundary.
moves["041"]["reference"]["followup"] = {**moves["012"]["reference"],"start":1.15}
crossbow_refs = json.loads((here/"crossbow-reference/references.json").read_text(encoding="utf-8"))
publish_tree(here/"crossbow-reference",dest/"crossbow-reference",dirs_exist_ok=True)
for ref in crossbow_refs:
    ref["url"]="crossbow-reference/"+ref["url"]
    ref["frames"]=[["crossbow-reference/"+url,duration] for url,duration in ref["frames"]]
moves["012"]["reviewRefs"]=crossbow_refs
moves["041"]["reviewRefs"]=crossbow_refs
potion_refs=json.loads((here/"potion-reference/references.json").read_text(encoding="utf-8"))
publish_tree(here/"potion-reference",dest/"potion-reference",dirs_exist_ok=True)
for ref in potion_refs:
    ref["url"]="potion-reference/"+ref["url"]
    ref["frames"]=[["potion-reference/"+url,duration] for url,duration in ref["frames"]]
moves["010"]["reviewRefs"]=potion_refs
substitution_refs=json.loads((here/"substitution-reference/references.json").read_text(encoding="utf-8"))
publish_tree(here/"substitution-reference",dest/"substitution-reference",dirs_exist_ok=True,
                copy_function=copy_reference_if_changed)
for ref in substitution_refs:
    ref["url"]="substitution-reference/"+ref["url"]
    ref["frames"]=[["substitution-reference/"+url,duration] for url,duration in ref["frames"]]
substitution_refs[1].update(sourceStart=0,
    eventMap=[["vanish",.69],["contact",.78],["reappear",1.17],["settle",1.56]],
    note="原 GIF 0.69 秒已进入烟中，1.17 秒从空隙露出替代物。只对照烟层，开场来袭和落地为横版改编。")
moves["110"].update(reviewRefs=substitution_refs,reviewFps=60,duration=2.65)
moves["110"]["rule"]="来袭接近时原地起白烟，木替身留下受击；角色在对手身后半透明重现，随后恢复站姿。"
moves["110"]["effects"]=[dict(
    label="旧版对照 · 原工程白灰烟",sourceStart=0,
    frames=[["art/sub-smoke-"+n+".webp",1/12] for n in ["01","02","03","04","06"]],
    eventMap=[["vanish",0],["smokeEnd",5/12]],url="art/sub-smoke-01.webp",
    source="xubodang/assets/texture/actor/animeMan/clone/crash_*.png · fighter_frames.tres 的 clone",
    note="5 张原始烟尘，12 fps，共 0.417 秒。旧版按统一 1.56 倍显示，未将每张尺寸不同的烟圈拉伸到同一矩形。")]
moves["112"]["effects"]=[dict(
    label="制作源 · 原母版完整动作",sourceStart=0,
    frames=[[f"art/sokidan/prep-{i:02}.webp",1/30 if i<30 else 0] for i in range(31)],
    start=0,duration=1,url="art/sokidan/prep-00.webp",
    source="sokidan_actor.py · 原认可720px母版的轮廓清稿与整身姿态绘制",
    note="保留原弧形发束、短眼、橙色双襟、双层蓝腰带与圆鞋；在720像素画布绘制完整起手、控球及受击姿态，整帧导出。动作是参考意图的横版改编，非原片逐帧临摹，未裁切PNG肢体拼接或变形。")]
moves["112"]["rule"]="原认可形象：收手聚气、抬球引到身前，低身放出；手势带动六路快速穿击，分向受击，末击贯穿飞离并回收。"
tracking_refs=json.loads((here/"tracking-reference/references.json").read_text(encoding="utf-8"))
publish_tree(here/"tracking-reference",dest/"tracking-reference",dirs_exist_ok=True)
for ref in tracking_refs:
    ref["url"]="tracking-reference/"+ref["url"]
    ref["frames"]=[["tracking-reference/"+url,duration] for url,duration in ref["frames"]]
moves["112"]["reviewRefs"]=tracking_refs

moves["113"]["duration"]=1.4
moves["113"]["defaultReference"]=3
moves["113"]["name"]="气波 · 龙珠普通气弹"
for frame,seconds in zip(moves["113"]["reference"]["frames"],[.080,.065,.220,.140]):
    frame[1]=seconds
moves["113"]["reference"]["note"]+=" 播放器按motion.tres原曝光恢复0.505秒；原GIF量化到10毫秒，解码总时长0.500秒。"
moves["113"]["rule"]="本轮只修特效，角色动作为待重做候选。胸前接触后向四周爆开，上缘撕裂弧快速外掀并先退，暗烟裂散、余烬熄灭；连发原片改编为一发。"
moves["113"]["effects"]=[dict(
    label="制作源 · 单掌动作",frames=[[f"art/ki-blast/cast-{i:02}.webp",1/30] for i in range(32)],
    start=0,duration=31/30,url="art/ki-blast/cast-13.webp",
    source="ki_blast_actor.py · 认可母版720像素整身绘制",
    note="依据DBFZ首发聚气、转肩单掌推送，末发收势适配单发；认可母版整身绘制，不拆PNG肢体、不变形立绘。")]
ki_refs=here/"ki-blast-reference/dbfz/references.json"
if ki_refs.exists():
    extra=json.loads(ki_refs.read_text(encoding="utf-8"))
    for ref in extra:
        for url,_ in ref["frames"]:
            with Image.open(ki_refs.parent/url) as image:
                if getattr(image,"n_frames",1)!=1:
                    raise ValueError("参考单帧实际为动画文件："+url)
    ref_dest=dest/"ki-blast-reference"
    ref_dest.mkdir(exist_ok=True)
    publish_tree(ki_refs.parent,ref_dest/"dbfz",dirs_exist_ok=True)
    for ref in extra:
        ref["url"]="ki-blast-reference/dbfz/"+ref["url"]
        ref["frames"]=[["ki-blast-reference/dbfz/"+url,duration] for url,duration in ref["frames"]]
    moves["113"]["reviewRefs"]=extra

# The accepted video route owns the active 113 motion. Preserve the original
# generated footage and selected, pre-touch-up cels as separate review sources.
muse=here/"ki-reskin-video-v1"
if (muse/"final-motion.json").exists():
    selected=json.loads((muse/"final-motion.json").read_text(encoding="utf-8"))
    if not selected.get("microComplete"):
        raise ValueError("Muse 113 touch-up set is incomplete")
    art_dest=dest/"art/ki-muse"
    publish_tree(muse/"final",art_dest,dirs_exist_ok=True)
    copy_reference_if_changed(muse/"final-motion.json",art_dest/"motion.json")
    moves["113"].update(motion="ki-muse/motion.json",fps=selected["fps"],
        duration=selected["duration"],
        rule="认可母版＋DBFZ参考原帧→Muse视频→连续单发选段→造型清稿。转肩单掌发射，胸前接触向四周爆开，收掌至高位戒备；保留视频原生时长，不作为无缝待机循环。")
    raw_frames=[[f"ki-reskin-video-v1/selected/{f['file']}",f["duration"]]
                for f in selected["frames"]]
    moves["113"]["effects"]=[dict(label="视频制作源 · Muse选段（清稿前）",
        frames=raw_frames,start=0,duration=selected["duration"],
        sourceTimes=[f["nativeFrame"]/24 for f in selected["frames"]],
        sourceStart=56/24,url="ki-reskin-video-v1/muse-loop.mp4",
        source="Muse原视频24fps · 原生[56,123) · 共67时间帧",
        note="12个姿势曝光槽，10张独立清稿。出掌72帧，120帧回至高位戒备；最后不切换成旧待机。此处显示清稿前选帧，非游戏实机原片。")]
    moves["113"].setdefault("reviewRefs",[]).append(dict(
        label="生成原片 · 第五版可用单发选段",frames=raw_frames,
        start=0,duration=selected["duration"],sourceStart=56/24,
        sourceTimes=[f["nativeFrame"]/24 for f in selected["frames"]],
        url="ki-reskin-video-v1/muse-selected.mp4",
        source="实际下载Muse视频截取 · 2.792秒 · 24fps",
        note="完整十秒视频包含多轮施法，仅使用第56至122帧的一轮；原生姿势和曝光保留，非原参考逐帧临摹。"))
    coverage=muse/"reference-coverage.json"
    if coverage.exists() and json.loads(coverage.read_text(encoding="utf-8"))["status"]!="passed":
        moves["113"]["defaultReference"]=4
        moves["113"]["rule"]="参考覆盖未通过的候选：原片2.1秒、30fps、63个解码帧，实际仅送入3张动作参考＋2次母版，未覆盖中间过渡。当前成品保留供查看，尚未完成按完整参考重做。右侧默认播放连续原片；解码帧数不等同不同姿势数。"

# Complete-reference video redo: its reference and output retain every native
# frame. Do not promote the older sparse-input trial as its source motion.
muse_v2=here/"ki-reskin-video-v2"
if (muse_v2/"motion.json").exists():
    new_motion=json.loads((muse_v2/"motion.json").read_text(encoding="utf-8"))
    source=json.loads((muse_v2/"reference-selection.json").read_text(encoding="utf-8"))
    publish_tree(muse_v2,dest/"ki-reskin-video-v2",dirs_exist_ok=True,
        ignore=shutil.ignore_patterns("__pycache__","*.pyc"))
    publish_tree(muse_v2/"final",dest/"art/ki-muse-v2",dirs_exist_ok=True)
    copy_reference_if_changed(muse_v2/"motion.json",dest/"art/ki-muse-v2/motion.json")
    seconds=new_motion["duration"]
    prefix="ki-reskin-video-v2/"
    main_ref=dict(label="动作原片 · HDBZ悟空完整单发（27原生帧）",
        frames=[[prefix+f["original"],f["duration"]] for f in source["frames"]],
        sourceTimes=[f["sourceTime"] for f in source["frames"]],
        sourceStart=source["first"]/source["fps"],
        url=prefix+"reference/source-single.mp4",start=0,duration=seconds,
        source="TheTonyPlayer《Hyper Dragon Ball Z - Tutorial GokuZ2》14:46.433–14:47.333 · 30fps",
        note="同一连续单发的戒备、起手、单掌射出及回架，全27帧保留；不是DBFZ，也没有拼接不同轮次。此段核对角色动作，末帧气弹仍在飞行，不用它冒称命中参考。")
    upload_ref={**main_ref,"label":"实际上传 · 母版之外的27张连续动作图",
        "frames":[[prefix+f["upload"],f["duration"]] for f in source["frames"]],
        "url":prefix+"reference-selection.json",
        "note":"这27张与另传的00母版合计28个图片附件。动作图是原帧整人裁框、等比放大加留边；原始全幅另在动作原片选项。没有删中间帧，母版只决定形象和输出构图。"}
    raw_ref=dict(label="生成成片 · 本轮连续原生选段（去底前）",
        frames=[[prefix+f"selected-raw/native-{f['nativeFrame']:03}.png",f["duration"]]
            for f in new_motion["frames"]],
        sourceTimes=[f["nativeFrame"]/new_motion["fps"] for f in new_motion["frames"]],
        sourceStart=new_motion["source"]["first"]/new_motion["fps"],
        start=0,duration=seconds,url=prefix+"muse-selected.mp4",
        source="Muse本轮实际原视频 · 28图完整参考输入 · "+str(new_motion["fps"])+"fps",
        note="输出与参考共用全帧选段规范，连续保留全部原生帧及曝光，没有固定抽成12张。此项是生成结果对照，不是动作依据。")
    secondary=moves["113"].get("reviewRefs",[])[:2]
    for ref in secondary:
        ref["label"]="特效补参 · "+ref["label"]
    moves["113"].update(motion="ki-muse-v2/motion.json",fps=new_motion["fps"],
        reviewFps=max(source["fps"],new_motion["fps"]),duration=seconds,
        effects=[raw_ref],reviewRefs=[main_ref,upload_ref,*secondary],defaultReference=3,
        rule="完整参考重做候选：认可母版＋HDBZ同一单发27张连续原帧，28图交Muse；成片按原生时序完整选段，全帧保留，单掌出手后回架。角色动作来自HDBZ，命中特效另用已标明的DBFZ补参。")

# 113 effect revisions keep the same actor and attachment references.
moves["113"].update(
    defaultReference=3,
    previewStatus="爆心与溅射返修版 · 旧动作占位",
    motionInfo="实际动作：此前Muse生成＋选帧清稿的历史候选；原片24fps第56–122帧，12个曝光槽、10张独立清稿。当前并未接入动作负责聊天的新交付。",
    motionOriginal="ki-reskin-video-v1/muse-loop.mp4",
    rule="白核与连续短尾向目标飞行。命中后亮核、前后冲击片、烟屑和余烬独立叠加；展开“特效分层”可逐层开关。")

# 120: the observed first Taiyoken cast is the default effect reference.
solar=json.loads((here/"solar-reference/source.json").read_text(encoding="utf-8"))
publish_tree(here/"solar-reference",dest/"solar-reference",dirs_exist_ok=True)
moves["120"].update(
    effects=[],defaultReference=2,reviewFps=60,
    previewStatus="太阳拳 · 实机闪光重做候选 · 旧动作占位",
    motionInfo="角色沿用既有 solar-pose.png 与原网页测试动作，本轮未生成、替换或验收动作；冲刺与受击是历史测试演出。",
    rule="双手置于头侧后，以脸部为亮源放射强光，整幅曝光冲白后恢复；不反弹气弹、不附加爆炸。三层可独立开关。",
    reviewRefs=[dict(
        label="主参考 · 电光火石3太阳拳（首轮）",sourceStart=solar["first"],
        frames=[["solar-reference/"+f["file"],f["duration"]] for f in solar["frames"]],
        sourceTimes=[f["time"] for f in solar["frames"]],
        eventMap=list(solar["events"].items()),url=solar["sourcePage"],
        source="grognougnou · DBZ Tenkaichi 3 · 6.484–7.884 秒",
        note="实际播放器逐帧截图43张（873×496），视频报告634×360；非源文件解码帧，带原播放器UI与字幕。仅取第一轮起手、放射、冲白与恢复，退光和切镜重叠；后续第二轮及对手攻击未采纳。目标固定横版机位重排，未照抄原镜头。")])

# 121 copies an existing effect; its eye activation and copying-result references
# have separate, explicit coverage rather than pretending one clip contains both.
sharingan_root=here/"sharingan-reference"
publish_tree(sharingan_root,dest/"sharingan-reference",dirs_exist_ok=True)
sharingan_eye=json.loads((sharingan_root/"eye/source.json").read_text(encoding="utf-8"))
sharingan_game=json.loads((sharingan_root/"clash/source.json").read_text(encoding="utf-8"))
sharingan_un2=json.loads((sharingan_root/"un2/source.json").read_text(encoding="utf-8"))
def sharingan_frame_time(number):
    # Keep exact native-frame anchors on their intended side of accumulated
    # floating-point exposure boundaries in the reference player.
    return sharingan_un2["frames"][number-1]["time"]+1e-8
moves["121"].update(
    effects=[],defaultReference=2,reviewFps=60,duration=4.4,
    previewStatus="写轮眼 · 单次近景柔和淡入 · 旧身体动作占位",
    motionInfo="角色沿用现有待机、蓄力、双掌出手与受击姿势，挂点按对应源图登记。本轮不生成角色动作。气波是本项目复制示例，不是火影的原招；写轮眼不吞弹、不提供护盾。",
    rule="同一尺度的单次眼部特写直接柔和淡入，保留轻微轮廓叠影与透明度渐变；没有入场白闪或大小近景切换。清晰停留后衔接既有旋转瞳纹、辉光及红曝回场。",
    reviewRefs=[dict(
        label="主参考 · 究极忍者2三勾玉发动（游戏）",sourceStart=sharingan_un2["sourceStart"],
        frames=[["sharingan-reference/"+f["file"],f["duration"]] for f in sharingan_un2["frames"]],
        sourceTimes=[f["time"] for f in sharingan_un2["frames"]],
        eventMap=[["prepare",sharingan_frame_time(66)],["awake",sharingan_frame_time(66)],["fade",sharingan_frame_time(70)],["echo",sharingan_frame_time(72)],["eyeHold",sharingan_frame_time(78)],["white",sharingan_frame_time(89)],["iris",sharingan_frame_time(92)],["spin",sharingan_frame_time(96)],["push",sharingan_frame_time(110)],["peak",sharingan_frame_time(118)],["flash",sharingan_frame_time(122)],["state",sharingan_frame_time(132)],["replay",9.3]],
        url=sharingan_un2["sourcePage"],source="Ultimate Ninja 2 · Masta Mad水印 · 2.002–10.010秒 · 原生29.97fps",
        note="实际原文件240张全幅640×360保留。用户指定只用一次眼部特写，因此合并原片的小/大两档近景，取消入场白脉冲，改为同尺度柔和淡入；066–084仅负责眼形、轻副边与近景质感，不声称逐帧复制源剪辑。后续085–092过曝、096–119旋转辉光、122红曝和132回场继续保留。真实生成纹理不变，没有新增眼皮动作；复制气波仍为项目功能示例。"),dict(
        label="机制补参 · 卡卡西复制后使用体术（实机）",sourceStart=sharingan_game["frames"][0]["time"],
        frames=[["sharingan-reference/"+f["file"],f["duration"]] for f in sharingan_game["frames"]],
        sourceTimes=[f["time"] for f in sharingan_game["frames"]],
        eventMap=[["replay",1.493],["clear",sharingan_game["frames"][-1]["time"]]],
        url=sharingan_game["sourcePage"],source="Isolated Oaf · Naruto: Clash of Ninja (GameCube) · 0.355–7.253秒",
        note="实机展示复制结果：卡卡西执行李洛克招式；不含完整开眼/观察过程。140张实际1×播放器截图、测得时码，约20Hz不等距，非原文件抽帧；早段有播放器遮挡。开头李洛克出招卡不是复制提示；卡卡西随后反制、使用同一体术。仅参考复制结果机制，不把体术冒称气波造型。识别红光与状态提示是本项目适配，不声称来自这段原片。"),dict(
        label="身份补参 · 普通三勾玉（动画GIF，非主效果）",sourceStart=0,
        frames=[["sharingan-reference/"+f["file"],f["duration"]] for f in sharingan_eye["frames"]],
        eventMap=[["prepare",.88],["awake",.96],["iris",1.04],["state",1.40]],
        url=sharingan_eye["sourcePage"],source="Tenor kakashi-gif-22059814 · 原GIF640×284 · 36帧/1.44秒",
        note="保留36张全幅原GIF帧，仅负责普通三勾玉身份，不替代游戏主参的瞳纹旋转和发光演出。当前眼部近景复用历史八姿势图集中的单张005，孤立瞳纹复用更早实际生成的iris.png；本轮没有新生图或角色动作生成。")])

# Keep the historical poses and old particle clip selectable, never the default.
charge_dir=here/"charge-reference"
charge=json.loads((charge_dir/"source.json").read_text(encoding="utf-8"))
publish_tree(charge_dir,dest/charge_dir.name,dirs_exist_ok=True,copy_function=copy_reference_if_changed)
moves["003"]["effects"][0]["label"]="旧版对照 · 掌前聚点"
moves["003"].update(reviewFps=60, duration=3.1,
    rule="全身起气，风带从腰侧向外掠过。停止蓄气时脚下先断流，余焰继续上升。",
    motionInfo="沿用原网页结印测试姿势，仅对照蓄气特效。实机为空中举臂，横版保留原站位。",
    reviewRefs=[dict(label="主参考 · 卡卡罗特 · 普通蓄气",sourceStart=charge["start"],
        url=charge["sourcePage"],source=charge["author"]+" · "+charge["title"]+" · 640×360 / 30 fps",
        frames=[[f"charge-reference/ref-{i:02d}.webp",1/charge["fps"]] for i in range(charge["count"])],
        sourceTimes=[charge["start"]+i/charge["fps"] for i in range(charge["count"])],
        eventMap=[[name,charge["start"]+i/charge["fps"]+1e-8] for name,i in charge["events"].items()],
        note="2:15.600–2:17.600 · 连续 61 帧。右下气量回升，白色风带只在起势时扫出。按阶段对照从左侧 0.40 秒开始同步。")])

moves["003"]["reviewRefs"].append(dict(
    label="电光火石！ZERO · Ki Charge 教学",sourceStart=83.2,
    url="https://rutube.ru/video/c7fcaa623c294f41c5d3f45f595c0f33/",
    source="Noob Parker · DRAGON BALL Sparking! ZERO · 640×360 / 60 fps",
    frames=[[f"charge-reference/zero-{i:02d}.webp",1/60] for i in range(96)],
    sourceTimes=[83.2+i/60 for i in range(96)],
    eventMap=[[name,83.2+i/60+1e-8] for name,i in zip(("ready","ignite","sweep","crest","hold","cut","clear"),(0,22,26,34,48,76,95))],
    note="1:23.200–1:24.783 · 教学提示 Ki Charge。起势白闪、交叉风刃、留空白焰、横风与收散。横版延长保持，按阶段同步。"))
# Keep the original 720 x 720 registration on every pose.
moves["113"].setdefault("reviewRefs",[]).append(dict(
    label="运动补参 · 免费八帧尾焰",
    frames=[[f"art/ki-impact-flipbook/source/frame-{i}.png",1/12] for i in range(8)],
    url="art/ki-impact-flipbook/source/fireball.png",
    source="SpritePilot Fireball · CC0 · 32px · 8帧/12fps",
    note="实际上传生成工具的运动参考。只参考尾部流动，造型按龙珠实机。8接1有粗细变化，循环须复查。",
    start=0,duration=8/12,loop=True))

for name, src in {
    "stage":work/"spirit-bomb/assets/stage.png",
    "hurt":work/"spirit-bomb/assets/target-hurt.png",
    **{label:work/f"goku-v4/delivery/assets/goku_ssj_v4/body/normal-{pose}.png"
       for label,pose in [("idle","idle"),("charge","charge"),("attack","fire")]},
    **{"gold-"+label:work/f"spirit-bomb/assets/caster-{pose}.png"
       for label,pose in [("idle","idle"),("charge","charge"),("attack","throw")]}
}.items():
    with Image.open(src) as image:
        image.save(dest / (name+".webp"), lossless=True)

(dest/"moves.js").write_text("window.remainingMoves="+json.dumps(moves,ensure_ascii=False)+";",encoding="utf-8")
html = (here/"player.html").read_text(encoding="utf-8")
for name in ["moves.js","common.js","warrior.js","anime.js","sokidan.js","ki-blast-volume.js","ki-pressure-mesh.js","ki-blast-layers.js","vfx-sprite-particles.js","ki-blast-particles.js","ki-blast.js","solar-flare.js","sharingan-material.js","sharingan.js","charge-fx.js","charge-volume.js","substitution.js","flight.js","sunlight.js","player.js"]:
    if name != "moves.js":
        copy_reference_if_changed(here/name,dest/name)
    html = html.replace("remaining/"+name+'"',"remaining/"+name+"?v="+stamp(dest/name)+'"')
assets_hash = hashlib.sha256()
for p in sorted(dest.rglob("*")):
    if p.is_file():
        assets_hash.update(p.read_bytes())
html = html.replace("__ASSETS__", assets_hash.hexdigest()[:12])
(out/"remaining.html").write_text(html,encoding="utf-8")

# Generation evidence stays in the same numbered move's version menu.
if (here/"ki-reskin-video-v1/muse-clear-palm.mp4").exists():
    publish_tree(here/"ki-reskin-video-v1",dest/"ki-reskin-video-v1",dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    copy_reference_if_changed(here/"muse-review.html",out/"ki-muse-review.html")

if (here/"ki-reskin-video-v2/review-player.json").exists():
    if not (muse_v2/"motion.json").exists():
        publish_tree(muse_v2,dest/"ki-reskin-video-v2",dirs_exist_ok=True)
    copy_reference_if_changed(here/"complete-video-review.html",out/"ki-complete-review.html")

