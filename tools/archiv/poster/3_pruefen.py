import json,os,io,hashlib,time,urllib.request,sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw
d=json.load(open('roh2.json'));t=json.load(open('tvm2.json'));t.pop('Blood+',0)
RAUS={'Anime','Netflix','Sitcom','Telenovela','Seifenoper','Hentai','Mangaka','Spider-Man','Südkoreanischer Film','Marvel Cinematic Universe','Star Trek','Star Wars','Harry Potter (Filmreihe)','Sidekick','Tōhō','Bud Spencer','Steve McQueen (Schauspieler)','Kim Basinger','Peter Dinklage','Tom Hardy','Shelley Duvall','Andrzej Wajda','George Takei','Richard Griffiths','Nicholas Hoult','Montgomery Clift','Helen Hayes','Marisa Tomei','J. J. Abrams','George C. Scott','Alberto Sordi','Science-Fiction','Pornofilm','Universal Pictures','Filmbiografie','Abenteuerfilm'}
aus={}
for k,x in d.items():
    if k in RAUS: continue
    if k in t: aus[k]=t[k]['url']
    elif x.get('url') and '.svg' not in x['url'] and (x['art']!='spiel' or (not x['bild'] and not x['frei'])): aus[k]=x['url']
print(len(aus),'ohne:',[(k,x['art'],x['bild']) for k,x in d.items() if k not in aus and x['art']!='spiel'])
UA={'User-Agent':'Smartly/0.1 (private Lern-App; https://github.com/noahschaefer44-wq/Smartly-)'}
os.makedirs('img',exist_ok=True)
def h(kv):
    k,u=kv;z='img/'+hashlib.md5(u.encode()).hexdigest()
    if not os.path.exists(z):
        for n in range(4):
            try:
                b=urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=25).read();im=Image.open(io.BytesIO(b)).convert('RGB');s=im.size;im.thumbnail((200,300));im.save(z,'JPEG');open(z+'.t','w').write(f'{s[0]} {s[1]} {len(b)}');break
            except Exception as e: er=e;time.sleep(2+4*n)
        else: return k,str(er)
    time.sleep(0.3 if False else 0)
    return k,None
with ThreadPoolExecutor(1) as p: r=list(p.map(h,aus.items()))
f=[(k,e) for k,e in r if e];print('Fehler',len(f),f[:20])
json.dump(aus,open('poster.json','w'),ensure_ascii=False,indent=0)
