"""AIR 100,0 / 100,1. Hand keyed, far shoulder and pelvis partly hidden."""
trace=[
[[400,275],[341,287],[265,363],[336,269],[288,235],[243,293],[367,318],[346,350],[364,368],[293,433],[173,443],[145,482],[329,459],[195,496],[150,536]],
[[491,342],[424,368],[351,405],[431,320],[376,294],[389,253],[471,405],[434,460],[496,470],[194,399],[106,456],[61,490],[408,483],[298,470],[253,498]]]
groups=[[0,1,2],[1,3,4,5],[1,6,7,8],[2,9,10,11],[2,12,13,14]]

if __name__=='__main__':
    import base64,json,sys,numpy as np
    from pathlib import Path
    d,g=map(Path,sys.argv[1:3])
    out=Path('outputs/gi-dash')
    r=json.loads((g/'assets/rigs/martial_run.json').read_text('utf8'))
    rig=[]
    for m in np.frombuffer(base64.b64decode(r['frames']),'<f4').reshape(42,136,6):
        def point(k,x=0,y=0):
            return ((m[k,4:]+x*m[k,:2]+y*m[k,2:4])*2.1+[640,540]).round(2).tolist()
        rig.append([point(30,.44,-.55),point(5),point(7),point(10),point(10,2.24),point(16),point(19),point(19,2.24),point(23),point(25),point(134),point(27),point(29),point(135)])
    for name in ['battle.png','n0.png']+[f'n{i}.png' for i in range(2,42,5)]:
        (out/name).write_bytes((d/name).read_bytes())
    (out/'run.json').write_text(json.dumps(dict(trace=trace,groups=groups,rig=rig)))
