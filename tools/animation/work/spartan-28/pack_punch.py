"""pack_punch.py <external capture directory> <project> <log FX> <log clean> <log wake> <log impact>"""
import json,sys,base64,shutil
from pathlib import Path
import numpy as np
import cv2
from pack_stage import pack,pages,sweep_size

def build(d,g,logs):
    root=Path('outputs/ninja-punch')
    clip=json.loads((g/'assets/rigs/ninja_punch.json').read_text())
    m=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(26,136,6)
    data=json.loads((root/'solve.json').read_text())
    shots=json.loads((root/'observations.json').read_text())
    def joint(idx,xy=(0,0)):
        return np.einsum('i,fij->fj',[*xy,1],m[:,idx].reshape(-1,3,2))
    points=np.stack([joint(30,(.44,-.55)),(joint(7)+joint(16))*.5,joint(5),
        joint(7),joint(10),joint(10,(2.24,0)),joint(16),joint(19),joint(19,(2.24,0)),
        joint(25),joint(134),joint(134,(.62,-.25)),joint(29),joint(135),joint(135,(.62,-.25))],axis=1)
    for j,k in [(3,4),(4,5),(6,7),(7,8)]:
        length=np.linalg.norm(points[:,j]-points[:,k],axis=1)
        assert length.min()>27.9 and length.max()<45.5, (j,k,length)
    assert np.all(points[8:,11,0]>points[8:,10,0])
    assert not clip['loop'] and np.isfinite(points).all()
    assert np.allclose(points[8:,13],points[8,13]) and np.allclose(points[8:22,10],points[8,10])
    assert points[10,5,0]>98 and points[10,5,0]>points[10,4,0]>points[10,3,0]
    assert np.all(points[3:8,14,0]<points[3:8,13,0])
    assert len(data['samples'])==26 and set(data['samples'])==set(range(80,91))
    for t,i in enumerate(data['samples'][1:],1):
        if i==data['samples'][t-1]: assert np.array_equal(m[t],m[t-1])
    # Observe reach relative to the face, not world travel. Both the
    # source and the 05_03 adaptation should put the fist ~0.41–0.47
    # head-to-ground heights ahead of the head centre during the drive.
    for t,frame in enumerate(data['samples']):
        if not 83<=frame<=88: continue
        head,hip,shoulder,elbow,fist=points[t,[0,2,3,4,5]]
        source=np.array(data['frames'][str(frame)]['trace'])
        reference=(source[5,0]-source[0,0])/(source[11,1]-source[0,1])
        actual=(fist[0]-head[0])/(-head[1])
        assert abs(actual-reference)<.07, ('short reach',t,actual,reference)
        assert elbow[0]>head[0]+33 and abs(shoulder[0]-head[0])<6
        assert abs(fist[1]-shoulder[1])<4
        assert np.allclose(points[t,3:9]-hip,data['drive'],atol=1.0)
    assert abs(points[10,5,0]-clip['contact_reach'])<.01
    data['rig']=(points*1.5+[432,440]).round(2).tolist()
    for i,row in data['frames'].items():
        def joints(r):
            p=np.array(r['p'])[:,:2]
            return np.array([p[0],p[[11,12]].mean(0),p[[23,24]].mean(0),*p[[12,14,16,11,13,15,26,28,32,25,27,31]]])
        candidates=[joints(r) for r in shots if r['i']==int(i)]
        best=min(candidates,key=lambda p:np.mean(np.linalg.norm(p-row['trace'],axis=1)))
        row['detected']=best.round(2).tolist()
    (root/'punch.json').write_text(json.dumps(data))
    (root/'stage').mkdir(exist_ok=True)
    # End-to-end guard for this battle/camera. HUD, charge field and fist
    # flash are rendered in three different passes. Inspect actual pixels.
    for i in range(26):
        def shot(layer):
            src=d/f'ninja-26-{i+1:02}{layer}.png'
            return cv2.imdecode(np.frombuffer(src.read_bytes(),np.uint8),1).astype(np.int16)
        unlit=shot('-clean')
        strike=shot('-impact')
        attack=shot('-wake')
        a=shot('')
        if 10<=i<=14:
            # Real camera, no effect, no overlays. Read the right edge
            # of the attacker's face and the fist tip on the approach.
            face=unlit[347:381,800:916].min(2)>220
            face_edge=800+np.where(face)[1].max()
            knuckles=np.where(unlit[409,941:955].max(1)<27)[0]
            assert knuckles.size>=5, ('missed contact',i)
            tip=941+knuckles.max()
            assert tip-face_edge>=45, ('face occludes arm',i,face_edge,tip)
        if i<10 or i>=20:
            assert not ((strike-unlit).max(2)>65).any(), ('stray impact',i)
        wind=(attack-unlit).max(2)>65
        if not 8<=i<17:
            assert not wind.any(), ('stray wake',i)
            continue
        assert wind.any(), ('missing phase',i)
        size=sweep_size(attack,unlit)
        width,height,area=size
        if 10<=i<=14:
            # The reference covers the lower rim. Test the upper arm line,
            # multiple separated trails, and a blunt, closed front at fist height.
            arm=np.s_[398:414,858:924]
            ink=unlit[arm].max(2)<47
            assert ink.sum()>=85 and (ink & (attack[arm].max(2)<70)).sum()>.75*ink.sum(), ('arm masked',i)
            y,x=np.where(wind)
            left,span=x.min(),np.ptp(x)+1
            assert span>=180 and 6< span/(np.ptp(y)+1)<11, ('sweep aspect',i)
            assert wind[409:414,tip-5:tip+1].any(), ('detached',i)
            profile=wind[:,left:left+span]
            trail=profile[:,span//4:span//2]
            head=profile[:,span*8//10:span*9//10]
            assert np.median((np.diff(trail.astype('int8'),axis=0)>0).sum(0))>=2, ('solid bar',i)
            assert head.sum(0).mean()>2.5*trail.sum(0).mean(), ('weak front',i)
            center=round(np.where(head)[0].mean())
            end=profile[center-3:center+4,span*9//10:span*95//100]
            assert abs(center-410)<=12 and end.mean()>.90, ('hooked or off axis',i)
            assert not wind[365:395,840:893].any(), ('crossed chin',i)
            if i>=12:
                assert width>=50 and height>=8 and area>=220 and span>=260, ('weak peak',i,size)
                assert sweep_size(a,unlit)[2]>=210, ('lost punch in composite',i)
            else:
                assert height>=5 and area>=60 and span<260, ('wrong onset',i,size)
            print('punch at 325px',i,size,'full span',span,'front center',center)
        if i>=15:
            assert area<100, ('late punch',i,size)
        if i>11: continue
        hp=(a[35:50,735:840,2]>155).sum()
        field=(a[527:570,944:1040].min(2)>215).sum()
        # Check contact without letting the wind pass for the flash.
        sample=strike[400:420,939:959]
        gain=(sample-unlit[400:420,939:959]).max(2)
        core=((sample[:,:,2]>215)&(sample[:,:,1]>159)&(gain>65)).sum()
        assert (hp>900)==(i<10) and (field>100)==(i<10) and (core>60)==(i>=10), (i,hp,field,core)
    for suffix,log in zip(['','-clean','-wake','-impact'],logs,strict=True):
        report=(d/log).read_text()
        assert 'ERROR:' not in report
        for i in range(26):
            assert f'SHOT {i} NinjaPunch {i} ' in report
            pack((d/f'ninja-26-{i+1:02}{suffix}.png',root/'stage'/f'26-{i:02}{suffix}.webp'))
            if not suffix:
                name=f'body-{i:02}.png'
                shutil.copyfile(d/('ninja-'+name),root/name)
    shutil.copyfile(d/'ninja-26-11.png',root/'contact.png')
    pages()

if __name__=='__main__':
    build(Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3:])
