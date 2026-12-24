// 결계 위성 2차 시안: 여러 겹의 띠가 에너지 구체를 감싼 본체만 → design/pixel/satellite-bands-<n>.png(2배), satellite-bands.png(모아 보기)
// 실행: node tools/art/pixel/satellite_bands.js [번호]
// 띠는 단면이 있는 진짜 입체로 계산하고(깊이 판), 면마다 팔레트 한 색으로 찍는다. 1칸 = 1도트 = 게임 1/0.27 유닛.
// 맨 바깥 띠는 satellite.gd 의 고리 2번 궤적(반지름 286, 기울기·회전 식)을 그대로 따른다: 포구 10개가 발사점이다.
const path=require('path'),X=require('./pix.js'),{R,cl,h2}=X;
const OUT=path.join(__dirname,'../../../design/pixel/'),PI=Math.PI,TAU=PI*2,N=+process.env.SAT_N||640,H=N/2;
const I=R.iron,G=R.gem,C=R.cyan,BR=63.5;
const add=(a,b,k=1)=>[a[0]+b[0]*k,a[1]+b[1]*k,a[2]+b[2]*k],mul=(a,k)=>a.map(v=>v*k),dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],nor=a=>mul(a,1/Math.hypot(...a));
const LIT=nor([-.5,-.72,.55]);
// f = 납작한 정도(타원 세로/가로), q = 화면에서 돌아간 각. a 0~PI 가 앞쪽
const plane=(f,q)=>{const s=Math.sqrt(1-f*f),r=p=>[p[0]*Math.cos(q)-p[1]*Math.sin(q),p[0]*Math.sin(q)+p[1]*Math.cos(q),p[2]];return {U:r([1,0,0]),V:r([0,f,s]),W:r([0,-s,f])};};
const outer=t=>plane(.3+.22*Math.sin(t*.45+2.6),1+Math.sin(t*.13+2)*.3);

