"""Build the complete melee preview from native Godot captures and original references."""
import json
import subprocess
import shutil
import hashlib
from pathlib import Path
from PIL import Image

# This registry drives both rebuild capture jobs and the one published manifest.
TEAMS = ((3, 1), (6, 1), (8, 1), (32, 1), (3, 3), (8, 8), (8, 3), (3, 8))
DEFAULT_CASE = '32'
REFERENCE_FILES = ('reference-clone-combat.gif', 'reference-kimimaro-clones.gif',
                   'reference-kimimaro-attack.gif')
# Evidence selected by the original conversation, separate from frozen first captures.
HISTORICAL_RECORDS = {'32': 'melee-history/32.json'}


def historical_record(case):
    source = Path(__file__).resolve().parent
    path = source / HISTORICAL_RECORDS.get(case, f'melee-baseline/{case}.json')
    record = json.loads(path.read_text('utf8'))
    assert record['id'] == case and record['source_capture_sha256']
    for key in ('video', 'poster'):
        if not (path.parent / record[key]).is_file():
            raise FileNotFoundError(path.parent / record[key])
    return path.parent, record


def publish_history(folder, record, output):
    result = dict(record)
    (output / 'combat/baseline').mkdir(parents=True, exist_ok=True)
    for key in ('video', 'poster'):
        name = record[key]
        shutil.copyfile(folder / name, output / 'combat/baseline' / name)
        result[key] = 'combat/baseline/' + name
    return result


def scenarios():
    for left, right in TEAMS:
        case = str(left) if right == 1 else f'{left}x{right}'
        prefix = 'melee' if right == 1 else 'exchange'
        yield {'id': case, 'teams': [left, right], 'label': f'{left} 对 {right}',
               'capture': f'{prefix}-{case}',
               'driver': 'melee_run.gd' if right == 1 else 'exchange_run.gd',
               'args': [case, 'twenty', 'repeat'] if right == 1 else [case]}


def encode(source, output, sequence=False, frames=None, fps=20):
    args = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y']
    if sequence:
        args += ['-framerate', f'{fps:.8f}']
    args += ['-i', str(source)]
    if frames is not None:
        args += ['-frames:v', str(frames)]
    args += ['-an', '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2',
             '-c:v', 'libx264', '-preset', 'fast', '-crf', '19', '-pix_fmt', 'yuv420p',
             '-movflags', '+faststart', '-threads', '2', str(output)]
    subprocess.run(args, check=True)


def load_capture(directory, scenario):
    stem = scenario['capture']
    capture = json.loads((directory / f'{stem}.json').read_text('utf8'))
    assert capture['complete'], f'{stem}: incomplete capture'
    frames = capture['frames']
    assert frames and frames[-1].get('reset'), f'{stem}: final reset missing'
    validate_timing(capture)
    for index, frame in enumerate(frames):
        assert frame['image'] == f'{stem}-{index:04d}.png', f'{stem}: frame sequence mismatch'
        if not (directory / frame['image']).is_file():
            raise FileNotFoundError(directory / frame['image'])
    return capture


def validate_timing(capture):
    """A fixed-rate recording must not silently time-warp missing samples."""
    frames = capture['frames']
    assert frames and frames[0]['time'] == 0.0, 'Capture must start at the actual zero frame'
    assert all(actor[2] == 'Idle' for actor in frames[0]['actors']), 'Capture must retain the opening idle pose'
    for index, frame in enumerate(frames):
        assert abs(frame['time'] - index / 20.0) < .0001, (
            f'Nonuniform capture at frame {index}: {frame["time"]}; use fixed 20 Hz, never average the frame rate')
    return 20


def pack_reference(source, metadata, output, index):
    elapsed, marks = 0, []
    with Image.open(source) as image:
        for frame in range(image.n_frames):
            image.seek(frame)
            marks.append(elapsed / 1000)
            elapsed += image.info.get('duration', 40)
    video = f'combat/reference-{index}.mp4'
    encode(source, output / video)
    result = {'id': source.stem, 'title': metadata['title'],
              'url': metadata['url'] if 'url' in metadata else metadata['source'],
              'purpose': metadata['purpose'], 'file': source.name,
              'video': video, 'duration': elapsed / 1000, 'frames': marks}
    if 'action_window' in metadata:
        result['action_window'] = metadata['action_window']
    return result


def case_note(scenario, capture):
    note = '从正式入口以固定20Hz采集；包含实际原位首帧、命中血量同步和末尾复位。'
    if scenario['teams'][1] > 1:
        defeated = capture['defeated']
        note += f' 本场蓝方击散{len(defeated[0])}个、橙方击散{len(defeated[1])}个分身。'
    return note


