import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
exec(open(W+'truth.py').read().split("if __name__")[0])
import random,statistics as st,pickle
random.seed(1)
# move Harmonix times from the game edit back onto the released recording
def remap(t):
    f=D+'harmonixset/dataset/youtube_edits/'+t['x']+'.json'
    if not os.path.exists(f): return None
    d=json.load(open(f)); bl=d['blocks']
    out=[]
    for a,b in t['ch']:
        for k in bl:
            s,e=max(a,k['orig_start']),min(b,k['orig_end'])
            if e-s>1: out.append((k['yt_start']+(s-k['orig_start'])*k['rate'],k['yt_start']+(e-k['orig_start'])*k['rate']))
    un=[]; 
    return dict(t,ch=sorted(out),dur=d['yt_duration'],blocks=[(k['yt_start'],k['yt_start']+(k['orig_end']-k['orig_start'])*k['rate']) for k in bl])
# store lengths, from the Spotify-derived table
SP={}; 
for r in csv.DictReader(open(DD+'feat.csv')):
    try: SP.setdefault(nrm(r['song'])+'|'+nrm(art(r['performer'])),(float(r['spotify_track_duration_ms'])/1000,r['spotify_track_id']))
    except ValueError: pass
S=[]
for t in T:
    if not t['ch']: continue
    if t['src']=='harmonix':
        t=remap(t)
        if not t or not t['ch']: continue
    t['store']=SP.get(t['key'],(None,None)); S.append(t)
G={}
for t in S: G.setdefault(t['key'],[]).append(t)
def okdur(t): return t['store'][0] and abs(t['store'][0]-t['dur'])<=3
def inside(t,x,clip=2.0): return any(a-.3<=x and x+clip<=b+.3 for a,b in t['merged'])
def merge(ch):
    o=[]
    for a,b in sorted(ch):
        if o and a-o[-1][1]<.6: o[-1]=(o[-1][0],max(b,o[-1][1]))
        else: o.append((a,b))
    return o
for t in S: t['merged']=merge(t['ch'])
if __name__=='__main__':
    print(len(S),'timed songs',len(G),'unique; store length known',sum(1 for t in S if t['store'][0]),'and matches',sum(1 for t in S if okdur(t)))
    print(collections.Counter((t['src'],bool(okdur(t))) for t in S if t['store'][0]))
    for name,src in (('all',None),('mcgill',['mcgill']),('harmonix',['harmonix'])):
        U=[t for t in S if not src or t['src'] in src]
        best=max(((sum(inside(t,f/100*t['dur']) for t in U)/len(U)),f) for f in range(5,96))
        cov=st.mean(sum(b-a for a,b in t['merged'])/t['dur'] for t in U)
        print(name,len(U),'random spot is chorus %.0f%%'%(100*cov),'best fixed spot %d%% of the way: %.0f%%'%(best[1],100*best[0]))
    # do two people agree? take the middle of the first chorus from one source, test on another
    ag=[];
    for k,v in G.items():
        for a in v:
            for b in v:
                if a['src']<b['src'] and abs(a['dur']-b['dur'])<=3:
                    for ch in a['merged'][:1]:
                        ag.append((inside(b,(ch[0]+ch[1])/2-1),a['src'],b['src'],k,[tuple(map(round,x)) for x in a['merged']][:3],[tuple(map(round,x)) for x in b['merged']][:3]))
    print('two annotators agree',sum(x[0] for x in ag),'/',len(ag)); c=collections.Counter((x[1],x[2],x[0]) for x in ag); print(c)
    for x in [x for x in ag if not x[0]][:8]: print(x)