const SS=3,M=N*SS,DS=.42/SS;
class Vox{
 constructor(){this.z=new Float32Array(M*M).fill(-1e9);this.id=new Int32Array(M*M);this.c=new Uint8Array(M*M);this.tn=new Int8Array(M*M).fill(-1);this.n=0;this.marks=[];}
 put(p,id,tone,col=0){const x=Math.floor((p[0]+H)*SS),y=Math.floor((p[1]+H)*SS);if(x<SS||y<SS||x>=M-SS||y>=M-SS)return;const i=y*M+x;if(p[2]<=this.z[i])return;this.z[i]=p[2];this.id[i]=id;this.tn[i]=col?-1:tone;this.c[i]=col;}
 tone(n,p,b=0){let v=3.3+2.9*dot(n,LIT)+b;if(p[2]<-40)v-=1.1;return cl(Math.round(v),1,6);}
 // 띠: prof = 단면 [반지름 쪽, 축 쪽] 점들(반시계). sc(u) = 폭·두께 배율, r(u)·h(u) = 반지름·축 자리. u 0~1
 band(P,o){const b=++this.n,{r,a0=0,a1=TAU,seg=16,prof,sc=()=>1,h=()=>0,glow=1,bias=0}=o,rf=typeof r==='function'?r:()=>r,cx=rf(.5),n=Math.ceil(Math.abs(a1-a0)*(cx+20)/DS);
  const at=(u,dr,dh)=>{const a=a0+(a1-a0)*u,k=rf(u)+dr*Math.min(1,sc(u)*1.2),x=h(u)+dh*sc(u);return add(add(mul(P.U,Math.cos(a)*k),P.V,Math.sin(a)*k),P.W,x);};
  const nr=(u,x,y)=>{const a=a0+(a1-a0)*u;return nor(add(add(mul(P.U,Math.cos(a)*x),P.V,Math.sin(a)*x),P.W,y));};
  prof.forEach((p,j)=>{const q=prof[(j+1)%prof.length],dx=q[0]-p[0],dy=q[1]-p[1],l=Math.hypot(dx,dy),m=Math.ceil(l/DS),nx=dy/l,ny=-dx/l,inn=nx<-.8;
   for(let i=0;i<=n;i++){const u=i/n,s=Math.min(seg-1,Math.floor(u*seg)),us=(s+.5)/seg,fn=nr(us,nx,ny),lu=u*seg-s;
    for(let k=0;k<=m;k++){const v=k/m,w=at(u,p[0]+dx*v,p[1]+dy*v);let t=this.tone(fn,w,bias),c=0;
     if(inn&&glow&&rf(u)<235){const av=Math.abs((v-.5)*l*sc(u)),hw=l*sc(u)/2,near=rf(u)<150;c=lu<.1||lu>.9?I[1]:av<hw*.2?(lu>.2&&lu<.8?G[near?3:2]:I[1]):av<hw*.34?I[1]:av>hw*.8?I[2]:G[near&&dot(fn,LIT)>-.2?1:0];}     // 구체를 보는 안쪽 면은 결계 빛을 받는다
     else if(o.det&&nx>.8){const d=o.det(lu,(v-.5)*l*sc(u),s,u);if(d!=null){if(d<0)t=cl(t+d,0,6);else c=d;}}
     this.put(w,b*10000+s*20+j,t,c);}}});
  return {P,b,at};}
 ball(p,r,f,up=0){const b=++this.n;for(let y=-r;y<=r;y+=.3)for(let x=-r;x<=r;x+=.3){const d=x*x+y*y;if(d>r*r)continue;const z=Math.sqrt(r*r-d),n=[x/r,y/r,z/r];const v=f(n,Math.sqrt(d)/r,x,y);this.put(add(p,[x,y,z+up]),b*10000+(v.k||0)*20,v.t??0,v.c||0);}}
 rod(p,q,r,seg=1){const b=++this.n,d=add(q,p,-1),L=Math.hypot(...d),w=nor(d),u=nor(cross(w,Math.abs(w[2])<.9?[0,0,1]:[1,0,0])),v=cross(w,u);for(let i=0;i<=L/.15;i++)for(let a=0;a<TAU;a+=.15/r){const s=Math.floor(a/TAU*8),fa=(s+.5)/8*TAU,n=add(mul(u,Math.cos(fa)),v,Math.sin(fa)),k=i*.15/L;const e=add(add(add(p,d,k),u,Math.cos(a)*r),v,Math.sin(a)*r);this.put(e,b*10000+Math.floor(k*seg*.999)*20,this.tone(n,e));}}
 // 도트 마무리: 앞선 것 둘레 어두운 1도트, 마디 이음선, 왼쪽 위 밝은 모서리
 shrink(){const z=new Float32Array(N*N).fill(-1e9),id=new Int32Array(N*N),c=new Uint8Array(N*N),tn=new Int8Array(N*N).fill(-1);
  for(let y=0;y<N;y++)for(let x=0;x<N;x++){const m=new Map();for(let b=0;b<SS;b++)for(let a=0;a<SS;a++){const i=(y*SS+b)*M+x*SS+a,e=this.id[i],k=e?(e/10000|0)*1000+this.tn[i]*0+(this.tn[i]>=0?this.tn[i]:100+this.c[i]):0,q=m.get(k)||{n:0,i};q.n++;m.set(k,q);}
   let best=null;for(const [k,q] of m)if(!best||q.n>best.n)best=q;const i=best.i,o=y*N+x;if(this.id[i]){z[o]=this.z[i];id[o]=this.id[i];c[o]=this.c[i];tn[o]=this.tn[i];}}
  const t0=tn.slice();for(let i=N;i<N*N-N;i++)if(t0[i]>=0){const q=[i-1,i+1,i-N,i+N].filter(j=>t0[j]>=0&&(id[j]/10000|0)===(id[i]/10000|0));if(q.length>2&&q.filter(j=>t0[j]===t0[i]).length<2){const v=q.map(j=>t0[j]).sort((a,b)=>q.filter(j=>t0[j]===b).length-q.filter(j=>t0[j]===a).length)[0];if(q.filter(j=>t0[j]===v).length>1)tn[i]=v;}}
  return {z,id,c,tn};}
 done(){const {z,id,tn,c}=this.shrink(),L=new Uint8Array(N*N),D=[1,-1,N,-N];
  for(let y=1;y<N-1;y++)for(let x=1;x<N-1;x++){const i=y*N+x,e=id[i];let v=e?(tn[i]>=0?I[tn[i]]:c[i]):0,edge=false;
   for(const d of D){const j=i+d;if(id[j]&&((id[j]/10000|0)!==(e/10000|0)||z[j]-z[i]>7)&&z[j]>z[i]+.01){edge=true;break;}}
   if(edge)v=I[0];
   else if(e){let sm=false;for(const d of [1,N]){const j=i+d,f=id[j];if(f&&(f/10000|0)===(e/10000|0)&&(f%10000/20|0)!==(e%10000/20|0)&&Math.abs(z[j]-z[i])<7)sm=true;}
    if(sm&&tn[i]>=0)v=I[Math.max(0,Math.min(1,tn[i]-2))];
    else if(tn[i]>=2)for(const d of [-1,-N]){const j=i+d;if((id[j]/10000|0)!==(e/10000|0)&&z[j]<z[i]-3){v=I[Math.min(7,tn[i]+1)];break;}}}
   L[i]=v;}
  for(const m of this.marks){const x=Math.floor(m.p[0]+H),y=Math.floor(m.p[1]+H);const o=y*N+x,b=id[o]/10000|0;if(Math.abs(m.p[2]-z[o])>4||[-2,2,-N,N,2*N].some(d=>(id[o+d]/10000|0)!==b||Math.abs(z[o+d]-z[o])>5))continue;m.f(L,x,y);}
  this.Z=z;this.ID=id;return L;}
 // 띠 겉면 위의 작은 것 (리벳·네모등). 뒤로 간 것은 안 보인다
 stud(p){this.marks.push({p,f:(L,x,y)=>{L[y*N+x]=I[6];L[y*N+x+1]=I[1];L[(y+1)*N+x]=I[1];}});}
 lamp(p,on=3){this.marks.push({p,f:(L,x,y)=>{for(let j=-1;j<=1;j++)for(let i=-2;i<=2;i++)L[(y+j)*N+x+i]=I[0];L[y*N+x-1]=G[on+1];L[y*N+x]=G[on];L[y*N+x+1]=G[on];}});}
}
// ---- 공통 부품 ----
const box=(t,w,c=.25)=>[[-t,w],[-t,-w],[t-t*c*2,-w],[t,-w*(1-c)],[t,w*(1-c)],[t-t*c*2,w]].map(([a,b])=>[a,b]);  // 모서리를 깎은 넓은 띠 (바깥 = +)
const slab=(w,t,c=2)=>[[-w,t],[-w,-t],[w-c,-t],[w,-t+c],[w,t-c],[w-c,t]];                                        // 납작한 원반 띠
const chan=(w,g=.16)=>(lu,v)=>Math.abs(v)<w&&lu>g&&lu<1-g?(Math.abs(v)>w-1?-3:-2):null;                       // 겉면 가운데 홈
// 에너지 구체: 소용돌이치는 자홍 불길 속에 청록 핵
function orb(V,{spin=0,tilt=.5,r=BR}={}){const ct=Math.cos(tilt),stl=Math.sin(tilt);
 V.ball([0,0,0],r,(n,d,x,y)=>{const a=Math.atan2(y,x),hx=Math.max(Math.abs(x)*.866+Math.abs(y)*.5,Math.abs(y));
  if(hx<20){const k=hx<8?5:hx>18?0:3+(x*-.5+y*-.86>4?1:x*-.5+y*-.86<-6?-1:0);return {c:C[k===5?5:cl(k,0,4)],k:1};}
  const X1=n[0]*ct-n[1]*stl,Y1=n[0]*stl+n[1]*ct,w=Math.sin(Math.atan2(X1,n[2])*3+spin+Y1*5)*.5+Math.sin(Y1*9+X1*2.4+spin)*.75;
  if(hx<24)return {c:G[0]};
  if(d>.965)return {c:G[5]};if(d>.9)return {c:G[4]};
  const e=Math.abs(w+.35*Math.sin(X1*6-Y1*3+spin*2)),q=e<.09?4:e<.26?3:e<.62?2:1;return {c:G[cl(q+(d>.8&&q<3?1:0),0,5)]};});}
