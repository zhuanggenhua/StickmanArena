from pathlib import Path
import json
out=Path("outputs/spartan-guard")
frames=Path("work/stickman-gallery/spartan-actions/sons-shield-frames/fhd/full")
data=json.loads((out/'sons-states.json').read_text('utf-8-sig'))
actual=[n for row in data for n in range(row['start'],row['end']+1)]
assert all(row['state'] and row['note'] and row['end']>=row['start'] for row in data)
assert actual==sorted(int(f.stem) for f in frames.glob('*.webp'))
print(len(data),len(actual))
html=Path(__file__).with_name('sons_states.html').read_text('utf-8-sig')
(out/'states.html').write_text(html.replace('__DATA__',json.dumps(data,ensure_ascii=False).replace('</','<\\/')),'utf8')
