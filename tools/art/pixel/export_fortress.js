// 탄막 요새 부위 도트 → art/pixel/fortress.png (1칸 = 기준 도트 1개) + scripts/fortress_dots.gd
// 실행: node tools/art/pixel/export_fortress.js   (fortress.js 의 그림을 그대로 부위별로 잘라 낸다)
const fs=require('fs'),path=require('path'),X=require('./pix.js'),O=require('./fortress.js');
const {R,plot,line,tube}=X,{cv,z,Z,SD,GC,LC,ON,bar,round,ball,ring}=O,I=R.iron,B=R.bone,E=R.blood,ROOT=path.resolve(__dirname,'../../..'),DEG=Math.PI/180;
const W=cv.W,H=cv.H,sprites=[],one={},seq={};
const AT=[0,-400/Z],AX=cv.CX,AY=cv.CY-400;                              // 회전 부위를 그리는 자리
const LY=f=>{const L=cv.layer();f(L);return L;};
// ax, ay = 기준 칸. 게임은 (기준 위치의 칸 + ox, oy) 에 왼쪽 위 모서리를 맞춘다
function trim(L,ax,ay,id){let x0=W,y0=H,x1=-1,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림: '+id);if(x0===0||y0===0||x1===W-1||y1===H-1)throw new Error('판을 벗어남: '+id);
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)d.set(L.subarray((y0+y)*W+x0,(y0+y)*W+x0+w),y*w);const s={id,w,h,d,ox:x0-ax,oy:y0-ay};sprites.push(s);return s;}
const minus=(L,M)=>{const T=cv.layer();for(let i=0;i<T.length;i++)if(L[i]&&L[i]!==M[i])T[i]=L[i];return T;};
const WHITE=255;                                                        // 팔레트 밖 흰색: 게임에서 색을 곱하는 윤곽선
const near=(L,r)=>{const T=cv.layer();for(let y=r;y<H-r;y++)for(let x=r;x<W-r;x++){if(L[y*W+x])continue;let k=0;for(let j=-r;j<=r&&!k;j++)for(let i=-r;i<=r;i++)if(Math.abs(i)+Math.abs(j)<=r&&L[(y+j)*W+x+i]){k=1;break;}if(k)T[y*W+x]=WHITE;}return T;};
const fixed=(id,L)=>one[id]=trim(L,cv.CX,cv.CY,id);                    // 바닥 원점 기준, 움직이지 않는 부위
const pin=(id,L)=>one[id]=trim(L,AX,AY,id);                            // 자기 가운데 기준
const turn=(id,a0,a1,step,f)=>{const q=[];for(let a=a0;a<=a1+1e-6;a+=step)q.push(trim(LY(L=>f(L,[Math.cos(a*DEG),Math.sin(a*DEG)],a*DEG)),AX,AY,id+a));seq[id]={a0,step,f:q};};
const steps=(id,q,f)=>seq[id]={a0:0,step:1,f:q.map((v,k)=>trim(f(v,k),cv.CX,cv.CY,id+k))};
const keep=(L,f)=>LY(T=>{for(let i=0;i<T.length;i++)if(L[i]&&f(i%W-cv.CX,(i/W|0)-cv.CY))T[i]=L[i];});
const half=(L,s)=>keep(L,x=>s>0?x>=0:x<0),LR=[['l',-1],['r',1]];
const along=(c,t)=>k=>[c[0]+t[0]*k,c[1]+t[1]*k];
const pack=(...q)=>LY(T=>q.forEach(L=>X.over(T,L)));

// 몸통: 움직이는 포를 뺀 그림 + 달아오른 곳, 꺼진 곳만 덧그리는 그림
O.M.bare=1;
const body=h=>{O.M.heat=h;const L=pack(O.stacks(),O.towers(),O.hull(),O.spine(),O.roof());O.M.heat=0;return L;},B0=body(0);
fixed('body',B0);fixed('body_hot',minus(body(1),B0));fixed('body_off',minus(body(-1),B0));
steps('treads',[0,3,6,9,12,15,18,21,24,27],O.treads);fixed('ram',O.ram());

// 굴뚝: 불꽃 네 장과 연기 덩어리. 12칸 그림을 두 배로 키우되 모서리를 다시 깎아 도트 크기를 지킨다
const big=T=>{const h=T.length,w=T[0].length,g=(x,y)=>x<0||y<0||x>=w||y>=h?'.':T[y][x],o=[];
 for(let y=0;y<h;y++){let a='',b='';for(let x=0;x<w;x++){const p=g(x,y),u=g(x,y-1),r=g(x+1,y),l=g(x-1,y),d=g(x,y+1);a+=(l===u&&l!==d&&u!==r?u:p)+(u===r&&u!==l&&r!==d?r:p);b+=(d===l&&d!==r&&l!==u?l:p)+(r===d&&r!==u&&d!==l?r:p);}o.push(a,b);}return o;};
