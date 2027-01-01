// 크라켄(강철 오징어) 부위 도트 → art/pixel/kraken.png (1칸 = 기준 도트 1개) + scripts/kraken_dots.gd
// 실행: node tools/art/pixel/export_kraken.js   (kraken_draft.js 의 D안 그림을 그대로 부위별로 잘라 낸다)
const fs=require('fs'),path=require('path'),X=require('./pix.js'),K=require('./kraken_draft.js');
const {cv,H,ROOT:RT,EYE,at}=K,{R}=X,I=R.iron,E=R.blood,C=R.cyan,S=R.steel,M=R.ember,ROOT=path.resolve(__dirname,'../../..'),DEG=Math.PI/180;
const W=cv.W,Hh=cv.H,sprites=[],one={},seq={},AT=[0,-460],AX=cv.CX+AT[0],AY=cv.CY+AT[1],WHITE=255;
const LY=f=>{const L=cv.layer();f(L);return L;};
// ax, ay = 기준 칸. 게임은 (기준 위치의 칸 + ox, oy) 에 왼쪽 위 모서리를 맞춘다
function trim(L,ax,ay,id){let x0=W,y0=Hh,x1=-1,y1=-1;for(let y=0;y<Hh;y++)for(let x=0;x<W;x++)if(L[y*W+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림: '+id);if(x0===0||y0===0||x1===W-1||y1===Hh-1)throw new Error('판을 벗어남: '+id);
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)d.set(L.subarray((y0+y)*W+x0,(y0+y)*W+x0+w),y*w);const s={id,w,h,d,ox:x0-ax,oy:y0-ay};sprites.push(s);return s;}
const fixed=(id,f)=>one[id]=trim(LY(f),cv.CX,cv.CY,id);                 // 바닥 원점 기준, 제자리 부위
const pin=(id,f)=>one[id]=trim(LY(L=>f(L,AT)),AX,AY,id);                // 자기 가운데 기준
const turn=(id,step,f)=>{const q=[];for(let a=0;a<360;a+=step)q.push(trim(LY(L=>f(L,a*DEG)),AX,AY,id+a));seq[id]={a0:0,step,f:q};};
const steps=(id,q,f,ax=cv.CX,ay=cv.CY)=>seq[id]={a0:0,step:1,f:q.map((v,k)=>trim(LY(L=>f(L,v,k)),ax,ay,id+k))};

// 외투막 세 토막 (위 토막이 숨쉬며 오르내리므로 덮인 자리까지 미리 그늘을 넣는다)
H.win=[];
const PL=[0,1,2].map(n=>LY(L=>H.plate(L,n)));
PL.forEach((L,n)=>{if(n<2){const M=PL[n+1];for(let i=W*8;i<L.length;i++){if(!L[i])continue;for(let k=0;k<8;k++)if(M[i-W*k]){L[i]=X.DARK[L[i]];break;}}}one['plate_'+n]=trim(L,cv.CX,cv.CY,'plate'+n);});
fixed('tail',H.tail);fixed('collar',H.collar);
for(const [e,q] of [['l',-1],['r',1]]){fixed('spar_'+e,L=>H.spar(L,q));for(const n of [0,1,2])fixed('fin_'+e+n,L=>H.blade(L,q,n,0,0));}   // 펄럭임은 게임이 세로줄을 밀어 만든다
const WIN=H.win;H.win=null;

// 어깨 원판과 관절: 청록 = 방어막에 동력을 보내는 중, 붉음 = 코어가 드러남, 꺼짐 = 끊긴 자리
for(const [id,h] of [['boss',0],['boss_hot',1],['boss_off',-1]])pin(id,(L,c)=>H.boss(L,c,h));
// 촉수 마디: 뿌리(0)에서 끝(N-1)까지. 길이 비율은 kraken.gd 가 같은 표를 쓴다
const N=H.n,L0=41.2,LEN=[];for(let i=0;i<N;i++)LEN.push(L0*(1-.62*i/N));const sum=LEN.reduce((a,b)=>a+b),cum=[0];for(const l of LEN)cum.push(cum[cum.length-1]+l/sum);
for(let i=0;i<N;i++){const w=K.wid(cum[i]),e=K.wid(cum[i+1]);for(const [n,s] of [['l',-1],['r',1]])if(s<0||i<3)turn(`link_${n}${i}`,3,(L,a)=>H.link(L,at(AT,a),LEN[i],w,e,s,i<3));else seq['link_r'+i]=seq['link_l'+i];
 pin('joint_'+i,(L,c)=>H.joint(L,c,e,S));pin('joint_hot_'+i,(L,c)=>H.joint(L,c,e,M));}
const HL=38;turn('rod',2,(L,a)=>H.rodAt(L,at(AT,a),HL));pin('knob',H.knob);
turn('tip',5,(L,a)=>H.tip(L,AT,a));turn('club',5,(L,a)=>H.club(L,AT,a));

// 눈: 받침 / 홍채(조리개가 도는 여섯 장) / 동공(좁음·보통·넓음) / 반짝임. 눈꺼풀은 없다
fixed('eye',H.socket);const mid=f=>(L,v)=>f(L,AT,v);
steps('iris',[0,1/6,2/6,3/6,4/6,5/6],mid(H.iris),AX,AY);pin('iris_off',(L,c)=>H.iris(L,c,0,1));steps('pupil',[2,3,4,5,6],mid(H.pupil),AX,AY);pin('shine',H.shine);
const V=X.R?X.R.violet:K.V;steps('iris_v',[0,1/6,2/6,3/6,4/6,5/6],(L,v)=>H.iris(L,AT,v,0,V),AX,AY);steps('pupil_v',[2,3,4,5,6],(L,v)=>H.pupil(L,AT,v,V),AX,AY);   // 패리 불가 공격을 모을 때 = 보라
// 방어막 판 · 떨어진 자리 · 동력선 · 끊긴 자리
const others=j=>[0,1,2,3,4,5].filter(k=>k!==j),all=LY(L=>K.shield(L,[0,1,2,3,4,5]));
for(let j=0;j<6;j++){const only=LY(L=>K.shield(L,others(j)));for(let i=0;i<only.length;i++)if(only[i]&&only[i]===all[i])only[i]=0;
 one['panel_'+j]=trim(only,cv.CX,cv.CY,'panel'+j);const w=Uint8Array.from(only);for(let i=0;i<w.length;i++)if(w[i])w[i]=WHITE;one['panel_lit_'+j]=trim(w,cv.CX,cv.CY,'panellit'+j);
 fixed('gone_'+j,L=>all.forEach((c,i)=>{const a=Math.atan2((i/W|0)-cv.CY+.5-EYE[1],i%W-cv.CX+.5-EYE[0])-K.PAN[j];if(c&&Math.abs(Math.atan2(Math.sin(a),Math.cos(a)))<Math.PI/6)L[i]=c;}));
 fixed('cable_'+j,L=>K.cable(L,j));fixed('stump_'+j,L=>K.stump(L,j,1));}
// 떨어지는 껍데기 조각
turn('chunk',10,(L,a)=>K.shape(L,at(AT,a),[[-8,-5],[6,-7],[9,1],[1,6],[-8,4]],x=>I[x<-2?5:3],{hi:1}));

// 한 장으로 모은다: 키 큰 것부터 줄지어, 사이 1칸
const AW=2048,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1;if(AH>4096)throw new Error('그림판이 너무 크다 '+AH);
const px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=c===WHITE?[255,255,255]:X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
fs.mkdirSync(ROOT+'/art/pixel',{recursive:true});X.png(ROOT+'/art/pixel/kraken.png',AW,AH,px);
const rec=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`,cab=j=>{const r=RT[j],a=K.PAN[j],d=[Math.cos(a),Math.sin(a)],e=[EYE[0]+d[0]*67,EYE[1]+d[1]*67];return X.bez(r,[r[0],r[1]-46],[e[0]+d[0]*40,e[1]+d[1]*40],e,12);};
fs.writeFileSync(ROOT+'/scripts/kraken_dots.gd','# 자동 생성: node tools/art/pixel/export_kraken.js — 손으로 고치지 않는다\nextends RefCounted\n## 크라켄 부위 도트: [그림판 x, y, 폭, 높이, 기준 칸에서의 왼쪽 위 x, y] (단위 = 기준 도트)\n\nconst SHEET := preload("res://art/pixel/kraken.png")\nconst ONE := {\n'+Object.entries(one).map(([k,s])=>`\t"${k}": ${rec(s)},\n`).join('')+'}\n## 단계·각도별 그림: from = 첫 값, step = 간격 (각도는 도)\nconst SEQ := {\n'+Object.entries(seq).map(([k,s])=>`\t"${k}": {"from": ${s.a0.toFixed(1)}, "step": ${s.step.toFixed(1)}, "f": [${s.f.map(rec).join(', ')}]},\n`).join('')+`}\n## 촉수 마디 길이 (뿌리 → 끝, 도트)\nconst LINK_LEN := [${LEN.map(v=>v.toFixed(2)).join(', ')}]\n## 사냥 촉수 막대 길이\nconst ROD_LEN := ${HL.toFixed(1)}\n## 지느러미 칼날 뿌리의 가로 자리 (가운데에서, 도트)\nconst FIN_X := [${K.HINGE.map(h=>h[0].toFixed(1)).join(', ')}]\n## 외투막의 붉은 틈 창 [토막, 가운데 x, y] (바닥 원점, 도트)\nconst WINDOWS := [${WIN.map(w=>`[${w.join(', ')}]`).join(', ')}]\n## 동력선이 지나는 점 (촉수 뿌리 → 방어막 판)\nconst CABLES := [\n`+[0,1,2,3,4,5].map(j=>'\t['+cab(j).map(p=>`Vector2(${p[0].toFixed(1)}, ${p[1].toFixed(1)})`).join(', ')+'],\n').join('')+']\n');
console.log(sprites.length+'장',AW+'x'+AH);
