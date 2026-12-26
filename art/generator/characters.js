// Os quatro da turma: mesmo esqueleto, mesmas animações; muda a silhueta.
// Os blocos têm sufixo _mesh porque a Godot exige nomes únicos e o nome limpo é do pivô.
const rig = () => { const root=group('root',[0,0,0]), body=group('body',[0,7,0],root), head=group('head',[0,16,0],body), arm_l=group('arm_l',[-5.5,15,0],body), arm_r=group('arm_r',[5.5,15,0],body), leg_l=group('leg_l',[-2.6,7,0],root), leg_r=group('leg_r',[2.6,7,0],root); group('hold',[0,12,-8],body); return {root,body,head,arm_l,arm_r,leg_l,leg_r}; };
const legs = (R,p) => [cube(R.leg_l,'leg_l_mesh',[-4.6,0,-2],[4,7,4],p), cube(R.leg_r,'leg_r_mesh',[.6,0,-2],[4,7,4],p)];
const arms = (R,p) => [cube(R.arm_l,'arm_l_mesh',[-8.5,7,-2],[3,9,4],p), cube(R.arm_r,'arm_r_mesh',[5.5,7,-2],[3,9,4],p)];
const torso = (R,p) => cube(R.body,'torso',[-5,7,-3],[10,9,6],p);
const headCube = (R,p) => cube(R.head,'head_mesh',[-5.5,16,-5],[11,12,10],p);
const face = (hair,skinTone) => (f,x,y,w,h)=>{ if(f==='south'||f==='up')return mul(hair,1+(x%3===0?.12:0)); if(f==='east'||f==='west'){ const back=f==='east'?x>w-4:x<3; return back||y<4?hair:skinTone; }
  if(f==='down')return mul(skinTone,.7); if(y<4||((x===0||x===w-1)&&y<9))return hair; if((x===2||x===3||x===w-4||x===w-3)&&y>=5&&y<=7)return P.tinta; if(y===8&&(x===1||x===w-2))return P.rosa; if(y===10&&x>=5&&x<=6)return mul(skinTone,.65); return skinTone; };
const trousers = (cloth,boot) => (f,x,y,w,h)=> y>=h-3?boot:mul(cloth,f==='down'?.7:1);
const sleeve = (cloth,cuff,hand) => (f,x,y,w,h)=> y>=h-2||f==='down'?hand:y===h-3?cuff:shade(cloth)(f,x,y,w,h);

