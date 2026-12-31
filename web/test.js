const {SONGS,parseSong}=require("./songs.js"),E=require("./engine.js"),A=require("assert");
const ids=new Set();
for(const s of SONGS){A(!ids.has(s.id));ids.add(s.id);const p=parseSong(s),bl=s.bar;
  const bars=s.abc.split("|");bars.forEach((b,i)=>{const len=(p.bars[i+1]??p.len)-p.bars[i];
    if(Math.abs(len-bl)>1e-6&&!(i===0&&len<bl))console.log("BAR",s.id,i,len,"want",bl,b)});
  s.contour=E.contour(p.notes);}
console.log(SONGS.length,"songs",[...new Set(SONGS.map(s=>s.genre))].map(g=>g+":"+SONGS.filter(s=>s.genre===g).length).join(" "));
for(const s of SONGS){const c=E.choicesFor(s,SONGS,6,null);A(c.length===6&&new Set(c).size===6&&c.includes(s.id));}
for(const id of ["wish","swan","mountain","mycountry","jacques"]){const s=SONGS.find(x=>x.id===id);console.log(s.title,"=>",E.choicesFor(s,SONGS,6,null,()=>0).filter(x=>x!==id).map(x=>SONGS.find(y=>y.id===x).title).join(" / "))}
A.equal(E.points(true,0),1000);A.equal(E.points(true,15000),200);A.equal(E.points(false,10),0);A(E.points(true,1000)>E.points(true,1100));
const mk=n=>E.newGame({names:[..."ABCDE"].slice(0,n),clip:2,perRound:2,pool:SONGS.map(s=>s.id)});
// same winner twice -> cut perk
let g=mk(3);const play=(best)=>{let end;do{const p=E.who(g);E.record(g,true,p.i===best?1000:5000+p.i*100);end=E.advance(g)}while(!end)};
play(0);A.deepEqual(E.endRound(g),{winner:0,perk:"fewer"});A.equal(g.players[0].answers,4);E.nextRound(g);
play(0);A.deepEqual(E.endRound(g),{winner:0,perk:"cut"});A.equal(g.players[0].answers,4);E.cutClip(g,1);A.equal(g.players[1].clip,1.9);E.nextRound(g);
play(1);A.deepEqual(E.endRound(g),{winner:1,perk:null});A.deepEqual(E.bracket(g),{duel:[1,2],leader:0,challenger:null});
// different R2 winner -> fewer answers
g=mk(3);play(0);E.endRound(g);E.nextRound(g);play(2);A.deepEqual(E.endRound(g),{winner:2,perk:"fewer"});A.equal(g.players[2].answers,4);
// nobody scores
g=mk(2);let e;do{E.record(g,false,100);e=E.advance(g)}while(!e);A.deepEqual(E.endRound(g),{winner:null,perk:null});
A.equal(E.bracket(g).duel,null);
g=mk(5);A.equal(E.bracket(g).duel.length,2);
g.players[0].clip=.2;E.cutClip(g,0);A.equal(g.players[0].clip,.2);
// no repeats until pool is used up
g.pool=g.pool.slice(0,8);const seen=[];for(let i=0;i<8;i++)seen.push(E.drawSong(g));A.equal(new Set(seen).size,8);for(let i=0;i<30;i++)A(E.drawSong(g));
let d={out:[false,false],winner:null};E.duelPick(d,0,false);A(d.out[0]&&!d.dead);E.duelPick(d,0,true);A.equal(d.winner,null);E.duelPick(d,1,true);A.equal(d.winner,1);
d={out:[false,false],winner:null};E.duelPick(d,0,false);E.duelPick(d,1,false);A(d.dead);

const J=(q,id)=>E.judge(q,SONGS.find(s=>s.id===id),SONGS);
for(const [q,id] of [["twinkel twinkle litle star","twinkle"],["Beethovens 5th","fifth"],["bethoven fifth simphony","fifth"],["fur elise","elise"],["fer elise","elise"],["deck halls","halls"],["old mcdonald","macdonald"],["the entertaner","entertainer"],["star spangeled banner","banner"],["o come all yee faithfull","faithful"],["mountain king","hall"],["here comes the bride","bridal"],["frere jaques","jacques"],["oh susana","susanna"],["happy birthday","birthday"],["silent nite","silent"],["blue danub","danube"],["jingel bells","jingle"],["take me out to the ballgame","ballgame"],["swan lake","swan"],["canon in d","canon"],["saints go marching in","saints"],["joy to world","joy"],["good king wenceslaus","wenceslas"],["were wishing you a merry christmas","wish"],["auld lang sign","auld"],["Carmen","toreador"],["yanke doodle","yankee"],["pop goes the weasle","weasel"],["dixie",null]])
  if(id&&!J(q,id))console.log("MISSED",q,SONGS.map(s=>[E.guessScore(q,s).toFixed(2),s.id]).sort().reverse().slice(0,2));
for(const [q,id] of [["christmas","tree"],["christmas","wish"],["star","twinkle"],["star","banner"],["the","saints"],["","row"],["joy to the world","ode"],["ode to joy","joy"],["jingle bells","silent"],["old","macdonald"],["mary","merry"],["america the beautiful","mycountry"],["song","toreador"],["wedding","danube"]])
  if(J(q,id))console.log("TOO KIND",q,id);
for(const s of SONGS){A(J(s.title,s.id),s.title);for(const o of SONGS)if(o!==s)A(!J(s.title,o.id),s.title+" passes for "+o.title);for(const a of s.aka||[])A(J(a,s.id),"aka "+a)}
A.equal(E.freePoints(true,0),2000);A.equal(E.freePoints(false,0),-1000);A.equal(E.freePoints(false,30000),-200);
g=mk(2);E.record(g,false,0,true);A.equal(g.players[0].score,-1000);A.equal(E.overrule(g,0),2000);A.equal(g.players[0].score,2000);
console.log("all rule tests pass");
