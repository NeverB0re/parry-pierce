// 마지막 보스 외형 초안 (천장을 막고 내려오는 거대 구조물의 하단부). 실행: node tools/art/pixel/final_draft.js [a|b|c]
// 좌표는 도트. x=0 이 경기장 가운데, y=0 이 하단부의 가장 낮은 외벽선, 위가 음수
const X=require('./pix.js'),F=require('./fx.js'),{cl,h2,bez}=X,I=X.R.iron,E=X.R.blood,V=X.R.violet,A=X.R.amber,B=X.R.ember,G=X.R.brass;
const cv=new X.Canvas(880,760,440,400,1),W=cv.W,H=cv.H,OUT=__dirname+'/../../../design/pixel/',SD=[-1,1];
const put=(L,x,y,c)=>{x=Math.floor(x)+cv.CX;y=Math.floor(y)+cv.CY;if(c&&x>=0&&y>=0&&x<W&&y<H)L[y*W+x]=c;};
// 판 한 장: t = 밝기 단계(숫자 또는 (x,y)=>단계), 외곽선 1도트, 위·왼쪽 모서리만 밝게, rim = 용암 빛을 받는 아랫변
function poly(L,pts,t,o={}){const r=o.r||I,ys=pts.map(p=>p[1]),xs=pts.map(p=>p[0]),x0=Math.max(-cv.CX,Math.floor(Math.min(...xs))-1),x1=Math.min(W-cv.CX,Math.ceil(Math.max(...xs))+1),y0=Math.max(-cv.CY,Math.floor(Math.min(...ys))-1),y1=Math.min(H-cv.CY,Math.ceil(Math.max(...ys))+1),w=x1-x0+1,h=y1-y0+1,M=new Uint8Array(w*h);
 for(let y=y0;y<=y1;y++){const c=[];for(let i=0,j=pts.length-1;i<pts.length;j=i++){const a=pts[i],b=pts[j],Y=y+.5;if((a[1]>Y)!==(b[1]>Y))c.push((b[0]-a[0])*(Y-a[1])/(b[1]-a[1])+a[0]);}c.sort((a,b)=>a-b);for(let k=0;k+1<c.length;k+=2)for(let x=Math.max(x0,Math.ceil(c[k]-.5));x<=x1&&x+.5<c[k+1];x++)M[(y-y0)*w+x-x0]=1;}
 const m=(x,y)=>x>=x0&&x<=x1&&y>=y0&&y<=y1&&M[(y-y0)*w+x-x0];
 for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){if(!m(x,y))continue;if(!m(x-1,y)||!m(x+1,y)||!m(x,y-1)||!m(x,y+1)){put(L,x,y,r[0]);continue;}
  const f=typeof t==='function'?t(x,y):t;if(f===null)continue;if(f<0){put(L,x,y,-f);continue;}let k=f;if(!m(x,y+2)&&o.rim)  {put(L,x,y,B[o.rim]);continue;}if(o.hi!==0&&(!m(x,y-2)))k+=o.hi||2;else if(o.hi!==0&&!m(x-2,y))k+=1;else if(!m(x+2,y)||!m(x,y+2))k-=1;put(L,x,y,r[cl(Math.round(k),0,r.length-1)]);}}