// Animações. Braço: X positivo leva para a frente; Z negativo abre
// o esquerdo para fora e Z positivo abre o direito. Nada move o root:
// quem anda e pula é o jogo.
function animations(R){
  const an=(name,len,loop,keys)=>{ const a=new Animation({name,length:len,loop:loop?'loop':'once',snapping:24}).add(false);
    for(const k in keys){ const [g,ch]=k.split('.'); for(const [t,x,y,z] of keys[k]) a.getBoneAnimator(R[g]).addKeyframe({channel:ch,time:t,interpolation:'linear',data_points:[{x,y,z}]}); } };
  const sw=(A,L)=>[[0,A,0,0],[L/4,0,0,0],[L/2,-A,0,0],[L*.75,0,0,0],[L,A,0,0]]; const bob=(b,L)=>[[0,0,0,0],[L/4,0,b,0],[L/2,0,0,0],[L*.75,0,b,0],[L,0,0,0]];
  const hold=(L,x,y,z)=>[[0,x,y,z],[L,x,y,z]]; const UP=[80,0,0];
  an('idle',1.6,true,{'body.position':[[0,0,0,0],[.8,0,-.5,0],[1.6,0,0,0]],'head.rotation':[[0,0,0,0],[.8,2,0,0],[1.6,0,0,0]],'arm_l.rotation':[[0,0,0,3],[.8,0,0,6],[1.6,0,0,3]],'arm_r.rotation':[[0,0,0,-3],[.8,0,0,-6],[1.6,0,0,-3]]});
  an('walk',.6,true,{'leg_l.rotation':sw(38,.6),'leg_r.rotation':sw(-38,.6),'arm_l.rotation':sw(-32,.6),'arm_r.rotation':sw(32,.6),'body.position':bob(1.2,.6),'body.rotation':[[0,-5,4,0],[.3,-5,-4,0],[.6,-5,4,0]]});
  an('pick',.8,false,{'body.rotation':[[0,0,0,0],[.3,-42,0,0],[.4,-42,0,0],[.8,5,0,0]],'body.position':[[0,0,0,0],[.3,0,-2,2],[.4,0,-2,2],[.8,0,0,0]],'arm_l.rotation':[[0,0,0,0],[.3,70,0,0],[.8,...UP]],'arm_r.rotation':[[0,0,0,0],[.3,70,0,0],[.8,...UP]],'head.rotation':[[0,0,0,0],[.3,18,0,0],[.8,-5,0,0]]});
  an('carry',.7,true,{'leg_l.rotation':sw(26,.7),'leg_r.rotation':sw(-26,.7),'arm_l.rotation':hold(.7,...UP),'arm_r.rotation':hold(.7,...UP),'body.position':bob(.8,.7),'body.rotation':[[0,6,0,2],[.35,6,0,-2],[.7,6,0,2]]});
  // Braço erguido ou aberto atravessaria a cabeça: o ombro sai para fora e para baixo.
  const reach=(side,t,k=1)=>[t,side*1.8*k,-1.7*k,0];
  const wide=(a,b)=>({'arm_l.position':[reach(-1,a),reach(-1,b)],'arm_r.position':[reach(1,a),reach(1,b)]});
  an('jump',.5,false,{'arm_l.position':[reach(-1,0,0),reach(-1,.2),reach(-1,.5)],'arm_r.position':[reach(1,0,0),reach(1,.2),reach(1,.5)],'body.position':[[0,0,-1.5,0],[.15,0,0,0],[.5,0,0,0]],'leg_l.position':[[0,0,0,0],[.15,0,1,0],[.5,0,1,0]],'leg_r.position':[[0,0,0,0],[.15,0,.5,0],[.5,0,.5,0]],
    'leg_l.rotation':[[0,0,0,0],[.2,35,0,0],[.5,30,0,0]],'leg_r.rotation':[[0,0,0,0],[.2,-28,0,0],[.5,-22,0,0]],'arm_l.rotation':[[0,0,0,-10],[.2,25,0,-95],[.5,20,0,-80]],'arm_r.rotation':[[0,0,0,10],[.2,25,0,95],[.5,20,0,80]],'head.rotation':[[0,0,0,0],[.2,8,0,0],[.5,6,0,0]]});
  an('fall',.4,true,{...wide(0,.4),'body.rotation':hold(.4,8,0,0),'head.rotation':hold(.4,-8,0,0),'arm_l.rotation':[[0,20,0,-105],[.2,-20,0,-130],[.4,20,0,-105]],'arm_r.rotation':[[0,-20,0,130],[.2,20,0,105],[.4,-20,0,130]],'leg_l.rotation':sw(30,.4),'leg_r.rotation':sw(-30,.4)});
  // Sem joelho: agachar é encurtar a perna.
  const low=y=>[[0,0,y,0],[.8,0,y-.3,0],[1.6,0,y,0]];
  an('crouch',1.6,true,{'body.position':low(-3.85),'body.rotation':hold(1.6,-8,0,0),'head.rotation':hold(1.6,6,0,0),'leg_l.position':hold(1.6,-.5,-3.85,0),'leg_r.position':hold(1.6,.5,-3.85,0),'leg_l.scale':hold(1.6,1.15,.45,1.15),'leg_r.scale':hold(1.6,1.15,.45,1.15),
    'arm_l.rotation':hold(1.6,25,0,-16),'arm_r.rotation':hold(1.6,25,0,16)});
  an('drop',.5,false,{'arm_l.rotation':[[0,...UP],[.22,45,0,-8],[.5,0,0,3]],'arm_r.rotation':[[0,...UP],[.22,45,0,8],[.5,0,0,-3]],'body.rotation':[[0,6,0,0],[.22,-30,0,0],[.5,0,0,0]],'body.position':[[0,0,0,0],[.22,0,-1.5,1.5],[.5,0,0,0]],'head.rotation':[[0,0,0,0],[.22,15,0,0],[.5,0,0,0]]});
  an('push',.8,true,{'body.rotation':hold(.8,-20,0,0),'body.position':bob(.6,.8),'head.rotation':hold(.8,14,0,0),'arm_l.rotation':hold(.8,108,0,0),'arm_r.rotation':hold(.8,108,0,0),'leg_l.rotation':sw(30,.8),'leg_r.rotation':sw(-30,.8)});
  const skid=[[0,0,-1.2,0],[.2,0,-1.6,0],[.4,0,-1.2,0]];
  an('slide',.4,true,{...wide(0,.4),'body.rotation':[[0,20,0,4],[.2,20,0,-4],[.4,20,0,4]],'body.position':skid,'leg_l.position':hold(.4,0,-.4,0),'leg_r.position':hold(.4,0,.3,0),'leg_l.rotation':hold(.4,42,0,0),'leg_r.rotation':hold(.4,20,0,0),'head.rotation':hold(.4,-12,0,0),
    'arm_l.rotation':[[0,30,0,-65],[.2,10,0,-95],[.4,30,0,-65]],'arm_r.rotation':[[0,10,0,95],[.2,30,0,65],[.4,10,0,95]]});
  // Planar: braços abertos seguram o pano acima da cabeça.
  an('glide',.6,true,{...wide(0,.6),'body.rotation':[[0,-6,0,3],[.3,-6,0,-3],[.6,-6,0,3]],'arm_l.rotation':hold(.6,0,0,-150),'arm_r.rotation':hold(.6,0,0,150),'leg_l.rotation':[[0,14,0,0],[.3,-6,0,0],[.6,14,0,0]],'leg_r.rotation':[[0,-6,0,0],[.3,14,0,0],[.6,-6,0,0]],
    ...(R.cloth?{'cloth.position':hold(.6,0,20,-7),'cloth.rotation':[[0,-78,0,0],[.3,-84,0,0],[.6,-78,0,0]],'cloth.scale':hold(.6,1.8,1.5,1)}:{})});
  const hop=[[0,0,0,0],[.15,0,2.2,0],[.3,0,0,0],[.45,0,2.2,0],[.6,0,0,0]];
  an('cheer',.6,true,{...wide(0,.6),'body.position':hop,'leg_l.position':hop,'leg_r.position':hop,'head.rotation':hold(.6,8,0,0),'arm_l.rotation':[[0,0,0,-125],[.15,0,0,-140],[.3,0,0,-125],[.45,0,0,-140],[.6,0,0,-125]],'arm_r.rotation':[[0,0,0,125],[.15,0,0,140],[.3,0,0,125],[.45,0,0,140],[.6,0,0,125]]});
  // Segundo pulo: o fole abre e fecha com força e empurra a pessoa para cima.
  an('leap',.5,false,{'body.rotation':[[0,-10,0,0],[.15,12,0,0],[.5,0,0,0]],'leg_l.rotation':[[0,40,0,0],[.2,-20,0,0],[.5,10,0,0]],'leg_r.rotation':[[0,40,0,0],[.2,-20,0,0],[.5,-10,0,0]],
    'arm_l.rotation':[[0,60,0,-60],[.15,60,0,10],[.5,40,0,-40]],'arm_r.rotation':[[0,60,0,60],[.15,60,0,-10],[.5,40,0,40]],
    ...(R.bellows?{'bellows.scale':[[0,1.5,1,1],[.15,.6,1,1],[.5,1,1,1]]}:{})});
  // Pancada: ergue, desce de uma vez e fica embaixo até o peso passar.
  an('slam',1,false,{'body.rotation':[[0,0,0,0],[.12,14,0,0],[.22,-44,0,0],[.75,-40,0,0],[1,0,0,0]],'body.position':[[0,0,0,0],[.12,0,1,0],[.22,0,-3,1],[.75,0,-3,1],[1,0,0,0]],
    'arm_l.rotation':[[0,0,0,0],[.12,165,0,8],[.22,62,0,8],[.75,58,0,8],[1,0,0,0]],'arm_r.rotation':[[0,0,0,0],[.12,165,0,-8],[.22,62,0,-8],[.75,58,0,-8],[1,0,0,0]],'head.rotation':[[0,0,0,0],[.22,20,0,0],[.75,18,0,0],[1,0,0,0]]});
  an('throw',.4,false,{'body.rotation':[[0,16,0,0],[.12,-24,0,0],[.4,0,0,0]],'arm_l.rotation':[[0,150,0,0],[.12,70,0,0],[.4,0,0,3]],'arm_r.rotation':[[0,150,0,0],[.12,70,0,0],[.4,0,0,-3]],'head.rotation':[[0,-8,0,0],[.12,12,0,0],[.4,0,0,0]]});
  // No colo de alguém: deitado de costas, balançando as pernas.
  an('held',.5,true,{'body.rotation':[[0,24,0,5],[.25,24,0,-5],[.5,24,0,5]],'leg_l.rotation':[[0,85,0,0],[.25,50,0,0],[.5,85,0,0]],'leg_r.rotation':[[0,50,0,0],[.25,85,0,0],[.5,50,0,0]],...wide(0,.5),'arm_l.rotation':[[0,10,0,-120],[.25,-10,0,-95],[.5,10,0,-120]],'arm_r.rotation':[[0,-10,0,95],[.25,10,0,120],[.5,-10,0,95]]});
}
async function character(name,build){ await start(name); const R=rig(); skin(name,build(R)); animations(R); await save(name); }

