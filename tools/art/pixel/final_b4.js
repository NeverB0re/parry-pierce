// 마지막 보스 B안 4차 초안 (몸체에 묻힌 포구): 용암의 열을 빨아먹으러 내려오는 발전소. 실행: node tools/art/pixel/final_b4.js
// 좌표는 도트. x=0 경기장 가운데(벽 ±311), y=0 방열판 아랫면(누르는 바닥선), 위가 음수. 본체는 dy 만큼 통째로 오르내린다
const X=require('./pix.js'),F=require('./fx.js'),Q=require('./final_draft.js'),{cl,h2,bez}=X,I=X.R.iron,E=X.R.blood,V=X.R.violet,B=X.R.ember,A=X.R.amber,BR=X.R.brass;
const {cv,put,poly,box,mirP,cut,stud,studs,hl,vl,lamp,cylT,drum,pipe,ball,ring,nozzle,upper,glow,beam,muzzle,shot,OUT}=Q,W=cv.W,H=cv.H,SD=[-1,1],CY0=cv.CY,TAU=Math.PI*2;
const at=(dy,f)=>{cv.CY=CY0+dy;f();cv.CY=CY0;},ab=p=>[p[0]+cv.CX,p[1]+CY0];
const RAD=[-204,-128,128,204],LAVA=172;
// 경기장 벽 + 톱니 레일 (움직이지 않는다)
function walls(L){for(const s of SD){const a=s<0?-450:334,b=s<0?-334:450;box(L,a,-400,b,359,1,{hi:0});for(let y=-396;y<360;y+=62){hl(L,a+1,b-2,y,I[0]);hl(L,a+1,b-2,y+1,I[2]);}
  for(let y=-399;y<359;y+=14){const q=mirP([[303,y],[314,y-2],[314,y+8],[303,y+6]],s);poly(L,q,5,{hi:2});}
  box(L,s<0?-335:311,-400,s<0?-311:335,359,3);vl(L,s*323,-399,358,I[1]);vl(L,s*323+1,-399,358,I[5]);for(let y=-390;y<355;y+=28){stud(L,s*317-1,y,7);stud(L,s*329-1,y,7);}}}
function gear(L,x,y,r,n,ph,b){const R=r+8;for(let j=-R;j<=R;j++)for(let i=-R;i<=R;i++){const lim=(p,q)=>{const a=((Math.atan2(q,p)/TAU*n+ph)%1+1)%1;return a<.52?R-.5:r;},d=Math.hypot(i+.5,j+.5);if(d>lim(i+.5,j+.5))continue;
  const e=d+1>lim(i+.5,j+.5)||[[1,0],[-1,0],[0,1],[0,-1]].some(([p,q])=>Math.hypot(i+.5+p,j+.5+q)>lim(i+.5+p,j+.5+q)),v=(-.55*i-.8*j)/d;if(e){put(L,x+i,y+j,I[0]);continue;}
  let t=b;if(d>r-4)t=b+(v>.35?2:v>-.4?1:0);else if(d>r-6)t=0;else if(d>r*.42){const a=((Math.atan2(j,i)/TAU*5+ph)%1+1)%1;t=a<.36?b+(v>.2?1:0):1;}else t=b+(v>0?1:0);put(L,x+i,y+j,I[cl(t,0,8)]);}
 ball(L,[x,y],Math.round(r*.3),b);}
