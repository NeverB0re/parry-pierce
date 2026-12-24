// 결계 위성 외형 시안 A·B·C → design/pixel/satellite-draft-<a|b|c>-<closed|crack|open>.png(플레이 합성), satellite-draft-compare.png
// 실행: node tools/art/pixel/satellite_draft.js [a|b|c]
// 1칸 = 1도트 = 게임 1/0.27 유닛. 코어·결계·고리 궤적은 satellite.gd 값 × 0.27 이라 판정과 그대로 맞는다.
const path=require('path'),X=require('./pix.js'),F=require('./fx.js'),K=require('./kraken_draft.js');
const {R,cl,plot}=X,{at,shape,rod,round,ball,ringA,stud,dots,walk,cv}=K;
const OUT=path.join(__dirname,'../../../design/pixel/'),PI=Math.PI,TAU=PI*2,SD=[-1,1];
const I=R.iron,C=R.cyan,G=R.gem,S=R.steel,E=R.ember,V=R.violet,LX=-.46,LY=-.89;
const O=[0,-526],BR=63.5,RR=[151,216,286],T0=3.0;
const Z=at(O),ID=at([0,0]);                       // Z: 코어를 원점으로 보는 자리
const pol=(a,r)=>[Math.cos(a)*r,Math.sin(a)*r],lit=a=>Math.cos(a)*LX+Math.sin(a)*LY;
const rel=p=>[p[0]+O[0],p[1]+O[1]];
const mir=(q,s)=>q.map(([x,y])=>[x*s,y]);
const ln=(L,q,c,o)=>X.line(cv,L,q.map(Z.f),c,{keep:0,...o});
const st=(L,x,y)=>stud(L,rel([x,y]));
// 판: 왼쪽 위 빛. t = 밝기 단계
const pl=(L,q,t,o={})=>shape(L,o.tf||Z,q,typeof t==='function'?t:(()=>I[cl(t,1,8)]),{hi:1,lo:1,...o});
const pl0=pl;
const lamp=(L,x,y,c=G)=>dots(L,rel([x,y]),['oooo','oabo','oooo'],{o:I[0],a:c[4],b:c[3]});
// ---- 고리 궤적 (satellite.gd ring_point 와 같은 식) ----
const flat=(k,t)=>.3+.22*Math.sin(t*(.25+.1*k)+k*1.3),rot=(k,t)=>k*.5+Math.sin(t*.13+k)*.3,SPIN=[.35,-.22,.14];
const rp=(k,a,t=T0)=>{const x=Math.cos(a)*RR[k],y=Math.sin(a)*RR[k]*flat(k,t),q=rot(k,t);return rel([x*Math.cos(q)-y*Math.sin(q),x*Math.sin(q)+y*Math.cos(q)]);};
const node=(i,t=T0)=>({p:rp(2,t*SPIN[2]+i*TAU/10,t),a:((t*SPIN[2]+i*TAU/10)%TAU+TAU)%TAU});
// 장갑 마디를 이은 고리. back = 뒤쪽 절반(어둡다)
function track(L,k,n,w,back,o={}){const a0=back?PI:0,q=[];for(let i=0;i<=160;i++)q.push(rp(k,a0+PI*i/160));
 rod(L,ID,q,w*.32,'iron',back?1:2,{});const p=walk(q,n);
 for(let i=0;i<n;i++){const a=p[i],b=p[i+1],l=Math.hypot(b[0]-a[0],b[1]-a[1]),an=Math.atan2(b[1]-a[1],b[0]-a[0]),tf=at([(a[0]+b[0])/2,(a[1]+b[1])/2],an),h=l/2-.6,li=-Math.sin(an)*LX+Math.cos(an)*LY,t=back?2:4;
  shape(L,tf,[[-h,-w*.6],[-h+3,-w],[h-3,-w],[h,-w*.6],[h,w*.6],[h-3,w],[-h+3,w],[-h,w*.6]],(x,y)=>{const f=y/w*Math.sign(li||1);return I[t+(f>.3?1:f<-.4?-1:0)];},{hi:back?0:1,lo:0});
  if(!back&&i%(o.st||2)===0)stud(L,tf.f([0,0]));}}
