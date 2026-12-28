// Entirely local vector artwork. No embedded images, external fonts, HTTP or user data.
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {gzipSync} from 'node:zlib';
import {artKeys,artInfo} from '../src/v3/art.mjs';
import tarot from '../data/tarot25-art-contract07.json' with {type:'json'};

const metal = 'url(#metal)', gold = '#efd5a0', pale = '#fff4ce', shade = '#0c1a2b';
const inks = ['#329592','#ab5570','#5974ba','#528765','#96547e','#ae714d'];
const tints = ['#89ebda','#ffac92','#b5dbff','#afe1bb','#ffb8e2','#ffcd8b'];
const accent = 'url(#accent)', hatch='url(#hatch)';
const times=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('');
const circ=(x,y,r,fill='none',stroke=gold,w=3)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${w}"/>`;
const ellipse=(x,y,a,b,fill='none',stroke=gold,w=3)=>`<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${fill}" stroke="${stroke}" stroke-width="${w}"/>`;
const line=(d,fill='none',stroke=gold,w=3)=>`<path d="${d}" fill="${fill}" stroke="${stroke}" stroke-width="${w}"/>`;
const shift=(x,y,icon,scale=1,angle=0)=>`<g transform="translate(${x} ${y}) rotate(${angle}) scale(${scale})">${icon}</g>`;
const mirror=shape=>shape+`<g transform="scale(-1 1)">${shape}</g>`;
const spin=(n,build)=>times(n,i=>shift(0,0,build(i),1,i*360/n));
const rad=a=>a*Math.PI/180;
const polar=(r,a)=>[Math.round(r*Math.sin(rad(a))),Math.round(-r*Math.cos(rad(a)))].join(' ');
const poly=(n,r,fill='none',stroke=gold,w=3,a=0)=>line('M'+times(n,i=>polar(r,i*360/n+a)+' ')+'Z',fill,stroke,w);
const star=(x,y,r,n=4,fill=metal)=>shift(x,y,line('M'+times(n*2,i=>polar(i%2?r*.29:r,i*180/n)+' ')+'Z',fill,'none'));
const text=(x,y,s,size,spacing=2,fill=pale)=>`<text x="${x}" y="${y}" fill="${fill}" text-anchor="middle" font-family="Georgia,DejaVu Serif,serif" font-size="${size}" letter-spacing="${spacing}">${s}</text>`;
const hatchShape = d => line(d,accent)+line(d,hatch,'none');
const dot=(x,y,r=5)=>circ(x,y,r,gold,'none');
const moon = line('M80 -125 A150 150 0 1 0 125 99 Q-95 35 80 -125Z',metal,pale,2);
const leaf = line('M0 0 Q-52 -42 0 -90 Q40 -40 0 0Z',accent)+line('M0 0 V-75');
const wreath = mirror(line('M-12 238 Q-250 207 -240 -34')+
  times(8,i=>{
    const t=i/8;
    return shift(-32-206*Math.sin(1.52*t),236-262*(1-Math.cos(1.52*t)),leaf,.63,-86+80*t);
  })+times(6,i=>shift(-65-141*Math.sin(i*.28),230-191*(1-Math.cos(i*.28)),leaf,.5,-42+83*i/6)));
const iris = circ(0,0,160,accent)+circ(0,0,148,shade)+spin(18,i=>line('M0 -146 L6 -110 L0 -102 L-6 -110Z',i%2?hatch:metal))+circ(0,0,90,accent)+star(0,0,74,8);
const book = mirror(hatchShape('M0 -75 Q-75 -138 -200 -97 V118 Q-98 85 0 147Z')+
  line('M0 -75 Q-96 -113 -177 -77 V94 Q-86 62 0 128Z',shade)+
  times(6,i=>line(`M-145 ${i*21-47} q42 -10 ${i===5?65:108} 6`,'none',gold,2)))+
  line('M0 -70V135', 'none', gold,6)+circ(0,122,38,accent)+star(0,122,26,5);
