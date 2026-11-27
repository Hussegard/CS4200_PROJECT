from gen import *
import csv, re, time, sys
SIZES=[8,16,32,64,128,256]
CACHES={"base_1KiB":"lru,64,4,1,wtna",
        "4x_blocksize":"lru,64,16,1,wtna",     # 64 sets, 16-word (64B) blocks
        "4x_numblocks":"lru,256,4,1,wtna",     # 256 sets, 4-word (16B) blocks
        "2x_both":"lru,128,8,1,wtna"}          # 128 sets, 8-word (32B) blocks
ICACHE="lru,64,4,1"
def parse(txt):
    d={}
    for k,v in re.findall(r"^((?:i|d)-cache:[a-z\-]+|cycles|stalls):\s*([\d.]+)",txt,re.M): d[k]=float(v)
    return d
if __name__=="__main__":
    cols=["size","add","part","cache","correct","cycles","i_miss","i_stall","d_reads","d_hit","d_miss","d_stall","total"]
    import os
    done=set()
    if os.path.exists("results.csv"):
        for r in csv.DictReader(open("results.csv")): done.add((int(r["size"]),r["add"],int(r["part"]),r["cache"]))
    f=open("results.csv","a",newline=""); w=csv.writer(f)
    if not done: w.writerow(cols); f.flush()
    for n in SIZES:
        random.seed(1000+n)
        vals=[[random.randint(0,100) for _ in range(n)] for _ in range(n)]
        exp=[sum(vals[r][c] for r in range(n)) for c in range(n)]
        for hw in (False,True):
            for part in (1,2):
                asm=gen(part,n,n,vals,hw)
                for cname,cfg in CACHES.items():
                    if (n,"hw" if hw else "sw",part,cname) in done: continue
                    t=time.time()
                    r,e=run(asm,ncol=n,dcache=cfg,icache=ICACHE,fname=f"run_{n}")
                    p=parse(r["txt"])
                    ok = r["sums"]==exp
                    total=p["cycles"]+p["i-cache:stalled-cycles"]+p["d-cache:stalled-cycles"]
                    w.writerow([n,"hw" if hw else "sw",part,cname,int(ok),int(p["cycles"]),int(p["i-cache:miss"]),int(p["i-cache:stalled-cycles"]),
                                int(p["d-cache:reads"]),int(p["d-cache:hit"]),int(p["d-cache:miss"]),int(p["d-cache:stalled-cycles"]),int(total)]); f.flush()
                    print(n,"hw" if hw else "sw",part,cname,"ok" if ok else "WRONG",int(total),round(time.time()-t,1),"s",flush=True)
    print("DONE",flush=True)
