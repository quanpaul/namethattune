// Plays the built-in tunes with Web Audio. play() returns a handle with stop().
const Synth=(()=>{
  let ctx=null,out=null;
  const TONES={
    bell:[["sine",1,1],["sine",3,.22],["sine",5.4,.07],.004,1.3], piano:[["triangle",1,1],["sine",2,.35],["sine",3,.12],.004,.9],
    pluck:[["triangle",1,1],["sawtooth",2,.1],["sine",3,.1],.003,.55], organ:[["sine",1,.9],["sine",2,.45],["sine",4,.18],.03,0],
    flute:[["sine",1,1],["triangle",2,.16],["sine",3,.05],.05,0], brass:[["sawtooth",1,.42],["triangle",1,.5],["sine",2,.2],.03,0],
  };
  const hz=p=>440*2**((p-69)/12);
  function unlock(){
    if(!ctx){ctx=new (window.AudioContext||window.webkitAudioContext)();
      const comp=ctx.createDynamicsCompressor();out=ctx.createGain();out.gain.value=.55;out.connect(comp);comp.connect(ctx.destination)}
    if(ctx.state!=="running")ctx.resume();
    // iPhones only open the speaker after a sound starts inside a tap
    const b=ctx.createBufferSource();b.buffer=ctx.createBuffer(1,1,22050);b.connect(ctx.destination);b.start();
    return ctx;
  }
  function voice(bus,tone,p,at,d,vol){
    const T=TONES[tone]||TONES.piano,att=T[3],dec=T[4],g=ctx.createGain(),end=at+(dec?Math.max(d,.12)+.25:d*.94);
    g.gain.setValueAtTime(0,at);g.gain.linearRampToValueAtTime(vol,at+att);
    if(dec)g.gain.exponentialRampToValueAtTime(.001,Math.max(at+att+.02,Math.min(end,at+dec*1.6)));
    else{g.gain.setValueAtTime(vol*.85,Math.max(at+att,end-.05));g.gain.linearRampToValueAtTime(0,end)}
    const f=ctx.createBiquadFilter();f.type="lowpass";f.frequency.value=Math.min(6500,hz(p)*7);g.connect(f);f.connect(bus);
    for(let i=0;i<3;i++){const [type,mul,v]=T[i],o=ctx.createOscillator(),og=ctx.createGain();
      o.type=type;o.frequency.value=hz(p)*mul;og.gain.value=v;o.connect(og);og.connect(g);o.start(at);o.stop(end+.05)}
  }
  // One simple chord per bar: whichever of I, IV, V (or i, iv, V in minor) fits the melody best.
  const KEYS={C:[0,0],F:[5,0],G:[7,0],D:[2,0],m:[9,1],c:[0,1]};
  function chords(song,tune){
    const [root,minor]=KEYS[song.key]||KEYS.C,third=minor?3:4;
    const sets=[[0,third,7],[5,5+third,12],[7,11,14]].map(c=>c.map(x=>(x+root)%12));
    return tune.bars.map((t,i)=>{const e=tune.bars[i+1]??tune.len,ns=tune.notes.filter(n=>n.t>=t-1e-6&&n.t<e-1e-6);
      let best=0,bs=-1;sets.forEach((c,k)=>{let s=k?0:.3;ns.forEach(n=>{if(c.includes(n.p%12))s+=n.d*(Math.abs(n.t-t)<.01?1.6:1)});if(s>bs){bs=s;best=k}});
      return {t,d:e-t,c:sets[best],on:ns.length>0}});
  }
  function starts(tune,sec,spb){
    const c=tune.bars.map(t=>{const n0=tune.notes.some(n=>Math.abs(n.t-t)<.01);
      return {t,n:n0?tune.notes.filter(n=>n.t>=t-1e-6&&n.t<t+sec/spb).length:0,room:tune.len-t>=sec/spb}});
    const ok=c.filter(x=>x.n>=4&&x.room);
    if(ok.length)return ok.map(x=>x.t);
    const m=Math.max(...c.filter(x=>x.room).map(x=>x.n),0);
    const r=c.filter(x=>x.room&&x.n===m&&m>0).map(x=>x.t);return r.length?r:[tune.notes[0].t];
  }
  // from: "start" plays from the first note; "random" drops in at the top of some bar; "end" takes the last bar that works. sec: clip length, or null to loop until stopped.
  function play(song,{from="start",sec=null}={}){
    const tune=parseSong(song),spb=60/song.bpm,ch=chords(song,tune),bus=ctx.createGain(),t0=ctx.currentTime+.06;
    bus.connect(out);
    let pos=tune.notes[0].t;
    if(from!=="start"){const s=starts(tune,sec||3,spb);pos=from==="end"?Math.max(...s):s[Math.floor(Math.random()*s.length)]}
    const ev=[...tune.notes.map(n=>({t:n.t,f:at=>voice(bus,song.tone,n.p+song.tr,at,n.d*spb,.34)})),
      ...ch.filter(c=>c.on).flatMap(c=>[{t:c.t,f:at=>voice(bus,"pluck",36+(c.c[0]+song.tr+120)%12,at,c.d*spb*.8,.26)},
        ...c.c.map(p=>({t:c.t+(c.d>=2?1:c.d/2),f:at=>voice(bus,"piano",48+(p+song.tr+120)%12,at,spb*.8,.07)}))])].sort((a,b)=>a.t-b.t);
    let i=ev.findIndex(e=>e.t>=pos-1e-6),lap=0,dead=false;
    const gap=.5; // beats of breath before looping
    const tick=()=>{if(dead)return;
      for(let n=0;n<400;n++){
        if(i>=ev.length){i=0;lap++}
        const at=t0+(ev[i].t-pos+lap*(tune.len+gap))*spb;
        if(sec&&at>=t0+sec-.01)return;
        if(at>ctx.currentTime+1.2)return;
        ev[i].f(Math.max(at,ctx.currentTime));i++;
      }};
    tick();const iv=setInterval(tick,300);
    if(sec){bus.gain.setValueAtTime(1,t0+sec-.02);bus.gain.linearRampToValueAtTime(0,t0+sec)}
    return {stop(){if(dead)return;dead=true;clearInterval(iv);const n=ctx.currentTime;bus.gain.cancelScheduledValues(n);bus.gain.setTargetAtTime(0,n,.03);setTimeout(()=>bus.disconnect(),300)}};
  }
  function blip(kind){if(!ctx)return;const n=ctx.currentTime+.02;
    (kind==="yes"?[[72,0],[76,.09],[79,.18]]:kind==="tick"?[[69,0]]:kind==="win"?[[60,0],[64,.12],[67,.24],[72,.36],[76,.5]]:[[52,0],[49,.14]]).forEach(([p,d])=>voice(out,kind==="no"?"brass":"bell",p,n+d,.2,.25))}
  return {unlock,play,blip,starts};
})();