// Costureira: vestido de chita, fita métrica no pescoço, agulha no coque e o pano nas costas.
await character('costureira', R => {
  R.cloth=group('cloth',[0,16,3.4],R.body);
  const dress=chita(P.vermelho,P.creme,P.amarelo), pano=chita(P.verde,P.amarelo,P.vermelho), tape=(f,x,y,w,h)=>(x+y)%3===0?P.tinta:P.amarelo;
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-2?P.sola:P.pele1), cube(R.body,'torso',[-4,8,-2.5],[8,8,5],shade(P.vermelho)), ...arms(R,(f,x,y,w,h)=>y<4&&f!=='down'?shade(P.vermelho)(f,x,y,w,h):P.pele1), headCube(R,face(P.cabelo,P.pele1)) ];
  octagon(cs,R.body,'saia_cima',5.6,6.5,3,dress); octagon(cs,R.body,'saia_baixo',7.6,3,4,dress);
  cs.push(cube(R.body,'babado',[-7.7,2.6,-4.8],[15.4,1,9.6],()=>P.creme), cube(R.body,'cinto',[-4.6,9,-3],[9.2,1.4,6],()=>P.amarelo),
    cube(R.body,'fita_l',[-4,9.5,-3.3],[1.6,6.5,.6],tape), cube(R.body,'fita_r',[2.4,7,-3.3],[1.6,9,.6],tape),
    cube(R.head,'cabelo_topo',[-6,26.5,-5.4],[12,2.5,11],shade(P.cabelo)), cube(R.head,'coque',[-3.5,28.6,-1],[7,5.5,7],shade(P.cabelo)), cube(R.head,'laco',[-4,28.6,-1.5],[8,1.4,8],()=>P.amarelo),
    cube(R.head,'agulha',[-9,31,1.6],[18,1.1,1.1],(f,x)=>x<2?P.tinta:P.metal,[0,0,28],[0,31,2]), cube(R.head,'linha',[6,33.6,1.2],[1.2,5,1.2],()=>P.vermelho,[0,0,-12],[6,38,2]),
    cube(R.cloth,'pano',[-7,1.5,3.4],[14,14.5,.9],pano), cube(R.cloth,'no_l',[-7.5,14.6,2.6],[3,2,2],()=>P.verde), cube(R.cloth,'no_r',[4.5,14.6,2.6],[3,2,2],()=>P.verde));
  return cs; });

