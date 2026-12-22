// 이펙트·탄·기체: 전부 도트 좌표(1칸 = 게임 1/0.27 유닛)로 직접 칠한다
const X=require('./pix.js');const {R,cl,lerp,vn}=X;
const hash=(a,b=0)=>{const s=Math.sin(a*127.1+b*311.7)*43758.5453;return s-Math.floor(s);};
const TAU=Math.PI*2;
// 사각형 범위의 칸마다 f(dx,dy,x,y) 가 돌려준 색을 칠한다 (undefined = 그대로)
function paint(cv,L,c,r,f){const cx=Math.floor(c[0]),cy=Math.floor(c[1]);for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){const x=cx+i,y=cy+j;if(x<0||y<0||x>=cv.W||y>=cv.H)continue;const v=f(i,j,x,y);if(v!==undefined&&v!==null)L[y*cv.W+x]=v;}}
const spr=(cv,L,c,rows,map)=>X.stamp(cv,L,[Math.floor(c[0])-(rows[0].length>>1),Math.floor(c[1])-(rows.length>>1)],rows,map);
const chk=(x,y)=>(x+y)&1;

// ---- 탄 ---- pal: 'amber'(적) | 'cyan'(내 것)
const tone=(p,i)=>R[p][Math.min(i,R[p].length-1)];
function bolt(cv,L,c,p='amber',ph=0){const O=R.steel[0];paint(cv,L,c,9,(i,j)=>{const d=Math.hypot(i,j);if(d>8.4)return;if(d>7.3)return O;const l=d-(i+j)*-.13;if(d<3.3+ph*.6)return tone(p,6);if(d<4.6+ph*.6)return tone(p,5);return l>7.0?tone(p,2):l>5.4?tone(p,3):tone(p,4);});}
function small(cv,L,c,p='amber'){const a=p==='amber'?R.blood[5]:R.cyan[3],b=p==='amber'?R.blood[4]:R.cyan[2],w=tone(p,6),y=p==='amber'?R.blood[6]:R.cyan[4],O=R.steel[0];
 spr(cv,L,c,['.....ooo.....','.....obo.....','.....oao.....','....ooaoo....','...ooyyyoo...','ooooyywyyoooo','obaaywwwyaabo','ooooyywyyoooo','...ooyyyoo...','....ooaoo....','.....oao.....','.....obo.....','.....ooo.....'],{o:O,a,b,w,y});}
function homing(cv,L,c,ang=0,p='enemy'){const P=p==='enemy'?R.blood:null,t=i=>P?P[i]:tone('cyan',Math.max(0,i-1)),O=R.steel[0],ca=Math.cos(ang),sa=Math.sin(ang);
 paint(cv,L,c,22,(i,j,x,y)=>{const u=i*ca+j*sa,v=-i*sa+j*ca,d=Math.hypot(i,j);
  if(d<=12.5){if(d>11.3)return O;const e=Math.hypot(u-2.5,v);if(e<2.2)return t(7);if(e<4)return t(6);if(e<5.4)return t(5);if(u<-3.5&&Math.abs(Math.abs(v)-4.2-(u+9)*.25)<1.1)return t(1);const l=d+(i+j)*.2;return l>11?t(2):l>7?t(3):t(4);}
  if(u<-8&&u>-22){const w=(22+u)*.66*(0.7+.3*Math.sin(u*1.7));if(Math.abs(v)<w)return Math.abs(v)<w*.4?t(6):Math.abs(v)<w*.72?t(5):t(3);}
  });}
function shell(cv,L,c,ang=.6,p='amber'){const O=R.steel[0];paint(cv,L,c,20,(i,j,x,y)=>{const d=Math.hypot(i,j);if(d>19.4)return;if(d>18.2)return O;const a=Math.atan2(j,i)-ang,s=((a/TAU*8)%1+1)%1,l=(i+j)/19;
  if(d<8.4){if(d>7.2)return O;const e=Math.hypot(i+1,j+1);return e<2.6?tone(p,6):e<4.2?tone(p,5):e<5.8?tone(p,4):tone(p,3);}
  if(d>9.6&&d<16&&s>.42&&s<.58)return tone(p,d<13?4:3);
  if(d>16.6)return l<-.5?R.steel[5]:l<.3?R.steel[4]:R.steel[2];if(d>15.6)return R.steel[1];
  const t=3-l*1.6+(vn(x,y,4,2)-.5);return R.steel[cl(Math.round(t),1,6)];});}