// 발사 노드 (금색을 쓰지 않는다)
function nodes(L,back,style,glow=-1){for(let i=0;i<10;i++){const n=node(i);if((n.a>PI)!==back)continue;const g=i===glow,c=n.p,t=back?2:3;
 if(style===1){const m=rp(2,n.a+.02),an=Math.atan2(m[1]-c[1],m[0]-c[0]),tf=at(c,an);   // 떠다니는 요격기
  for(const s of SD)shape(L,tf,mir([[-4,-3],[-15,-13],[-3,-12],[9,-3]],1).map(([x,y])=>[x,y*s]),I[t+1+(s<0?1:0)],{hi:back?0:1});
  shape(L,tf,[[-11,-4],[4,-5],[14,0],[4,5],[-11,4]],I[t+1],{hi:back?0:1});}
 else{round(L,c,10,(x,y,d)=>d>9?I[0]:d>6?I[cl(t+(lit(Math.atan2(y,x))>.4?2:lit(Math.atan2(y,x))<-.4?0:1),1,7)]:I[0]);}
 round(L,c,style===1?3.5:5,(x,y,d)=>d>(style===1?2.6:4)?G[0]:G[g?5:back?1:x+y<0?3:2]);}}
// ---- 코어: 여섯모 결정 ----
function core(L,open,r=17){round(L,O,r+9,(x,y,d)=>d>r+8?I[0]:d>r+5?I[cl(4+Math.round(lit(Math.atan2(y,x))*1.6),2,6)]:I[0]);
 const h=k=>[0,1,2,3,4,5].map(i=>pol(PI/6+i*PI/3,k)),b=open?1:0;
 shape(L,Z,h(r+1),(x,y)=>{const a=((Math.atan2(y,x)-PI/6)%TAU+TAU)%TAU,i=Math.floor(a/(PI/3)),v=lit(PI/6+(i+.5)*PI/3);return C[v>.6?3+b:v>0?2+b:v>-.6?1+b:1+b];},{o:C[0],hi:0,lo:0});
 shape(L,Z,h(r*.52),()=>C[open?5:3],{o:C[open?4:2],hi:0,lo:0});}
// ---- 결계: 육각 그물이 씌워진 둥근 막 ----
const hexes=(()=>{const o=[],s=15;for(let q=-5;q<=5;q++)for(let r=-5;r<=5;r++){const c=[s*1.732*(q+r/2),s*1.5*r];if(Math.hypot(...c)<72)o.push(c);}return {o,s};})();
const bulge=p=>{const d=Math.hypot(...p),m=Math.min(d/72,1);return d<.01?p:[p[0]/d*BR*Math.sin(m*PI/2),p[1]/d*BR*Math.sin(m*PI/2)];};
function barrier(L,cr=0){
 round(L,O,BR,(x,y,d)=>d>BR-1.1?G[lit(Math.atan2(y,x))>.35?5:4]:d>BR-3?G[3]:d>BR-6?G[2]:d>BR-11?G[1]:0);
 for(const c of hexes.o){const v=[0,1,2,3,4,5].map(i=>{const p=pol(PI/6+i*PI/3,hexes.s);return bulge([c[0]+p[0],c[1]+p[1]]);});for(let i=0;i<3;i++){const a=v[i],b=v[i+1],d=Math.hypot((a[0]+b[0])/2,(a[1]+b[1])/2);if(d<BR-4)ln(L,[a,b],G[d>44?3:2]);}}
 // 왼쪽 위 반사광
 const arc=[];for(let i=0;i<=20;i++)arc.push(pol(-PI*.88+i/20*.62,BR-8));ln(L,arc,G[5],{w:2});
 // 금: 본줄기 하나에서 가지 둘이 갈라진다
 const ck=[[-2.2,1],[.35,2],[1.9,3]];for(let n=0;n<cr;n++){const [a,sd]=ck[n],J=(i,k)=>(X.h2(i,sd,k)-.5),m=[];for(let i=0;i<=6;i++)m.push(pol(a+J(i,6)*.42,BR-1+(20-BR)*i/6));
  const br=[[1,.5,2],[3,-.55,3]].map(([i,d,k])=>{const p=m[i],e=Math.atan2(m[i+1][1]-p[1],m[i+1][0]-p[0])+d*1.5,q=[p];for(let j=1;j<=k;j++){const l=q[j-1];q.push([l[0]+Math.cos(e+J(j,9)*1.1)*8,l[1]+Math.sin(e+J(j,9)*1.1)*8]);}return q;});
  for(const [q,w] of [[br[0],1],[br[1],1],[m,2]])ln(L,q,G[0],{w:w+2,dx:-1});for(const [q,w] of [[br[0],1],[br[1],1],[m,2]])ln(L,q,G[5],{w});}}
