import json,re,time,urllib.parse,urllib.request
d=json.load(open('roh.json')); aus={}
def g(u):
    for n in range(4):
        try: return json.load(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Smartly/0.1 (private Lern-App)'}),timeout=20))
        except urllib.error.HTTPError as e:
            if e.code==404: return []
            time.sleep(5)
        except Exception: time.sleep(3)
    return []
n=lambda s:re.sub(r'\W','',re.sub(r'\(.*?\)','',s or '').lower())
for k,x in (d.items() if __name__=="__main__" else []):
    if x['art']!='serie': continue
    best=None
    for q in dict.fromkeys([re.sub(r'\s*\(.*?\)','',x.get('en') or k),re.sub(r'\s*\(.*?\)','',k)]):
        for r in g('https://api.tvmaze.com/search/shows?q='+urllib.parse.quote(q)):
            s=r['show']
            if not s.get('image'): continue
            j=int((s.get('premiered') or '0')[:4]); gj=x.get('jahr') or ''; dj=abs(j-int(gj)) if gj.isdigit() else 3
            p=(n(s['name'])==n(q))*10-min(dj,20)+s['weight']/50
            if n(s['name'])==n(q) and dj<=4 and (best is None or p>best[0]): best=(p,s)
        if best: break
        time.sleep(.5)
    if best: s=best[1]; aus[k]=dict(url=s['image']['original'],mittel=s['image']['medium'],name=s['name'],jahr=s.get('premiered'),seite=s['url'])
    time.sleep(.45)
if __name__=="__main__": json.dump(aus,open('tvm.json','w'),ensure_ascii=False,indent=0)
if __name__=="__main__": print(len(aus),'von',sum(x['art']=='serie' for x in d.values())); print([(k,d[k]['jahr'],d[k].get('en')) for k in d if d[k]['art']=='serie' and k not in aus])
