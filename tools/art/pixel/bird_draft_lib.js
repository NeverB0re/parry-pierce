// 강철 새 외형 시안의 공용 부품. 모함 시안 틀(carrier_draft_lib)의 격자·팔레트를 그대로 쓴다
// 좌표는 도트, (0,0) = 몸통 가운데, 머리가 위. 각도 0 = 아래, + = 바깥(오른쪽 기준). s=-1 이면 왼쪽으로 뒤집는다
const M=require('./carrier_draft_lib.js'),{put,poly,turn,ball,cylT,cv,X,I,S,E,SD}=M,{h2,cl}=X,C=X.R.cyan;
const Z=[S[2],S[3],S[4],S[5],S[6],S[7],C[4],C[5]];   // 청백색 불빛 (공격 색과 겹치지 않게 회청에서 흰색으로)
const at=(s,p)=>[p[0]*s,p[1]];
const uv=(c,a)=>(x,y)=>{const i=x+.5-c[0],j=y+.5-c[1];return [i*Math.cos(a)-j*Math.sin(a),i*Math.sin(a)+j*Math.cos(a)];};
// 로컬 좌표(u 가로, v 길이)로 그린 판. f(u,v) = 밝기
const part=(L,s,c,a,pts,f,o)=>{c=at(s,c);a*=s;const g=uv(c,a);poly(L,turn(c,a,pts.map(([u,v])=>[u*s,v])),typeof f==='function'?(x,y)=>{const [u,v]=g(x,y);return f(u*s,v);}:f,o);};
// 칼날 깃: 가운데 홈, 바깥 날은 한 단계 밝다
const blade=(L,s,c,a,len,w,t,o={})=>part(L,s,c,a,[[-w*.36,0],[w*.36,0],[w*.5,len*.3],[w*.5,len*.8],[w*.1,len],[-w*.5,len*.86],[-w*.5,len*.3]],(u,v)=>Math.abs(u)<.6&&v<len*.82&&v>5?Math.max(0,t-2):u>w*.5-2.4?t+2:t+(u>0?1:0),{hi:0,...o});
const limb=(L,s,p,q,w0,w1,t,o={})=>{const a=Math.atan2(q[0]-p[0],q[1]-p[1]),l=Math.hypot(q[0]-p[0],q[1]-p[1]);part(L,s,p,a,[[-w0,0],[w0,0],[w1,l],[-w1,l]],typeof t==='function'?(u,v)=>t(u/w0,v/l,v):(u,v)=>cylT(-u/(w0+(w1-w0)*v/l),t),{hi:0,...o});};
const piston=(L,s,p,q,w=3)=>{limb(L,s,p,q,w,w,2);const m=[(p[0]+q[0])/2,(p[1]+q[1])/2];limb(L,s,m,q,w*.55,w*.55,6,{});};
const joint=(L,s,p,r)=>{const c=at(s,p).map(Math.round);ball(L,c,r,3);ball(L,c,Math.round(r*.55),2);sq(L,c,1);};
const sq=(L,c,n,k=5)=>{for(let j=-n-1;j<=n+1;j++)for(let i=-n-1;i<=n+1;i++)put(L,c[0]+i,c[1]+j,Math.max(Math.abs(i),Math.abs(j))>n?I[0]:Z[j<0?7:k]);};
// 분사 불꽃: 각진 층 (흰 심 → 청백 → 회청)
const jet=(L,s,c,a,w,l)=>{for(const [k,f,g] of [[3,1,1],[4,.76,.8],[6,.5,.58],[7,.26,.36]])part(L,s,c,a,[[-w*f*.8,0],[w*f*.8,0],[w*f,l*g*.25],[w*f*.45,l*g*.7],[0,l*g],[-w*f*.5,l*g*.62],[-w*f,l*g*.25]],-Z[k],{hi:0,out:0});};
const nozzle=(L,s,c,a,w,l,t=3)=>{part(L,s,c,a,[[-w*.8,0],[w*.8,0],[w,l*.55],[w*.86,l],[-w*.86,l],[-w,l*.55]],(u,v)=>v>l-3?1:(v|0)%7===0?1:cylT(-u/w,t),{hi:0});};
const spark=(L,p,n,seed)=>{for(let i=0;i<n;i++){const a=h2(i,seed)*6.28,r=3+h2(i,seed,3)*17,x=p[0]+Math.cos(a)*r,y=p[1]+Math.sin(a)*r,c=E[4+Math.floor(h2(i,seed,5)*3)];put(L,x,y,c);if(i&1)put(L,x+1,y,c);}};
const smoke=(L,p,n,seed)=>{for(let i=0;i<n;i++){const c=[Math.round(p[0]+(h2(i,seed)-.5)*(6+i*4)),Math.round(p[1]+i*8)],r=Math.round(5+i*1.7);for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++)if(x*x+y*y<=r*r)put(L,c[0]+x,c[1]+y,I[x+y<-r*.5?4:x+y<r*.5?3:2]);}};
module.exports={...M,h2,cl,C,Z,at,part,blade,limb,piston,joint,sq,jet,bnozzle:nozzle,spark,smoke,B2:{}};