// ---- 기체: 21×23 도트, 위를 본다. 왼쪽 절반과 가운데 줄만 적고, 오른쪽은 한 단계 어둡게 뒤집는다 ----
const HALF=[
 '..........o','.........or','.........or','........ocr','........occ','.......owcc','.......ochg','......owcgg','......ocihg','......octgg',
 '.oo..owctgg','.omo.occttt','.om.owcrccr','.omoowcrccr','.omowccrtcr','oomwccttttc','owccccttttc','owccccotnnt','ocrrccotnnt','orrooootnnt','ooo..oommmo','......offfo','.......ooo.'];
const SMAP={o:R.iron[0],w:R.blood[7],c:R.bone[5],s:R.bone[4],d:R.bone[3],t:R.cyan[1],u:R.steel[2],g:R.cyan[2],G:R.cyan[1],h:R.cyan[4],i:R.cyan[1],r:R.amber[3],q:R.amber[2],m:R.iron[7],n:R.iron[5],k:R.iron[4],f:R.amber[5]};
const RIGHT={w:'c',c:'s',s:'d',t:'u',r:'q',h:'g',g:'G',m:'n',n:'k'};
const SHIP=HALF.map(r=>r+[...r.slice(0,10)].reverse().map(c=>RIGHT[c]||c).join(''));
// 회전 프레임: Scale2x 세 번으로 키운 뒤 돌려서 다시 한 칸씩 고른다 (격자를 지키는 회전)
function rot(rows,map,ang){let W=rows[0].length+4,H=rows.length+4;const S=Math.max(W,H)+3|1;let g=Array.from({length:S},()=>new Array(S).fill(0));const ox=(S-rows[0].length)>>1,oy=(S-rows.length)>>1;rows.forEach((r,y)=>[...r].forEach((ch,x)=>{if(map[ch])g[y+oy][x+ox]=map[ch];}));
 const up=g=>{const n=g.length,o=Array.from({length:n*2},()=>new Array(n*2).fill(0)),at=(x,y)=>g[y]?.[x]??0;for(let y=0;y<n;y++)for(let x=0;x<n;x++){const p=at(x,y),A=at(x,y-1),B=at(x+1,y),C=at(x-1,y),D=at(x,y+1);let a=p,b=p,c=p,d=p;if(C===A&&C!==D&&A!==B)a=A;if(A===B&&A!==C&&B!==D)b=B;if(D===C&&D!==B&&C!==A)c=C;if(B===D&&B!==A&&D!==C)d=D;o[y*2][x*2]=a;o[y*2][x*2+1]=b;o[y*2+1][x*2]=c;o[y*2+1][x*2+1]=d;}return o;};
 const big=up(up(up(g))),n=S*8,out=[];for(let y=0;y<S;y++){const r=[];for(let x=0;x<S;x++){const dx=x-(S-1)/2,dy=y-(S-1)/2,c=Math.cos(-ang),s=Math.sin(-ang),u=(dx*c-dy*s)*8+n/2,v=(dx*s+dy*c)*8+n/2;r.push(big[Math.floor(v)]?.[Math.floor(u)]??0);}out.push(r);}
 // 끊긴 외곽선 메우기
 const O=map.o;return out.map((r,y)=>r.map((v,x)=>v?v:([[0,1],[1,0],[0,-1],[-1,0]].some(([a,b])=>{const q=out[y+a]?.[x+b];return q&&q!==O;})?O:0)));}
const cache={};
function ship(cv,L,c,ang=0){const k=Math.round(ang/(TAU/32));const g=cache[k]??(cache[k]=k%32===0?SHIP.map(r=>[...r].map(ch=>SMAP[ch]||0)):rot(SHIP,SMAP,k*TAU/32));const h=g.length>>1,w=g[0].length>>1;g.forEach((r,y)=>r.forEach((v,x)=>{const X0=Math.floor(c[0])+x-w,Y0=Math.floor(c[1])+y-h;if(v&&X0>=0&&Y0>=0&&X0<cv.W&&Y0<cv.H)L[Y0*cv.W+X0]=v;}));}
function flame(cv,L,c,ang,n=12,p='cyan'){const d=[-Math.sin(ang),Math.cos(ang)];for(const e of [-3,3])for(let k=0;k<n;k++){const w=(1-k/n)*1.7;for(const q of [0,-w/2,w/2,-w,w]){const x=Math.floor(c[0]+.5+d[0]*(11+k)+d[1]*(q+e)),y=Math.floor(c[1]+.5+d[1]*(11+k)-d[0]*(q+e));if(x>=0&&y>=0&&x<cv.W&&y<cv.H&&(k<n*.7||chk(x,y)))L[y*cv.W+x]=tone(p,k<n*.3?5:k<n*.55?4:k<n*.8?3:2);}}}