const compass = spin(8,i=>line('M0 -222 L18 -36 L0 -19 L-18 -36Z',i%2?accent:metal))+circ(0,0,51,shade)+star(0,0,32,8);
const card = line('M-55 -93 H55 V93 H-55Z',shade)+line('M-46 -82 H46 V82 H-46Z',hatch)+star(0,0,43,6);
const crown = line('M-128 -68 L-66 -19 L0 -84 L66 -19 L128 -68 L106 51 H-106Z',accent)+
  line('M-106 20 H106 M-106 36 H106')+star(0,-22,33)+mirror(dot(-128,-68,10)+star(-72,-4,12))+dot(0,-84,10);

function face(id) {
  const archivist = id==='gideon', keeper = id==='thalia', hidden=id==='consultant';
  const coat = hatchShape('M-214 249 Q-207 151 -77 128 L-57 53 H57 L77 128 Q212 150 214 249Z')+
    line('M-80 120 L0 229 L80 120 L0 145Z',metal)+
    mirror(line('M-157 152 L-103 197 L-141 200 L-60 249 H0 L-79 122Z',shade))+
    (id==='percival'?mirror(line('M-56 151 L-157 46 L-106 186 L0 244 Z',accent)) : '')+star(0,179,30,6);
  const hair = keeper ? line('M-114 -113 Q-193 30 -135 143 Q-75 95 -68 45 H65 Q83 98 152 136 Q174 -111 117 -132Z',shade)+circ(96,-160,66,accent) : '';
  const head = line('M-95 -118 Q0 -190 95 -118 L88 -12 Q74 64 12 103 H-12 Q-77 63 -88 -12Z',shade)+
    line('M0 -141 Q47 -144 95 -118 L88 -12 Q74 63 12 103 H0L0 44 L-18 26 L0 -22Z',accent,'none')+
    mirror(line('M-82 -38 Q-57 -62 -20 -38 M-66 -21 Q-48 -27 -30 -19', 'none', gold,4))+
    line('M0 -30L-14 15L0 23H11 M-20 45 Q0 51 20 45')+
    (archivist ? mirror(circ(-49,-19,31,hatch,pale,5))+line('M-17 -20H17','none',pale,4)+line('M-84 1Q0 143 84 1 Q84 98 0 129 Q-84 91 -84 1Z',hatch) : '')+
    (keeper ? mirror(star(96,26,19)) : '');
  const top = hidden ?
    line('M-92 -173H92L132 -54Q280 -36 187 1Q0 48 -187 1Q-280 -36 -132 -54Z',shade)+
    line('M-128 -82 Q0 -51 128 -82 L133 -55 Q0 -24 -133 -55Z',metal)+
    line('M-191 -2Q0 -63 191 -2','none',gold,1)+star(86,-64,23) :
    line('M-95 -44 Q-149 -179 -55 -179 Q77 -232 118 -148 L96 -53 Q74 -73 62 -121 Q-13 -71 -85 -94Z',hatch)+
    (keeper?star(81,-147,50,6):line('M-83 -127Q0 -162 45 -146 M-79 -149Q41 -186 77 -154'));
  const backdrop = keeper?times(7,i=>shift(0,0,shift(0,-175,card),1,42*(i-3))) : archivist?
    mirror(times(6,i=>line(`M${-228+i*29} 112 V${-130+i%3*25} h23 V107Z`,i%2?hatch:shade))+line('M-260 112H0','none',metal,12)):
    id==='percival'?compass:circ(0,0,188,hatch);
  return backdrop+hair+coat+head+top;
}

