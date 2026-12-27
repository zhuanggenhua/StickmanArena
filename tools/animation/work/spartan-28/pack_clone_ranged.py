"""One registry and publication path for actual Godot Bo timeline captures."""
import hashlib
import json
from pathlib import Path
from pack_clone_combat import encode
from PIL import Image

DEFAULT_CASE = '32'
CASES = (
    ('32', 32, 1, 'ranged', '32 对 1'),
    ('3', 3, 1, 'ranged', '3 对 1'),
    ('32x3', 32, 3, 'ranged', '32 对 3'),
    ('3x32', 3, 32, 'mirror', '3 对 32 · 镜像'),
    ('both', 3, 3, 'both', '双方气波'),
    ('reflect', 3, 1, 'reflect', '3 人气波对反射盾'),
    ('miss', 3, 1, 'miss', '3 人气波对替身'),
    ('exhaustion', 32, 1, 'exhaustion', '32 人连续两轮 · 蓝量耗尽'),
)
NORMAL_CASES = (
    ('single', 1, 1, 'ranged', '普通发波'),
    ('mirror', 1, 1, 'mirror', '右侧发波'),
    ('both', 1, 1, 'both', '双方发波'),
    ('guard', 1, 1, 'guard', '波对格挡'),
    ('reflect', 1, 1, 'reflect', '波对反射盾'),
    ('miss', 1, 1, 'miss', '波对替身'),
)


def scenarios(profile='clone'):
    assert profile in ('clone', 'normal')
    for key, left, right, scenario, label in (NORMAL_CASES if profile == 'normal' else CASES):
        yield dict(id=key, left=left, right=right, scenario=scenario, label=label,
                   args=[key, str(left), str(right), scenario] + (['cross-costume'] if scenario == 'reflect' else []))


def validate_source(project):
    project = Path(project)
    source = json.loads((project / 'assets/presentation/fx/bo/source.json').read_text('utf8'))
    assert hashlib.sha256((project / source['pose']).read_bytes()).hexdigest() == source['pose_sha256'], 'Bo pose changed'
    if source.get('action'):
        action = source['action']
        assert hashlib.sha256((project / action['study']).read_bytes()).hexdigest() == action['study_sha256'], 'Bo pose study changed'
        assert action['pose_sha256'] == source['pose_sha256'] and action['samples'] == 49
    for name, digest in source['sources'].items():
        assert hashlib.sha256((project / name).read_bytes()).hexdigest() == digest, 'Bo source changed: ' + name
    for name, layer in source['layers'].items():
        resource = project / 'assets/presentation/fx/bo' / (name + '.png')
        assert hashlib.sha256(resource.read_bytes()).hexdigest() == layer['sha256'], 'Bo layer changed: ' + name
    return source


def publish_references(project, output):
    """Expose existing source evidence; never promote project art to original footage."""
    folder = project / 'tools/animation/vfx-web/outputs/remaining/ki-blast-reference/dbfz'
    records = json.loads((folder / 'references.json').read_text('utf8'))
    source = json.loads((folder / 'sources.json').read_text('utf8'))
    from shutil import copyfile
    target = output / 'reference'
    target.mkdir(exist_ok=True)
    for record in records:
        for file, _ in record['frames']:
            origin = folder / file
            assert origin.is_file(), 'Missing original reference: ' + str(origin)
            (target / file).parent.mkdir(exist_ok=True, parents=True)
            copyfile(origin, target / file)
        record['source_url'] = source['url']
        record['kind'] = 'original-game'
        record['adoption'] = source['adoption']
        record['limitations'] = source['limitations']
        record['url'] = source['url']
        record['frames'] = [[dict(image='reference/' + file, sha256=hashlib.sha256((folder / file).read_bytes()).hexdigest()), duration]
                            for file, duration in record['frames']]
    return records


def publish_pages(project, output, motion_study=None):
    manifest_path = output / 'ranged.json'
    manifest = json.loads(manifest_path.read_text('utf8'))
    manifest['references'] = publish_references(project, output)
    action = json.loads((project / 'assets/presentation/fx/bo/source.json').read_text('utf8'))['action']
    assert action['study'] == 'tools/rig/bo_study.json'
    manifest['motion_study'] = 'bo-study.json'
    assert motion_study is not None and motion_study['study_sha256'] == action['study_sha256']
    (output / 'bo-study.json').write_text(json.dumps(motion_study, ensure_ascii=False, separators=(',', ':')), 'utf8')
    manifest['comparison_note'] = '左侧为正式单机战斗；中间显示原帧及对应关键姿势线稿；右侧为保留05_03原骨架长度的姿势适配线稿。#1136原片出掌为本项目唯一右手发射事件。'
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, separators=(',', ':'), allow_nan=False), 'utf8')
    (output / 'ranged.html').write_bytes(Path(__file__).with_name('clone-ranged.html').read_bytes())
    (output / 'bo-reference.html').write_bytes(Path(__file__).with_name('bo-reference.html').read_bytes())


