// 강철 새 C안 2차 (사용자 참고 그림, 2026-12-27): 총열 깃 · 어깨 포대 · 하단 동력셀 둘 · 가슴 코어 / 추격은 등의 마지막 동력셀 → 코어
// node tools/art/pixel/bird_c2.js → design/pixel/bird-c2-{1-fight,2-core,3-chase,4-pierce}.png(2배), bird-c2-all.png(1배 네 칸)
// 모든 좌표는 기울이기(bank) 전의 도트. 판의 밝기는 화면 왼쪽 위 빛을 기준으로 계산해 기울여도 맞다
const M=require('./bird_draft_lib.js'),{put,poly,cv,X,F,shot,OUT,W,H,I,S,E,B,Z,h2,SD}=M;
let bank=0;const rot=([x,y])=>[x*Math.cos(bank)-y*Math.sin(bank),x*Math.sin(bank)+y*Math.cos(bank)],inv=(x,y)=>[x*Math.cos(bank)+y*Math.sin(bank),-x*Math.sin(bank)+y*Math.cos(bank)];
const G=[B[2],B[3],B[4],B[5],B[6],E[5],E[6],E[7]];   // 약점 빛: 어두운 구리 → 선명한 주황 → 흰빛
const P=(L,pts,t,o,q=pts.map(rot))=>Math.min(...q.map(p=>p[1]))<H-cv.CY-2&&poly(L,q,typeof t==='function'?(x,y)=>{const [a,b]=inv(x+.5,y+.5);return t(a,b);}:t,o);
const mp=(L,s,pts,t,o)=>P(L,pts.map(([x,y])=>[x*s,y]),t,o);
// 로컬 판: u 가로, v 길이. a 0 = 아래, + = 바깥. f(u,v,빛) — 빛은 -1(그늘)~1(양지)
const loc=(s,c,a,[u,v])=>[s*(c[0]+u*Math.cos(a)+v*Math.sin(a)),c[1]-u*Math.sin(a)+v*Math.cos(a)];
const part=(L,s,c,a,pts,f,o)=>{const [nx,ny]=rot([s*Math.cos(a),-Math.sin(a)]),d=(nx*-.55+ny*-.83)/.8;P(L,pts.map(p=>loc(s,c,a,p)),typeof f==='function'?(x,y)=>{const i=x*s-c[0],j=y-c[1];return f(i*Math.cos(a)-j*Math.sin(a),i*Math.sin(a)+j*Math.cos(a),d);}:f,o);};
const lit=(k,b)=>b+(k>.6?2:k>.18?1:k>-.42?0:-1);
const cyl=(L,s,c,a,v0,v1,w0,w1,b,o={})=>part(L,s,c,a,[[-w0,v0],[w0,v0],[w1,v1],[-w1,v1]],(u,v,d)=>lit(u/(w0+(w1-w0)*(v-v0)/(v1-v0))*d,b),{hi:0,...o});
const limb=(L,s,p,q,w0,w1,b,o)=>cyl(L,s,p,Math.atan2(q[0]-p[0],q[1]-p[1]),0,Math.hypot(q[0]-p[0],q[1]-p[1]),w0,w1,b,o);
const ballAt=(L,p,r,b)=>{const c=rot(p).map(Math.round);M.ball(L,c,r,b);return c;};
const joint=(L,s,p,r)=>{const c=ballAt(L,[p[0]*s,p[1]],r,4);M.ball(L,c,Math.round(r*.5),2);put(L,c[0]-1,c[1]-1,I[6]);};
const line=(L,p,q,c)=>{[p,q]=[rot(p),rot(q)];const n=Math.ceil(Math.max(Math.abs(q[0]-p[0]),Math.abs(q[1]-p[1])));for(let i=0;i<=n;i++)put(L,p[0]+(q[0]-p[0])*i/n,p[1]+(q[1]-p[1])*i/n,c);};
const jet=(L,s,c,a,w,l)=>{const sd=c[0]*3.1+c[1]*1.7+s,j=i=>.8+.4*h2(i,Math.round(sd));if(l>40)for(let i=0;i<3;i++){const u=(h2(i,Math.round(sd),5)-.5)*w*1.1,v=l*(.86+.16*i);part(L,s,c,a,[[u-1.5,v],[u+1.5,v],[u+.6,v+5+3*j(i)],[u-.6,v+5]],-Z[i?3:4],{hi:0,out:0});}
 for(const [k,f,g] of [[3,1,1],[4,.76,.8],[6,.5,.58],[7,.26,.36]])part(L,s,c,a,[[-w*f*.8,0],[w*f*.8,0],[w*f,l*g*.2],[w*f*.98,l*g*.52*j(k)],[w*f*.6,l*g*.42],[w*f*.42,l*g*.8*j(k+9)],[w*f*.2,l*g*.62],[0,l*g],[-w*f*.26,l*g*.6],[-w*f*.5,l*g*.76*j(k+5)],[-w*f*.62,l*g*.4],[-w*f*.98,l*g*.5*j(k+3)],[-w*f,l*g*.2]],-Z[k],{hi:0,out:0});};