function service(id) {
  if (id==='bureau') return wreath+shift(44,-85,star(0,0,131,8)+circ(0,0,52,shade)+star(0,0,40,4))+shift(-20,26,moon,.86,-11);
  if (id==='portrait') return line('M-21 54 L-36 220 Q0 263 36 220 L21 54Z',accent)+
    shift(0,-63,poly(10,188,metal)+poly(10,175,hatch)+poly(10,156,shade)+
      line('M-120 46 L-64 -56 L24 -30 L67 -113 L108 24 L-21 101Z',accent)+
      star(-120,46,27)+star(-64,-56,39)+star(24,-30,31)+star(67,-113,37)+star(108,24,32)+star(-21,101,42));
  if (id==='pair') return mirror(shift(-70,0,ellipse(0,0,117,207,hatch,metal,6)+circ(0,-202,27,accent),1,31))+
    circ(0,0,82,shade)+star(0,0,68,8)+circ(0,0,16,shade);
  if (id==='archive') return line('M-203 185V-40 A203 203 0 0 1 203 -40 V185 M-184 185V-40 A184 184 0 0 1 184 -40 V185')+
    star(0,-135,63,8)+shift(0,67,book);
  if (id==='natal') return circ(0,0,208,shade)+spin(12,i=>line('M0 -208 V-131')+star(45,-168,14,i%2?4:6))+
    circ(0,0,132,hatch)+line('M-125 -36L85 98L-7 -130L-125 -36 M-9 130 L87 -99 L130 4Z')+
    shift(0,0,line('M-247 0H247M195 -22L247 0L195 22Z',metal,pale,5),1,-15);
  if (id==='moon') return shift(0,-51,moon,1.14)+star(95,-110,61,6)+
    times(7,i=>shift((i-3)*50,177-(i-3)**2*2,circ(0,0,20,i===3?metal:shade)+
      (i===3?'':shift(0,0,moon,.05+Math.min(i,6-i)*.031,i<3?0:180))));
  if (id==='registry') return poly(6,209,accent)+poly(6,196,hatch)+poly(6,158,shade)+
    spin(6,()=>star(0,-179,17,6))+text(0,48,'VI',132,4)+line('M-71 73H71');
  if (!id.startsWith('advice-')) return face(id);
  const rare=id.endsWith('rare'), special=id.endsWith('special');
  const decoration=special?wreath:rare?spin(24,i=>[1,23].includes(i)?'':line('M-4 -220 L0 -193 L4 -220Z',accent)):'';
  const steam=times(3,i=>shift(49*(i-1),0,line('M0 -59 C38 -89 -38 -110 0 -138','none',gold,3)));
  const bowl=special?line('M-133 -38Q-162 23 -84 94 H84Q162 23 133 -38Z',hatch):
    rare?line('M-83 -58 Q-131 -30 -125 26 Q-155 -42 -196 -58 H-224 Q-178 -31 -158 42 Q-137 116 0 102 Q133 112 117 0 Q104 -49 83 -58Z',hatch):
    line('M-129 -39 Q-117 99 0 105 Q117 99 129 -39Z',hatch);
  const handle=line('M105 -24Q215 -67 195 5Q181 43 95 64','none',gold,13);
  const lid=line('M-112 -39 Q-82 -88 0 -88 Q82 -88 112 -39 Z',accent)+circ(0,-98,18,metal);
  const table=ellipse(0,118,175,20,shade)+ellipse(0,111,145,12,accent);
  const stars=special?3:rare?2:1;
  return decoration+times(stars,i=>star(77*(i-(stars-1)/2),-174,30,6))+
    shift(0,21,table+(special?mirror(handle):handle)+bowl+(rare||special?lid:steam+ellipse(0,-39,129,12,shade))+
      line('M-85 96H85','none',gold,9)+star(0,25,45,6),special?.83:rare?.84:1);
}


const sword = line('M-24 69V-116L0 -167L24 -116V69Z',accent)+line('M0 -151V69')+
  line('M-78 62H78V80H15V131H-15V80H-78Z',metal)+circ(0,131,17,shade)+star(0,131,13,4);
const cup = line('M-122 -119H122Q123 24 12 44V113L85 136H-85L-12 113V44Q-123 24 -122 -119Z',accent)+
  ellipse(0,-119,122,16,shade)+star(0,-41,48,6)+line('M-68 130H68 M-18 49H18');
