// 마지막 보스(용암 흡열 발전소) 부위 도트 → art/pixel/reactor.png + scripts/reactor_dots.gd
// 실행: node tools/art/pixel/export_reactor.js   (확정된 그림 final_b4.js 를 그대로 조각낸다. 좌표 기준은 포구 띠 아랫면 가운데)
const fs=require('fs'),path=require('path'),X=require('./pix.js'),O=require('./final_b4.js'),Q=O.Q;
const {cv,TIER,TIP}=O,{put,poly,box,mirP,cut,hl,vl,line}=Q,{h2,cl}=X,I=X.R.iron,E=X.R.blood,V=X.R.violet,A=X.R.amber,B=X.R.ember;
const W=cv.W,H=cv.H,ROOT=path.resolve(__dirname,'../../..'),DEG=Math.PI/180,SD=[['l',-1],['r',1]],WHITE=255,sprites=[],one={},seq={};
const LY=f=>{const L=cv.layer();f(L);return L;};
function trim(L,id,ax=cv.CX,ay=cv.CY){let x0=W,y0=H,x1=-1,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림: '+id);const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)d.set(L.subarray((y0+y)*W+x0,(y0+y)*W+x0+w),y*w);const s={id,w,h,d,ox:x0-ax,oy:y0-ay};sprites.push(s);return s;}
const fixed=(id,f)=>one[id]=trim(LY(f),id);
const steps=(id,q,f,a0=0,step=1)=>seq[id]={a0,step,f:q.map((v,k)=>trim(LY(L=>f(L,v,k)),id+k))};
const minus=(L,M)=>{for(let i=0;i<L.length;i++)if(L[i]===M[i])L[i]=0;return L;};
const near=(L,r)=>{const T=cv.layer();for(let y=r;y<H-r;y++)for(let x=r;x<W-r;x++){if(L[y*W+x])continue;let k=0;for(let j=-r;j<=r&&!k;j++)for(let i=-r;i<=r;i++)if(Math.abs(i)+Math.abs(j)<=r&&L[(y+j)*W+x+i]){k=1;break;}if(k)T[y*W+x]=WHITE;}return T;};
const seg=(L,q,c)=>{for(let i=1;i<q.length;i++){const [a,b]=q[i-1],[p,r]=q[i],n=Math.max(Math.abs(p-a),Math.abs(r-b),1);for(let k=0;k<=n;k++)put(L,Math.round(a+(p-a)*k/n),Math.round(b+(r-b)*k/n),c);}};

// 몸체: 장갑벽 → (방열판) → 포구 띠
fixed('plates',L=>{O.plates(L);for(const [,s] of SD)O.housing(L,s);});
fixed('bands',L=>{O.elbows(L,0);for(const [,s] of SD){O.band(L,s);O.port(L,s*O.GUN[0],0,0);}O.PORT.forEach(x=>O.holes(L,x,0));});
// 방열판: 가운데가 x=0. 달아오르는 모습은 게임이 rad_hot 을 아래에서부터 잘라 겹쳐 그린다
const body=st=>L=>O.rad(L,0,st,0),cool=LY(body('cool')),hot=LY(body('hot'));
one.rad_cool=trim(cool,'rad_cool');one.rad_hot=trim(hot,'rad_hot');
const plate=LY(L=>poly(L,cut(-36,-124,36,-34,7),3));one.rad_rim=trim(near(plate,3),'rad_rim');
steps('rad_dead',[0,1,2,3],(L,k)=>O.rad(L,0,'dead',k));
const CR=[[[[-34,-100],[-24,-92],[-28,-80],[-16,-70],[-20,-58]],[[14,-120],[10,-108],[18,-100]]],[[[34,-66],[22,-72],[24,-84],[12,-92]],[[2,-36],[-4,-50],[4,-60],[0,-72]],[[-34,-48],[-26,-54]]]];
steps('rad_hurt',[1,2],(L,k)=>{for(const q of CR.slice(0,k).flat()){seg(L,q,I[0]);seg(L,q.map(([x,y])=>[x+1,y]),I[0]);seg(L,q.map(([x,y])=>[x+2,y+1]),k>1?E[6]:B[5]);}},1);
// 주탄 포구: 셔터가 반쯤 열린 모습, 열린 뒤 각도별 포신 (0 = 아래, + = 오른쪽)
fixed('port_half',L=>{const w=21,y0=-31,y1=-3;O.port(L,0,0,1);box(L,-w,y0+1,w,y1+1,0,{hi:0});for(const [,s] of SD){poly(L,mirP([[10,y0+1],[w,y0+1],[w,y1],[10,y1]],s),2,{hi:1});vl(L,s*13-(s<0?1:0),y0+5,y1-5,I[1]);}for(let j=y0+4;j<y1-1;j++)for(let i=-7;i<7;i++)put(L,i,j,A[Math.abs(i)<4?1:0]);});
const PA=[];for(let a=-76;a<=76;a+=4)PA.push(a);steps('port',PA,(L,a)=>O.port(L,0,a*DEG,1),-76,4);
const HL=LY(L=>O.holes(L,0,1)),HD=LY(L=>O.holes(L,0,0));one.holes_on=trim(minus(HL,HD),'holes_on');
// 톱니: 이가 하나 넘어가는 만큼씩 나눈다 (살은 이와 같은 빠르기로 돈다)
steps('gear_big',[...Array(12).keys()],(L,k)=>O.gear(L,0,0,32,15,k/12*3,5));
steps('gear_small',[...Array(8).keys()],(L,k)=>O.gear(L,0,0,20,10,k/8*2,4));
// 거꾸로 선 탑과 벌어진 속
TIER.forEach((_,i)=>{fixed('tier_'+i,L=>O.tower(L,i,0));if(i%2)one['tier_lit_'+i]=trim(minus(LY(L=>O.tower(L,i,.0001)),LY(L=>O.tower(L,i,0))),'tier_lit_'+i);if(i<4)fixed('link_'+i,L=>{for(const [,s] of SD)O.link(L,i,s);});});
fixed('column',O.column);fixed('mouth',O.mouth);fixed('petals',L=>{for(const [,s] of SD)O.petal(L,s);});
const orb=(L,r,k)=>{for(let j=-r;j<r;j++)for(let i=-r;i<r;i++){const d=Math.hypot(i+.5,j+.5);if(d>r)continue;if(d>r-1.4){put(L,i,j,V[1]);continue;}const v=(-.55*i-.8*j)/r,z=d/r,sw=Math.sin(Math.atan2(j,i)*3+z*7+k*TAU/6);let t=z<.34?6:z<.52?5:v>.45?6:v>.05?5:v>-.4?4:3;if(z>=.52&&sw>.72)t=cl(t+1,0,6);put(L,i,j,V[t]);}},TAU=Math.PI*2;
steps('orb',[0,1,2,3,4,5],(L,k)=>orb(L,27,k));one.orb_rim=trim(near(LY(L=>orb(L,27,0)),2),'orb_rim');
// 드릴: 돌아가는 15장, 식은 것과 하얗게 달아오른 것, 위로 이어지는 축
fixed('collar',O.collar);fixed('claws',O.claws);
const PH=[...Array(15).keys()];steps('drill',PH,(L,p)=>O.drill(L,p,0));steps('drill_hot',PH,(L,p)=>O.drill(L,p,1));
// 멎은 드릴의 껍질: 금이 네 단계로 퍼지고 틈으로 속의 노심 빛이 샌다
one.drill_rim=trim(near(LY(L=>O.drill(L,0,0)),3),'drill_rim');
const DC=[[[[-24,17],[-13,23],[-17,31],[-6,37],[-10,46]]],[[[25,25],[14,30],[18,39],[6,45],[9,55]],[[-2,9],[5,15],[0,22]]],[[[-13,55],[-4,59],[-8,67],[1,73],[-1,82]],[[-25,35],[-17,41],[-19,49]],[[20,11],[11,18],[17,24]]],[[[-6,37],[6,45]],[[9,55],[-4,59]],[[-13,23],[0,22],[14,30]],[[4,84],[-1,78],[8,68],[1,73]]]];
steps('drill_crack',[1,2,3,4],(L,k)=>{for(const q of DC.slice(0,k).flat()){for(const [dx,dy,c] of [[-1,0,I[0]],[2,1,V[3]],[0,0,I[0]],[1,0,k>2?V[6]:V[5]]])seg(L,q.map(([x,y])=>[x+dx,y+dy]),c);}},1);
fixed('shaft',L=>Q.drum(L,0,0,24,23,23,3,{ring:8,hi:0}));
// 긴급 배출
steps('jet',[[15,58,3],[21,112,3],[25,168,3],[25,168,9],[25,168,15],[25,168,21]],(L,[w,n,s])=>O.jet(L,0,0,w,n,s));
// 벽의 톱니 레일: 세로 28칸이 되풀이된다
for(const [e,s] of SD)fixed('rail_'+e,L=>{for(let y=-14;y<42;y+=14)poly(L,mirP([[303,y],[314,y-2],[314,y+8],[303,y+6]],s),5,{hi:2});box(L,s<0?-335:311,-40,s<0?-311:335,70,3);vl(L,s*323,-39,69,I[1]);vl(L,s*323+1,-39,69,I[5]);for(let y=-18;y<60;y+=28){Q.stud(L,s*317-1,y,7);Q.stud(L,s*329-1,y,7);}
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){const j=y-cv.CY;if(j<0||j>=28)L[y*W+x]=0;}});

const AW=2048,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1,px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=c===WHITE?[255,255,255]:X.RGB[c];px.set([q[0],q[1],q[2],255],k);}
X.png(ROOT+'/art/pixel/reactor.png',AW,AH,px);
const rec=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`;
fs.writeFileSync(ROOT+'/scripts/reactor_dots.gd','# 자동 생성: node tools/art/pixel/export_reactor.js — 손으로 고치지 않는다\nextends RefCounted\n## 마지막 보스 부위 도트: [그림판 x, y, 폭, 높이, 기준 칸에서의 왼쪽 위 x, y] (단위 = 기준 도트)\n\nconst SHEET := preload("res://art/pixel/reactor.png")\nconst ONE := {\n'+Object.entries(one).map(([k,s])=>`\t"${k}": ${rec(s)},\n`).join('')+'}\n## 단계·각도별 그림: from = 첫 값, step = 간격 (각도는 도)\nconst SEQ := {\n'+Object.entries(seq).map(([k,s])=>`\t"${k}": {"from": ${s.a0.toFixed(1)}, "step": ${s.step.toFixed(1)}, "f": [${s.f.map(rec).join(', ')}]},\n`).join('')+'}\n');
console.log(AW,AH,sprites.length);
