# One shared plan for geometry, route validation and the interactive overlay.
points={"start":[-21,-1.2,["climb","sand"],"起点","断剑峡","先看过谷的巨剑。上坡可绕去商队，下坡能直接挑战一位舞装。",{"climb":[[-19,0.1],[-18.6,2],[-18,3.8]],"sand":[[-18.1,-1.9],[-16.8,-3.6]]}],
        "climb":[-16.3,4.55,["booth","guard"],"遭遇","残墙","一位落败的人形指了指高处的棚子。可以上去交易，也能顺着残墙直接向右。",{"booth":[[-14.7,5.45],[-13.3,7.45]],"guard":[[-12.8,3.85],[-10.7,3.05]]}],
        "sand":[-15,-4.85,["duel"],"杂兵","砾石坡","拾荒的杂兵独占下坡。前面那一片旧战场还插着一面红旗。",{"duel":[[-11.7,-5.1],[-10.4,-6.5]]}],
        "booth":[-10.4,7.7,["guard"],"商人","山巅市集","不愿上场的人形搭起了布棚。想和他交易，得赶在下坡前。",{"guard":[[-8.65,7.12],[-7.84,5.5]]}],
        "guard":[-7.15,3.26,["hilt"],"杂兵","关隘","越过守卫就能踩上断剑。这里也能望见谷底的旧战场。",{"hilt":[[-4.9,3.1],[-4,1.75]]}],
        "duel":[-8,-6.76,["hilt"],"舞装","弃甲场","一位舞装在这里等着挑战者。胜出就能直接登上剑脊。",{"hilt":[[-5.7,-6.1],[-4.28,-4.35],[-3.72,-1.64]]}],
        "hilt":[-2.25,0.68,["post"],"遭遇","剑镡","所有路都要借这把巨剑过谷。一名守桥人递给你上一位英雄的信。",{"post":[[3.6,0.68],[8.1,0.68]]}],
        "post":[11.7,0.68,["oath","end"],"杂兵","东岸","可以去碑林赴一次未知的约定，也可以沿着前面的石路直接走向守关舞装。",{"oath":[[12.45,3.25],[13.7,4.9]],"end":[[13.05,-1.18],[15.8,-2.44],[18.1,-2.28]]}],
        "oath":[15.6,5.2,["end"],"遭遇","无名碑","一块空白的碑刻。停下来的人会遇到什么，只有走近才知道。",{"end":[[17.9,4.6],[19.1,2.4]]}],
        "end":[20,-0.6,[],"守关舞装","英雄像下","两岸的路都走过了。赢下这场演出，才有资格走向下一幕。",{}]}
# Ease sharp turns without moving endpoints. Both the render and web markers
# read the resulting polyline, including the region checker.
for point in points.values():
    for destination, line in point[6].items():
        path=[point[:2]]+line+[points[destination][:2]]
        point[6][destination]=[[.75*a+.25*b for a,b in zip(p,q)] for i,p in enumerate(path[1:-1],1) for q in (path[i-1],path[i+1])]
def edges():
    for a,(x,y,children,*_) in points.items():
        for b in children:
            yield a,b,[(x,y)]+points[a][6][b]+[points[b][:2]]

if __name__=='__main__':
    from pathlib import Path
    import sys
    sys.path.insert(0,str(Path.home()/'.codex/skills/game-scene-building/scripts'))
    from region_check import Region, Link
    from shapely.geometry import box
    rift=box(0,-17,9,17)
    r=Region(box(-27,-17,27,17),rift)
    deck=r.bridge('Blade',box(-1,-.58,10,1.94))
    roads=[Link(a+' to '+b,q,1.68,'walk') for a,b,q in edges()]
    net=r.network('walk',roads,seeds=[tuple(points['start'][:2])],spans=[deck],ends=[tuple(v[:2]) for v in points.values()])
    for k,p in points.items():r.need(net.connects(tuple(p[:2])), 'unreachable',k)
    r.require()
    print('Reachable',len(points),'nodes',len(roads),'links')