// 깨져 벌어진 여섯 조각
function broken(L,gap=27){for(let i=0;i<6;i++){const a=i*PI/3,tf=at(rel(pol(a,gap))),q=[];for(let j=0;j<=10;j++)q.push(pol(a-.44+j/10*.88,BR));for(const [r,d] of [[52,.36],[55,.2],[46,.08],[53,-.08],[49,-.24],[54,-.4]])q.push(pol(a+d,r));
 shape(L,tf,q,(x,y)=>{const d=Math.hypot(x,y);return G[d>BR-4?4:d>BR-8?2:1];},{o:G[0],hi:0,lo:0});}}

// ==== A: 천구 감옥 — 거대한 멍에가 자이로를 붙들고, 여섯 갈고리가 코어를 문다 ====
const A={name:'a',back(L){track(L,2,20,9,true);nodes(L,true,0);track(L,0,16,8,true);},body(L,m){
 // 방열 날개 (벽 밖까지)
 for(const s of SD){for(let i=0;i<6;i++){const y=-92+i*32,x1=318+(i%2?14:26)-Math.abs(i-2.5)*9;pl(L,mir([[240,y+6],[250,y],[x1+36,y],[x1+24,y+25],[250,y+25],[240,y+19]],s),()=>I[s<0?3:2],{hi:1});ln(L,mir([[270,y+15],[x1+20,y+15]],s),I[1]);}
  rod(L,Z,mir([[200,0],[262,0]],s),13,'iron',s<0?3:2,{hi:1});for(const y of [-1,1])rod(L,Z,mir([[222,y*8],[258,y*74]],s),5,'iron',s<0?3:2,{hi:1});
  rod(L,Z,mir([[258,-112],[258,112]],s),6,'iron',3,{hi:1});for(let y=-100;y<=100;y+=40)st(L,s*258,y);}
 // 멍에: 위 덩어리 + 양팔
 const arm=s=>{const o=[],i=[];for(let k=0;k<=9;k++){const a=-PI/2+k/9*PI/2*1.0;o.push([Math.cos(a)*232,Math.sin(a)*(238)]);i.push([Math.cos(a)*172,Math.sin(a)*170]);}
  for(let k=0;k<9;k++){const a=-PI/2+(k+.5)/9*PI/2,v=lit(s<0?PI-a:a),t=3+(v>.75?1:v<.1?-1:0);pl(L,mir([o[k],o[k+1],i[k+1],i[k]],s),(x,y)=>{const e=Math.hypot(x/232,y/238);return I[t+(e>.93?1:e<.79?-1:0)];},{hi:1});
   const n=[(Math.cos(a)*204),Math.sin(a)*207];if(k%2)lamp(L,s*n[0],n[1]);else{st(L,s*(n[0]+8),n[1]-10);st(L,s*(n[0]-8),n[1]+10);}}};
 pl(L,[[-120,-434],[120,-434],[104,-300],[70,-205],[-70,-205],[-104,-300]],(x,y)=>I[(x<-52?4:x>52?2:3)],{hi:1});
 for(const x of [-52,52])ln(L,[[x*1.5,-433],[x*1.35,-300],[x,-207]],I[0]);
 for(const y of [-392,-346,-300,-262])ln(L,[[-112,y],[112,y]],I[1],{gap:.0});
 for(const s of SD){for(let y=-410;y<-220;y+=38){st(L,s*62,y);}pl(L,mir([[96,-330],[172,-372],[186,-344],[128,-270],[86,-250]],s),s<0?5:3);pl(L,mir([[106,-434],[190,-434],[172,-392],[104,-352]],s),s<0?4:2);}
 arm(-1);arm(1);
 pl(L,[[-46,-250],[46,-250],[58,-214],[34,-158],[-34,-158],[-58,-214]],x=>I[x<-18?5:x>18?3:4]);ln(L,[[-18,-248],[-18,-160]],I[1]);ln(L,[[18,-248],[18,-160]],I[1]);for(const s of SD){st(L,s*34,-228);st(L,s*26,-172);}
 for(let i=0;i<3;i++)lamp(L,0,-232+i*16);
 // 축 + 베어링
 for(const s of SD){rod(L,Z,[[s*108,0],[s*180,0]],11,'iron',3,{hi:1});for(const x of [126,144])pl(L,mir([[x,-15],[x+9,-15],[x+9,15],[x,15]],s),s<0?5:4);
  const c=rel([s*202,0]);round(L,c,41,(x,y,d)=>{const v=lit(Math.atan2(y,x));return d>40?I[0]:d>30?I[v>.4?6:v<-.4?3:4]:d>29?I[0]:I[2];});for(let i=0;i<8;i++)stud(L,[c[0]+Math.cos(i*PI/4+.39)*35,c[1]+Math.sin(i*PI/4+.39)*35]);ball(L,c,24,3);round(L,c,9,(x,y,d)=>d>8?I[0]:d>5?G[1]:G[2]);}
 // 아래 추 (목걸이 뒤에서 나온다)
 pl(L,[[-26,96],[26,96],[20,146],[9,190],[0,212],[-9,190],[-20,146]],x=>I[x<-7?5:x>7?3:4]);ln(L,[[0,118],[0,204]],I[1]);lamp(L,0,134);
 // 여섯 갈고리가 달린 장갑 목걸이
 const N=12;for(let i=0;i<N;i++){const a=(i+.5)*TAU/N,h=PI/N-.012,v=lit(a),q=[[-h,88],[h,88],[h,109],[h*.62,113],[-h*.62,113],[-h,109]].map(([d,r])=>pol(a+d,r));pl(L,q,(x,y)=>{const d=Math.hypot(x,y);return I[cl(4+(v>.45?1:v<-.45?-1:0)+(d<96?-1:0),1,7)];});st(L,...pol(a,104));}
 // 갈고리
 const w=m==='open'?26:0;for(let i=0;i<6;i++){const a=PI/6+i*PI/3,v=lit(a),t=v>.4?5:v<-.4?3:4,tf=at(rel(pol(a,w)),a);
  shape(L,tf,[[96,-17],[108,-12],[108,12],[96,17],[78,15],[60,10],[30,5],[24,0],[30,-5],[60,-10],[78,-15]],(x,y)=>I[t+(Math.abs(y)<2.2&&x<92?-2:y*(-Math.sin(a)*LX+Math.cos(a)*LY)>0?1:0)],{hi:1});stud(L,tf.f([98,-8]));stud(L,tf.f([98,8]));}
},
 mid(L){track(L,0,16,8,false);track(L,2,20,9,false);},
 front(L){nodes(L,false,0,3);}};