steps('flame',[0,1,2,3],k=>LY(L=>big(O.FLAME).forEach((t,j)=>[...t].forEach((ch,i)=>{if(ch==='.')return;const u=k%2?23-i:i,w=Math.round(Math.sin(j*.45+k*1.6)*(1-j/24)*2.4);plot(cv,L,u-12+w+cv.CX,j-22+cv.CY-100,E[+ch]);}))));
seq.flame.f.forEach(s=>s.oy+=100);
const PUFF=[5,6.5,8,9.5,11,12.5];
for(const [id,hi,lo] of [['puff',4,3],['puff_dark',3,2]])seq[id]={a0:0,step:1,f:PUFF.map((r,k)=>trim(LY(L=>round(L,AT,r,(i,j)=>I[Math.hypot(i+2.5,j+2.5)<r*.5?hi:lo])),AX,AY,id+k))};

// 도는 포: 포신(각도별) + 몸(빛 방향 고정)
const gun=(id,step,len,w,t=2.8,r0=0)=>turn(id,0,360-step,step,(L,d)=>{const at=along(AT,d);
 tube(cv,L,[at(r0),at(len)],w,bar({flat:1,t}));tube(cv,L,[at(len-w*1.7),at(len+1)],w+2,bar({flat:1,t:t+.5}));
 if(w>3.5)tube(cv,L,[at(len-w*.75),at(len-w*.75+1.6)],w+1,{r:'iron',t:1,a:0,edge:0,wear:0,d:0,flat:1,out:null});});
for(const [n,r,len,w] of [[0,14,48,5],[1,16,56,6],[2,18,62,7]]){gun('side_gun_'+n,4,len,w);
 pin('side_'+n,LY(L=>{ball(L,AT,r,2.6);ring(L,AT,r-3,I[1]);round(L,AT,r*.38,(i,j,d)=>d>r*.38-1.05?I[0]:i+j<-2?I[7]:I[5]);}));}
turn('ciws',0,350,10,(L,d)=>{const at=along([AT[0],AT[1]-3],d);tube(cv,L,[at(0),at(15)],2.2,bar({flat:1,t:3.6}));tube(cv,L,[at(11),at(16)],4.2,bar({flat:1,t:4.1}));ball(L,AT,7,2.8);});
gun('bg_gun',4,38,5);pin('bg',LY(L=>ball(L,AT,13,2.4)));
turn('spire',0,87,3,(L,d)=>{for(const t of [d,[-d[1],d[0]],[-d[0],-d[1]],[d[1],-d[0]]]){const at=along(AT,t);tube(cv,L,[at(0),at(27)],4,bar({flat:1}));tube(cv,L,[at(20),at(28)],6,bar({flat:1,t:3.5}));}});
gun('spire_gun',4,46,6,3);
pin('spire_cap',LY(L=>{ball(L,AT,19,2.8);ring(L,AT,15,I[1]);round(L,AT,7.5,(i,j,d)=>d>6.4?I[0]:i+j<-2?R.brass[5]:R.brass[4]);}));
turn('port_gun',0,356,4,(L,d)=>{const at=along(AT,d);tube(cv,L,[at(0),at(20)],6,bar({t:3.4,flat:1}));tube(cv,L,[at(16),at(23)],8,bar({t:3.8,flat:1}));});
pin('port',LY(L=>ball(L,AT,8,3)));

// 부술 장치: 가시 → 포신·탄두 → 몸. 다친 자국은 몸 위에 덧그린다. 테두리(rim)는 흰 그림이라 게임에서 색을 곱한다
turn('bat_gun',0,356,4,(L,d)=>{const n=[-d[1],d[0]];for(const k of [-7.5,7.5]){const at=v=>[AT[0]+n[0]*k+d[0]*v,AT[1]+n[1]*k+d[1]*v];
 tube(cv,L,[at(0),at(54)],5,bar({r:'bone',t:2.6,a:1.8,flat:1}));tube(cv,L,[at(26),at(31)],6.4,bar({r:'bone',t:3,a:1.8,flat:1}));
 tube(cv,L,[at(44),at(57)],7,bar({r:'bone',t:3.2,a:1.8,flat:1}));tube(cv,L,[at(48),at(52)],5.4,{r:'blood',t:4,a:0,edge:0,wear:0,d:0,flat:1,out:B[0]});}});
const crack=(L,s,q,c=B[0])=>line(cv,L,q.map(([x,y])=>[x*s,y]),c);
const cuts={bat:[[[[172,-622],[178,-614],[174,-607]],[[165,-588],[171,-581],[168,-574]]],[[[197,-624],[193,-615],[200,-609],[196,-600]],[[199,-589],[204,-583],[201,-574]],[[178,-590],[176,-580]]]],
 silo:[[[[218,-396],[224,-389],[221,-381],[227,-377]],[[246,-354],[251,-347],[249,-343]]],[[[257,-398],[250,-391],[254,-381],[249,-374]],[[219,-364],[225,-357],[223,-350]],[[232,-409],[236,-402],[233,-397]]]]};
