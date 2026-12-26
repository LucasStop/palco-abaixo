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

// Elevador: moldura de 3 x 4 m e as quatro cordas até o gancho, 3 m acima. O jogo põe o
// tablado, o cabo e a viga.
await prop('cabine', (g,cs) => { const borda=(f,x,y,w,h)=>(Math.floor((f==='up'&&h>w?y:x)/4)%2?P.amarelo:P.vermelho), corda=(f,x,y)=>y%3===2?mul(P.corda,.7):P.corda;
  cs.push(cube(g,'aba_n',[-24,-5,-33],[48,5.6,2],borda), cube(g,'aba_s',[-24,-5,31],[48,5.6,2],borda), cube(g,'aba_l',[-25,-5,-32],[2,5.6,64],borda), cube(g,'aba_o',[23,-5,-32],[2,5.6,64],borda));
  const alto=48, lado=Math.hypot(23,31), giro=Math.atan2(23,31)*180/Math.PI, tomba=Math.atan2(lado,alto)*180/Math.PI, longo=Math.hypot(lado,alto);
  for(const y of [giro,-giro,180-giro,180+giro]) cs.push(cube(g,'corda'+Math.round(y),[-.6,alto-longo,-.6],[1.2,longo,1.2],corda,[-tomba,y,0],[0,alto,0]));
  cs.push(cube(g,'gancho',[-2,alto-1,-2],[4,5,4],()=>P.metal)); });

// Roda por onde o cabo passa.
await prop('roldana', (g,cs) => { const aro=(f,x,y,w,h)=>f==='up'||f==='down'?P.madeira2:Math.hypot(x-w/2+.5,y-h/2+.5)<2?P.amarelo:P.vermelho; cs.push(cube(g,'roda_a',[-7,-5,-2],[14,10,4],aro), cube(g,'roda_b',[-5,-7,-1.9],[10,14,3.8],aro), cube(g,'eixo',[-1.5,-1.5,-4],[3,3,8],()=>P.metal)); });

// Cenário de Gramado.
const CHOCO='#6B3A24', CHOCO2='#4A2618', CHOCO3='#8F5636';
await prop('araucaria', (g,cs) => { const casca=(f,x,y,w,h)=>y%5===4?'#4A2C28':(x+y)%7===0?'#8F5630':'#6E4430', folha=(f,x,y,w,h)=>f==='down'?'#1C4A38':(x+y)%3===0?'#3C8560':'#2A6A4C';
  octagon(cs,g,'tronco',3.6,0,70,casca);
  for(const [n,y,r,k] of [['a',52,26,-20],['b',62,30,-14],['c',71,22,-24]]) for(let i=0;i<8;i++) { const t=i*45+(n==='b'?22:0); cs.push(cube(g,'galho'+n+i,[-1.2,y,-r],[2.4,1.6,r],()=>'#6E4430',[k,t,0],[0,y,0]), cube(g,'tufo'+n+i,[-5,y-1,-r-6],[10,6,10],folha,[k,t,0],[0,y,0])); }
  octagon(cs,g,'ponta',7,72,6,folha); });

await prop('chale', (g,cs) => { const viga='#5B3422', parede=(f,x,y,w,h)=>f==='up'||f==='down'?viga:x<2||x>=w-2||y>=h-2||y<2||Math.abs(x-y*w/h)<1.2||x===(w>>1)?viga:P.creme, telha=(f,x,y,w,h)=>f==='down'?mul('#A8452E',.55):(y%5===4||(x+(y/5|0)*4)%8===0)?'#8A3524':'#C2563A';
  cs.push(cube(g,'pe',[-29,0,-21],[58,5,42],shade('#8B8594')), cube(g,'casa',[-27,5,-19],[54,24,38],parede), cube(g,'porta',[-6,5,18.6],[12,19,1.4],(f,x,y,w,h)=>x<1||x>=w-1||y<1?P.amarelo:y===10&&x===w-3?P.amarelo:P.verde));
  for(const x of [-20,12]) cs.push(cube(g,'janela'+x,[x,13,18.6],[9,9,1.2],(f,x,y,w,h)=>x<1||y<1||x>=w-1||y>=h-1||x===(w>>1)?P.creme:'#FFD98A'), cube(g,'flor'+x,[x-1,10,19],[11,3,3.4],(f,x,y)=>(x*3+y)%4===0?P.rosa:(x+y)%3===0?P.creme:P.verde));
  for(let i=0;i<6;i++) cs.push(cube(g,'sotao'+i,[-26+i*.01,29+i*6,-18+i*3],[52,6,36-i*6],parede));
  cs.push(cube(g,'telhado_s',[-31,65,0],[62,3.4,47],telha,[61,0,0],[0,66,0]), cube(g,'telhado_n',[-31,65,-47],[62,3.4,47],telha,[-61,0,0],[0,66,0]), cube(g,'cumeeira',[-32,64,-2.5],[64,5,5],()=>viga), cube(g,'chamine',[12,50,-16],[8,24,8],(f,x,y)=>y<3?P.creme:(y%4===0||(x+(y>>2)*3)%6===0)?'#7E3B2C':'#A8452E')); });

