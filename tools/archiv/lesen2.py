from sql import *
import array,time
page,kat=pickle.load(open('page.pkl','rb'))
sp=collections.Counter(); en=set(); 
for a,l in zeilen('langlinks',rb"\((\d+),'([^']*)'"):
    sp[int(a)]+=1
print('sprachen',len(sp))
geo={}
for p,pr,la,lo,dim,ty,na,co,re_ in zeilen('geo_tags',rb"\(\d+,(\d+),'earth',(\d),(-?[\d.]+),(-?[\d.]+),(\w+),(?:'([^']*)'|NULL),(?:"+S+rb"|NULL),(?:'([^']*)'|NULL),(?:'([^']*)'|NULL)"):
    p=int(p)
    if p not in geo or pr==b'1': geo[p]=(float(la),float(lo),co.decode(),re_.decode(),ty.decode())
print('geo',len(geo))
pickle.dump((sp,geo),open('sp.pkl','wb'),4)
