from run_all import CACHES, ICACHE, parse
from gen import *
import csv
f=open("results_pad.csv","w",newline=""); w=csv.writer(f)
w.writerow(["size","add","part","cache","correct","cycles","i_miss","i_stall","d_reads","d_hit","d_miss","d_stall","total"])
for n in [32,64,128,256]:
    random.seed(1000+n)
    vals=[[random.randint(0,100) for _ in range(n)] for _ in range(n)]
    exp=[sum(vals[r][c] for r in range(n)) for c in range(n)]
    for hw in (False,True):
        for part in (1,2):
            asm=gen(part,n,n,vals,hw).replace("sum:\n","  .space 64\nsum:\n")
            for cname,cfg in CACHES.items():
                r,e=run(asm,ncol=n,dcache=cfg,icache=ICACHE,fname=f"pad_{n}")
                p=parse(r["txt"]); ok=r["sums"]==exp
                tot=p["cycles"]+p["i-cache:stalled-cycles"]+p["d-cache:stalled-cycles"]
                w.writerow([n,"hw" if hw else "sw",part,cname,int(ok),int(p["cycles"]),int(p["i-cache:miss"]),int(p["i-cache:stalled-cycles"]),int(p["d-cache:reads"]),int(p["d-cache:hit"]),int(p["d-cache:miss"]),int(p["d-cache:stalled-cycles"]),int(tot)]); f.flush()
print("DONE",flush=True)
