"""Single close thrust, mirrored Sons of Sparta 29.900–30.333 (exclusive).
Manual crop-space landmarks: head, shoulder, hip, rear elbow/grip, lead
elbow/grip, rear knee/ankle, lead knee/ankle, butt/tip, shield centre.
Grip under the streak and far elbow behind the body are estimates.
"""
MARKS = [
 [220,134,195,143,181,199,162,145,172,166,204,159,224,170,152,225,134,256,216,223,207,257,76,156,294,176,176,159],
 [233,135,209,145,202,200,178,146,187,168,218,160,240,173,181,228,161,257,230,225,211,257,94,162,312,177,192,160],
 [196,136,175,146,187,198,148,148,144,169,194,158,208,171,175,226,166,258,236,220,235,258,76,167,293,173,181,162],
 [196,136,175,146,187,198,148,148,144,169,194,158,208,171,175,226,166,258,236,220,235,258,76,167,293,173,181,162],
 [196,136,175,146,187,198,148,148,144,169,194,158,208,171,175,226,166,258,236,220,235,258,76,167,293,173,181,162],
 [234,138,210,149,204,205,187,150,214,168,239,166,262,168,185,229,169,258,257,221,236,258,150,169,368,166,191,166],
 [268,143,246,151,223,207,255,157,280,161,262,167,318,160,185,231,166,258,268,224,233,258,214,167,432,157,219,166],
 [268,144,246,151,220,206,269,158,299,158,276,166,337,158,184,231,160,258,263,224,225,258,230,161,448,156,218,167],
 [264,147,243,155,219,207,265,160,294,164,272,172,333,165,184,231,160,258,260,225,225,258,226,163,444,166,216,170],
 [234,141,211,151,207,204,207,163,240,170,244,178,281,170,181,231,160,258,249,226,226,258,171,170,389,169,196,170],
 [201,136,181,147,185,202,158,155,179,170,202,163,213,170,163,229,145,257,233,222,236,258,82,170,300,171,171,163],
 [193,137,173,147,184,200,140,156,145,170,193,163,202,171,165,227,159,257,229,223,246,258,41,170,252,171,165,165],
 [207,140,187,149,197,200,152,157,157,172,202,165,215,173,177,228,171,257,244,223,263,258,51,174,264,173,180,166]]
GROUPS=[[0,1,2],[1,3,4],[1,5,6],[2,7,8],[2,9,10],[11,12]]

# This attack is stationary between the arena approach and retreat. The
# source camera, target spacing and combo follow-through are not root keys.
def pose_marks(i, source):
    # Independent weight transfer on 28's support base, in tracing pixels.
    # Rebase all upper landmarks together, including both shaft anchors.
    hip = 188 + [1, 1, -10, -10, -10, 8, 22, 24, 23, 10, -4, -10, -10][i]
    pose = list(source)
    for k in range(0, len(pose), 2):
        pose[k] = hip + source[k] - source[4]
        pose[k+1] = 258 + source[k+1] - source[21]
    # Grounded contacts; preserve the flexion of both knees through the lunge.
    for knee, foot, anchor in [(14,16,149),(18,20,238)]:
        bend = source[knee] - source[foot]
        pose[knee] = anchor + round(.55*bend + .45*(pose[knee]-anchor))
        # The stock greave and foot rotate with the shin. Avoid folding
        # that unit underneath the knee on the farthest extension.
        if foot == 20:
            pose[knee] = min(anchor+13,max(anchor-7,pose[knee]))
        pose[foot:foot+2] = [anchor,258]
    return pose


def export():
    import math, json
    from export_charge import load, bake, OUT
    # Reproject onto 28. Far arm holds the forward grip. Near hand drives the thrust.
    import numpy as np
    from projected_chain import bind_xy,hinge
    bind=bind_xy(load("spartan"))
    keys=[]
    for i,source in enumerate(MARKS):
        m=pose_marks(i,source)
        x=(m[4]-188)*1.1
        y=(m[5]-265)*1.12
        lean=[18,17,1,1,1,20,32,34,34,22,9,5,6][i]
        rear=(m[8]-188)*1.08
        level=(m[9]-265)*1.12
        # Large round face needs chest-level clearance along the shaft.
        if 6 <= i <= 8:
            level += 14
        front=(m[12]-188)*1.08
        angle=math.degrees(math.atan2(m[25]-m[23],m[24]-m[22]))
        legs=[]
        for j in [14,18]:
            legs.extend([(m[j]-188)*1.13,(m[j+1]-265)*1.12,(m[j+2]-188)*1.13,-10])
        # Preserve the 28 shin+foot unit. Plant the toe below its knee.
        legs[3]=-13
        legs[7]=-10
        lead_y=level+math.tan(math.radians(angle))*(front-rear)
        arms=[(m[10]-188)*1.08,(m[11]-265)*1.12+13,front,lead_y,
              (m[6]-188)*1.08,(m[7]-265)*1.12,rear,level]
        if 6 <= i <= 8:
            arms[4:6]=[rear-29,level-11]
            arms[1]=level+16
        # Retain the actual stab trajectory. Slide grips along the same line
        # only when the forward hand would pull the arm past full extension.
        origin=np.array([x,y])
        axis=np.array([math.cos(math.radians(angle)),math.sin(math.radians(angle))])
        c,s=math.cos(math.radians(lean)),math.sin(math.radians(lean))
        turn=np.array([[c,-s],[s,c]])
        for j,node in enumerate((37,42)):
            h=origin+bind[node]-bind[4]
            leg=slice(j*4,j*4+2)
            legs[leg]=hinge(h,legs[j*4+2:j*4+4],legs[leg],[(34,44),(34,54)] if j==0 else [(39,60),(46,54)],-1)
        legs[4]=min(legs[6]+12, legs[4])
        shoulder=[origin+turn@(bind[n]-bind[4]) for n in (25,31)]
        forward=np.array(arms[2:4])
        v=forward-shoulder[0]
        along=v@axis
        reach=np.sqrt(max(0.,73**2-(v@v-along**2)))
        forward-=axis*max(0.,along-reach)
        back=np.array([rear,level])
        back-=axis*max(0.,48-(forward-back)@axis)
        for j,hand in enumerate((forward,back)):
            elbow=hinge(shoulder[j],hand,arms[4*j:4*j+2],
                        [(37,43),(31,48)] if j==0 else [(26,39),(28,43)],1)
            arms[4*j:4*j+4]=[*elbow,*hand]
        keys.append((2*i,[x,y,lean,*legs,*arms,rear-48*math.cos(math.radians(angle)),level-48*math.sin(math.radians(angle)),angle,1.0]))
    keys.append((26,keys[-1][1]))
    path=OUT/'spartan_thrust.json'
    bake("spartan",load("spartan"),keys,"Sons of Sparta TgkxVAIAEcw #897-909 30fps mirrored",loop=True,candidate=path,running=True,thrust=True)
    clip=json.loads(path.read_text())
    clip["loop"]=False
    path.write_text(json.dumps(clip,separators=(",",":")))
if __name__=="__main__":
    export()
