"""Run stage_run.gd with DEST spartan 26 thrust [clean|wake|impact], once per variant."""
import sys, json, base64, shutil
from pathlib import Path
import numpy as np
import cv2
from pack_stage import pack,pages,sweep_size

def check_fan(tick, width, height, area, peak):
    # impact_spatial.gdshader: f=floor(age*5.5+.01), age=(tick-10)/11.
    # f=2 opens the fan. f=3 narrows it (1.12 -> 1.0), thins each
    # splinter and increases the centre gap before the last fragments.
    assert 80 <= height <= 106, ('wrong burst height', tick, height)
    if tick < 16:
        assert width >= 80 and area > 0, ('missing second burst', tick, width)
        return width, area
    peak_width, peak_area = peak
    assert abs(width - peak_width / 1.12) <= 3, ('wrong fan taper', tick, width, peak_width)
    assert .35 <= area / peak_area <= .63, ('missing fan decay', tick, area, peak_area)
    return peak


def check_wake(d):
    """Independent pass checks on 1280x720 real captures, at both ticks of a hold."""
    peak = None
    for i in range(26):
        def shot(layer):
            src=d/f'spartan-26-{i+1:02}{layer}.png'
            img=cv2.imdecode(np.frombuffer(src.read_bytes(),np.uint8),1)
            assert img.shape==(720,1280,3)
            return img.astype(np.int16)
        clean=shot('-clean')
        attack=shot('-wake')
        strike=shot('-impact')
        combined=shot('')
        wind=(attack-clean).max(2)>65
        impact=(strike-clean).max(2)>65
        if i in (9,10):
            hp=(combined[35:50,735:840,2]>155).sum()
            field=(combined[527:570,944:1040].min(2)>215).sum()
            assert (hp>900)==(i<10) and (field>100)==(i<10), ('early or late HP / charge',i,hp,field)
        if not 10<=i<18:
            assert not wind.any(), ('stray wake',i)
        else:
            # Original tip on the unlit weapon, from the gameplay camera.
            x,y=[(921,436),(989,436),(1016,436),(1009,449)][(i-10)//2]
            assert not wind[:,x+4:].any(), ('passed the point',i)
            assert wind[y-40:y-4,x-120:x].sum()>20 and wind[y+4:y+40,x-120:x].sum()>20
            # #903: a solid, broad barb, with a tapered wake still visible
            # at gallery size. The point must reach the metal tip.
            assert wind[y-6:y+7,x-8:x+1].any(), ('detached from point',i)
            size=sweep_size(attack,clean)
            width,height,area=size
            if i in (12,13):
                assert width>=45 and height>=17 and area>=390, ('thin spear',i,size)
                assert sweep_size(combined,clean)[2]>=360, ('lost spear in composite',i)
                assert wind[392:416,812:848].sum()<15, ('crossed chin',i)
                assert wind[435:456,790:824].mean()<.60, ('lost rear grip',i)
                print('spear peak at 325px',i,size)
            if i in (10,11,14,15):
                assert width>=25 and height>=10 and area>=160, ('weak spear',i,size)
            assert (combined-clean)[y-39:y+39,x-125:x].max()>80
        if 10<=i<=17:
            # #902–903: roughly one face high. #904–905: second, wider fan.
            # Count bright splinters only, excluding the hit tint and spear wind.
            yy,xx=np.where(impact & (strike.min(2)>160))
            assert xx.size and xx.min()>=858 and xx.max()<979, ('fan reaches faces',i)
            height=np.ptp(yy)+1
            if i<14:
                assert 50<=height<=74, ('initial contact size',i,height)
            else:
                peak = check_fan(i, int(np.ptp(xx)), int(height), xx.size, peak)
        if i in (10,11):
            assert impact[430:443,915:928].sum()>90, ('missed initial tip',i)
        if i in range(12,18):
            # Separated chips may travel beyond x=980. The fixed contact
            # burst must never reappear at the moving point.
            assert impact[y-10:y+10,x-10:x+10].sum()<25, ('impact dragged by weapon',i)
        if i<10 or i>20:
            assert not impact.any(), ('stray contact',i)
    print('26 samples / wind, defender, clean, composite checked')

def build(d,project,log1,log2,wind_log,impact_log):
    sys.path.insert(0,str(project/'tools/rig'))
    from spartan_thrust import MARKS, GROUPS, pose_marks
    out=Path(__file__).resolve().parents[2]/'outputs/spartan-thrust'
    (out/'stage').mkdir(exist_ok=True,parents=True)
    clip=json.loads((project/'assets/rigs/spartan_thrust.json').read_text())
    m=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(26,144,6)
    assert not clip['loop'] and all(clip['shield_inner'])
    check_wake(d)
    for j,k in [(25,28),(28,141),(31,34),(34,142)]:
        length=np.linalg.norm(m[:,k,4:]-m[:,j,4:],axis=1)
        assert length.min()>25.9 and length.max()<48.1, (j,k,length)
    assert np.allclose(m[::2],m[1::2])
    # Both planted feet must stay fixed. Simulate arbitrary per-frame
    # camera tracking and verify it cannot affect the attack.
    assert np.allclose(m[:,[137,138],4:],m[0,[137,138],4:])
    local=[]
    for i,src in enumerate(MARKS):
        pose=pose_marks(i,src)
        shifted=[v+(i*9 if k%2==0 else -i*3) for k,v in enumerate(src)]
        assert pose==pose_marks(i,shifted)
        local.append(pose)
    for hand in (141,142):
        delta=m[:,hand,4:]-m[:,136,4:]
        assert abs(delta[:,0]*m[:,136,1]-delta[:,1]*m[:,136,0]).max()<.001
    points=m[:,[5,4,31,34,142,25,28,141,37,39,138,42,44,137,143],4:]
    shaft=m[:,136,4:]
    axis=m[:,136,:2]
    points=np.concatenate((points,(shaft-96*axis)[:,None],(shaft+205*axis)[:,None]),axis=1)
    data=dict(rig=(points*1.5+[432,440]).round(2).tolist(),bones=[[0,1],[2,3,4],[5,6,7],[8,9,10],[11,12,13],[15,16],[1,14]],groups=GROUPS,local=np.array(local).reshape(-1,14,2).tolist(),trace=np.array(MARKS).reshape(-1,14,2).tolist())
    (out/'thrust.json').write_text(json.dumps(data))
    for suffix,log in [('',log1),('-clean',log2),('-wake',wind_log),('-impact',impact_log)]:
        text=(d/log).read_text()
        assert 'ERROR:' not in text
        for i in range(26):
            assert f'SHOT {i} SpartanThrust {i} ' in text
            pack((d/f'spartan-26-{i+1:02}{suffix}.png',out/'stage'/f'26-{i:02}{suffix}.webp'))
            if not suffix:
                name=f'body-{i:02}.png'
                shutil.copyfile(d/('spartan-'+name),out/name)
    shutil.copyfile(d/'spartan-26-11.png',out/'contact.png')
    pages()

if __name__=='__main__':
    build(Path(sys.argv[1]),Path(sys.argv[2]),*sys.argv[3:])
