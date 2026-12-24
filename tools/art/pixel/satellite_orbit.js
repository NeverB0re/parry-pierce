// 결계 위성 3차 시안: 가시 돋친 궤도 띠 셋 + 톱니 고리 본체 + 태양전지 날개 → design/pixel/satellite-orbit-<색>.png
// 실행: node tools/art/pixel/satellite_orbit.js   (red = 붉은 기계, gem = 전부 자홍)
// 궤도 띠·가시·포탑은 satellite_bands.js 의 입체 계산, 정면을 보는 본체와 날개는 납작한 층으로 그려 깊이 순서로 합친다.
const NN=+process.env.SAT_BODY||800;process.env.SAT_N=NN;
const path=require('path'),X=require('./pix.js'),B=require('./satellite_bands.js'),{R,cl,h2}=X,{Vox,plane,outer,box,chan,add,mul,nor,dot,LIT}=B;
const OUT=path.join(__dirname,'../../../design/pixel/'),PI=Math.PI,TAU=PI*2,N=NN,H=N/2,BR=63.5,I=R.iron,G=R.gem,S=R.steel;
const lit=(x,y)=>(x*-.57+y*-.82);
class Lay{constructor(z){this.L=new Uint8Array(N*N);this.z=z;}
 set(x,y,c){x=Math.floor(x+H);y=Math.floor(y+H);if(x>0&&y>0&&x<N-1&&y<N-1)this.L[y*N+x]=c;}
 get(x,y){return this.L[Math.floor(y+H)*N+Math.floor(x+H)];}
 // 돌아간 네모 안을 (u,v) 로 훑는다. f 가 색(또는 null)
 rect(cx,cy,a,u0,u1,v0,v1,f){const c=Math.cos(a),s=Math.sin(a),m=Math.ceil(Math.max(Math.hypot(u0,v0),Math.hypot(u1,v1),Math.hypot(u0,v1),Math.hypot(u1,v0)))+1;
  for(let y=-m;y<=m;y++)for(let x=-m;x<=m;x++){const px=Math.floor(cx)+x+.5,py=Math.floor(cy)+y+.5,dx=px-cx,dy=py-cy,u=dx*c+dy*s,v=-dx*s+dy*c;if(u<u0||u>=u1||v<v0||v>=v1)continue;const k=f(u,v);if(k!=null)this.set(px,py,k);}}
 poly(p,f){const xs=p.map(q=>q[0]),ys=p.map(q=>q[1]);for(let y=Math.floor(Math.min(...ys))+.5;y<=Math.max(...ys);y++)for(let x=Math.floor(Math.min(...xs))+.5;x<=Math.max(...xs);x++){let h=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if((p[i][1]>y)!==(p[j][1]>y)&&x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0])h=!h;if(h){const c=typeof f==='function'?f(x,y):f;if(c!=null)this.set(x,y,c);}}}
 line(x0,y0,x1,y1,c){const n=Math.max(Math.abs(x1-x0),Math.abs(y1-y0),1);for(let i=0;i<=n;i++)this.set(x0+(x1-x0)*i/n,y0+(y1-y0)*i/n,c);}
 outline(c=I[0]){const L=this.L,o=L.slice();for(let i=N;i<N*N-N;i++)if(!L[i]&&(L[i-1]||L[i+1]||L[i-N]||L[i+N]))o[i]=c;this.L=o;return this;}}
