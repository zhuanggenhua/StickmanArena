"""Store exact opaque row edges of the existing status shield, no new pixels."""
import hashlib,json
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
source=ROOT/'assets/presentation/props/shield.png'
image=Image.open(source).convert('RGBA');width,height=image.size
rows=[]
for y in range(height):
 xs=[x for x in range(width) if image.getpixel((x,y))[3]>0]
 rows.append([min(xs),max(xs)+1] if xs else None)
occupied=[i for i,row in enumerate(rows) if row is not None]
assert occupied
# Empty transparent padding is outside the shield. Its lookup uses the nearest
# authored row; ordinary contacts retain their exact source pixel edges.
edges=[rows[y] if rows[y] is not None else rows[min(occupied,key=lambda i:abs(i-y))] for y in range(height)]
out=source.with_name('shield-outline.json')
out.write_text(json.dumps({'source':source.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'size':[width,height],'rows':edges,'visibleRows':[min(occupied),max(occupied)+1],'alphaCutoff':0}),'utf8')
print('SHIELD_OUTLINE_OK',width,height,'original rows, no ellipse approximation')