// ==== B: 밤나방 — 태양전지 깃을 겹겹이 편 기계 나방, 가슴에 코어 ====
function feather(L,s,o,a,l,w,t){const tf=at(rel([o[0]*s,o[1]]),s>0?a:PI-a),k=s>0?1:-1,q=[[0,-6],[l*.16,-w*.42],[l*.8,-w*.5],[l,-w*.12],[l*.93,w*.36],[l*.2,w*.46],[0,7]].map(([x,y])=>[x,y*k]);
 shape(L,tf,q,(x,y)=>{y*=k;const u=x/l;if(y<-w*.5+ (w*.13)+3||y<-w*.24&&u<.14)return I[t+2];const c=Math.floor((x-l*.15)/16),r=y>w*.04?1:0;if(x<l*.15)return I[t];const gx=(x-l*.15)%16,gy=Math.abs(y-w*.04);if(gx<1.1||gy<.6)return S[0];return S[cl(t-1+(c%3===1&&r?1:0),1,4)];},{hi:1,lo:0});
 stud(L,tf.f([l*.09,0]));}
const B={name:'b',back(L){nodes(L,true,1);},body(L){
 for(const s of SD){const t=s<0?3:2;
  for(const [a,l,w] of [[.92,150,40],[.62,186,44],[.33,214,46]])feather(L,s,[62,26],a,l,w,t-1);
  for(const [a,l,w] of [[-1.12,300,62],[-.86,318,62],[-.6,326,62],[-.34,322,60],[-.09,300,56]])feather(L,s,[66,-34],a,l,w,t);
  rod(L,Z,mir([[58,-40],[96,-86],[126,-150],[140,-226]],s),v=>12-6*v,'iron',s<0?5:4,{hi:1});for(const p of [[96,-86],[126,-150]]){const c=rel([p[0]*s,p[1]]);ringA(L,c,4,10,I,4);round(L,c,4,(x,y,d)=>d>3?I[0]:G[2]);}}
 // 배: 겹친 마디
 for(let i=6;i>=0;i--){const y=84+i*20,w=40-i*4.6;pl(L,[[-w,y-14],[w,y-14],[w+2,y+4],[w*.5,y+14],[0,y+18],[-w*.5,y+14],[-w-2,y+4]],x=>I[x<-w*.35?4:x>w*.35?2:3]);if(i<6)lamp(L,0,y+6);}
 pl(L,[[-6,218],[6,218],[3,246],[0,262],[-3,246]],4);
 // 머리: 투구 + 빗살 더듬이
 for(const s of SD){const q=X.bez([14,-176],[40,-250],[118,-300],null,14);for(let i=2;i<14;i++){const p=q[i],n=[(q[i][1]-q[i-1][1]),-(q[i][0]-q[i-1][0])],d=Math.hypot(...n),h=20*Math.sin(i/14*PI*.9)+4;for(const z of SD)rod(L,Z,mir([p,[p[0]+n[0]/d*h*z+4,p[1]+n[1]/d*h*z-6]],s),1.4,'iron',4,{});}rod(L,Z,mir(q,s),v=>4.5-2.5*v,'iron',s<0?6:5,{});}
 for(let i=0;i<3;i++)pl(L,[[-24-i*3,-106+i*9],[24+i*3,-106+i*9],[28+i*3,-94+i*9],[-28-i*3,-94+i*9]],x=>I[x<-10?4:x>10?2:3]);
 pl(L,[[-30,-170],[0,-192],[30,-170],[42,-128],[30,-96],[0,-84],[-30,-96],[-42,-128]],x=>I[x<-13?5:x>13?3:4]);
 for(const s of SD){pl(L,mir([[8,-126],[34,-146],[37,-128],[14,-108]],s),(x,y)=>G[y<-128?2:1],{o:I[0],hi:0,lo:0});ln(L,mir([[13,-124],[31,-138]],s),G[4]);}
 pl(L,[[-6,-188],[0,-196],[6,-188],[5,-112],[0,-98],[-5,-112]],6);
 // 가슴
 for(const s of SD){pl(L,mir([[18,-98],[64,-84],[98,-40],[104,10],[78,66],[36,98],[20,84],[56,54],[74,8],[66,-34],[42,-62],[14,-76]],s),(x,y)=>I[(s<0?4:3)+(y<-40?1:y>40?-1:0)],{hi:2});for(const p of [[52,-76],[84,-34],[90,12],[66,58]])st(L,s*p[0],p[1]);
  ln(L,mir([[70,-36],[96,-46]],s),I[0]);ln(L,mir([[74,14],[102,18]],s),I[0]);ln(L,mir([[52,58],[70,78]],s),I[0]);}
 ringA(L,O,66,75,I,4);round(L,O,66,(x,y,d)=>I[d>50?1:2]);for(let i=0;i<6;i++){const a=i*PI/3,tf=at(O,a),v=lit(a);shape(L,tf,[[24,-7],[64,-14],[64,14],[24,7]],()=>I[v>.4?4:v<-.4?2:3],{hi:1});}},
 front(L){nodes(L,false,1,3);}};