// ---- 폭발: 덩어리가 부풀다 → 속이 비고 → 그을린 조각으로 흩어진다. f = 0..5 ----
function boom(cv,L,c,size=24,f=2,seed=1,pal='fire'){
 const ramp=pal==='fire'?[R.brass[0],R.ember[3],R.blood[2],R.blood[4],R.blood[5],R.blood[6],R.blood[7]]:[R.violet[0],R.violet[1],R.violet[2],R.violet[3],R.violet[4],R.violet[5],R.violet[6]];
 if(f===0){paint(cv,L,c,size,(i,j)=>{const a=Math.abs(i),b=Math.abs(j),s=size*.95,k=(a+1)*(b+1)<s*.55&&a+b<s*.8,d=Math.hypot(i,j);if(d<size*.34)return ramp[6];if(k)return ramp[d<size*.5?6:5];});return;}
 // 가운데 큰 덩어리 + 둘레 9덩어리(고르게) + 바깥 작은 덩어리
 const g=[0,.6,.82,.96,1.06,1.14][f],sh=[0,.95,1.05,1.0,.82,.5][f],lift=f>2?(f-2)*1.8:0,B=[[0,-lift,size*.62*[0,1,1,1,.7,0][f]]];
 for(let i=0;i<9;i++){const a=i/9*TAU+(hash(i,seed)-.5)*.5,q=.6+(hash(i,seed+3)-.5)*.16;B.push([Math.cos(a)*size*q*g,Math.sin(a)*size*q*g-lift,size*(.32+hash(i,seed+7)*.14)*sh]);}
 for(let i=0;i<5;i++){const a=i/5*TAU+hash(i,seed+11)*1.2,q=.98+hash(i,seed+13)*.2;B.push([Math.cos(a)*size*q*g,Math.sin(a)*size*q*g-lift,size*(.12+hash(i,seed+17)*.1)*sh]);}
 const cool=[0,-.5,.5,1.5,2.9,3.7][f],eat=[0,0,0,.36,.52,.5][f],fr=Math.max(3,size*.3);
 paint(cv,L,c,Math.ceil(size*1.7),(i,j,x,y)=>{let best=-9,bl=null;for(const b of B){const dx=i-b[0],dy=j-b[1],r=b[2],d=r-Math.hypot(dx,dy);if(d>0&&d/r+r*.012>best){best=d/r+r*.012;bl=[dx/r,dy/r,d];}}
  if(!bl)return;const n=vn(i+200,j+200+f*3,fr,seed)*.7+vn(i+90,j+90,fr*.5,seed+2)*.3;const m=cl(1-Math.hypot(i,j+lift)/size,0,1); // 가운데부터 타들어 간다
  if(eat&&n<eat*(.55+m*.9))return;const rim=bl[2]<1.2||(eat&&n<eat*(.55+m*.9)+.07);if(rim&&f<5)return ramp[f<3?2:f<4?1:0];
  const t=5.4-cool+cl(best,0,1)*1.3-(bl[0]+bl[1])*1.05-.6+m*(f<4?1.2:0);return ramp[cl(Math.round(t+(chk(x,y)?.1:-.1)),f>3?0:1,6)];});}
function shards(cv,L,c,n,r,seed,pal='steel'){for(let k=0;k<n;k++){const a=k/n*TAU+hash(k,seed)*1.1,q=r*(.75+hash(k,seed+1)*.55),x=c[0]+Math.cos(a)*q,y=c[1]+Math.sin(a)*q,s=1.6+hash(k,seed+2)*2.6,w=a+hash(k,seed+4)*3;const tri=[0,2.3,4.1].map(d=>[x+Math.cos(w+d)*s*1.3,y+Math.sin(w+d)*s*1.3]);
  paint(cv,L,[x,y],5,(i,j,X0,Y0)=>{if(X.inside(tri,X0+.5,Y0+.5))return R[pal][i+j<0?6:i+j<2?4:2];});
  for(let t=2;t<6;t++){const X0=Math.floor(x-Math.cos(a)*(t+s)),Y0=Math.floor(y-Math.sin(a)*(t+s));if(X0>0&&Y0>0&&X0<cv.W&&Y0<cv.H&&t%2===0)L[Y0*cv.W+X0]=R.blood[t<4?6:4];}}}
