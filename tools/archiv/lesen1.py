from sql import *
import time
t=time.time()
page={};kat={}
# page_id, ns, title, is_redirect, is_new, random, touched, links_updated, latest, len
for i,ns,ti,red,l in zeilen('page',rb"\((\d+),(\d+),"+S+rb",(\d),\d,[\d.e-]+,'\d+',(?:'\d+'|NULL),\d+,(\d+),"):
    if ns==b'0' and red==b'0': page[int(i)]=(ent(ti),int(l))
    elif ns==b'14': kat[int(i)]=ent(ti)
print(len(page),len(kat),time.time()-t)
pickle.dump((page,kat),open('page.pkl','wb'),4)