// ==== C: 문지기 — 접시 후광을 진 거인이 두 손으로 결계를 움켜쥔다 ====
const Cc={name:'c',back(L){track(L,2,24,4,true,{st:9});nodes(L,true,0);
 // 접시 후광
 const c=rel([0,-112]);round(L,c,208,(x,y,d)=>{const a=Math.atan2(y,x),v=lit(a);if(d>207||d<120)return I[0];const s=((a/TAU*24)%1+1)%1;if(d>196)return I[v>.3?5:v<-.4?2:3];if(d>195)return I[0];if(s<.03*200/d)return I[0];return I[d>158?(v>.3?3:2):d>157?0:(v>.3?2:1)];});
 for(let i=0;i<24;i++){const a=(i+.5)*TAU/24;pl(L,[[200,-9],[224,-5],[224,5],[200,9]],lit(a)>.2?5:3,{tf:at(c,a)});}},
 body(L,m){const op=m==='open'?1:0;
 // 몸통과 어깨
 pl(L,[[-92,-260],[92,-260],[112,-150],[84,-70],[46,-30],[-46,-30],[-84,-70],[-112,-150]],x=>I[x<-44?3:x>44?1:2]);
 for(const s of SD){ln(L,mir([[44,-226],[52,-150],[34,-34]],s),I[0]);for(let i=0;i<4;i++)pl(L,mir([[56,-140+i*22],[98-i*7,-146+i*22],[94-i*7,-130+i*22],[56,-124+i*22]],s),s<0?4:3);}
 // 투구
 const Z0=at(rel([0,60]));{const pl=(L,q,t,o={})=>pl0(L,q,t,{tf:Z0,...o});
 pl(L,[[-40,-262],[-24,-296],[0,-308],[24,-296],[40,-262],[44,-196],[26,-150],[0,-136],[-26,-150],[-44,-196]],x=>I[x<-15?5:x>15?3:4]);
 pl(L,[[-34,-226],[34,-226],[36,-210],[8,-202],[5,-160],[-5,-160],[-8,-202],[-36,-210]],()=>I[0],{hi:0,lo:0});for(const s of SD)dots(L,rel([s*20,-155]),['abbbbba','.aaaaa.'],{a:G[3],b:G[5]});
 pl(L,[[-7,-318],[0,-346],[7,-318],[6,-240],[0,-228],[-6,-240]],6);for(const s of SD){pl(L,mir([[38,-276],[62,-330],[58,-262],[48,-204],[42,-206]],s),s<0?5:4);}}
 for(const s of SD){const dx=op*34,t=s<0?4:3,sh=[186,-126],el=[268,4],wr=[134+dx,54+op*8];
  // 어깨 덮개 3겹
  const j=(p,r)=>{const c=rel([p[0]*s,p[1]]);ringA(L,c,r-9,r,I,4);ball(L,c,r-8.5,3);round(L,c,4,(x,y,d)=>d>3?I[0]:G[2]);};
  const bar=(a,b,w0,w1,t)=>{const p=mir([a,b],s),d=Math.hypot(b[0]-a[0],b[1]-a[1]),tf=at(rel(p[0]),Math.atan2(p[1][1]-p[0][1],p[1][0]-p[0][0]));shape(L,tf,[[8,-w0*.7],[d*.22,-w0],[d*.8,-w1],[d-6,-w1*.7],[d-6,w1*.7],[d*.8,w1],[d*.22,w0],[8,w0*.7]],(x,y)=>{const l=y*(-Math.sin(tf.a)*LX+Math.cos(tf.a)*LY)/w0;return I[cl(t+(l>.3?1:l<-.3?-1:0),1,7)];},{hi:1});ln2(L,tf,[[d*.3,0],[d*.72,0]]);};
  const ln2=(L,tf,q)=>{X.line(cv,L,q.map(tf.f),I[0],{w:2});};
  bar(sh,el,27,20,t);bar(el,wr,25,17,t);j(el,24);
  for(let i=2;i>=0;i--){const k=i*17+42;pl(L,mir([[80,-216+k],[140,-250+k],[206,-232+k],[250,-184+k],[258,-140+k],[222,-150+k],[176,-172+k],[92,-172+k]],s),(x,y)=>I[t+(i===0?1:0)+(Math.abs(x)>214?-1:0)],{hi:2});}for(const p of [[122,-182],[172,-182],[214,-152]])st(L,s*p[0],p[1]);lamp(L,s*148,-164);
  // 손: 결계를 따라 감기는 발톱
  const H=at(rel([dx*s,op*6])),pal=mir([[84,22],[118,14],[142,34],[146,66],[122,84],[92,78],[72,56]],s);
  const claw=(a0,a1,r0,r1,w,n)=>{const q=[];for(let i=0;i<=n;i++){const u=i/n,a=a0+(a1-a0)*u;q.push([s*Math.cos(a)*(r0+(r1-r0)*u),Math.sin(a)*(r0+(r1-r0)*u)]);}
   for(let i=n-1;i>=0;i--){const a=q[i],b=q[i+1],d=Math.hypot(b[0]-a[0],b[1]-a[1]),tf=at(H.f(a),Math.atan2(b[1]-a[1],b[0]-a[0])),wa=w*(1-i/n*.45),wb=w*(1-(i+1)/n*.45),li=-Math.sin(tf.a)*LX+Math.cos(tf.a)*LY,tip=i===n-1;
    shape(L,tf,tip?[[-2,-wa],[d*.5,-wa*.75],[d*1.15,0],[d*.5,wa*.75],[-2,wa]]:[[-2,-wa],[d-1,-wb],[d+1,0],[d-1,wb],[-2,wa]],(x,y)=>I[(tip?6:t+1)+(y*li>wa*.2?1:y*li<-wa*.35?-1:0)],{hi:1});if(i)round(L,H.f(a),wa*.62,(x,y,e)=>e>wa*.62-1?I[0]:I[5]);}};
  claw(.42,-1.02,92,70,9.5,4);claw(.36,-.62,112,92,9,3);claw(.62,1.42,92,70,9.5,3);
  shape(L,H,pal,x=>I[t+1],{hi:2});const c=H.f([s*110,50]);ringA(L,c,8,17,I,4);round(L,c,8,(x,y,d)=>d>7?I[0]:d>4?G[1]:G[3]);}
 // 코어 받침
 ringA(L,O,42,54,I,4);round(L,O,42,(x,y,d)=>I[d>41?0:1]);for(let i=0;i<6;i++){const a=i*PI/3,v=lit(a);shape(L,at(O,a),[[22,-5],[50,-10],[56,0],[50,10],[22,5]],()=>I[v>.4?5:v<-.4?3:4],{hi:1});}},
 mid(L){track(L,2,24,4,false,{st:9});},
 front(L){nodes(L,false,0,3);}};