const box=(L,x0,y0,x1,y1,t,o)=>poly(L,[[x0,y0],[x1,y0],[x1,y1],[x0,y1]],t,o);
const mirP=(pts,s)=>pts.map(([x,y])=>[x*s,y]);
const cut=(x0,y0,x1,y1,c)=>[[x0+c,y0],[x1-c,y0],[x1,y0+c],[x1,y1-c],[x1-c,y1],[x0+c,y1],[x0,y1-c],[x0,y0+c]];  // 모 딴 네모
const stud=(L,x,y,k=6)=>{put(L,x,y,I[k]);put(L,x+1,y,I[k-2]);put(L,x,y+1,I[k-2]);put(L,x+1,y+1,I[0]);};
const studs=(L,x0,x1,y,st,k)=>{for(let x=x0;x<=x1+.1;x+=st)stud(L,x,y,k);};
const hl=(L,x0,x1,y,c)=>{for(let x=x0;x<=x1;x++)put(L,x,y,c);},vl=(L,x,y0,y1,c)=>{for(let y=y0;y<=y1;y++)put(L,x,y,c);};
const lamp=(L,x,y,q=E)=>{for(let j=-2;j<=2;j++)for(let i=-2;i<=3;i++)put(L,x+i,y+j,I[0]);for(let j=-1;j<=1;j++)for(let i=-1;i<=2;i++)put(L,x+i,y+j,q[j<0?6:4]);};
// 원통 (세로): 가로 위치로 밝기를 정한다
const cylT=(u,b=3)=>b+(u<-.86?-1:u<-.62?1:u<-.3?3:u<.05?2:u<.4?1:u<.74?0:-1);
const drum=(L,c,y0,y1,w0,w1,b=3,o={})=>{poly(L,[[c-w0,y0],[c+w0,y0],[c+w1,y1],[c-w1,y1]],(x,y)=>{const w=w0+(w1-w0)*(y-y0)/(y1-y0),u=(x+.5-c)/w,z=o.ring?(y-y0)%o.ring:9;return cylT(u,b)+(z===0?-2:z===1?1:0);},{hi:o.hi??1,rim:o.rim});};
// 관: 가로·세로·휜 길. 마디에 두꺼운 이음쇠
function pipe(L,q,w,b=2,o={}){X.tube(cv,L,q,w,{r:'iron',t:b+1.2,a:1.8,edge:.3,wear:0,d:0});const n=o.joint;if(n){let s=n*.5;for(let i=1;i<q.length;i++){const l=Math.hypot(q[i][0]-q[i-1][0],q[i][1]-q[i-1][1]),d=[(q[i][0]-q[i-1][0])/l,(q[i][1]-q[i-1][1])/l];while(s<l){const p=[q[i-1][0]+d[0]*s,q[i-1][1]+d[1]*s];X.tube(cv,L,[[p[0]-d[0]*3,p[1]-d[1]*3],[p[0]+d[0]*3,p[1]+d[1]*3]],w+2,{r:'iron',t:b+2,a:1.8,edge:.3,wear:0,d:0,flat:1});s+=n;}s-=l;}}}
const grille=(L,x0,y0,x1,y1,q)=>{box(L,x0,y0,x1,y1,1,{hi:0});for(let y=y0+3;y<y1-2;y+=4){hl(L,x0+3,x1-4,y,q?q[4]:I[4]);hl(L,x0+3,x1-4,y+1,q?q[2]:I[2]);}};
const ball=(L,c,r,b=3)=>{for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++){const d=Math.hypot(x+.5,y+.5);if(d>r)continue;if(d>r-1){put(L,c[0]+x,c[1]+y,I[0]);continue;}const v=(-.55*x-.8*y)/r;put(L,c[0]+x,c[1]+y,I[cl(b+(v>.62?3:v>.25?2:v>-.2?1:v>-.6?0:-1),0,8)]);}};
const ring=(L,c,a,r,f)=>{for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++){const d=Math.hypot(x+.5,y+.5);if(d>r||d<a)continue;const e=d>r-1||d<a+1;put(L,c[0]+x,c[1]+y,e?I[0]:I[f((-.55*x-.8*y)/d)]);}};
// 하부 포탑: 받침 + 반구 + 두 포신
const turret=(L,x,y,a=0)=>{poly(L,[[x-19,y-8],[x+19,y-8],[x+14,y+3],[x-14,y+3]],4);for(const s of SD){const c=Math.cos(a),n=Math.sin(a),ox=x+s*5*c,oy=y+8-s*5*n,q=[[ox,oy],[ox+n*23,oy+c*23]];X.tube(cv,L,q,3.6,{r:'iron',t:5,a:1.8,wear:0,d:0,flat:1});X.tube(cv,L,[[ox+n*18,oy+c*18],[ox+n*24,oy+c*24]],4.8,{r:'iron',t:4,a:1.8,wear:0,d:0,flat:1});}
 ball(L,[x,y+4],13,3);lamp(L,x,y+4,A);};
