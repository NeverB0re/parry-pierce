// 크라켄 외형 시안 A·B·C·D → design/pixel/kraken-draft-<a|b|c|d>.png, 플레이 합성, 상태 그림   (실행: node tools/art/pixel/kraken_draft.js)
// 1칸 = 1도트 = 게임 1/0.27 유닛. 원점 = 바닥 가운데, 위가 음수. 뼈대(뿌리·끝·굵기·눈·방어막)는 kraken.gd 값 × 0.27 이라 판정과 그대로 맞는다.
// D안이 게임 그림이다: export_kraken.js 가 부위별로 잘라 낸다. A·B·C 는 고르기용으로만 남긴다.
const path=require('path'),X=require('./pix.js'),F=require('./fx.js');const {R,cl,over,plot}=X;
const cv=new X.Canvas(760,980,380,960,1),OUT=path.join(__dirname,'../../../design/pixel/');
const I=R.iron,B=R.bone,E=R.blood,C=R.cyan,S=R.steel,G=R.brass,M=R.ember,T=R.cloth;
const LIGHT=X.PAL.map((_,i)=>i);for(const k in R)R[k].forEach((c,i)=>{LIGHT[c]=R[k][Math.min(R[k].length-1,i+1)];});
const LX=-.46,LY=-.89,PI=Math.PI,SD=[-1,1];
// ---- 도구 ----
// 자리: o 로 옮기고 a 만큼 돌린다 (c = 도는 축)
const at=(o,a=0,c=[0,0])=>{const s=Math.sin(a),k=Math.cos(a);return {a,f:p=>{const x=p[0]-c[0],y=p[1]-c[1];return [o[0]+x*k-y*s,o[1]+x*s+y*k];},g:p=>{const x=p[0]-o[0],y=p[1]-o[1];return [x*k+y*s+c[0],-x*s+y*k+c[1]];}};};
const ID=at([0,0]),both=(A,B)=>({a:A.a+B.a,f:p=>A.f(B.f(p)),g:p=>B.g(A.g(p))});
// 조각 하나: 한 칸 돌기를 깎고, 외곽선 한 겹(o), 왼쪽·위 안쪽은 hi 단계 밝게, 오른쪽·아래는 한 단계 어둡게
function shape(L,tf,q,fn,{o=I[0],hi=1,lo=1,sh=0,clip=null,solid=0}={}){const p=q.map(tf.f),xs=p.map(v=>v[0]),ys=p.map(v=>v[1]),x0=Math.floor(Math.min(...xs))-2,y0=Math.floor(Math.min(...ys))-2,w=Math.ceil(Math.max(...xs))-x0+3,h=Math.ceil(Math.max(...ys))-y0+3,t=new Uint8Array(w*h);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){const c=[x+x0+.5,y+y0+.5];if(X.inside(p,...c)){const l=tf.g(c);t[y*w+x]=typeof fn==='function'?fn(l[0],l[1],c[0],c[1])||0:fn;}}
 finish(L,t,w,h,x0,y0,{o,hi,lo,sh,clip,solid});}
// solid = 대각선으로 꺾이는 자리도 메워 외곽선이 점선처럼 끊겨 보이지 않게
function finish(L,t,w,h,x0,y0,{o,hi,lo,sh,clip,solid}){const nb=i=>[t[i-1],t[i+1],t[i-w],t[i+w]].filter(v=>v);
 for(let n=0;n<4;n++){const q=[];for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){const i=y*w+x,v=nb(i);if(t[i]&&v.length<2)q.push([i,0]);else if(!t[i]&&v.length>2)q.push([i,v[0]]);}if(!q.length)break;q.forEach(([i,k])=>t[i]=k);}
 if(o!==null){const q=[],ed=new Uint8Array(w*h);for(let i=w;i<w*h-w;i++)if(t[i]&&(nb(i).length<4||solid&&!(t[i-w-1]&&t[i-w+1]&&t[i+w-1]&&t[i+w+1])))q.push(i);q.forEach(i=>{ed[i]=1;});
  for(let i=w;i<w*h-w;i++)if(t[i]&&!ed[i]){if(ed[i-w]||ed[i-1]&&!ed[i+w]){for(let k=0;k<hi;k++)t[i]=LIGHT[t[i]];}else if(ed[i+w]||ed[i+1])for(let k=0;k<lo;k++)t[i]=X.DARK[t[i]];}
  q.forEach(i=>t[i]=o);}
 if(sh)for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(t[y*w+x])for(let k=1;k<=sh;k++){const j=(y+k<h)?t[(y+k)*w+x]:0;if(j)continue;const X1=x+x0+cv.CX,Y1=y+y0+k+cv.CY,q=Y1*cv.W+X1;if(L[q]&&k<=sh)L[q]=X.DARK[L[q]];}
 for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(t[y*w+x]){if(clip&&!clip(x+x0,y+y0))continue;plot(cv,L,x+x0+cv.CX,y+y0+cv.CY,t[y*w+x]);}}
const ln=(L,tf,q,c,o)=>X.line(cv,L,q.map(tf.f),c,o);
// 휘는 막대: 중심선 + 반폭 함수, 폭 방향으로 세 면
function rod(L,tf,q,w,r,t,{o,hi=0,n=0,solid=0}={}){const p=q.map(tf.f),K=typeof w==='function'?w:()=>w,l=[],m=[];p.forEach((c,i)=>{const a=p[Math.max(0,i-1)],b=p[Math.min(p.length-1,i+1)],d=Math.hypot(b[0]-a[0],b[1]-a[1])||1,nx=-(b[1]-a[1])/d,ny=(b[0]-a[0])/d,k=K(i/(p.length-1));l.push([c[0]+nx*k,c[1]+ny*k]);m.push([c[0]-nx*k,c[1]-ny*k]);});
 const Z=R[r];shape(L,ID,l.concat(m.reverse()),(x,y)=>{let b=1e9,v=0;for(let i=1;i<p.length;i++){const a=p[i-1],e=p[i],dx=e[0]-a[0],dy=e[1]-a[1],g=dx*dx+dy*dy||1,u=cl(((x-a[0])*dx+(y-a[1])*dy)/g,0,1),ex=x-a[0]-u*dx,ey=y-a[1]-u*dy,d=ex*ex+ey*ey;if(d<b){b=d;const h=K((i-1+u)/(p.length-1));v=(ex*LX+ey*LY)/(h||1);}}
  return Z[cl(v>.4?t+1:v<-.35?t-1:t,1,Z.length-1)];},{o:o===undefined?Z[0]:o,hi,lo:0,solid});}
// 원: 중심이 칸 모서리
function round(L,c,r,f){const n=Math.ceil(r)+1,gx=Math.round(c[0])+cv.CX,gy=Math.round(c[1])+cv.CY;for(let y=-n;y<n;y++)for(let x=-n;x<n;x++){const i=x+.5,j=y+.5,d=Math.hypot(i,j);if(d<=r){const k=f(i,j,d);if(k)plot(cv,L,gx+x,gy+y,k);}}}
const ball=(L,c,r,t,q=I)=>round(L,c,r,(i,j,d)=>{if(d>r-1.05)return q[0];const a=Math.hypot(i+r*.36,j+r*.42)/r,e=Math.hypot(i+r*.2,j+r*.24)/r;return q[cl(a<.1?t+3:a<.25?t+2:e<.62?t+1:e<.93?t:t-1,1,q.length-1)];});
// 고리: r0..r1, 왼쪽 위가 밝다
const ringA=(L,c,r0,r1,q,t)=>round(L,c,r1,(i,j,d)=>d<r0?0:d>r1-1.05||d<r0+1?q[0]:q[cl(t+((i*LX+j*LY)/d>.45?1:(i*LX+j*LY)/d<-.45?-1:0),1,q.length-1)]);
const STUD=['.75.','7631','5310','.10.'],stud=(L,p,r=I)=>STUD.forEach((s,j)=>[...s].forEach((ch,i)=>{if(ch!=='.')plot(cv,L,Math.round(p[0])-2+i+cv.CX,Math.round(p[1])-2+j+cv.CY,r[Math.min(+ch,r.length-1)],1);}));
const dots=(L,p,rows,map)=>X.stamp(cv,L,[Math.round(p[0])-(rows[0].length>>1)+cv.CX,Math.round(p[1])-(rows.length>>1)+cv.CY],rows,map);
const h2=X.h2;
// ---- 뼈대 (kraken.gd × 0.27) ----
const EYE=[0,-508],SR=65,SIPH=[0,-400],LEAN=-.17;
const ROOT=[[-140,-431],[140,-431],[-89,-417],[89,-417],[-32,-410],[32,-410],[-62,-413],[62,-413]];
const TIP=[[-292,-498],[262,-458],[-196,-356],[214,-378],[-134,-296],[112,-272],[-306,-540],[296,-514]];
const LOW=[-184,-168,-124,-136,-96,-84],PAN=[.97,.03,1.32,1.68,.68,.32].map(v=>v*PI),AIM=[30,-250];
function curve(i){const r=ROOT[i],p=TIP[i];if(i>5)return X.bez(r,[r[0]*1.6,-27],[p[0]*.95,-49],p,80);
 const d=[AIM[0]-p[0],AIM[1]-p[1]],l=Math.hypot(...d),a=[d[0]/l,Math.min(d[1]/l,.35)],k=Math.hypot(...a);return X.bez(r,[r[0]+(p[0]-r[0])*.3,LOW[i]+43],[p[0]-a[0]/k*140,p[1]-a[1]/k*140+70],p,80);}
