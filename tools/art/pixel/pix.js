// 도트 그리기 도구. 규격: docs/ART_PIXEL.md (1도트 = 1칸 = 게임 1/0.27 유닛, 공용 팔레트만 사용)
// 도트 그리기 엔진: 모든 그림을 한 격자(1칸 = 게임 1/0.27 유닛) 위에서 팔레트 번호로 칠한다.
const fs=require('fs'), zlib=require('zlib');
const RAMPS={
 steel:['#06080d','#0d131b','#161f2b','#22303f','#33475a','#4d667a','#7d949e','#b9c6c3'],
 brass:['#140d0d','#2a1c18','#4a3425','#73553a','#a07f55','#cbb182','#f1e4bd'],
 ember:['#0d0609','#1c0b10','#311319','#4b1d22','#6e2c2b','#9a4637','#c9704a','#f0b07a'], // 강철이 심장 불빛을 받은 색 (steel 과 같은 단계)
 cloth:['#0b060b','#170b13','#25101b','#381824','#4f2430','#6b373b'],
 blood:['#1c0308','#430811','#7d101b','#b91f27','#e6472f','#ff8d47','#ffd37c','#fff7e0'],
 violet:['#10051c','#270c42','#481975','#7634ad','#aa64da','#dba9f6','#fcf0ff'],
 amber:['#2a1005','#5c280a','#9f4f0f','#dc8220','#ffb93d','#ffe38d','#fffce4'],
 iron:['#0b0c10','#14161c','#1c1f27','#272a34','#363b47','#4d5663','#717a87','#a0a9b2','#d5dade'], // 보스 갑옷: 무채색에 가까운 먹색
 bone:['#17120f','#372c24','#645646','#9b8a6e','#d3c9b1','#f3ecd8'],                         // 뿔·가시·테두리
 shade:['#0b090e','#130f17','#1d1722','#2a1f2d','#3a2937'],                                  // 망토
 gem:['#2a0419','#560a35','#8b0f50','#c02677','#ed65a7','#ffb3d6'],                          // 방패 보석
 cyan:['#08202e','#0f4b60','#1a8b9f','#41cfd9','#a4f4ef','#ffffff'],
};
const PAL=['none'], R={};
for(const k in RAMPS){R[k]=RAMPS[k].map(c=>{PAL.push(c);return PAL.length-1;});}
const DARK=PAL.map((_,i)=>i); for(const k in R) R[k].forEach((c,i)=>{DARK[c]=R[k][Math.max(0,i-1)];});
const K=0.27;
class Canvas{ constructor(W,H,CX,CY,k=K){Object.assign(this,{W,H,CX,CY,k});}
 layer(){return new Uint8Array(this.W*this.H);} 
 dot(p){return [p[0]*this.k+this.CX,p[1]*this.k+this.CY];} }
// ---- 길 ----
const lerp=(a,b,t)=>a+(b-a)*t, cl=(v,a,b)=>v<a?a:v>b?b:v;
function P(s,tf){const t=s.match(/[MLQCZ]|-?\d*\.?\d+/g);let i=0,c=null,cur=[0,0],out=[];const n=()=>parseFloat(t[i++]);
 while(i<t.length){ if(/[MLQCZ]/.test(t[i]))c=t[i++]; if(c==='Z')break;
  if(c==='M'||c==='L'){cur=[n(),n()];out.push(cur);}
  else if(c==='Q'){const a=cur,b=[n(),n()],d=[n(),n()];for(let k=1;k<=10;k++){const u=k/10,w=1-u;out.push([w*w*a[0]+2*w*u*b[0]+u*u*d[0],w*w*a[1]+2*w*u*b[1]+u*u*d[1]]);}cur=d;}
  else if(c==='C'){const a=cur,b=[n(),n()],e=[n(),n()],d=[n(),n()];for(let k=1;k<=16;k++){const u=k/16,w=1-u;out.push([0,1].map(j=>w*w*w*a[j]+3*w*w*u*b[j]+3*w*u*u*e[j]+u*u*u*d[j]));}cur=d;}
 } return tf?out.map(tf):out;}