// 분사구: 아래로 벌어진 종 모양 + 불길
const nozzle=(L,x,y,w,fl=1)=>{if(fl)for(let j=0;j<w*1.7;j++){const u=j/(w*1.7),hw=w*.8*Math.pow(1-u,.55)*(1+.06*Math.sin(j*.9));for(let i=-hw;i<=hw;i++){const v=Math.abs(i)/hw;if(v>.86&&((x+i+j)&1))continue;put(L,x+i,y+w*.75+j,E[v>.8||u>.85?3:v>.55||u>.62?4:v>.28||u>.35?5:6]);}}
 drum(L,x,y-w*.55,y,w*.62,w*.62,3,{ring:7});drum(L,x,y,y+w*.8,w*.66,w,3);hl(L,x-w+2,x+w-3,y+w*.8-3,E[5]);hl(L,x-w+2,x+w-3,y+w*.8-2,E[3]);};
// 배경 덩어리: 맨 뒤의 어두운 상부 구조 (가로 보·창·세로 기둥)
function upper(L,y1,seed){box(L,-450,-400,450,y1,1,{hi:0});for(let k=0;k<4;k++){const y=y1-26-k*44;box(L,-450,y-7,450,y+5,2,{hi:1});}
 for(let k=-6;k<=6;k++){const x=k*70+(k%2?9:-6);box(L,x-9,-400,x+9,y1,2,{hi:0});vl(L,x-7,-399,y1-2,I[3]);}
 for(let k=0;k<70;k++){const x=Math.floor((h2(k,1,seed)-.5)*860),y=Math.floor(y1-14-h2(k,2,seed)*150);if(h2(k,3,seed)<.6){put(L,x,y,A[3]);put(L,x+1,y,A[2]);}}}
// 빛나는 노심 구멍
const glow=(L,c,r,q=V)=>{for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++){const d=Math.hypot(x+.5,y+.5)/r;if(d>1)continue;put(L,c[0]+x,c[1]+y,q[d>.93?1:d>.78?2:d>.6?3:d>.42?4:d>.24?5:6]);}};
// 굵은 빔 (보라 = 패리 불가). 판정 폭을 꽉 채우고 바깥 번짐은 바둑판
function beam(L,y0,hw){for(let y=y0;y<H-cv.CY;y++){const g=cl((y-y0)/26,0,1),w=hw*(.72+.28*g)+Math.sin(y*.21)*1.2;for(let x=-w-7;x<=w+7;x++){const d=Math.abs(x+.5);if(d>w){if((Math.floor(x)+y)&1&&d<w+3+3*h2(1,y>>2))put(L,x,y,V[3]);continue;}const f=d/w;put(L,x,y,V[f>.93?3:f>.78?4:f>.58?5:6]);}
  if(h2(y>>1,3)>.72){const s=(h2(y>>1,5)-.5)*w*1.1;put(L,s,y,V[5]);put(L,s+1,y,V[5]);}}}
const muzzle=(L,y,hw)=>{for(let j=-9;j<=9;j++){const w=(hw+16)*Math.sqrt(Math.max(0,1-(j/9.5)**2));for(let i=-w;i<=w;i++){const d=Math.max(Math.abs(i)/w,Math.abs(j)/9);put(L,i,y+j,V[d>.85?4:d>.6?5:6]);}}};

