// 동력 코어: 깎은 보석 구체를 강철 받침·팔·물림쇠로 붙든 기계 장비 (장착 화면·결과 화면). 좌우 대칭, 빛은 왼쪽 위
const X=require('./pix.js'),{R}=X,I=R.iron,S=R.steel,B=R.bone,D=R.blood,A=R.amber,E=R.ember,Z=R.brass,TAU=Math.PI*2;
// 코어 보석에만 쓰는 두 색 (공용 팔레트에 초록과 파랑이 없다)
const add=(k,q)=>{R[k]=q.map(c=>{X.PAL.push(c);X.RGB.push([1,3,5].map(i=>parseInt(c.substr(i,2),16)));return X.PAL.length-1;});R[k].forEach((c,i)=>X.DARK[c]=R[k][Math.max(0,i-1)]);};
if(!R.jade){add('jade',['#04190f','#0a3d25','#12693d','#23a75d','#6fe39a','#d9ffe3']);add('azure',['#070f2e','#112458','#1d4193','#3672d6','#7db4ff','#e0efff']);}
// 코어 id → 보석 색 (어두운 → 밝은)
const GEM={breakthrough:[D[0],D[1],D[2],D[3],D[4],D[6]],reflect:[A[0],A[1],A[2],D[5],D[6],D[7]],assault:R.jade,sync:R.azure,wingman:[A[0],Z[1],A[3],A[4],A[5],A[6]],thermal:[E[0],E[2],E[4],E[5],D[6],D[7]],gale:R.cyan};
const OFF=[I[0],I[1],I[1],I[2],I[3],I[4]];
// ---- 깎은 면: 가운데 팔각 면 → 별 면 16 → 허리 면 16 ----
const RG=16.4,ring=(r,n,o)=>Array.from({length:n},(_,k)=>{const a=TAU*(k+o)/n,z=Math.sqrt(Math.max(0,1-r*r));return [r*Math.sin(a),-r*Math.cos(a),z];});
const T0=ring(.42,8,.5),T1=ring(.80,8,0),T2=ring(1,16,.5),FACE=[T0],KIND=[0];
for(let k=0;k<8;k++){const n=(k+1)%8,b=T0[k],a=T1[k],c=T1[n];FACE.push([a,c,b],[T0[(k+7)%8],b,a]);KIND.push(1,2);
 const p=T2[(2*k+15)%16],q=T2[2*k],s=T2[2*k+1];FACE.push([a,p,q],[a,q,s,c]);KIND.push(3,4);}