// 길이로 고르게 나눈 n 마디
function walk(q,n){const s=[0];for(let i=1;i<q.length;i++)s.push(s[i-1]+Math.hypot(q[i][0]-q[i-1][0],q[i][1]-q[i-1][1]));const o=[];for(let k=0,j=0;k<=n;k++){const t=s[s.length-1]*k/n;while(j<q.length-2&&s[j+1]<t)j++;const u=(t-s[j])/(s[j+1]-s[j]||1);o.push([X.lerp(q[j][0],q[j+1][0],u),X.lerp(q[j][1],q[j+1][1],u)]);}return o;}
const wid=v=>X.lerp(33.5,12,v)/2;
const link=(a,b)=>({t:at(a,Math.atan2(b[1]-a[1],b[0]-a[0])),l:Math.hypot(b[0]-a[0],b[1]-a[1]),li:(-(b[1]-a[1])*LX+(b[0]-a[0])*LY)/Math.hypot(b[0]-a[0],b[1]-a[1])});
const face=(v,li)=>{const q=v*li;return q>.36?1:q<-.36?-1:0;};
// ---- 시안 A: 심해 강습 잠수함 ----
const A={name:'a',n:15};
const wA=y=>{const u=cl((y+880)/300,0,1);return 158*Math.pow(Math.sin(u*PI/2),.78)-(y>-560?(y+560)*.2:0);};
A.body=L=>{const tf=at(EYE,LEAN,EYE);
 for(const s of SD){   // 잠항타 지느러미: 앞날개 뼈대 + 판
  const rt=[s*44,-742],ed=X.bez([s*20,-872],[s*150,-868],[s*262,-762],null,16),en=[[s*262,-762],[s*206,-748],[s*196,-704],[s*150,-706],[s*128,-668],[s*60,-672]],q=ed.concat(en);
  const rib=[[s*262,-762],[s*196,-704],[s*128,-668]];
  shape(L,tf,q,(x,y)=>{const an=Math.atan2(y-rt[1],(x-rt[0])*s),k=rib.filter(p=>Math.atan2(p[1]-rt[1],(p[0]-rt[0])*s)<an).length;return I[s<0?[4,3,2,2][k]:[3,2,1,1][k]];},{hi:0,lo:0});
  for(const p of rib.slice(1)){rod(L,tf,[rt,p],v=>6-3.4*v,'iron',s<0?5:4,{hi:1});}
  rod(L,tf,[[s*20,-866],...ed.slice(2)],v=>7-4*v,'iron',s<0?5:4,{hi:1});}
 // 꼬리 프로펠러
 for(const s of SD){shape(L,tf,[[s*4,-893],[s*22,-908],[s*46,-910],[s*56,-901],[s*50,-890],[s*26,-884],[s*4,-885]],(x,y)=>G[(s<0?4:3)-(y>-896?1:0)],{o:G[0]});}
 shape(L,tf,[[-7,-908],[7,-908],[9,-888],[0,-884],[-9,-888]],G[4],{o:G[0]});shape(L,tf,[[-12,-890],[12,-890],[26,-862],[-26,-862]],x=>I[x<-4?5:x<8?4:2],{hi:2,sh:3});
 const CUT=[-416,-512,-592,-668,-738,-802];
 CUT.forEach((b,i)=>{const w=y=>wA(y)+(i?cl(1-(b-y)/46,0,1)*7:0),v=x=>b+(i?26:14)*(1-Math.min(1,Math.abs(x)/w(b))),q=[];for(let y=-882;y<=b;y+=4)q.push([w(y),y]);q.push([w(b),b]);for(let k=9;k>-10;k--)q.push([w(b)*k/10,v(w(b)*k/10)]);for(let y=b;y>=-882;y-=4)q.push([-w(y),y]);
  shape(L,tf,q,(x,y)=>{const f=x/(w(y)||1),k=f<-.64?4:f<-.2?3:f<.3?3:f<.72?2:1,g=v(x)-y;return I[g<9?k+1:g<10?0:k];},{sh:i?6:0,hi:2});
  if(i){const n=[0,5,5,4,3,2][i];for(let k=1;k<=n;k++)for(const s of SD){const x=s*w(b)*(k-.3)/n*.98;stud(L,tf.f([x,v(x)-5]));}}
  if(i&&i<5)for(const s of SD){const x=s*w(b)*.8,y=b-34;ln(L,tf,[[s*w(b)*.46,v(s*w(b)*.46)-11],[s*w(b)*.43,b-52]],I[0]);   // 현창
   for(const m of [0,1,2]){const p=tf.f([x*.93-s*m*13,y+m*1.5]);dots(L,p,['oooooooo','obbbbbbo','obkkkkdo','obkrrkdo','obkrrkdo','obkeekdo','obkkkkdo','oddddddo','oooooooo'],{o:G[0],b:G[s<0?4:3],d:G[2],k:E[0],r:E[2],e:E[3]});}}});
 for(let k=0;k<7;k++){const y=-846+k*40,h=7+k*.7;shape(L,tf,[[0,y-20],[h,y-6],[h*.8,y+14],[0,y+22],[-h*.8,y+14],[-h,y-6]],(x)=>I[x<0?5:3],{hi:1,sh:2});}
 };
A.collar=L=>{const y=x=>-412-32*Math.pow(Math.abs(x)/154,2),q=[];for(let x=-162;x<=162;x+=9)q.push([x,y(x)-17]);for(let x=162;x>=-162;x-=9)q.push([x,y(x)+13]);
 shape(L,ID,q,(x,yy)=>I[yy>y(x)+4?1:yy>y(x)+3?0:x<-90?4:x<70?3:2],{hi:2});for(const x of [-151,-115,-60,60,115,151])stud(L,[x,y(x)-8]);
 for(let i=0;i<6;i++){round(L,ROOT[i],23,(a,b,d)=>d>22?I[0]:0);ringA(L,ROOT[i],16,22,G,3);round(L,ROOT[i],16.5,()=>I[0]);}
 ringA(L,SIPH,8,13,I,4);round(L,SIPH,8.5,(a,b)=>b>2?I[2]:I[0]);};
A.arm=(L,q,o)=>{const n=o.hunter?18:A.n,p=walk(q,n),k=o.hunter?.62:1,rr=o.hunter?I:S,t=o.hunter?3:4;
 for(let i=n-1;i>=0;i--){const a=link(p[i],p[i+1]),w0=wid(i/n)*k,w1=wid((i+1)/n)*k;
  shape(L,a.t,[[-1,-w0*.62],[a.l*.3,-w0*.8],[a.l*.45,-w0*.98],[a.l+4,-w0*.98],[a.l+4,w0*.98],[a.l*.45,w0*.98],[a.l*.3,w0*.8],[-1,w0*.62]],(x,y)=>{const f=face(y/w0,a.li);return x<a.l*.36?(o.hot?E:I)[(o.hot?3:2)+f]:rr[t+f];},{hi:1,o:rr===S?S[0]:I[0]});
  if(!o.hunter&&i%2===0)shape(L,a.t,[[a.l*.72,-w0*1.12],[a.l+4,-w0*1.12],[a.l+4,w0*1.12],[a.l*.72,w0*1.12]],(x,y)=>G[3+face(y/w0,a.li)],{o:G[0]});}
 if(!o.stub)(o.hunter?A.club:A.tip)(L,p[n],link(p[n-1],p[n]).t.a);};