const lamp=(l,x,y,s=1)=>{for(let j=-s-1;j<=s+1;j++)for(let i=-s-1;i<=s+1;i++)l.set(x+i,y+j,I[0]);for(let j=-s;j<=s;j++)for(let i=-s;i<=s;i++)l.set(x+i,y+j,G[i<=0&&j<=0&&s?4:3]);};
// 원통: 가로로 색 단계가 지는 관. 마디마다 이음선
const cyl=(l,a,r0,r1,w,{seg=99,b=0,cap=2}={})=>{const s=lit(-Math.sin(a),Math.cos(a));l.rect(0,0,a,r0,r1,-w,w,(u,v)=>{const q=v/w*(Math.abs(s)>.3?Math.sign(s):-1);if(((u-r0)%seg)<1&&u>r0+1)return I[1];const e=u-r0<cap||r1-u<=cap?1:0;return I[cl((q>.72?3:q>.15?5:q>-.45?4:q>-.8?3:2)+b+e,1,7)];});};
// 모서리를 깎은 장갑 덩이
const block=(l,x,y,a,w,h,{t=4,mark=0,ch=4}={})=>{l.rect(x,y,a,-w-1,w+1,-h-1,h+1,(u,v)=>{const cut=Math.abs(u)+Math.abs(v)-(w+h-ch);if(cut>1)return null;return I[0];});
 l.rect(x,y,a,-w,w,-h,h,(u,v)=>{const cu=Math.abs(u)+Math.abs(v)-(w+h-ch);if(cu>0)return null;const eu=w-Math.abs(u),ev=h-Math.abs(v),e=Math.min(eu,ev,-cu);if(e<2.6){let nx=0,ny=0;if(-cu<=eu&&-cu<=ev){nx=Math.sign(u)*.7;ny=Math.sign(v)*.7;}else if(eu<ev)nx=Math.sign(u);else ny=Math.sign(v);const c=Math.cos(a),s=Math.sin(a),k=lit(nx*c-ny*s,nx*s+ny*c);return I[cl(Math.round(t+k*2.4),1,7)];}
  if(e<3.6)return I[t-2];if(mark){const p=u+2,q=Math.abs(v);if(p>-4&&p<4&&q<(4-p)*.75)return I[t-3+(p<-2.6?0:0)];}return I[t];});};

function wings(cnt=4,l=new Lay(-500)){const END=176+cnt*66;
 for(const sd of [-1,1])for(let i=0;i<cnt;i++)for(const up of [-1,1]){const x0=176+i*66,w=62,y0=11,h=62,n=i*2+(up>0?1:0)+(sd>0?8:0),bad=[2,5,9,15].includes(n);
  for(let v=0;v<h;v++)for(let u=0;u<w;u++){const e=Math.min(u,v,w-1-u,h-1-v),cu=Math.min(u,w-1-u)+Math.min(v,h-1-v);let c;
   const X0=sd>0?x0+u:-x0-1-u+0,Y0=up>0?y0+v:-y0-1-v,sx=sd>0?u:w-1-u,sy=up>0?v:h-1-v;
   if(e<3)c=(sx<1||sy<1)?I[6]:(sx>=w-1||sy>=h-1)?I[2]:I[e===2?1:4];
   else if(cu<15)c=cu===14?I[1]:(cu===13?I[5]:I[3]);
   else {const gx=(sx-3)%11,gy=(sy-3)%11,cx=(sx-3)/11|0,cy=(sy-3)/11|0;if(gx===10||gy===10)c=S[4];else{const d=(cx+cy+n*2)%9;c=d<2?S[3]:S[2];if(gx===0&&gy===0)c=S[4];}}
   l.set(X0,Y0,c);}
  // 상한 판: 가장자리가 뜯기고 금이 간다
  if(bad){const ex=sd*(x0+(n%2?w:0)),ey=up*(y0+20+n%3*9),d=n%2?-1:1,p=(a,b)=>[ex+sd*d*a,ey+up*b];l.poly([p(-2,-8),p(6,-6),p(4,-1),p(11,2),p(5,6),p(7,11),p(-2,13)],0);const q=[p(11,2),p(19,-3),p(24,4),p(33,1)];for(let k=0;k<3;k++)l.line(...q[k],...q[k+1],I[0]);l.line(...q[1],...p(22,-12),I[0]);}
  for(const m of [14,46]){const len=5+h2(n,m,3)*9;for(let k=0;k<len;k++)l.set(sd*(x0+m),up*(y0+h+k),I[k<2?4:3]);}}
 l.outline();
 for(const sd of [-1,1]){const a=sd>0?0:PI;                                     // 가운데 들보
  l.rect(0,0,0,sd>0?150:-END,sd>0?END:-150,-7,7,(u,v)=>{const y=Math.floor(v+7);return [I[0],I[5],I[4],I[2],I[1],I[1],G[3],G[2],I[1],I[1],I[3],I[3],I[2],I[0]][y];});
  l.rect(0,0,0,sd>0?150:-END,sd>0?END:-150,-1,1,(u,v)=>Math.floor(Math.abs(u))%22<5?I[1]:null);
  for(let i=0;i<=cnt;i++){const x=sd*(173+i*66);block(l,x,0,0,6,11,{t:4,ch:3});}
  for(let i=0;i<cnt;i++){const x=sd*(207+i*66);for(const s of [-1,1])for(const m of [-5,5]){l.rect(x+m,s*18,0,-2,2,-10,10,(u,v)=>I[u<-1?5:u<1?4:2]);l.rect(x+m,s*18,0,-3,3,-11,11,(u,v)=>Math.abs(u)>2||Math.abs(v)>10?I[0]:null);}
   block(l,x,0,0,11,10,{t:4});lamp(l,x,0,2);}}
 for(const [x,y,h] of [[232,-74,26],[-300,-74,22],[330,74,24],[-215,74,18]]){const s=Math.sign(y);for(let k=0;k<h;k++)l.set(x,y+s*k,I[4]);for(let k=0;k<8;k++){l.set(x-1,y+s*k,I[3]);l.set(x+1,y+s*k,I[2]);}lamp(l,x,y+s*h,0);}
 return l;}
