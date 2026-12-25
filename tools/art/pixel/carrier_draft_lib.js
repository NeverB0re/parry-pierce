// 모함 외형 시안. 실행: node tools/art/pixel/carrier_draft.js  →  design/pixel/carrier-draft-*.png
// 좌표는 도트. x=0 선체 가운데, y=0 격납고 층 천장. 뱃머리는 오른쪽. 게임 기본 줌에서 보이는 폭은 784도트
const X=require('./pix.js'),F=require('./fx.js'),{cl,h2,bez}=X,I=X.R.iron,S=X.R.steel,E=X.R.blood,V=X.R.violet,A=X.R.amber,B=X.R.ember,N=X.R.bone;
const cv=new X.Canvas(960,470,480,232,1),W=cv.W,H=cv.H,OUT=__dirname+'/../../../design/pixel/',SD=[-1,1];
const put=(L,x,y,c)=>{x=Math.floor(x)+cv.CX;y=Math.floor(y)+cv.CY;if(c&&x>=0&&y>=0&&x<W&&y<H)L[y*W+x]=c;};
// 판 한 장: t = 단계 또는 (x,y)=>단계(음수면 팔레트 번호), 외곽선 1도트, 위·왼쪽 모서리만 밝게, rim = 아래에서 받는 행성 빛
function poly(L,pts,t,o={}){const r=o.r||I,xs=pts.map(p=>p[0]),ys=pts.map(p=>p[1]),x0=Math.max(-cv.CX,Math.floor(Math.min(...xs))-1),x1=Math.min(W-cv.CX,Math.ceil(Math.max(...xs))+1),y0=Math.max(-cv.CY,Math.floor(Math.min(...ys))-1),y1=Math.min(H-cv.CY,Math.ceil(Math.max(...ys))+1),w=x1-x0+1,M=new Uint8Array(w*(y1-y0+1));
 for(let y=y0;y<=y1;y++){const c=[];for(let i=0,j=pts.length-1;i<pts.length;j=i++){const a=pts[i],b=pts[j],Y=y+.5;if((a[1]>Y)!==(b[1]>Y))c.push((b[0]-a[0])*(Y-a[1])/(b[1]-a[1])+a[0]);}c.sort((a,b)=>a-b);for(let k=0;k+1<c.length;k+=2)for(let x=Math.max(x0,Math.ceil(c[k]-.5+1e-6));x<=x1&&x+.5<c[k+1]-1e-6;x++)M[(y-y0)*w+x-x0]=1;}
 const m=(x,y)=>x>=x0&&x<=x1&&y>=y0&&y<=y1&&M[(y-y0)*w+x-x0];
 for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){if(!m(x,y))continue;if(o.out!==0&&(!m(x-1,y)||!m(x+1,y)||!m(x,y-1)||!m(x,y+1))){put(L,x,y,r[0]);continue;}
  const f=typeof t==='function'?t(x,y):t;if(f===null)continue;if(f<0){put(L,x,y,-f);continue;}if(o.rim&&!m(x,y+2)){put(L,x,y,S[o.rim]);continue;}let k=f;if(o.hi!==0){if(!m(x,y-2))k+=o.hi||2;else if(!m(x-2,y))k+=1;else if(!m(x+2,y)||!m(x,y+2))k-=1;}put(L,x,y,r[cl(Math.round(k),0,r.length-1)]);}}