await prop('hortensia', (g,cs) => { const flor=c=>(f,x,y,w,h)=>f==='down'?mul(c,.55):(x+y*2)%4===0?mul(c,1.25):(x+y)%5===0?mul(c,.8):c; octagon(cs,g,'folhas',11,0,8,(f,x,y)=>(x+y)%4===0?'#68A854':'#2F6B4A');
  for(const [i,x,y,z,c] of [[0,-7,7,4,'#6F7BD9'],[1,3,8,6,'#8C6FD0'],[2,7,7,-4,'#6F9BE0'],[3,-4,9,-6,'#9A7BDC'],[4,0,11,0,'#7F8CE6']]) cs.push(cube(g,'flor'+i,[x-4,y-3,z-4],[8,7,8],flor(c),[0,20*i,0])); });

await prop('poste', (g,cs) => { octagon(cs,g,'pe',3.6,0,4,()=>P.tinta); cs.push(cube(g,'haste',[-1,4,-1],[2,36,2],()=>P.verde), cube(g,'braco',[-8,38,-.8],[16,1.6,1.6],()=>P.verde));
  for(const x of [-8,8]) cs.push(cube(g,'luz'+x,[x-2.6,31,-2.6],[5.2,6.4,5.2],(f,x,y,w,h)=>y===0||y===h-1?P.tinta:'#FFE08A')); octagon(cs,g,'cesto',4.6,25,4,(f,x,y)=>(x+y)%3===0?P.rosa:(x+y)%3===1?P.creme:P.verde); });

// Coelho de chocolate do tamanho de uma pessoa e meia, com laço.
await prop('coelho', (g,cs) => { const c=(f,x,y,w,h)=>f==='down'?CHOCO2:f==='up'?CHOCO3:x===1&&y>1&&y<h-2?CHOCO3:x>=w-2?CHOCO2:CHOCO;
  octagon(cs,g,'base',15,0,4,(f,x,y)=>(x>>2)%2?P.amarelo:'#C98A2C'); octagon(cs,g,'corpo',12,4,17,c); octagon(cs,g,'laco',10.4,21,4,()=>P.vermelho); octagon(cs,g,'cabeca',9.4,25,13,c);
  for(const x of [-6.4,2]) cs.push(cube(g,'orelha'+x,[x,37,-1.5],[4.4,17,3],(f,i,j,w,h)=>f==='south'&&i>0&&i<w-1&&j>1&&j<h-2?P.rosa:c(f,i,j,w,h),[0,0,x<0?8:-8],[x+2,37,0]), cube(g,'pata'+x,[x-2,4,9],[8,5,7],c));
  cs.push(cube(g,'no',[-4,20.6,9.4],[8,5,3],()=>P.vermelho2), cube(g,'olho_l',[-5,32,8.7],[2.4,3,1.4],()=>P.tinta), cube(g,'olho_r',[2.6,32,8.7],[2.4,3,1.4],()=>P.tinta), cube(g,'nariz',[-1.4,29,9],[2.8,2,1.6],()=>P.rosa), cube(g,'mordida',[4,50,-2],[5,6,4],()=>CHOCO3,[0,0,20])); });

// Panela de fondue, com morango no espeto.
await prop('fondue', (g,cs) => { octagon(cs,g,'pe',7,0,5,()=>P.tinta); octagon(cs,g,'fogo',4,5,4,(f,x,y)=>y%2?P.amarelo:'#E8742C'); octagon(cs,g,'panela',14,9,12,(f,x,y,w,h)=>f==='up'?CHOCO:y<2?P.creme:y>h-3?P.vermelho2:P.vermelho); octagon(cs,g,'creme',12,20.4,1.4,(f,x,y)=>(x*2+y)%9===0?CHOCO3:CHOCO);
  cs.push(cube(g,'cabo',[14,13,-2],[14,4,4],shade(P.madeira2)), cube(g,'gota',[-6,12,13.4],[5,9,1.4],()=>CHOCO), cube(g,'espeto',[-3,20,-2],[1,24,1],()=>P.metal,[14,0,24],[-3,20,-2]), cube(g,'morango',[-5.4,36,-4.4],[6,7,6],(f,x,y)=>y<2?P.verde:(x+y*2)%5===0?P.amarelo:P.vermelho,[14,0,24],[-3,20,-2])); });