// C 는 손이 결계 앞에 온다 → 결계를 몸통과 손 사이에 끼운다 (시안에서는 테두리가 손 밖으로만 보이게 순서를 나눈다)
function build(D,m='closed'){const L=new Uint8Array(cv.W*cv.H);D.back(L);D.body(L,m);D.mid?.(L);core(L,m==='open');if(m==='open')broken(L);else barrier(L,m==='crack'?2:0);D.front(L);return L;}
const ab=p=>[p[0]+cv.CX,p[1]+cv.CY];
function scene(D,m){const L=build(D,m),me=m==='open'?[56,-420]:[118,-372];
 const n=m==='open'?20:18;for(let k=0;k<n;k++)for(const [j,r] of (m==='open'?[44,96,148]:[128,176]).entries()){const a=k/n*TAU+j*.13,p=rel(pol(a,r));if(Math.hypot(p[0]-me[0],p[1]-me[1])>26&&Math.abs(p[0])<304&&(k+j)%6&&!(p[1]<-630&&Math.abs(p[0])<54))F.bolt(cv,L,ab(p),'amber');}
 F.ship(cv,L,ab(me),0);return L;}
// 우주 배경 (background.gd _draw_space 와 같은 색)
function bg(sx,sy,W,H,gx){const t=sy/H;let c=[.02+.03*t,.025+.045*t,.06+.08*t];const pr=W*1.6,d=Math.hypot(sx-W/2,sy-(H+pr-H*.16));if(d<pr)c=[.03,.05,.1];else if(d<pr+10)c=[.27,.42,.6];else if(d<pr+26)c=[.11,.17,.31];else if(X.h2(sx>>2,sy>>2,5)>.9993)c=[.6,.64,.72];if(Math.abs(gx)>=311)c=c.map(v=>v*.45);return c.map(v=>v*255);}
function shot(file,L,zoom,cy){const W=1920,H=1104,k=zoom/.27*H/900,o=new Uint8Array(W*H*4);for(let y=0;y<H;y++)for(let x=0;x<W;x++){const gx=Math.floor((x-W/2)/k),gy=Math.floor((y-H/2)/k+cy),a=gx+cv.CX,b=gy+cv.CY,c=a>=0&&b>=0&&a<cv.W&&b<cv.H?L[b*cv.W+a]:0;o.set([...(c?X.RGB[c]:bg(x,y,W,H,gx)),255],(y*W+x)*4);}X.png(file,W,H,o);}
const ALL=[A,B,Cc];
function sheet(file){const w=700,h=760,W=w*3,o=new Uint8Array(W*h*4);ALL.forEach((D,n)=>{const L=build(D);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const c=L[(y+140)*0+(y-950+cv.CY)*cv.W+x-w/2+cv.CX];o.set([...(c?X.RGB[c]:x<2&&n?[60,70,90]:[10,13,26]),255],(y*W+n*w+x)*4);}});X.png(file,W,h,o);}
module.exports={build,scene,shot,ALL};
if(require.main===module){const only=process.argv[2];if(!only)sheet(OUT+'satellite-draft-compare.png');for(const D of ALL){if(only&&only!==D.name)continue;for(const [m,z,cy] of [['closed',.54,-480],['crack',.459,-480],['open',.54,-480]])shot(OUT+`satellite-draft-${D.name}-${m}.png`,scene(D,m),z,cy);}}