// 방열판: cool 식음 / hot 터지기 직전(약점) / dead 부서짐
function rad(L,x,st,k){const w=64,y=-124,h=90,dead=st==='dead';for(const s of SD)pipe(L,[[x+s*19,-156],[x+s*19,y+2]],5,dead?1:3,{joint:22});
 if(!dead){poly(L,cut(x-36,y,x+36,y+h,7),3,{rim:5});poly(L,cut(x-36,y,x+36,y+13,5),5);studs(L,x-28,x+28,y+5,18.6,8);const hot=st==='hot';
  for(let i=0;i<7;i++){const X0=x-31+i*9;box(L,X0,y+16,X0+8,y+h-6,hot?4:6,{r:hot?B:I,hi:1});vl(L,X0+3,y+18,y+h-9,hot?E[5]:I[7]);vl(L,X0+4,y+18,y+h-9,hot?E[4]:I[4]);}return;}
 poly(L,[[x-36,y+6],[x-28,y],[x+12,y],[x+16,y+7],[x+22,y+3],[x+30,y+1],[x+36,y+8],[x+36,y+h-22],[x+30,y+h-10],[x+24,y+h-2],[x-20,y+h-2],[x-31,y+h-9],[x-36,y+h-30]],2);
 poly(L,[[x-31,y+15],[x+30,y+15],[x+31,y+h-26],[x+22,y+h-20],[x+14,y+h-9],[x+5,y+h-16],[x-6,y+h-8],[x-15,y+h-18],[x-31,y+h-14]],1,{hi:0});
 for(let i=0;i<7;i++){const X0=x-31+i*9,top=8+Math.floor(h2(i,k,3)*20),bot=Math.floor(h2(i,k,5)*10);poly(L,[[X0,y+16],[X0+8,y+16],[X0+8,y+16+top],[X0+3,y+20+top],[X0,y+13+top]],3,{});put(L,X0+3,y+18+top,B[6]);put(L,X0+4,y+17+top,B[5]);
  if(i%2)poly(L,[[X0,y+h-8],[X0+1,y+h-14-bot],[X0+5,y+h-20-bot],[X0+8,y+h-12-bot],[X0+8,y+h-8]],3);}
 for(const [a,b] of [[-24,54],[-3,60],[17,56],[8,40]]){put(L,x+a,y+b,E[4]);put(L,x+a+1,y+b,E[5]);put(L,x+a,y+b+1,E[3]);}}
// 긴급 배출: 분사구 가까이는 불, 멀어지면 흰 증기 덩어리 (플레이어에게 해가 없으니 빛나는 심지는 짧게)
function jet(L,x,y,w,len,seed){const P=[],add=(a,b,r)=>P.push([a,b,r]);
 // 증기는 한 덩어리 구름: 아래로 갈수록 넓어지고, 겹친 곳은 가장 앞으로 나온 뭉치만 보인다
 for(let k=0;k<26;k++){const u=.3+.7*Math.sqrt(h2(k,seed,1)),q=(h2(k,seed,2)*2-1);add(x+q*w*(.35+u*u*1.55),y+u*len*(1-.12*q*q),w*(.34+u*.42)*(.75+h2(k,seed,3)*.5));}
 let y1=0,x0=1e9,x1=-1e9;for(const [a,b,r] of P){y1=Math.max(y1,b+r);x0=Math.min(x0,a-r);x1=Math.max(x1,a+r);}
 const top=(px,py)=>{let z=-1,v=0;for(const [a,b,r] of P){const i=px+.5-a,j=py+.5-b,q=r*r-i*i-j*j;if(q>0&&Math.sqrt(q)+r*.4>z){z=Math.sqrt(q)+r*.4;v=(-.5*i-.85*j)/r;}}return z<0?null:v;};
 for(let py=Math.floor(y);py<=y1;py++)for(let px=Math.floor(x0);px<=x1;px++){const v=top(px,py);if(v===null)continue;const e=top(px-1,py)===null||top(px+1,py)===null||top(px,py+1)===null||top(px,py-1)===null;put(L,px,py,I[e?4:v>.3?8:v>-.25?7:v>-.62?6:5]);}
 const fl=len*.42;for(let j=0;j<fl;j++){const u=j/fl,hw=w*(.82+.12*Math.sin(j*.45))*Math.pow(1-u,.45);for(let i=-hw;i<=hw;i++){const v=Math.abs(i)/hw;put(L,x+i,y+j,E[v>.84||u>.88?4:v>.55||u>.66?5:v>.26||u>.42?6:7]);}}}