const wand = line('M-13 146L-17 -116L0 -164L17 -116L13 146Z',metal)+
  shift(12,-58,leaf,.89,46)+shift(-12,-6,leaf,.96,-55)+shift(8,72,leaf,.78,62)+star(0,-153,27);
const coin = circ(0,0,137,accent)+circ(0,0,126,hatch)+circ(0,0,111,shade)+
  line('M'+times(5,i=>polar(107,i*144)+' ')+'Z','none',metal,10);
const eye = line('M-215 0 Q0 -215 215 0 Q0 215 -215 0Z',shade)+shift(0,0,iris,.65);
const wings = mirror(line('M0 78Q-78 43 -232 -108Q-247 -45 -206 7L-215 11Q-198 49 -161 60L-169 69Q-128 103 0 108Z',hatch)+
  line('M-186 -29L-49 69 M-154 31L-68 72'));
const bolt = line('M-77 -219H26L-5 -96H77L-68 95L-31 -39H-113Z',metal,pale,3);
const ray = spin(12,()=>line('M0 -229L18 -111H-18Z',metal));
const scales = line('M0 155V-155M-187 -87H187M-69 161H69','none',metal,12)+star(0,-156,49,6)+
  mirror(line('M-141 -83L-219 39H-63Z')+line('M-219 39H-63Q-141 174 -219 39Z',accent));
const keyShape=circ(0,-87,59,accent)+circ(0,-87,33,shade)+
  line('M-12 -31V155H-69V129H-46V106H-69V81H-12 M-12 -31H14V155H-12',metal);
const chain=times(7,i=>shift(0,60+Math.sin(i*Math.PI/6)*91,shift(-195+i*65,0,ellipse(0,0,46,23,'none',gold,9),1,34-i*11)));
const peak=line('M-207 132L-61 -81L41 35L116 -17L223 132Z',accent)+line('M-115 -4L-61 -81L-5 -18L-47 -36L-75 -19Z',metal);