A.tip=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;
 for(const s of SD)shape(L,tf,[[-9,s*5],[2,s*13],[16,s*13],[27,s*5],[17,s*8],[4,s*7]],G[4+(s*li>0?1:-1)],{o:G[0]});
 shape(L,tf,[[-12,-8],[8,-8],[8,8],[-12,8]],(x,y)=>S[5+face(y/8,li)],{o:S[0]});shape(L,tf,[[5,-9],[11,-9],[11,9],[5,9]],(x,y)=>G[4+face(y/9,li)],{o:G[0]});};
A.club=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;   // 어뢰 곤봉
 for(const s of SD)shape(L,tf,[[-34,s*4],[-40,s*20],[-28,s*20],[-14,s*8]],G[3+(s*li>0?1:-1)],{o:G[0]});
 shape(L,tf,[[-36,-7],[-20,-12],[14,-13],[30,-10],[38,-4],[38,4],[30,10],[14,13],[-20,12],[-36,7]],(x,y)=>{const f=face(y/12,li);return x>16&&x<20?I[0]:x>=20?E[3+f]:x>-10&&x<-6?G[3+f]:I[5+f];},{hi:1});};
A.eye=(L,st)=>{ringA(L,EYE,47,55,G,3);for(let k=0;k<12;k++){const a=(k+.5)*PI/6;stud(L,[EYE[0]+Math.cos(a)*51,EYE[1]+Math.sin(a)*51],G);}ball(L,EYE,47.5,3);lens(L,st,(i,j,d)=>{const a=((Math.atan2(j,i)/(PI/4))%1+1)%1;return d>14&&d<23?(a<.13?I[0]:E[(i*LX+j*LY)/d>.3?5:4]):0;});};
// 렌즈: 테 + 홍채 + 어두운 알 + 네모 반짝임. 플레이어 쪽으로 구른다
function lens(L,st,iris,q=I){const c=[EYE[0]+2,EYE[1]+6];round(L,c,29,(i,j,d)=>d>28?I[0]:d>25?q[(i*LX+j*LY)/d>.3?q.length-3:q.length-5]:I[0]);round(L,c,24,(i,j,d)=>iris(i,j,d)||(d<12?(d>11?E[2]:E[0]):E[1]));
 round(L,c,5.6,(i,j)=>Math.abs(i)<4&&Math.abs(j)<4?E[Math.abs(i)<2&&Math.abs(j)<2?6:4]:0);dots(L,[c[0]-7,c[1]-7],['aa','aa'],{a:q[q.length-1]});}
// ---- 시안 B: 난파선을 뒤집어쓴 크라켄 ----
const N={name:'b',n:21};
const wB=y=>{const u=cl((y+900)/330,0,1);return 164*(1-Math.pow(1-u,1.75))+2-(y>-540?(y+540)*.26:0);};
N.body=L=>{const LB=-.2,tf=at(EYE,LB,EYE);
 const sail=(y,hw,drop,seed,t)=>{for(const s of SD){const q=[[s*20,y-4],[s*hw,y+6]],n=9;for(let k=0;k<=n;k++){const x=X.lerp(hw-6,30,k/n);q.push([s*x,y+drop*(.62+.38*Math.sin(k*2.1+seed))*(k%2?1:.72)+8]);}
   shape(L,tf,q,(x,yy)=>{const f=Math.abs(x)/hw*7+ (yy-y)*.012*s;return T[cl(t+(f%1<.3?1:f%1>.72?-1:0),1,5)];},{o:T[0],hi:0,lo:0});
   for(const [px,py] of [[.52,.4],[.8,.3]])shape(L,tf,[[s*hw*px,y+drop*py-9],[s*(hw*px+9),y+drop*py+3],[s*(hw*px+2),y+drop*py+16],[s*(hw*px-6),y+drop*py+2]],I[1],{o:T[0],hi:0,lo:0});}
  rod(L,tf,[[-hw-16,y+4],[0,y-3],[hw+16,y+4]],v=>3+3*Math.sin(v*PI),'bone',2);for(let x=-hw+8;x<hw;x+=26)rod(L,tf,[[x,y-6],[x+2,y+11]],1.9,'iron',5);};
 sail(-690,226,96,1,3);sail(-806,166,84,4,3);
 for(const s of SD)for(const [x,y,u,v] of [[238,-686,4,-884],[178,-802,4,-884],[238,-686,130,-560]])ln(L,tf,[[s*x,y],[s*u,v]],I[4],{keep:false});
 const q=[];for(let y=-900;y<=-415;y+=5)q.push([wB(y),y]);for(let y=-415;y>=-900;y-=5)q.push([-wB(y),y]);
 // 선체: 가운데는 녹빛 밑칠, 바깥은 먹색. 세로 판줄 + 엇갈린 이음매
 const ST=[-.82,-.6,-.4,-.2,0,.2,.4,.6,.82];
 shape(L,tf,q,(x,y)=>{const w=wB(y),f=x/w,red=Math.abs(f)<.6,k=f<-.6?4:f<-.4?3:f<0?2:f<.6?2:f<.82?2:1;let i=ST.filter(v=>v<f).length;const near=ST.some(v=>Math.abs(f-v)*w<.55),lit=ST.some(v=>(f-v)*w>=.55&&(f-v)*w<1.55);
  const g=((y+900+(i%2)*29)%58+58)%58,Z=red?M:I,b=red?k:k;if(Math.abs(Math.abs(f)-.6)*w<2.6)return B[f<0?2:1];if(near||g<1)return Z[0];return Z[cl(b+(lit||g<2?1:0),1,6)];},{hi:2});
 // 용골 + 충각
 const ke=[];for(let y=-880;y<=-440;y+=20)ke.push([0,y]);rod(L,tf,ke,v=>6+3*v,'iron',4,{hi:1});for(let y=-840;y<-580;y+=30)stud(L,tf.f([0,y]));
 rod(L,tf,[[0,-868],[-2,-898],[2,-936]],v=>12*(1-v)+1.5,'bone',3,{hi:1});for(const y of [-880,-890,-900])rod(L,tf,[[-11+(y+880)*-.2,y],[11-(y+880)*-.2,y]],1.8,'iron',4);
 // 뚫린 옆구리: 안쪽 어둠 + 늑골
 const br=[[46,-742],[78,-752],[96,-728],[122,-716],[126,-676],[144,-650],[132,-612],[112,-606],[92,-586],[70,-604],[50,-600],[56,-640],[38,-668],[52,-700]];
 shape(L,tf,br.map(([x,y])=>[88+(x-88)*1.13,-668+(y+668)*1.1]),(x,y)=>M[x<88?4:3],{o:M[0],hi:1,lo:0});
 shape(L,tf,br,(x,y)=>{const d=Math.hypot((x-86)/52,(y+664)/72);return d<.5?E[1]:d<.75?E[0]:I[0];},{hi:0,lo:0});
 for(let k=0;k<5;k++){const y=-726+k*29;rod(L,tf,X.bez([44,y-8],[92,y-22],[136,y+14],null,10),v=>5-2*v,'bone',3,{hi:1,});}
 rod(L,tf,[[60,-744],[58,-700],[66,-650],[62,-600]],4.2,'bone',2);
 // 감긴 사슬
 chain(L,X.bez([-150,-620],[-60,-560],[30,-700],[70,-790],40).map(tf.f),7.4,I,5);
 // 박힌 작살
 for(const [x,y,a,l] of [[-86,-716,-2.5,88],[-112,-640,-2.78,74],[-44,-792,-2.2,66]]){const d=[Math.cos(a),Math.sin(a)],e=[x+d[0]*l,y+d[1]*l];rod(L,tf,[[x,y],e],2.6,'bone',3);round(L,tf.f([x,y]),5,()=>I[0]);ringA(L,tf.f(e),2.6,6,I,5);rod(L,tf,[[x+d[0]*l*.62,y+d[1]*l*.62],[x+d[0]*l*.78,y+d[1]*l*.78]],4,'iron',5);}};
