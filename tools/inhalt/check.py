import json,re,urllib.parse,os
D=json.load(open('alles.json'));n=0
for b in D['B']:
  for k in b['kurse']:
    for t in k['themen']:
      p='wiki/'+urllib.parse.quote(t['wiki'],safe='')+'.txt'
      if not os.path.exists(p):continue
      x=open(p).read()
      if len(x)<500: print('LEER',t['id'],t['wiki']);continue
      n+=1;y=re.sub(r'[.\s\u00a0]|&nbsp;','',x)
      f=[z for z in re.findall(r'\d[\d.,]*\d|\d{2,}',t['kurz']+' '+t.get('unbekannt','')) if z.replace('.','').strip(',') not in y]
      if f: print(t['id'],f)
print(n,'geprueft')
