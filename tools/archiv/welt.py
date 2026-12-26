import json,math
from shapely.geometry import shape,Polygon,MultiPolygon
A1,A2,A3,A4=1.340264,-0.081106,0.000893,0.003796;M=math.sqrt(3)/2
def ee(lon,lat):
    t=math.asin(M*math.sin(math.radians(lat)));t2=t*t;t6=t2**3
    return math.radians(lon)*math.cos(t)/(M*(A1+3*A2*t2+t6*(7*A3+9*A4*t2))),t*(A1+A2*t2+t6*(A3+A4*t2))
XM=ee(180,0)[0];YM=ee(0,90)[1];B=10000;H=round(B*YM/XM)
def p(lon,lat): x,y=ee(lon,lat);return (x/XM+1)/2*B,(1-y/YM)/2*H
d=json.load(open('ne50.json'));aus=[];n=0
for f in d['features']:
    q=f['properties']
    if q['ADM0_A3'] in('ATA',): continue
    g=shape(f['geometry']);ps=[g] if isinstance(g,Polygon) else list(g.geoms);ringe=[]
    for po in sorted(ps,key=lambda x:-x.area):
        for ring in [po.exterior,*po.interiors]:
            pr=Polygon([p(*c[:2]) for c in ring.coords])
            if pr.area<(6 if ringe else 0): continue
            s=pr.simplify(2.2).exterior.coords if pr.area>30 else pr.exterior.coords
            r=[v for x,y in list(s)[:-1] for v in (round(x),round(y))]
            if len(r)>=6: ringe.append(r);n+=len(r)//2
    lx,ly=p(q['LABEL_X'],q['LABEL_Y'])
    aus.append(dict(id=q['ADM0_A3'],name=q['NAME_DE'],ew=int(q['POP_EST']),kontinent=q['CONTINENT'],mitte=[round(lx),round(ly)],ringe=ringe))
json.dump(dict(breite=B,hoehe=H,laender=aus),open('/home/claude/smartly-/Content/welt.json','w'),ensure_ascii=False,separators=(',',':'))
print(len(aus),n,H)
