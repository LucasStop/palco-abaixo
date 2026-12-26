// Ajudantes comuns. Roda dentro do Blockbench; run.mjs junta os .js em uma função só.
// Unidades: 16 por metro. A frente é o norte (-Z).
const wait = ms => new Promise(r => setTimeout(r, ms));
const hex = h => [1,3,5].map(i => parseInt(h.slice(i,i+2),16));
const mul = (h,f) => '#'+hex(h).map(v => Math.max(0,Math.min(255,Math.round(v*f))).toString(16).padStart(2,'0')).join('');
const rnd = (x,y,s=0) => { let n = Math.sin(x*127.1+y*311.7+s*74.7)*43758.5453; return n-Math.floor(n); };
const P = {vermelho:'#D7263D',vermelho2:'#A81C30',amarelo:'#F9B233',verde:'#1F6F54',azul:'#1B5796',creme:'#FFF3DC',tinta:'#2B1A2F',
  pele1:'#B9764A',pele2:'#C98B5E',pele3:'#E9B28A',pele4:'#5E3826',cabelo:'#3D2322',rosa:'#E27A6E',madeira:'#B9783F',madeira2:'#8F5630',saco:'#D9B27A',corda:'#A67B45',metal:'#C9CED6',sola:'#4A2C28'};
const shade = c => (f,x,y,w,h) => f==='up'?mul(c,1.08):f==='down'?mul(c,.7): y===0&&h>3?mul(c,1.14): y===h-1&&h>3?mul(c,.82):c;
// Desenho de pixels: cada linha é um texto; '.' deixa a cor de baixo.
const stamp = (rows, colors, x, y, x0, y0) => { const c = (rows[y-y0]||'')[x-x0]; return c && c!=='.' ? colors[c] : null; };
const out = {};
async function start(name){ newProject(Formats.free); Project.name = name; await wait(300); }
function atlas(cubes, W=128){ let x=0,y=0,row=0,items=[];
  for(const c of cubes){ const s=c.size(); const d={north:[s[0],s[1]],south:[s[0],s[1]],east:[s[2],s[1]],west:[s[2],s[1]],up:[s[0],s[2]],down:[s[0],s[2]]};
    for(const f in d){ const w=Math.max(1,Math.round(d[f][0])),h=Math.max(1,Math.round(d[f][1])); if(x+w>W){x=0;y+=row;row=0;} items.push([c,f,x,y,w,h]); x+=w; row=Math.max(row,h);} }
  let H=16; while(H<y+row)H*=2; return {items,W,H}; }
function applyTex(name,W,H,draw){ const cv=document.createElement('canvas'); cv.width=W; cv.height=H; const g=cv.getContext('2d'); draw((x,y,c)=>{g.fillStyle=c;g.fillRect(x,y,1,1);});
  Project.texture_width=W; Project.texture_height=H; const t=new Texture({name:name+'.png'}).fromDataURL(cv.toDataURL()).add(false); t.uv_width=W; t.uv_height=H; return t; }
function skin(name,cubes){ const a=atlas(cubes); const t=applyTex(name,a.W,a.H,put=>{ for(const [c,f,x,y,w,h] of a.items) for(let j=0;j<h;j++)for(let i=0;i<w;i++) put(x+i,y+j,c._paint(f,i,j,w,h)); });
  for(const [c,f,x,y,w,h] of a.items){ c.faces[f].uv=[x,y,x+w,y+h]; c.faces[f].texture=t.uuid; } return t; }
const cube=(g,name,from,size,paint,rot,origin)=>{ const c=new Cube({name,from,to:from.map((v,i)=>v+size[i]),rotation:rot||[0,0,0],origin:origin||from.map((v,i)=>v+size[i]/2),box_uv:false,autouv:0}).addTo(g).init(); c._paint=paint; return c; };
const group=(name,origin,parent)=>{ const g=new Group({name,origin}).init(); if(parent) g.addTo(parent); return g; };
// Dois blocos cruzados fazem um octógono. O 0,02 evita que as tampas disputem o mesmo plano.
const octagon=(cs,g,n,r,y,h,p)=>{ const q=r*.62; cs.push(cube(g,n+'_a',[-r,y,-q],[2*r,h,2*q],p),cube(g,n+'_b',[-q,y+.02,-r],[2*q,h,2*r],p)); };
async function save(name){ Canvas.updateAll(); await wait(400); const glb=await Codecs.gltf.compile({encoding:'binary',scale:16,embed_textures:true,animations:true}); const b=new Uint8Array(glb); let s=''; for(let i=0;i<b.length;i+=8192)s+=String.fromCharCode(...b.subarray(i,i+8192)); out[name]={glb:btoa(s),bb:Codecs.project.compile()}; }
// Chita: flores grandes sobre cor viva. Só em pano e lona (DESIGN.md §3).
const FLOR=['..oo....','.occo...','occcco..','.occo...','..oo....','........','........','........'];
const chita = (base,petal,heart) => (f,x,y,w,h)=>{ const fx=((x+(Math.floor(y/8)%2)*4)%8+8)%8, c=FLOR[y%8][fx]; const v=c==='o'?petal:c==='c'?heart:base; return f==='down'?mul(v,.7):v; };
