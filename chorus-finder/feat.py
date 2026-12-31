import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
import re,json,hashlib,os,difflib
from functools import lru_cache
def fn(k): return DD+'lrc/'+hashlib.md5(k.encode()).hexdigest()+'.json'
def toks(s): return re.sub(r"[^a-z0-9 ]",'',re.sub(r"['’]",'',re.sub(r'\([^)]*\)',' ',s.lower())or s.lower())).split()
def parse(lrc):
    out=[]
    for l in lrc.splitlines():
        m=re.findall(r'\[(\d+):(\d+(?:\.\d+)?)\]',l); x=re.sub(r'\[[^\]]*\]|<[^>]*>','',l).strip()
        for a,b in m: out.append((int(a)*60+float(b),x))
    return sorted(out)
def sim(a,b):
    if a==b: return True
    if abs(len(a)-len(b))>max(2,.4*max(len(a),len(b))): return False
    sa,sb=set(a),set(b)
    if len(sa&sb)<.55*max(len(sa),len(sb)): return False
    return difflib.SequenceMatcher(None,a,b,autojunk=False).ratio()>=.72
def feats(raw,dur,title):
    """One row per sung line, and the moment in it a clip would start."""
    A=[(t,toks(x)) for t,x in raw]; L=[];end=[]
    for i,(t,x) in enumerate(A):
        if x: L.append((t,x)); end.append(min(A[i+1][0] if i+1<len(A) else dur,t+9))
    n=len(L)
    if n<8: return [],[]
    T=[t for t,_ in L]; X_=[tuple(x) for _,x in L]; U=sorted(set(X_)); S={}
    for i,a in enumerate(U):
        for b in U[i:]:
            if sim(a,b): S.setdefault(a,set()).add(b); S.setdefault(b,set()).add(a)
    tt=' '+' '.join(toks(re.sub(r'\(.*?\)|\[.*?\]','',title)) or toks(title))+' '
    R=[];H=[];First=[]
    for i in range(n):
        s=S[X_[i]]; occ=0;last=-99;fi=None
        for j in range(n):
            if X_[j] in s and T[j]-last>=12: occ+=1; last=T[j]; fi=T[j] if fi is None else fi
        R.append(occ); First.append(fi); two=' '+' '.join(X_[i]+(X_[i+1] if i+1<n else ()))+' '
        H.append(1.0 if tt in ' '+' '.join(X_[i])+' ' else .6 if tt in two else 0)
    m=max(R); 
    # block structure: does the run of following lines come back in the same order?
    ix={}; 
    for i,x in enumerate(X_): ix.setdefault(x,[]).append(i)
    run=[]
    for i in range(n):
        best=0
        for j in range(n):
            if abs(T[j]-T[i])>12 and X_[j] in S[X_[i]]:
                k=0
                while i+k<n and j+k<n and k<8 and X_[j+k] in S[X_[i+k]]: k+=1
                best=max(best,k)
        run.append(best)
    def mean(a,b,V):
        s=v=0
        for j in range(n):
            w=min(end[j],b)-max(T[j],a)
            if w>0: s+=w; v+=w*V[j]
        return v/s if s else 0
    Rn=[r/m for r in R]; Q=[float(r>1) for r in R]; tot=sum(h==1 for h in H); cnt=[sum(X_[j] in S[X_[i]] for j in range(n)) for i in range(n)]
    med=sorted(len(x) for x in X_)[n//2]; O=[];P=[]
    for i in range(n):
        s=T[i];b0=b1=i
        while b0>0 and R[b0-1]>1: b0-=1
        while b1<n-1 and R[b1+1]>1: b1+=1
        c0=i
        while c0>0 and R[c0-1]==R[i] : c0-=1
        gap=s-end[i-1] if i else s
        O.append([Rn[i],min(R[i],8),m,H[i],max(H[max(0,i-2):i+4]),max(H[max(0,i-1):i+1]),max(H[i:i+3]),mean(s,s+6,Rn),mean(s-8,s,Rn),mean(s+6,s+14,Rn),mean(s-20,s-8,Rn),mean(s,s+6,Q),mean(s-8,s,Q),mean(s+14,s+25,Q),s/dur,s,min(s-T[b0],40) if R[i]>1 else -5,min(end[b1]-s,40) if R[i]>1 else -5,s-T[c0],min(tot,12),len(X_[i]),len(X_[i])/max(1,med),float(tot>0),n/dur,run[i],run[i-1] if i else 0,cnt[i]/n,(s-First[i])/dur,gap,(end[i]-s),len(U)/n,mean(s,s+12,H),mean(s-15,s,H)])
        P.append(s+min(.5,max(0,(end[i]-s)*.2)))
    return O,P
