"""Publish original non-rule demonstrations next to the playable rule outcomes."""
import argparse
import json
from pathlib import Path
import pack_native as native
from pack_native import HERE, PROJECT, check, sha
from sword_domain_candidate_pack import publish_study

META={
    '002-miss':('挡 · 高箭落空',[[.6,'举盾'],[.8,'上举弩'],[1,'高箭'],[1.12,'越盾'],[2.4,'撤盾']]),
    '110-hit':('替身术 · 来球',[[.52,'来球'],[.85,'烟起'],[.92,'替身木'],[1.2,'身后重现'],[1.65,'木头落稳']]),
    '133-hit':('影分身 · 命中',[[.6,'起烟'],[1.1,'成阵'],[1.6,'出手'],[2.2,'来球'],[2.7,'右分身消失'],[3.3,'散烟']]),
    '133-miss':('影分身 · 落空',[[.6,'起烟'],[1.1,'成阵'],[1.6,'出手'],[2.5,'高球'],[3.3,'分身保留']]),
}


def publish(root,out):
    path=HERE/'web_example_assets/examples.json'
    source=json.loads(path.read_text('utf8'))
    expected=source['sources'].copy()
    for file in [path,HERE/'web_example_run.gd',PROJECT/'games/xubodang/classic/battle/duel_body.gd',
                 PROJECT/'games/xubodang/shared/playback/rig_player.gd']:
        expected[file.relative_to(PROJECT).as_posix()]=sha(file)
    for file,digest in expected.items():check(sha(PROJECT/file)==digest,'Source changed: '+file)
    native.OUT=out/'web-examples'
    (native.OUT/'media').mkdir(exist_ok=True,parents=True)
    cases=[]
    for key,(label,phases) in META.items():
        skill,mode=key.split('-')
        folder=root/key
        record=folder/(key+'.json')
        log=folder.with_suffix('.log').read_text('utf8')
        data=json.loads(record.read_text('utf8'))
        scene=source['cases'][key]
        frames=data['frames']
        n=160 if skill=='110' else 121
        check(f'WEB_EXAMPLE_OK {key} {n}' in log and 'ERROR' not in log and 'WARNING' not in log and
              len(frames)==n==len(scene['frames']) and data['sources']==expected and not data['probe']
              and data['key']==key and data['fps']==scene['fps'] and data['duration']==scene['duration'],
              'Incomplete or mixed non-rule capture: '+key)
        def at(t):return scene['frames'][round(t*scene['fps'])]['ops']
        if skill=='002':
            check(at(.8)[0]['actor']=='crossbow-up' and at(1)[0]['actor']=='crossbow-up-empty'
                  and any(x.get('sprite','').endswith('bolt.webp') for x in at(1)), 'Missing upward shot')
        elif skill=='110':
            check(any(x.get('sprite','').endswith('112-strip.png') and x['args'][0]==12*192 and x['args'][6]==30
                      for x in at(.8)), 'Wrong 110 source projectile')
        else:
            actors=lambda t:sum('actor' in x for x in at(t))
            check(actors(2.5)==4 and actors(2.7)==(3 if mode=='hit' else 4), 'Incorrect source clone loss')
        media=native.encode_media(folder,key,frames,folder/frames[-1]['image'],record.read_bytes(),data['fps'],[],None,domain=True)
        cases.append(dict(id=key,label=label,source_id=skill,source_mode=mode,entry='remaining.html?id='+skill,
                          duration=scene['duration'],fps=scene['fps'],frame_steps=True,
                          phases=[[0,'开场'],*phases,[scene['duration'],'末帧']],**media))
    publish_study(dict(id='web-examples',title='独立网页示意',cases=cases,sources=expected,
                       note='网页示意，无战斗规则。原图姿势按项目骨架适配，保留网页的演示对手、弹道和烟雾时序。正式对战另列。'))
    print('WEB_EXAMPLES_PACK_OK',sum(c['count'] for c in cases))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('root',type=Path)
    parser.add_argument('--output-root',type=Path,required=True)
    args=parser.parse_args()
    publish(args.root,args.output_root)