// Pedalinho de cisne do Lago Negro.
await prop('cisne', (g,cs) => { const b=shade(P.creme); cs.push(cube(g,'casco',[-20,-3,-10],[40,11,20],(f,x,y,w,h)=>y>=h-3?P.azul:b(f,x,y,w,h)), cube(g,'rabo',[-27,4,-5],[9,9,10],b,[0,0,-24]), cube(g,'peito',[18,0,-6],[7,12,12],b), cube(g,'pescoco',[19,10,-2.5],[5,22,5],b,[0,0,8],[21,10,0]), cube(g,'cabeca',[14,31,-3.5],[11,7,7],(f,x,y,w)=>(f==='north'||f==='south')&&y===2&&(x===6||x===4)?P.tinta:P.creme), cube(g,'bico',[24,31,-1.8],[7,3,3.6],()=>'#E8742C'), cube(g,'banco',[-12,8,-7],[14,2,14],()=>P.vermelho), cube(g,'asa_n',[-14,6,-12],[24,9,3],b), cube(g,'asa_s',[-14,6,9],[24,9,3],b)); });

// O cordão de luzes, embolado.
await prop('luzes', (g,cs) => { const CORES=[P.vermelho,P.amarelo,'#4FB477',P.azul,'#FFE9A8']; for(let i=0;i<9;i++) { const a=i*40, r=i%2?15:10; cs.push(cube(g,'fio'+i,[-9,2+i,-.7],[18,1.4,1.4],()=>P.tinta,[i%3*9-9,a,i%2?14:-14],[0,2+i,0])); const x=Math.cos(a*Math.PI/180)*r, z=Math.sin(a*Math.PI/180)*r; cs.push(cube(g,'lampada'+i,[x-2.4,1.4+i,z-2.4],[4.8,5.4,4.8],(f,u,v,w,h)=>v===0?P.tinta:u===1&&v===2?P.creme:CORES[i%5],[0,a,0])); } });

// Truque de trem sobre um pilar de pedra: segura os vagões e é o eixo da gangorra. O topo
// fica em y = 0, embaixo do vagão.
await prop('truque', (g,cs) => { const roda=(f,x,y,w,h)=>{ const r=Math.hypot(x-w/2+.5,y-h/2+.5); return f==='up'||f==='down'?P.metal:r<1.6?P.amarelo:r<3?P.vermelho2:'#4A4452'; }, pedra=(f,x,y,w,h)=>f==='up'?'#8B8594':y%6===5||(x+(y/6|0)*5)%10===0?'#4F4658':'#6E6878';
  cs.push(cube(g,'pino',[-2.5,-3,-24],[5,3,48],()=>P.amarelo), cube(g,'viga',[-16,-7,-22],[32,4,44],shade('#4A4452')));
  for(const x of [-10,10]) for(const z of [-26,22]) cs.push(cube(g,'roda_a'+x+z,[x-6,-14,z],[12,8,4],roda), cube(g,'roda_b'+x+z,[x-4,-16,z+.1],[8,12,3.8],roda));
  cs.push(cube(g,'trilho_n',[-24,-18,-25.5],[48,2,3],()=>P.metal), cube(g,'trilho_s',[-24,-18,22.5],[48,2,3],()=>P.metal));
  for(const x of [-20,-8,4,16]) cs.push(cube(g,'dormente'+x,[x,-20,-29],[5,2,58],()=>P.madeira2));
  cs.push(cube(g,'pilar',[-14,-100,-20],[28,80,40],pedra)); });

// Cenário de Bento Gonçalves.
const UVA='#6B3A8C', UVA2='#4A2566', UVA3='#8E5BB0';
const cacho=(cs,g,n,x,y,z)=>{ const c=(f,u,v,w,h)=>(u+v)%2?UVA2:u%3===0?UVA3:UVA; cs.push(cube(g,'cacho_a'+n,[x-3,y-5,z-3],[6,5,6],c), cube(g,'cacho_b'+n,[x-2,y-8,z-2],[4,3,4],c)); };
await prop('parreira', (g,cs) => { const folha=(f,x,y,w,h)=>f==='down'?'#2F6B3A':(x+y*2)%5===0?'#9CCB5C':(x+y)%4===0?'#3F8A48':'#5FA850';
  for(const x of [-26,0,26]) cs.push(cube(g,'pau'+x,[x-1.4,0,-1.4],[2.8,27,2.8],shade(P.madeira2)));
  cs.push(cube(g,'copa_a',[-30,22,-9],[60,6,18],folha), cube(g,'copa_b',[-27,27,-6],[26,4,13],folha,[0,4,0],[-14,27,0]), cube(g,'copa_c',[3,27,-7],[24,4,13],folha,[0,-5,0],[14,27,0]));
  [[-20,8],[-11,10],[-3,9],[8,10],[17,8],[24,10]].forEach(([x,z],i)=>cacho(cs,g,i,x,23,z-1)); });

