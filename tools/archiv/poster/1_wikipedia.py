"""Sucht zu jedem Titel das Poster in der englischen Wikipedia und merkt sich nur die Adresse: poster.py titel.json poster.json
Die Bilder selbst sind geschützt. Sie kommen nie ins Projekt, die App lädt sie beim Ansehen."""
import json,sys,time,urllib.parse,urllib.request,urllib.error
UA={'User-Agent':'Smartly/0.1 (private Lern-App; https://github.com/noahschaefer44-wq/Smartly-)'}
def api(wirt,**p):
    p.update(format='json',formatversion=2,redirects=1,action='query',maxlag=5)
    for n in range(7):
        try:
            r=json.load(urllib.request.urlopen(urllib.request.Request(f'https://{wirt}/w/api.php?'+urllib.parse.urlencode(p),headers=UA),timeout=40))
            if 'error' not in r: time.sleep(1); return r
            print(r['error'].get('code'),file=sys.stderr)
        except Exception as e: print(wirt,e,file=sys.stderr)
        time.sleep(4*2**n)
    sys.exit('Wikipedia antwortet nicht')
def zurueck(q):
    # Umleitungen und Schreibweisen zurück auf den gefragten Titel
    m={}
    for k in('normalized','redirects'):
        for x in q.get(k,[]): m[x['from']]=x['to']
    def f(t):
        for _ in range(4): t=m.get(t,t)
        return t
    return f
T=json.load(open(sys.argv[1])); namen=list(T); en={}; aus={}
for i in range(0,len(namen),50):
    g=namen[i:i+50]; q=api('de.wikipedia.org',titles='|'.join(g),prop='langlinks|pageprops',lllang='en',lllimit=500,ppprop='wikibase_item')['query']; f=zurueck(q)
    s={p['title']:p for p in q['pages']}
    for t in g:
        p=s.get(f(t),{})
        if p.get('langlinks'): en[t]=p['langlinks'][0]['title'].split('#')[0]
        T[t]['wd']=p.get('pageprops',{}).get('wikibase_item')
# Hier führt die deutsche Wikipedia nicht direkt zum Film
en.update({'Sieben (1995)':'Seven (1995 film)','Gladiator (2000)':'Gladiator (2000 film)','The Wolf of Wall Street':'The Wolf of Wall Street (2013 film)','Parasite (2019)':'Parasite (2019 film)','Burning (2018)':'Burning (2018 film)','City of God':'City of God (2002 film)','Der Rausch (2020)':'Another Round (film)','Whiplash (Film)':'Whiplash (2014 film)','Akira (Film)':'Akira (1988 film)','Hass (1995)':'La Haine','No Country for Old Men (Film)':'No Country for Old Men','Gone Girl – Das perfekte Opfer':'Gone Girl (film)','Vergiss mein nicht! (2004)':'Eternal Sunshine of the Spotless Mind','Her (Film)':'Her (2013 film)','Get Out (Film)':'Get Out'})
w=sorted(set(en.values())); bild={}
for i in range(0,len(w),50):
    q=api('en.wikipedia.org',titles='|'.join(w[i:i+50]),prop='pageimages',piprop='original|thumbnail|name',pithumbsize=500,pilicense='any',pilimit=50)['query']; f=zurueck(q)
    s={p['title']:p for p in q['pages']}
    for t in w[i:i+50]:
        p=s.get(f(t),{})
        o=p.get('original')
        if o: bild[t]=dict(url=(o if o['width']<=600 and not o['source'].endswith('.svg') else p['thumbnail'])['source'].split('?')[0],b=o['width'],h=o['height'],frei='/commons/' in o['source'])
for t in namen: aus[t]=dict(T[t],en=en.get(t),**(bild.get(en.get(t)) or {}))
json.dump(aus,open(sys.argv[2],'w'),ensure_ascii=False,indent=0)
print(len(namen),'Titel,',len(en),'englisch,',sum('url' in v for v in aus.values()),'Bilder')
