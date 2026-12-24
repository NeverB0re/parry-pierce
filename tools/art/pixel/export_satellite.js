// 결계 위성 그림판: art/pixel/satellite.png + scripts/satellite_dots.gd
// 실행: node tools/art/pixel/export_satellite.js
// 몸통·날개·결계는 satellite_orbit.js(승인된 자홍 시안)의 층을 그대로 쓴다. 궤도 띠는 여기 없다: scripts/satellite_band.gdshader 가 입체로 계산해 도트로 찍는다.
// 띠에 붙는 가시·포탑·추진기는 화면에서 늘 띠와 수직이라 길이가 변하지 않으므로 방향 48장으로 굽는다.
process.env.SAT_N=128;const B=require('./satellite_bands.js'),bid=require.resolve('./satellite_bands.js');delete require.cache[bid];
process.env.SAT_BODY=1500;const O=require('./satellite_orbit.js'),X=require('./pix.js'),fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'../../..'),{R,cl,h2}=X,{N,H,BR,Lay,pol,lit}=O,I=R.iron,G=R.gem,W=R.cyan[5],PI=Math.PI,TAU=PI*2,DIRS=48;
const sprites=[],one={},seq={};
function trim(L,n,id){const c=n/2;let x0=n,y0=n,x1=-1,y1=-1;for(let y=0;y<n;y++)for(let x=0;x<n;x++)if(L[y*n+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림: '+id);if(x0<2||y0<2||x1>n-3||y1>n-3)throw new Error('판을 벗어남: '+id);
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)d.set(L.subarray((y0+y)*n+x0,(y0+y)*n+x0+w),y*w);const s={id,w,h,d,ox:x0-c,oy:y0-c};sprites.push(s);return s;}
const fixed=(id,L)=>one[id]=trim(L,N,id),lay=f=>{const l=new Lay(0);f(l);return l.L;},steps=(id,n,f)=>seq[id]=[...Array(n)].map((_,k)=>trim(lay(l=>f(l,k)),N,id+k));
const each=(r,f)=>{for(let y=-r;y<r;y++)for(let x=-r;x<r;x++)f(x+.5,y+.5,Math.hypot(x+.5,y+.5));};
O.setCore([0,2,3,4,5,5].map(i=>G[i]));

// ---- 날개와 몸통 ----
fixed('wings',O.wings(8,new Lay(0)).L);
const st=O.struts(),ge=O.gear(),hu=O.hub(),body=new Uint8Array(N*N),top=new Uint8Array(N*N);
for(const l of [st,ge,hu])for(let i=0;i<N*N;i++)if(l.L[i]){body[i]=l.L[i];top[i]=l===hu?1:0;}
fixed('body',body);
// 네 기둥의 코일: 안쪽으로 흐르는 빛 다섯 장 (블록에 가린 곳은 뺀다)
const coil=k=>lay(l=>{for(let i=0;i<4;i++)l.rect(0,0,i*PI/2,46,98,-11,11,(u,v)=>{const q=Math.abs(v),m=(Math.floor(u)+k)%5;return q>6?null:m<1?I[0]:G[m===1||m===4?2:q<4?4:3];});}),c0=coil(0);
seq.coil=[0,1,2,3,4].map(k=>trim(coil(k).map((c,i)=>c&&c0[i]===body[i]?c:0),N,'coil'+k));
fixed('coil_off',c0.map((c,i)=>c&&c===body[i]?(c===I[0]?c:G[c===G[4]?1:0]):0));
fixed('lamp',lay(l=>{for(let j=-1;j<=1;j++)for(let i=-1;i<=1;i++)l.set(i,j,G[5]);}));
// ---- 코어 ---- (닫힘 = 자홍, 열림 = 속이 하얗게 달아오른다)
const eye=(l,c,k)=>each(20,(x,y,d)=>{if(d>17.6)return;l.set(x,y,d>17.6-1.4?c[0]:d>14.2+k*.4?c[1]:d>12.6+k*.4?c[0]:d>8.4+k*.8?c[2]:d>5+k*.8?c[3]:d>2.4+k*.7?c[4]:c[5]);});
steps('core',4,(l,k)=>eye(l,[G[0],G[2],G[3],G[4],G[5],G[5]],k));
steps('core_open',4,(l,k)=>eye(l,[G[1],G[3],G[4],G[5],W,W],k));
fixed('core_hit',lay(l=>eye(l,[G[2],G[5],W,W,W,W],1)));
fixed('core_dead',lay(l=>each(20,(x,y,d)=>{if(d>17.6)return;const a=Math.atan2(y,x),q=Math.abs(Math.sin(a*2.5+Math.sin(d*.5)*.5));l.set(x,y,d>16?I[0]:q<.16&&d<15?G[1]:d>12.6?I[1]:I[lit(x,y)>4?3:2]);})));
// ---- 결계 ----
const tint=[0,0,1,1,2,2,3,3,4],inI=new Map(I.map((c,i)=>[c,G[cl(Math.floor(tint[i]*.8),0,3)]])),at=(x,y)=>Math.floor(y+H)*N+Math.floor(x+H);
const rim=(l,a,b,c)=>each(66,(x,y,d)=>{if(d>65)return;const k=at(x,y);if(d>BR)l.set(x,y,G[0]);else if(d>BR-1.6)l.set(x,y,G[lit(x,y)>25?a:b]);else if(d>BR-3.4)l.set(x,y,c);else if(d>BR-6&&!top[k])l.set(x,y,G[2]);});
fixed('ward',lay(l=>{each(66,(x,y,d)=>{const k=at(x,y);if(d>BR||top[k])return;const b=body[k];if(b&&!inI.has(b))return;l.set(x,y,b?inI.get(b):G[0]);});rim(l,5,4,G[3]);O.hive((x,y,c)=>l.set(x,y,c),(x,y)=>top[at(x,y)]);}));
// 벌집을 비스듬히 훑고 지나가는 빛
const hiveOnly=(()=>{const l=new Lay(0);const real=[];O.hive((x,y,c)=>{if(c===G[3])real.push([x,y]);});for(const [x,y] of real)l.set(x,y,1);const q=[];each(66,(x,y)=>{if(l.get(x,y))q.push([x,y]);});return q;})();
steps('sheen',10,(l,k)=>{const c=-66+k*14.6;for(const [x,y] of hiveOnly){const u=Math.abs(x*.6+y*.8-c);if(u<11)l.set(x,y,G[u<4?4:3]);}});
// 부딪힌 쪽이 번쩍 (방향 16 × 세기 2)
for(const [id,r0] of [['hit',46],['hit_dim',30]])seq[id]=[...Array(16)].map((_,i)=>{const [hx,hy]=pol(i/16*TAU,BR);return trim(lay(l=>{for(const [x,y] of hiveOnly){const u=Math.hypot(x-hx,y-hy);if(u<r0)l.set(x,y,G[u<r0*.6?5:4]);}each(68,(x,y,d)=>{const u=Math.hypot(x-hx,y-hy);if(u<r0&&d<BR+2&&d>BR-(u<r0*.6?4:2))l.set(x,y,d>BR+1?G[2]:u<r0*.55&&id==='hit'?W:G[5]);});}),N,id+i);});
for(let q=0;q<O.CRACKS.length;q++)fixed('crack'+q,lay(l=>{for(const [ox,oy,c] of [[-1,0,3],[2,0,3],[0,-1,3],[0,1,3],[0,0,5],[1,0,5]]){const p=O.CRACKS[q];for(let k=0;k<p.length-1;k++)for(let j=0;j<=60;j++)l.set(p[k][0]+(p[k+1][0]-p[k][0])*j/60+ox,p[k][1]+(p[k+1][1]-p[k][1])*j/60+oy,G[c]);}}));
// 여섯 조각으로 갈라져 벌어진다 (닫힐 때는 거꾸로)
steps('burst',7,(l,k)=>{const e=k/6,hv=new Lay(0);O.hive((x,y)=>hv.set(x,y,1));for(let i=0;i<6;i++){const a=(i+.5)*TAU/6,[cx,cy]=pol(a,3+e*44);each(120,(x,y)=>{const px=x-cx,py=y-cy,d=Math.hypot(px,py),q=Math.abs(((Math.atan2(py,px)-a+PI*3)%TAU)-PI),half=.5-e*.26,jag=20+e*32+h2(Math.floor((Math.atan2(py,px)+PI)*9),i,2)*9;
  if(q>half||d>BR||d<jag)return;const ed=(half-q)*d<1.2||d-jag<1.2;l.set(x,y,d>BR-1.6?G[5]:d>BR-3.4?G[4]:ed?G[3]:hv.get(px,py)?G[3]:G[e>.6?1:2]);});}l.outline(G[0]);});
fixed('warn',lay(l=>each(68,(x,y,d)=>{const q=((Math.atan2(y,x)/TAU*24)%1+1)%1;if(q<.62&&Math.abs(d-BR+1)<1.5)l.set(x,y,G[5]);else if(q<.7&&Math.abs(d-BR+1)<2.6)l.set(x,y,G[1]);})));
steps('seal',2,(l,k)=>each(74,(x,y,d)=>{const q=d-BR;if(q<-3||q>5)return;l.set(x,y,q>4||q<-2?G[1]:q>3||q<-1?G[3]:k?W:G[5]);}));
// ---- 띠에 붙는 것 (작은 입체 판) ----
const small=(id,z,f)=>trim((()=>{const V=new B.Vox();f(V,[0,0,z]);return V.done();})(),128,id),add=B.add,mul=B.mul,nor=B.nor;
const spin=(id,f)=>{for(const [s,z] of [['',100],['_far',-100]])seq[id+s]=[...Array(DIRS)].map((_,i)=>{const a=i/DIRS*TAU;return small(id+i,z,(V,p)=>f(V,p,nor([Math.cos(a),Math.sin(a),.25])));});};
spin('spike0',(V,p,d)=>O.cone(V,p,d,15,3.6,null));spin('spike1',(V,p,d)=>O.cone(V,p,d,21,3.6,null));
spin('gun',(V,p,d)=>{const w=nor([-d[1],d[0],0]);V.rod(add(p,d,-2),add(p,d,10),7.5,2);V.rod(add(p,d,9),add(p,d,14),8,1);for(const s of [-4,4]){V.rod(add(add(p,d,13),w,s),add(add(p,d,27),w,s),2.4,2);V.rod(add(add(p,d,27),w,s),add(add(p,d,30),w,s),3,1);V.ball(add(add(p,d,30),w,s),1.8,()=>({c:G[4]}),4);}});
for(const [id,len,r] of [['jet0',22,5.4],['jet1',17,4.8]])spin(id,(V,p,d)=>{V.rod(add(p,d,-2),add(p,d,14),5.5,2);V.rod(add(p,d,13),add(p,d,19),7.5,1);O.cone(V,add(p,d,18.5),d,len,r,k=>R.blood[k<.3?5:k<.7?4:3]);});
// 등: 발광 네 단계 (곧 쏜다)
const eyeC=[[3,3,4],[3,4,5],[4,5,5],[5,5,W]].map(q=>q.map(c=>c===W?W:G[c]));
for(const [id,r] of [['node',14],['bulb',7.5]])for(const [s,z] of [['',100],['_far',-100]])seq[id+s]=eyeC.slice(0,id==='bulb'?1:4).map((c,g)=>small(id+g,z,(V,p)=>V.ball(p,r,(n,e)=>e>.74-g*.02?{t:cl(Math.round((z<0?2.6:3.6)+2.8*B.dot(n,B.LIT)),1,7)}:e>.6+g*.03?{t:0,k:1}:{c:z<0&&!g?G[e<.2?4:n[0]+n[1]<.1?3:2]:e<.2+g*.09?c[2]:n[0]+n[1]<.1?c[1]:c[0],k:2},12)));
const spikes=(n,sd,skip)=>[...Array(n)].map((_,i)=>[(i+h2(i,sd,1)*.5)/n*TAU,i%2?1:-1,h2(i,sd,4)<.5?0:1]).filter(([a])=>!skip.some(q=>Math.abs(((a-q)%TAU+TAU+PI)%TAU-PI)<.07));
const nine=o=>[...Array(9)].map((_,i)=>i*TAU/9+o),ten=[...Array(10)].map((_,i)=>i*TAU/10),gA=[.55,1.75,3.3,4.6,5.6],jA=[2.4],gC=[.2,1.15,2.6,3.9,5.2],jC=[1.9,4.5],nA=nine(.15),nC=nine(.62);
const RINGS=[{r:196,w:6,seg:26,spikes:spikes(44,2,[...gA,...jA,...nA]),guns:gA,jets:jA,bulbs:nA},{r:236,w:6,seg:30,spikes:spikes(50,5,[...gC,...jC,...nC]),guns:gC,jets:jC,bulbs:nC},{r:286,w:8,seg:34,spikes:spikes(54,8,ten),guns:[],jets:[],bulbs:[]}];

// ---- 그림판 ----
const AW=2048,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1;if(AH>4096)throw new Error('그림판이 너무 크다 '+AH);
const px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
X.png(ROOT+'/art/pixel/satellite.png',AW,AH,px);
const rec=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`,nums=a=>'['+a.map(v=>+v.toFixed(4)).join(', ')+']';
fs.writeFileSync(ROOT+'/scripts/satellite_dots.gd',`# 자동 생성: node tools/art/pixel/export_satellite.js — 손으로 고치지 않는다
extends RefCounted
## 결계 위성 부위 도트: [그림판 x, y, 폭, 높이, 코어 가운데에서의 왼쪽 위 x, y] (단위 = 기준 도트)

const SHEET := preload("res://art/pixel/satellite.png")
const ONE := {
${Object.entries(one).map(([k,s])=>`\t"${k}": ${rec(s)},\n`).join('')}}
## 단계·방향별 그림 (방향은 오른쪽부터 시계 방향으로 ${DIRS}장)
const SEQ := {
${Object.entries(seq).map(([k,q])=>`\t"${k}": [${q.map(rec).join(', ')}],\n`).join('')}}
## 궤도 띠 셋: 반지름, 반폭, 마디 수, 붙은 것들의 각 (가시 = [각, 띠의 어느 쪽, 길이 종류])
const RINGS := [
${RINGS.map(r=>`\t{"r": ${r.r}.0, "w": ${r.w}.0, "seg": ${r.seg}.0, "spikes": [${r.spikes.map(nums).join(', ')}],\n\t\t"guns": ${nums(r.guns)}, "jets": ${nums(r.jets)}, "bulbs": ${nums(r.bulbs)}},\n`).join('')}]
`);
console.log(sprites.length+'장',AW+'x'+AH);
