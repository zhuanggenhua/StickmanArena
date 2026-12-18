"""05_03 side projection of the ground stride, mirrored from rear three-quarter."""
from export_charge import bake, load, OUT

# Each pair is a knee and ankle relative to the ground, followed by sole pitch.
# 30 Hz source. Front support twice per stride, recovery via a lifted heel.
stride = [
 (34,-58,22,-10,0), (25,-55,5,-10,0), (16,-54,-12,-14,15),
 (4,-55,-30,-19,49), (-12,-60,-47,-21,68), (-18,-61,-64,-42,85),
 (-12,-60,-60,-76,103), (-2,-57,-47,-89,112), (15,-57,-34,-77,104),
 (30,-65,-21,-53,86), (40,-78,1,-42,58), (47,-84,29,-35,27),
 (44,-76,43,-23,7)
]
def export():
    keys=[]
    for i in range(13):
        k,l=stride[i],stride[(i+7)%13]
        y=[-82,-80,-82,-87,-93,-98,-96,-90,-82,-81,-86,-93,-96][i]
        lean=[46,46,45,44,43,43,44,45,46,46,45,44,45][i]
        s=[0,2,4,6,6,5,3,0,-3,-5,-6,-5,-3][i]
        keys.append((2*i,[0,y,lean,*k[:4],*l[:4],
            6,y-60+s*.6,-34,y-53+s*.7, 21,y-34-s*.45, -26,y-25-s*.6,
            9-lean,k[4],l[4]]))
    keys.append((26,keys[0][1]))
    bake('ninja',load('martial'),keys,
         '7965d9a9f5201297ea3d60221b37dc67 #3504-3516 @30Hz / side adaptation',
         loop=True, candidate=OUT/'ninja_run.json',running=True)

if __name__=='__main__':
    export()
