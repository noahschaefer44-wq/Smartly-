import json,re,collections,sys
B=[];ids={}
for f in ('1.txt','4.txt','2.txt','3.txt','5.txt'):
    for z in open(f):
        z=z.rstrip('\n')
        if z.startswith('## '): i,t=z[3:].split('|');K={'id':i,'titel':t,'themen':[]};B[-1]['kurse'].append(K)
        elif z.startswith('# '): i,t,s=z[2:].split('|');B.append({'id':i,'titel':t,'slimely':s,'kurse':[]})
        elif z:
            p=z.split('|')
            assert len(p)==10,(len(p),z[:60])
            i,t,ty,w,k,u,fr,r,a,b=p
            assert i not in ids,i
            T={'id':i,'titel':t,'typ':ty,'wiki':w,'kurz':k,'frage':fr,'antworten':[r,a,b]}
            if u:T['unbekannt']=u
            ids[i]=T;K['themen'].append(T)
S=[];deg=collections.Counter();seen=set()
for z in open('spruenge.txt'):
    a,b,s=z.rstrip('\n').split('|')
    if a not in ids or b not in ids: print('unbekannt',a,b);continue
    k=frozenset((a,b))
    if k in seen: print('doppelt',a,b);continue
    seen.add(k);S.append((a,b,s));deg[a]+=1;deg[b]+=1
print(len(B),'Bereiche',sum(len(b['kurse']) for b in B),'Kurse',len(ids),'Themen',len(S),'Spruenge')
print('Grad 0-1:',[i for i in ids if deg[i]<2])
print(collections.Counter(deg[i] for i in ids))
nb=collections.defaultdict(set)
for a,b,_ in S: nb[a].add(b);nb[b].add(a)
q=['a-klasse'];d={'a-klasse':0}
for x in q:
    for y in nb[x]:
        if y not in d:d[y]=d[x]+1;q.append(y)
print('unerreichbar',set(ids)-set(d),'max',max(d.values()),'mozart',d.get('mozart'))
print(collections.Counter(t['typ'] for t in ids.values()))
json.dump({'B':B,'S':S},open('alles.json','w'),ensure_ascii=False)