// Pórtico da cidade: uma pipa de vinho deitada, com a passagem no meio.
await prop('pipa', (g,cs) => { const aduela=(f,x,y,w,h)=>f==='east'||f==='west'?(x%5===4?mul(P.madeira2,.7):P.madeira2):(y%5===4?mul(P.madeira,.72):P.madeira), aro=()=>P.metal, R=34, Y=38;
  for(let i=0;i<8;i++) { if(i===4) continue; cs.push(cube(g,'aduela'+i,[-26,Y+R-7,-14.6],[52,7,29.2],aduela,[i*45,0,0],[0,Y,0]));
    for(const x of [-24,-4,16]) cs.push(cube(g,'aro'+i+x,[x,Y+R-.4,-15],[5,1.6,30],aro,[i*45,0,0],[0,Y,0])); }
  for(const z of [-32,22]) cs.push(cube(g,'calco'+z,[-22,0,z],[44,12,10],shade('#8B8594')));
  cs.push(cube(g,'placa',[-20,Y+R+1,-1.5],[40,10,3],(f,x,y,w,h)=>x===0||y===0||x===w-1||y===h-1?P.amarelo:(x*2+y)%9===0?UVA3:P.verde)); cacho(cs,g,'t',0,Y+R+19,0); });

// Maria-fumaça.
await prop('locomotiva', (g,cs) => { const ferro=shade('#3A3346'), roda=(f,x,y,w,h)=>{ const r=Math.hypot(x-w/2+.5,y-h/2+.5); return f==='up'||f==='down'?P.metal:r<2?P.amarelo:(x===(w>>1)||y===(h>>1))?P.creme:P.vermelho; };
  cs.push(cube(g,'chassi',[-44,9,-15],[88,6,30],()=>P.vermelho), cube(g,'cabine',[-42,15,-17],[28,30,34],(f,x,y,w,h)=>(f==='north'||f==='south')&&x>6&&x<w-6&&y>5&&y<16?'#FFD98A':f==='down'?P.tinta:shade(P.verde)(f,x,y,w,h)), cube(g,'teto',[-46,45,-20],[36,4,40],()=>P.vermelho2),
    cube(g,'caldeira_a',[-14,16,-13],[54,20,26],ferro), cube(g,'caldeira_b',[-14,13,-9],[54,26,18],ferro), cube(g,'cara',[40,15,-10],[3,21,20],(f,x,y,w,h)=>f==='east'&&Math.hypot(x-w/2+.5,y-h/2+.5)<5?P.amarelo:P.vermelho));
  for(const x of [-4,14,32]) cs.push(cube(g,'faixa'+x,[x,12.6,-13.4],[2,27,26.8],()=>P.amarelo));
  octagon(cs,g,"chamine",4.5,39,12,ferro); octagon(cs,g,"boca",8,51,6,()=>P.vermelho); octagon(cs,g,"domo",5,39,5,()=>P.amarelo);
  for(const [x,r] of [[-28,9],[-6,9],[16,9],[34,6]]) for(const z of [-18,14]) cs.push(cube(g,'roda_a'+x+z,[x-r,r*.3,z],[r*2,r*1.4,4],roda), cube(g,'roda_b'+x+z,[x-r*.7,0,z+.1],[r*1.4,r*2,3.8],roda));
  cs.push(cube(g,'limpa',[43,1,-14],[9,11,28],(f,x)=>x%4<2?P.vermelho:P.creme,[0,0,-14],[43,1,0]), cube(g,'farol',[42,37,-4],[5,7,8],(f)=>f==='east'?'#FFE08A':P.tinta)); });

// Sinal de trem com dois braços.
await prop('sinaleira', (g,cs) => { octagon(cs,g,'pe',4,0,4,shade('#8B8594')); cs.push(cube(g,'haste',[-1.2,4,-1.2],[2.4,50,2.4],(f,x,y)=>(y>>3)%2?P.creme:P.tinta));
  const braco=(f,x,y,w,h)=>x>w-5&&x<w-2?P.creme:P.vermelho; cs.push(cube(g,'braco_a',[0,44,1.4],[20,5,1.6],braco,[0,0,18],[0,46,1.4]), cube(g,'braco_b',[0,32,1.4],[16,5,1.6],(f,x,y,w)=>x>w-5&&x<w-2?P.tinta:P.amarelo), cube(g,'luz_a',[-6,43,-2],[5,6,5],(f,x,y)=>x>0&&x<4&&y>0&&y<5?'#4FB477':P.tinta), cube(g,'luz_b',[-6,31,-2],[5,6,5],(f,x,y)=>x>0&&x<4&&y>0&&y<5?'#FFE08A':P.tinta)); });

