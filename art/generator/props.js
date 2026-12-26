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

const planks=c=>(f,x,y,w,h)=> f==='down'?mul(c,.6):x===0||x===w-1||y===0||y===h-1?mul(c,.7):y%4===3?mul(c,.75):c;
await prop('caixa', (g,cs) => { const x=(f,i,j,w,h)=>f==='down'?mul(P.madeira,.6):i<2||j<2||i>=w-2||j>=h-2?P.madeira2:f!=='up'&&Math.abs(i-j)<=1?P.madeira2:j%3===1?mul(P.madeira,.85):mul(P.madeira,1.08);
  cs.push(cube(g,'caixa',[-6,0,-6],[12,12,12],x)); });

await prop('barril', (g,cs) => { const aduela=(f,x,y,w,h)=>f==='up'?(x%4===3?mul(P.madeira,.7):P.madeira):f==='down'?mul(P.madeira2,.6):x%4===3?mul(P.madeira2,.75):P.madeira2;
  octagon(cs,g,'base',6.6,0,3,aduela); octagon(cs,g,'aro_baixo',7.4,3,1.5,()=>P.metal); octagon(cs,g,'barriga',7.6,4.5,5.5,aduela); octagon(cs,g,'aro_cima',7.4,10,1.5,()=>P.metal); octagon(cs,g,'topo',6.6,11.5,3,aduela); });

// Trava de peso: placa de 1,6 m com uma balança desenhada. O topo fica 0,1 m acima do chão.
await prop('trava', (g,cs) => { const SETA=['..oooo..','..oooo..','..oooo..','oooooooo','.oooooo.','..oooo..','...oo...'];
  const placa=(f,x,y,w,h)=>f==='up'?(x<2||y<2||x>=w-2||y>=h-2?((x+y)>>2)%2?P.tinta:P.amarelo:stamp(SETA,{o:P.tinta},x,y,(w-8)>>1,(h-7)>>1)||P.amarelo):P.tinta;
  cs.push(cube(g,'placa',[-12.8,-1,-12.8],[25.6,2.6,25.6],placa)); });

await prop('balao', (g,cs) => { const c=(f,x,y,w,h)=>f==='north'&&x<3&&y<3?'#F48AA0':shade(P.vermelho)(f,x,y,w,h);
  octagon(cs,g,'baixo',3.4,6,2,c); octagon(cs,g,'meio',5.4,8,6,c); octagon(cs,g,'topo',3.6,14,2,c); cs.push(cube(g,'no',[-1,4.8,-1],[2,1.4,2],()=>P.vermelho2), cube(g,'fio',[-.4,0,-.4],[.8,5,.8],()=>P.creme)); });

await prop('milho', (g,cs) => { const ESPIGA=['.oo.','oooo','oooo','oooo','.gg.','g..g'];
  const pano=(f,x,y,w,h)=>(f==='north'||f==='south')&&stamp(ESPIGA,{o:P.amarelo,g:P.verde},x,y,(w-4)>>1,1)||weave(P.creme)(f,x,y,w,h);
  octagon(cs,g,'base',5,0,2,weave(P.creme)); octagon(cs,g,'barriga',5.8,2,6.5,pano); octagon(cs,g,'corda',3,8.5,1.2,()=>P.verde);
  octagon(cs,g,'boca',4.4,9.7,1.8,(f,x,y,w,h)=>f==='up'?((x+y)%2?P.amarelo:'#E0982A'):weave(P.creme)(f,x,y,w,h)); });

// Mastro da bandeira do grupo. O pano fica em um grupo próprio, que o jogo sobe.
await prop('mastro', (g,cs) => { octagon(cs,g,'pe',4,0,2.4,shade('#8B8594')); cs.push(cube(g,'poste',[-.8,2,-.8],[1.6,38,1.6],shade(P.madeira)), cube(g,'ponta',[-1.4,40,-1.4],[2.8,2.8,2.8],()=>P.amarelo));
  const pano=group('pano',[0,2,0],g); cs.push(cube(pano,'bandeira',[.8,4,-.5],[15,10,1],(f,x,y,w,h)=>x>w-4&&Math.abs(y-(h-1)/2)<x-(w-4)-.5?mul(P.verde,.7):chita(P.verde,P.amarelo,P.creme)(f,x,y,w,h))); });