// ───── A: 전함 함저. 휜 배 밑 + 엔진 네 기 + 꽃잎처럼 벌어지는 함저 포 ─────
const D={};
D.a=(L,open)=>{upper(L,-150,11);const f=x=>-10-128*Math.pow(Math.abs(x)/440,1.55);
 // 뒤쪽 엔진 두 기
 for(const s of SD){pipe(L,[[s*400,-210],[s*330,-196],[s*250,-178]],9,1,{joint:46});}
 // 휜 외판: 아래에서 위로 다섯 단. 단 사이의 홈에 배관과 등
 const lim=[[0,9,2],[9,46,4],[46,58,-1],[58,98,3],[98,104,5],[104,150,2]];
 for(let i=lim.length-1;i>=0;i--){const [a,b,t]=lim[i],q=[],z=x=>1-.32*Math.abs(x)/440;for(let x=-450;x<=450;x+=10)q.push([x,f(x)-b*z(x)]);for(let x=450;x>=-450;x-=10)q.push([x,f(x)-a*z(x)]);
  if(t<0){poly(L,q,(x,y)=>{const d=(f(x)-y)/z(x);return d>55?0:d>53?4:d>51?5:d>49?3:1;},{hi:0});for(let x=-420;x<=420;x+=42)if(Math.abs(x)>70)lamp(L,x,Math.floor(f(x)-52*z(x)),E);continue;}
  const sz=[0,58,0,74,0,92][i];
  poly(L,q,(x,y)=>{if(!sz)return t;const u=x/(1+(f(x)-y)*.0016)+440+i*17,k=Math.floor(u/sz),m=u-k*sz;if(m<1)return 0;if(m<2)return t+2;const v=h2(k,i,4);return t+(v>.8?1:v<.18?-1:0);},{hi:i===0?1:2,rim:i===0?5:0});
  if(sz)for(let k=0;k<900/sz+1;k++){const x=(k*sz-440-i*17+6);for(const d of [a+6,b-8])stud(L,x,Math.floor(f(x)-d*z(x)),t+2);}}
 // 용골 옆 비늘판과 배기구
 for(const s of SD){for(const [x,y] of [[196,-86],[330,-138]])grille(L,s*x-22,y-24,s*x+22,y-2,B);}
 for(const s of SD){const x=s*262;box(L,x-15,f(x)-44,x+15,f(x)-8,3);poly(L,cut(x-31,f(x)-20,x+31,f(x)+4,6),4);studs(L,x-24,x+24,f(x)-16,16);nozzle(L,x,f(x)+15,27);const x2=s*374;poly(L,cut(x2-23,f(x2)-16,x2+23,f(x2)+4,5),4);nozzle(L,x2,f(x2)+12,19);}
 for(const s of SD){turret(L,s*166,f(166)+6,open?0:s*-.35);}
 // 가운데 포 받침
 poly(L,[[-112,-118],[112,-118],[128,-78],[104,-22],[-104,-22],[-128,-78]],(x,y)=>y<-80?4:3,{hi:2});hl(L,-124,124,-79,I[0]);hl(L,-124,124,-78,I[5]);
 for(const s of SD){poly(L,mirP([[60,-112],[100,-112],[112,-84],[60,-84]],s),5);studs(L,s*80-12,s*80+12,-104,12,8);lamp(L,s*112,-62,open?V:E);lamp(L,s*104,-46,open?V:E);}
 drum(L,0,-104,-60,52,58,4,{ring:11});drum(L,0,-60,-18,84,84,4,{ring:21});studs(L,-72,72,-52,18,7);
 if(open){ // 꽃잎이 옆으로 벌어지고 안의 포구가 내려온다
  drum(L,0,-20,18,46,40,4,{ring:8});drum(L,0,18,32,50,50,5);glow(L,[0,30],0);
  for(const s of SD){poly(L,mirP([[50,-26],[86,-26],[150,18],[158,50],[136,44],[84,16]],s),(x,y)=>s<0?5:4,{hi:2,rim:5});poly(L,mirP([[62,-14],[84,-14],[132,20],[138,34],[90,12]],s),-V[2],{hi:0});pipe(L,[[s*44,-8],[s*92,6]],4.5,3);ball(L,[s*68,-22],13,3);ring(L,[s*68,-22],5,9,v=>v>0?6:3);}
  beam(L,34,37);muzzle(L,34,37);
 }else{ // 닫힌 꽃잎 세 장: 뭉툭한 원뿔
  poly(L,[[-84,-20],[84,-20],[66,18],[34,42],[-34,42],[-66,18]],2,{hi:1});
  for(const s of SD)poly(L,mirP([[84,-20],[34,-20],[25,40],[36,42],[66,18]],s),s<0?5:3,{hi:2,rim:5});
  poly(L,[[-34,-20],[34,-20],[25,41],[13,50],[-13,50],[-25,41]],4,{hi:2,rim:6});
  poly(L,[[-13,-8],[13,-8],[8,28],[-8,28]],1,{hi:0});for(let y=-3;y<26;y+=6)hl(L,-6+(y>14?1:0),5-(y>14?1:0),y,E[5]);studs(L,-26,25,-14,51,7);
  for(const s of SD){studs(L,s*62-10,s*62+10,-13,10,7);ball(L,[s*78,-20],9,3);}
 }};