function struts(){const l=new Lay(-6);for(let i=0;i<24;i++){if(i%3===0)continue;const a=i/24*TAU;l.rect(0,0,a,36,104,-2.5,2.5,(u,v)=>I[v<-1.2?4:v<1?3:2]);}
 l.outline();for(let y=-88;y<88;y++)for(let x=-88;x<88;x++){const d=Math.hypot(x+.5,y+.5);if(d>79&&d<87)l.set(x+.5,y+.5,d<80||d>86?I[0]:I[d>84?3:2]);}return l.outline();}
function gear(){const l=new Lay(8),r0=99,r1=120,seg=32;
 for(let i=0;i<48;i++){const a=(i+.5)/48*TAU,near=Math.abs(((a/(TAU/8))%1+1)%1-.5)*2;if(near>.72)continue;const len=9+h2(i,3,7)*13,w=2.6,p=(r,d)=>{const c=a+(h2(i,5,1)-.5)*.05;return [Math.cos(c)*r-Math.sin(c)*d,Math.sin(c)*r+Math.cos(c)*d];};l.poly([p(r1-2,-w),p(r1+len,0),p(r1-2,0)],I[lit(Math.sin(a),-Math.cos(a))>0?5:3]);l.poly([p(r1-2,0),p(r1+len,0),p(r1-2,w)],I[lit(-Math.sin(a),Math.cos(a))>0?5:3]);}
 l.outline();
 for(let y=-r1;y<r1;y++)for(let x=-r1;x<r1;x++){const px=x+.5,py=y+.5,d=Math.hypot(px,py);if(d<r0||d>r1)continue;const a=(Math.atan2(py,px)+TAU)%TAU,s=Math.floor(a/TAU*seg),k=lit(Math.cos((s+.5)/seg*TAU),Math.sin((s+.5)/seg*TAU)),f=a/TAU*seg-s;let c;
  if(d<r0+1||d>r1-1)c=I[0];else if(f*TAU/seg*d<1)c=I[1];else if(d>r1-4)c=I[cl(Math.round(4+k*2.3),1,7)];else if(d<r0+4)c=I[cl(Math.round(3-k*2),1,6)];else if(d>r1-5||d<r0+5)c=I[1];else c=I[h2(s,2,9)<.3?2:3];l.set(px,py,c);}
 for(let i=0;i<seg;i++){if(i%4===0||i%4===3)continue;const a=(i+.5)/seg*TAU;lamp(l,Math.cos(a)*109.5,Math.sin(a)*109.5,1);}
 for(let i=0;i<8;i++){const a=i/8*TAU,c=Math.cos(a),s=Math.sin(a);
  if(i%2===0){                                                                   // 큰 기둥: 붉은 열 코일
   const len=i%4===0?172:152;cyl(l,a,116,len-10,8,{seg:9});cyl(l,a,len-12,len,5);if(i%4)cyl(l,a,len,len+20,2,{b:-1});
   l.rect(0,0,a,46,98,-11,11,(u,v)=>{const q=Math.abs(v);if(q>10)return I[0];if(q>7)return I[v<0?5:3];if(q>6)return I[0];const m=Math.floor(u)%5;return m<1?I[0]:G[m===1||m===4?2:q<4?4:3];});
   for(const r of [66,95])block(l,c*r,s*r,a,4,13,{t:4,ch:3});
   block(l,c*110,s*110,a,15,18,{t:5,mark:1,ch:6});}
  else{cyl(l,a,44,104,7,{seg:8});cyl(l,a,62,80,11,{seg:6});l.rect(0,0,a,82,87,-7,7,(u,v)=>G[Math.abs(v)<4?4:3]);cyl(l,a,88,100,9);
   cyl(l,a,120,140,7,{seg:7});cyl(l,a,140,146,4);block(l,c*112,s*112,a,13,14,{t:4,mark:1,ch:5});}}
 return l.outline();}