function majorDesign(n) {
  switch(n) {
    case 0: return peak+shift(33,-63,wand,.89,44)+shift(-105,-131,star(0,0,69,8));
    case 1: return line('M0 -132C-172 -280 -185 15 0 -132C176 -280 185 15 0 -132Z','none',metal,10)+
      shift(-118,68,wand,.67,-20)+shift(114,68,sword,.67,20)+shift(0,0,cup,.39)+shift(0,128,coin,.38);
    case 2: return mirror(line('M-194 -129H-136V125H-194Z',accent)+line('M-207 -132H-123M-207 128H-123','none',gold,10))+
      shift(0,-94,moon,.68)+shift(0,91,book,.66);
    case 3: return wreath+shift(0,-104,crown,1.11)+circ(0,29,63,accent)+line('M0 93V177M-46 137H46','none',gold,12)+star(0,29,48,6);
    case 4: return shift(0,-116,crown,1.23)+mirror(shift(-108,54,sword,.74,-11))+poly(4,71,accent)+star(0,0,56);
    case 5: return shift(0,-142,crown)+mirror(shift(0,45,keyShape,1.11,48))+circ(0,45,22,shade)+star(0,45,18);
    case 6: return service('pair')+wings+line('M0 -18 C-149 -168 -171 4 0 107 C171 4 149 -168 0 -18Z',accent)+star(0,21,37);
    case 7: return line('M-182 -141H181L155 65H-155Z',hatch)+line('M-170 -140Q0 -266 170 -140Z',accent)+star(0,-45,76,8)+
      mirror(shift(-112,97,iris,.54));
    case 8: return spin(18,()=>line('M0 -216L44 -94L-44 -94Z',accent))+
      line('M-119 -65 L0 -120 L119 -65 L76 86 L0 133 L-76 86Z',shade)+
      mirror(line('M-85 -29L-24 -14L-39 -1Z',metal)+line('M0 48Q-12 89 -52 65'))+line('M-27 20H27L0 52Z',metal);
    case 9: return circ(0,-137,55)+line('M-85 -89H85V137H-85Z',accent)+line('M-121 -89L0 -148L121 -89Z M-106 137H106V159H-106Z',metal)+star(0,17,82,6);
    case 10:return circ(0,0,211,hatch)+circ(0,0,155,shade)+spin(8,()=>line('M0 -150V-14','none',metal,9)+star(0,-184,22))+circ(0,0,50,accent);
    case 11:return shift(0,0,sword,1.2)+scales;
    case 12:return line('M-155 -155H155M0 -155V-75','none',metal,14)+shift(0,12,poly(3,153,hatch)+star(0,0,91,6),1,180)+
      circ(0,153,48,shade)+star(0,153,32,8);
    case 13:return shift(0,-51,moon,.93,39)+shift(0,93,leaf,1.3,21)+shift(0,113,leaf,1.18,-58)+line('M0 177V49','none',gold,4);
    case 14:return shift(-92,-71,cup,.75,48)+shift(100,99,cup,.72,0)+
      line('M-9 -139Q118 -166 95 10 M-7 -119Q82 -140 81 8 M-4 -155Q141 -196 113 7');
    case 15:return mirror(line('M-167 -169Q-161 -91 -53 -101L-89 -18Q-201 -63 -167 -169Z',accent))+shift(0,-20,coin,.83,180)+chain;
    case 16:return line('M-101 172L-81 -96L0 -29L39 -115L95 -51L112 172Z',accent)+
      line('M-62 9H-22V58H-62Z M21 69H62V117H21Z',shade)+shift(24,1,bolt,1,-15)+star(125,-82,39,6);
    case 17:return spin(7,()=>star(0,-198,31,8))+star(0,0,162,8)+star(0,0,83,8,shade)+star(0,0,50,4);
    case 18:return shift(-31,-49,moon,1.15)+star(92,-110,57,6)+times(3,i=>line(`M-166 ${103+i*25} q38 -44 83 0 t83 0 t83 0 t83 0`));
    case 19:return ray+circ(0,0,123,metal)+circ(0,0,113,accent)+shift(0,0,eye,.48);
    case 20:return shift(0,-92,wings)+shift(0,-103,iris,.49)+shift(0,90,compass,.68);
    case 21:return wreath+shift(0,-39,circ(0,0,163,accent)+ellipse(0,0,162,66)+ellipse(0,0,72,162)+line('M0 -162V162M-162 0H162')+star(0,0,76,8));
    default:throw Error('ART_MAJOR');
  }
}

function minorDesign(suit,rank) {
  const mark={cups:cup,swords:sword,wands:wand,pentacles:coin}[suit];
  if(rank==='ace') return wreath+shift(0,-28,mark,1.17);
  if(!Number.isFinite(Number(rank))) {
    const court={
      page:shift(0,-105,book,.62),
      knight:mirror(shift(-38,-69,wings,.71))+poly(5,87,hatch),
      queen:shift(0,-116,crown,.96)+wreath,
      king:shift(0,-137,crown,1.18)+mirror(shift(-141,30,sword,.81)),
    };
    return court[rank]+shift(0,77,mark,.84);
  }
  const n=Number(rank);
  const count=n%2===1?n-1:n;
  const scale=n<=3?.58:n<=5?.49:n<=7?.38:.31;
  return (n%2?shift(0,0,mark,scale):'')+times(count,i=>{
    const theta=rad((i+(count===4?.5:0))*360/count+90);
    const radius=n===2?121:172;
    return shift(Math.round(radius*Math.sin(theta)),Math.round(radius*Math.cos(theta)),mark,scale);
  });
}