// Chegada: pórtico de festa com cordão de bandeirinhas e uma roda marcada no chão.
await prop('chegada', (g,cs) => { const BAND=[P.vermelho,P.amarelo,P.verde,P.creme,P.azul];
  for(const z of [-24,24]) { cs.push(cube(g,'poste'+z,[-1.5,0,z-1.5],[3,52,3],shade(P.vermelho)), cube(g,'bola'+z,[-2.5,52,z-2.5],[5,5,5],()=>P.amarelo)); }
  cs.push(cube(g,'faixa',[-1,42,-22.5],[2,9,45],(f,x,y,w,h)=>f==='up'||f==='down'?P.vermelho2:y===0||y===h-1?P.amarelo:chita(P.vermelho,P.creme,P.amarelo)(f,x,y,w,h)));
  for(let i=0;i<9;i++) cs.push(cube(g,'band'+i,[-.4,36.5,-21.5+i*5],[.8,5.5,3.4],(f,x,y,w,h)=>mul(BAND[i%5],y===h-1?.8:1))); });

// Cenário de Torres.
await prop('butia', (g,cs) => { const casca=(f,x,y,w,h)=>y%4===3?mul(P.madeira2,.7):P.madeira2, folha=(f,x,y,w,h)=>f==='down'?mul('#4E9150',.7):(x+y)%5===0?'#8FBF5A':'#4E9150';
  octagon(cs,g,'tronco',3.4,0,34,casca); octagon(cs,g,'coroa',5,32,5,shade('#8F5630'));
  for(let i=0;i<8;i++) cs.push(cube(g,'folha'+i,[-2.4,36,-23],[4.8,1.6,22],folha,[-16,i*45,0],[0,36,0]), cube(g,'broto'+i,[-1.8,36.6,-13],[3.6,1.5,12],folha,[22,i*45+22,0],[0,36,0]));
  cs.push(cube(g,'cacho',[-4,30,-7],[4,5,3],()=>'#E8742C')); });

await prop('quiosque', (g,cs) => { const lona=(f,x,y,w,h)=>{ const v=(f==='east'||f==='west'?x:x)%8<4?P.vermelho:P.creme; return f==='down'?mul(v,.6):v; };
  cs.push(cube(g,'balcao',[-20,0,2],[40,14,8],planks(P.madeira)), cube(g,'tampo',[-21,14,1],[42,2,10],()=>P.creme), cube(g,'fundo',[-20,0,-14],[40,34,3],planks(P.madeira2)));
  for(const x of [-20,17]) cs.push(cube(g,'poste'+x,[x,0,6],[3,34,3],shade(P.madeira2)));
  cs.push(cube(g,'toldo',[-23,33,-16],[46,3,30],lona,[8,0,0]), cube(g,'placa',[-13,38,2],[26,9,1.6],(f,x,y,w,h)=>f==='south'&&y>1&&y<h-2&&x>2&&x<w-3?(['.oo..oo..oo..oo..oo.','oooooooooooooooooooo','.oo..oo..oo..oo..oo.'][(y-2)%3]||'')[x-3]==='o'?P.creme:P.verde:x===0||y===0||x===w-1||y===h-1?P.amarelo:P.verde));
  cs.push(cube(g,'coco_a',[-16,16,4],[4.4,4.4,4.4],shade('#68A854')), cube(g,'coco_b',[-10,16,4],[4.4,4.4,4.4],shade('#4E9150')), cube(g,'jarra',[9,16,4],[4,6,4],shade(P.amarelo))); });

