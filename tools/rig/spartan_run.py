"""28: ground cycle from PS5 footage 3ae7c733df31e1d1d00882cb9a8af085.
Mirrored 60 Hz frames 5178..5207 inclusive. Keep source sprite exposures.
"""
import math
from export_charge import bake,load,OUT
# hips, lean, far and near leg joints, right elbow, grip, spear pitch
rows=[
 (0,-77,33, -4,-45,-43,-58, 41,-55,19,-10, -1,-124,1,-88,0),
 (3,-75,34, 37,-62,0,-38, 22,-48,-21,-13, -1,-119,0,-78,6),
 (5,-81,35, 41,-64,13,-32, -8,-51,-54,-21, 7,-124,8,-85,12),
 (7,-88,33, 46,-76,54,-31, -21,-54,-65,-28, 16,-138,17,-103,12),
 (10,-89,32, 40,-67,66,-16, -24,-54,-69,-48, 15,-142,18,-110,6),
 (13,-82,32, 42,-60,54,-10, -10,-49,-62,-45, 12,-136,13,-104,4),
 (16,-75,34, 42,-55,25,-10, 10,-46,-37,-55, 10,-121,10,-90,0),
 (18,-75,35, 25,-48,-14,-13, 41,-59,-2,-39, 5,-118,4,-85,7),
 (21,-81,34, -22,-52,-62,-21, 42,-65,15,-31, -1,-125,0,-90,12),
 (23,-88,33, -24,-53,-69,-33, 48,-76,56,-31, 0,-134,0,-102,11),
 (25,-89,32, -21,-54,-69,-47, 44,-67,69,-16, 2,-140,3,-111,6),
 (28,-82,32, -10,-49,-62,-45, 42,-60,56,-10, 1,-135,1,-102,3)]
def export():
    keys=[]
    for frame,y,lean,*joints in rows:
        legs=joints[:8]
        ex,ey,gx,gy,angle=joints[8:]
        rear=gx-5
        front=rear+64*math.cos(math.radians(angle))
        height=gy+64*math.sin(math.radians(angle))
        keys.append((frame,[0,y,lean,*legs,46,y-41,front,height,ex-9,ey,rear,gy,rear,gy,angle,1.]))
    keys.append((30,keys[0][1]))
    bake('spartan', load('spartan'),keys,'PS5 3ae7c733df31e1d1d00882cb9a8af085 #5178-5207 60Hz mirrored',
         loop=True,candidate=OUT/'spartan_run.json',running=True)
if __name__=='__main__':
    export()
