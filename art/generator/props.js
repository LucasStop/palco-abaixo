// Objetos e peças. Origem no chão (y = 0). A boia tem o topo em y = 0, onde se pisa.
async function prop(name,build){ await start(name); const g=group(name,[0,0,0]); const cs=[]; await build(g,cs); skin(name,cs); await save(name); }
const weave = c => (f,x,y,w,h)=>{ const v=shade(c)(f,x,y,w,h); return (x+y)%2?v:mul(v,.94); };

await prop('saco', (g,cs) => {
  const SELO=['.ooo.','o...o','o.o.o','o...o','.ooo.'];
  const pano=(f,x,y,w,h)=>(f==='north'||f==='south')&&stamp(SELO,{o:P.vermelho},x,y,Math.floor((w-5)/2),2)||weave(P.saco)(f,x,y,w,h);
  octagon(cs,g,'base',5,0,2,weave(P.saco)); octagon(cs,g,'barriga',5.8,2,5,pano); octagon(cs,g,'ombro',4.4,7,1.5,weave(P.saco));
  octagon(cs,g,'corda',2.2,8.5,1.2,()=>P.vermelho); octagon(cs,g,'boca',3.6,9.7,1.8,(f,x,y,w,h)=>f==='up'&&x>1&&y>1&&x<w-2&&y<h-2?mul(P.saco,.55):weave(P.saco)(f,x,y,w,h)); });

// Boia de praia de 1 m de raio, para as quatro pontas do estrado.
await prop('boia', (g,cs) => { const gomo=(f,x,y,w,h)=>{ const v=Math.floor((x+2)/4)%2?P.vermelho:P.creme; return f==='down'?mul(v,.6):y===h-1?mul(v,.8):v; };
  for(let i=0;i<8;i++) cs.push(cube(g,'gomo'+i,[-4.4,-6,-10.5],[8.8,5,4.6],(f,x,y,w,h)=>f==='down'?mul(i%2?P.vermelho:P.creme,.6):y>=h-1&&f!=='up'?mul(i%2?P.vermelho:P.creme,.8):i%2?P.vermelho:P.creme,[0,i*45,0],[0,0,0])); });

await prop('guarda_sol', (g,cs) => { cs.push(cube(g,'cabo',[-.7,0,-.7],[1.4,34,1.4],shade(P.madeira)));
  const pano=(f,x,y,w,h)=>{ const v=Math.floor(x/4)%2?P.creme:P.vermelho; return f==='down'?mul(v,.7):v; };
  octagon(cs,g,'aba',17,30,2,pano); octagon(cs,g,'meio',11.5,32,2,pano); octagon(cs,g,'topo',5.5,34,2,()=>P.vermelho); cs.push(cube(g,'ponta',[-1,36,-1],[2,2,2],()=>P.amarelo)); });

await prop('farol', (g,cs) => { const faixa=(f,x,y,w,h)=>{ const v=Math.floor(y/14)%2?P.vermelho:P.creme; return x>w-4?mul(v,.85):v; };
  octagon(cs,g,'pe',15,0,6,shade('#8B8594')); octagon(cs,g,'torre',11,6,70,faixa); octagon(cs,g,'varanda',14,76,3,()=>P.tinta); octagon(cs,g,'luz',8,79,11,(f,x,y,w,h)=>x%4===0?P.tinta:P.amarelo); octagon(cs,g,'teto',10,90,4,()=>P.vermelho); octagon(cs,g,'teto2',5,94,4,()=>P.vermelho2); });

// Pedaço da festa: bandeirinha grande com um botão dourado.
await prop('pedaco', (g,cs) => { cs.push(cube(g,'pano',[-5,3,-.8],[10,10,1.6],chita(P.amarelo,P.vermelho,P.creme)), cube(g,'pe_l',[-5,0,-.8],[3.4,3,1.6],()=>P.amarelo), cube(g,'pe_r',[1.6,0,-.8],[3.4,3,1.6],()=>P.amarelo), cube(g,'barra',[-6.5,13,-1],[13,1.6,2],()=>P.madeira)); });
