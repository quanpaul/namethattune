// Built-in tunes. All melodies are old enough to be in the public domain in the US.
// Notation is ABC-like: C..B = octave 4, c..b = octave 5, "," = octave down, ^ sharp, _ flat, = natural,
// a number after the note is its length in units of `u` beats, z = rest, | = barline.
// bar = beats per bar, bpm = tempo, tr = transpose in semitones, tone = instrument.
const SONGS = [
 // Nursery
 ["twinkle","Twinkle, Twinkle, Little Star","Kids",1761,4,1,108,0,"bell","C C G G|A A G2|F F E E|D D C2|G G F F|E E D2|G G F F|E E D2"],
 ["mary","Mary Had a Little Lamb","Kids",1830,4,1,132,2,"pluck","E D C D|E E E2|D D D2|E G G2|E D C D|E E E E|D D E D|C4"],
 ["london","London Bridge Is Falling Down","Kids",1744,4,.5,126,0,"pluck","G3 A G2 F2|E2 F2 G4|D2 E2 F4|E2 F2 G4|G3 A G2 F2|E2 F2 G4|D4 G4|E2 C6"],
 ["row","Row, Row, Row Your Boat","Kids",1852,3,.5,168,0,"organ","C3 C3|C2 D E3|E2 D E2 F|G6|c c c G G G|E E E C C C|G2 F E2 D|C6"],
 ["jacques","Frère Jacques","Kids",1780,4,.5,120,5,"bell","C2 D2 E2 C2|C2 D2 E2 C2|E2 F2 G4|E2 F2 G4|G A G F E2 C2|G A G F E2 C2|C2 G,2 C4|C2 G,2 C4"],
 ["macdonald","Old MacDonald Had a Farm","Kids",1917,4,1,138,5,"pluck","C C C G,|A, A, G,2|E E D D|C3 G,|C C C G,|A, A, G,2|E E D D|C4"],
 ["thisoldman","This Old Man","Kids",1906,4,.5,132,0,"pluck","G2 E2 G4|G2 E2 G4|A2 G2 F2 E2|D2 E2 F4|E F G2 C2 C C|C D E F G4|G2 D2 D2 F2|E2 D2 C4"],
 ["weasel","Pop Goes the Weasel","Kids",1853,3,.5,184,5,"bell","C2 C D2 D|E G E C3|C2 C D2 D|E3 C3|C2 C D2 D|E G E C3|A3 D2 F|E3 C3"],
 ["spider","Itsy Bitsy Spider","Kids",1910,3,.5,176,5,"pluck","G,|C2 C C2 D|E3 E2 E|D2 C D2 E|C3 E3|E3 E2 F|G6|F2 E F2 G|E6"],
 ["lullaby","Brahms' Lullaby","Classical",1868,3,1,84,0,"bell","E.5 E.5|G2 E.5 E.5|G2 E.5 G.5|c B A|A G D.5 E.5|F D D.5 E.5|F2 D.5 F.5|B.5 A.5 G B|c3"],
 // Folk
 ["yankee","Yankee Doodle","Anthems",1755,4,.5,152,7,"flute","C2 C2 D2 E2|C2 E2 D2 G,2|C2 C2 D2 E2|C4 B,2 G,2|C2 C2 D2 E2|F2 E2 D2 C2|B,2 G,2 A,2 B,2|C4 C4"],
 ["susanna","Oh! Susanna","Folk",1848,4,.5,152,5,"pluck","C D|E2 G2 G3 A|G2 E2 C3 D|E2 E2 D2 C2|D6 C D|E2 G2 G3 A|G2 E2 C3 D|E2 E2 D2 D2|C8"],
 ["camptown","Camptown Races","Folk",1850,4,.5,160,0,"pluck","G2 G2 E2 G2|A2 G2 E4|E2 D6|E2 D6|G2 G2 E2 G2|A2 G2 E4|D4 E2 D2|C8"],
 ["swanee","Swanee River","Folk",1851,4,.5,96,0,"organ","E4 D C E D|C2 c2 A c3|G4 E2 C2|D8|E4 D C E D|C2 c2 A c3|G2 E C D2 D2|C8"],
 ["saints","When the Saints Go Marching In","Folk",1896,4,1,168,5,"brass","C E F|G4|z C E F|G4|z C E F|G2 E2|C2 E2|D4|z E E D|C3 C|E2 G2|G F3|z2 E F|G2 E2|C2 D2|C4"],
 ["bonnie","My Bonnie Lies Over the Ocean","Folk",1881,3,1,168,5,"organ","G,|E1.5 D.5 C|D C A,|G, E,2|E,2 G,|E1.5 D.5 C|C B, C|D3|D3"],
 ["range","Home on the Range","Folk",1873,3,1,126,5,"pluck","G,|G, C D|E2 C.5 B,.5|A, F F|F2 E.5 F.5|G C C|C B, C|D3|D3"],
 ["grace","Amazing Grace","Folk",1835,3,1,84,5,"organ","G,|C2 E.5 C.5|E2 D|C2 A,|G,2 G,|C2 E.5 C.5|E2 D|G3|G3"],
 ["greensleeves","Greensleeves","Folk",1580,3,.5,126,5,"flute","A,|C2 D E1.5 F.5 E|D2 B, G,1.5 A,.5 B,|C2 A, A,1.5 ^G,.5 A,|B,2 ^G, E,2 A,|C2 D E1.5 F.5 E|D2 B, G,1.5 A,.5 B,|C1.5 B,.5 A, ^G,1.5 ^F,.5 ^G,|A,6","m"],
 ["scarborough","Scarborough Fair","Folk",1670,3,1,120,0,"flute","A2 A|e2 e|B1.5 c.5 B|A3|z e g|a2 g|e ^f d|e3","m"],
 ["danny","Danny Boy","Folk",1913,4,.5,84,5,"flute","B, C D|E3 D E A G E|D C A,3 C E F|G3 A G E C E|D8"],
 ["clementine","Oh My Darling, Clementine","Folk",1884,3,1,120,5,"pluck","C.75 C.25|C G, E.75 E.25|E C C.75 E.25|G G F.75 E.25|D2 D.75 E.25|F F E.75 D.25|E C C.75 E.25|D G, B,.75 D.25|C3"],
 ["mountain","She'll Be Coming 'Round the Mountain","Folk",1899,4,1,176,5,"pluck","G, A,|C C C C|A, G, E, G,|C4|z2 C D|E E E E|G E D C|D4"],
 ["auralee","Aura Lee","Folk",1861,4,1,92,5,"flute","G, C B, C|D A, D2|C B, A, B,|C4|G, C B, C|D A, D2|C B, A, B,|C4"],
 // Patriotic
 ["banner","The Star-Spangled Banner","Anthems",1814,3,1,100,-2,"brass","G.5 E.5|C E G|c2 e.75 d.25|c E ^F|G2 G.5 G.5|e1.5 d.5 c|B2 A.5 B.5|c c G|E C2"],
 ["mycountry","My Country, 'Tis of Thee","Anthems",1831,3,1,96,5,"brass","C C D|B,1.5 C.5 D|E E F|E1.5 D.5 C|D C B,|C3|G G G|G1.5 F.5 E|F F F|F1.5 E.5 D"],
 ["beautiful","America the Beautiful","Anthems",1895,4,1,92,-2,"organ","G|G1.5 E.5 E G|G1.5 D.5 D E|F G A B|G3 G|G1.5 E.5 E G|G1.5 D.5 D d|^c d e A|d4"],
 ["battle","Battle Hymn of the Republic","Anthems",1862,4,.5,112,-2,"brass","G3 F E3 G|c3 d e2 c2|A3 B c3 B|c2 A2 G4|G3 F E3 G|c3 d e2 c2"],
 ["dawnmarch","When Johnny Comes Marching Home","Anthems",1863,3,.5,184,0,"flute","E|A2 A A2 B|c2 B c3|A2 A A2 B|c2 A c3|c2 c c2 d|e2 d e3","m"],
 // Holiday
 ["jingle","Jingle Bells","Holiday",1857,4,.5,192,0,"bell","E2 E2 E4|E2 E2 E4|E2 G2 C3 D|E8|F2 F2 F3 F|F2 E2 E2 E E|E2 D2 D2 E2|D4 G4"],
 ["halls","Deck the Halls","Holiday",1862,4,.5,144,5,"bell","G3 F E2 D2|C2 D2 E2 C2|D E F D E3 D|C2 B,2 C4|G3 F E2 D2|C2 D2 E2 C2|D E F D E3 D|C2 B,2 C4|D3 E F2 D2|E3 F G2 D2|E ^F G2 A B c2|B2 A2 G4"],
 ["wish","We Wish You a Merry Christmas","Holiday",1850,3,.5,176,7,"bell","G,2|C2 C D C B,|A,2 A,2 A,2|D2 D E D C|B,2 G,2 G,2|E2 E F E D|C2 A,2 G, G,|A,2 D2 B,2|C6"],
 ["silent","Silent Night","Holiday",1818,3,.5,96,-2,"organ","G3 A G2|E6|G3 A G2|E6|d4 d2|B6|c4 c2|G6|A4 A2|c3 B A2|G3 A G2|E6"],
 ["joy","Joy to the World","Holiday",1839,4,.5,144,2,"brass","c4 B3 A|G6 F2|E4 D4|C6 G2|A6 A2|B6 B2|c8"],
 ["faithful","O Come, All Ye Faithful","Holiday",1751,4,.5,116,7,"organ","C2|C4 G,2 C2|D4 G,4|E2 D2 E2 F2|E4 D2 C2|C4 B,2 A,2|B,2 C2 D2 E2|B,4 A,3 G,|G,8"],
 ["wenceslas","Good King Wenceslas","Holiday",1853,4,1,138,7,"flute","C C C D|C C G,2|A, G, A, B,|C2 C2|C C C D|C C G,2|A, G, A, B,|C2 C2"],
 ["merry","God Rest Ye Merry, Gentlemen","Holiday",1760,4,1,144,7,"organ","A,|A, E E D|C B, A, G,|A, B, C D|E3 A,|A, E E D|C B, A, G,|A, B, C D|E4","m"],
 ["herald","Hark! The Herald Angels Sing","Holiday",1840,4,1,116,2,"brass","C F F1.5 E.5|F A A G|c c c1.5 _B.5|A G A2","F"],
 ["noel","The First Noel","Holiday",1833,3,1,104,2,"bell","E.5 D.5|C1.5 D.5 E.5 F.5|G2 A.5 B.5|c B A|G2 A.5 B.5|c B A|G A B|c G F|E3"],
 ["angels","Angels We Have Heard on High","Holiday",1862,4,1,120,5,"bell","E E E G|G1.5 F.5 E2|E D E G|E1.5 D.5 C2|E E E G|G1.5 F.5 E2|E D E G|E1.5 D.5 C2"],
 ["tree","O Christmas Tree","Holiday",1824,3,1,116,2,"organ","C|F.75 F.25 F G|A.75 A.25 A1.5 A.5|G.5 A.5 _B E|G F C|F.75 F.25 F G|A.75 A.25 A1.5 A.5|G.5 A.5 _B E|G F2","F"],
 ["auld","Auld Lang Syne","Holiday",1788,4,.5,108,2,"brass","C2|F3 F F2 A2|G3 F G2 A2|F3 F A2 c2|d6 d2|c3 A A2 F2|G3 F G2 A2|F3 D D2 C2|F8","F"],
 // Classical
 ["ode","Ode to Joy","Classical",1824,4,.5,132,2,"brass","E2 E2 F2 G2|G2 F2 E2 D2|C2 C2 D2 E2|E3 D D4|E2 E2 F2 G2|G2 F2 E2 D2|C2 C2 D2 E2|D3 C C4"],
 ["elise","Für Elise","Classical",1810,1.5,.25,76,0,"piano","e ^d|e ^d e B =d c|A2 z C E A|B2 z E ^G B|c2 z E e ^d|e ^d e B =d c|A2 z C E A|B2 z E c B|A6","m"],
 ["fifth","Beethoven's Fifth Symphony","Classical",1808,2,.5,176,0,"brass","z G G G|_E4|z F F F|D4|z G G G|_E _A _A _A|G _e _e _e|c4","c"],
 ["nacht","Eine kleine Nachtmusik","Classical",1787,4,.5,138,0,"piano","G2 z D G2 z D|G D G B d4|c2 z A c2 z A|c A ^F A D4","G"],
 ["tell","William Tell Overture","Classical",1829,2,.25,144,0,"brass","D D|D2 D D D2 D D|G2 A2 B2 D D|D2 D D G2 B B|A2 ^F2 D2 D D|D2 D D D2 D D|G2 A2 B2 G B|d4 c B A G","G"],
 ["danube","The Blue Danube","Classical",1866,3,1,172,0,"piano","D|D ^F A|A z a|a z ^f|^f z D|D ^F A|A z a|a z g|g z ^C|^C E B|B z b|b z g|g z ^C|^C E B|B z b|b z ^f|^f z2","D"],
 ["toreador","Toreador Song (Carmen)","Classical",1875,4,.5,116,0,"brass","c2 d1.5 c.5 A2 A2|A1.5 G.5 A1.5 _B.5 A4|_B2 G1.5 c.5 A4|F2 D1.5 G.5 C4","F"],
 ["hall","In the Hall of the Mountain King","Classical",1875,4,.5,138,2,"piano","A, B, C D E C E2|^D B, ^D2 D _B, D2|A, B, C D E C E A|G E C E G4","m"],
 ["swan","Swan Lake","Classical",1876,4,.5,96,2,"flute","e4 A B c d|e3 c e3 c|e3 A c A F c|A4 z d c B|e4 A B c d|e3 c e3 c|e3 A c A F c|A8","m"],
 ["canon","Pachelbel's Canon in D","Classical",1694,4,1,84,0,"piano","^f2 e2|d2 ^c2|B2 A2|B2 ^c2|d ^f a g|^f d ^f e|d B d A|G B A G","D"],
 ["spring","Spring (The Four Seasons)","Classical",1725,4,.5,108,4,"flute","C2|E2 E2 E2 D C|G6 G F|E2 E2 E2 D C|G6 G F|E2 F G F2 E2|D2 B,2 G,2 z2"],
 ["bridal","Bridal Chorus (Here Comes the Bride)","Classical",1850,4,.5,96,2,"organ","C4 F3 F|F8|C4 G3 E|F8|C4 F3 _B|_B4 A3 G|F4 E3 F|G8","F"],
 // Party
 ["entertainer","The Entertainer","Party",1902,2,.25,84,0,"piano","D ^D|E c2 E c2 E c|c4 z c d ^d|e c d e2 B d2|c6 D ^D|E c2 E c2 E c|c4 z2 A G|^F A c e2 d c A|d8"],
 ["ballgame","Take Me Out to the Ball Game","Party",1908,3,1,184,0,"organ","C2 c|A G E|G3|D3|C2 c|A G E|G3|G3|A ^G A|E F G|A2 F|D3|A2 A|A B c|d B A|G E D"],
 ["daisy","Daisy Bell (Bicycle Built for Two)","Party",1892,3,1,184,2,"organ","G3|E3|C3|G,3|A, B, C|A,2 C|G,3|z3|D3|G3|E3|C3|A, B, C|D2 E|D3"],
 ["birthday","Happy Birthday to You","Party",1912,3,1,126,5,"piano","G,.75 G,.25|A, G, C|B,2 G,.75 G,.25|A, G, D|C2 G,.75 G,.25|G E C|B, A, F.75 F.25|E C D|C3"],
 ["jolly","For He's a Jolly Good Fellow","Party",1870,3,.5,184,5,"brass","C|E2 E E D E|F3 E2 E|D2 D D C D|E3 C2 D|E2 E E D E|F3 A2 A|G2 G F2 D|C6"],
].map(([id,title,genre,year,bar,u,bpm,tr,tone,abc,key])=>({id,title,genre,year,bar,u,bpm,tr,tone,abc,key:key||"C"}));

