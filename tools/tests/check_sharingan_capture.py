"""Check real copy-cast captures, including the prelude's health/event boundary."""
import json
from pathlib import Path
import sys
from check_bo_turn_render import face_fraction


def check(directory):
    for name in ('single','mirror','both','melee','clean'):
        folder=directory/'final'/name
        record=json.loads((folder/('single.json' if name=='clean' else name+'.json')).read_text('utf8'))
        assert len(record['frames'])==65 and abs(record['duration']-3.2)<.0001
        assert len(record['source_sha256'])==64 and len(record['bo_pose_sha256'])==64
        for index,frame in enumerate(record['frames']):
            assert abs(frame['time']-index/20)<.0001, (name,index,'nonuniform capture')
            assert (folder/frame['image']).is_file()
            if name=='clean': assert not frame['insert']
            elif .3 <= frame['time'] <= 1.85: assert frame['insert']
            for side in range(2):
                expected=record['before'][side]['hp']
                previous=expected
                for event in record['events']:
                    at=1.89+event.get('_ranged_contact',event.get('_melee_contact',.68))
                    current=event['after'][side]['hp']
                    if frame['time']+.0000001>=at: expected+=current-previous
                    previous=current
                assert frame['hp'][side]==expected,(name,frame['time'],side,frame['hp'][side],expected)
            for side,skill in enumerate(record['selected']):
                if skill=='121': assert frame['outfits'][side]=='ninja',(name,frame['time'],'Copied action changed the selected costume')
                if skill=='121' and name in ('single','mirror','clean') and index in (44,45):
                    appearance=frame['appearance'][side]
                    assert appearance['facing']=='back'
                    assert face_fraction(folder/frame['image'],appearance['head'])<.15, 'Rear cast still shows a frontal white face'
        log=(directory/'final'/(name+'.log')).read_text('utf8')
        assert 'SHARINGAN_NATIVE_OK' in log and 'SHARINGAN_REPEAT_SEEK_CANCEL_OK' in log
        assert 'ERROR:' not in log
        print('SHARINGAN_CAPTURE_OK',name,len(record['frames']))


if __name__=='__main__': check(Path(sys.argv[1]))