// Tina da pisa da uva.
await prop('tina', (g,cs) => { const aduela=(f,x,y)=>x%4===3?mul(P.madeira,.72):P.madeira; octagon(cs,g,'balde',18,0,13,aduela); octagon(cs,g,'aro',18.6,3,2,()=>P.metal); octagon(cs,g,'aro2',18.6,9,2,()=>P.metal); octagon(cs,g,'uva',16,12,3,(f,x,y)=>(x*3+y)%4===0?UVA3:(x+y)%2?UVA:UVA2);
  cs.push(cube(g,'folha',[-4,15,-2],[7,1,6],()=>'#5FA850',[0,30,8],[0,15,0])); });

// As caixas de som, empilhadas.
await prop('caixas_som', (g,cs) => { const cone=(x,y,cx,cy,r)=>{ const d=Math.hypot(x-cx+.5,y-cy+.5); return d<r*.35?P.amarelo:d<r*.8?'#6E6878':d<r?P.metal:null; }, frente=(f,x,y,w,h)=>f!=='south'?shade('#3A3346')(f,x,y,w,h):x===0||y===0||x===w-1||y===h-1?P.vermelho:cone(x,y,w/2,h*.66,w*.36)||cone(x,y,w/2,h*.22,w*.2)||P.tinta;
  cs.push(cube(g,'a',[-19,0,-8],[18,26,16],frente,[0,8,0],[-10,0,0]), cube(g,'b',[1,0,-8],[18,26,16],frente,[0,-7,0],[10,0,0]), cube(g,'c',[-9,26,-8],[18,24,15],frente,[0,3,4],[0,26,0])); cacho(cs,g,'s',14,34,2); });

// Cenário de São Miguel das Missões. A fachada segue a da igreja de verdade, com a torre à
// esquerda de quem olha: ela é só paisagem, inteira e parada.
const ARENITO='#B5603F', ARENITO2='#93482F', ARENITO3='#CF8258';
const pedraria=(f,x,y,w,h)=>f==='down'?mul(ARENITO2,.6):f==='up'?ARENITO3:y%5===4||(x+(y/5|0)*4)%9===0?ARENITO2:rnd(x>>2,y/5|0,21)>.8?ARENITO3:ARENITO;
// Vãos pintados na frente (sul): cada um é [x, y, largura, altura], com arco em cima.
const vaos=lista=>(f,x,y,w,h)=>{ if(f==='south') for(const [vx,vy,vw,vh] of lista){ const dx=Math.min(x-vx,vx+vw-1-x), dy=y-vy; if(dx>=0&&dy>=0&&dy<vh&&dx+dy>=2) return P.tinta; if(dx>=-1&&dy>=-1&&dy<vh) return ARENITO3; } return pedraria(f,x,y,w,h); };
await prop('ruina', (g,cs) => { const cornija=(n,x,y,z,w,d)=>cs.push(cube(g,n,[x,y,z],[w,3,d],()=>ARENITO3));
  cs.push(cube(g,'corpo',[-20,0,-6],[80,54,12],vaos([[36,14,8,12]])), cube(g,'fronte_a',[-14,54,-5],[68,6,10],pedraria), cube(g,'fronte_b',[-2,60,-5],[44,6,10],pedraria), cube(g,'fronte_c',[10,66,-5],[20,5,10],pedraria), cube(g,'ponta',[17,71,-3],[6,8,6],()=>ARENITO3));
  cs.push(cube(g,'portico',[-22,0,6],[84,30,8],vaos([[37,8,10,22],[14,13,7,17],[63,13,7,17]]))); cornija('corn_a',-23,30,5,86,11); cornija('corn_b',-21,52,-7,82,15);
  for(const x of [-20,-2,8,28,38,56]) cs.push(cube(g,'coluna'+x,[x,0,13],[4,30,4],shade(ARENITO3)));
  for(const x of [-18,54]) cs.push(cube(g,'pinaculo'+x,[x,55,-3],[4,11,6],()=>ARENITO3));
  cs.push(cube(g,'torre',[-52,0,-14],[30,82,28],vaos([[11,10,8,16],[11,60,8,18]]))); cornija('corn_c',-54,30,-16,34,32); cornija('corn_d',-54,54,-16,34,32); cornija('corn_e',-54,80,-16,34,32);
  for(const [x,z,h] of [[-52,-14,8],[-32,-14,5],[-52,4,4],[-32,4,9]]) cs.push(cube(g,'topo'+x+z,[x,83,z],[10,h,10],pedraria));
  cs.push(cube(g,'anexo',[60,0,-6],[26,24,12],vaos([[9,9,8,15]])), cube(g,'anexo_b',[60,24,-6],[12,8,12],pedraria), cube(g,'nave_a',[-20,0,-64],[8,40,58],pedraria), cube(g,'nave_b',[52,0,-64],[8,34,58],pedraria), cube(g,'nave_c',[-20,0,-70],[80,26,8],pedraria)); });

