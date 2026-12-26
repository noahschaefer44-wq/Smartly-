import json,math
from shapely.geometry import shape,Polygon
d1=json.load(open('/tmp/geo/nuts1.json'))['features'];d2=json.load(open('/tmp/geo/nuts2.json'))['features']
def m(lon,lat): return math.radians(lon),math.log(math.tan(math.pi/4+math.radians(lat)/2))
L=[f for f in d1 if f['properties']['CNTR_CODE']=='DE'];R=[f for f in d2 if f['properties']['CNTR_CODE']=='DE' and f['properties']['NUTS_ID'][:3] in('DE1','DE2','DE7','DEA')]
b=[shape(f['geometry']).bounds for f in L];x0,y0=m(min(v[0] for v in b),min(v[1] for v in b));x1,y1=m(max(v[2] for v in b),max(v[3] for v in b))
B=2000;H=round(B*(y1-y0)/(x1-x0))
def p(lon,lat): x,y=m(lon,lat);return (x-x0)/(x1-x0)*B,(y1-y)/(y1-y0)*H
reg=[l.split('\t')[0] for l in open('/home/claude/wissen/Wissen/register.tsv')];S=set(reg)
W={'Schwaben':'Regierungsbezirk Schwaben','Oberbayern':'Oberbayern'}
def mach(fs):
    aus=[]
    for f in fs:
        n=f['properties']['NAME_LATN'];g=shape(f['geometry']);ps=[g] if isinstance(g,Polygon) else list(g.geoms);r=[]
        for q in sorted(ps,key=lambda z:-z.area):
            for ring in [q.exterior,*q.interiors]:
                z=Polygon([p(*c[:2]) for c in ring.coords])
                if z.area<25 and r: continue
                k=[v for x,y in list(z.simplify(1.6).exterior.coords)[:-1] for v in (round(x),round(y))]
                if len(k)>=6:r.append(k)
        mi=max(ps,key=lambda z:z.area).representative_point() if n!='Brandenburg' else None
        mx,my=p(mi.x,mi.y) if mi else p(13.5,52.05)
        t=next((c for c in (n,'Regierungsbezirk '+n,n+' (Bayern)',n+' (Land)',n+' (Regierungsbezirk)','Freie Hansestadt '+n) if c in S and not(n in('Schwaben','Freiburg','Karlsruhe','Stuttgart','Tübingen','Düsseldorf','Köln','Münster','Kassel','Darmstadt','Gießen','Detmold','Arnsberg') and c==n)),n)
        aus.append(dict(id=f['properties']['NUTS_ID'],name=n,ew=0,kontinent=t,mitte=[round(mx),round(my)],ringe=r))
    return dict(breite=B,hoehe=H,laender=aus)
o=dict(laender=mach(L),bezirke=mach(R));json.dump(o,open('/home/claude/smartly-/Content/deutschland.json','w'),ensure_ascii=False,separators=(',',':'))
print(H,[(l['name'],l['kontinent'],l['kontinent'] in S) for k in o.values() for l in k['laender']]);print([t for t in reg if t.startswith('Regierungsbezirk')][:60])
A1,A2,A3,A4=1.340264,-0.081106,0.000893,0.003796;MM=math.sqrt(3)/2
def ee(lon,lat):
    t=math.asin(MM*math.sin(math.radians(lat)));t2=t*t;t6=t2**3
    return math.radians(lon)*math.cos(t)/(MM*(A1+3*A2*t2+t6*(7*A3+9*A4*t2))),t*(A1+A2*t2+t6*(A3+A4*t2))
XM=ee(180,0)[0];YM=ee(0,90)[1];HW=round(10000*YM/XM)
def w(lon,lat): x,y=ee(lon,lat);return (x/XM+1)/2*10000*20,(1-y/YM)/2*HW*20
u=[]
for f in L:
    g=shape(f['geometry'])
    for q in ([g] if isinstance(g,Polygon) else g.geoms):
        z=Polygon([w(*c[:2]) for c in q.exterior.coords])
        if z.area>60: u.append([v for x,y in list(z.simplify(3).exterior.coords)[:-1] for v in (round(x),round(y))])
o['umriss']=u;json.dump(o,open('/home/claude/smartly-/Content/deutschland.json','w'),ensure_ascii=False,separators=(',',':'));print(len(u),sum(map(len,u))//2)