function chain(L,q,sz,ramp,t){let len=0;for(let i=1;i<q.length;i++)len+=Math.hypot(q[i][0]-q[i-1][0],q[i][1]-q[i-1][1]);const n=Math.round(len/(sz*1.5)),p=walk(q,n),nm=ramp===I?'iron':ramp===S?'steel':'bone';
 const g=k=>{const a=link(p[k],p[k+1]);const e=sz*.62;if(k%2)rod(L,ID,[a.t.f([-e*.7,0]),a.t.f([a.l+e*.7,0])],sz*.3+.6,nm,t+1);else{const c=[];for(let i=0;i<=20;i++){const u=i/20*2*PI;c.push(a.t.f([a.l/2+Math.cos(u)*(a.l*.5+e),Math.sin(u)*sz*.72]));}rod(L,ID,c,sz*.24+.7,nm,t);}};
 for(let k=0;k<n;k+=2)g(k);for(let k=1;k<n;k+=2)g(k);}
N.collar=L=>{const y=x=>-414-30*Math.pow(Math.abs(x)/154,2);
 for(let k=-4;k<=4;k++){const x=k*33+(k===0?0:0);if(Math.abs(k)<1)continue;shape(L,ID,[[x-13,y(x)],[x+13,y(x)],[x+k*2.5,y(x)+42]],(a)=>B[a<x-2?3:2],{o:B[0]});}   // 부리 이빨
 const q=[];for(let x=-168;x<=168;x+=8)q.push([x,y(x)-20]);for(let x=168;x>=-168;x-=8)q.push([x,y(x)+10]);
 shape(L,ID,q,(x,yy)=>yy<y(x)-11?B[x<60?3:2]:yy<y(x)-10?B[0]:M[x<-80?4:x<80?3:2],{hi:1});
 for(let i=0;i<6;i++){round(L,ROOT[i],22,()=>I[0]);ringA(L,ROOT[i],14,21,B,3);round(L,ROOT[i],14,()=>I[0]);}
 ringA(L,SIPH,7,13,B,2);round(L,SIPH,7.5,(a,b)=>b>2?E[1]:I[0]);};
N.arm=(L,q,o)=>{if(o.hunter){chain(L,o.q||q,11,I,4);const p=walk(q,20);if(!o.stub)N.club(L,p[20],link(p[19],p[20]).t.a);return;}
 rod(L,ID,walk(q,30),v=>wid(v)*.46,o.hot?'blood':'iron',o.hot?3:2);
 const n=N.n,p=walk(q,n);for(let i=n-1;i>=0;i--){const a=link(p[i],p[i+1]),w=wid(i/n),l=a.l;
  for(const s of SD)shape(L,a.t,[[l*.1,s*w*.5],[l*.55,s*w*1.08],[l*1.18,s*w*1.5],[l*.82,s*w*.5]],B[s*a.li>0?2:1],{o:B[0]});   // 옆 가시
  shape(L,a.t,[[1,-w*.86],[l*.24,-w*.86],[l*.4,-w*.62],[l*.6,-w*.62],[l*.78,-w*.8],[l-1.5,-w*.8],[l-1.5,w*.8],[l*.78,w*.8],[l*.6,w*.62],[l*.4,w*.62],[l*.24,w*.86],[1,w*.86]],(x,y)=>B[cl(2+face(y/w*1.3,a.li),1,5)],{o:B[0],hi:1});}
 if(!o.stub)N.tip(L,p[n],link(p[n-1],p[n]).t.a);};
N.tip=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;   // 작살포
 for(const s of SD)shape(L,tf,[[-4,s*5],[-10,s*15],[4,s*13],[13,s*7]],B[s*li>0?4:3],{o:B[0]});
 shape(L,tf,[[-14,-7],[8,-9],[8,9],[-14,7]],(x,y)=>I[5+face(y/8,li)],{hi:1});shape(L,tf,[[4,-10],[11,-10],[11,10],[4,10]],(x,y)=>B[cl(4+face(y/10,li),1,5)],{o:B[0]});};
N.club=(L,c,a)=>{const tf=at([c[0]-Math.cos(a)*10,c[1]-Math.sin(a)*10],a),li=Math.cos(a)*LY-Math.sin(a)*LX;   // 닻
 rod(L,tf,[[-26,-19],[-26,19]],3.6,'bone',2);for(const s of SD)round(L,tf.f([-26,s*20]),4.6,(i,j,d)=>d>3.6?B[0]:B[3]);
 rod(L,tf,[[-40,0],[34,0]],v=>5+2*v,'iron',5,{hi:1});
 for(const s of SD){rod(L,tf,X.bez([38,0],[36,s*26],[4,s*36],null,12),v=>8-3.4*v,'iron',s*li>0?6:5,{hi:1});shape(L,tf,[[-14,s*40],[14,s*24],[12,s*46]],B[s*li>0?4:3],{o:B[0]});}
 shape(L,tf,[[28,-9],[50,0],[28,9]],(x,y)=>B[y*li>0?4:3],{o:B[0]});ringA(L,tf.f([-44,0]),4,9,I,5);};
N.eye=(L,st)=>{for(let k=0;k<8;k++){const a=k*PI/4+PI/8,tf=at([EYE[0]+Math.cos(a)*47,EYE[1]+Math.sin(a)*47],a);shape(L,tf,[[-6,-14],[6,-17],[8,0],[6,17],[-6,14]],(x,y)=>B[(Math.cos(a)*LX+Math.sin(a)*LY)>.3?3:(Math.cos(a)*LX+Math.sin(a)*LY)<-.4?1:2],{o:B[0]});}
 round(L,EYE,45,(i,j,d)=>d>44?B[0]:I[(i*LX+j*LY)/45>.5?3:(i*LX+j*LY)/45<-.5?1:2]);
 const c=[EYE[0]+1,EYE[1]+4],ks=[[36,I[0]],[35,I[4]],[32,E[0]],[31,2],[26,1],[25,4],[20,2],[19,4],[15,E[0]],[14,I[0]]];   // 등대 렌즈: 계단진 동심 고리
 round(L,c,36,(i,j,d)=>{const li=(i*LX+j*LY)/d;const e=n=>E[cl(n+(li>.55?1:li<-.55?-1:0),0,5)];return d>35?I[0]:d>32?B[li>.2?3:2]:d>31?I[0]:d>26?e(2):d>25?E[0]:d>20?e(3):d>19?E[0]:d>13?e(3):d>12?E[0]:E[1];});
 round(L,c,7,(i,j)=>Math.abs(i)<5&&Math.abs(j)<5?E[Math.abs(i)<3&&Math.abs(j)<3?6:4]:0);dots(L,[c[0]-15,c[1]-19],['.aaa','aaa.','aa..'],{a:B[4]});
 for(let k=0;k<4;k++){const a=k*PI/2+PI/4;rod(L,ID,[[c[0]+Math.cos(a)*38,c[1]+Math.sin(a)*38],[c[0]+Math.cos(a)*22,c[1]+Math.sin(a)*22]],v=>4-1.6*v,'bone',3);}};
