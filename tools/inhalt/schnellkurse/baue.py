"""Baut Content/schnellkurse aus den Textdateien daneben. S Satz :: dahinter, W Wort|laut|Sprache|heißt, F Frage :: Antwort, P Patzer :: richtig"""
import glob,json,os,re,sys
H=os.path.dirname(os.path.abspath(__file__));O=H+'/../../../Content/schnellkurse/'
reg={z.split('\t')[0] for z in open(sys.argv[1]+'/register.tsv',encoding='utf8')}
for f in sorted(glob.glob(H+'/*.txt')):
    for blk in re.split(r'^# ',open(f,encoding='utf8').read(),flags=re.M)[1:]:
        z=blk.strip().split('\n');i,t,g,s,w,m=z[0].split('|')
        k=dict(id=i,titel=t,gruppe=g,slimely=s,worum=w,saetze=[],woerter=[],fragen=[],patzer=[],mehr=[x for x in m.split(',') if x in reg])
        for l in z[1:]:
            a,r=l[0],l[2:]
            if a=='W': p=r.split('|');assert len(p)==4,l;k['woerter'].append(dict(zip(('wort','laut','sprache','heisst'),p)))
            else: x,y=r.split(' :: ');k[dict(S='saetze',F='fragen',P='patzer')[a]].append(dict(satz=x,dahinter=y) if a=='S' else dict(frage=x,antwort=y))
        json.dump(k,open(O+i+'.json','w',encoding='utf8'),ensure_ascii=False,indent=1)