function lava(L,y0,peak=0,hit=0){for(let x=-311;x<311;x++){let s=y0+Math.round(1.6*Math.sin(x*.07)+1.2*Math.sin(x*.17+1));s-=Math.round(peak*Math.exp(-((x/20)**2)));if(hit)s+=Math.round(10*Math.exp(-((x/34)**2))-15*Math.exp(-(((Math.abs(x)-54)/11)**2)));
  for(let y=s;y<360;y++){const d=y-s,g=d+Math.floor(3*Math.sin(x*.05+y*.11));put(L,x,y,d<2?E[6]:d<5?E[5]:g<13?E[4]:g<27?E[3]:E[2]);}
  }for(let k=0;k<34;k++){const x=Math.floor((h2(k,2,6)-.5)*600),y=y0+11+Math.floor(h2(k,3,6)*34),n=5+Math.floor(h2(k,4,6)*13);hl(L,x,Math.min(309,x+n),y,E[y-y0<20?5:4]);}}
// 돌려 그리는 판: c = 축, a = 각도(0 = 아래, + = 오른쪽), 점은 [옆, 앞]
const turn=(c,a,q)=>q.map(([u,v])=>[c[0]+u*Math.cos(a)+v*Math.sin(a),c[1]-u*Math.sin(a)+v*Math.cos(a)]);
const barrel=(L,c,a,v0,v1,w0,w1,b,o={})=>poly(L,turn(c,a,[[-w0,v0],[w0,v0],[w1,v1],[-w1,v1]]),(x,y)=>{const i=x+.5-c[0],j=y+.5-c[1],u=i*Math.cos(a)-j*Math.sin(a),v=i*Math.sin(a)+j*Math.cos(a),w=w0+(w1-w0)*(v-v0)/(v1-v0);return o.q?-o.q[cl(Math.round(o.q.length-2-Math.abs(u+w*.25)/w*2.6),1,o.q.length-1)]:cylT(u/w,b);},{hi:o.hi??0,rim:o.rim});
// 포구 띠: 방열판 아래를 가로지르는 장갑. 발사 장치와 배출구가 모두 이 안에 묻혀 있고 띠 밖으로 나오는 것은 없다
const GUN=[166,-25],PORT=[-214,-118,118,214],TIP=17;
function band(L,s){poly(L,mirP([[88,-36],[244,-36],[244,-6],[236,1],[96,1],[88,-6]],s),3,{hi:2,rim:5});
 const a=s<0?-240:92,b=s<0?-92:240;hl(L,a,b,-32,I[1]);studs(L,a+2,b-2,-34,21,6);
 for(const x of RAD)if(x*s>0){box(L,x-20,-5,x+20,0,1,{hi:0});hl(L,x-18,x+17,-3,B[3]);hl(L,x-18,x+17,-2,B[4]);}}
// 주탄 포구: 평소엔 셔터가 닫힌 장갑판, 쏠 때만 열려 안쪽의 짧은 포신이 보인다. on = 0 닫힘 / 1 모으는 중 / 2 발사
function port(L,x,a,on=0){const w=21,y0=-31,y1=-3;poly(L,cut(x-w-3,y0-2,x+w+3,y1+3,4),4,{hi:2});
 if(!on){for(const s of SD){const q=mirP([[1,y0+1],[w,y0+1],[w,y1],[1,y1]],s).map(([u,v])=>[u+x,v]);poly(L,q,2,{hi:1});for(const k of [7,13])vl(L,x+s*k-(s<0?1:0),y0+5,y1-5,I[1]);}hl(L,x-w+3,x+w-4,y1-1,BR[2]);return;}
 box(L,x-w,y0+1,x+w,y1+1,0,{hi:0});for(let j=y0+2;j<y1;j++)for(let i=-w+2;i<w-2;i++){const d=Math.hypot(i/w,(j-y1)/26);if(d<.9)put(L,x+i,j,A[d<.5?1:0]);}
 for(const s of SD){const q=mirP([[w-5,y0+1],[w,y0+1],[w,y1],[w-5,y1]],s).map(([u,v])=>[u+x,v]);poly(L,q,3,{hi:1});}
 const c=[x,GUN[1]];barrel(L,c,a,-3,TIP-3,9,7,4,{hi:1});barrel(L,c,a,4,8,9,9,4,{q:A.slice(1,6)});barrel(L,c,a,TIP-5,TIP,8,8,5,{hi:1});
 for(let v=-3;v<=3;v+=.5)for(let u=-7;u<=7;u+=.5)if((u/7)**2+(v/3)**2<=1){const q=turn(c,a,[[u,TIP+v]])[0],d=Math.hypot(u/7,v/3);if(q[1]<y1+3)put(L,q[0],q[1],d>.85?I[0]:A[d>.55?4:6]);}
 if(on>1){const m=turn(c,a,[[0,TIP+3]])[0];F.muzzle(cv,L,ab(m).map((q,i)=>i?q+cv.CY-CY0:q),Math.PI/2-a,3);}}