// Arcos das naves laterais.
await prop('arcada', (g,cs) => { for(const x of [-44,-16,12,40]) cs.push(cube(g,'pilar'+x,[x-4,0,-5],[8,30,10],pedraria), cube(g,'capitel'+x,[x-5,26,-6],[10,3,12],()=>ARENITO3));
  for(const x of [-30,-2,26]) cs.push(cube(g,'arco_a'+x,[x-10,30,-5],[20,4,10],pedraria), cube(g,'canto_a'+x,[x-10,25,-4.5],[4,5,9],pedraria), cube(g,'canto_b'+x,[x+6,25,-4.5],[4,5,9],pedraria));
  cs.push(cube(g,'topo_a',[-48,34,-5],[62,6,10],pedraria), cube(g,'topo_b',[-48,40,-5],[26,5,10],pedraria)); });

// Cruz missioneira, de dois braços.
await prop('cruz', (g,cs) => { const c=shade(ARENITO3); cs.push(cube(g,'base_a',[-10,0,-10],[20,5,20],pedraria), cube(g,'base_b',[-6,5,-6],[12,6,12],pedraria), cube(g,'haste',[-2.5,11,-2.5],[5,46,5],c), cube(g,'braco_a',[-9,46,-2.4],[18,5,4.8],c), cube(g,'braco_b',[-13,35,-2.4],[26,5,4.8],c)); });

await prop('ipe', (g,cs) => { const flor=(f,x,y,w,h)=>f==='down'?'#A8407A':(x*3+y)%7===0?'#F7B6D8':(x+y*2)%5===0?'#C9578F':'#E584B8'; octagon(cs,g,'tronco',3,0,24,shade(P.madeira2)); cs.push(cube(g,'galho',[-1.5,18,-1.5],[3,14,3],shade(P.madeira2),[0,0,28],[0,18,0]));
  octagon(cs,g,'copa_a',17,22,10,flor); octagon(cs,g,'copa_b',21,28,9,flor); octagon(cs,g,'copa_c',13,36,8,flor); octagon(cs,g,'copa_d',6,43,4,flor); });

// Pedaços do palco: torre de luz tombada e a pilha de tábuas do tablado.
await prop('torre_luz', (g,cs) => { const aco=shade(P.metal), a=group('torre',[0,0,0],g);
  for(const y of [2,14]) for(const z of [-6,4]) cs.push(cube(a,'trave'+y+z,[-34,y,z],[68,2,2],aco));
  for(let i=0;i<6;i++) cs.push(cube(a,'pe'+i,[-33+i*13,3,-6],[2,12,2],aco), cube(a,'pt'+i,[-33+i*13,3,4],[2,12,2],aco), cube(a,'tr'+i,[-33+i*13,14.4,-5],[2,1.4,10],aco));
  for(const [x,c] of [[-24,P.vermelho],[-4,P.amarelo],[16,P.azul]]) cs.push(cube(g,'refletor'+x,[x,3,6],[11,10,9],(f,u,v,w,h)=>f==='south'?(Math.hypot(u-w/2+.5,v-h/2+.5)<4?'#FFE9A8':P.tinta):c)); });
await prop('tablado', (g,cs) => { const t=(f,x,y,w,h)=>f==='down'?mul(P.madeira2,.6):f==='up'?(y%4===3?P.madeira2:mul(P.madeira,1.08)):shade(P.madeira)(f,x,y,w,h);
  [[-20,0,-9,40,18,0],[-18,3,-8,38,16,5],[-21,6,-8,40,16,-4],[-17,9,-7,36,14,8]].forEach(([x,y,z,w,d,r],i)=>cs.push(cube(g,'tabua'+i,[x,y,z],[w,3,d],t,[0,r,0]))); cs.push(cube(g,'laco_a',[-9,-.2,-9.6],[3,12.6,19.2],()=>P.vermelho), cube(g,'laco_b',[8,-.2,-9.6],[3,12.6,19.2],()=>P.amarelo)); });

// Cavalete de obra sobre um pilar de pedra: o eixo da gangorra onde não passa trem. O topo
// fica em y = 0, como no truque.
await prop('cavalete', (g,cs) => { const pau=shade(P.madeira2), pedra=(f,x,y,w,h)=>f==='up'?'#8B8594':y%6===5||(x+(y/6|0)*5)%10===0?'#4F4658':'#6E6878';
  cs.push(cube(g,'pino',[-2.5,-3,-24],[5,3,48],()=>P.amarelo), cube(g,'viga',[-3,-7,-24],[6,4,48],shade(P.vermelho)));
  for(const z of [-22,18]) cs.push(cube(g,'perna_a'+z,[-2,-22,z],[4,18,4],pau,[0,0,28],[0,-5,z]), cube(g,'perna_b'+z,[-2,-22,z+.1],[4,18,3.8],pau,[0,0,-28],[0,-5,z]), cube(g,'trava'+z,[-7,-15,z+.5],[14,2.4,3],pau));
  cs.push(cube(g,'pilar',[-14,-100,-26],[28,80,52],pedra)); });