// 두 띠가 만나는 축: 언제나 두 평면이 만나는 선 위에 있어 돌아가도 이어진다
function pivot(V,A,B,r1,r2,k=8){const d=nor(cross(A.W,B.W));for(const s of [-1,1]){const p=r=>mul(d,s*r);V.rod(p(r1),p(r2),k,3);V.rod(p(r1),p(r1+7),k+6);V.rod(p(r2-7),p(r2),k+6);V.rod(p((r1+r2)/2-4),p((r1+r2)/2+4),k+3);}}
// 바깥 띠의 포구 열 개
function guns(V,P,t,r=13){for(let i=0;i<10;i++){const a=t*.14+i*TAU/10,p=add(mul(P.U,Math.cos(a)*286),P.V,Math.sin(a)*286),bk=p[2]<0;
 V.ball(p,r+5,(n,e)=>e>.72?{t:cl(Math.round((bk?2:3.2)+2.6*dot(n,LIT)),1,6)}:e>.56?{t:0,k:1}:{c:i===3?G[e<.25?5:4]:G[bk?1:n[0]+n[1]<-.15?3:2],k:2},14);}}
const studs=(V,b,seg,dr,w,step=1)=>{for(let s=0;s<seg;s+=step)for(const v of [-w,w]){V.stud(b.at((s+.16)/seg,dr,v));V.stud(b.at((s+.84)/seg,dr,v));}};
const lamps=(V,b,seg,dr,step=2,on=3)=>{for(let s=0;s<seg;s+=step)V.lamp(b.at((s+.5)/seg,dr,0),on);};

