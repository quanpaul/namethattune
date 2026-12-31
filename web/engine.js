// Game rules only: no screen, no sound. The same file can drive the native app later.
const RULES={regularRounds:3,answers:6,minAnswers:3,perkRemoves:2,cut:.1,minClip:.2,limitMs:15000,freeLimitMs:30000,freeWin:2,freeLose:1,max:1000,min:200,finalWins:2};

function shuffle(a,rnd=Math.random){a=a.slice();for(let i=a.length-1;i>0;i--){const j=Math.floor(rnd()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a}

const clockAt=(ms,limit)=>Math.round(RULES.max-(RULES.max-RULES.min)*Math.min(1,Math.max(0,ms)/limit));
function points(correct,ms){return correct&&ms<=RULES.limitMs?clockAt(ms,RULES.limitMs):0}

// ---- Free-ball: type the title instead of picking it. Right doubles the clock, wrong costs you the clock.
// Typing takes longer, so the clock runs at half speed. To drop the feature, delete this block and the "free" parts of index.html.
const freeStake=ms=>clockAt(ms,RULES.freeLimitMs);
const freePoints=(correct,ms)=>freeStake(ms)*(correct?RULES.freeWin:-RULES.freeLose);
function lev(a,b){let r=[...Array(b.length+1).keys()];for(let i=1;i<=a.length;i++){let d=r[0];r[0]=i;for(let j=1;j<=b.length;j++){const t=r[j];r[j]=Math.min(r[j]+1,r[j-1]+1,d+(a[i-1]===b[j-1]?0:1));d=t}}return r[b.length]}
const near=(a,b)=>a===b||lev(a,b)<=(Math.min(a.length,b.length)>=7?2:Math.min(a.length,b.length)>=4?1:0);
const names4=s=>[s.title,s.title.replace(/\(.*?\)/g,""),...(s.title.match(/\((.*?)\)/)||[]).slice(1),...(s.aka||[])];
const holds=(g,t)=>g.every(y=>words(t).some(x=>near(x,y)));
// 0..1: how well the typed text matches this song, forgiving spelling, missing small words and half-remembered titles.
function guessScore(guess,song,wholeOnly){
  const g=words(guess);if(!g.length)return 0;const gs=g.join("");let best=0;
  for(const t of names4(song)){
    const w=words(t);if(!w.length)continue;const ts=w.join("");
    best=Math.max(best,1-lev(gs,ts)/Math.max(gs.length,ts.length));
    const uniq=[...new Set(w)],hit=uniq.filter(x=>g.some(y=>near(x,y))),all=g.every(y=>uniq.some(x=>near(x,y)));
    if(all&&hit.length&&!wholeOnly)best=Math.max(best,.5+.5*hit.join("").length/uniq.join("").length);
  }
  return best;
}
// Right when the text is close to this song and no other song fits it as well.
function judge(guess,song,lib){
  // Words that also sit in another title ("christmas") are not enough on their own.
  const g=words(guess),shared=lib.some(o=>o.id!==song.id&&names4(o).some(t=>holds(g,t)));
  const s=guessScore(guess,song,shared);
  return s>=.7&&!lib.some(o=>o.id!==song.id&&guessScore(guess,o,true)>=s);
}
// ---- end free-ball

// How easily could you mistake b for a? 0..1 from title, opening tune, metre, genre and age.
const STOP=new Set("the a an of in to on is for".split(" "));
const words=t=>t.toLowerCase().normalize("NFD").replace(/[^a-z0-9 ]/g,"").split(" ").filter(w=>w&&!STOP.has(w));
function grams(t){const s=words(t).join(" "),g=new Set();for(let i=0;i<s.length-1;i++)g.add(s.slice(i,i+2));return g}
function titleLike(a,b){const A=grams(a),B=grams(b);let n=0;A.forEach(g=>B.has(g)&&n++);
  const wa=words(a),shared=words(b).some(w=>w.length>3&&wa.includes(w))?.35:0;
  return Math.min(1,2*n/(A.size+B.size||1)+shared)}
function contour(notes){return notes.slice(0,9).map((n,i,a)=>i?[n.p-a[i-1].p,Math.log2(n.d/a[i-1].d)]:null).slice(1)}
function tuneLike(x,y){const n=Math.min(x.length,y.length);if(!n)return 0;let s=0;
  for(let i=0;i<n;i++)s+=Math.exp(-Math.abs(x[i][0]-y[i][0])/3)*.7+Math.exp(-Math.abs(x[i][1]-y[i][1]))*.3;return s/n}
function likeness(a,b){
  return .35*titleLike(a.title,b.title)+.35*tuneLike(a.contour,b.contour)+(a.genre===b.genre?.12:0)+(a.bar%3===b.bar%3?.1:0)
    +.08*Math.max(0,1-Math.abs(a.year-b.year)/100);
}
function choicesFor(song,lib,count,picked,rnd=Math.random){
  const byId=new Map(lib.map(s=>[s.id,s]));
  const first=(picked||[]).filter(id=>id!==song.id&&byId.has(id)).map(id=>byId.get(id));
  const rest=lib.filter(s=>s.id!==song.id&&!first.includes(s)).map(s=>[likeness(song,s)+rnd()*.06,s]).sort((x,y)=>y[0]-x[0]).map(x=>x[1]);
  const wrong=[...new Set([...first,...rest])].slice(0,count-1);
  return shuffle([song,...wrong],rnd).map(s=>s.id);
}

function newGame({names,clip,perRound,pool,decoys,label}){
  return {players:names.map((name,i)=>({i,name,score:0,clip,answers:RULES.answers,ms:0,right:0})),
    pool,decoys:decoys||{},label:label||"",perRound,round:1,turn:0,used:[],log:[],roundWinners:[],phase:"ready"};
}
function drawSong(g,rnd=Math.random){
  let left=g.pool.filter(id=>!g.used.includes(id));
  if(!left.length){const last=g.used[g.used.length-1];g.used=[];left=g.pool.filter(id=>id!==last||g.pool.length===1)}
  const id=left[Math.floor(rnd()*left.length)];g.used.push(id);return id;
}
const who=g=>g.players[g.turn%g.players.length];
function record(g,correct,ms,free){
  const p=who(g),pts=free?freePoints(correct,ms):points(correct,ms);
  p.score+=pts;if(correct){p.ms+=ms;p.right++}
  g.log.push({round:g.round,i:p.i,pts,ms:correct?ms:null});
  return pts;
}
// The table overrules a typed answer that was marked wrong. Call before the round is closed.
function overrule(g,ms){const l=g.log[g.log.length-1],p=g.players[l.i],pts=freePoints(true,ms);
  p.score+=pts-l.pts;p.ms+=ms;p.right++;l.pts=pts;l.ms=ms;return pts}
// true when that was the last turn of the round
function advance(g){g.turn++;return g.turn>=g.players.length*g.perRound}
function roundTable(g,round=g.round){
  return g.players.map(p=>{const l=g.log.filter(x=>x.round===round&&x.i===p.i);
    return {i:p.i,pts:l.reduce((s,x)=>s+x.pts,0),ms:l.reduce((s,x)=>s+(x.ms??RULES.limitMs),0)}})
    .sort((a,b)=>b.pts-a.pts||a.ms-b.ms||a.i-b.i);
}
function standings(g){return g.players.slice().sort((a,b)=>b.score-a.score||b.right-a.right||a.ms-b.ms||a.i-b.i)}
// Decide the round winner and which perk they earn.
function endRound(g){
  const top=roundTable(g)[0],winner=top.pts>0?top.i:null;
  g.roundWinners.push(winner);
  let perk=null;
  if(winner!==null&&g.round<RULES.regularRounds){
    perk=g.round===2&&g.roundWinners[0]===winner?"cut":"fewer";
    if(perk==="fewer"){const p=g.players[winner];p.answers=Math.max(RULES.minAnswers,p.answers-RULES.perkRemoves)}
  }
  return {winner,perk};
}
function cutClip(g,i){const p=g.players[i];p.clip=Math.max(RULES.minClip,Math.round((p.clip-RULES.cut)*10)/10)}
function nextRound(g){g.round++;g.turn=0}
// Bracket: the bottom two duel, the survivor meets the leader. With two players it goes straight to the final.
function bracket(g){
  const s=standings(g).map(p=>p.i);
  return s.length<3?{duel:null,leader:s[0],challenger:s[1]}:{duel:[s[s.length-2],s[s.length-1]],leader:s[0],challenger:null};
}
// One pick in a head-to-head song. A wrong pick locks that player out; the song goes on for the other.
function duelPick(d,side,correct){
  if(d.winner!=null||d.out[side]) return d;
  if(correct) d.winner=side; else {d.out[side]=true;if(d.out[0]&&d.out[1])d.dead=true}
  return d;
}
if(typeof module!=="undefined") module.exports={RULES,shuffle,points,freeStake,freePoints,guessScore,judge,overrule,likeness,contour,choicesFor,newGame,drawSong,who,record,advance,roundTable,standings,endRound,cutClip,nextRound,bracket,duelPick};
