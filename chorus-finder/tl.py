import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
exec(open(W+'ev.py').read().split("\nif __name__=='__main__'")[0])
U=[t for t in S]; b=max((sum(inside(t,f/100*t['dur']) for t in U),f) for f in range(5,96)); print(len(U),b)
json.dump([
["Always play the same spot in every song (best single spot found)",len(U),b[0],"Dropped. A coin flip."],
["Estimate the time from chord sheets that label the chorus",138,74,"Dropped. No better than the same spot every time."],
["Simple rule on timed lyrics: repeated lines plus the title, older songs",82,58,"Kept the idea, needed more songs to learn from."],
["Trained on timed lyrics, first 630 songs",630,518,"Kept. Second lyric files and neighbouring lines added next."],
["Trained on timed lyrics, all answers, songs held back from training",1034,848,"Kept, but not good enough to trust every answer."],
["Same test, only answers with 90% or more confidence",405,385,"This is the bar for Ready."],
["Same test, 75% to 90% confidence",387,323,"Goes to Check."],
["Same test, under 75% confidence",242,140,"Goes to Suspect."],
["Do two people mark the same chorus? Compared pairs of human timings",110,96,"Even people disagree on about 1 in 8, so 100% isn't reachable."],["Songs people marked as having no chorus: does the score stay low?",11,11,"None were called Ready."]],open(W+'testlog.json','w'))
json.dump(dict(ready=385/405,check=323/387,suspect=140/242),open(W+'bands.json','w'))
