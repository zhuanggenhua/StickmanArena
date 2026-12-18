"""28 costume. Independent pose targets from 1016_role, 24 Hz exposures.
Each row: frame, pelvis, torso pitch, knees, left elbow/shield, right elbow/grip, shaft.
Coordinates share the ground plane. The shield replaces the support hand contact.
"""
EXPOSURES = [
 (0,   0,-64, 8, -47,-42, 44,-41, 31,-110, 65,-122, -29,-134, -34,-95, 17),
 (5,  -3,-60, 7, -48,-41, 43,-40, 29,-106, 63,-119, -32,-131, -36,-92, 15),
 (8,  -6,-57, 6, -50,-40, 41,-39, 26,-104, 60,-117, -35,-129, -39,-89, 13),
 (12, -9,-54, 5, -52,-39, 39,-38, 23,-102, 57,-115, -38,-127, -42,-87, 11),
 (17, -5,-58, 6, -50,-40, 41,-39, 26,-104, 60,-117, -36,-129, -40,-89, 13),
 (20, -1,-62, 8, -48,-41, 43,-40, 30,-108, 64,-120, -31,-132, -36,-93, 15),
]
def target(row):
    t,x,y,pitch,k,l,m,n,*arms,angle=row
    return [x,y,pitch,k,l,-42,-9,m+5,n-4,71,-11,*arms,*arms[-2:],angle,1.]