for(const [id,f,mid] of [['bat',O.batteries,'b'],['silo',O.silos,'h']])for(const [e,s] of LR){const n=id+'_'+e,F=half(f(ON,'f'),s),T=half(f(ON,'t'),s);
 fixed(n+'_back',T);fixed(n,F);if(id==='silo')fixed(n+'_heads',half(f(ON,'h'),s));fixed(n+'_dead',half(f([0,0,0,0]),s));
 fixed(n+'_rim',near(id==='silo'?pack(T,half(f(ON,'h'),s),F):pack(T,F),3));
 const hurt=k=>{const L=Uint8Array.from(F);for(const q of cuts[id].slice(0,k).flat()){crack(L,s,q);crack(L,s,q.map(([x,y])=>[x+1.2*s,y+1.2]),k>1?E[4]:B[5]);}for(let i=0;i<L.length;i++)if(!F[i])L[i]=0;return minus(L,F);};
 seq[n+'_hurt']={a0:1,step:1,f:[1,2].map(k=>trim(hurt(k),cv.CX,cv.CY,n+'hurt'+k))};}

// 전선: 산 것(흐르는 화살 다섯 장)과 끊긴 것
for(let n=0;n<4;n++){const base=O.pipes(ON,[n],-1);fixed('pipe_'+n,base);fixed('pipe_dead_'+n,O.pipes([0,0,0,0],[n]));
 steps('flow_'+n,[0,.2,.4,.6,.8],p=>minus(O.pipes(ON,[n],p),base));}

// 문: 틀, 문짝 둘, 자물쇠 네 칸(켜짐·꺼짐). 문짝과 자물쇠는 문구멍 안쪽만 남기고 게임에서 함께 밀린다
const hole=(x,y)=>x>=z(-67)&&x<z(67)&&y>=z(-471)&&y<z(-365),frame=O.gate(0,ON,0);
fixed('gate',frame);fixed('gate_lit',O.lit(Uint8Array.from(frame)));
const leaf=O.gate(0,ON,2);for(const [e,s] of LR){const q=keep(half(leaf,s),hole);fixed('leaf_'+e,q);fixed('leaf_lit_'+e,O.lit(Uint8Array.from(q)));}
for(const [id,on] of [['lock_on',ON],['lock_off',[0,0,0,0]]]){const L=LY(T=>O.lock(T,on)),my=z(LC[1]);steps(id,[0,1,2,3],n=>keep(L,(x,y)=>hole(x,y)&&(x>=0)===(n%2===1)&&(y>=my)===(n>1)));}
steps('room',[0,1],b=>O.core(b,'r'));steps('gem',[0,1],b=>O.core(b,'g'));steps('shard',[0,1,2,3,4,5,6,7],i=>O.core(0,'s',[i]));
fixed('gem_rim',near(O.core(1,'g'),2));
// 떨어지는 장갑 조각
turn('chunk',0,350,10,(L,d)=>{const at=along(AT,d),n=[-d[1],d[0]],q=[[-7,-5],[6,-6],[8,1],[1,6],[-8,4]].map(([a,b])=>{const p=at(a);return [p[0]+n[0]*b,p[1]+n[1]*b];});X.fill(cv,L,q,O.flat({t:3,out:I[0]}));line(cv,L,[q[0],q[1]].map(p=>[p[0]*.8+AT[0]*.2,p[1]*.8+AT[1]*.2]),I[6]);});

// 한 장으로 모은다: 키 큰 것부터 줄지어, 사이 1칸
const AW=2048,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1;if(AH>4096)throw new Error('그림판이 너무 크다 '+AH);
const px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=c===WHITE?[255,255,255]:X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
fs.mkdirSync(ROOT+'/art/pixel',{recursive:true});X.png(ROOT+'/art/pixel/fortress.png',AW,AH,px);
const rec=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`,head='# 자동 생성: node tools/art/pixel/export_fortress.js — 손으로 고치지 않는다\n';
let g=head+'extends RefCounted\n## 탄막 요새 부위 도트: [그림판 x, y, 폭, 높이, 기준 칸에서의 왼쪽 위 x, y] (단위 = 기준 도트)\n\nconst SHEET := preload("res://art/pixel/fortress.png")\nconst ONE := {\n'+Object.entries(one).map(([k,s])=>`\t"${k}": ${rec(s)},\n`).join('')+'}\n## 단계·각도별 그림: from = 첫 값, step = 간격 (각도는 도)\nconst SEQ := {\n'+Object.entries(seq).map(([k,s])=>`\t"${k}": {"from": ${s.a0.toFixed(1)}, "step": ${s.step.toFixed(1)}, "f": [${s.f.map(rec).join(', ')}]},\n`).join('')+'}\n## 연기 덩어리 반지름 (puff, puff_dark 의 순서)\nconst PUFF_R := ['+PUFF.map(v=>v.toFixed(2)).join(', ')+']\n## 전선이 꺾이는 점 (기준 도트). 순서 = 부위 0~3, 장치에서 문으로\nconst PIPES := [\n'+[0,1,2,3].map(n=>'\t['+O.PIPES[n>>1].map(p=>`Vector2(${(p[0]*Z*SD[n%2]).toFixed(1)}, ${(p[1]*Z).toFixed(1)})`).join(', ')+'],\n').join('')+']\n';
fs.writeFileSync(ROOT+'/scripts/fortress_dots.gd',g);