// ---- 1 겹고리: 축으로 맞물린 세 겹의 넓은 장갑 띠 (진짜 짐벌) ----
function V1(){const V=new Vox(),t=11.7,P2=outer(t),P1=plane(.56,-.5),P0=plane(.72,.3);orb(V);
 const a=V.band(P0,{r:128,seg:14,prof:box(7,17),det:chan(5)});lamps(V,a,14,7,2);studs(V,a,14,7,10);
 const b=V.band(P1,{r:208,seg:18,prof:box(9,24),det:chan(8)});lamps(V,b,18,9,3);studs(V,b,18,9,14);
 const c=V.band(P2,{r:286,seg:20,prof:box(7,12),det:chan(4)});studs(V,c,20,7,8);
 pivot(V,P0,P1,134,200,7);pivot(V,P1,P2,216,280,9);guns(V,P2,t);return V;}
// ---- 2 매듭 껍질: 구체에 바싹 감긴 넓은 띠들이 서로 엮여 가운데만 열린다 ----
function V2(){const V=new Vox(),t=11.7,P2=outer(t);orb(V);
 [[.62,.26,122],[.62,.26+TAU/3,150],[.62,.26+TAU*2/3,180]].forEach(([f,q,r],i)=>{const n=12+i*2,b=V.band(plane(f,q),{r,seg:n,prof:box(8,27+i*5),det:chan(8+i*2)});lamps(V,b,n,8,2);studs(V,b,n,8,17+i*3);});
 const c=V.band(P2,{r:286,seg:30,prof:box(6,11),det:chan(3)});guns(V,P2,t);return V;}
// ---- 3 소용돌이: 같은 폭의 띠 여섯이 조금씩 비틀리며 바깥으로 번진다 ----
function V3(){const V=new Vox(),t=11.7,P=outer(t),q2=Math.atan2(P.U[1],P.U[0]),f2=P.W[2];orb(V);
 for(let k=0;k<5;k++){const r=96+k*38,j=5-k,n=12+k*3,b=V.band(plane(Math.min(.86,f2+j*.075),q2-j*.42),{r,seg:n,prof:box(6,13+k),det:chan(4)});lamps(V,b,n,6,3);studs(V,b,n,6,9+k);}
 const c=V.band(P,{r:286,seg:30,prof:box(6,11),det:chan(3)});studs(V,c,30,6,8);guns(V,P,t);return V;}
// ---- 4 초승달 날: 끝이 뾰족한 낫 모양 띠들이 구체를 휘감는다 ----
function V4(){const V=new Vox(),t=11.7,P2=outer(t);orb(V);
 const w=u=>Math.pow(Math.sin(PI*cl(u,.004,.996)),.62);
 [[.62,.1,104,-.4,3.6],[.62,.1+TAU/3,122,-.4,3.6],[.62,.1+TAU*2/3,140,-.4,3.6],[.5,-.75,196,.2,3.7],[.5,-.75+PI,196,.2,3.3]].forEach(([f,q,r,a,l],i)=>{const n=i<3?11:13,b=V.band(plane(f,q),{r:u=>r+(u-.5)*(i<3?26:34),a0:a-.3,a1:a-.3+l,seg:n,prof:box(7,i<3?24:27),sc:w,det:(lu,v,s)=>s>1&&s<n-2?chan(6)(lu,v):null});for(let s=2;s<n-2;s++){V.lamp(b.at((s+.5)/n,7,0));}});
 for(let k=0;k<5;k++){const a0=t*.14+k*TAU/5-.264;V.band(P2,{r:286,a0,a1:a0+TAU/5-.1,seg:4,prof:box(6,12),sc:u=>Math.pow(Math.sin(PI*cl(u,.01,.99)),.5)});}
 guns(V,P2,t);return V;}
