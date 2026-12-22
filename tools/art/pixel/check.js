// 그림 검수: 좌우 대칭과 연결 위치를 잰다   (실행: node tools/art/pixel/check.js)
const X=require('./pix.js'),F=require('./fx.js'),O=require('./observer.js');
let bad=0;const say=(n,v,lim,u='')=>{const f=v>lim;if(f)bad++;console.log((f?'어긋남 ':'맞음   ')+n+': '+(+v.toFixed(2))+u+' (허용 '+lim+u+')');};
const B=O.cv,W=B.W,H=B.H,parts=p=>Object.fromEntries(O.assemble(p||{}));
// 세로축 ax(칸 경계 좌표)로 접었을 때 어긋난 칸의 비율 %
const fold=(L,w,h,ax,M=L)=>{let n=0,m=0;for(let y=0;y<h;y++)for(let x=0;x<w;x++){if(!L[y*w+x])continue;n++;const k=2*ax-1-x;if(k<0||k>=w||!M[y*w+k])m++;}return n?m/n*100:100;};
const box=(L,w,h)=>{let a=1e9,b=-1,c=1e9,d=-1;for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(L[y*w+x]){a=Math.min(a,x);b=Math.max(b,x);c=Math.min(c,y);d=Math.max(d,y);}return[a,b+1,c,d+1];};
const mid=(L,w,h)=>{const b=box(L,w,h);return[(b[0]+b[1])/2,(b[2]+b[3])/2];};
const G=parts();
for(const n of ['cloak','legs','torso','core','head'])say('관측자 '+n+' 좌우 대칭',fold(G[n],W,H,B.CX),1.5,'%');
// 뼈색 장식 선은 색까지 짝이 맞아야 한다 (한 칸 밀리면 한쪽만 점선으로 끊긴다)
{const Z=G.torso.map(c=>X.R.bone.includes(c)?1:0);say('가슴 금색 선 좌우 대칭',fold(Z,W,H,B.CX),1.5,'%');}
for(const n of ['cannon','pauldron'])say('관측자 '+n+' 좌우 짝',Math.max(fold(G[n+'_l'],W,H,B.CX,G[n+'_r']),fold(G[n+'_r'],W,H,B.CX,G[n+'_l'])),1.5,'%');
{const L=G.shield,m=mid(L,W,H),u=[B.CX+-607*X.K/2,B.CY-1040*X.K/2];say('방패 좌우 대칭',fold(L,W,H,m[0]),1.5,'%');say('방패 중심과 판정 중심 거리',Math.hypot(m[0]-u[0],m[1]-u[1]),1.5,'도트');}
{const a=97.8*Math.PI/180,t=[840+Math.cos(a)*890,-2050+Math.sin(a)*890].map(v=>v*X.K/2);let far=0;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(G.sword[y*W+x])far=Math.max(far,(x+.5-B.CX-840*X.K/2)*Math.cos(a)+(y+.5-B.CY+2050*X.K/2)*Math.sin(a));say('칼끝과 게임 칼끝 거리',Math.abs(far-890*X.K/2),1.5,'도트');}
{const b=box(G.halo,W,H);say('광륜 중심',Math.hypot((b[0]+b[1])/2-B.CX,b[2]-(B.CY-(2485+860)*X.K/2)+6),2.5,'도트');}
// 탄·이펙트: 중심이 맞는지, 좌우·상하로 접히는지
const w=160,e=new X.Canvas(w,w,0,0,1),one=f=>{const L=e.layer();f(L);return L;},C=[80,80],T=(L)=>{const M=new Uint8Array(w*w);for(let y=0;y<w;y++)for(let x=0;x<w;x++)M[x*w+y]=L[y*w+x];return M;};
const round=(n,f)=>{const L=one(f),m=mid(L,w,w);say(n+' 대칭',Math.max(fold(L,w,w,m[0]),fold(T(L),w,w,m[1])),3,'%');say(n+' 중심',Math.hypot(m[0]-80.5,m[1]-80.5),1,'도트');};
round('금색 탄',L=>F.bolt(e,L,C));round('작은 탄',L=>F.small(e,L,C));round('내 탄',L=>F.bolt(e,L,C,'cyan'));round('대형 포탄',L=>F.shell(e,L,C));
// 파동은 일부러 일렁이는 고리라 접어 보지 않는다. 각도별 심의 평균 반지름으로 원의 중심이 밀렸는지만 본다
{const L=one(L=>F.wave(e,L,C,50,1)),core=X.R.violet.slice(3);let sx=0,sy=0,n=0,sr=0;for(let a=0;a<360;a++){const c=Math.cos(a*Math.PI/180),s=Math.sin(a*Math.PI/180);let m=0,q=0;for(let r=45;r<=55;r+=.5)if(core.includes(L[Math.floor(80.5+s*r)*w+Math.floor(80.5+c*r)])){m+=r;q++;}if(q){m/=q;sx+=m*c;sy+=m*s;sr+=m;n++;}}say('파동 고리 끊긴 각도',360-n,0,'도');say('파동 고리 중심',Math.hypot(sx,sy)*2/n,1,'도트');say('파동 고리 반지름 차이',Math.abs(sr/n-50),1,'도트');}
for(const r of [35,27,18,10])round('조준경 '+r,L=>F.reticle(e,L,C,r,0));
{const L=one(L=>F.ship(e,L,C,0)),m=mid(L,w,w);say('기체 좌우 대칭',fold(L,w,w,m[0]),0,'%');const M=one(L=>F.flame(e,L,C,0,10)),k=mid(M,w,w);say('기체와 불꽃 중심 차이',Math.abs(m[0]-k[0]),.5,'도트');say('불꽃 좌우 대칭',fold(M,w,w,k[0]),3,'%');}
console.log(bad?`어긋난 항목 ${bad}개`:'모두 맞음');process.exitCode=bad?1:0;