const plaid=(a,b)=>(f,x,y,w,h)=>{ const v=(x%5===2)!==(y%5===2)?mul(a,.8):x%5===2?b:a; return f==='down'?mul(v,.7):y>=h-1?mul(v,.85):v; };
const slats=c=>(f,x,y,w,h)=> f==='down'?mul(c,.6):y%4===3?mul(c,.55):shade(c)(f,x,1,w,3);

// Sanfoneiro: chapéu de aba, lenço vermelho e a sanfona aberta no peito.
await character('sanfoneiro', R => {
  R.bellows=group('bellows',[0,11.5,-5],R.body);
  const fole=(f,x,y,w,h)=>f==='down'?mul(P.vermelho,.5):x%2?P.vermelho2:P.creme, caixa=(f,x,y,w,h)=>f==='north'&&x>0&&x<w-1&&y>0&&y<h-1&&(x+y)%2?P.metal:shade(P.vermelho)(f,x,y,w,h);
  const teclas=(f,x,y,w,h)=>f==='north'&&y>0&&y<h-1?(y%2&&x>0?P.tinta:P.creme):shade(P.tinta)(f,x,y,w,h), shirt=shade(P.creme);
  return [ ...legs(R,(f,x,y,w,h)=>y>=h-3?P.sola:mul(P.azul,f==='down'?.7:x%4===0?.85:1)), torso(R,shirt), ...arms(R,sleeve(P.creme,P.creme,P.pele2)), headCube(R,face(P.cabelo,P.pele2)),
    cube(R.body,'cinto',[-5.4,6.8,-3.4],[10.8,1.6,6.8],()=>P.sola), cube(R.body,'lenco',[-4,14.6,-3.8],[8,1.8,7.6],()=>P.vermelho), cube(R.body,'lenco_no',[-1.2,12.6,-4],[2.4,2.6,1],()=>P.vermelho2),
    cube(R.bellows,'fole',[-5.5,8,-7.6],[11,7,4],fole), cube(R.bellows,'caixa_l',[-8.5,7.4,-8],[3,8.2,4.8],caixa), cube(R.bellows,'caixa_r',[5.5,7.4,-8],[3,8.2,4.8],teclas),
    cube(R.head,'aba',[-9,26.4,-8.5],[18,1.2,17],shade(P.madeira2)), cube(R.head,'copa',[-5,27.5,-4.5],[10,4,9],shade(P.madeira2)), cube(R.head,'fita',[-5.2,27.5,-4.7],[10.4,1.2,9.4],()=>P.tinta) ];
});