def build(directory, project, profile='clone'):
    directory, project = Path(directory), Path(project)
    import sys
    sys.path.insert(0, str(project / 'tools/rig'))
    import bake_bo
    clip, motion_study = bake_bo.export(publish=False)
    assert clip['release'] == motion_study['release_tick']/60
    source = validate_source(project)
    normal = profile == 'normal'
    output = project / 'tools/animation/outputs' / ('bo-godot' if normal else 'clone-godot')
    (output / 'ranged').mkdir(exist_ok=True, parents=True)
    manifest = dict(default_case='single' if normal else DEFAULT_CASE, profile=profile,
                    title='基础动作 · 波' if normal else '影分身 · 气波播放', source_entry=source['source_entry'], scenarios=[])
    for scenario in scenarios(profile):
        log = (directory / (scenario['id'] + '.log')).read_text('utf8')
        assert 'RANGED_REPEAT_OK' in log and 'ERROR:' not in log, scenario['id']
        pieces, tracks, offset = [], [], 0.0
        turns = 2 if scenario['scenario'] == 'exhaustion' else 1
        durations = []
        for turn in range(turns):
            stem = f'ranged-{scenario["id"]}-{turn}'
            file = directory / f'{stem}.json'
            capture = json.loads(file.read_text('utf8'))
            assert capture['complete'] and capture['frames'][-1]['reset']
            if normal:
                assert capture['profile'] == 'normal' and capture['initial_clones'] == [0, 0], 'Normal capture contains clones'
                assert '133' not in capture['selected'] and all(t['unit'] == -1 and t['target'] == -1 for t in capture['tracks'])
            frames = capture['frames']
            assert all(abs(f['time'] - n / 20) < .0001 for n, f in enumerate(frames)), stem
            assert all(frames[0]['poses'][side][1] == 'Idle' for side in {t['side'] for t in capture['tracks']}), 'Missing caster idle zero frame'
            for frame in frames:
                assert (directory / frame['image']).is_file()
            digest = hashlib.sha256(file.read_bytes()).hexdigest()
            # Pose metadata can stay identical when only angle artwork changes.
            # Version the published media by the actual captured pixels as well.
            media = hashlib.sha256(file.read_bytes())
            for frame in frames:
                media.update(hashlib.sha256((directory / frame['image']).read_bytes()).digest())
            media_digest = media.hexdigest()
            video = f'ranged/{stem}-{media_digest[:12]}.mp4'
            poster = f'ranged/{stem}-{media_digest[:12]}.webp'
            encode(directory / f'{stem}-%04d.png', output / video, sequence=True, frames=len(frames), fps=20)
            Image.open(directory / frames[0]['image']).save(output / poster, quality=94)
            pieces.append(dict(video=video, poster=poster, frames=len(frames), duration=len(frames) / 20,
                               source_capture=str(file), source_capture_sha256=digest, media_sha256=media_digest))
            tracks.extend(dict(event, contact=event['contact'] + offset, turn=turn) for event in capture['tracks'])
            durations.append(capture['duration'])
            offset += len(frames) / 20
        manifest['scenarios'].append(dict(id=scenario['id'], label=scenario['label'], pieces=pieces,
                                          tracks=tracks, rounds=durations, duration=offset, fps=20, render_fps=60 if normal else 20,
                                          note=('正式主页→单机→蓄→波；普通一对一，无分身，保留正常生命与扣费。' if normal else '正式主页→单机→133→113；') +
                                               ('后台独立桌面固定60Hz渲染、20Hz留帧。' if normal else '后台独立桌面固定20Hz采集。')))
    (output / 'ranged.json').write_text(json.dumps(manifest, ensure_ascii=False, separators=(',', ':'), allow_nan=False), 'utf8')
    publish_pages(project, output, motion_study)
    if normal:
        registry = project / 'tools/animation/outputs/captures.js'
        captures = json.loads(registry.read_text('utf8').split('=', 1)[1].rstrip(';\n\r '))
        if 'bo-godot' not in captures:
            captures.append('bo-godot')
        registry.write_text('window.localCaptures=' + json.dumps(captures) + ';', 'utf8')
    print(f'RANGED_PACK_OK profile={profile} cases={len(manifest["scenarios"])} default={manifest["default_case"]}')


if __name__ == '__main__':
    import sys
    build(sys.argv[1], Path(__file__).resolve().parents[4], sys.argv[2] if len(sys.argv) > 2 else 'clone')