const box=(L,x0,y0,x1,y1,t,o)=>poly(L,[[x0,y0],[x1,y0],[x1,y1],[x0,y1]],t,o);
const cut=(x0,y0,x1,y1,c)=>[[x0+c,y0],[x1-c,y0],[x1,y0+c],[x1,y1-c],[x1-c,y1],[x0+c,y1],[x0,y1-c],[x0,y0+c]];
const mir=(pts,s)=>pts.map(([x,y])=>[x*s,y]);
const hl=(L,x0,x1,y,c)=>{for(let x=x0;x<=x1;x++)put(L,x,y,c);},vl=(L,x,y0,y1,c)=>{for(let y=y0;y<=y1;y++)put(L,x,y,c);};
const stud=(L,x,y,k=6)=>{put(L,x,y,I[k]);put(L,x+1,y+1,I[0]);};
const lamp=(L,x,y,q=E)=>{for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++)put(L,x+i,y+j,I[0]);for(let j=-1;j<=1;j++)for(let i=-1;i<=1;i++)put(L,x+i,y+j,q[j<0?5:4]);};
const cylT=(u,b=3)=>b+(u<-.86?-1:u<-.6?1:u<-.25?2:u<.1?1:u<.5?0:-1);
const ball=(L,c,r,b=3)=>{for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++){const d=Math.hypot(x+.5,y+.5);if(d>r)continue;const v=(-.55*x-.8*y)/r;put(L,c[0]+x,c[1]+y,d>r-1?I[0]:I[cl(b+(v>.62?2:v>.2?1:v>-.35?0:-1),0,8)]);}};
const turn=(c,a,q)=>q.map(([u,v])=>[c[0]+u*Math.cos(a)+v*Math.sin(a),c[1]-u*Math.sin(a)+v*Math.cos(a)]);
const barrel=(L,c,a,u0,v0,v1,w0,w1,b,o={})=>poly(L,turn(c,a,[[u0-w0,v0],[u0+w0,v0],[u0+w1,v1],[u0-w1,v1]]),(x,y)=>{const i=x+.5-c[0],j=y+.5-c[1],u=i*Math.cos(a)-j*Math.sin(a)-u0,v=i*Math.sin(a)+j*Math.cos(a),w=w0+(w1-w0)*(v-v0)/(v1-v0);return cylT(u/w,b);},{hi:0,...o});
// 외판: 가로 줄(rows)과 세로 이음매로 나눈 장갑. 줄마다 밝기 bs
const plates=(sw,rows,bs,seed=1)=>(x,y)=>{let r=0;while(r<rows.length&&y>=rows[r])r++;const b=bs[r];if(r&&y===rows[r-1])return 0;if(r&&y===rows[r-1]+1)return b+2;const q=x+4000+r*sw*.37,k=Math.floor(q/sw),m=Math.floor(q-k*sw);if(m<1)return Math.max(0,b-2);if(m<2)return b+1;const v=h2(k,r,seed);return b+(v>.84?1:v<.13?-1:0);};
const windows=(L,x0,n,y,seed)=>{for(let i=0;i<n;i++){const v=h2(i,seed,8);if(v<.18)continue;const c=v>.72?S[6]:v>.4?S[5]:S[4];put(L,x0+i*4,y,c);put(L,x0+i*4+1,y,c);put(L,x0+i*4,y+1,S[3]);put(L,x0+i*4+1,y+1,S[3]);}};
// 편대기: 0 = 아래를 봄. 대장기 셋과 부하기 셋은 역할이 윤곽으로 보인다
const sym=(L,c,a,q,t,o)=>{for(const s of SD)poly(L,turn(c,a,mir(q,s)),s<0?t+1:t,o);};
const dotAt=(L,c,a,u,v,q,n=1)=>{const p=turn(c,a,[[u,v]])[0];for(let j=-n;j<=n;j++)for(let i=-n;i<=n;i++)put(L,p[0]+i,p[1]+j,q);};
const engine=(L,c,a,u,v,w,l)=>{poly(L,turn(c,a,[[u-w,v],[u+w,v],[u+w*.4,v-l*.7],[u,v-l],[u-w*.4,v-l*.7]]),-E[4],{hi:0,r:E});poly(L,turn(c,a,[[u-w*.45,v],[u+w*.45,v],[u,v-l*.55]]),-E[6],{hi:0,out:0});};
const lead={
 gun(L,c,a){for(const s of SD)engine(L,c,a,s*6,-17,3.2,12);sym(L,c,a,[[4,-12],[24,-15],[26,-3],[4,5]],3);for(const s of SD){barrel(L,c,a,s*22,8,27,2.8,2.8,5);barrel(L,c,a,s*22,23,29,3.8,3.8,4);barrel(L,c,a,s*22,-19,10,6,6,4);dotAt(L,c,a,s*22,-6,A[3]);}
  poly(L,turn(c,a,[[-9,-18],[9,-18],[12,-6],[10,12],[5,20],[-5,20],[-10,12],[-12,-6]]),(x,y)=>5);poly(L,turn(c,a,[[-5,-12],[5,-12],[6,2],[0,9],[-6,2]]),3);dotAt(L,c,a,0,11,I[0],3);dotAt(L,c,a,0,11,A[4],2);dotAt(L,c,a,-1,10,A[5],0);},
 rush(L,c,a){engine(L,c,a,0,-20,5,18);for(const s of SD)engine(L,c,a,s*10,-16,2.8,10);sym(L,c,a,[[5,4],[27,-22],[30,-14],[24,2],[6,14]],3);sym(L,c,a,[[27,-22],[30,-14],[24,3],[22,2],[26,-13]],2,{r:X.R.blood,hi:0});
  poly(L,turn(c,a,[[-11,-18],[11,-18],[10,2],[5,20],[-5,20],[-10,2]]),4);poly(L,turn(c,a,[[-5,10],[5,10],[3.4,24],[0,40],[-3.4,24]]),(x,y)=>6);poly(L,turn(c,a,[[-4.5,-14],[4.5,-14],[4,2],[-4,2]]),2);dotAt(L,c,a,0,-1,I[0],3);dotAt(L,c,a,0,-1,E[4],2);dotAt(L,c,a,-1,-2,E[6],0);},
 veil(L,c,a){for(const s of SD)engine(L,c,a,s*5,-14,3,10);const q=[];for(let i=0;i<=12;i++){const t=-.35+i/12*1.75;q.push([Math.sin(t)*30,16-Math.cos(t)*30]);}for(let i=12;i>=0;i--){const t=-.35+i/12*1.75;q.push([Math.sin(t)*23,18-Math.cos(t)*23]);}
  sym(L,c,a,q.map(([u,v])=>[Math.max(0,u),v]),4);for(const s of SD){poly(L,turn(c,a,cut(s*28-5,6,s*28+5,20,3)),5);dotAt(L,c,a,s*28,13,V[4],1);dotAt(L,c,a,s*19,-7,V[4],1);}
  poly(L,turn(c,a,[[-8,-14],[8,-14],[11,0],[6,15],[-6,15],[-11,0]]),5);poly(L,turn(c,a,[[-5,-8],[5,-8],[6,1],[0,8],[-6,1]]),2);dotAt(L,c,a,0,1,I[0],3);dotAt(L,c,a,0,1,V[4],2);dotAt(L,c,a,-1,0,V[5],0);}};