await prop('cadeira', (g,cs) => { const pano=(f,x,y,w,h)=>x%4<2?P.azul:P.creme; cs.push(cube(g,'assento',[-5,4,-5],[10,1.2,9],pano), cube(g,'encosto',[-5,4.5,3],[10,12,1.2],pano,[-22,0,0],[0,5,3]));
  for(const x of [-5.6,4.6]) cs.push(cube(g,'pe'+x,[x,0,-4],[1,5,1],()=>P.metal), cube(g,'pe_t'+x,[x,0,3],[1,6,1],()=>P.metal)); });

await prop('prancha', (g,cs) => { const c=(f,x,y,w,h)=>f==='down'?mul(P.amarelo,.7):x>=(w>>1)-1&&x<=(w>>1)?P.vermelho:y<4?P.azul:P.amarelo; cs.push(cube(g,'meio',[-4,0,-.8],[8,30,1.6],c,[0,0,6],[0,0,0]), cube(g,'bico',[-2.4,30,-.8],[4.8,4,1.6],()=>P.azul,[0,0,6],[0,0,0])); });

await prop('barco', (g,cs) => { const casco=(f,x,y,w,h)=>f==='down'?mul(P.azul,.5):y<2?P.creme:y>=h-2?P.vermelho:P.azul; cs.push(cube(g,'casco',[-22,-4,-9],[44,10,18],casco), cube(g,'proa',[22,-2,-6],[8,9,12],casco), cube(g,'fundo',[-20,5.4,-7],[40,1,14],planks(P.madeira)), cube(g,'cabine',[-17,6,-6],[14,13,12],(f,x,y,w,h)=>f!=='up'&&f!=='down'&&y>2&&y<7&&x>1&&x<w-2?'#8FD0E0':shade(P.creme)(f,x,y,w,h)), cube(g,'teto',[-19,19,-7.5],[18,2,15],()=>P.vermelho), cube(g,'mastro',[6,6,-1],[2,30,2],shade(P.madeira)), cube(g,'rede',[9,6,-5],[9,5,10],(f,x,y)=>(x+y)%2?'#4E9150':'#2F6B4A')); });

// Balão de ar quente: Torres faz o maior festival deles no país.
await prop('balao_ar', (g,cs) => { const gomo=(a,b)=>(f,x,y,w,h)=>{ const v=Math.floor(x/6)%2?a:b; return f==='down'?mul(v,.6):x>w-3?mul(v,.85):v; };
  const c=gomo(P.vermelho,P.amarelo), d=gomo(P.verde,P.creme); octagon(cs,g,'boca',8,26,6,c); octagon(cs,g,'baixo',15,32,8,c); octagon(cs,g,'meio',22,40,10,c); octagon(cs,g,'faixa',24,50,9,d); octagon(cs,g,'cima',22,59,9,c); octagon(cs,g,'alto',15,68,6,c); octagon(cs,g,'topo',7,74,3,()=>P.vermelho);
  cs.push(cube(g,'cesto',[-5,4,-5],[10,9,10],(f,x,y)=>(x>>1)+(y>>1)&1?P.madeira:P.madeira2)); for(const [x,z] of [[-5,-5],[4,-5],[-5,4],[4,4]]) cs.push(cube(g,'corda'+x+z,[x,13,z],[1,14,1],()=>P.tinta)); });

await prop('pedra', (g,cs) => { const r=(f,x,y,w,h)=>f==='down'?'#4A3138':rnd(x>>1,y>>1,3)>.82?'#5B3A41':f==='up'?'#C98A6B':y>h-3?'#8E5A55':'#A86C5C'; octagon(cs,g,'a',11,-6,12,r); cs.push(cube(g,'b',[-7,5,-6],[11,6,10],r,[0,18,0]), cube(g,'c',[6,-6,2],[9,9,9],r,[0,30,0])); });