def build(directory, project):
    directory, project = Path(directory), Path(project)
    source = Path(__file__).resolve().parent
    # Validate the whole input before publishing; partial jobs cannot hide other cases.
    captures = [(scenario, load_capture(directory, scenario)) for scenario in scenarios()]
    references = []
    for name in REFERENCE_FILES:
        path = source / name
        if not path.is_file():
            raise FileNotFoundError(path)
        metadata = json.loads(path.with_suffix('.json').read_text('utf8'))
        assert metadata['file'] == name, f'{name}: reference metadata mismatch'
        assert metadata['title'] and metadata['purpose'] and (metadata.get('url') or metadata.get('source'))
        references.append((path, metadata))
    assert DEFAULT_CASE in [scenario['id'] for scenario, _ in captures]
    output = project / 'tools/animation/outputs/clone-godot'
    (output / 'combat').mkdir(parents=True, exist_ok=True)
    manifest = {'default_case': DEFAULT_CASE, 'default_reference': references[0][0].stem,
                'scenarios': [], 'references': []}
    manifest['references'] = [pack_reference(path, metadata, output, index)
                              for index, (path, metadata) in enumerate(references)]
    for scenario, capture in captures:
        manifest['scenarios'].append(pack_case(directory, scenario, capture, output))
    (output / 'combat.json').write_bytes(json.dumps(manifest, ensure_ascii=False, separators=(',', ':')).encode('utf8'))
    (output / 'combat.html').write_bytes((source / 'clone-combat.html').read_bytes())
    print(f'Packaged {len(captures)} native melee cases and {len(references)} references in combat.json')


def pack_case(directory, scenario, capture, output):
    stem = scenario['capture']
    digest = hashlib.sha256((directory / f'{stem}.json').read_bytes()).hexdigest()
    video, poster = f'combat/{stem}-{digest[:12]}.mp4', f'combat/{stem}-{digest[:12]}.webp'
    samples = capture['frames']
    sample_fps = validate_timing(capture)
    encode(directory / f'{stem}-%04d.png', output / video,
           sequence=True, frames=len(samples), fps=sample_fps)
    Image.open(directory / capture['frames'][0]['image']).save(output / poster, quality=91)
    tracks = [dict(track, side=track.get('side', 0), target=track.get('target', -1))
              for track in capture['tracks']]
    result = {key: scenario[key] for key in ('id', 'teams', 'label')}
    result.update({'video': video, 'poster': poster, 'duration': capture['duration'],
                   'offset': capture['frames'][0]['time'], 'frames': len(capture['frames']),
                   'fps': sample_fps, 'tracks': tracks, 'complete': capture['complete'],
                   'min_gap': capture['min_gap'], 'note': case_note(scenario, capture),
                   'reset_at': next(frame['time'] for frame in capture['frames'] if frame.get('reset'))})
    if scenario['teams'][1] > 1:
        result.update(defeated=capture['defeated'], zero_verified=True)
    else:
        result['fixture'] = capture['fixture']
    result['source_capture'] = str(directory / f'{stem}.json')
    result['source_capture_sha256'] = digest
    result['zero_verified'] = True
    result['sampling'] = 'Fixed 20 Hz, validated every frame; rendered on an isolated desktop'
    return result


def publish_case(directory, project, case):
    """Refresh one validated case through the same encoder; preserve other captures and references."""
    directory, project = Path(directory), Path(project)
    scenario = next(item for item in scenarios() if item['id'] == case)
    capture = load_capture(directory, scenario)
    output = project / 'tools/animation/outputs/clone-godot'
    manifest = json.loads((output / 'combat.json').read_text('utf8'))
    index = next(i for i, item in enumerate(manifest['scenarios']) if item['id'] == case)
    result = pack_case(directory, scenario, capture, output)
    result['note'] = case_note(scenario, capture)
    manifest['scenarios'][index] = result
    (output / 'combat.json').write_text(json.dumps(manifest, ensure_ascii=False, separators=(',', ':'), allow_nan=False), encoding='utf8')
    (output / 'combat.html').write_bytes((Path(__file__).resolve().parent / 'clone-combat.html').read_bytes())
    print(f'Published validated case {case}: {result["frames"]} frames at {result["fps"]} Hz; other cases unchanged')


def refresh_history(project, case):
    """Change only a documented historical comparison; do not re-enact or replace current footage."""
    output = Path(project) / 'tools/animation/outputs/clone-godot'
    manifest = json.loads((output / 'combat.json').read_text('utf8'))
    selected = next(item for item in manifest['scenarios'] if item['id'] == case)
    selected['baseline'] = publish_history(*historical_record(case), output)
    (output / 'combat.json').write_bytes(json.dumps(manifest, ensure_ascii=False, separators=(',', ':'), allow_nan=False).encode('utf8'))
    (output / 'combat.html').write_bytes((Path(__file__).resolve().parent / 'clone-combat.html').read_bytes())
    print(f'Historical comparison {case}: {selected["baseline"]["label"]}')


if __name__ == '__main__':
    import sys
    if sys.argv[1] == '--history':
        refresh_history(Path(__file__).resolve().parents[4], sys.argv[2])
    elif len(sys.argv) == 3:
        publish_case(sys.argv[1], Path(__file__).resolve().parents[4], sys.argv[2])
    else:
        build(sys.argv[1], Path(__file__).resolve().parents[4])
