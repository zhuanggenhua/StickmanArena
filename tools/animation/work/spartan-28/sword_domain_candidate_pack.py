"""Publish all seven independent source studies, without assigning a rule ID."""
import argparse
import json
import math
import shutil
from pathlib import Path

import pack_native as native
from pack_native import HERE, PROJECT, ANIMATION, check, sha

ASSETS = HERE/'sword_domain_candidate_assets'
KEYS = {
    'silver-swarm': ('银白剑阵 · 齐射与召回', 'swarm&fx=silver',8.65),
    'legacy': ('旧版剑阵 · 逐回合', 'wanjian',6.4),
    'legacy-swarm': ('旧版剑阵 · 齐射与召回', 'swarm',8.65),
    'wave': ('无限剑制 · 逐层扩张','fate',11.45),
    'classic': ('无限剑制 · 脚下扩张','fate&domain=classic',9.1),
    'wash': ('无限剑制 · 全场火浪','fate&domain=wash',11.45),
    'myriad': ('万剑诀 · 汇流与剑雨','myriad',5.05),
}
LABELS = {'on':'入阵','drop':'落剑','recall':'召回','single':'单剑','volley':'齐射',
          'open':'展开','project':'投影','melee':'双刀'}


def validate(root,key,expected):
    folder=root/key
    record=folder/(key+'.json')
    data=json.loads(record.read_text('utf8'))
    log=folder.with_suffix('.log').read_text('utf8')
    source=json.loads((ASSETS/(key+'.json')).read_text('utf8'))
    label,move,duration=KEYS[key]
    frames=data['frames']
    if source['mode']=='fate':
        rig=json.loads((ASSETS/'fate-caster.json').read_text('utf8'))
        palms=json.loads((ASSETS/'fate-hands.json').read_text('utf8'))
        check(rig['source_rig']=='05_03 original 136 bones and original meshes' and len(rig['orders'])==1641,'Fate caster must use the actual original skeleton')
        for sample in source['frames']:
            j=sample['rig_frame']
            check(sample['actualHands']==palms['hands'][j], 'Fate actual palm clock mismatch')
            blades=[p for p in sample['joints'] if p[0]=='falchion']
            check(len(blades)==2 and all(abs(blades[k][1]-palms['hands'][j][k][0])<1e-6 and abs(blades[k][2]-palms['hands'][j][k][1])<1e-6 for k in range(2)), 'Fate blades do not attach to the adapted real palms')
            check(all(p[-1]=='rig' for p in sample['joints'] if p[0]!='falchion'), 'Original full actor image still present in Fate')
    count=math.ceil(duration*30)+1
    check(data['key']==key==source['key'] and not data['probe'] and len(frames)==len(source['frames'])==count
          and source['entry']=='sword-domain.html?move='+move and data['duration']==duration==source['duration']
          and data['fps']==source['fps']==30 and source['sha256']==sha(ASSETS/(key+'.bin')),
          'Wrong study or incomplete capture: '+key)
    check(f'SWORD_DOMAIN_OK {key} {count}' in log and 'ERROR' not in log and 'WARNING' not in log,
          'Capture did not exit cleanly: '+key)
    check(data['sources']==expected, 'Study asset or renderer changed: '+key)
    for path,digest in source['sources'].items():
        check(sha(PROJECT/path)==digest, 'Source changed: '+path)
    for i,(frame,sample) in enumerate(zip(frames,source['frames'])):
        check(frame['index']==i and abs(frame['time']-sample['time'])<1e-6
              and abs(frame['time']-min(i/30,duration))<1e-6, f'Clock mismatch: {key}/{i}')
    frames[-1]['terminal']=True
    phases=[[0,'起势']]
    if key=='myriad':
        phases += [[1.94,'汇流'],[3.06,'落剑'],[3.29,'初击'],[3.92,'末击']]
    else:
        for cmd in source['commands']:
            phases.append([cmd['at'],LABELS[cmd['key']]])
            if cmd['key']=='open':phases.append([.9 if key=='classic' else 2.1,'领域边缘'])
            if cmd['key']=='melee':phases.append([cmd['at']+1,'斩击'])
    phases.append([duration,'末帧'])
    note=('施术者按原网页连续关节、双手与落脚适配05_03原骨架；双刀与弧光跟随真实双掌，保留原前后层。' if source['mode']=='fate' else
          '持剑姿势按原图适配项目骨架，剑刃和挥动弧光保留原像素。')
    return {'id':key,'label':label,'entry':source['entry'],'mode':source['mode'],'duration':duration,
            'note':note+'对手按原图适配，遮挡关节为估计。','phases':phases,'frame_steps':True,
            **native.encode_media(folder,key,frames,folder/frames[-1]['image'],record.read_bytes(),30,[],None,domain=True)}


def publish(root,out):
    native.OUT=out/'sword-domain'
    (native.OUT/'media').mkdir(exist_ok=True,parents=True)
    expected={p.name:sha(p) for p in ASSETS.iterdir() if p.suffix in ('.bin','.json','.gdshader','.png')}
    for p in [HERE/'sword_domain_candidate.gd',HERE/'sword_domain_candidate_run.gd']:
        expected[p.name]=sha(p)
    for p in [PROJECT/'tools/rig'/n for n in ['web_pose_adapter.py','bake_sword_domain.py','export_sword_domain.cjs','bake_fate_rig.py','export_fate_pose.cjs']]+[
              PROJECT/'games/xubodang/classic/battle/duel_body.gd',PROJECT/'games/xubodang/shared/playback/rig_player.gd',
              *(p for p in (PROJECT/'assets/rigs/martial').iterdir() if p.suffix in ('.json','.png','.svg'))]:
        expected[p.relative_to(PROJECT).as_posix()]=sha(p)
    cases=[validate(root,key,expected) for key in KEYS]
    manifest={'id':'sword-domain','title':'剑系独立候选','fps':30,'cases':cases,'sources':expected,
              'note':'按原网页默认距离和时钟演示，未绑定游戏技能或回合规则。'}
    publish_study(manifest)
    print('DOMAIN_PACK_OK',sum(c['count'] for c in cases))


def publish_study(manifest):
    slug=manifest['id']
    check(slug in ('sword-domain','web-examples') and native.OUT.name==slug, 'Invalid study folder')
    for dest in ['compare.html',slug+'.json']:
        tmp=native.OUT/(dest+'.tmp')
        if dest=='compare.html':shutil.copyfile(HERE/'native-compare.html',tmp)
        else:tmp.write_text(json.dumps(manifest,ensure_ascii=False,indent=2),'utf8')
        tmp.replace(native.OUT/dest)
    registry=ANIMATION/'outputs/captures.js'
    keys=json.loads(registry.read_text('utf8').split('=',1)[1].rstrip(';\n\r '))
    key=f'native-godot/{slug}/{slug}.json'
    if key not in keys:
        registry.write_text('window.localCaptures='+json.dumps([*keys,key])+';\n','utf8')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('root',type=Path)
    parser.add_argument('--output-root',type=Path,required=True)
    args=parser.parse_args()
    publish(args.root,args.output_root)