const mir=pts=>pts.map(([x,y])=>[-x,y]).reverse();
const both=s=>{const a=P(s);return a.concat(mir(a));};       // 가운데에서 시작해 가운데로 끝나는 오른쪽 절반
const frame=(a,b,side=1)=>{const dx=b[0]-a[0],dy=b[1]-a[1],L=Math.hypot(dx,dy),d=[dx/L,dy/L],n=[-d[1]*-1*side,d[0]*-1*side];return ([u,v])=>[a[0]+n[0]*u+d[0]*v,a[1]+n[1]*u+d[1]*v];};
// ---- 잡음 ----
const h2=(x,y,s=0)=>{let n=Math.imul(x|0,374761393)+Math.imul(y|0,668265263)+Math.imul(s|0,2147483647^0x5bd1e995);n=Math.imul(n^(n>>>13),1274126177);return ((n^(n>>>16))>>>0)/4294967296;};
const vn=(x,y,c,s=0)=>{x/=c;y/=c;const i=Math.floor(x),j=Math.floor(y),f=x-i,g=y-j,u=f*f*(3-2*f),v=g*g*(3-2*g);return lerp(lerp(h2(i,j,s),h2(i+1,j,s),u),lerp(h2(i,j+1,s),h2(i+1,j+1,s),u),v);};
const LX=-0.46,LY=-0.89;
const chk=(x,y)=>((x+y)&1)?0.25:-0.25;                      // 2×2 바둑판 한 단계만 섞는다
function quant(t,x,y,d){const b=Math.round(t),f=t-b;return (Math.abs(f)>0.5-d*0.5)?Math.round(t+chk(x,y)*2*0.5*(d>0?1:0)*0.9):b;}
function inside(pts,x,y){let c=false;for(let i=0,j=pts.length-1;i<pts.length;j=i++){const a=pts[i],b=pts[j];if((a[1]>y)!==(b[1]>y)&&x<(b[0]-a[0])*(y-a[1])/(b[1]-a[1])+a[0])c=!c;}return c;}
const area=p=>{let s=0;for(let i=0,j=p.length-1;i<p.length;j=i++)s+=p[j][0]*p[i][1]-p[i][0]*p[j][1];return s;};
/* 판 한 장. o: r 재질, t 기본 밝기(재질 단계), gx/gy 면 기울기, bev 모따기 폭, bk 세기, out 외곽선 번호, hi 밝은 모서리, wear 얼룩, d 바둑판, sh 아래 그림자, holes, fn 추가 밝기 */
function fill(cv,L,gp,o){
 const pts=gp.map(p=>cv.dot(p)),holes=(o.holes||[]).map(h=>h.map(p=>cv.dot(p)));
 const r=R[o.r],W=cv.W,H=cv.H,seed=o.seed||((pts[0][0]*7+pts[0][1]*13)|0);
 const e=[];for(const [q,sg] of [[pts,1],...holes.map(h=>[h,-1])]){const s=(area(q)>0?1:-1)*sg;for(let i=0,j=q.length-1;i<q.length;j=i++){const a=q[j],b=q[i],dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy);if(l<1e-4)continue;e.push([a[0],a[1],dx,dy,l*l,dy/l*s,-dx/l*s]);}}
 let x0=1e9,y0=1e9,x1=-1e9,y1=-1e9;for(const p of pts){x0=Math.min(x0,p[0]);x1=Math.max(x1,p[0]);y0=Math.min(y0,p[1]);y1=Math.max(y1,p[1]);}
 const X0=Math.max(0,Math.floor(x0)),X1=Math.min(W-1,Math.ceil(x1)),Y0=Math.max(0,Math.floor(y0)),Y1=Math.min(H-1,Math.ceil(y1));
 const mask=[];for(let y=Y0;y<=Y1;y++)for(let x=X0;x<=X1;x++){const px=x+.5,py=y+.5;if(!inside(pts,px,py))continue;let h=false;for(const q of holes)if(inside(q,px,py)){h=true;break;}if(!h)mask.push(x,y);}
 if(o.sh){const [sx,sy,n=1]=o.sh;const inn=new Set();for(let i=0;i<mask.length;i+=2)inn.add(mask[i+1]*W+mask[i]);const done=new Set();for(let k=1;k<=sy;k++)for(let i=0;i<mask.length;i+=2){const x=mask[i]+Math.round(sx*k/sy),y=mask[i+1]+k,q=y*W+x;if(x<0||y<0||x>=W||y>=H||inn.has(q)||done.has(q)||!L[q])continue;done.add(q);for(let j=0;j<n;j++)L[q]=DARK[L[q]];}}
 const bev=o.bev??3,bk=o.bk??1,dd=o.d??0.16,wear=o.wear??0.5,outc=o.out===undefined?r[0]:o.out;
 for(let i=0;i<mask.length;i+=2){const x=mask[i],y=mask[i+1],px=x+.5,py=y+.5;if(o.clip&&!o.clip(x,y))continue;
  let bd=1e9,nx=0,ny=0;for(const s of e){const u=cl(((px-s[0])*s[2]+(py-s[1])*s[3])/s[4],0,1),dx=px-s[0]-u*s[2],dy=py-s[1]-u*s[3],q=dx*dx+dy*dy;if(q<bd){bd=q;nx=s[5];ny=s[6];}}
  const D=Math.sqrt(bd);if(outc!==null&&D<(o.ow||1)){L[y*W+x]=outc;continue;}
  const u=(px-x0)/(x1-x0||1)-.5,v=(py-y0)/(y1-y0||1)-.5;
  let t=o.t+(o.gx||0)*u+(o.gy||0)*v;const li=nx*LX+ny*LY,off=outc===null?0:(o.ow||1);
  if(D<bev+off)t+=li*bk;
  if(o.hi&&D<off+1&&li>0.35&&vn(x,y,7,seed)>(o.chip??0.33))t+=o.hi;
  if(wear){const n=vn(x*1.0,y*1.6,9,seed)+0.5*vn(x,y,4,seed+5)-0.75;t+=n*wear*1.3;}
  if(o.fn)t+=o.fn(px,py,D,u,v,nx,ny);if(o.key)t+=o.key(px,py);
  L[y*W+x]=r[cl(quant(t,x,y,dd),o.lo||0,o.top??r.length-1)];
 }}
