"""Pack stage_run.gd captures. Pass the external capture directory, with <kind><count>a.log for FX, c.log for clean."""
import sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import cv2
import numpy as np

def pack(pair):
    src, dst = pair
    image = cv2.imdecode(np.frombuffer(src.read_bytes(),np.uint8),1)
    assert image.shape == (720,1280,3), src
    ok, encoded = cv2.imencode(".webp", image,[cv2.IMWRITE_WEBP_QUALITY,94])
    assert ok
    dst.write_bytes(encoded.tobytes())

def sweep_size(fx, clean):
    """Largest continuous *new* white area at narrow gallery width.
    Use the isolated attack capture; faces, charge fields and contact
    flashes must never satisfy this check.
    """
    def reduce(img):
        return cv2.resize(img.astype(np.uint8),(325,183),interpolation=cv2.INTER_AREA).astype(np.int16)
    lit,base=reduce(fx),reduce(clean)
    mask=(lit.mean(2)>205)&(lit.min(2)>175)&((lit-base).mean(2)>25)
    blobs=cv2.connectedComponentsWithStats(mask.astype(np.uint8))[2][1:]
    return tuple(map(int,max(blobs,key=lambda row:row[4],default=[0]*5)[2:]))

def jobs(d, only=None):
    for k,total,page in [('martial',42,'gi-dash'),('spartan',30,'spartan-run'),('ninja',26,'ninja-run')]:
        if only and only != k: continue
        target=Path(__file__).resolve().parents[2]/'outputs'/page/'stage'
        target.mkdir(exist_ok=True)
        for count in [18,total]:
            for version,suffix in [('a',''),('c','-clean')]:
                log=(d/f'{k}{count}{version}.log').read_text()
                shots=[line.split() for line in log.splitlines() if line.startswith('SHOT ')]
                assert len(shots)==count+2 and 'ERROR:' not in log, (k,count,version)
                for i in range(count):
                    assert shots[i][1:4]==[str(i),'Run',str(i)],shots[i]
                    # Character texture is rendered through a subviewport one draw later.
                    yield d/f'{k}-{count}-{i+1:02}{suffix}.png',target/f'{count}-{i:02}{suffix}.webp'

def pages():
    here=Path(__file__).resolve().parent
    # The gallery serves HTML and media only. Inline shared controls at build time.
    for name in ('gi-dash','spartan-run','ninja-run','spartan-thrust','ninja-punch','martial-light'):
        source=(here/(name+'.html')).read_text(encoding='utf8')
        html=source.replace('<link rel="stylesheet" href="../run-stage.css">','<style>'+(here/'run-stage.css').read_text()+'</style>')
        html=html.replace('<script src="../run-stage.js"></script>','<script>'+(here/'run-stage.js').read_text(encoding='utf8')+'</script>')
        (here.parents[1]/'outputs'/name).mkdir(exist_ok=True)
        (here.parents[1]/'outputs'/name/'index.html').write_text(html,encoding='utf8')

def capture(folder, project, godot, desktop):
    """Use a new external folder and the isolated desktop adapter at a fixed simulation rate."""
    import subprocess
    folder.mkdir(exist_ok=False)
    here=Path(__file__).resolve().parent
    adapter=desktop.read_text(encoding="utf8")
    flag="'--max-fps', str(a.max_fps)"
    if adapter.count(flag)!=1:
        raise RuntimeError("Review the desktop adapter FPS flags")
    runner=folder/"desktop.py"
    runner.write_text(adapter.replace(flag,"'--fixed-fps', '60'"),encoding="utf8")
    for kind,total in [('martial',42),('spartan',30),('ninja',26)]:
        for count in (total,18):
            for version,extra in [('a',[]),('c',['clean'])]:
                subprocess.run([sys.executable,runner,'--project',project,'--godot',godot,
                                '--size','1280x720','--script',here/'stage_run.gd',
                                '--log',folder/f'{kind}{count}{version}.log','--',
                                folder,kind,str(count),*extra],check=True)

if __name__=='__main__':
    # pack_stage.py [CAPTURE_DIR [PROJECT GODOT_EXE DESKTOP_PY]]
    if len(sys.argv)==5: capture(*(Path(arg).resolve() for arg in sys.argv[1:]))
    pages()
    if len(sys.argv)==1: sys.exit(0)
    only=sys.argv[2] if len(sys.argv)==3 else None
    with ThreadPoolExecutor(6) as pool:
        print(len(list(pool.map(pack,list(jobs(Path(sys.argv[1]),only))))))
