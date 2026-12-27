"""Publish original web and genuine full-viewport Godot captures; no redraw."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

PROJECT = Path(__file__).resolve().parents[4]
OUT = PROJECT / 'tools/animation/outputs/sharingan-godot'
CASES = [('single','复制气波'),('mirror','右侧复制气波'),('both','双方开眼'),('melee','复制普通攻击'),('clean','仅动作 · 复制气波')]


def video(folder, prefix, record, target):
    frames = record['frames']
    assert abs(frames[0]['time']) < .0001, 'First frame must be real time zero'
    assert all(abs(frame['time']-i/20) < .0001 for i, frame in enumerate(frames)), 'Capture timing drift'
    digest = hashlib.sha256()
    digest.update(json.dumps(record,sort_keys=True).encode())
    for frame in frames:
        digest.update(hashlib.sha256((folder/frame['image']).read_bytes()).digest())
    name = prefix+'-'+digest.hexdigest()[:12]+'.mp4'
    subprocess.run([shutil.which('ffmpeg'),'-v','error','-y','-framerate','20','-i',str(folder/(prefix+'-%04d.png')),
        '-c:v','libx264','-crf','18','-pix_fmt','yuv420p','-movflags','+faststart',str(target/name)],check=True)
    return name


def build(directory):
    media = OUT/'media';media.mkdir(parents=True,exist_ok=True)
    assets = PROJECT/'assets/presentation/fx/sharingan'
    source = json.loads((assets/'source.json').read_text('utf8'))
    assert hashlib.sha256((PROJECT/source['source']).read_bytes()).hexdigest() == source['source_sha256'], 'Web source changed: export and recapture'
    for atlas in source['atlases']:
        assert hashlib.sha256((assets/atlas['file']).read_bytes()).hexdigest() == atlas['sha256'], 'Optical atlas changed: export and recapture'
    reference = json.loads((directory/'reference/web.json').read_text('utf8'))
    assert reference['source_sha256'] == source['source_sha256'], 'Reference was captured from a different webpage'
    web = video(directory/'reference','web',reference,media)
    cases=[]
    for name,label in CASES:
        folder=directory/'final'/name
        prefix='single' if name=='clean' else name
        capture=json.loads((folder/(prefix+'.json')).read_text('utf8'))
        assert capture['source_sha256'] == hashlib.sha256((assets/'source.json').read_bytes()).hexdigest(), 'Native optical source changed after capture'
        assert capture['bo_pose_sha256'] == hashlib.sha256((PROJECT/'assets/rigs/martial_bo.json').read_bytes()).hexdigest(), 'Bo pose changed after capture'
        assert len(capture['frames'])==65 and abs(capture['duration']-3.2)<.0001
        raw=(directory/'final'/(name+'.log')).read_text('utf8')
        assert 'SHARINGAN_NATIVE_OK' in raw and 'SHARINGAN_REPEAT_SEEK_CANCEL_OK' in raw and 'ERROR:' not in raw
        native=video(folder,prefix,capture,media)
        contacts=[e.get('_ranged_contact',e.get('_melee_contact',0)) for e in capture['events']]
        contact=1.89+max(contacts,default=.68)
        cases.append({'id':name,'label':label,'video':'media/'+native,'duration':capture['duration'],
            'selected':capture['selected'],'effective':capture['effective'],
            'event_map':[[0,0],[1.89,1.87],[1.89+17/60,reference['release']],[contact,reference['contact']],[3.2,3.2]] if name in ['single','mirror','clean'] else [[0,0],[3.2,3.2]]})
    manifest={'cases':cases,'web':'media/'+web,'source':source,'source_page':'../ninja-sharingan.html',
              'reference_note':'右栏为原网页固定的复制气波示例；开眼特效同时间，复制气波后段按释放和接触事件同步。镜像、双方开眼与普攻用于规则回归，不冒充原网页存在这些场景。'}
    (OUT/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),'utf8')
    (OUT/'compare.html').write_text(Path(__file__).with_name('sharingan-compare.html').read_text('utf8'),'utf8')
    print('SHARINGAN_PACK_OK',OUT)


if __name__=='__main__': build(Path(sys.argv[1]))