// Feirante: avental listrado, bigode e o caixote de frutas nas costas.
await character('feirante', R => {
  const avental=(f,x,y,w,h)=>{ const v=x%4<2?P.verde:P.creme; return f==='down'?mul(v,.7):y===h-1?mul(v,.8):v; }, fruta=(c)=>(f,x,y,w,h)=>f==='up'&&x===0&&y===0?P.creme:shade(c)(f,x,y,w,h);
  const cs=[ ...legs(R,trousers('#5A4A6A',P.sola)), cube(R.body,'torso',[-6.2,7,-4],[12.4,9.4,8],shade(P.amarelo)), ...arms(R,sleeve(P.amarelo,P.creme,P.pele3)), headCube(R,face('#7A4A2A',P.pele3)),
    cube(R.body,'avental',[-5,4.5,-4.9],[10,10,1],avental), cube(R.body,'laco',[-6.5,9,-4.4],[13,1.4,8.8],()=>P.verde), cube(R.head,'bigode',[-3.5,18.2,-5.8],[7,1.6,1],()=>'#7A4A2A'),
    cube(R.head,'bone',[-6,26,-5.6],[12,3,11.2],shade(P.verde)), cube(R.head,'bone_aba',[-5,26,-9],[10,1.1,4],shade(P.verde)),
    cube(R.body,'caixote',[-7.5,9,4.2],[15,10,8],slats(P.madeira)) ];
  [[-6.5,P.vermelho,5],[-2.4,P.amarelo,5.2],[1.8,'#E8742C',5],[-4.8,'#68A854',8.4],[-.4,P.vermelho,8.2],[3.4,P.amarelo,8.4]].forEach(([x,c,z],i)=>cs.push(cube(R.body,'fruta'+i,[x,18,z],[3.8,3.4,3.4],fruta(c))));
  return cs;
});