// 보조탄 포구: 장갑에 뚫린 작은 구멍 넷
function holes(L,x,on=0){box(L,x-24,-25,x+24,-11,2,{hi:1});for(let k=0;k<4;k++){const X=x-18+k*12;for(let j=-5;j<5;j++)for(let i=-5;i<5;i++){const d=Math.hypot(i+.5,j+.5);if(d<5)put(L,X+i,-18+j,d>3.9?(j<0?I[1]:I[5]):on?E[d<2?7:d<3?6:5]:d<2.2?B[2]:I[0]);}}}
// 본체 조각: 게임용 그림판(export_reactor.js)도 같은 함수를 쓴다
const TIER=[[-214,40,120,112],[-172,36,104,96],[-134,34,88,80],[-98,32,74,66],[-64,30,58,48]];
function plates(L){poly(L,[[-312,-196],[312,-196],[312,-20],[300,-10],[-300,-10],[-312,-20]],(x,y)=>{const row=y<-150?0:y<-84?1:2,st=[64,52,60][row],m=((x+450+row*22)%st+st)%st,n=Math.floor((x+450+row*22)/st);if(m<1||y===-150||y===-84)return 0;if(m<2||y===-149||y===-83)return 4;return (row?2:3)+(h2(n,row,4)>.8?1:0);},{hi:2,rim:5});
 for(let x=-300;x<300;x+=32)stud(L,x,-190);
 for(const x of RAD){box(L,x-40,-134,x+40,-11,1,{hi:0});}
 for(const s of SD)pipe(L,bez([s*216,-122],[s*226,-214],[s*160,-196],[s*96,-152],26),11,3,{joint:40});}
const elbows=(L,g)=>{for(const s of SD)pipe(L,bez([s*92,-36],[s*82,-34],[s*74,-36+g*30],[s*46,-46+g*52],14),6,3,{joint:22});};
const column=L=>{drum(L,0,-170,30,34,30,4);for(let y=-165;y<28;y++)for(let x=-28;x<28;x++){const d=Math.abs(x+.5)/28;put(L,x,y,V[d>.9?1:d>.7?2:d>.5?3:d>.28?4:5]);}};
// 거꾸로 선 탑의 한 단. g = 1 이면 벌어진 모습
function tower(L,i,g){const [y,h,a,b]=TIER[i],Y=y+g*i*15;drum(L,0,Y,Y+h-9,a,a,3+(i%2));drum(L,0,Y+h-9,Y+h+(g?0:1),a+4,b+4,2,{rim:5});hl(L,-a+3,a-4,Y+7,I[1]);const n=[7,6,5,4,3][i];
  for(let k=0;k<n;k++){const u=(k+.5)/n*2-1,x=Math.round(Math.sin(u*1.25)*a*.95);if(i%2)lamp(L,x,Y+16,g?V:E);else{const w=Math.max(3,Math.round(9*Math.cos(u*1.25)));box(L,x-w,Y+10,x+w,Y+24,1,{hi:0});for(const [q,c] of [[13,5],[17,4],[21,3]])hl(L,x-w+2,x+w-3,Y+q,B[c]);}}}