// ───── B: 공중 발전소 바닥. 겹겹이 좁아지는 거꾸로 선 탑 + 방열판 + 관 ─────
D.b=(L,open)=>{upper(L,-176,23);
 // 윗바닥: 계단 진 두꺼운 외벽
 poly(L,[[-450,-222],[450,-222],[450,-172],[300,-172],[276,-150],[-276,-150],[-300,-172],[-450,-172]],(x,y)=>{const m=((x+450)%64+64)%64;return m<1?0:m<2?5:y>-166?2:3;},{hi:2,rim:4});
 hl(L,-448,448,-198,I[0]);hl(L,-448,448,-197,I[5]);for(let x=-440;x<440;x+=64){stud(L,x,-216);stud(L,x+46,-216);stud(L,x,-190);stud(L,x+46,-190);}
 // 굵은 관: 방열판 → 탑
 for(const s of SD){pipe(L,bez([s*390,-120],[s*330,-205],[s*200,-190],[s*120,-140],30),13,2,{joint:58});const e=open?1:0;pipe(L,bez([s*345,-62],[s*285,-30],[s*250,-150],[s*92,-118+e*30],30),10,3,{joint:44});pipe(L,bez([s*214,-40],[s*180,-20],[s*120,-22+e*40],[s*50,-48+e*60],24),7,3,{joint:34});}
 // 매달린 방열판 네 장 (부술 부위라 몸보다 밝다)
 const pan=(x,y,w,h,hot)=>{for(const k of SD)pipe(L,[[x+k*w*.3,-176],[x+k*w*.3,y]],5,3,{joint:30});poly(L,cut(x-w/2-5,y,x+w/2+5,y+h,7),3,{rim:5});poly(L,cut(x-w/2-5,y,x+w/2+5,y+13,5),5);studs(L,x-w/2+3,x+w/2-4,y+5,(w-7)/3,8);
  for(let k=0;k<Math.floor(w/9);k++){const X0=x-w/2+3+k*9;box(L,X0,y+16,X0+8,y+h-9,hot?4:6,{r:hot?B:I,hi:1});vl(L,X0+3,y+18,y+h-12,hot?E[5]:I[7]);vl(L,X0+4,y+18,y+h-12,hot?E[4]:I[4]);}
  poly(L,[[x-w/2+4,y+h-7],[x+w/2-4,y+h-7],[x+w/2-12,y+h+8],[x-w/2+12,y+h+8]],4,{rim:5});};
 pan(-352,-126,64,98,open);pan(352,-126,64,98,0);pan(-226,-116,70,116,0);pan(226,-116,70,116,open);
 // 거꾸로 선 탑: 단마다 원통. 열리면 단이 벌어지며 사이로 노심이 비친다
 const g=open?1:0,tier=[[-214,40,142,132],[-172,36,122,112],[-134,34,100,90],[-98,32,78,68],[-64,30,58,48]];
 if(open)drum(L,0,-170,30,34,30,4,{});if(open)for(let y=-165;y<28;y++)for(let x=-28;x<28;x++){const d=Math.abs(x+.5)/28;put(L,x,y,V[d>.9?1:d>.7?2:d>.5?3:d>.28?4:5]);}
 tier.forEach(([y,h,a,b],i)=>{const Y=y+g*i*15;drum(L,0,Y,Y+h-9,a,a,3+(i%2));drum(L,0,Y+h-9,Y+h+(g?0:1),a+4,b+4,2,{rim:5});hl(L,-a+3,a-4,Y+7,I[1]);const n=[7,6,5,4,3][i];for(let k=0;k<n;k++){const u=(k+.5)/n*2-1,x=Math.round(Math.sin(u*1.25)*a*.95);if(i%2)lamp(L,x,Y+16,open?V:E);else{const w=Math.max(3,Math.round(9*Math.cos(u*1.25)));box(L,x-w,Y+10,x+w,Y+24,1,{hi:0});hl(L,x-w+2,x+w-3,Y+13,B[5]);hl(L,x-w+2,x+w-3,Y+17,B[4]);hl(L,x-w+2,x+w-3,Y+21,B[3]);}}});
 if(open){for(const s of SD)for(let i=0;i<4;i++){const y=tier[i][0]+i*15+tier[i][1],x=s*(tier[i+1][2]-12);pipe(L,[[x,y-4],[x,y+17]],4,4);}
  const y=26;drum(L,0,y,y+17,54,60,5);drum(L,0,y+17,y+24,60,52,3,{rim:6});beam(L,y+24,34);muzzle(L,y+23,33);
 }else{drum(L,0,-34,-18,40,36,5);drum(L,0,-18,14,30,20,3,{ring:8});poly(L,[[-20,14],[20,14],[9,32],[-9,32]],(x)=>cylT(x/20,3),{rim:6});for(const s of SD)poly(L,mirP([[30,-22],[42,-22],[34,12],[14,38],[10,30],[24,8]],s),s<0?6:4);hl(L,-13,12,-6,E[5]);hl(L,-13,12,-5,E[4]);hl(L,-11,10,4,E[5]);hl(L,-11,10,5,E[4]);}
};