// 총열 깃: 관절 → 두툼한 몸통(빛줄) → 총열 → 포구. fire = 추격 때 포구가 분사구로 바뀐다
function gun(L,s,f,t,fire){const [x,y,a,l]=f,c=[x,y],w=13,h=l*.66;
 if(fire)jet(L,s,loc(1,c,a,[0,l*.86]),a,12,fire);
 cyl(L,s,c,a,2,20,6,6,2);
 if(!fire){cyl(L,s,c,a,h-2,l-10,5,5,t);cyl(L,s,c,a,l-13,l,7,7,t+1);cyl(L,s,c,a,l-8,l-6,7,7,0,{out:0});part(L,s,c,a,[[-4,l-2],[4,l-2],[4,l],[-4,l]],0,{hi:0});cyl(L,s,c,a,h+4,h+9,7,7,2);}
 else {cyl(L,s,c,a,h-2,l*.76,8,8,2);cyl(L,s,c,a,l*.74,l*.88,8,11,t);}
 part(L,s,c,a,[[-w*.62,14],[w*.62,14],[w,26],[w,h-12],[w*.66,h],[-w*.66,h],[-w,h-12],[-w,26]],(u,v,d)=>{const q=v|0;if(q===30||q===Math.round(h-16))return 0;if(q===31||q===Math.round(h-15))return t+2;return lit(u/w*d,t);},{hi:0});
 part(L,s,c,a,[[-3.4,38],[3.4,38],[3.4,h-23],[-3.4,h-23]],0,{hi:0});part(L,s,c,a,[[-1.3,40],[1.3,40],[1.3,h-25],[-1.3,h-25]],-Z[6],{hi:0,out:0});
 joint(L,s,c,6);}
// 동력셀: 이 보스에서 주황으로 빛나는 것은 "부술 수 있는 곳"뿐이다. 둥근 금탄과 헷갈리지 않게 각진 통 + 세로 창살
function cell(L,s,c,a,w,l){cyl(L,s,c,a,-l*.5-7,-l*.5+2,w*.55,w*.7,3);
 part(L,s,c,a,[[-w*.84,-l*.36],[w*.84,-l*.36],[w*.84,l*.36],[-w*.84,l*.36]],(u,v,d)=>{const k=Math.abs(u/w);return -G[Math.abs(v)>l*.31?1:k>.62?2:k>.42?3:k>.16?5:6];},{hi:0});
 for(const u of [-.5,.5])part(L,s,c,a,[[w*u-1.6,-l*.36],[w*u+1.6,-l*.36],[w*u+1.6,l*.36],[w*u-1.6,l*.36]],2,{hi:0,out:0});
 for(const e of [-1,1]){const v0=e<0?-l*.5:l*.33,v1=e<0?-l*.33:l*.5;part(L,s,c,a,[[-w*(e<0?.8:1),v0],[w*(e<0?.8:1),v0],[w*(e<0?1:.8),v1],[-w*(e<0?1:.8),v1]],(u,v,d)=>lit(u/w*d,5),{hi:1});}
 part(L,s,c,a,[[-w*.4,l*.4],[w*.4,l*.4],[w*.4,l*.45],[-w*.4,l*.45]],-G[3],{hi:0});}