// Other names people may type for the same tune.
const AKA={twinkle:["Alphabet Song","ABCs","Baa Baa Black Sheep"],jacques:["Are You Sleeping","Brother John"],spider:["Eensy Weensy Spider","Incy Wincy Spider"],lullaby:["Lullaby","Cradle Song","Lullaby and Goodnight"],
 swanee:["Old Folks at Home","Way Down Upon the Swanee River"],greensleeves:["What Child Is This"],auralee:["Love Me Tender"],danny:["Londonderry Air"],mycountry:["America","God Save the King","God Save the Queen"],banner:["National Anthem","Oh Say Can You See"],
 battle:["Glory Glory Hallelujah"],dawnmarch:["The Ants Go Marching"],fifth:["Beethoven's 5th","Beethoven 5","Symphony No 5","Fifth Symphony"],nacht:["A Little Night Music"],ode:["Joyful Joyful We Adore Thee","Beethoven's Ninth"],tell:["Lone Ranger"],danube:["Blue Danube Waltz"],
 toreador:["Carmen"],canon:["Canon in D","Pachelbel"],spring:["Vivaldi Spring","Four Seasons"],hall:["Hall of the Mountain King"],bridal:["Here Comes the Bride","Wedding March"],faithful:["Adeste Fideles"],tree:["O Tannenbaum"],halls:["Fa La La La La"],
 jolly:["The Bear Went Over the Mountain"],daisy:["Daisy Daisy"],swan:["Swan Lake Theme"],grace:["Amazing Grace How Sweet the Sound"],macdonald:["Old McDonald","E I E I O"],mountain:["She'll Be Coming Round the Mountain When She Comes"]};