// ───── C: 격벽 요새 바닥. 벽 레일을 문 두꺼운 판 + 압착 기둥 + 양옆으로 갈라지는 문 ─────
D.c=(L,open)=>{upper(L,-140,37);
 // 기계층: 트러스와 관
 box(L,-450,-204,450,-110,1,{hi:0});for(let k=-8;k<8;k++){const x=k*56;for(const s of SD)X.line(cv,L,[[x+(s<0?0:56),-200],[x+(s<0?56:0),-116]],I[4],{w:4,keep:false});}
 box(L,-450,-214,450,-198,4);pipe(L,[[-450,-166],[450,-166]],9,2,{joint:64});for(const s of SD)pipe(L,[[s*450,-131],[s*118,-131]],6,3,{joint:48});
 // 앞쪽 두꺼운 판 두 단
 const seg=(y0,y1,t,st,of)=>poly(L,[[-450,y0],[450,y0],[450,y1],[-450,y1]],(x,y)=>{const m=((x+of)%st+st)%st,k=Math.floor((x+of)/st);if(m<1)return 0;if(m<2)return t+2;return t+(h2(k,y0,7)>.75?1:h2(k,y0,7)<.2?-1:0);},{});
 seg(-116,-62,4,84,42);seg(-62,-12,3,60,30);for(let x=-438;x<440;x+=84)for(const y of [-108,-72]){stud(L,x+4,y);stud(L,x+66,y);}
 for(let x=-420;x<440;x+=60)if(Math.abs(x)>120)grille(L,x-18,-50,x+18,-28,B);
 // 아랫입술: 경고 빗금
 poly(L,[[-450,-14],[450,-14],[450,-4],[440,2],[-440,2],[-450,-4]],(x,y)=>(((x+y+900)%24)<12?-G[4]:-I[1]),{hi:0,rim:5});
 // 벽 레일을 문 집게
 for(const s of SD){poly(L,mirP([[262,-128],[338,-128],[352,-100],[352,24],[334,44],[318,44],[318,-8],[298,-8],[298,28],[280,28],[262,2]],s),s<0?5:4,{hi:2,rim:5});box(L,s*306-26,-112,s*306+26,-66,3);ball(L,[s*306,-88],18,4);ring(L,[s*306,-88],6,12,v=>v>0?7:3);studs(L,s*306-18,s*306+18,-50,18,8);lamp(L,s*285,-24,E);
  for(let k=0;k<16;k++){const a=(h2(k,s,2)-.2)*2.2,r=8+h2(k,s,3)*30;put(L,s*(311-Math.cos(a)*r*.7),44+Math.sin(a)*r,E[4+k%3]);put(L,s*(311-Math.cos(a)*r*.7)+1,44+Math.sin(a)*r,E[4+k%3]);}}
 // 압착 기둥 네 개 (부술 부위)
 const ram=(x,ext)=>{box(L,x-30,-20,x+30,6,3,{rim:4});for(const k of SD)pipe(L,[[x+k*14,4],[x+k*14,12+ext]],5.5,4);poly(L,cut(x-29,8+ext,x+29,42+ext,7),6);box(L,x-22,14+ext,x+22,28+ext,4);poly(L,[[x-27,40+ext],[x+27,40+ext],[x+20,52+ext],[x-20,52+ext]],(a,b)=>(((a+b+900)%16)<8?-G[4]:-I[1]),{hi:0,rim:6});lamp(L,x,21+ext,E);};
 ram(-226,open?0:34);ram(226,open?0:6);ram(-156,open?0:4);ram(156,open?0:0);
 // 가운데 격납문
 poly(L,cut(-124,-136,124,14,16),4,{rim:5});for(const s of SD){lamp(L,s*116,-108,open?V:E);lamp(L,s*116,-60,open?V:E);lamp(L,s*116,-14,open?V:E);}studs(L,-96,96,-130,24,8);
 box(L,-108,-122,108,12,1,{hi:0});
 const door=(s,o)=>{const q=mirP([[o,-120],[o+104,-120],[o+104,8],[o+92,16],[o+30,16],[o+16,4],[o,16],[o-12,-6],[o,-26],[o-12,-48],[o,-70],[o-12,-92]],s);poly(L,s<0?q.map(([x,y])=>[x,y]):q.map(([x,y])=>[x+(x<o+1&&x!==o+16?-0:0),y]),s<0?5:4,{hi:2,rim:5});
  box(L,s*(o+58)-28,-104,s*(o+58)+28,-62,3);box(L,s*(o+58)-28,-52,s*(o+58)+28,-10,3);for(const y of [-96,-44])grille(L,s*(o+58)-20,y,s*(o+58)+20,y+26,0);studs(L,s*(o+96)-1,s*(o+96),-112,9,8);};
 if(open){for(let y=-120;y<11;y++)for(let x=-106;x<107;x++){const d=Math.abs(x)/106,m=(y+120)%22;put(L,x,y,m<2?V[1]:d<.5?V[1]:I[1]);}
  for(let k=0;k<6;k++){const w=100-k*9,y=-118+k*20;for(const s of SD)box(L,s<0?-w-6:w-6,y,s<0?-w+6:w+6,y+15,2,{r:V,hi:1});}
  for(const s of SD){pipe(L,[[s*84,-118],[s*60,-70],[s*50,-30]],6,3);poly(L,mirP([[76,-122],[110,-122],[110,14],[90,18],[76,4],[64,-14],[76,-34],[64,-56],[76,-78],[64,-100]],s),s<0?5:4,{hi:2,rim:5});}
  drum(L,0,-118,-52,42,42,4,{ring:16});drum(L,0,-52,22,52,46,4,{ring:18});drum(L,0,22,40,58,58,5);beam(L,42,41);muzzle(L,41,41);
 }else{ // 맞물린 톱니
  box(L,-106,-120,106,8,3,{hi:0});
  const z=[[0,-120],[12,-104],[-12,-82],[12,-58],[-12,-34],[8,-12],[0,14]];
  poly(L,[[-106,-120],...z,[-34,16],[-92,16],[-106,6]],5,{hi:2,rim:5});poly(L,[[106,-120],[106,6],[92,16],[34,16],...z.slice().reverse()],4,{hi:2,rim:5});
  for(let i=1;i<z.length;i++)X.line(cv,L,[z[i-1],z[i]],E[4],{keep:false,w:2});
  for(const s of SD){poly(L,cut(s*62-30,-106,s*62+30,-60,6),3);poly(L,cut(s*62-30,-50,s*62+30,-6,6),3);for(const y of [-96,-41])grille(L,s*62-20,y,s*62+20,y+26,0);studs(L,s*62-36,s*62+36,-114,24,8);}
  poly(L,cut(-20,-72,20,-36,8),6);glow(L,[0,-54],10,E);ring(L,[0,-54],10,14,v=>v>0?7:3);
 }};