function stump(L,s,c,a,w,l,seed){cyl(L,s,c,a,-l*.5-7,-l*.5+2,w*.55,w*.7,3);part(L,s,c,a,[[-w*.8,-l*.5],[w*.8,-l*.5],[w,-l*.34],[w*.8,-l*.12],[w*.45,-l*.26],[w*.15,-l*.04],[-w*.2,-l*.24],[-w*.6,-l*.02],[-w,-l*.3]],(u,v,d)=>v>-l*.3?1:lit(u/w*d,4),{hi:0});
 for(const u of [-.45,.3])part(L,s,c,a,[[w*u-1.5,-l*.2],[w*u+1.5,-l*.2],[w*u+3,l*.06],[w*u+1,l*.08]],3,{hi:0});const p=rot(loc(s,c,a,[0,-l*.02]));M.spark(L,p,18,seed);puff(L,p,seed);}
const puff=(L,p,seed)=>{for(let i=0;i<4;i++){const r=9-i*1.6,c=[p[0]+(h2(i,seed)-.5)*14,p[1]+8+i*15];poly(L,[...Array(8)].map((_,k)=>{const a=k/8*6.283,q=r*(.75+.4*h2(k,seed+i));return [c[0]+Math.cos(a)*q,c[1]+Math.sin(a)*q];}),i<2?3:2,{hi:1});}};
const hex=(c,r,k=1)=>[...Array(6)].map((_,i)=>{const a=(i+.5)*Math.PI/3;return [c[0]+Math.sin(a)*r*k,c[1]+Math.cos(a)*r];});
// 코어: 육각 테 + 여섯 장 덮개. open 0 = 덮개가 맞물려 틈으로 빛만 샘, 1 = 덮개가 벌어짐
function core(L,c,r,open){P(L,hex(c,r+8),3,{hi:2});P(L,hex(c,r+2),0,{hi:0});
 if(open){P(L,hex(c,r),-G[2],{hi:0});P(L,hex(c,r*.82),-G[3],{hi:0,out:0});P(L,hex(c,r*.62),-G[5],{hi:0,out:0});P(L,hex(c,r*.4),-G[6],{hi:0,out:0});P(L,hex(c,r*.2),-G[7],{hi:0,out:0});for(let i=0;i<6;i++){const a=i*Math.PI/3,u=[Math.sin(a),Math.cos(a)],n=[-u[1],u[0]];P(L,[[.72,-.12],[1.12,-.3],[1.12,.3],[.72,.12]].map(([p,q])=>[c[0]+(u[0]*p+n[0]*q)*r,c[1]+(u[1]*p+n[1]*q)*r]),2,{hi:1});}}
 else{P(L,hex(c,r),-G[3],{hi:0});for(let i=0;i<6;i++){const a=(i+.5)*Math.PI/3,b=a+Math.PI/3,q=.07;const m=(a+b)/2,o=[Math.sin(m)*r*q,Math.cos(m)*r*q];P(L,[[c[0]+o[0],c[1]+o[1]],[c[0]+Math.sin(a+.06)*r*.97+o[0]*.2,c[1]+Math.cos(a+.06)*r*.97+o[1]*.2],[c[0]+Math.sin(b-.06)*r*.97+o[0]*.2,c[1]+Math.cos(b-.06)*r*.97+o[1]*.2]],Math.cos(m)*-.8+Math.sin(m)*-.55>.3?5:Math.cos(m)*-.8+Math.sin(m)*-.55>-.4?4:3,{hi:0,out:0});}}}