/* 관·뿔·손가락: 중심선(점 배열)과 반폭 함수. u = 가로 위치(-1..1), v = 0..1 */
function tube(cv,L,gp,w,o){
 const c=gp.map(p=>cv.dot(p)),W=cv.W,H=cv.H,r=R[o.r],seg=[];let T=0;for(let i=1;i<c.length;i++){const l=Math.hypot(c[i][0]-c[i-1][0],c[i][1]-c[i-1][1]);seg.push([c[i-1],c[i],l,T]);T+=l;}
 const wf=typeof w==='function'?(v=>w(v)*cv.k):(()=>w*cv.k);let mw=0;for(let i=0;i<=20;i++)mw=Math.max(mw,wf(i/20));
 const X=c.map(p=>p[0]),Y=c.map(p=>p[1]);const X0=Math.max(0,Math.floor(Math.min(...X)-mw)),X1=Math.min(W-1,Math.ceil(Math.max(...X)+mw)),Y0=Math.max(0,Math.floor(Math.min(...Y)-mw)),Y1=Math.min(H-1,Math.ceil(Math.max(...Y)+mw));
 const outc=o.out===undefined?r[0]:o.out,seed=(c[0][0]*3+c[0][1]*5)|0;
 for(let y=Y0;y<=Y1;y++)for(let x=X0;x<=X1;x++){const px=x+.5,py=y+.5;let b=1e9,best=null;for(const s of seg){const dx=s[1][0]-s[0][0],dy=s[1][1]-s[0][1],k=((px-s[0][0])*dx+(py-s[0][1])*dy)/(s[2]*s[2]||1),q=cl(k,0,1),ex=px-s[0][0]-q*dx,ey=py-s[0][1]-q*dy,d=ex*ex+ey*ey;if(d<b){b=d;best=[s,q,ex,ey,k,dx/s[2],dy/s[2]];}}
  const [s,q,ex,ey,k,tx,ty]=best,v=(s[3]+q*s[2])/T,hw=wf(v),D=Math.sqrt(b);if(D>hw)continue;if(o.flat&&((s===seg[0]&&k<0)||(s===seg[seg.length-1]&&k>1)))continue;
  if(o.clip&&!o.clip(x,y))continue;
  if(outc!==null&&hw>1.6&&(hw-D<1||(o.flat&&(v*T<1||T-v*T<1)))){L[y*W+x]=outc;continue;}
  const sg=(ex*-ty+ey*tx),u=sg/hw,li=(-ty*LX+tx*LY)*u;
  let t=o.t+(o.gv||0)*(v-.5)+li*(o.a??1.6)-(o.edge??0.4)*u*u;
  if(o.ring){const z=(v*T)%o.ring;if(z<1)t-=o.rk??1.2;else if(z<2)t+=(o.rk??1.2)*0.5;}
  const wear=o.wear??0.4;if(wear)t+=(vn(x,y,6,seed)-.5)*wear*1.6;
  if(o.fn)t+=o.fn(px,py,u,v);
  L[y*W+x]=r[cl(quant(t,x,y,o.d??0.3),0,o.top??r.length-1)];
 }}