// ---- 시안 C: 암모나이트 전투 껍데기 ----
const Q={name:'c',n:19};
const SC=[74,-676],R0=280,WH=2.15,b0=Math.log(WH)/(2*PI),TH=2.36;   // 나선 가운데, 바깥 반지름, 한 바퀴 비율, 입구 각도
const NR=20;
Q.body=L=>{const spir=(x,y)=>{const d=Math.hypot(x,y),th=((TH-Math.atan2(y,x))%(2*PI)+2*PI)%(2*PI),n=Math.floor((Math.log(R0/d)/b0-th)/(2*PI));return {d,n,ph:th+2*PI*n,out:R0*Math.exp(-b0*(th+2*PI*n))};};
 // 바깥 가시
 for(let k=26;k>=1;k--){const ph=(k+.5)*2*PI/NR;if(ph>2*PI*1.02)continue;const a=TH-ph,r=R0*Math.exp(-b0*ph),z=r/R0,n=[Math.cos(a),Math.sin(a)],t=[-n[1],n[0]],p=(u,v)=>[SC[0]+n[0]*u+t[0]*v,SC[1]+n[1]*u+t[1]*v];
  if(k%2&&p(r,0)[1]<-640)rod(L,ID,X.bez(p(r-8,0),p(r+24*z,-2),p(r+48*z,-26*z),null,10),v=>12*z*(1-v)+1.2,'bone',3,{hi:1});}
 const W=cv.W,sz=300,t=new Uint8Array((2*sz)*(2*sz));
 for(let y=-sz+2;y<sz-2;y++)for(let x=-sz+2;x<sz-2;x++){const s=spir(x+.5,y+.5);if(s.n<0)continue;const inn=s.out/WH,f=(s.out-s.d)/(s.out-inn),nx=(x+.5)/s.d,ny=(y+.5)/s.d;
  if(s.d<13){t[(y+sz)*2*sz+x+sz]=s.d>12?I[0]:s.d>8?B[(nx*LX+ny*LY)>0?3:2]:s.d>7?I[0]:E[s.d>4?2:4];continue;}
  const e=s.out-s.d;if(e<1&&s.n>0){t[(y+sz)*2*sz+x+sz]=I[0];continue;}
  const rn=(0.42-f)*2.0,li=(nx*LX+ny*LY)*rn;              // 관 단면의 면 방향
  const rp=(s.ph+Math.sin(f*PI)*.16)/(2*PI/NR),fr=rp-Math.floor(rp),len=s.d*2*PI/NR;   // 갈비
  let k=li>.42?5:li>.12?4:li>-.2?3:li>-.55?2:1;const tl=(-ny*LX+nx*LY);
  const gd=fr*len,gu=(1-fr)*len;let c;
  if(gd<1&&len>5)c=I[0];else if(len>12&&gd<4.2)c=B[cl((li>.3?3:li>-.25?2:1),1,4)];else if(len>12&&gd<5.2)c=I[0];else if(len>12&&gd<6.4)c=I[Math.min(6,k+1)];else if(len>16&&gu<4)c=I[Math.max(1,k-1)];else c=I[k];
  if(f>.94&&s.d>30)c=I[1];if(e<2.2&&e>=1&&s.d>24)c=X.DARK[c]===c?c:LIGHT[c];
  t[(y+sz)*2*sz+x+sz]=c;}
 finish(L,t,2*sz,2*sz,SC[0]-sz,SC[1]-sz,{o:I[0],hi:1,lo:0,sh:0});
 // 껍데기 입구 테 + 머리
 const hd=[];for(let i=0;i<=40;i++){const a=i/40*2*PI;hd.push([-2+Math.cos(a)*(128+8*Math.sin(a)),-486+Math.sin(a)*(a>PI?92:58)]);}
 shape(L,ID,hd,(x,y)=>I[x<-70?3:x<60?2:1],{hi:2,sh:5});
 // 머리 덮개: 눈을 감싸는 부채꼴 판
 for(const k of [0,8,1,7,2,6,3,5,4]){const a=-PI*.5+(k-4)*.36,tf=at(EYE,a),l=k===4?122:112-Math.abs(k-4)*3,li=Math.cos(a)*LX+Math.sin(a)*LY;
  shape(L,tf,[[58,-15],[l-26,-23],[l-6,-13],[l+6,0],[l-6,13],[l-26,23],[58,15]],(x,y)=>x>l-16+Math.abs(y)*.5-4?B[li>.55?3:2]:x>l-20+Math.abs(y)*.5-4?I[0]:I[cl((li>.55?4:li>.1?3:2)+(Math.abs(y)<1?-2:0),1,6)],{hi:1,sh:3});}
 };
Q.collar=L=>{for(let i=0;i<6;i++){const r=ROOT[i];shape(L,ID,[[r[0]-27,r[1]-20],[r[0],r[1]-30],[r[0]+27,r[1]-20],[r[0]+22,r[1]+14],[r[0],r[1]+22],[r[0]-22,r[1]+14]],(x)=>I[x<r[0]-8?4:x<r[0]+10?3:2],{hi:2});ringA(L,r,13,19,B,2);round(L,r,13.5,()=>I[0]);}
 ringA(L,SIPH,7.5,14,I,5);round(L,SIPH,8,(a,b)=>b>2?I[2]:I[0]);};
Q.arm=(L,q,o)=>{const n=o.hunter?24:Q.n,p=walk(q,n),k=o.hunter?.66:1,t=o.hunter?3:5;const side=q[80][0]<0?-1:1;
 for(let i=n-1;i>=0;i--){const a=link(p[i],p[i+1]),w=wid(i/n)*k,l=a.l;
  if(!o.hunter&&i%2===0&&i<n-1)shape(L,a.t,[[l*.1,side*w*.7],[l*1.25,side*w*1.75],[l*1.0,side*w*.7]],B[side*a.li>0?4:3],{o:B[0]});                    // 등 가시
  shape(L,a.t,[[-3,-w*.8],[l*.6,-w],[l*1.12,-w*.9],[l*1.42,0],[l*1.12,w*.9],[l*.6,w],[-3,w*.8]],(x,y)=>{const f=face(y/w,a.li),in0=-side*y/w;if(!o.hunter&&in0>.45)return (o.hot?E:T)[(o.hot?3:3)+(f>0?1:0)];return I[t+f];},{hi:1});
  if(!o.hunter&&w>7)dots(L,a.t.f([l*.62,-side*w*.62]),['.aa.','abba','abba','.aa.'],{a:B[3],b:o.hot?E[4]:I[0]});}   // 빨판
 if(!o.stub)(o.hunter?Q.club:Q.tip)(L,p[n],link(p[n-1],p[n]).t.a);};
Q.tip=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;   // 부리 집게
 for(const s of SD)rod(L,tf,X.bez([-8,s*5],[8,s*20],[28,s*6],null,10),v=>5.4*(1-v)+1.2,'bone',s*li>0?4:3,{hi:0});
 shape(L,tf,[[-12,-8],[6,-9],[10,-5],[10,5],[6,9],[-12,8]],(x,y)=>x>6?I[0]:I[6+face(y/8,li)],{hi:1});};
Q.club=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;   // 톱니 잎날
 const q=[[-38,-5]];for(let k=0;k<5;k++){const x=-28+k*13,w=[13,19,20,17,11][k];q.push([x,-w+5],[x+4,-w-3]);}q.push([44,0]);q.slice(1,-1).reverse().forEach(([x,y])=>q.push([x,-y]));q.push([-38,5]);
 shape(L,tf,q,(x,y)=>{const e=Math.abs(y)>11?1:0;return Math.abs(y)<1.2?I[1]:Math.abs(y)<7?I[y*li>0?5:4]:B[y*li>0?4:3-e];},{hi:1});};
Q.eye=(L,st)=>{ringA(L,EYE,46,55,I,4);ball(L,EYE,47,3);const c=[EYE[0]+1,EYE[1]+4],op=st.phase===3?21:18;
 round(L,c,36,(i,j,d)=>{if(d>35)return I[0];if(d>32)return B[(i*LX+j*LY)/d>.2?3:2];if(d>31)return I[0];   // 조리개 날 여덟
  let best=-1e9,bk=0;for(let k=0;k<8;k++){const a=k*PI/4+.2,v=i*Math.cos(a)+j*Math.sin(a);if(v>best){best=v;bk=k;}}
  if(best<op)return best>op-1?E[1]:best>op-5?E[3]:best>op-9?E[4]:best>5?E[2]:E[0];
  const a=bk*PI/4+.2,sd=-i*Math.sin(a)+j*Math.cos(a),li=Math.cos(a)*LX+Math.sin(a)*LY;if(best<op+1)return I[0];return Math.abs(sd-best*.414)<1.3?I[0]:I[li>.5?6:li>0?5:li>-.5?4:3];});
 round(L,c,4,(i,j)=>Math.abs(i)<3&&Math.abs(j)<3?E[Math.abs(i)<1.6&&Math.abs(j)<1.6?6:5]:0);};