// 고리 가속기: 볼트 박힌 조각 열둘. half 0 뒤, 1 앞. gone = 동력을 잃고 조각나 떨어짐
function ring(L,y,rx,ry,th,half,gone){const n=12;for(let i=0;i<n;i++){const a0=(i+.06)/n*6.2832,a1=(i+.94)/n*6.2832,m=(a0+a1)/2;if((Math.sin(m)>0)!==(half===1))continue;if(gone&&i%3===1)continue;const k=h2(i,3),o=gone?[Math.cos(m)*(8+k*30),k*34]:[0,0],r=gone?(k-.5)*1.2:0,cx=Math.cos(m)*rx,cy=Math.sin(m)*ry,q=[];
 for(let j=0;j<=4;j++){const a=a0+(a1-a0)*j/4;q.push([Math.cos(a)*rx,Math.sin(a)*ry-th/2]);}for(let j=4;j>=0;j--){const a=a0+(a1-a0)*j/4;q.push([Math.cos(a)*rx,Math.sin(a)*ry+th/2]);}
 P(L,q.map(([x,yy])=>{const u=x-cx,v=yy-cy;return [cx+u*Math.cos(r)-v*Math.sin(r)+o[0],y+cy+u*Math.sin(r)+v*Math.cos(r)+o[1]];}),half?(m>1.57?5:4):2,{hi:half?2:1});
 if(half&&!gone){const p=rot([cx,y+cy]);for(let v=-2;v<=2;v++)for(let u=-2;u<=2;u++)if(Math.abs(u)+Math.abs(v)<4)put(L,p[0]+u,p[1]+v,Math.abs(u)+Math.abs(v)===3?I[0]:I[v<0?6:3]);}}}
const pod=(L,s,c,a)=>{part(L,s,c,a,[[-14,-26],[14,-26],[19,-20],[19,20],[14,26],[-14,26],[-19,20],[-19,-20]],4,{hi:2});for(let j=-1;j<=1;j++)for(const u of [-8,8]){const p=rot(loc(s,c,a,[u,j*14])).map(Math.round);M.ball(L,p,6,5);M.ball(L,p,4,0);put(L,p[0]-1,p[1]+2,I[3]);}};
// 볏: 가운데에서 벌어지는 칼날
const crest=(L,c,k)=>{for(const s of SD)for(const [a,l,w] of [[2.02,40,10],[2.42,52,12],[2.8,58,12]])part(L,s,[c[0]+4,c[1]],a,[[-w*.5,0],[w*.5,0],[w*.6,l*.4],[0,l],[-w*.6,l*.4]],(u,v,d)=>lit(u/w*2*d,k),{hi:0});part(L,1,c,Math.PI,[[-8,0],[8,0],[9,18],[0,66],[-9,18]],(u,v,d)=>lit(u/8*d,k+1),{hi:0});};
const wings=(L,V,arm,fire,dead=0)=>{for(const s of SD){const [sh,el,wr]=arm;
 for(let i=0;i<V.length-1;i++){const f=.8;if(!fire)line(L,loc(s,V[i],V[i][2],[0,V[i][3]*f]),loc(s,V[i+1],V[i+1][2],[0,V[i+1][3]*f]),Z[5]);}
 const onArm=p=>{let b=null,bd=1e9;for(const [m,n] of [[sh,el],[el,wr]])for(let k=0;k<=20;k++){const q=[m[0]+(n[0]-m[0])*k/20,m[1]+(n[1]-m[1])*k/20],d=Math.hypot(q[0]-p[0],q[1]-p[1]);if(d<bd){bd=d;b=q;}}return b;};
 for(let i=0;i<V.length-1;i++)limb(L,s,V[i],V[i+1],6,6,2);limb(L,s,V[V.length-1],[sh[0]+10,sh[1]+14],6,8,2);for(const v of V)limb(L,s,onArm(v),v,7,4,3);
 for(let i=V.length-1;i>=0;i--)gun(L,s,V[i],i&1?3:4,fire?fire*(dead&&h2(i,s+3)<.45?.35:.8+.35*h2(i,s+7)):0);
 limb(L,s,sh,el,13,11,3);limb(L,s,el,wr,11,9,4);
 // 손목을 덮는 장갑: 바깥 위로 뻗은 날
 const a=Math.atan2(wr[0]-el[0],wr[1]-el[1]);part(L,s,el,a,[[-4,6],[11,2],[17,34],[14,74],[3,Math.hypot(wr[0]-el[0],wr[1]-el[1])+34],[-3,60]],(u,v,d)=>u>6?6:5,{hi:2});
 joint(L,s,el,12);joint(L,s,wr,9);}};