const bez=(a,b,c,d,n=24)=>{const o=[];for(let i=0;i<=n;i++){const u=i/n,w=1-u;o.push([0,1].map(j=>d?w*w*w*a[j]+3*w*w*u*b[j]+3*w*u*u*c[j]+u*u*u*d[j]:w*w*a[j]+2*w*u*b[j]+u*u*c[j]));}return o;};
const taper=(w,p=0.8,e=1.5)=>v=>w*Math.pow(1-v,p)+e;
function plot(cv,L,x,y,c,keep){x|=0;y|=0;if(x<0||y<0||x>=cv.W||y>=cv.H)return;const q=y*cv.W+x;if(keep&&!L[q])return;L[q]=c;}
function line(cv,L,gp,c,o={}){for(let i=1;i<gp.length;i++){let [x0,y0]=cv.dot(gp[i-1]).map(Math.floor),[x1,y1]=cv.dot(gp[i]).map(Math.floor);const ox=o.dx||0,oy=o.dy||0;let dx=Math.abs(x1-x0),dy=-Math.abs(y1-y0),sx=x0<x1?1:-1,sy=y0<y1?1:-1,er=dx+dy;for(;;){if(!o.gap||h2(x0,y0,9)>o.gap)for(let a=0;a<(o.w||1);a++)plot(cv,L,x0+ox+(dx>-dy?0:a),y0+oy+(dx>-dy?a:0),c,o.keep??true);if(x0===x1&&y0===y1)break;const e2=2*er;if(e2>=dy){er+=dy;x0+=sx;}if(e2<=dx){er+=dx;y0+=sy;}}}}
function groove(cv,L,gp,r,o={}){line(cv,L,gp,R[r][o.lt??4],{dy:1,gap:o.gap??0.25});line(cv,L,gp,R[r][o.dk??0]);}
function rivet(cv,L,p,r='steel',a=6){const [x,y]=cv.dot(p).map(Math.floor);const c=R[r];plot(cv,L,x,y,c[a],1);plot(cv,L,x+1,y,c[a-2],1);plot(cv,L,x,y+1,c[a-2],1);plot(cv,L,x+1,y+1,c[0],1);}
function disc(cv,L,p,rad,o){const n=Math.max(12,Math.round(rad*cv.k*2)),q=[];for(let i=0;i<n;i++)q.push([p[0]+Math.cos(i/n*6.28319)*rad,p[1]+Math.sin(i/n*6.28319)*rad]);fill(cv,L,q,o);}
// 손으로 찍는 작은 그림: 글자 → 색
function stamp(cv,L,at,rows,map){const [X,Y]=at;rows.forEach((s,j)=>[...s].forEach((ch,i)=>{if(ch!=='.'&&map[ch]!==undefined)plot(cv,L,X+i,Y+j,map[ch]);}));}
function over(dst,src){for(let i=0;i<dst.length;i++)if(src[i])dst[i]=src[i];}
// ---- 내보내기 ----
const crcT=new Uint32Array(256).map((_,n)=>{let c=n;for(let k=0;k<8;k++)c=c&1?0xedb88320^(c>>>1):c>>>1;return c>>>0;});
function png(file,W,H,rgba){const crc=b=>{let c=~0>>>0;for(const v of b)c=crcT[(c^v)&255]^(c>>>8);return (~c)>>>0;};const ch=(t,d)=>{const o=Buffer.alloc(12+d.length);o.writeUInt32BE(d.length);o.write(t,4,'latin1');d.copy(o,8);o.writeUInt32BE(crc(o.subarray(4,8+d.length)),8+d.length);return o;};
 const ih=Buffer.alloc(13);ih.writeUInt32BE(W);ih.writeUInt32BE(H,4);ih[8]=8;ih[9]=6;const raw=Buffer.alloc((W*4+1)*H);for(let y=0;y<H;y++)Buffer.from(rgba.buffer,rgba.byteOffset+y*W*4,W*4).copy(raw,y*(W*4+1)+1);
 fs.writeFileSync(file,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),ch('IHDR',ih),ch('IDAT',zlib.deflateSync(raw)),ch('IEND',Buffer.alloc(0))]));}