export function deck() {
  return tarot.map(({card_id,name_ru},i)=>{
    const [suit,rank]=card_id.split('-');
    const isMajor=suit==='major';
    const drawing=isMajor?majorDesign(Number(rank)):minorDesign(suit,rank);
    const series=isMajor?'СТАРШИЕ АРКАНЫ':'МЛАДШИЕ АРКАНЫ';
    const color={cups:2,swords:0,wands:1,pentacles:3}[suit]??i%6;
    const asset_id='tarot-'+card_id, art_id='astra.v3.1.'+asset_id;
    const alt_text=name_ru+'. Символическая гравюра из серии «Астра».';
    const svg=render(asset_id,name_ru,alt_text,series,isMajor?rank:String(i-21).padStart(2,'0'),drawing,color);
    return {asset_id,art_id,title:name_ru,alt_text,rarity:null,card_id,svg};
  });
}

function render(key,title,alt,series,number,drawing,color) {
  const ink=inks[color], tint=tints[color];
  const etoiles = times(95,i=>{
    const x=Math.sin(91*i)*320,y=Math.cos(29*i)*320;
    return x*x+y*y<289**2?dot(Math.round(x),Math.round(y),1+i%3):'';
  });
  const border = '<rect x="22" y="22" width="796" height="1056" fill="none" stroke="#efd5a0" stroke-width="2"/>'+
    '<rect x="35" y="35" width="770" height="1030" fill="none" stroke="#efd5a0" stroke-width="1"/>'+
    times(4,i=>shift(i%2?805:35,i>1?1065:35,star(0,0,21)+circ(0,0,10,shade)+dot(0,0,4)));
  const seal=spin(4,()=>line('M0 -346 L17 -319 L0 -288 L-17 -319Z',metal)+circ(0,-320,7,shade));
  const sky=circ(0,0,301,'url(#sky)',metal,3)+circ(0,0,307,'none',metal,1)+circ(0,0,330,'none',metal,1)+
    spin(96,i=>line('M0 -328V'+(i%4?-319:-310),'none',i%4?gold:pale,i%4?1:3))+seal+
    etoiles+circ(0,0,267,'none',tint,1);
  const letterSize=Math.min(56,Math.floor(1090/(title.length+1)));
  return `<svg xmlns="http://www.w3.org/2000/svg" width="840" height="1100" viewBox="0 0 840 1100" stroke-linejoin="round" stroke-linecap="round">
<title>${title}</title><desc>${alt}</desc>
<defs>
<linearGradient id="metal" x1="0" y1="0" x2="0.77" y2="1"><stop stop-color="#fff6cb"/><stop offset="0.5" stop-color="#ebc37f"/><stop offset="1" stop-color="#ae6c41"/></linearGradient>
<linearGradient id="accent" x1="0" y1="0" x2="0.3" y2="1"><stop stop-color="${tint}"/><stop offset="0.48" stop-color="${ink}"/><stop offset="1" stop-color="#102739"/></linearGradient>
<radialGradient id="sky"><stop stop-color="${ink}"/><stop offset="0.91" stop-color="#0c1828"/><stop offset="1" stop-color="#111f31"/></radialGradient>
<pattern id="hatch" width="10" height="10" patternUnits="userSpaceOnUse"><path d="M0 10L10 0" stroke="${gold}" stroke-width="1.4" opacity="0.48"/></pattern>
<pattern id="paper" width="6" height="6" patternUnits="userSpaceOnUse"><circle cx="3" cy="3" r="0.7" fill="${tint}" opacity="0.17"/></pattern>
<clipPath id="medallion"><circle r="267"/></clipPath>
</defs>
<rect width="840" height="1100" fill="#0b1625"/><rect width="840" height="1100" fill="url(#paper)"/>
${border}
${text(427,108,'А С Т Р А',36,9,gold)}
${shift(420,95,mirror(line('M-305 0H-182','none',gold,1)+star(-163,0,14,4)))}
${shift(420,476,sky+'<g clip-path="url(#medallion)">'+drawing+'</g>')}
${text(420,892,title,letterSize,1.3)}
${shift(420,936,mirror(line('M-285 0H-60','none',metal,1)+dot(-42,0,4))+star(0,0,21,4))}
${text(421,1004,series+'  ·  '+number,23,3,tint)}
</svg>`;
}