// ---- 시안 D: 강철 오징어 (사용자 참고 그림을 재해석) ----
// 접은 강판 외투막, 세 겹 칼날 지느러미, 눈꺼풀 없는 눈알, 피스톤 촉수. 관절 불빛 = 그 촉수가 방어막에 동력을 보내는 중
const H={name:'d',n:13};
const HP=[[-930,0],[-900,20],[-850,46],[-780,78],[-700,108],[-610,134],[-520,155],[-470,161],[-440,154],[-412,132]];
const wH=y=>{for(let i=1;i<HP.length;i++)if(y<=HP[i][0]){const [a,u]=HP[i-1],[b,v]=HP[i];return X.lerp(u,v,cl((y-a)/(b-a),0,1));}return 132;};
const FC=[-.6,-.12,.34,.72],FT=[4,5,3,2,1];                     // 접힌 면의 경계와 밝기
const rust=(x,y,s,c)=>{const n=X.vn(x,y,17,s)+.4*X.vn(x,y,5,s+3);return n>1.27?G[3]:n>1.21?G[2]:c;};
const TF=at(EYE,LEAN,EYE);
const BL=[[[40,-850],[176,-846],[232,-790],[150,-752],[60,-748]],[[52,-800],[214,-782],[262,-712],[168,-690],[74,-700]],[[70,-752],[206,-706],[240,-622],[204,-604],[150,-640],[92,-650]]];
const HINGE=[[50,-800],[63,-750],[81,-701]];                    // 칼날이 도는 축 (오른쪽 기준)
// 지느러미 칼날 한 장. a = 펄럭인 각도(라디안), 위로 들면 음수
H.blade=(L,s,n,a=0,sh=5)=>{const h=[s*HINGE[n][0],HINGE[n][1]],tf=both(TF,at(h,s*a,h)),q=BL[n],b=q[0],e=q[2],p=q.map(([x,y])=>[s*x,y]);
 shape(L,tf,p,(x,y)=>{const u=(s*x-b[0])/(e[0]-b[0]),v=y-X.lerp(b[1]+40,e[1],u),t=(s<0?4:3)-(v>0?1:0)-(n<2?1:0);if(Math.abs(v)<.8)return I[0];if(v>0&&v<2)return I[t+2];const z=(s*x+y*.25+900)%44;if(z<1)return I[Math.max(0,t-2)];return rust(x,y,n*7+(s<0?1:4),I[Math.max(1,t)]);},{hi:2,sh});
 for(const k of [.32,.62])stud(L,tf.f([s*X.lerp(b[0],e[0],k),X.lerp(b[1]+40,e[1],k)-8]));};
H.spar=(L,s)=>{rod(L,TF,[[s*44,-850],[s*98,-650]],7,'iron',s<0?5:3,{hi:1});for(const y of [-816,-752,-690])ringA(L,TF.f([s*(44+(y+850)*.27),y]),3,10,I,5);};
H.tail=L=>{for(const [y,w] of [[-934,7],[-918,11],[-902,15]])shape(L,TF,[[0,y-34],[w,y-6],[w*.7,y+4],[-w*.7,y+4],[-w,y-6]],x=>I[x<-2?6:x<4?4:2],{hi:1,sh:2});};
H.body=L=>{for(const s of SD){for(const n of [0,1,2])H.blade(L,s,n);H.spar(L,s);}H.tail(L);for(const n of [0,1,2])H.plate(L,n);};
H.plate=(L,only)=>{const tf=TF;
 // 외투막 세 토막: 아래 토막 위로 윗토막이 덮인다. 밑단은 접힌 면을 따라 꺾인다
 const hem=[[-1,-6],[-.6,12],[-.12,-4],[.34,20],[.72,2],[1,-8]],SEG=[[-412,0],[-604,8],[-752,7]];
 SEG.forEach(([b,fl],n)=>{if(n!==only)return;const w=y=>wH(y)+(n?cl(1-(b-y)/60,0,1)*fl:0),hy=f=>{if(!n)return b;for(let i=1;i<hem.length;i++)if(f<=hem[i][0])return b+X.lerp(hem[i-1][1],hem[i][1],(f-hem[i-1][0])/(hem[i][0]-hem[i-1][0]));return b-8;};
  const q=[],top=-916;for(let y=top;y<=b-10;y+=4)q.push([w(y),y]);for(let k=20;k>=-20;k--)q.push([w(b)*k/20,hy(k/20)]);for(const f of FC.slice().reverse())q.push([w(b)*f,hy(f)]);
  const up=[];for(let y=b-10;y>=top;y-=4)up.push([-w(y),y]);const lo=q.filter(p=>p[1]>b-10&&Math.abs(p[0])<=w(b)).sort((u,v)=>v[0]-u[0]),ri=q.filter(p=>p[1]<=b-10&&p[0]===w(p[1]));
  shape(L,tf,ri.concat(lo,up),(x,y)=>{const W=w(y)||1,f=x/W,i=FC.filter(v=>v<f).length,t=FT[i],g=hy(f)-y,eg=FC.map(v=>(f-v)*W);
   if(eg.some(v=>Math.abs(v)<.55))return I[0];if(eg.some(v=>v>=.55&&v<1.6))return I[Math.min(6,t+1)];
   if(n&&g<8)return I[Math.min(7,t+1)];if(n&&g<9.2)return I[0];
   const yy=y+930+[0,34,12,48,22][i]+f*[0,10,-14,16,0][i],r=(yy%74+74)%74;if(r<1)return I[Math.max(0,t-2)];if(r<2)return I[Math.min(6,t+1)];
   const pn=h2(Math.floor(yy/74),i,n+11),dg=(r+x*.9+pn*90)%74;const m=pn>.62&&dg>0&&dg<15?1:pn<.3?0:.5;return rust(x,y,20+i,I[cl(t+(m>.8?1:m<.17?-1:0),1,6)]);},{hi:2,sh:n?7:0});
  // 이음매 볼트와 붉은 창 (둥근 금색은 탄에만 쓰므로 네모난 틈)
  const y0=[-590,-738,-880][n];for(const f of FC)for(let y=y0,k=0;y<b-22;y+=17,k++)stud(L,tf.f([w(y)*f-5,y]));
  for(const [f,s] of [[-.6,1],[.72,-1]])for(let y=y0+24;y<b-34;y+=52){const p=tf.f([w(y)*f+s*13,y]);if(H.win)H.win.push([n,Math.round(p[0]),Math.round(p[1])]);dots(L,p,['oooooooo','oaaaaaao','oarrrrbo','oaeeeebo','oarrrrbo','obbbbbbo','oooooooo'],{o:I[0],a:I[s>0?6:4],b:I[2],r:E[2],e:E[4]});}});
 if(only!==1)return;
 // 뜯긴 옆구리: 안쪽 늑골과 피스톤
 const br=[[62,-716],[84,-722],[88,-700],[108,-694],[104,-664],[118,-640],[98,-634],[84,-644],[66,-638],[70,-662],[56,-682]];
 shape(L,tf,br.map(([x,y])=>[86+(x-86)*1.2,-678+(y+678)*1.15]),x=>I[x<86?6:4],{hi:1,lo:0});
 shape(L,tf,br,(x,y)=>{const d=Math.hypot(x-86,(y+676)*.8);return d<15?E[2]:d<24?E[1]:E[0];},{hi:0,lo:0});
 for(let k=0;k<3;k++)rod(L,tf,[[58,-702+k*22],[112,-692+k*22]],v=>v<.45?5:2.8,'iron',k===1?5:4,{hi:1});
 // 할퀸 자국 세 줄
 for(let k=0;k<3;k++){const x=-74+k*15,y=-664+k*7;rod(L,tf,[[x+13,y-34+k*5],[x,y],[x-9,y+30-k*6]],v=>2.6*Math.sin(v*PI)+.5,'iron',1,{o:null});ln(L,tf,[[x+16,y-32+k*5],[x+3,y],[x-6,y+28-k*6]],I[7]);}
};
H.collar=L=>{const y=x=>-412-32*Math.pow(Math.abs(x)/154,2);
 // 어깨를 잇는 휜 띠
 const q=[];for(let x=-158;x<=158;x+=8)q.push([x,y(x)-19]);for(let x=158;x>=-158;x-=8)q.push([x,y(x)+15]);
 shape(L,ID,q,(x,v)=>{const g=v-y(x);return g>5?I[1]:g>4?I[0]:g<-11?I[x<-70?5:x<60?4:3]:g<-10?I[0]:I[x<-70?3:2];},{hi:1});for(const x of [-115,-61,61,115])stud(L,[x,y(x)-15]);
 for(let i=0;i<6;i++){round(L,ROOT[i],25,(a,b,d)=>d>24?I[0]:I[1]);}
 shape(L,ID,[[-11,-414],[11,-414],[18,-386],[-18,-386]],x=>I[x<-5?5:x<5?4:2],{hi:1});ringA(L,SIPH,8,15,I,5);round(L,SIPH,8.5,(a,b,d)=>d>7.5?I[0]:b>2?E[1]:I[0]);};