// Cenário de Porto Alegre. Usina e mercado seguem os prédios de verdade, inteiros e parados.
const janelas=(parede,vidro,passo,vao,alto)=>(f,x,y,w,h)=>f==='up'?mul(parede,1.08):f==='down'?mul(parede,.6):y<2?mul(parede,1.12):(x%passo)>=passo-vao&&x<w-2&&y%alto>=3&&y<h-3?((x*7+(y/alto|0)*3)%5===0?'#FFE08A':vidro):x>=w-2?mul(parede,.86):parede;
await prop('usina', (g,cs) => { const branco='#EFE6D2', tijolo=(f,x,y,w,h)=>f==='up'?P.tinta:y%8===7?mul('#C9A27C',.82):x>=w-3?mul('#C9A27C',.85):'#D8B48E';
  cs.push(cube(g,'corpo',[-60,0,-22],[96,46,44],janelas(branco,'#3F6E86',12,7,15)), cube(g,'faixa',[-61,46,-23],[98,4,46],()=>'#C9BBA0'), cube(g,'alto',[-44,50,-16],[60,14,30],janelas(branco,'#3F6E86',10,5,13)), cube(g,'tampo',[-45,64,-17],[62,3,32],()=>'#C9BBA0'), cube(g,'anexo',[36,0,-14],[12,24,34],janelas(branco,'#3F6E86',10,6,12)));
  octagon(cs,g,'chamine_a',11,0,60,tijolo); octagon(cs,g,'chamine_b',9.4,60,62,tijolo); octagon(cs,g,'boca',10.6,122,6,()=>'#A8503C'); for(const c of cs.slice(-6)) { c.from[0]+=60; c.to[0]+=60; c.origin[0]+=60; } });

await prop('mercado', (g,cs) => { const oca='#E8B04B', branco=P.creme;
  const andar=(f,x,y,w,h)=>{ if(f==='up'||f==='down') return mul(oca,f==='up'?1.05:.6); if(y===0||y===h-1) return branco; const u=x%12, dx=Math.min(u-2,9-u); if(dx>=0&&y>=4&&y<h-1){ if(dx+(y-4)>=2) return dx===0?branco:y<9?'#FFE08A':P.verde; return branco; } return oca; };
  cs.push(cube(g,'terreo',[-60,0,-22],[120,26,44],andar), cube(g,'cornija',[-61,26,-23],[122,3,46],()=>branco), cube(g,'sobrado',[-60,29,-22],[120,22,44],andar), cube(g,'cornija_b',[-61,51,-23],[122,3,46],()=>branco), cube(g,'telhado',[-56,54,-18],[112,4,36],shade('#C2563A')));
  for(const x of [-64,42]) cs.push(cube(g,'torre'+x,[x,0,-26],[22,60,52],andar), cube(g,'beiral'+x,[x-2,60,-28],[26,3,56],()=>branco), cube(g,'telha_a'+x,[x,63,-26],[22,5,52],shade('#C2563A')), cube(g,'telha_b'+x,[x+4,68,-20],[14,5,40],shade('#A8452E')));
  cs.push(cube(g,'porta',[-9,0,21.4],[18,24,1.6],(f,x,y,w,h)=>x<2||x>=w-2||y<2?branco:x===(w>>1)?P.tinta:P.verde), cube(g,'toldo_a',[-54,16,20],[34,3,10],(f,x)=>(x>>2)%2?P.vermelho:P.creme,[16,0,0]), cube(g,'toldo_b',[20,16,20],[34,3,10],(f,x)=>(x>>2)%2?P.amarelo:P.creme,[16,0,0])); });

await prop('predio_a', (g,cs) => { cs.push(cube(g,'corpo',[-22,0,-18],[44,104,36],janelas('#E27A6E','#3B4F6B',10,6,11)), cube(g,'loja',[-24,0,-20],[48,14,40],janelas(P.creme,P.azul,12,8,14)), cube(g,'caixa',[-10,104,-8],[18,9,16],shade('#C9BBA0')), cube(g,'antena',[4,113,-1],[1.6,16,1.6],()=>P.metal)); });
await prop('predio_b', (g,cs) => { cs.push(cube(g,'corpo',[-26,0,-16],[52,72,32],janelas('#7FB3A6','#33506B',13,8,12)), cube(g,'sacada',[-27,70,-17],[54,4,34],()=>P.creme), cube(g,'caixa',[2,74,-8],[16,8,16],shade('#A8503C'))); for(let i=1;i<5;i++) cs.push(cube(g,'laje'+i,[-27,i*12+3,-17],[54,1.6,35],()=>P.creme)); });

