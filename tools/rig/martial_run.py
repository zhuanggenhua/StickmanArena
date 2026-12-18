"""05_03 ground dash. Two ticks of preparation, then hold until interrupted."""
import json,base64
import numpy as np
from export_charge import bake, load, OUT

START = [-13,-78,48, 9,-41,-43,-45, 21,-31,-32,-20,
         3,-148,-25,-116, 42,-83,59,-72, -37,109,129]
DASH = [0,-60,65, -56,-59,-102,-28, 26,-22,-18,-30,
        20,-124,30,-151, 53,-42,86,-40, -51,140,151]

def export():
    path = OUT/'martial_run.json'
    bake('martial',load('martial'),[(0,START),(2,DASH),(3,DASH)],
         'Extreme Butoden; Mikel8888 AIR 100,0 x2 / 100,1 hold',
         loop=True,candidate=path,running=True)
    data=json.loads(path.read_text('utf8'))
    data['loop']=False
    # The two held sprites have no secondary sleeve motion.
    data.pop('cloth_delta')
    raw=np.frombuffer(base64.b64decode(data['frames']),'<f4').reshape(3,-1,6)
    sequence=list(raw[:2])
    for dy in (0,-1,-2,-3,-4,-3,-2,-1):
        frame=raw[2].copy()
        frame[:,5]+=dy
        sequence.extend([frame]*5)
    data['frames']=base64.b64encode(np.stack(sequence).tobytes()).decode()
    data['orders']=data['orders'][:2]+[data['orders'][2]]*40
    data['seconds']=len(sequence)/60.
    data['folded_gi']=True
    path.write_text(json.dumps(data,separators=(',',':')),'utf8')

if __name__=='__main__':
    export()