// Pedreiro: o maior de todos, de capacete, macacão e marreta na mão.
await character('pedreiro', R => {
  const jeans=(f,x,y,w,h)=>f==='north'&&(y===2&&x>3&&x<w-4)?P.amarelo:shade(P.azul)(f,x,y,w,h), braco=(f,x,y,w,h)=>y<4&&f!=='down'?shade(P.creme)(f,x,y,w,h):P.pele4;
  const barba=(f,x,y,w,h)=>f==='north'&&x>3&&x<w-4&&y<2?mul(P.pele4,.6):'#22151A';
  return [ cube(R.leg_l,'leg_l_mesh',[-5.8,0,-2.6],[5.2,7,5.2],trousers(P.azul,'#C98A2C')), cube(R.leg_r,'leg_r_mesh',[.6,0,-2.6],[5.2,7,5.2],trousers(P.azul,'#C98A2C')),
    cube(R.body,'torso',[-7.2,7,-4.4],[14.4,10,8.8],shade(P.creme)), cube(R.body,'macacao',[-7.5,6.6,-4.8],[15,5.6,9.6],shade(P.azul)), cube(R.body,'peitilho',[-4.5,11,-5],[9,4.6,1],jeans), cube(R.body,'alca_l',[-4.5,15,-4.8],[2,2.3,9.6],()=>P.azul), cube(R.body,'alca_r',[2.5,15,-4.8],[2,2.3,9.6],()=>P.azul),
    cube(R.arm_l,'arm_l_mesh',[-11.4,6.6,-2.4],[4.6,10,4.8],braco), cube(R.arm_r,'arm_r_mesh',[6.8,6.6,-2.4],[4.6,10,4.8],braco), headCube(R,face('#22151A',P.pele4)), cube(R.head,'barba',[-5.8,15.6,-5.7],[11.6,3.6,6],barba),
    cube(R.head,'capacete',[-6.4,24.6,-6],[12.8,4.4,12],shade(P.amarelo)), cube(R.head,'capacete_aba',[-6.6,24.4,-9],[13.2,1.2,15],shade(P.amarelo)), cube(R.head,'capacete_topo',[-1.6,28.4,-5],[3.2,1.6,10],()=>'#E0982A'),
    cube(R.arm_r,'cabo',[8.4,7.4,-13],[1.5,1.5,17],shade(P.madeira)), cube(R.arm_r,'marreta',[5.6,5.4,-18],[7,5.4,5.4],(f,x,y,w,h)=>f==='east'||f==='west'?mul(P.metal,.85):shade('#8B8594')(f,x,y,w,h)) ];
});