const RGB=PAL.map(c=>c==='none'?[0,0,0]:[1,3,5].map(i=>parseInt(c.substr(i,2),16)));
function toRGBA(L){const o=new Uint8Array(L.length*4);for(let i=0;i<L.length;i++){const c=L[i];if(c){const k=RGB[c];o[i*4]=k[0];o[i*4+1]=k[1];o[i*4+2]=k[2];o[i*4+3]=255;}}return o;}
// 색별로 세로로 이어지는 같은 폭 줄을 직사각형으로 합쳐 path 하나로
function svgLayer(L,W,H,id){const rect=new Map(),open=new Map();for(let y=0;y<=H;y++){const now=new Map();if(y<H)for(let x=0;x<W;){const c=L[y*W+x];let e=x+1;while(e<W&&L[y*W+e]===c)e++;if(c)now.set(x+','+e+','+c,1);x=e;}
  for(const [k,h] of open)if(!now.has(k)){const [a,b,c]=k.split(',').map(Number);if(!rect.has(c))rect.set(c,[]);rect.get(c).push(`M${a} ${y-h}h${b-a}v${h}h${a-b}z`);}
  const nx=new Map();for(const k of now.keys())nx.set(k,(open.get(k)||0)+1);open.clear();for(const [k,v] of nx)open.set(k,v);}
 return `<g id="${id}">`+[...rect].sort((a,b)=>a[0]-b[0]).map(([c,v])=>`<path fill="${PAL[c]}" d="${v.join('')}"/>`).join('')+'</g>\n';}
// 불빛이 닿는 강철을 ember 색으로 바꾼다. 가까울수록 많이, 경계는 바둑판 한 단계
function relight(cv,L,c,rad,from='steel',to='ember',mask){const g=cv.dot(c);for(let y=0;y<cv.H;y++)for(let x=0;x<cv.W;x++){const q=y*cv.W+x,i=R[from].indexOf(L[q]);if(i<1)continue;const d=Math.hypot(x+.5-g[0],y+.5-g[1])/rad+(vn(x,y,11,3)-.5)*.25;if(d<.78||(d<1&&(x+y)%2===0&&i>1))L[q]=R[to][i];}}
module.exports={relight,RAMPS,PAL,R,DARK,RGB,K,Canvas,P,mir,both,frame,h2,vn,lerp,cl,fill,tube,bez,taper,plot,line,groove,rivet,disc,stamp,over,png,toRGBA,svgLayer,inside,quant};
