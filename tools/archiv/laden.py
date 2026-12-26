import threading,queue,urllib.request,os,sys,time
N='zim/wikipedia/wikipedia_de_all_maxi_2026-12.zim';G=50179759187;C=64<<20
M=['https://mirror.accum.se/mirror/kiwix.org/','https://ftp.fau.de/kiwix/','https://mirrors.dotsrc.org/kiwix/','https://www.mirrorservice.org/sites/download.kiwix.org/','https://mirror.accum.se/mirror/kiwix.org/','https://ftp.fau.de/kiwix/','https://mirrors.dotsrc.org/kiwix/','https://www.mirrorservice.org/sites/download.kiwix.org/','https://ftp.nluug.nl/pub/kiwix/']
f=os.open('de.zim',os.O_RDWR|os.O_CREAT);os.ftruncate(f,G)
fert=set(map(int,open('fertig.txt').read().split())) if os.path.exists('fertig.txt') else set()
q=queue.Queue();[q.put(i) for i in range((G+C-1)//C) if i not in fert];L=threading.Lock();log=open('fertig.txt','a')
def w(m):
    err=0
    while err<8:
        try:i=q.get_nowait()
        except queue.Empty:return
        a=i*C;b=min(G,a+C)-1
        try:
            r=urllib.request.urlopen(urllib.request.Request(m+N,headers={'Range':f'bytes={a}-{b}'}),timeout=60);p=a
            assert r.status==206
            while True:
                d=r.read(1<<20)
                if not d:break
                os.pwrite(f,d,p);p+=len(d)
            assert p==b+1
            with L:log.write(f'{i}\n');log.flush()
            err=0
        except Exception as e:
            q.put(i);err+=1;print(m,i,str(e)[:80],flush=True);time.sleep(5)
T=[threading.Thread(target=w,args=(m,)) for m in M];[t.start() for t in T];[t.join() for t in T];print('ENDE',q.qsize(),flush=True)