function hub(){const l=new Lay(40),A=45,b=29;
 for(let y=-52;y<52;y++)for(let x=-52;x<52;x++){const px=x+.5,py=y+.5,a=Math.atan2(py,px),s=Math.round(a/(TAU/8)),fa=s*TAU/8,u=px*Math.cos(fa)+py*Math.sin(fa),v=-px*Math.sin(fa)+py*Math.cos(fa),d=Math.hypot(px,py),k=lit(Math.cos(fa),Math.sin(fa));if(u>A)continue;let c;
  if(u>b){const edge=u*Math.tan(PI/8)-Math.abs(v);c=u>A-2?I[cl(Math.round(5+k*2),2,7)]:edge<.7?I[1]:u<b+1.2?I[0]:I[cl(Math.round(3.6+k*1.6),2,5)];
   if(Math.abs(v)<8&&u>33&&u<40)c=Math.abs(v)>7||u<34||u>39?I[0]:G[u>37?3:4];}
  else if(d>26)c=I[2];
  else if(d>19.5){const q=(a/TAU*12+12)%1,kk=lit(px/d,py/d);c=d>25?I[0]:d<20.5?I[0]:q<.12?I[0]:I[cl(Math.round(3.4+(d>23?kk:-kk)*2),1,6)];}
  else {const z=G===0?0:d;c=z>17.6?R.blood[1]:z>14.6?CORE[1]:z>12.6?CORE[0]:z>9?CORE[2]:z>5.6?CORE[3]:z>3?CORE[4]:CORE[5];}
  l.set(px,py,c);}
 for(let i=0;i<8;i++){const a=(i+.5)/8*TAU;l.set(Math.cos(a)*37,Math.sin(a)*37,I[7]);l.set(Math.cos(a)*37+1,Math.sin(a)*37,I[0]);}
 return l.outline();}