const link=(L,i,s)=>{const y=TIER[i][0]+i*15+TIER[i][1],x=s*(TIER[i+1][2]-12);pipe(L,[[x,y-4],[x,y+17]],4,4);};
function petal(L,s){poly(L,mirP([[50,30],[66,24],[92,46],[106,104],[84,82],[62,54]],s),s<0?5:4,{hi:2,rim:5});poly(L,mirP([[61,36],[68,35],[87,54],[95,84],[82,70],[66,50]],s),-V[2],{hi:0});ball(L,[s*58,31],10,4);}
const mouth=L=>{drum(L,0,26,43,54,60,5);drum(L,0,43,50,60,52,3,{rim:6});};
// 흡열봉: 나선 홈이 팬 긴 송곳. 홈에 빨아들인 열이 비친다. ph = 도는 위상(15도트가 한 바퀴), hot = 하얗게 달아오름
const collar=L=>{drum(L,0,-34,-16,46,42,5);drum(L,0,-16,8,36,32,3,{ring:8});};
function drill(L,ph=0,hot=0){const prof=y=>y<34?30-(y-8)*.16:26*Math.pow(1-(y-34)/64,.8),q=[];for(let y=8;y<=97;y+=3)q.push([prof(y),y]);
  poly(L,[...q,[0,99],...q.slice().reverse().map(([x,y])=>[-x,y])],(x,y)=>{const w=Math.max(2,prof(y)),u=(x+.5)/w,m=(((y-ph+x*.42+Math.sqrt(Math.max(0,1-u*u))*7)%15)+15)%15;if(m<1)return hot?-E[4]:0;
   if(hot&&m<5)return -(Math.abs(u)<.62?(m<4?E[7]:E[6]):E[5]);if(m<3)return -(Math.abs(u)<.62?E[m<2?5:4]:B[4]);if(m<4)return 0;if(hot&&m<6)return -E[4];return cylT(u,3)+(m<5?1:0);},{hi:0,rim:6});}
const claws=L=>{for(const s of SD)poly(L,mirP([[34,-22],[48,-22],[42,16],[31,30],[29,16],[33,4]],s),s<0?6:4,{hi:2});};
// 본체
function hull(L,o){const g=o.open?1:0;upper(L,-176,23);plates(L);
 RAD.forEach((x,i)=>{rad(L,x,o.rad[i],i);});elbows(L,g);
 SD.forEach((s,i)=>{band(L,s);port(L,s*GUN[0],...(o.gun?o.gun[i]:[0,0]));});PORT.forEach((x,i)=>holes(L,x,o.port&&o.port[i]));
 if(g)column(L);TIER.forEach((_,i)=>tower(L,i,g));
 if(g){for(const s of SD)for(let i=0;i<4;i++)link(L,i,s);for(const s of SD)petal(L,s);mouth(L);}else{collar(L);drill(L);claws(L);}}
