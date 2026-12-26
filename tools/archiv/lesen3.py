from sql import *
page,kat=pickle.load(open('page.pkl','rb'))
lt={int(i):ent(t) for i,t in zeilen('linktarget',rb"\((\d+),14,"+S+rb"\)")}
print('ziel',len(lt))
unter=collections.defaultdict(list); drin=collections.defaultdict(list)
r=re.compile(rb"^\((\d+),.*,'(page|subcat|file)',\d+,(\d+)\)[,;]$",re.S)
with gzip.open('categorylinks.sql.gz','rb') as f:
    n=0
    for z in f:
        if z[:1]!=b'(':continue
        m=r.match(z.strip())
        if not m: n+=1;continue
        a,t,k=m.groups();k=lt.get(int(k))
        if k is None: continue
        a=int(a)
        if t==b'subcat':
            if a in kat: unter[k].append(kat[a])
        elif t==b'page' and a in page: drin[k].append(a)
print(len(unter),len(drin),'verfehlt',n)
pickle.dump((dict(unter),dict(drin)),open('graph.pkl','wb'),4)