// ---- 5 나선 띠: 한 가닥의 긴 띠가 위에서 아래까지 구체를 감아 내린다 ----
function V5(){const V=new Vox(),t=11.7,P2=outer(t);orb(V);const P=plane(.3,-.45),T=3,n=48,RR=205;
 const b=V.band(P,{r:u=>RR*Math.sqrt(Math.max(.012,1-Math.pow(u*2-1,2))),h:u=>(u*2-1)*RR*1.12,a0:-.6,a1:-.6+T*TAU,seg:n,prof:box(7,24),sc:u=>Math.pow(Math.sin(PI*cl(u,.003,.997)),.6),det:chan(7)});
 for(let s=4;s<n-4;s+=2)V.lamp(b.at((s+.5)/n,7,0));for(let s=8;s<n-8;s++)for(const v of [-15,15])V.stud(b.at((s+.18)/n,7,v));
 V.band(P2,{r:286,seg:30,prof:box(6,11),det:chan(3)});guns(V,P2,t);return V;}
// ---- 6 큰 띠: 두꺼운 드럼 하나에 가는 고리 여럿 ----
function V6(){const V=new Vox(),t=11.7,P2=outer(t),P=plane(.66,-.4);orb(V);
 const b=V.band(P,{r:158,seg:14,prof:box(13,40,.2),det:(lu,v,s)=>Math.abs(v)<12&&lu>.12&&lu<.88?(Math.abs(v)>11?-3:-2):Math.abs(Math.abs(v)-24)<4&&lu>.25&&lu<.75?-3:null});
 studs(V,b,14,13,30);for(let s=0;s<14;s++){V.lamp(b.at((s+.35)/14,13,0));V.lamp(b.at((s+.65)/14,13,0));}
 for(const h of [-56,56])V.band(P,{r:176,h:()=>h,seg:28,prof:box(5,6)});
 const c=V.band(plane(.4,-1.0),{r:226,seg:20,prof:box(6,11),det:chan(3)});
 V.band(P2,{r:286,seg:24,prof:box(6,12),det:chan(4)});guns(V,P2,t);return V;}
const ALL=[V1,V2,V3,V4,V5,V6];
function save(file,Ls,cols,k){const rows=Math.ceil(Ls.length/cols),W=cols*N*k,Hh=rows*N*k,o=new Uint8Array(W*Hh*4);Ls.forEach((L,n)=>{const ox=(n%cols)*N*k,oy=(n/cols|0)*N*k;for(let y=0;y<N*k;y++)for(let x=0;x<N*k;x++){const c=L[(y/k|0)*N+(x/k|0)];o.set([...(c?X.RGB[c]:(n%cols&&x<2)||(n>=cols&&y<2)?[50,58,78]:[10,13,26]),255],((y+oy)*W+x+ox)*4);}});if(cols>1)Ls.forEach((L,n)=>{const g=['','010110010010111','111001111100111','111001111001111','101101111001001','111100111001111','111100111101111'][n+1];for(let y=0;y<30;y++)for(let x=0;x<18;x++)if(g[(y/6|0)*3+(x/6|0)]==='1')o.set([213,218,222,255],(((n/cols|0)*N+24+y)*W+(n%cols)*N+24+x)*4);});X.png(file,W,Hh,o);}
module.exports={ALL,Vox,orb,plane,outer,save,box,chan,add,mul,nor,cross,dot,LIT};
// 안마다 따로 돌려 한꺼번에 그린다
if(require.main===module){const k=+process.argv[2]||0;
 if(process.argv[3])require('fs').writeFileSync(process.argv[3],ALL[k-1]().done());
 else{const os=require('os'),fs=require('fs'),cp=require('child_process'),ns=k?[k]:ALL.map((_,i)=>i+1);
  Promise.all(ns.map(n=>new Promise((ok,no)=>{const t=path.join(os.tmpdir(),`bands-${process.pid}-${n}`);cp.execFile(process.execPath,[__filename,n,t],e=>{if(e)return no(e);const L=new Uint8Array(fs.readFileSync(t));fs.unlinkSync(t);save(OUT+`satellite-bands-${n}.png`,[L],1,2);ok(L);});}))).then(Ls=>{if(!k)save(OUT+'satellite-bands.png',Ls,3,1);});}}
