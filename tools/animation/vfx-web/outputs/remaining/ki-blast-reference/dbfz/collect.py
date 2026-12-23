"""Prepare adopted full-view reference frames from the acquired source video.

Usage: python collect.py PATH_TO_SOURCE_VIDEO
Source: https://www.bilibili.com/video/BV1SC4114711/
This extracts the adopted interval; it does not download or remove files.
"""
import sys,json,subprocess
from pathlib import Path
import cv2
from PIL import Image

dst=Path(__file__).resolve().parent
if len(sys.argv)>1:
    video=Path(sys.argv[1]).resolve()
    if not video.is_file():raise FileNotFoundError(video)
    for folder in ['frames','keyframes']:(dst/folder).mkdir(exist_ok=True)
    v=cv2.VideoCapture(str(video))
    if abs(v.get(cv2.CAP_PROP_FPS)-30)>.01:raise ValueError('Expected acquired 30fps source')
    for n in range(1128,1191):
        v.set(cv2.CAP_PROP_POS_FRAMES,n);ok,b=v.read()
        if not ok:raise ValueError(f'Missing source frame {n}')
        im=Image.fromarray(cv2.cvtColor(b,cv2.COLOR_BGR2RGB))
        im.save(dst/f'frames/source-{n}.webp',quality=84,method=5)
        if n in [1134,1136,1137,1138,1140,1167,1174,1182]:im.save(dst/f'keyframes/source-{n}.png')
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-ss','37.6','-i',str(video),'-t','2.1','-an','-c:v','libx264','-crf','20','-pix_fmt','yuv420p',str(dst/'ki-blast-37.6-39.7.mp4')],check=True)

selected=list(range(1128,1141))+list(range(1170,1181))
ref=dict(label='主参考 · 龙珠斗士Z首发＋末发消散（有剪接）',url='ki-blast-37.6-39.7.mp4',source='BV1SC4114711 · 超赛悟空气弹攻击 · 原片30fps',sourceStart=37.6,frames=[[f'frames/source-{n}.webp',1/30]for n in selected],sourceTimes=[n/30 for n in selected],eventMap=[],timelineEventMap=[['prepare',0],['release',8/30],['referenceFlight',9/30],['contact',10/30],['impactPeak',12/30],['impactEnd',23/30]],note='首发37.600–38.000，随后剪到39.000–39.333末发退场；右侧时间码为实际原片时码。左侧是单发适配，尺寸/时长/轻击退不声称复刻原生单发。单独观看为完整连续原段。')
refs=[ref,dict(label='原片 · 完整连续连发段',url=ref['url'],source=ref['source'],sourceStart=37.6,frames=[[f'frames/source-{n}.webp',1/30]for n in range(1128,1191)],note='完整37.600–39.700原生顺序。阶段模式缩放到左侧整轮，可选原始时长。左侧是一发适配。',start=0,duration=1.4)]
ref['timelineEventMap'][1:1]=[['gather',3/30],['coil',6/30],['weightShift',7/30]]
(dst/'references.json').write_text(json.dumps(refs,ensure_ascii=False,indent=2),encoding='utf8')
(dst/'sources.json').write_text(json.dumps(dict(url='https://www.bilibili.com/video/BV1SC4114711/',title='【4K60帧】龙珠斗士Z《孙悟空 超级赛亚人》技能展示（9）',acquiredResolution=[1280,720],acquiredFps=30,acquiredFormat='30064 AVC video only',sourceRange=[37.6,39.7],events={'gather':37.667,'palmGather':37.8,'release':37.867,'flight':37.9,'contact':37.933,'firstPeak':38.0,'lastDecay':[39.0,39.3]},adoption='首发起手/飞行/首触，末发退场顺序；半径/持续/轻击退为单发适配',limitations='连续多发，首发飞行瞬态，末段叠加；不能声称原生孤立单发',review='Luna采集，主代理复看，Sol独立阶段准入'),ensure_ascii=False,indent=2),encoding='utf8')