export function illustrations() {
  const palettes = [0,2,1,5,2,0,5,2,4,0,3,5,0,4];
  return artKeys.map((key,i)=>{
    const meta=artInfo(key);
    const number=String(i+1).padStart(2,'0');
    const series=i<6?'БЮРО СИМВОЛОВ':i<11?'ЛИЧНОЕ ДЕЛО':'СОВЕТ ЖИРНОГО';
    return {...meta,svg:render(key,meta.title,meta.alt_text,series,number,service(key),palettes[i])};
  });
}

async function publish(folder,images,includeDeck) {
  const sharp = images ? (await import('node:module')).createRequire(import.meta.url)('sharp') : null;
  const out = path.resolve(folder);
  fs.mkdirSync(out); // Never overwrite a collection or a private Telegram registry.
  const rows=[], inline={};
  for (const {svg,...meta} of [...illustrations(),...(includeDeck?deck():[])]) {
    const {asset_id:id} = meta;
    if (!/^[a-z0-9-]+$/.test(id)) throw Error('ART_KEY');
    const save = (name,contents) => fs.writeFileSync(path.join(out,name),contents,{flag:'wx'});
    const digest=bytes=>createHash('sha256').update(bytes).digest('hex');
    save(id+'.svg',svg);
    const hashes={svg_sha256:digest(svg)};
    if (images) {
      const jpg=await sharp(Buffer.from(svg)).jpeg({quality:90,mozjpeg:true}).toBuffer();
      save(id+'.jpg',jpg);
      hashes.jpeg_sha256=digest(jpg);
      if (artKeys.includes(id)) {
        const small=await sharp(Buffer.from(svg)).resize(412).jpeg({quality:73,mozjpeg:true}).toBuffer();
        inline[id]=small.toString('base64');
      }
    }
    rows.push({...meta,...hashes});
  }
  fs.writeFileSync(path.join(out,'manifest.json'),JSON.stringify(rows,null,2)+'\n',{flag:'wx'});
  if (images) {
    const preface='// Original local illustrations only. Rebuild with scripts/art3.mjs and sharp.\n';
    fs.writeFileSync(path.join(out,'plates.mjs'),preface+'export const plates3=Object.freeze('+JSON.stringify(inline,null,2)+');\n',{flag:'wx'});
  }
}

// Static Worker data only. The same upright plate serves both orientations,
// with orientation always shown explicitly in the Telegram caption.
export async function compactDeck3(sharp) {
  const source=deck(), rows={};
  for(const {svg,card_id,title} of source){
    const jpg=await sharp(Buffer.from(svg)).resize(320).jpeg({quality:69,mozjpeg:true}).toBuffer();
    rows[card_id]=[title,jpg.toString('base64')];
  }
  const module='// Generated offline by scripts/art3.mjs --deck-module. Original artwork.\n'+
    'export const deckPlates3=Object.freeze('+JSON.stringify(rows)+');\n';
  if(Object.keys(rows).length!==78 || gzipSync(module).length>1400000)throw Error('DECK_GENERATION_BUDGET');
  return module;
}

if(process.argv[1] && fileURLToPath(import.meta.url)===path.resolve(process.argv[1])) {
  const [, ,destination,...opts]=process.argv;
  if(destination && !destination.startsWith('-') && opts.length===1 && opts[0]==='--deck-module'){
    const sharp=(await import('node:module')).createRequire(import.meta.url)('sharp');
    fs.mkdirSync(destination);
    fs.writeFileSync(path.join(destination,'deck-plates.mjs'),await compactDeck3(sharp),{flag:'wx'});
  }else{
    if(!destination || destination.startsWith('-') || opts.some(x=>!['--jpeg','--deck'].includes(x))) {
      throw Error('node scripts/art3.mjs NEW_DIRECTORY [--jpeg] [--deck] or NEW_DIRECTORY --deck-module');
    }
    await publish(destination,opts.includes('--jpeg'),opts.includes('--deck'));
  }
}