let CORE;
function cone(V,p,d,len,r,col){const b=++V.n,u=nor(B.cross(d,Math.abs(d[2])<.9?[0,0,1]:[1,0,0])),v=B.cross(d,u);for(let i=0;i<=len/.15;i++){const k=i*.15/len,rr=r*(1-k);for(let a=0;a<TAU;a+=.12/Math.max(.4,rr)){const s=Math.floor(a/TAU*4),fa=(s+.5)/4*TAU,n=add(mul(u,Math.cos(fa)),v,Math.sin(fa));V.put(add(add(add(p,d,k*len),u,Math.cos(a)*rr),v,Math.sin(a)*rr),b*10000,V.tone(n,p,.6),col?col(k):0);}}}
function orbits(t){const V=new Vox();
 const ring=(P,r,w,seg,spk,sd,skip)=>{const b=V.band(P,{r,seg,prof:box(5,w),glow:0,bias:.25});
  const at=(a,dr)=>add(mul(P.U,Math.cos(a)*(r+dr)),P.V,Math.sin(a)*(r+dr)),rad=a=>add(mul(P.U,Math.cos(a)),P.V,Math.sin(a));
  const side=(a,k)=>{const T=add(mul(P.U,-Math.sin(a)),P.V,Math.cos(a)),l=Math.hypot(T[0],T[1])||1,q=[-T[1]/l,T[0]/l,.25],o=rad(a);return nor(mul([q[0],q[1],q[2]*k],(q[0]*o[0]+q[1]*o[1]>=0?1:-1)*k));};
  for(let i=0;i<spk;i++){const a=(i+h2(i,sd,1)*.5)/spk*TAU;if(skip.some(q=>Math.abs(((a-q)%TAU+TAU+PI)%TAU-PI)<.07))continue;const d=side(a,i%2?1:-1);cone(V,add(at(a,0),d,3),d,14+h2(i,sd,4)*9,3.6,null);}
  return {at,rad,P,r,side};};
 const node=(o,a,r)=>V.ball(o.at(a,0),r,(n,e)=>e>.74?{t:cl(Math.round(3.6+2.8*dot(n,LIT)),1,7)}:e>.56?{t:0,k:1}:{c:G[e<.2?5:n[0]+n[1]<.1?4:3],k:2},12);
 const gun=(o,a,fl)=>{const p=o.at(a,0),d=o.side(a,1),w=nor([-d[1],d[0],0]);V.rod(add(p,d,-2),add(p,d,10),7.5,2);V.rod(add(p,d,9),add(p,d,14),8,1);for(const s of [-4,4]){V.rod(add(add(p,d,13),w,s),add(add(p,d,27),w,s),2.4,2);V.rod(add(add(p,d,27),w,s),add(add(p,d,30),w,s),3,1);V.ball(add(add(p,d,30),w,s),1.8,()=>({c:G[4]}),4);}
  };
 const jet=(o,a)=>{const p=o.at(a,0),d=o.side(a,1);V.rod(add(p,d,-1),add(p,d,11),6,2);cone(V,add(p,d,10),d,26,4.6,k=>R.blood[k<.3?5:k<.7?4:3]);};
 const P2=outer(t),ga=[...Array(10)].map((_,i)=>t*.14+i*TAU/10);
 const A=plane(.5,.3),C=plane(.4,-.42),gA=[.55,1.75,3.3,4.6,5.6],jA=[2.4],gC=[.2,1.15,2.6,3.9,5.2],jC=[1.9,4.5];
 const nA=[0,1,2,3,4,5,6,7,8].map(i=>i*TAU/9+.15),nC=[0,1,2,3,4,5,6,7,8].map(i=>i*TAU/9+.62);
 const a=ring(A,196,6,26,44,2,[...gA,...jA,...nA]);nA.forEach(q=>node(a,q,7.5));gA.forEach(q=>gun(a,q));jA.forEach(q=>jet(a,q));
 const c=ring(C,236,6,30,50,5,[...gC,...jC,...nC]);nC.forEach(q=>node(c,q,7.5));gC.forEach(q=>gun(c,q));jC.forEach(q=>jet(c,q));
 const o=ring(P2,286,8,34,54,8,ga);ga.forEach(q=>node(o,q,14));
 return V;}
// 결계 벌집: 구면에 부풀린 육각 칸의 변. 앞면을 보는 가운데(코어)는 비우고 가장자리로 갈수록 또렷하다
const pol=(a,r)=>[Math.cos(a)*r,Math.sin(a)*r],bulge=p=>{const d=Math.hypot(...p),m=Math.min(d/72,1);return d<.01?p:[p[0]/d*BR*Math.sin(m*PI/2),p[1]/d*BR*Math.sin(m*PI/2)];};
function hive(put,hub=()=>false){const s=11.5;for(let q=-9;q<=9;q++)for(let r=-9;r<=9;r++){const c=[s*1.732*(q+r/2),s*1.5*r];if(Math.hypot(...c)>87)continue;for(let i=0;i<3;i++){const e=j=>bulge([c[0]+pol(PI/6+j*PI/3,s)[0],c[1]+pol(PI/6+j*PI/3,s)[1]]),a=e(i),b=e(i+1),n=Math.ceil(Math.max(Math.abs(a[0]-b[0]),Math.abs(a[1]-b[1]),1));for(let k=0;k<=n;k++){const x=a[0]+(b[0]-a[0])*k/n,y=a[1]+(b[1]-a[1])*k/n,d=Math.hypot(x,y);if(d<27||d>BR-4)continue;put(x,y,G[hub(x,y)?2:3]);}}}
 for(let k=0;k<=40;k++){const [x,y]=pol(-PI*.88+k/40*.62,BR-8);put(x,y,G[5]);put(x*.985,y*.985,G[4]);}}
