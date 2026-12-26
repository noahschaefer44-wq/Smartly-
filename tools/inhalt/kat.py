import json,re,os,unicodedata
C='/home/claude/smartly-/Content/'
os.makedirs(C+'kataloge',exist_ok=True)
def slug(s):
    s=s.lower().translate(str.maketrans({'ä':'ae','ö':'oe','ü':'ue','ß':'ss'}));s=unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode()
    return re.sub(r'[^a-z0-9]+','-',s).strip('-') or 'x'
tot=0
for f in ('k1.txt','k2.txt','k3.txt','k4.txt'):
    for blk in open(f).read().split('\n@'):
        z=blk.lstrip('@').strip().split('\n');i,b,t,s=z[0].split('|');G=[];ids=set()
        for x in z[1:]:
            if not x.strip():continue
            if x[0]=='#':G.append(dict(titel=x[1:],eintraege=[]));continue
            a,u,te,p,w=x.split('|');e=slug(a)
            while e in ids:e+='-2'
            ids.add(e);d=dict(id=e,titel=a,unten=u,text=te,wiki=w)
            if p.strip():d['profi']=p
            G[-1]['eintraege'].append(d);tot+=1
        json.dump(dict(id=i,bereich=b,titel=t,slimely=s,gruppen=G),open(C+f'kataloge/{i}.json','w'),ensure_ascii=False,indent=1)
gl={}
for l in open('begriffe.txt'):
    k,r=l.rstrip('\n').split('|');gl[k]=[dict(titel=q.split(': ',1)[0],text=q.split(': ',1)[1]) for q in r.split(';')]
json.dump(gl,open(C+'fachbegriffe.json','w'),ensure_ascii=False,indent=1)
json.dump(dict(l.rstrip('\n').split('|',1) for l in open('profi.txt')),open(C+'profi.json','w'),ensure_ascii=False,indent=1)
print(tot,'Eintraege',sum(map(len,gl.values())),'Begriffe')