await prop('jacaranda', (g,cs) => { const flor=(f,x,y,w,h)=>f==='down'?'#54408F':(x*3+y)%7===0?'#C3B4F2':(x+y*2)%5===0?'#6B55B0':'#8F78D6';
  octagon(cs,g,'tronco',3,0,24,shade('#5B4038')); cs.push(cube(g,'galho_a',[-1.5,17,-1.5],[3,17,3],shade('#5B4038'),[0,0,32],[0,17,0]), cube(g,'galho_b',[-1.5,17,-1.5],[3,17,3],shade('#5B4038'),[0,0,-32],[0,17,0]));
  octagon(cs,g,'copa_a',22,25,9,flor); octagon(cs,g,'copa_b',25,32,8,flor); octagon(cs,g,'copa_c',15,39,7,flor); octagon(cs,g,'tapete',17,0,.6,(f,x,y)=>(x*5+y*3)%7<3?'#8F78D6':'#6B55B0'); });

// O letreiro da festa, com lâmpadas em volta.
await prop('letreiro', (g,cs) => { const L=['ooo.ooo..oo.ooo..o.','o...o...o....o..o.o','oo..oo...o...o..ooo','o...o.....o..o..o.o','o...ooo.oo...o..o.o'];
  const placa=(f,x,y,w,h)=>{ if(f!=='south'&&f!=='north') return P.vermelho2; if(x<3||y<3||x>=w-3||y>=h-3) return (x+y)%4<2?'#FFE08A':P.vermelho2; const u=(x-6)>>1, v=(y-6)>>1; return (L[v]||'')[u]==='o'?P.creme:P.vermelho; };
  cs.push(cube(g,'placa',[-25,8,-2],[50,22,4],placa), cube(g,'pe_a',[-20,0,-1.5],[3,8,3],()=>P.metal), cube(g,'pe_b',[17,0,-1.5],[3,8,3],()=>P.metal));
  for(const x of [-18,-6,6,18]) cs.push(cube(g,'luz'+x,[x-2,30,-2],[4,4,4],()=>'#FFE08A')); });

// Espeto deitado em z, de 5 m. O topo fica em y = 0, onde se pisa, e ele gira no próprio eixo.
await prop('espeto', (g,cs) => { const R=11.2, carne=(f,x,y,w,h)=>(x*2+y*3)%11===0?'#E8A46E':(x+y)%6===0?'#6E2A1E':'#9A4630', gordura=(f,x,y)=>(x+y)%7===0?'#E0B98A':'#F6DDB4', salsa=(f,x,y)=>(x+y)%5===0?'#E8742C':'#B23A24', cebola=(f,x,y)=>x%3===0?'#D98AB0':'#F3D3E2', verde=(f,x,y)=>(x+y)%4===0?'#8FCB5C':'#4E9150';
  const rolo=(n,z,d,r,p)=>{ for(let i=0;i<4;i++) cs.push(cube(g,n+i,[-r,-R-r*.414,z+i*.02],[2*r,r*.828,d],p,[0,0,i*45],[0,-R,0])); };
  rolo('carne_a',-38,17,R,carne); rolo('gordura_a',-38.6,3,R+.05,gordura); rolo('verde',-21,6,R-1,verde); rolo('salsa',-15,14,R-.8,salsa); rolo('cebola',-1,5,R-.6,cebola); rolo('carne_b',4,18,R,carne); rolo('gordura_b',19.6,3,R+.05,gordura); rolo('salsa_b',22,16,R-.8,salsa);
  cs.push(cube(g,'ferro',[-1.6,-R-1.6,-56],[3.2,3.2,104],()=>P.metal), cube(g,'cabo',[-2.8,-R-2.8,44],[5.6,5.6,18],shade(P.madeira2)), cube(g,'pino',[-5,-R-1,50],[10,2,3],()=>P.amarelo)); });

// Grelha de 5,6 por 6 m, com o eixo no centro.
await prop('grelha', (g,cs) => { const aco=(f,x,y,w,h)=>f==='down'?'#4A4452':f==='up'?'#9A97A6':'#6E6878'; for(let i=0;i<10;i++) cs.push(cube(g,'barra'+i,[-44+i*9.3,-1.5,-46],[3.4,3,92],aco)); for(const z of [-48,-2,44]) cs.push(cube(g,'trave'+z,[-45,-1.9,z],[90,3.8,4],aco)); });
