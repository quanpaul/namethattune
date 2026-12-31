import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
# Looks up timed lyrics. Kept only in ~/data/lrc on this machine: the project stores chorus times, never the words.
exec(open(W+'score.py').read().split("mm=lambda")[0])
import urllib.request,urllib.parse,time,threading,queue,hashlib,sys
O=DD+'lrc/'; os.makedirs(O,exist_ok=True)
Q=queue.Queue(); todo=[]
seen=set()
for t in S:
    if t['src'] in('mcgill','harmonix') and t['key'] not in seen: seen.add(t['key']); todo.append((t['key'],t['title'],t['artist']))
for k,s in songs.items():
    if k not in seen: seen.add(k); todo.append((k,s['song'],s['artist']))
def fn(k): return O+hashlib.md5(k.encode()).hexdigest()+'.json'
todo=[x for x in todo if not os.path.exists(fn(x[0]))]; print(len(seen),'songs',len(todo),'to fetch',flush=True)
for x in todo: Q.put(x)
pause=[0]; n=[0,0,0]
def clean(s): return re.sub(r'\s*[\(\[].*?[\)\]]','',s).strip() or s
def get(ti,ar):
    u='https://lrclib.net/api/search?'+urllib.parse.urlencode(dict(track_name=ti,artist_name=ar))
    for a in range(5):
        while time.time()<pause[0]: time.sleep(1)
        try: return json.load(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'song-structure-check/1.0'}),timeout=30))
        except urllib.error.HTTPError as e:
            if e.code==429 or e.code>=500: pause[0]=time.time()+int(e.headers.get('retry-after') or 5*(a+1)); continue
            return []
        except Exception: time.sleep(2*(a+1))
    return None
def work():
    while True:
        try: k,ti,ar=Q.get_nowait()
        except queue.Empty: return
        a=re.split(r' (?:Featuring|Feat\.?|With|x) |, | / ',ar)[0]; a=re.sub(r'^(.*), The$',r'The \1',a)
        r=get(clean(ti),a)
        if r is not None and not any(x.get('syncedLyrics') for x in r) and '&' in a: r=(get(clean(ti),a.split(' & ')[0]) or [])+r
        if r is None: n[2]+=1; continue
        keep=[dict(dur=x['duration'],title=x['trackName'],artist=x['artistName'],album=x['albumName'],lrc=x['syncedLyrics']) for x in r if x.get('syncedLyrics')]
        json.dump(dict(key=k,found=keep),open(fn(k),'w')); n[0]+=1; n[1]+=bool(keep)
        if n[0]%200==0: print(n,flush=True)
        time.sleep(.15)
th=[threading.Thread(target=work) for _ in range(5)]
[x.start() for x in th]; [x.join() for x in th]; print('done',n)
