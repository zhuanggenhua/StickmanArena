"""Draw six complete impact cels from the DBFZ reference's compression/burst/breakup.

These contours adapt the white core and torn rays, not Yamcha's super damage,
camera zoom, yellow palette, electric arcs or repeated hits.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

HERE=Path(__file__).resolve().parent
S=4

# Each cel has its own asymmetric silhouette. The first two compress along
# the incoming axis; the following cels open and then split into pieces.
SHAPES=[
    [[(51,128),(96,116),(104,101),(117,113),(133,100),(141,118),(165,114),(150,127),(185,137),(151,140),(158,155),(139,146),(131,164),(121,145),(103,154),(105,139),(78,143),(96,132)]],
    [[(32,124),(91,108),(76,80),(111,103),(121,55),(137,104),(173,77),(152,112),(219,105),(170,129),(207,153),(158,145),(179,191),(143,159),(131,209),(117,163),(82,183),(101,146),(48,152),(94,130)]],
    [[(37,95),(99,105),(95,49),(121,93),(147,36),(144,101),(201,71),(166,116),(228,130),(170,139),(210,177),(154,155),(157,220),(132,169),(95,201),(110,151),(45,174),(92,136),(26,130),(91,121)]],
    [[(31,84),(87,105),(110,123),(78,115)],[(123,39),(137,84),(131,114),(123,80)],[(198,57),(180,100),(153,119),(169,86)],[(229,137),(185,145),(155,137),(190,132)],[(188,205),(155,181),(139,150),(164,170)],[(74,215),(98,174),(119,151),(108,188)],[(26,156),(74,142),(105,138),(74,155)]],
    [[(17,74),(61,90),(82,106),(51,94)],[(120,21),(131,58),(127,80),(121,56)],[(212,40),(196,76),(180,90),(190,68)],[(245,146),(213,152),(191,148),(218,145)],[(206,225),(179,208),(165,188),(189,206)],[(58,238),(72,211),(89,193),(76,220)]],
    [[(12,63),(35,70),(51,80),(30,74)],[(225,26),(215,47),(206,55),(214,38)],[(226,242),(208,233),(197,220),(216,232)],[(43,248),(52,232),(63,220),(54,239)]],
]

def polygon(draw,points,color):
    draw.polygon([(round(x*S),round(y*S)) for x,y in points],fill=color)

def main():
    folder=HERE/"art"
    for index,parts in enumerate(SHAPES):
        light=Image.new("RGBA",(256*S,256*S))
        d=ImageDraw.Draw(light)
        for points in parts:
            polygon(d,points,"#3bc8ff")
            # A coloured outline follows each shard, rather than a second body.
            cx=sum(x for x,y in points)/len(points)
            cy=sum(y for x,y in points)/len(points)
            inset=[(cx+(x-cx)*.83,cy+(y-cy)*.83) for x,y in points]
            polygon(d,inset,"#efffff")
        glow=light.filter(ImageFilter.GaussianBlur(4*S))
        glow.putalpha(glow.getchannel("A").point(lambda a:round(a*.34)))
        glow.alpha_composite(light)
        glow.resize((256,256),Image.Resampling.LANCZOS).save(folder/f"ki-impact-{index:02}.webp",lossless=True,exact=True)

if __name__=="__main__":
    main()