SONGS.forEach(s=>s.aka=AKA[s.id]);

// The real choices. They need real songs, so this version only shows them.
const GENRES_REAL = ["Country","Rap","Hip-Hop","EDM","Dance","Party","Alternative","Rock","Metal","Hard Metal","Girl Singers Only (All Genres)","Boy Singers Only (All Genres)"];
const ERAS = ["70s","80s","90s","00s","10s","20s","Current"]; // used once real songs are in

function parseSong(s){
  const semi={C:0,D:2,E:4,F:5,G:7,A:9,B:11}, notes=[], bars=[];
  let t=0;
  for(const b of s.abc.split("|")){
    bars.push(t);
    for(const k of b.trim().split(/\s+/)){
      const m=/^([\^_=]?)([A-Ga-gz])(,?)([\d.]*)$/.exec(k);
      if(!m) throw new Error(s.id+": bad note "+k);
      const d=(m[4]?+m[4]:1)*s.u;
      if(m[2]!=="z"){
        const up=m[2].toUpperCase();
        notes.push({t,d,p:60+semi[up]+(m[2]!==up?12:0)-(m[3]?12:0)+(m[1]==="^"?1:m[1]==="_"?-1:0)});
      }
      t+=d;
    }
  }
  return {notes,bars,len:t};
}
if(typeof module!=="undefined") module.exports={SONGS,ERAS,parseSong};