// 충격파 고리: 반지름·두께가 정수 칸, 뒤로 갈수록 끊긴다
function ringfx(cv,L,c,r,w,cols,gap=0,seed=1){paint(cv,L,c,Math.ceil(r+w+1),(i,j)=>{const d=Math.hypot(i,j);if(Math.abs(d-r)>w/2)return;if(gap&&vn((Math.atan2(j,i)+4)*r*.9,seed*31,5,seed)<gap)return;const k=cl((d-(r-w/2))/w,0,.999);return cols[Math.floor(k*cols.length)];});}
// 패리 성공: 십자 섬광 + 방사 불티 + 고리
function parry(cv,L,c,f=1){const S=[9,17,22,25][f],w=[4,3,2,1][f],Y=R.cyan;
 if(f>0)ringfx(cv,L,c,[0,13,21,28][f],[0,3,2,1][f],f===1?[Y[4],Y[5],Y[3]]:f===2?[Y[4],Y[3]]:[Y[2]],[0,0,.25,.5][f],3);
 for(let k=0;k<12;k++){const a=k/12*TAU+.26,r0=[8,17,26,33][f],r1=r0+[4,8,7,3][f]*(k%3===0?1.5:.8);for(let r=r0;r<r1;r++){const x=Math.floor(c[0]+Math.cos(a)*r),y=Math.floor(c[1]+Math.sin(a)*r);if(x>=0&&y>=0&&x<cv.W&&y<cv.H)L[y*cv.W+x]=Y[r-r0<2?5:r-r0<5?4:3];}}
 paint(cv,L,c,S+4,(i,j)=>{const a=Math.abs(i),b=Math.abs(j),th=(q)=>w*(1-q/(S+3));if((a<=th(b)&&b<=S+2)||(b<=th(a)&&a<=S+2)){return a+b<S*.55?Y[5]:a+b<S*.85?Y[4]:Y[3];}const d=Math.hypot(i,j);if(d<[7,6,3,0][f])return Y[5];if(d<[8,7,4,0][f])return Y[4];});}

// ---- 저격 ----
function sniperLine(cv,L,a,b,t=0){const dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy),n=Math.ceil(l*1.4);const px=[-dy/l,dx/l];
 for(let pass=0;pass<2;pass++)for(let i=0;i<=n;i++){const x=a[0]+dx*i/n,y=a[1]+dy*i/n,m=i/n*l;if(pass===0)for(const s of [-1,1]){const X0=Math.floor(x+px[0]*s),Y0=Math.floor(y+px[1]*s);if(X0>=0&&Y0>=0&&X0<cv.W&&Y0<cv.H)L[Y0*cv.W+X0]=R.amber[0];}
  else{const X0=Math.floor(x),Y0=Math.floor(y);if(X0>=0&&Y0>=0&&X0<cv.W&&Y0<cv.H)L[Y0*cv.W+X0]=((m+t)%26)<5?R.amber[6]:R.amber[4];}}}
function reticle(cv,L,c,r,ang,hot=0){const O=R.blood[0],A=hot?R.blood[6]:R.blood[3],B=hot?R.blood[7]:R.blood[4],w=r>24?2:2;
 const arc=(rr,th,col,lim)=>paint(cv,L,c,Math.ceil(rr+th+1),(i,j)=>{const d=Math.hypot(i,j);if(Math.abs(d-rr)>th)return;const a=(((Math.atan2(j,i)-ang)/TAU*4)%1+1)%1;if(a>lim&&a<1-lim)return col;});
 arc(r,2.1,O,.1);arc(r,1.05,A,.125);
 for(let k=0;k<4;k++){const a=ang+k*TAU/4,d=[Math.cos(a),Math.sin(a)],L0=Math.max(4,r*.3);for(const [ww,col,e] of [[1.6,O,1],[.7,B,0]])for(let q=-e;q<L0+e;q+=.4)for(let s=-ww;s<=ww;s+=.4){const x=Math.floor(c[0]+.5+d[0]*(r+2-q)-d[1]*s),y=Math.floor(c[1]+.5+d[1]*(r+2-q)+d[0]*s);if(x>=0&&y>=0&&x<cv.W&&y<cv.H)L[y*cv.W+x]=col;}}
 }