// 앞모습 (떠서 싸울 때). st 0 = 동력셀 둘 온전, 1 = 하나 파손, 2 = 둘 다 파손·코어 개방
function front(L,st){
 const V=[[214,-146,1.96,164],[212,-128,1.7,182],[204,-110,1.45,190],[190,-94,1.2,186],[172,-80,.95,178],[150,-69,.71,170],[126,-60,.47,160],[102,-50,.24,144]];
 ring(L,146,64,17,19,0,st===2);ring(L,180,44,11,12,0,st===2);
 jet(L,1,[0,104],0,st===2?11:17,st===2?52:112);for(const s of SD)jet(L,s,[25,112],.12,8,st===2?20:44);
 wings(L,V,[[46,-74],[112,-74],[204,-140]],0);
 // 다리 추진부
 for(const s of SD){cyl(L,s,[20,66],.12,0,34,11,12,3);cyl(L,s,[20,66],.12,32,47,10,12,2);cyl(L,s,[20,66],.12,8,14,13,13,5);}
 // 허리: 유압축 둘 사이의 겹판
 for(const s of SD){limb(L,s,[30,14],[24,60],5,5,2);limb(L,s,[29,30],[24,60],3,3,6);}
 for(const [y,w,t] of [[46,20,3],[32,22,4],[18,26,3]])P(L,[[-w,y-6],[w,y-6],[w-4,y+11],[-w+4,y+11]],(x)=>x<-w*.4?t+1:x<w*.45?t:t-1,{hi:2});
 P(L,[[-34,56],[34,56],[28,76],[12,104],[-12,104],[-28,76]],(x)=>x<-9?5:x<10?4:3,{hi:2});P(L,[[-7,66],[7,66],[5,96],[-5,96]],2,{hi:0});
 // 동력셀 받침과 셀
 for(const s of SD){const off=st===2||(st===1&&s>0);limb(L,s,[26,64],[56,50],6,5,3);line(L,[s*30,72],[s*60,58],off?I[2]:B[4]);line(L,[s*30,73],[s*60,59],off?I[1]:B[3]);(off?stump:cell)(L,s,[70,84],.36,20,72,s>0?5:9);joint(L,s,[56,48],7);}
 // 가슴
 for(const s of SD){limb(L,s,[62,-78],[78,-96],9,7,3);limb(L,s,[92,-74],[84,-94],6,6,2);}P(L,[[-12,-116],[12,-116],[16,-60],[-16,-60]],2,{hi:1});
 for(const s of SD){mp(L,s,[[2,-92],[34,-98],[60,-80],[56,-44],[40,4],[22,20],[2,22]],(x)=>Math.abs(x)>38?(s<0?4:2):3,{hi:2});
  mp(L,s,[[4,-88],[32,-93],[54,-77],[46,-58],[24,-52],[4,-62]],s<0?6:5,{hi:2});mp(L,s,[[30,-46],[50,-52],[46,-28],[34,-18]],s<0?5:4,{hi:2});mp(L,s,[[30,-8],[38,-12],[32,8],[20,16],[16,8]],s<0?4:3,{hi:2});
  for(let i=0;i<3;i++)line(L,[s*(36+i*4),-42+i*2],[s*(36+i*3),-28+i*1],st===2?B[5]:I[1]);}
 P(L,[[-9,-92],[9,-92],[6,-60],[-6,-60]],4,{hi:2});P(L,[[-3,-86],[3,-86],[2,-66],[-2,-66]],1,{hi:0});for(const s of SD)mp(L,s,[[50,-100],[84,-94],[96,-78],[88,-58],[62,-54],[48,-72]],s<0?5:4,{hi:2});for(const s of SD)mp(L,s,[[60,-90],[80,-87],[86,-77],[64,-74]],s<0?6:5,{hi:1});
 core(L,[0,-26],st===2?27:23,st===2);
 for(const s of SD)pod(L,s,[78,-112],-.06);
 // 목과 얼굴
 for(const s of SD){limb(L,s,[14,-112],[20,-88],5,6,2);limb(L,s,[7,-108],[9,-86],4,4,3);}
 const y=-134;crest(L,[0,y-20],4);
 for(const s of SD)mp(L,s,[[0,y-38],[14,y-34],[28,y-16],[30,y+8],[20,y+26],[8,y+30],[0,y+20]],(x,yy)=>Math.abs(x)>21?(s<0?5:3):s<0?6:5,{hi:2});
 for(const s of SD){mp(L,s,[[5,y-4],[27,y-17],[29,y-5],[23,y+6],[9,y+6]],0,{hi:0});mp(L,s,[[9,y-1],[24,y-10],[23,y-3],[18,y+3],[11,y+3]],-Z[6],{hi:0,out:0});mp(L,s,[[13,y-1],[21,y-6],[19,y],[14,y+1]],-Z[7],{hi:0,out:0});mp(L,s,[[2,y-12],[29,y-27],[31,y-17],[7,y-2]],s<0?7:6,{hi:0});mp(L,s,[[20,y+8],[30,y+4],[28,y+20],[17,y+30]],s<0?4:3,{hi:2});}
 P(L,[[-6,y-14],[6,y-14],[12,y+8],[9,y+24],[0,y+42],[-9,y+24],[-12,y+8]],(x)=>x<-3?8:x<4?7:5,{hi:0});P(L,[[-1,y-8],[1,y-8],[1,y+22],[-1,y+22]],4,{hi:0,out:0});
 ring(L,146,64,17,19,1,st===2);ring(L,180,44,11,12,1,st===2);if(st===2)M.spark(L,[0,150],16,21);
}
// 뒷모습 (추격). st 0 = 등의 마지막 동력셀, 1 = 셀이 부서지고 코어가 드러남
function back(L,st,b){bank=b;
 const V=[[196,-150,1.5,150],[196,-134,1.27,162],[188,-117,1.05,166],[175,-101,.85,162],[158,-87,.67,156],[138,-75,.5,148],[116,-64,.34,138],[94,-52,.18,124]];
 wings(L,V,[[42,-76],[104,-84],[188,-146]],58,st);
 const k=st?.55:1;jet(L,1,[0,122],0,20,150*k);for(const s of SD)jet(L,s,[34,122],.14,12,(s<0?92:78)*(st?.6:1));
 for(const s of SD){cyl(L,s,[24,58],.14,0,46,13,14,3);cyl(L,s,[24,58],.14,8,14,16,16,5);cyl(L,s,[24,58],.14,44,64,11,15,2);stump(L,s,[70,78],.36,20,72,s>0?5:9);limb(L,s,[26,62],[56,46],6,5,3);joint(L,s,[56,44],7);}
 cyl(L,1,[0,70],0,0,40,16,17,4);cyl(L,1,[0,70],0,38,56,14,20,2);
 for(const s of SD)limb(L,s,[28,10],[22,58],5,5,2);
 for(const [y,w,t] of [[44,21,3],[30,24,4],[16,28,3]])P(L,[[-w,y-6],[w,y-6],[w-4,y+11],[-w+4,y+11]],(x)=>x<-w*.4?t+1:x<w*.45?t:t-1,{hi:2});
 P(L,[[-30,56],[30,56],[22,80],[-22,80]],(x)=>x<-9?5:x<10?4:3,{hi:2});
 // 뒤통수와 볏
 const y=-134;crest(L,[0,y-14],4);for(const s of SD)limb(L,s,[12,-112],[18,-88],6,7,2);
 P(L,[[-14,y-34],[14,y-34],[28,y-14],[28,y+10],[16,y+28],[-16,y+28],[-28,y+10],[-28,y-14]],(x)=>x<-12?5:x<12?4:3,{hi:2});P(L,[[-6,y-38],[6,y-38],[8,y+20],[-8,y+20]],(x)=>x<-1?7:5,{hi:2});
 for(const j of [0,1])for(const s of SD)mp(L,s,[[13,y-8+j*14],[25,y-10+j*14],[24,y-1+j*14],[13,y+1+j*14]],2,{hi:0});
 // 등판
 P(L,[[-12,-116],[12,-116],[16,-60],[-16,-60]],2,{hi:1});for(const s of SD)mp(L,s,[[48,-102],[80,-98],[92,-84],[84,-62],[58,-56]],s<0?5:4,{hi:2});
 for(const s of SD){mp(L,s,[[2,-96],[32,-100],[58,-80],[54,-40],[38,6],[22,20],[2,22]],(x)=>Math.abs(x)>36?(s<0?4:2):3,{hi:2});mp(L,s,[[30,-92],[54,-78],[50,-50],[34,-40]],s<0?6:5,{hi:2});mp(L,s,[[32,-32],[48,-42],[36,2],[24,12]],s<0?5:4,{hi:2});}
 if(!st){P(L,[[-27,-88],[27,-88],[31,-80],[31,6],[25,14],[-25,14],[-31,6],[-31,-80]],1,{hi:1});cell(L,1,[0,-36],0,24,88);for(const s of SD)for(const v of [-62,-14])mp(L,s,[[20,v-4],[33,v-6],[33,v+6],[20,v+4]],5,{hi:2});}
 else{core(L,[0,-36],30,1);for(const s of SD){mp(L,s,[[34,-74],[46,-90],[56,-84],[44,-58]],6,{hi:2});mp(L,s,[[34,2],[44,-14],[54,-2],[42,18]],5,{hi:2});}P(L,[[-20,-84],[-6,-78],[4,-88],[18,-80],[22,-92],[-24,-92]],2,{hi:1});M.spark(L,rot([-30,-70]),16,31);M.spark(L,rot([32,2]),16,33);}
 bank=0;}
const streak=(L)=>{for(let i=0;i<46;i++){const x=Math.round((h2(i,41)-.5)*W),y=Math.round(h2(i,42)*H-cv.CY),l=20+h2(i,43)*56;for(let j=0;j<l;j++)put(L,x,y+j,S[j<l*.4?1:2]);}};
const scene={'1-fight':L=>front(L,0),'2-core':L=>front(L,2),'3-chase':L=>{streak(L);back(L,0,.2);},'4-pierce':L=>{streak(L);back(L,1,-.14);}};
module.exports={front,back,scene};
if(require.main===module){const sheet=new Uint8Array(W*2*H*2*4);Object.keys(scene).forEach((k,i)=>{const L=cv.layer();scene[k](L);F.ship(cv,L,[cv.CX-190,cv.CY+(i<2?178:205)],0);X.png(OUT+`bird-c2-${k}.png`,W*2,H*2,shot(L));const p=shot(L,1),x0=(i&1)*W,y0=(i>>1)*H;for(let y=0;y<H;y++)sheet.set(p.subarray(y*W*4,(y+1)*W*4),((y0+y)*W*2+x0)*4);});X.png(OUT+'bird-c2-all.png',W*2,H*2,sheet);console.log('ok');}