const housing=(L,s)=>poly(L,mirP(cut(246,-112,300,-6,9),s),2,{rim:5});
function gears(L,ph){for(const s of SD){housing(L,s);gear(L,s*275,-126,20,10,ph*1.4*s+.2,4);gear(L,s*271,-58,32,15,-ph*s,5);}}
const sparks=(L,dy,dir,sd,n)=>{for(const s of SD)for(let k=0;k<n;k++){const r=5+h2(k,s,sd)*42,x=s*(306-r*.55*h2(k,3,sd)),y=-58+dy+dir*r,m=1+Math.floor(h2(k,5,sd)*4);for(let j=0;j<m;j++)put(L,x,y+dir*j,E[4+k%3]);}};
const SH={down:[-246,112],core:[-136,122]},aim=(s,p)=>Math.atan2(p[0]-s*GUN[0],p[1]-GUN[1]);
const snipe=(L,s,p)=>{const a=aim(s,p),m=turn([s*GUN[0],GUN[1]],a,[[0,TIP+4]])[0];F.sniperLine(cv,L,ab(m),ab(p),0);F.reticle(cv,L,ab(p),20,.4,0);};
// 보조탄: 구멍마다 한 줄기, 바깥으로 갈수록 벌어진다
const drops=(L,Q,ph)=>{for(const x of Q)for(let j=0;j<4;j++)for(let k=0;k<4;k++){const a=(k-1.5)*.13,r=30+j*36+ph*12,p=[x-18+k*12+Math.sin(a)*r,-18+Math.cos(a)*r];if(p[1]<158&&Math.abs(p[0])<300)F.small(cv,L,ab(p));}};
const S={
 down(L){at(0,()=>hull(L,{rad:['cool','hot','cool','hot'],gun:[[aim(-1,SH.down),1],[-.12,2]],port:[0,1,0,1]}));walls(L);at(0,()=>gears(L,.1));sparks(L,0,-1,2,26);lava(L,LAVA,30);
  for(let k=0;k<46;k++){const t=h2(k,1,9),a=(h2(k,2,9)-.5)*110*(1-t)**1.5,y=LAVA-10-t*66;put(L,a,y,E[5+k%2]);if(k%2)put(L,a,y+1,E[4]);}
  // 오른쪽 주탄포: 금탄 부채 / 보조탄 발사기: 주황 별 / 왼쪽 주탄포: 저격
  for(let j=0;j<2;j++)for(let k=0;k<5;k++){const a=-.12+(k-2)*.36,r=62+j*40,p=[166+Math.sin(a)*r,-25+Math.cos(a)*r];if(Math.abs(p[0])<296&&p[1]<156)F.bolt(cv,L,ab(p),'amber');}
  drops(L,[-118,214],0);snipe(L,-1,SH.down);
  F.ship(cv,L,ab(SH.down),.5);},
 up(L){const dy=-66;for(let k=0;k<44;k++){const x=Math.floor((h2(k,1,4)-.5)*600),n=14+h2(k,2,4)*40,y=-4+h2(k,3,4)*60;vl(L,x,y,y+n,I[k%3?4:5]);}
  at(dy,()=>{RAD.forEach((x,i)=>jet(L,x,-2,i===1?25:15,i===1?168:92,i+3));hull(L,{rad:['cool','dead','cool','hot'],gun:[[0,0],[0,0]]});});walls(L);at(dy,()=>gears(L,.55));sparks(L,dy,1,5,40);lava(L,LAVA,0);
  F.boom(cv,L,ab([-128,-126]),30,2,5);for(let k=0;k<13;k++){const a=.25+k/13*2.7,r=74+h2(k,4,1)*62;F.chunk(cv,L,ab([-128+Math.cos(a)*r,-112+Math.sin(a)*r]),4+h2(k,7,1)*6,k*1.3,'steel',k+2);}
  F.flame(cv,L,ab([-40,84]),2.6,20);F.ship(cv,L,ab([-40,84]),2.6);},
 core(L){at(0,()=>hull(L,{rad:['dead','dead','dead','dead'],open:1,gun:[[aim(-1,SH.core),1],[0,0]],port:[1,0,0,1]}));walls(L);at(0,()=>gears(L,.3));sparks(L,0,-1,7,16);
  beam(L,50,34);muzzle(L,49,33);lava(L,LAVA,0,1);for(let j=-7;j<=9;j++){const w=52*Math.sqrt(1-(j/9.5)**2);for(let i=-w;i<=w;i++){const d=Math.max(Math.abs(i)/w,Math.abs(j)/9);put(L,i,LAVA+8+j,d>.86?E[5]:d>.62?E[6]:V[6]);}}
  for(let k=0;k<44;k++){const s=k%2?1:-1,t=h2(k,3,8),x=s*(46+t*92),y=LAVA-6-Math.sin(t*2.7)*52*h2(k,5,8);put(L,x,y,E[6]);put(L,x+1,y,E[5]);put(L,x,y+1,E[4]);}
  drops(L,[-214,214],1);snipe(L,-1,SH.core);
  F.ship(cv,L,ab(SH.core),.35);}};
module.exports={cv,Q,RAD,GUN,PORT,TIP,TIER,rad,jet,band,port,holes,plates,elbows,column,tower,link,petal,mouth,collar,drill,claws,housing,gear,barrel,turn};
if(require.main===module){const names=['down','up','core'],w=1200,h=690,cmp=new Uint8Array(w*h*3*4);
names.forEach((n,i)=>{const L=cv.layer();S[n](L);X.png(OUT+`final-b4-${i+1}-${n}.png`,1920,1104,shot(L,.54,-14));X.png(OUT+`final-b4-${i+1}-${n}-far.png`,1920,1104,shot(L,.459,-14));cmp.set(shot(L,.54,-14,w,h),i*w*h*4);});
X.png(OUT+'final-b4-all.png',w,h*3,cmp);console.log('done');}