// ───── 장면 합성 ─────
function scene(id,open){const L=cv.layer();D[id](L,open);const ab=p=>[p[0]+cv.CX,p[1]+cv.CY],me=open?[-118,118]:[-64,124];
 const src=open?[[-205,70],[205,70]]:[[0,58]];src.forEach((s,n)=>{for(let k=0;k<(open?4:7);k++)for(let j=0;j<2;j++){const a=open?Math.PI/2+(k-1.5)*.42:Math.PI/2+(k-3)*.42,r=44+j*40,p=[s[0]+Math.cos(a)*r*1.25,s[1]+Math.sin(a)*r];if(Math.hypot(p[0]-me[0],p[1]-me[1])>24&&Math.abs(p[0])<300&&(!open||Math.abs(p[0])>60))F.bolt(cv,L,ab(p),'amber');}});
 F.ship(cv,L,ab(me),open?0:.4);return L;}
// 배경: 발전 구역 가안 (먼 하늘 + 기둥 실루엣 + 벽). 화면 1920×1104, 기본 줌 0.54
function bg(x,y,v){const m=(a,b,k)=>a.map((q,i)=>(q+(b[i]-q)*k)*255),far=m([.10,.12,.17],[.21,.13,.12],cl(v,0,1));if(Math.abs(x)>=311)return Math.abs(x)<313?[46,52,62]:[7,8,10];
 for(const [c,w,k] of [[-150,30,.72],[70,40,.8],[236,26,.72],[-262,34,.8]])if(Math.abs(x-c)<w)return far.map(q=>q*k);return far;}