function muzzle(cv,L,c,ang,f=2){ // 0..2 = 모이는 빛, 3 = 섬광
 if(f<3){const r=[3,5,8][f];for(let k=0;k<9;k++){const a=k/9*TAU+f*.5+hash(k,2),q=[20,14,11][f]+hash(k,5)*7,n=[2,4,5][f];for(let t=0;t<n;t++){const x=Math.floor(c[0]+Math.cos(a)*(q+t)),y=Math.floor(c[1]+Math.sin(a)*(q+t));if(x>=0&&y>=0&&x<cv.W&&y<cv.H)L[y*cv.W+x]=R.amber[t<1?5:t<3?4:2];}}
  paint(cv,L,c,r+3,(i,j,x,y)=>{const d=Math.hypot(i,j);if(d<r*.5)return R.amber[6];if(d<r*.8)return R.amber[5];if(d<r)return R.amber[4];if(d<r+2&&chk(x,y))return R.amber[3];});return;}
 const d=[Math.cos(ang),Math.sin(ang)];paint(cv,L,c,32,(i,j)=>{const u=i*d[0]+j*d[1],v=Math.abs(-i*d[1]+j*d[0]);if(u>-3&&u<30){const w=u<8?3+u*.55:7.4*(1-(u-8)/22);if(v<w*.45)return R.amber[6];if(v<w*.75)return R.amber[5];if(v<w)return R.amber[4];}
  const s=Math.abs(u-2);if(v<15&&s<2.4*(1-v/15))return R.amber[v<7?6:4];const e=Math.hypot(i,j);if(e<6)return R.amber[6];});}

// ---- 보라 파동 고리: 판정 폭 11칸은 꽉 채우고, 바깥 번짐은 바둑판 두 칸뿐 ----
function wave(cv,L,c,r,seed=1){paint(cv,L,c,Math.ceil(r+11),(i,j,x,y)=>{const d=Math.hypot(i,j),e=d-r,ae=Math.abs(e),an=Math.atan2(j,i),n=(vn((an+4)*r*.55,seed*17+r,6,seed)-.5)*2.4;
  if(ae>8.4)return;if(ae>5.4)return (x&1)===0&&(y&1)===0?R.violet[1]:ae<6.6&&chk(x,y)?R.violet[2]:undefined;
  const z=vn((an+4)*r*.5,seed*5,9,seed+3),k=Math.abs(e+n*1.1);if(k<1.6&&z>.42)return R.violet[6];if(k<2.5)return z>.42?R.violet[5]:R.violet[4];if(k<3.6)return R.violet[z>.3?4:3];return ae>4.4?R.violet[2]:R.violet[3];});
 for(let k=0;k<Math.round(r/5);k++){const a=hash(k,seed)*TAU,q=r+(hash(k,seed+1)>.5?1:-1)*(7+hash(k,seed+2)*4),x=Math.floor(c[0]+Math.cos(a)*q),y=Math.floor(c[1]+Math.sin(a)*q);for(const [i,j] of [[0,0],[1,0],[0,1]])if(x+i>=0&&y+j>=0&&x+i<cv.W&&y+j<cv.H)L[(y+j)*cv.W+x+i]=R.violet[hash(k,seed+5)>.5?4:5];}}

// ---- 붉은 검풍: 회전축 중심의 부채꼴 띠. a0 → a1 이 진행 방향 ----
// 참격: c = 검의 회전축, r0 = 날밑까지, r1 = 칼끝까지의 거리. 호의 끝이 칼끝과 정확히 만난다
function slash(cv,L,c,r0,r1,a0,a1){const sg=Math.sign(a1-a0),span=Math.abs(a1-a0);paint(cv,L,c,Math.ceil(r1+3),(i,j,x,y)=>{const d=Math.hypot(i,j);if(d<r0||d>r1)return;let a=Math.atan2(j,i);let q=(a-a0)*sg;q=((q%TAU)+TAU)%TAU;if(q>span)return;const u=q/span,v=(d-r0)/(r1-r0),edge=1-Math.pow(1-u,1.6)*.75;const in0=1-edge;if(v<in0*.95)return;
  const str=vn((v*60),u*3,3,4),h=u*4.6+(v>.93?1.6:0)+(str-.5)*2.2-1.0;if(u<.4&&!(u*3.2+str*.8>1.0||(chk(x,y)&&u>.12)))return;if(h<.3&&!chk(x,y))return;return R.blood[cl(Math.round(h)+1,1,v>.93?7:6)];});}
function trail(cv,L,a,b){for(let k=0;k<5;k++){const t=k/5,c=[lerp(b[0],a[0],t),lerp(b[1],a[1],t)],r=5-k;paint(cv,L,c,r,(i,j,x,y)=>{if(Math.hypot(i,j)<r&&(k<2||chk(x,y)))return R.cyan[k<1?4:k<3?3:2];});}}
module.exports={paint,bolt,small,homing,shell,ship,flame,boom,shards,ringfx,parry,sniperLine,reticle,muzzle,wave,slash,trail,SHIP,SMAP,rot};