const LT=(v=>{const n=Math.hypot(...v);return v.map(q=>q/n);})([-.52,-.62,.58]);
const lit=FACE.map(f=>{const u=[0,1,2].map(i=>f[1][i]-f[0][i]),v=[0,1,2].map(i=>f[2][i]-f[0][i]);let n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];const m=Math.hypot(...n)*(n[2]<0?-1:1);return (n[0]*LT[0]+n[1]*LT[1]+n[2]*LT[2])/m;});
const inP=(P,x,y)=>{let c=0;for(let i=0,j=P.length-1;i<P.length;j=i++){const [a,b]=P[i],[d,e]=P[j];if((b>y)!==(e>y)&&x<(d-a)*(y-b)/(e-b)+a)c^=1;}return c;};
const find=(x,y)=>{for(let k=0;k<FACE.length;k++)if(inP(FACE[k],x/RG,y/RG))return k;return -1;};
const mid=FACE.map(f=>[0,1].map(i=>f.reduce((a,q)=>a+q[i],0)/f.length));
const near=(x,y)=>{let b=0,e=9;mid.forEach(([u,v],k)=>{const d=Math.hypot(u-x,v-y);if(d<e){e=d;b=k;}});return b;},flip=mid.map(([x,y])=>near(-x,y)),turn=mid.map(([x,y])=>near(x,-y));
// 한 사분면만 계산하고 뒤집는다 (좌우·위아래 정확한 대칭)
const at=(x,y)=>{let k=find(-Math.abs(x)-.01,-Math.abs(y)-.02);if(k<0)return k;if(x>0)k=flip[k];if(y>0)k=turn[k];return k;};
// 면마다 한 색: 빛 쪽은 밝게, 이웃 면끼리 갈리게, 빛 반대편 별 면에는 안에서 되비친 빛
const TONE=FACE.map((f,k)=>{const [x,y]=mid[k],n=KIND[k];let l=lit[k]+[0,.1,-.1,.05,-.12][n];const o=x*.62+y*.72;if(o>.3&&n===1)l+=.42;if(o>.55&&n===3)l+=.3;return l>.9?4:l>.68?3:l>.36?2:1;});
function core(px,cx,cy,id,st){
 const G=st?GEM[id]:OFF,M=st?S:[I[0],I[0],I[1],I[1],I[2],I[3],I[4],I[5]],N=st?B:[I[0],I[1],I[2],I[3],I[4],I[4]],BR=st?Z:[I[0],I[1],I[1],I[2],I[2],I[3],I[4]];
 const P=(i,j,c)=>px(cx+i,cy+j,c),box=(x,y,w,h,c)=>{for(let j=0;j<h;j++)for(let i=0;i<w;i++)P(x+i,y+j,c);};
 // 양옆 팔: 위아래 받침을 잇는 굽은 쇠막대, 가운데 경첩
 for(let j=-21;j<=21;j++)for(let i=-23;i<=23;i++){const d=Math.hypot(i,j);if(d>22.6||d<17.6)continue;const l=i<0;P(i,j,d>21.6||d<18.6?I[0]:d>20.6?(l?M[6]:M[4]):d>19.6?(l?M[5]:M[3]):M[2]);}
 // 보석
 for(let j=-17;j<=17;j++)for(let i=-17;i<=17;i++){const k=at(i,j);if(k<0){if(Math.hypot(i,j)<18.6)P(i,j,I[0]);continue;}
  let c=G[TONE[k]];const rim=k===0&&[[1,0],[-1,0],[0,1],[0,-1]].some(([u,v])=>at(i+u,j+v)!==0);
  if(rim)c=G[i+j<0?4:3];                                                // 윗면 모서리
  else if(st&&k===0&&i+j<-3)c=G[i+j<-5?5:4];                            // 윗면에 비친 빛
  P(i,j,c);}
 for(const s of [-1,1]){const l=s<0;
  // 경첩
  for(let j=-6;j<=6;j++)for(let i=17;i<=24;i++){const e=i===17||i===24||Math.abs(j)===6;if((i===24)&&Math.abs(j)>4)continue;P(s*i,j,e?I[0]:j===-5?M[6]:j===5?M[2]:(l?M[5]:M[3]));}
  box(l?-22:20,-1,3,3,I[0]);P(l?-21:21,0,BR[5]);
  // 위아래 받침과 물림쇠
  for(const u of [-1,1]){const up=u<0;
   for(let j=16;j<=24;j++){const w=j<18?12:j<22?11:8;for(let i=0;i<=w;i++){const e=i===w||j===16||j===24||(j===21&&i>=8)||(j===17&&i===12);
     P(s*i,u*j,e?I[0]:j>=22?(up?N[4]:N[2]):up?(j>19?M[6]:M[4]):(j>19?M[2]:M[4]));}}
   for(let j=11;j<=17;j++)for(let i=8;i<=11;i++)P(s*(i-(j<13?1:0)),u*j,i===8||i===11||j===11?I[0]:l?M[7]:M[5]);
   for(const i of [2,5])for(let j=18;j<=20;j++)P(s*i,u*j,I[0]);           // 홈
  }}
 for(const u of [-1,1]){for(let j=18;j<=20;j++)P(0,u*j,I[0]);box(-3,u<0?-27:25,7,3,I[0]);box(-2,u<0?-27:25,5,2+(u>0?0:1),I[0]);box(-2,u<0?-26:25,5,2,BR[4]);box(-2,u<0?-26:25,1,2,BR[6]);}
}
module.exports={core,GEM};
