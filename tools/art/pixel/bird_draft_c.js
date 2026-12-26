// 시안 C — 분리익 새: 떨어져 떠 있는 장갑판을 빛의 선으로 이어 새 모양을 이룬 첨단 병기. 꼬리는 고리형 가속기
const M=require('./bird_draft_lib.js'),{poly,part,blade,jet,spark,smoke,sq,mir,put,hl,vl,turn,SD,I,S,E,Z,h2}=M;
const beam=(L,p,q,w=1)=>{const n=Math.ceil(Math.max(Math.abs(q[0]-p[0]),Math.abs(q[1]-p[1])));for(let i=0;i<=n;i++){const x=p[0]+(q[0]-p[0])*i/n,y=p[1]+(q[1]-p[1])*i/n;for(let d=-w;d<=w;d++){const v=Math.abs(q[0]-p[0])>Math.abs(q[1]-p[1]);put(L,x+(v?0:d),y+(v?d:0),d?Z[3]:Z[7]);}}};
// 날개판: 두꺼운 칼 모양. 안쪽 끝에 빛 단자, 가운데 홈에 빛줄
const vane=(L,s,c,a,l,w,t)=>{part(L,s,c,a,[[-w*.3,0],[w*.22,-6],[w*.5,l*.2],[w*.46,l*.72],[w*.08,l],[-w*.34,l*.8],[-w*.5,l*.3]],(u,v)=>{if((v|0)===Math.round(l*.3)||(v|0)===Math.round(l*.64))return 0;if((v|0)===Math.round(l*.3)+1||(v|0)===Math.round(l*.64)+1)return t+2;return u>w*.24?t+2:u>-w*.12?t+1:t-1;},{hi:2});
 part(L,s,c,a,[[-w*.1,l*.36],[w*.08,l*.36],[w*.08,l*.6],[-w*.1,l*.6]],0,{hi:0});part(L,s,c,a,[[-w*.03,l*.39],[w*.03,l*.39],[w*.03,l*.57],[-w*.03,l*.57]],-Z[6],{hi:0,out:0});};
const lp=(s,c,a,u,v)=>turn([c[0]*s,c[1]],a*s,[[u*s,v]])[0];
// 고리: 원근으로 눕힌 타원을 조각으로 나눈 가속기. half=0 뒤쪽 반, 1 앞쪽 반
const ring=(L,y,rx,ry,th,half,bk)=>{const n=12;for(let i=0;i<n;i++){const a0=(i+.07)/n*Math.PI*2,a1=(i+.93)/n*Math.PI*2,m=(a0+a1)/2;if((Math.sin(m)>0)!==(half===1))continue;let o=[0,0],r=0;if(bk){if([1,3,8].includes(i))continue;const k=h2(i,3);o=[Math.cos(m)*(8+k*22),Math.sin(m)*10+k*26];r=(k-.5)*.9;}
  const q=[];for(let j=0;j<=5;j++){const a=a0+(a1-a0)*j/5;q.push([Math.cos(a)*rx,Math.sin(a)*ry-th/2]);}for(let j=5;j>=0;j--){const a=a0+(a1-a0)*j/5;q.push([Math.cos(a)*rx,Math.sin(a)*ry+th/2]);}
  const cx=Math.cos(m)*rx,cy=Math.sin(m)*ry,pts=q.map(([x,yy])=>{const u=x-cx,v=yy-cy;return [cx+u*Math.cos(r)-v*Math.sin(r)+o[0],y+cy+u*Math.sin(r)+v*Math.cos(r)+o[1]];});
  poly(L,pts,(half?(m>Math.PI/2?5:4):2),{hi:half?2:1});if(half&&!bk)for(let d=-3;d<=3;d++)put(L,cx+d,y+cy,Z[d&&Math.abs(d)>1?5:7]);}};