// 어깨: 볼트 박힌 원판
H.boss=(L,c,hot)=>{ringA(L,c,15,24,I,5);for(let k=0;k<8;k++){const a=(k+.5)*PI/4;stud(L,[c[0]+Math.cos(a)*19.5,c[1]+Math.sin(a)*19.5]);}ball(L,c,15.5,3);ringA(L,c,5,10,I,4);round(L,c,5,(i,j,d)=>d>4?I[0]:(hot<0?I:hot?M:S)[i<0&&j<0?(hot<0?3:5):hot<0?1:4]);};
// 굵은 데는 길고 가는 데는 짧은 마디
const cuts=(q,n)=>{const f=walk(q,200),w=[];let s=0;for(let i=0;i<n;i++){w.push(s);s+=1-.62*i/n;}return w.concat(s).map(v=>{const k=Math.round(v/s*200);return {p:f[k],v:k/200};});};
// 마디 하나: tf 자리에서 +x 로 l 만큼. w·e = 양 끝 반폭, sd = 바깥쪽, pi = 안쪽에 피스톤 홈이 난 뿌리 쪽 마디.
// 옆선은 곧고 끝은 둥글다: 다음 마디의 납작한 머리를 덮어서, 굽혀도 윤곽이 관처럼 이어진다
H.link=(L,tf,l,w,e,sd,pi)=>{const g=.92,W=w*g,Q=e*g,li=Math.cos(tf.a)*LY-Math.sin(tf.a)*LX,q=[[0,-W],[l,-Q]];
 for(let k=1;k<12;k++){const a=-PI/2+k*PI/12;q.push([l+Math.cos(a)*Q,Math.sin(a)*Q]);}q.push([l,Q],[0,W]);
 shape(L,tf,q,(x,y)=>{const f=cl(y/X.lerp(W,Q,cl(x/l,0,1)),-1,1),k=f*li;
  if(pi&&x>l*.3&&x<l*.84){const v=-sd*f;if(v>.3&&v<.78)return v<.4||v>.68||x<l*.3+1||x>l*.84-1?I[1]:I[x<l*.62?5:3];}
  return I[k>.5?6:k>.05?5:k>-.55?4:3];},{hi:1,lo:0,solid:1});};
// 관절 고리. q = 불빛 색 계단 (null 이면 꺼짐)
H.joint=(L,c,e,q)=>{const r=Math.max(4,e*.6),h=Math.max(2,r*.44);ringA(L,c,h,r,I,5);round(L,c,h+.6,(x,y,d)=>d>h-.4?I[0]:q?q[x<0&&y<0?(q===S||q===M?4:3):q===E?2:(q===S||q===M?3:1)]:I[1]);};
H.rodAt=(L,tf,l)=>rod(L,tf,[[0,0],[l,0]],4.6,'iron',5,{solid:1});
H.knob=(L,c)=>round(L,c,5,(x,y,d)=>d>4?I[0]:d>2?I[(x*LX+y*LY)/d>.2?6:4]:I[1]);
H.arm=(L,q,o)=>{const n=o.hunter?19:H.n,c=o.hunter?walk(q,n).map(p=>({p})):cuts(q,n),A5=o.hot?E:C,sd=q[80][0]<0?-1:1;
 for(let i=n-1;i>=0;i--){const a=link(c[i].p,c[i+1].p),l=a.l;
  if(o.hunter){H.rodAt(L,a.t,l);H.knob(L,c[i+1].p);continue;}
  const w=wid(c[i].v),e=wid(c[i+1].v);H.link(L,a.t,l,w,e,sd,i<3);H.joint(L,c[i+1].p,e,A5);}
 if(!o.hunter)H.boss(L,ROOT[o.i],o.hot);
 (o.hunter?H.club:H.tip)(L,c[n].p,link(c[n-1].p,c[n].p).t.a);};
H.tip=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;     // 포구를 감싼 갈고리 둘
 for(const s of SD){const t=s*li>0?7:5;shape(L,tf,[[-8,s*5],[-2,s*14],[12,s*17],[30,s*7],[14,s*10],[4,s*6]],(x)=>I[t],{hi:1});}
 shape(L,tf,[[-14,-8],[4,-9],[4,9],[-14,8]],(x,y)=>I[5+face(y/8,li)],{hi:1});shape(L,tf,[[2,-6],[13,-5],[13,5],[2,6]],(x,y)=>x>10?I[0]:I[4+face(y/6,li)]);};
H.club=(L,c,a)=>{const tf=at(c,a),li=Math.cos(a)*LY-Math.sin(a)*LX;    // 갈라진 창날
 shape(L,tf,[[-44,-6],[-30,-9],[-30,9],[-44,6]],(x,y)=>I[4+face(y/8,li)],{hi:1});
 for(const s of SD){const t=s*li>0?6:4;shape(L,tf,[[-34,s*2],[-26,s*12],[-34,s*21],[-8,s*19],[18,s*13],[46,s*2.5],[14,s*4]],(x,y)=>I[Math.abs(y)>(x<-8?13:13-(x+8)*.19)?t+1:t],{hi:1});}
 rod(L,tf,[[-28,0],[10,0]],3,'blood',2,{o:I[0]});};
H.socket=L=>{
 round(L,EYE,82,(i,j,d)=>{const v=(i*LX+j*LY)/d;return d>81?I[0]:d>70?I[v>.45?5:v<-.45?2:3]:d>69?I[0]:I[1];});   // 눈 둘레 받침
 for(const g of [31.5,90,148.5,206,270,334]){const a=g*PI/180,v=Math.cos(a)*LX+Math.sin(a)*LY,tf=at([EYE[0]+Math.cos(a)*70,EYE[1]+Math.sin(a)*70],a);shape(L,tf,[[-14,-7],[2,-9],[18,-12],[18,12],[2,9],[-14,7]],(x)=>I[(v>.3?6:v<-.4?3:4)-(x<0?1:0)],{hi:1});stud(L,tf.f([10,0]));}
 ringA(L,EYE,47,56,I,4);ball(L,EYE,47.5,3);
};
// 홍채: 조리개 날 다섯 장이 ph(0~1 = 한 날 폭)만큼 돈다. off = 꺼진 눈
H.iris=(L,c,ph=0,off=0,hue=E)=>{const q=off?I:hue,k0=off?1:0;round(L,c,29,(i,j,d)=>{if(d>28)return I[0];const v=(i*LX+j*LY)/d;if(d>25)return I[v>.3?5:3];if(d>24)return I[0];
 if(d<12)return d>11?q[2-k0]:q[0];const a=((Math.atan2(j,i)/(PI/2.5)+(d-12)*.018+ph)%1+1)%1;if(d>13&&d<23)return a<.1?I[0]:d>21?q[3-k0]:q[(v>.3?5:4)-k0*2];return q[1];});};
