"""05_03 martial first light, Mikel8888 State 200 / AIR 200. Coordinates on 200x138 at (84,124)."""
import base64, json
import numpy as np
from export_charge import OUT, bake, load
TRACE = [
[[108,54],[99,59],[81,79],[90,60],[78,72],[100,84],[103,54],[105,42],[93,37],[58,103],[41,115],[34,128],[117,81],[116,114],[130,121]],
[[115,50],[107,56],[84,79],[102,73],[95,84],[117,94],[104,49],[93,44],[84,34],[69,109],[44,115],[32,127],[119,83],[118,115],[131,121]],
[[115,56],[106,63],[90,87],[98,51],[89,61],[77,53],[118,71],[134,77],[144,66],[51,103],[40,117],[29,128],[124,79],[122,118],[135,124]],
[[110,33],[107,44],[100,81],[98,48],[92,65],[77,59],[123,42],[145,35],[165,19],[53,99],[39,117],[27,128],[129,85],[121,119],[135,124]],
[[111,37],[108,46],[100,82],[98,50],[94,64],[76,54],[124,41],[143,44],[163,31],[55,101],[42,117],[30,128],[130,85],[125,118],[138,124]],
[[107,40],[105,47],[101,83],[89,45],[80,54],[61,50],[121,44],[134,56],[150,41],[55,102],[41,117],[30,128],[129,85],[123,118],[137,124]]]
GROUPS=[[0,1,2],[1,3,4,5],[1,6,7,8],[2,9,10,11],[2,12,13,14]]
# Original bind: 7 and 10 are the retracted arm on contact, 16 and 19 strike.
HOLD=[2,3,3,3,5,7]
KEYS=[
 [0,-72,27,-42,-37,-70,-14, 53,-58,68,-10, -13,-111,30,-85, 55,-157,21,-176,-16, 25,0],
 [1,-71,34,-27,-27,-68,-14, 55,-57,68,-10, 3,-103,46,-78, 41,-163,9,-180,-19,25,0],
 [6,-63,27,-51,-37,-75,-12, 63,-58,70,-10, -19,-124,-43,-147, 80,-104,95,-130,-19,25,0],
 [8,-75,10,-48,-42,-75,-12, 62,-65,70,-10, -24,-112,-53,-125, 75,-158,113,-183,-6,25,0],
 [8,-75,10,-48,-42,-75,-12, 62,-65,70,-10, -23,-110,-54,-131, 75,-147,109,-169,-6,25,0],
 [7,-74,5,-48,-42,-75,-12, 62,-65,70,-10, -39,-121,-69,-134, 65,-126,93,-152,-3,25,0]]
def export():
    dest=OUT/'martial_light.json'
    bake('martial',dict(load('martial'),seam_pin=.08,open_shoulders=True),[*enumerate(KEYS),(6,KEYS[-1])],
         'Mikel8888 Goku.air 200,69-74 / 60 Hz / contact +6',loop=True,running=False,candidate=dest)
    clip=json.loads(dest.read_text())
    m=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(6,136,6)
    assert np.allclose(m[2:,[134,135],4:],m[2,[134,135],4:])
    arm=m[3,19]
    clip['contact_reach']=float(arm[4]+2.24*arm[0])
    rig=load("martial")
    nodes={part["node"]:i for i,part in enumerate(rig["parts"])}
    for order in clip["orders"][:2]:
        order.remove(nodes[46])
        order.append(nodes[46])
    clip.pop('cloth_delta',None)
    for hit in [False,True]:
        holds=HOLD.copy()
        if hit: holds[3]+=6
        ids=np.repeat(np.arange(6),holds)
        data=dict(clip,loop=False,seconds=len(ids)/60,frames=base64.b64encode(m[ids].tobytes()).decode(),
                  orders=[clip['orders'][i] for i in ids],samples=ids.tolist())
        (dest if hit else OUT/'martial_light_miss.json').write_text(json.dumps(data,separators=(',',':')))
if __name__=='__main__': export()