const wing={
 gun(L,c,a){engine(L,c,a,0,-10,2.8,8);sym(L,c,a,[[2,-8],[13,-9],[14,-2],[3,4]],3);for(const s of SD)barrel(L,c,a,s*12,-8,11,2.4,2.4,4);poly(L,turn(c,a,[[-5,-11],[5,-11],[5,6],[0,12],[-5,6]]),5);dotAt(L,c,a,0,2,A[4],1);},
 rush(L,c,a){engine(L,c,a,0,-10,3,10);sym(L,c,a,[[3,3],[14,-12],[16,-7],[4,9]],3);poly(L,turn(c,a,[[-5,-11],[5,-11],[4,6],[0,19],[-4,6]]),5);dotAt(L,c,a,0,-2,E[4],1);},
 veil(L,c,a){engine(L,c,a,0,-9,2.8,8);sym(L,c,a,[[3,-7],[11,-9],[16,0],[13,9],[11,1],[4,1]],4);poly(L,turn(c,a,[[-5,-10],[5,-10],[6,0],[0,9],[-6,0]]),5);dotAt(L,c,a,0,-1,V[4],1);}};
// 주포: 회전 받침 + 3연장. a=0 이 아래
function cannon(L,c,a,len=82){for(const u of [-13,13,0]){barrel(L,c,a,u,14,len,5.4,4.6,3);for(const v of [34,56])barrel(L,c,a,u,v,v+5,6.4,6.4,2);barrel(L,c,a,u,len-3,len+9,6.4,6.4,4);barrel(L,c,a,u,len+1,len+4,6.4,6.4,1);}
 poly(L,turn(c,a,[[-24,2],[24,2],[25,18],[19,30],[-19,30],[-25,18]]),4,{rim:4});for(const u of [-13,0,13])poly(L,turn(c,a,[[u-4,9],[u+4,9],[u+4,24],[u-4,24]]),2,{hi:0});ball(L,c,21,3);ball(L,c,11,4);lamp(L,c[0],c[1],E);}