const CRACKS=[[[52,-35],[42,-31],[39,-20],[29,-17],[27,-7],[20,-4]],[[44,45],[37,35],[27,33],[25,22],[15,18]],[[-14,-61],[-8,-50],[-15,-42],[-7,-32],[-9,-22]]];
function compose(red,V,cracks=2){CORE=red?[1,3,3,4,5,7].map(i=>R.blood[i]):[0,2,3,4,5,5].map(i=>G[i]);const O=new Uint8Array(N*N),Z=new Float32Array(N*N).fill(-1e9);const swap=red?new Map(G.map((g,i)=>[g,i===5?g:R.blood[i]])):new Map();
 for(const l of [wings(),struts(),gear(),hub()])for(let i=0;i<N*N;i++)if(l.L[i]){O[i]=l.L[i];Z[i]=l.z;}
 const L=V.L,z=V.Z;for(let i=N;i<N*N-N;i++)if(L[i]){const q=Math.max(z[i],...(L[i]===I[0]?[z[i-1],z[i+1],z[i-N],z[i+N]]:[]));if(q>Z[i]){O[i]=L[i];Z[i]=q;}}
 for(let i=0;i<N*N;i++)if(swap.has(O[i]))O[i]=swap.get(O[i]);
 // 결계: 안쪽을 한 단계씩 물들이고 테와 금은 자홍 (피할 것의 색)
 const tint=[0,0,1,1,2,2,3,3,4],inI=new Map(I.map((c,i)=>[c,G[cl(Math.floor(tint[i]*.8),0,3)]])),put=(x,y,c)=>{const i=Math.floor(y+H)*N+Math.floor(x+H);if(Z[i]<=41)O[i]=c;};
 for(let y=-66;y<66;y++)for(let x=-66;x<66;x++){const px=x+.5,py=y+.5,d=Math.hypot(px,py),i=(y+H)*N+x+H;if(d>65||Z[i]>41)continue;if(d>BR){O[i]=G[0];continue;}
  if(Z[i]<40)O[i]=O[i]?inI.get(O[i])??O[i]:G[0];
  if(d>BR-1.6)O[i]=G[lit(px,py)>25?5:4];else if(d>BR-3.4)O[i]=G[3];else if(d>BR-6&&Z[i]<40)O[i]=G[2];}
 hive(put,(x,y)=>Z[Math.floor(y+H)*N+Math.floor(x+H)]>=40);
 const zz=CRACKS.slice(0,cracks);
 for(const p of zz)for(let k=0;k<p.length-1;k++){const n=Math.max(Math.abs(p[k+1][0]-p[k][0]),Math.abs(p[k+1][1]-p[k][1]))*2;for(const [ox,oy,c] of [[-1,0,3],[2,0,3],[0,-1,3],[0,1,3],[0,0,5],[1,0,5]])for(let j=0;j<=n;j++)put(p[k][0]+(p[k+1][0]-p[k][0])*j/n+ox,p[k][1]+(p[k+1][1]-p[k][1])*j/n+oy,G[c]);}
 for(const p of zz)for(let k=0;k<p.length-1;k++){const n=60;for(const ox of [0,1])for(let j=0;j<=n;j++)put(p[k][0]+(p[k+1][0]-p[k][0])*j/n+ox,p[k][1]+(p[k+1][1]-p[k][1])*j/n,G[5]);}
 return O;}
function save(file,L,k,x0=0,y0=80,w=N,h=640){const o=new Uint8Array(w*k*h*k*4);for(let y=0;y<h*k;y++)for(let x=0;x<w*k;x++){const c=L[(y0+(y/k|0))*N+x0+(x/k|0)];o.set([...(c?X.RGB[c]:[10,13,26]),255],(y*w*k+x)*4);}X.png(OUT+file,w*k,h*k,o);}
module.exports={N,H,BR,cone,CRACKS,Lay,lamp,cyl,block,wings,struts,gear,hub,orbits,compose,hive,pol,lit,setCore:c=>{CORE=c;}};
if(require.main===module){const V=orbits(7);V.L=V.done();const L=compose(0,V);save('satellite-orbit-gem.png',L,2);save('satellite-orbit-zoom.png',L,4,280,280,240,240);}