// 동공: 네모 불빛. r = 반 크기
H.pupil=(L,c,r,hue=E)=>round(L,c,r+2,(i,j)=>{const m=Math.max(Math.abs(i),Math.abs(j));return m<r&&Math.abs(i)+Math.abs(j)<r*2-1.2?hue[m<r*.5?6:4]:0;});
H.shine=(L,c)=>dots(L,c,['aab','aa.','b..'],{a:I[7],b:I[5]});
// 시선: 눈알 위로 홍채가 밀리고 동공은 조금 더 간다 (st.look = 도트 단위 벡터)
H.eye=(L,st)=>{const l=st.look||[2,6],c=[EYE[0]+l[0],EYE[1]+l[1]];H.socket(L);H.iris(L,c);H.pupil(L,[c[0]+l[0]*.25,c[1]+l[1]*.25],4);H.shine(L,[c[0]-l[0]*.15-10,c[1]-l[1]*.15-11]);};
// ---- 공통: 동력선 · 방어막 · 끊긴 자리 ----
function cable(L,i){const r=ROOT[i],a=PAN[i],d=[Math.cos(a),Math.sin(a)],e=[EYE[0]+d[0]*67,EYE[1]+d[1]*67],q=X.bez(r,[r[0],r[1]-46],[e[0]+d[0]*40,e[1]+d[1]*40],e,40);
 rod(L,ID,q,3.8,'iron',2);rod(L,ID,q,2.1,'cyan',2,{o:null});const p=walk(q,Math.round(q.reduce((s,v,k)=>k?s+Math.hypot(v[0]-q[k-1][0],v[1]-q[k-1][1]):0,0)/9));for(let k=1;k<p.length-1;k++){const l=link(p[k],p[k+1]).t;for(const v of [[1,0],[0,-1],[0,1],[-1,-1.6],[-1,1.6]]){const g=l.f(v);plot(cv,L,Math.floor(g[0])+cv.CX,Math.floor(g[1])+cv.CY,C[4]);}}}
function shield(L,gone){for(let j=0;j<6;j++){const h=PI/6-.075;round(L,EYE,SR+2,(x,y,d)=>{if(d<56.5)return 0;let a=Math.atan2(y,x)-PAN[j];a=Math.abs(Math.atan2(Math.sin(a),Math.cos(a)));const e=(h-a)*d;if(e<0)return 0;
  if(gone.includes(j))return d>63&&d<64.2&&((x+y)&2)?C[1]:0;if(e<1||d<57.5||d>SR+1)return C[0];if(e<4)return I[(x*LX+y*LY)/d>0?6:4];if(e<5)return C[0];return C[d>64?4:d>61?3:2];});}}
function stump(L,i,k){const r=ROOT[i];round(L,r,15,(a,b,d)=>d>14?I[0]:I[1]);[[-6,.5],[0,.1],[7,-.4]].forEach(([x,b],n)=>{rod(L,ID,X.bez([r[0]+x,r[1]+4],[r[0]+x*1.4,r[1]+16],[r[0]+x*1.8+b*8,r[1]+24+n*5],null,8),2.2,'iron',3);});round(L,r,6,(a,b)=>E[Math.abs(a)+Math.abs(b)<4?5:3]);
 for(const [x,y,c] of [[-9,30,5],[12,26,6],[4,40,5],[18,38,4]])for(const [u,v] of [[0,0],[1,0],[0,1],[1,1]])plot(cv,L,r[0]+x+u+cv.CX|0,r[1]+y+v+cv.CY|0,E[c]);}
function build(D,st={}){const cut=st.cut||[],hot=st.phase===3,ls=[],lay=(id,f)=>{const L=cv.layer();f(L);ls.push([id,L]);};
 for(const i of [6,7])lay('hunter'+(i-6),L=>D.arm(L,curve(i),{hunter:1,i}));
 lay('mantle',L=>D.body(L));lay('collar',L=>D.collar(L));lay('eye',L=>D.eye(L,st));
 if(!hot)lay('cables',L=>{for(let i=0;i<6;i++)if(!cut.includes(i))cable(L,i);});
 for(const i of [0,1,2,3,4,5])lay('arm'+i,L=>cut.includes(i)?stump(L,i):D.arm(L,curve(i),{i,hot}));
 if(!hot)lay('shield',L=>shield(L,cut));return ls;}
const merge=ls=>{const L=cv.layer();ls.forEach(([,l])=>over(L,l));return L;};
module.exports={at,both,shape,rod,round,ball,ringA,stud,dots,wid,lens,cable,shield,stump,TF,HINGE,SR,SIPH,LEAN,PAN,shade:SD,cv,A,N,Q,H,build,merge,curve,TIP,ROOT,EYE,walk,link,OUT};

// ---- 플레이 화면 합성 (1920×1104). 배경색은 background.gd, 벽은 ±311도트 ----
function bg(x,y,sy){const t=cl(sy,0,1),m=(a,b,k)=>a.map((v,i)=>(v+(b[i]-v)*k)*255),far=m([.17,.21,.27],[.08,.10,.13],t);if(Math.abs(x)>=311)return Math.abs(x)<313?[46,52,62]:Math.abs(x)>480?far.map(v=>v*.55):[7,8,10];
 const tw=(c,w,top,col)=>Math.abs(x-c)<w&&y>top?col.map((v,i)=>v*255*(1-.45*t)):null;return tw(-150,34,-900,[.13,.16,.2])||tw(236,30,-640,[.13,.16,.2])||tw(60,44,-560,[.2,.24,.3])||tw(-262,40,-420,[.2,.24,.3])||far;}
function shot(file,L,zoom,cy){const Wd=1920,Hd=1104,k=zoom/.27*Hd/900,o=new Uint8Array(Wd*Hd*4);for(let y=0;y<Hd;y++)for(let x=0;x<Wd;x++){const gx=Math.floor((x-Wd/2)/k),gy=Math.floor((y-Hd/2)/k+cy),X1=gx+cv.CX,Y1=gy+cv.CY,c=X1>=0&&Y1>=0&&X1<cv.W&&Y1<cv.H?L[Y1*cv.W+X1]:0;o.set([...(c?X.RGB[c]:bg(gx,gy,y/Hd)),255],(y*Wd+x)*4);}X.png(file,Wd,Hd,o);}
// kind 0 = 먹물 탄막 + 바깥 촉수 저격, 1 = 곤봉 저격 + 부채 탄
const ab=p=>[p[0]+cv.CX,p[1]+cv.CY];   // fx.js 는 캔버스 절대 칸을 받는다
function scene(D,kind,st){const L=merge(build(D,st)),me=kind?[-34,-238]:[46,-262],go=(i,q)=>{const p=walk(curve(i),40);return p[40];};
 const m=kind||(st&&st.cut||[]).includes(1)?go(7):go(1),src=kind?[SIPH[0],SIPH[1]]:go(4);
 for(let k=0;k<(kind?13:22);k++){const a=kind?PI/2+(k-6)*.2:k/22*2*PI,r=kind?[70,118,166]:[84,150];r.forEach((d,j)=>{const p=[src[0]+Math.cos(a+j*.1)*d,src[1]+Math.sin(a+j*.1)*d];if(Math.hypot(p[0]-me[0],p[1]-me[1])>26&&Math.abs(p[0])<304&&(k+j)%7)F.bolt(cv,L,ab(p),'amber');});}
 const a=Math.atan2(me[1]-m[1],me[0]-m[0]);F.sniperLine(cv,L,ab(m),ab(me),.6);F.muzzle(cv,L,ab(m),a,2);F.ship(cv,L,ab(me),.5);F.reticle(cv,L,ab(me),20,.4,0);return L;}
// 네 안을 1배 크기로 나란히 (왼쪽부터 A·B·C·D)
function sheet(file){const w=700,h=900,Wd=w*4,o=new Uint8Array(Wd*h*4);[A,N,Q,H].forEach((D,n)=>{const L=merge(build(D));for(let y=0;y<h;y++)for(let x=0;x<w;x++){const gx=x-w/2,gy=y-945,c=L[(gy+cv.CY)*cv.W+gx+cv.CX];o.set([...(c?X.RGB[c]:x<2&&n?[9,11,14]:[43,54,69]),255],(y*Wd+n*w+x)*4);}});X.png(file,Wd,h,o);}
module.exports.scene=scene;module.exports.shot=shot;
if(require.main===module){const only=process.argv[2];if(!only)sheet(OUT+'kraken-draft-compare.png');for(const D of [A,N,Q,H]){if(only&&only!==D.name)continue;const f=OUT+'kraken-draft-'+D.name;X.png(f+'.png',cv.W,cv.H,X.toRGBA(merge(build(D))));
 shot(f+'-play054.png',scene(D,0),.54,-440);shot(f+'-play0459.png',scene(D,1),.459,-430);
 shot(f+'-cut.png',scene(D,0,{cut:[1,2]}),.54,-440);shot(f+'-core.png',scene(D,1,{phase:3}),.54,-440);console.log(f);}}
