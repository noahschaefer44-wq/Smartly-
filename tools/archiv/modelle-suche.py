import json,subprocess,urllib.parse as u,re,time
Q='''VW Golf I|golf gti mk1|golf
VW Käfer|volkswagen beetle classic|beetle
VW T1|volkswagen t1 bus|t1,bus,samba
Porsche 911|porsche 911|911
Porsche 918 Spyder|porsche 918 spyder|918
Porsche Carrera GT|porsche carrera gt|carrera gt
BMW E30|bmw m3 e30|e30
BMW E46|bmw m3 e46|e46
BMW G80|bmw m4 g82|m4,m3
BMW i8|bmw i8|i8
BMW M1|bmw m1|m1
Audi R8|audi r8|r8
Audi quattro|audi quattro|quattro
Mercedes-Benz 300 SL|mercedes 300sl gullwing|300
Mercedes-Benz G-Klasse|mercedes g63 amg|g63,g 63,g-class
Mercedes-Benz C 197|mercedes sls amg|sls
Ferrari F40|ferrari f40|f40
Lamborghini Aventador|lamborghini aventador|aventador
Lamborghini Countach|lamborghini countach|countach
Bugatti Chiron|bugatti chiron|chiron
Koenigsegg Jesko|koenigsegg jesko|jesko
McLaren F1|mclaren f1 1993|f1
Ford Mustang|ford mustang 1965|mustang
Ford Modell T|ford model t|model t
Toyota Supra|toyota supra mk4|supra
Nissan Skyline GT-R|nissan skyline r34|r34
Mazda RX-7|mazda rx7 fd|rx
DeLorean DMC-12|delorean dmc-12|delorean,dmc
Tesla Model S|tesla model s|model s
Trabant 601|trabant 601|trabant
Leopard 2|leopard 2a6|leopard
Tiger|tiger tank panzer vi|tiger
T-34|t-34-85 tank|t-34,t34
M1 Abrams|m1a2 abrams|abrams
Puma|puma ifv|puma
Eurofighter Typhoon|eurofighter typhoon|eurofighter,typhoon
Lockheed Martin F-35|f-35 lightning|f-35,f35
Lockheed SR-71|sr-71 blackbird|sr-71,sr71
A-10|a-10 thunderbolt|a-10,a10
Supermarine Spitfire|supermarine spitfire|spitfire
Messerschmitt Bf 109|messerschmitt bf 109|109
Bismarck|bismarck battleship|bismarck
AK-47|ak-47|ak
HK MP5|hk mp5|mp5
Titanic|rms titanic|titanic
Concorde|concorde|concorde
Airbus A380|airbus a380|a380
Boeing 747|boeing 747|747
Saturn V|saturn v rocket|saturn
Space Shuttle|space shuttle|shuttle
Internationale Raumstation|international space station|station,iss
James-Webb|james webb space telescope|webb
Herz|human heart anatomy|heart
Gehirn|human brain|brain
Skelett|human skeleton|skeleton
Tyrannosaurus|tyrannosaurus rex|rex
Weißer Hai|great white shark|shark
Kolosseum|colosseum rome|colosseum
Eiffelturm|eiffel tower|eiffel
Erde|earth globe|earth
Mond|moon nasa|moon
Zelle|animal cell|cell
DNA|dna double helix|dna
Reaktor|nuclear reactor|reactor
Triebwerk|jet engine turbofan|engine
Turbolader|turbocharger|turbo'''.split('\n')
A={}
for z in Q:
    t,q,m=z.split('|');W=m.split(',');R=[]
    for s in ('&sort_by=-likeCount',''):
        r=subprocess.run(['curl','-s','-m','25','https://api.sketchfab.com/v3/search?type=models&downloadable=true&count=24'+s+'&q='+u.quote(q)],capture_output=True,text=True).stdout
        try: R+=json.loads(r).get('results',[])
        except Exception: time.sleep(3)
    s=set();K=[]
    for x in R:
        us=((x.get('archives') or {}).get('usdz') or {}).get('size') or 0
        l=(x.get('license') or {}).get('label') or ''
        if x['uid'] in s or not any(w in x['name'].lower() for w in W) or not 0.3e6<us<16e6 or not 4000<x['faceCount']<600000 or 'NoDer' in l or not l: continue
        s.add(x['uid']);K.append(dict(uid=x['uid'],name=x['name'],mb=round(us/1e6,1),f=x['faceCount'],likes=x['likeCount'],lizenz=l,urheber=x['user']['displayName'],bild=min(x['thumbnails']['images'],key=lambda i:abs(i['width']-400))['url']))
    K.sort(key=lambda k:-k['likes']);A[t]=K[:5];print(t,len(K),flush=True)
json.dump(A,open('kandidaten.json','w'),ensure_ascii=False,indent=1)
for t,K in A.items():
    for k in K: subprocess.run(['curl','-s','-m','25','-o',f"th/{k['uid']}.jpg",k['bild']])
