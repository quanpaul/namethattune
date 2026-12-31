# Writes the app's chorus times from scored.json. Suspect and Missing songs are left out.
import json,os; W=os.path.dirname(os.path.abspath(__file__))+'/'
S=[s for s in json.load(open(W+'scored.json')) if s['status'] in('Ready','Check')]
S.sort(key=lambda s:(s['artist'].lower(),s['song'].lower()))
rows=[[s['song'],s['artist'],round(s['length']),s['start'],1 if s['status']=='Ready' else 0] for s in S]
open(W+'../ios/NameThatTune/Resources/choruses.json','w').write('[\n'+',\n'.join(json.dumps(r,ensure_ascii=False,separators=(',',':')) for r in rows)+'\n]\n')
print(len(rows),'songs with a chorus time')