const sec=(L,x,y,a,k=1)=>{for(const u of [-3.4*k,3.4*k])barrel(L,[x,y],Math.PI-a,u,4,23*k,2.2*k,2*k,4);poly(L,[[x-11*k,y],[x-9*k,y-8*k],[x-3*k,y-12*k],[x+5*k,y-12*k],[x+10*k,y-7*k],[x+11*k,y]],4);};  // 갑판 부포
const flak=(L,x,y,a)=>{for(const u of [-2,2])barrel(L,[x,y+2],a,u,2,15,1.6,1.6,4);poly(L,[[x-7,y-1],[x+7,y-1],[x+5,y+5],[x-5,y+5]],3);};
// 격납고: 테두리 안으로 들어간 어두운 방, 반쯤 말려 올라간 셔터, 매달린 기체
function bay(L,x,y,w,h,q,k,open=.6){poly(L,cut(x-w-6,y-6,x+w+6,y+h+6,7),5,{hi:2});box(L,x-w,y,x+w,y+h,0,{hi:0});
 for(let n=1;n<4;n++){const d=n*5;hl(L,x-w+d*1.3,x+w-d*1.3-1,y+h-2-d*.75,I[n>1?2:3]);vl(L,x-w+d*1.3,y+2,y+h-2-d*.75,I[2]);vl(L,x+w-d*1.3-1,y+2,y+h-2-d*.75,I[2]);}
 for(let j=1;j<4;j++)for(let i=-w+3+j*3;i<w-3-j*3;i++)put(L,x+i,y+h-1-j,q[j>2?1:2]);
 const top=y+Math.floor(h*(1-open));for(const u of [-.5,.5]){const c=[Math.round(x+u*w),top+Math.floor((y+h-top)*.42)];vl(L,c[0],y+2,c[1]-6,I[4]);wing[k](L,c,0);}
 for(let j=y+1;j<top;j+=6)box(L,x-w,j-1,x+w,Math.min(top+1,j+6),3,{hi:2});hl(L,x-w+1,x+w-2,top+1,q[3]);
 for(const s of SD)lamp(L,x+s*(w+3)-(s<0?0:1),y+h*.5,q);}
const nozzle=(L,x,y,r,l)=>{const h=r;for(let i=0;i<l;i++){const u=i/l,w=h*.8*Math.pow(1-u,.6);for(let j=-w;j<=w;j++){const v=Math.abs(j)/w;if(v>.86&&((i+Math.floor(j))&1))continue;put(L,x-r*.7-i,y+j,E[v>.8||u>.8?3:v>.5||u>.55?4:v>.25||u>.3?5:6]);}}
 poly(L,[[x-r*.8,y-r],[x+r*.5,y-r*.7],[x+r*.5,y+r*.7],[x-r*.8,y+r]],(px,py)=>cylT((py-y)/r,3),{hi:0});poly(L,[[x+r*.4,y-r*.62],[x+r*1.4,y-r*.62],[x+r*1.4,y+r*.62],[x+r*.4,y+r*.62]],(px,py)=>cylT((py-y)/r/.62,2),{hi:0});};
const D={};
module.exports={D,cv,X,F,put,poly,box,cut,mir,hl,vl,stud,lamp,cylT,ball,turn,barrel,plates,windows,lead,wing,cannon,sec,flak,bay,nozzle,SD,I,S,E,V,A,B,N,OUT,W,H};
// 배경: 게임과 같은 짙은 남색 우주 + 행성 가장자리
const bgT=[[5,6,13],[7,9,18],[9,12,24],[11,15,31]];
function shot(L,k=2,x0=0,y0=0,w=W,h=H){const o=new Uint8Array(w*k*h*k*4);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const a=x+x0,b=y+y0,c=L[b*W+a];let r=c?X.RGB[c]:bgT[cl(Math.floor((b/H)*4+((a+b)&1?.06:-.06)),0,3)];
  if(!c){const pr=b-Math.floor(H-34+((a-W/2)/W)**2*62);if(pr>=0)r=pr<2?[88,132,176]:pr<8?[34,56,96]:[12,20,40];else if(h2(a,b,77)>.9988)r=[120,132,160];}
  for(let j=0;j<k;j++)for(let i=0;i<k;i++)o.set([r[0],r[1],r[2],255],((y*k+j)*w*k+x*k+i)*4);}return o;}
module.exports.shot=shot;
// 편대기만 크게: 대장기 셋과 부하기, 옆에 내 기체로 크기 비교
D.units=L=>{['gun','rush','veil'].forEach((k,i)=>{const x=-150+i*78;lead[k](L,[x,-22],0);wing[k](L,[x-20,38],0);wing[k](L,[x+20,38],0);});F.ship(cv,L,[cv.CX+70,cv.CY-4],0);};