function shot(L,zoom,cy,Wd=1920,Hd=1104){const k=zoom/.27*Hd/900,o=new Uint8Array(Wd*Hd*4);for(let y=0;y<Hd;y++)for(let x=0;x<Wd;x++){const gx=Math.floor((x-Wd/2)/k),gy=Math.floor((y-Hd/2)/k+cy),a=gx+cv.CX,b=gy+cv.CY,c=a>=0&&b>=0&&a<W&&b<H?L[b*W+a]:0;o.set([...(c?X.RGB[c]:bg(gx,gy,y/Hd)),255],(y*Wd+x)*4);}return o;}
module.exports={D,cv,scene,shot,OUT,put,poly,box,mirP,cut,stud,studs,hl,vl,lamp,cylT,drum,pipe,ball,ring,nozzle,upper,glow,beam,muzzle};
if(require.main===module){const ids=process.argv[2]?[process.argv[2]]:['a','b','c'],w=960,h=552,cmp=new Uint8Array(w*2*h*3*4);
 ids.forEach((id,n)=>{[0,1].forEach(op=>{const L=scene(id,op);X.png(OUT+`final-draft-${id}-${op?'open':'closed'}.png`,1920,1104,shot(L,.54,-28));const s=shot(L,.54,-28,w,h);for(let y=0;y<h;y++)cmp.set(s.subarray(y*w*4,(y+1)*w*4),((n*h+y)*w*2+op*w)*4);});});
 if(ids.length===3)X.png(OUT+'final-draft-compare.png',w*2,h*3,cmp);console.log('done',ids.join());}