M.D.birdC=(L,pose)=>{const ch=pose!=='hover',bk=pose==='broken',y0=ch?-26:0;
 // [밑동 x,y, 각도, 길이, 폭]
 // 날개뼈대 대신 큰 앞판(어깨→손목)이 떠 있고, 그 바깥으로 판 일곱이 부채꼴로 이어진다
 const V=ch?[[118,-122,.17,250,34],[108,-104,.14,236,34],[96,-84,.115,218,33],[84,-62,.09,198,32],[72,-40,.07,176,31],[62,-20,.05,150,29],[52,0,.03,122,27]]:[[214,-128,1.98,168,38],[214,-110,1.66,186,40],[204,-90,1.34,194,40],[182,-70,1.04,190,40],[154,-54,.78,176,38],[124,-42,.52,156,36],[94,-32,.3,130,32]];
 const K=ch?[[66,-104,.3,150,44]]:[[50,-52,1.98,196,50]];
 const ry=ch?132:140,rx=ch?52:66;
 const hub=[24,-34+y0];
 for(const s of SD){for(const v of V){const c=[v[0],v[1]+y0];beam(L,[hub[0]*s,hub[1]],lp(s,c,v[2],0,4));}
  for(let i=0;i<V.length-1;i++){const f=.66,p=lp(s,[V[i][0],V[i][1]+y0],V[i][2],0,V[i][3]*f),q=lp(s,[V[i+1][0],V[i+1][1]+y0],V[i+1][2],0,V[i+1][3]*f);beam(L,p,q,0);}}
 ring(L,ry+y0,rx,17,20,0,bk);if(!ch)ring(L,ry+34+y0,rx*.68,11,13,0,bk);
 if(!bk){jet(L,1,[0,98+y0],0,ch?26:17,ch?164:108);}else{jet(L,1,[0,98+y0],-.25,13,64);smoke(L,[-6,150+y0],6,11);}
 for(const s of SD){for(let i=V.length-1;i>=0;i--){const v=V[i];vane(L,s,[v[0],v[1]+y0],v[2],v[3],v[4],i&1?3:4);}
  for(let i=K.length-1;i>=0;i--){const v=K[i];vane(L,s,[v[0],v[1]+y0],v[2],v[3],v[4],5);}
  if(!bk)for(let i=0;i<2;i++)vane(L,s,[20+i*13,84-i*20+y0],(ch?.12:.3)+i*(ch?.1:.3),ch?70-i*8:74-i*10,22,4-i);}
 // 몸통: 위아래로 갈라진 마름모 세 덩이, 사이로 빛
 beam(L,[0,-120+y0],[0,104+y0],3);
 poly(L,[[-15,58+y0],[15,58+y0],[20,74+y0],[11,108+y0],[-11,108+y0],[-20,74+y0]],(x)=>x<-4?4:x<6?3:2,{hi:2});
 for(const s of SD){poly(L,mir([[3,-74+y0],[30,-88+y0],[52,-52+y0],[44,4+y0],[22,46+y0],[3,56+y0]],s),(x,y)=>{const u=Math.abs(x);return u>30?(s<0?5:4):(s<0?4:3);},{hi:2});poly(L,mir([[12,-52+y0],[28,-60+y0],[40,-42+y0],[34,-6+y0],[12,14+y0]],s),s<0?3:2,{hi:0});poly(L,mir([[18,-46+y0],[27,-51+y0],[34,-40+y0],[30,-10+y0],[18,2+y0]],s),s<0?5:4,{hi:2});}
 poly(L,[[0,-38+y0],[13,-18+y0],[0,6+y0],[-13,-18+y0]],5,{hi:2});poly(L,[[0,-30+y0],[8,-18+y0],[0,-3+y0],[-8,-18+y0]],-Z[6],{hi:0});
 // 머리: 부리 모양의 쐐기 + 떠 있는 볏 판
 const hy=-118+y0;for(const s of SD){part(L,s,[16,hy+2],ch?.5:2.55,[[-6,0],[6,-3],[8,24],[1,ch?46:62],[-6,26]],s<0?4:3,{hi:2});part(L,s,[25,hy+18],ch?.62:2.2,[[-5,0],[5,-2],[6,18],[0,ch?34:46],[-5,20]],3,{hi:2});}
 poly(L,[[0,hy-62],[9,hy-34],[24,hy-14],[22,hy+14],[9,hy+30],[-9,hy+30],[-22,hy+14],[-24,hy-14],[-9,hy-34]],(x)=>x<-8?6:x<2?5:x<10?4:3,{hi:2});vl(L,0,hy-36,hy+28,I[1]);
 // 떠 있을 땐 앞을 보는 맹금 얼굴(눈 + 아래로 굽은 부리), 추격 땐 뒷모습이라 옆 눈빛만
 if(ch){for(const s of SD)poly(L,mir([[12,hy-22],[20,hy-15],[21,hy-2],[13,hy-10]],s),-Z[7],{hi:0});poly(L,[[-5,hy-28],[5,hy-28],[6,hy+22],[-6,hy+22]],6,{hi:2});}
 else{for(const s of SD){poly(L,mir([[5,hy-9],[23,hy-19],[22,hy-8],[9,hy+2]],s),0,{hi:0});poly(L,mir([[9,hy-7],[20,hy-14],[19,hy-9],[11,hy-2]],s),-Z[7],{hi:0,out:0});}
  poly(L,[[-7,hy-10],[7,hy-10],[13,hy+8],[9,hy+28],[0,hy+46],[-9,hy+28],[-13,hy+8]],(x)=>x<-3?8:x<4?7:5,{hi:0});vl(L,0,hy-6,hy+30,I[4]);}
 ring(L,ry+y0,rx,17,20,1,bk);if(!ch)ring(L,ry+34+y0,rx*.68,11,13,1,bk);
 if(bk){spark(L,[-40,ry+y0],16,4);spark(L,[44,ry+8+y0],16,8);}
};