await prop('gaivota', (g,cs) => { cs.push(cube(g,'corpo',[-2,4,-4],[4,4,8],shade(P.creme)), cube(g,'cabeca',[-1.6,7,-6.5],[3.2,3.4,3.4],(f,x,y)=>(f==='east'||f==='west')&&x===1&&y===1?P.tinta:P.creme), cube(g,'bico',[-.6,8,-8.5],[1.2,1.1,2],()=>P.amarelo), cube(g,'asa_l',[-2.8,5,-2.5],[1,3,8],()=>'#A9AEB8'), cube(g,'asa_r',[1.8,5,-2.5],[1,3,8],()=>'#A9AEB8'), cube(g,'pe_l',[-1.4,0,0],[.8,4,.8],()=>P.amarelo), cube(g,'pe_r',[.6,0,0],[.8,4,.8],()=>P.amarelo)); });

await prop('coroa', (g,cs) => { cs.push(cube(g,'aro',[-4.5,0,-4.5],[9,2.4,9],(f,x,y,w,h)=>f==='up'||f==='down'?'#C98A2C':x%4===2&&y===1?P.vermelho:P.amarelo));
  for(const [x,z] of [[-4.5,-4.5],[2.5,-4.5],[-4.5,2.5],[2.5,2.5],[-1,-4.5],[-1,2.5]]) cs.push(cube(g,'ponta'+x+z,[x,2.4,z],[2,2.6,2],()=>P.amarelo)); });

// Coluna que segura o tablado da boia: 3 m, listrada, com o pé largo na água.
await prop('flutuador', (g,cs) => { const c=(f,x,y,w,h)=>{ const v=f==='up'||f==='down'?P.creme:(y>>3)%2?P.creme:P.vermelho; return f==='down'?mul(v,.6):v; };
  octagon(cs,g,'coluna',10,0,43,c); octagon(cs,g,'pe',15,0,6,(f,x,y,w,h)=>x%8<4?P.vermelho:P.creme); });

// O palco da festa, desabado: o tablado partido em V, uma torre torta e outra no chão.
await prop('palco_caido', (g,cs) => { const tab=planks(P.madeira), aco=(f,x,y,w,h)=>(x+y)%6<2||x===0||x===w-1?P.metal:'#4A4452', caixa=(f,x,y,w,h)=>f!=='north'?P.tinta:Math.hypot(x-w/2+.5,y-h*.64)<w*.36?'#6E6878':Math.hypot(x-w/2+.5,y-h*.2)<w*.17?'#6E6878':P.tinta;
  cs.push(cube(g,'meia_l',[-50,4,-30],[48,5,60],tab,[0,0,-11],[-50,4,0]), cube(g,'meia_r',[2,4,-30],[48,5,60],tab,[0,0,9],[50,4,0]));
  for(const [i,x,z] of [[0,-46,-27],[1,-46,23],[2,42,-27],[3,42,23]]) cs.push(cube(g,'pe'+i,[x,-6,z],[4,11,4],()=>P.madeira2));
  cs.push(cube(g,'torre_l',[-44,8,20],[6,74,6],aco,[0,0,9],[-44,8,20]), cube(g,'torre_r',[50,2,-6],[6,70,6],aco,[0,0,-82],[50,2,-6]), cube(g,'viga',[-38,58,20],[66,5,5],aco,[0,0,-36],[-38,58,20]));
  cs.push(cube(g,'caixa_a',[-24,1,-16],[16,24,14],caixa,[0,24,-12],[-16,1,-9]), cube(g,'caixa_b',[12,2,-24],[16,24,14],caixa,[0,-14,78],[20,2,-17])); });

// A lona do toldo, embolada.
await prop('lona', (g,cs) => { const pano=(f,x,y,w,h)=>{ const v=Math.floor(x/6)%2?P.creme:P.vermelho; return f==='down'?mul(v,.6):f==='up'?v:mul(v,.86); };
  cs.push(cube(g,'aba',[-30,0,-17],[60,2,34],pano,[0,6,0],[0,0,0]), cube(g,'monte',[-18,2,-11],[36,6,22],pano,[0,-10,3],[0,2,0]), cube(g,'dobra',[-13,7,-8],[24,5,15],pano,[0,16,-5],[0,7,0]), cube(g,'ponta',[14,1,-6],[18,4,12],pano,[0,-24,-6],[14,1,0])); });
