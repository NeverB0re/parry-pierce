// 탄막 요새 초안 → design/pixel/fortress.svg · .png   (실행: node tools/art/pixel/fortress.js [출력 이름] [open])
// 1칸 = 1도트 = 게임 1/0.27 유닛. 원점 = 바닥 가운데, 위가 음수.
// 좌표는 줄이기 전 크기(fortress.gd 유닛 × 0.27)로 적고 Z(90%)를 곱해 그린다. 도트·외곽선·리벳 크기는 줄지 않는다.
// 재질·빛·외곽선 규칙은 관측자(observer.js)와 같다: 면마다 한 색, 빛 받는 모서리만 밝은 1도트, 얼룩 없음.
const X=require('./pix.js');const {R,P,mir,cl,fill,tube,plot,line,over}=X;
const Z=.9,z=v=>Math.sign(v)*Math.round(Math.abs(v)*Z);
const cv=new X.Canvas(700,890,350,862,Z);
const I=R.iron,B=R.bone,E=R.blood,C=R.cyan,A=R.amber;
const pl=o=>Object.assign({r:'iron',t:3,bev:0,bk:.7,hi:2,wear:0,d:0,chip:-1},o);
const flat=o=>Object.assign({r:'iron',t:1,bev:0,hi:0,wear:0,d:0,out:null},o);
const bar=o=>Object.assign({r:'iron',t:3,a:2.4,edge:.3,wear:0,d:0},o);
// 게임용 내보내기(export_fortress.js)가 바꾸는 값. bare = 움직이는 포를 빼고 그린다, heat = 화구·방열판·창 (-1 꺼짐, 0 보통, 1 달아오름)
const M={bare:0,heat:0};
const side=(s,p)=>s>0?p:mir(p), SD=[-1,1];
// 네모: [x0,x1) × [y0,y1). 왼쪽·위 모서리가 밝고 오른쪽·아래가 어둡다. c = 면, l = 밝은 모서리, d = 어두운 모서리, o = 외곽선
const box=(L,x0,y0,x1,y1,c,o)=>boxD(L,z(x0),z(y0),z(x1),z(y1),c,o);
// 이름 끝의 D = 이미 줄인 도트 좌표
function boxD(L,x0,y0,x1,y1,c,{l=null,d=null,o=I[0]}={}){for(let y=y0;y<y1;y++)for(let x=x0;x<x1;x++){let k=c;
 if(o!==null&&(x===x0||x===x1-1||y===y0||y===y1-1))k=o;else{const e=o===null?0:1;if(l!==null&&(y===y0+e||x===x0+e))k=l;else if(d!==null&&(y===y1-1-e||x===x1-1-e))k=d;}
 plot(cv,L,x+cv.CX,y+cv.CY,k);}}
const boxS=(L,s,x0,y0,x1,y1,c,o)=>s>0?box(L,x0,y0,x1,y1,c,o):box(L,-x1,y0,-x0,y1,c,o);
const boxDS=(L,s,x0,y0,x1,y1,c,o)=>s>0?boxD(L,x0,y0,x1,y1,c,o):boxD(L,-x1,y0,-x0,y1,c,o);
const row=(L,x0,x1,y,c,dy=0)=>{for(let x=z(x0);x<z(x1);x++)plot(cv,L,x+cv.CX,z(y)+dy+cv.CY,c,1);};
const seam=(L,x0,x1,y)=>{row(L,x0,x1,y,I[0]);row(L,x0,x1,y,I[5],1);};
// 원: 중심이 칸 모서리라 좌우 짝이 칸 단위로 맞는다
function round(L,c,r,f){const n=Math.ceil(r)+1,gx=z(c[0])+cv.CX,gy=z(c[1])+cv.CY;for(let y=-n;y<n;y++)for(let x=-n;x<n;x++){const i=x+.5,j=y+.5,d=Math.hypot(i,j);if(d<=r){const k=f(i,j,d);if(k)plot(cv,L,gx+x,gy+y,k);}}}
function ball(L,c,r,t=2.6,ramp='iron'){r*=Z;const q=R[ramp];round(L,c,r,(i,j,d)=>{if(d>r-1.05)return q[0];
 const a=Math.hypot(i+r*.36,j+r*.42)/r,e=Math.hypot(i+r*.2,j+r*.24)/r;return q[cl(Math.round(a<.1?t+3.6:a<.25?t+2.3:e<.62?t+1:e<.93?t:t-1),1,q.length-1)];});}
const ring=(L,c,r,k)=>round(L,c,r*Z,(i,j,d)=>d>r*Z-1.05?k:0);
const STUD=['.75.','7631','5310','.10.'],studD=(L,x,y,r='iron')=>STUD.forEach((s,j)=>[...s].forEach((ch,i)=>{if(ch!=='.')plot(cv,L,x-2+i+cv.CX,y-2+j+cv.CY,R[r][Math.min(+ch,R[r].length-1)],1);}));
const stud=(L,x,y,r)=>studD(L,z(x),z(y),r);
const studs=(L,q)=>q.forEach(([x,y])=>{stud(L,x,y);stud(L,-x,y);});
function pair(L,pts,c,cl2=c,o={}){const T=cv.layer();line(cv,T,pts,c,Object.assign({},o,{keep:false}));for(let i=0;i<T.length;i++)if(T[i]){const k=i-i%cv.W+cv.W-1-i%cv.W;if(L[i])L[i]=c;if(L[k])L[k]=cl2;}}

// 다듬기: 한 칸짜리 돌기를 깎고 홈을 메운 뒤, 바깥 테두리를 딱 한 겹(o)으로 두른다. 기울어진 조각은 모두 이 길로 그린다. o = null 이면 모양만 다듬는다
function neat(T,o=null){const W=cv.W,q=[];let a=W,b=0,c=cv.H,d=0;for(let i=0;i<T.length;i++)if(T[i]){const x=i%W,y=i/W|0;a=Math.min(a,x);b=Math.max(b,x);c=Math.min(c,y);d=Math.max(d,y);}
 const nb=i=>[T[i-1],T[i+1],T[i-W],T[i+W]].filter(v=>v);
 for(let n=0;n<6;n++){q.length=0;for(let y=c;y<=d;y++)for(let x=a;x<=b;x++){const i=y*W+x,v=nb(i);if(T[i]?v.length<2:v.length>2)q.push([i,T[i]?0:v.sort((g,h)=>v.filter(u=>u===h).length-v.filter(u=>u===g).length)[0]]);}if(!q.length)break;for(const [i,k] of q)T[i]=k;}
 if(o!==null){const E=[];for(let y=c;y<=d;y++)for(let x=a;x<=b;x++){const i=y*W+x;if(T[i]&&nb(i).length<4)E.push(i);}for(const i of E)T[i]=o;}
 return T;}
const layer=f=>{const T=cv.layer();f(T);return T;};
const rod=(L,q,w,o)=>over(L,neat(layer(T=>tube(cv,T,q,w,{...o,out:null})),o.out===undefined?R[o.r][0]:o.out));   // 관
const poly=(L,q,o)=>over(L,neat(layer(T=>fill(cv,T,q,flat(o))),o.out??null));                                        // 다각형
// 띠: 이미 그린 조각의 외곽선 안쪽만 칠한다
const inlay=(L,q,w,o)=>{const T=layer(T=>tube(cv,T,q,w,{a:0,edge:0,wear:0,d:0,flat:1,...o,out:null}));for(let i=0;i<T.length;i++)if(T[i]&&L[i]&&L[i]!==I[0]&&L[i]!==B[0])L[i]=T[i];};
const snap=q=>q.map(p=>[z(p[0])/Z,z(p[1])/Z]);

// ---- 포 ----
// 포신들: c = 가운데, d = 방향. 게임용 회전 그림도 같은 함수를 쓴다
const ray=(c,d,n=[0,0],k=0)=>v=>[c[0]+n[0]*k+d[0]*v,c[1]+n[1]*k+d[1]*v];
function gunAt(L,c,d,len,w,t=2.8){const at=ray(c,d);rod(L,[at(0),at(len)],w,bar({flat:1,t}));rod(L,[at(len-w*1.7),at(len+1)],w+2,bar({flat:1,t:t+.5}));if(w>3.5)inlay(L,[at(len-w*.75),at(len-w*.75+1.6)],w+2,{r:'iron',t:1});}
function ciwsAt(L,c,d){const at=ray(c,d);rod(L,[at(0),at(17)],3,bar({flat:1,t:3.6}));rod(L,[at(12),at(18)],4.6,bar({flat:1,t:4.1}));ball(L,c,7,2.8);}
function spireAt(L,c,d){for(const t of [d,[-d[1],d[0]],[-d[0],-d[1]],[d[1],-d[0]]]){const at=ray(c,t);rod(L,[at(0),at(32)],4.4,bar({flat:1}));rod(L,[at(26),at(34)],6.4,bar({flat:1,t:3.5}));}}
function portAt(L,c,d){const at=ray(c,d);rod(L,[at(0),at(20)],6,bar({t:3.4,flat:1}));rod(L,[at(16),at(23)],8,bar({t:3.8,flat:1}));}
// 쌍포: 두 포신을 한 받침과 이음띠로 묶고, 포구 사이는 또렷하게 띄운다
function twinAt(L,c,d){const n=[-d[1],d[0]],m=ray(c,d),bone=o=>bar({r:'bone',a:1.8,flat:1,...o});rod(L,[m(0),m(42)],8,bone({t:1,a:.4}));
 for(const k of [-8,8]){const at=ray(c,d,n,k);rod(L,[at(0),at(54)],5,bone({t:2.6}));}
 rod(L,[m(27),m(32.5)],14.4,bone({t:3,a:1.4}));
 for(const k of [-8,8]){const at=ray(c,d,n,k);rod(L,[at(43),at(57)],6.4,bone({t:3.2}));inlay(L,[at(47.5),at(51)],7,{r:'blood',t:4});}}
// a = 세운 각도(라디안, 오른쪽 기준)
const barrel=(L,c,s,a,len,w,o={})=>gunAt(L,c,[Math.cos(a)*s,-Math.sin(a)],len,w,o.t);
function sponson(L,s,x,y,r,a,len,w){barrel(L,[x*s,y],s,a,len,w,{t:2.8});ball(L,[x*s,y],r,2.6);ring(L,[x*s,y],r-3,I[1]);round(L,[x*s,y],r*.38,(i,j,d)=>d>r*.38-1.05?I[0]:i+j<-2?I[7]:I[5]);}
function ciws(L,s,x,y){if(!M.bare)ciwsAt(L,[x*s,y],[Math.cos(1)*s,-Math.sin(1)]);}

// ---- 몸통 ----
// 한 층: 앞면 + 왼쪽 밝은 모서리면 + 오른쪽 어두운 모서리면. e = 모서리면 폭
function tier(L,[bw,tw,by,ty],e){const y0=z(ty),y1=z(by);for(let y=y0;y<y1;y++){const at=(p,q)=>Math.round((p+(q-p)*(y-y0)/(y1-1-y0))*Z),h=at(tw,bw),i=at(tw-e,bw-e-8);
 for(let x=-h;x<h;x++)plot(cv,L,x+cv.CX,y+cv.CY,y===y0||y===y1-1||x===-h||x===h-1||x===-i||x===i-1?I[0]:x===-h+1||x===-i-1?I[6]:x===i?I[2]:x<-i?I[4]:x>=i?I[1]:I[3]);}}
// 층 난간: 앞으로 나온 두꺼운 띠 + 흉벽. skip = 흉벽을 비울 자리
function cornice(L,hw,y,skip=()=>false){const H=z(hw),Y=z(y),h=12;
 for(let x=-H+8;x<=H-8;x+=1)for(let k=0;k<6;k++)if(L[(Y+h+k+cv.CY)*cv.W+x+cv.CX])plot(cv,L,x+cv.CX,Y+h+k+cv.CY,k<4?I[1]:I[2]);
 for(let x=9;x+14<=H;x+=24)for(const s of SD){if(skip((x+7)/Z))continue;boxDS(L,s,x,Y-13,x+14,Y+2,I[4],{l:I[6],d:I[2]});boxDS(L,s,x+5,Y-9,x+9,Y-4,I[1],{o:null});}
 boxD(L,-H,Y,H,Y+h,I[4],{l:I[7],d:I[2]});for(let x=-H+3;x<H-3;x++)plot(cv,L,x+cv.CX,Y+h-4+cv.CY,I[1]);
 for(let x=12;x<H-5;x+=24)for(const s of SD)studD(L,x*s,Y+5);}
const rib=(L,s,x,y0,y1,at=[y0+8,y1-8],w=11)=>{boxS(L,s,x,y0,x+w,y1,I[4],{l:I[6],d:I[2]});for(const y of at)stud(L,s*(x+w/2|0),y);};
// 아치 화구: 안쪽 불빛은 붉고 어둡게 (표적의 금빛·청록과 헷갈리지 않게)
function furnace(L,s,cx,y0,y1,w){cx=z(cx);y0=z(y0);y1=z(y1);w=2*Math.round(w*Z/2);const h=w/2,arch=(g,c)=>{for(let y=y0-g;y<y1+g;y++)for(let x=-h-g;x<h+g;x++){const j=y+.5-(y0+h);if(j<0&&Math.hypot(x+.5,j)>h+g)continue;const k=typeof c==='function'?c(x,y):c;plot(cv,L,cx*s+x+cv.CX,y+cv.CY,k);}};
 arch(4,I[0]);arch(3,(x,y)=>x<0||y<y0?I[5]:I[2]);arch(1,I[0]);
 arch(0,(x,y)=>{const v=y1-y-Math.abs(x+.5)*.5;const m=M.heat;return m<0?(v<4?E[1]:E[0]):v<4?R.ember[6+m]:v<10?E[3+m]:v<20?E[2+m]:E[1+m];});
 for(const x of [Math.floor(-h/2),(h/2|0)-1])for(let y=y0;y<y1;y++){plot(cv,L,cx*s+x+cv.CX,y+cv.CY,I[0]);plot(cv,L,cx*s+x+1+cv.CX,y+cv.CY,I[0]);}
 for(let x=-h;x<h;x++){plot(cv,L,cx*s+x+cv.CX,y0+h+cv.CY,I[0]);plot(cv,L,cx*s+x+cv.CX,y0+h+1+cv.CY,I[0]);}
 boxD(L,cx*s-h-6,y1+1,cx*s+h+6,y1+7,I[4],{l:I[6],d:I[2]});}

function towers(){const L=cv.layer();for(const s of SD){
 boxS(L,s,225,-690,277,-300,I[2],{l:I[4],d:I[1]});for(let y=-640;y<-320;y+=56){for(const k of [0,1])row(L,...(s>0?[227,276]:[-276,-227]),y,I[k*3],k);}
 for(const y of [-664,-608]){boxS(L,s,247,y,255,y+17,E[2],{o:I[0]});boxS(L,s,248,y+11,254,y+16,E[3],{o:null});}
 if(!M.bare){barrel(L,[251*s,-706],s,1.05,38,5,{t:2.8});ball(L,[251*s,-706],13,2.4);}
 for(const x of [220,237,254,271])boxS(L,s,x,-701,x+11,-688,I[2],{l:I[4]});boxS(L,s,220,-692,282,-681,I[3],{l:I[5],d:I[1]});}
 return L;}

function stacks(){const L=cv.layer();for(const s of SD){
 const x=s>0?126:-151,y0=z(-846),y1=z(-720);boxD(L,x,y0,x+25,y1,I[3],{l:I[5]});boxD(L,x+5,y0+1,x+8,y1-1,I[4],{o:null});boxD(L,x+16,y0+1,x+24,y1-1,I[1],{o:null});
 for(const y of [-816,-786,-756])boxS(L,s,137,y,171,y+7,I[4],{l:I[6],d:I[2]});boxS(L,s,135,-856,173,-843,I[4],{l:I[7],d:I[2]});}
 return L;}
// 굴뚝 불과 연기: 색 단계로만
const FLAME=['.....2......','.....22.....','....232.....','...2332..2..','...23332.2..','..2334332...','..23444332..','.2334554332.','.2344554432.','.2345665432.','..23566532..','..23455432..'];
function smoke(){const L=cv.layer();for(const s of SD){for(let k=5;k>=0;k--)round(L,[154*s+s*Math.round(Math.sin(k*1.4+1)*5+k*2),-876-k*13],8+(k<3?k:6-k)*1.5,(i,j)=>I[k<4&&Math.hypot(i+2.5,j+2.5)<5.5?4:3]);
 FLAME.forEach((t,j)=>[...t].forEach((ch,i)=>{if(ch!=='.')for(const [a,b] of [[0,0],[1,0],[0,1],[1,1]])plot(cv,L,z(154)*s-12+i*2+a+cv.CX,z(-856)-22+j*2+b+cv.CY,E[+ch]);}));}
 return L;}

function hull(){const L=cv.layer();
 // 3층
 tier(L,[213,192,-526,-729],22);seam(L,-180,180,-640);for(const s of SD){rib(L,s,118,-711,-552);furnace(L,s,152,-706,-672,14);}
 cornice(L,202,-737,x=>x<118||Math.abs(x-150)<16);for(const s of SD)ciws(L,s,150,-740);
 // 2층
 tier(L,[259,243,-310,-527],24);seam(L,-226,226,-430);for(const s of SD)rib(L,s,170,-506,-338,[-498]);
 cornice(L,253,-534,x=>x<18||Math.abs(x-84)<20||Math.abs(x-154)<14||Math.abs(x-199)<30);for(const s of SD)ciws(L,s,212,-538);
 for(const s of SD){boxS(L,s,122,-420,158,-372,I[2],{l:I[1],d:I[4]});for(const a of [128,152])for(const y of [-414,-378])stud(L,a*s,y);}
 // 1층
 tier(L,[310,297,-113,-312],28);seam(L,-272,272,-196);for(const s of SD)for(const x of [60,126,192,258])rib(L,s,x,-292,-128);
 for(const s of SD)for(const x of [99,165,231])furnace(L,s,x,-278,-222,26);
 for(const s of SD)for(const x of [99,165,231]){boxS(L,s,x-20,-184,x+20,-140,I[2],{l:I[1],d:I[4]});for(const a of [-14,14])for(const y of [-178,-146])stud(L,(x+a)*s,y);}
 // 1층 가운데: 방패꼴 장갑판
 fill(cv,L,P('M-46 -286 L46 -286 L46 -200 L0 -160 L-46 -200 Z'),pl({t:4,fn:x=>x>cv.CX?-1:0}));fill(cv,L,P('M-37 -277 L37 -277 L37 -205 L0 -172 L-37 -205 Z'),flat({t:2,out:I[0],fn:x=>x>cv.CX?-1:0}));
 pair(L,[[0,-268],[29,-268],[29,-208],[0,-179]],B[2],B[3]);fill(cv,L,P('M0 -250 L15 -228 L0 -200 L-15 -228 Z'),pl({t:4,fn:x=>x>cv.CX?-2:1}));studs(L,[[41,-281],[41,-242],[41,-204],[21,-184]]);stud(L,0,-281);
 cornice(L,307,-320,x=>x<30||[44.4,151.1,231.1].some(a=>Math.abs(x-a)<15));for(const s of SD)for(const x of [44.4,151.1,231.1])ciws(L,s,x,-324);
 return L;}

function sponsons(){const L=cv.layer();for(const s of SD){sponson(L,s,190,-668,14,.8,48,5);sponson(L,s,241,-462,16,.8,56,6);sponson(L,s,293,-251,18,.82,62,7);sponson(L,s,300,-170,18,.62,56,7);}return L;}

// 가운데 척추: 방열판과 도관 둘
function spine(){const L=cv.layer();for(const s of SD){const x=s>0?70:-82;boxD(L,x,z(-724),x+12,z(-474),I[3],{l:I[5]});boxD(L,x+7,z(-724)+1,x+11,z(-474)-1,I[1],{o:null});
  for(let y=-700;y<-490;y+=42)boxS(L,s,74,y,95,y+8,I[4],{l:I[6],d:I[2]});for(const y of [-676,-586])boxS(L,s,64,y,80,y+8,I[3],{l:I[5]});}
 box(L,-70,-700,70,-549,I[4],{l:I[7],d:I[2]});box(L,-63,-693,63,-556,I[0]);
 for(let k=0;k<10;k++){const y=-622+k*12;boxD(L,-54,y,54,y+7,I[3],{l:I[5],d:I[2],o:null});boxD(L,-54,y+8,54,y+9,E[M.heat<0?0:(k>6?3:k>3?2:1)+M.heat*2],{o:null});boxD(L,-54,y+9,54,y+10,E[M.heat<0?0:(k>6?2:1)+M.heat],{o:null});}
 box(L,-6,-694,6,-555,I[4],{l:I[6],d:I[2]});studs(L,[[66,-696],[66,-625],[66,-553]]);
 return L;}

// 지붕: 투구처럼 생긴 함교. 창이 눈구멍이 된다
function roof(){const L=cv.layer();
 for(const s of SD){rod(L,X.bez([88*s,-800],[126*s,-818],[128*s,-868],[104*s,-908]),v=>10*Math.pow(1-v,.75)+1,{r:'bone',t:2.7,a:1.7,edge:.2,wear:0,d:0,gv:1.4,fn:(x,y,u,v)=>v<.9&&(v*9.5)%1<.12?-1.6:0});}
 fill(cv,L,P('M0 -822 L70 -818 L97 -806 L104 -776 L116 -737 L-116 -737 L-104 -776 L-97 -806 L-70 -818 Z'),pl({t:4,fn:(x,y)=>{const u=(x-cv.CX)/Z,a=Math.abs(u),v=(y-cv.CY)/Z;return (u>0?-1:0)+(a>84+(v+800)*.3?-1:0)+(v>-782?-1:0);}}));
 fill(cv,L,P('M-96 -809 L96 -809 L101 -788 L-101 -788 Z'),pl({t:5,hi:2,fn:x=>x>cv.CX?-1:0}));
 box(L,-91,-806,91,-791,I[0]);for(let k=-3;k<=3;k++){const x=k*20;boxD(L,x-7,-723,x+7,-715,M.heat<0?I[1]:A[3],{l:M.heat<0?I[2]:A[5],o:null});}
 for(const s of SD)boxS(L,s,82,-812,96,-784,I[4],{l:I[6],d:I[2]});studs(L,[[89,-807],[89,-789]]);
 // 볏
 box(L,-6,-838,6,-806,I[4],{l:I[6],d:I[1]});box(L,-10,-812,10,-805,I[4],{l:I[6],d:I[2]});
 for(const s of SD)for(let k=0;k<4;k++)boxDS(L,s,40+k*11,-697,44+k*11,-675,I[0],{o:null,l:I[1]});
 // 회전 포탑
 if(M.bare)return L;
 spireAt(L,[0,-756],[Math.SQRT1_2,Math.SQRT1_2]);
 ball(L,[0,-756],19,2.8);ring(L,[0,-756],15,I[1]);round(L,[0,-756],7.5,(i,j,d)=>d>6.4?I[0]:i+j<-2?R.brass[5]:R.brass[4]);
 return L;}

// 포대 문과 코어. open = 0 닫힘, 1 열림
// 드러난 코어 = 때릴 곳: 부술 장치 넷과 같은 표시(뼈빛 테 + 붉은 보석)를 가장 크고 밝게 쓰고, 빛이 방과 문틀까지 비친다.
// beat = 맥박 0 쉼 · 1 번쩍 (게임에서는 두 장을 번갈아 쓴다)
const GC=[0,-418];
// what = 그릴 것: r 방과 틀, s 장갑 조각, g 보석
function core(beat=0,what='rsg',shards=[0,1,2,3,4,5,6,7]){const L=cv.layer(),oct=(r,o=Math.PI/8)=>[...Array(8)].map((_,i)=>[GC[0]+Math.cos(o+i*Math.PI/4)*r,GC[1]+Math.sin(o+i*Math.PI/4)*r]);
 if(what.includes('r')){
 // 방: 코어에서 멀수록 한 단씩 어두워지는 붉은 빛
 box(L,-68,-472,68,-364,E[0]);for(const [r,t] of [[76,1],[66,2]])for(let y=z(-471);y<z(-365);y++)for(let x=z(-67);x<z(67);x++)if(Math.max(Math.abs(x+.5),Math.abs(y+.5-z(GC[1])),(Math.abs(x+.5)+Math.abs(y+.5-z(GC[1])))*.7071)<r*Z)plot(cv,L,x+cv.CX,y+cv.CY,E[t-(beat?0:1)]);
 for(const s of SD)for(const a of [.785,-.785])rod(L,[[s*36,GC[1]-Math.sign(a)*36],[s*66,GC[1]-Math.sign(a)*52]],6,bar({r:'ember',t:3.4}));
 fill(cv,L,oct(56),pl({r:'bone',t:3,hi:2,out:B[0],fn:x=>x>cv.CX?-1:0}));
 for(let i=0;i<8;i++){const a=Math.PI/8+i*Math.PI/4;stud(L,GC[0]+Math.cos(a)*50.5,GC[1]+Math.sin(a)*50.5,'bone');}
 fill(cv,L,oct(46),flat({r:'blood',t:2+beat,out:B[0]}));fill(cv,L,oct(35),flat({r:'blood',t:3+beat}));fill(cv,L,oct(25),flat({r:'blood',t:4+beat}));}
 // 남은 장갑 조각: 어두운 강철이라 사이로 새는 빛이 또렷하다. 안쪽 모서리는 달궈져 있다
 if(what.includes('s'))for(const i of shards){const a=i*Math.PI/4,h=Math.PI/8-.13,q=(r,b)=>[GC[0]+Math.cos(b)*r,GC[1]+Math.sin(b)*r];
  poly(L,[q(43,a-h),q(43,a+h),q(29,a+h*.8),q(29,a-h*.8)],{t:[2,1,1,2,3,4,4,3][i],out:I[0]});}
 // 보석: 어두운 테로 빛에서 떼어 낸다
 if(!what.includes('g'))return L;
 const k=beat?1.12:1,G=[[0,-27],[17,0],[0,27],[-17,0]].map(p=>[p[0]*k,p[1]*k+GC[1]]),N=G.map(p=>[p[0]*.5,GC[1]+(p[1]-GC[1])*.5]);
 fill(cv,L,G.map(p=>[p[0]*1.2,GC[1]+(p[1]-GC[1])*1.15]),flat({r:'blood',t:0}));
 [0,1,2,3].forEach(i=>{const j=(i+1)%4;fill(cv,L,[G[i],G[j],N[j],N[i]],flat({r:'blood',t:Math.min(6,[5,4,5,6][i]+beat)}));fill(cv,L,[N[i],N[j],GC],flat({r:'blood',t:[7,6,7,7][i]+(beat&&i===1?1:0)}));});
 return L;}
// 문틀의 강철이 코어 빛을 받는다: 코어를 마주 보는 안쪽 턱과 밀려난 문짝 끝만 불빛 색으로 바꾼다
function lit(L){for(let y=z(-472)-4;y<z(-364)+4;y++)for(let x=z(-68)-4;x<z(68)+4;x++){const i=(y+cv.CY)*cv.W+x+cv.CX,k=I.indexOf(L[i]);if(k>0)L[i]=R.ember[Math.min(k+2,7)];}return L;}
// 번쩍일 때 문틀 밖으로 퍼지는 팔각 고리 (또렷한 2도트 선)
function pulse(){const L=cv.layer(),c=z(GC[1]);for(let y=-110;y<110;y++)for(let x=-110;x<110;x++){const i=Math.abs(x+.5),j=Math.abs(y+.5),d=Math.max(i,j,(i+j)*.7071);if(d>96&&d<=99)plot(cv,L,x+cv.CX,y+c+cv.CY,E[d>97?5:3]);}return L;}
// 문 가운데 자물쇠: 장치 하나 = 전선 하나 = 빗장 하나 = 자물쇠 한 칸. on 번호는 fortress.gd 부위 0~3 (왼포대·오른포대·왼발사대·오른발사대)
const LC=[0,-421],LY=[-456,-386],ON=[1,1,1,1];
function lock(L,on){for(let i=0;i<4;i++){const s=SD[i%2],y=LY[i>>1],v=i<2?-1:1;
  const q=on[i]?[[70*s,y],[36*s,y],[20*s,LC[1]+v*20]]:[[70*s,y],[57*s,y]];
  rod(L,q,7,bar({t:4,a:2}));if(on[i]){rod(L,q,3.6,bar({t:0,a:0,edge:0,out:null}));rod(L,q,2.2,{r:'cyan',t:3,a:0,edge:0,wear:0,d:0,out:null});}
  else boxS(L,s,54,y-8,60,y+8,I[4],{l:I[6],d:I[2]});}
 const r=31*Z;round(L,LC,r,(i,j,d)=>{
  if(d>r-1.05)return B[0];if(d>r-4)return i+j<-9?B[5]:i+j>9?B[2]:B[4];if(d>r-5.05)return B[0];
  if(d<12*Z)return d>12*Z-1.05?I[0]:(Math.abs(i)<2.6&&j>-5&&j<0)||(Math.abs(i)<1.6&&j>=0&&j<6)?I[0]:i+j<-6?I[6]:i+j>6?I[3]:I[4];
  if(Math.abs(i)<2||Math.abs(j)<2)return I[1];if(Math.abs(i)<3||Math.abs(j)<3||d<12*Z+1)return I[0];
  const k=(i>0?1:0)+(j>0?2:0);if(!on[k])return d>r-7?I[0]:I[1];return d>r-7||d<12*Z+3?C[2]:Math.abs(i)+Math.abs(j)<22?C[4]:C[3];});}
// leaf = 문짝: 0 없음, 1 자물쇠까지, 2 문짝만
function gate(open=0,on=ON,leaf=1){const L=cv.layer();
 // 틀: 두꺼운 문설주와 뼈빛 테
 if(leaf)for(const s of SD){const x0=1+(open?57:0);                      // 문짝: 열리면 양옆으로 밀려 끝만 보인다
  boxS(L,s,x0,-472,68,-364,I[3],{l:I[5],d:I[1]});if(!open){for(const y of [-436,-400])for(const k of [0,1])row(L,...(s>0?[2,67]:[-67,-2]),y,I[k*5],k);
   for(const x of [9,59])for(const y of x<20?[-466,-370]:[-442,-430,-406,-370])stud(L,x*s,y);   // 빗장에 반쯤 가리는 자리는 비운다
   }}
 if(leaf&&!open){for(let y=z(-471);y<z(-365);y++){plot(cv,L,cv.CX-1,y+cv.CY,I[0]);plot(cv,L,cv.CX,y+cv.CY,I[0]);}if(leaf<2)lock(L,on);}
 const F=(x0,y0,x1,y1)=>box(L,x0,y0,x1,y1,I[4],{l:I[6],d:I[2]});F(-86,-489,86,-471);F(-86,-365,86,-347);for(const s of SD)boxS(L,s,67,-472,86,-364,I[4],{l:I[6],d:I[2]});
 // 뼈빛 테: 문구멍 외곽선 바로 바깥을 한 칸으로 두른다
 for(let y=-426;y<=-328;y++)for(let x=-62;x<=61;x++)if(y===-426||y===-328||x===-62||x===61)plot(cv,L,x+cv.CX,y+cv.CY,B[3]);
 studs(L,[[77,-480],[40,-480],[77,-356],[40,-356]]);stud(L,0,-480);
 // 문 아래 포구
 box(L,-18,-362,18,-346,I[2],{l:I[5],d:I[1]});if(M.bare)return L;portAt(L,[0,-354],[0,1]);ball(L,[0,-354],8,3);
 return L;}

// 동력관과 잠금등 (청록 = 문을 잠근 힘). 보석 → 몸통 속 동력로 → 연결구 → 전선이 한 줄로 이어진다
// 동력로: 몸통에 파인 홈으로 보이는 청록 심. 세로(x 가운데) 또는 가로(y 가운데)
function vein(L,s,x0,y0,x1,y1){boxS(L,s,x0,y0,x1,y1,C[3],{o:B[0]});}
// 연결구: 몸통과 같은 뼈빛 주름 이음새. 몸통에서 멀어질수록 가늘어진다. down = 아래로, 아니면 안쪽 옆으로
function port(L,s,x,y,down,live){const X0=z(x),Y0=z(y),c=live?[B[3],B[5],B[1]]:[B[1],B[2],B[0]];
 [[12,5],[10,4],[9,4]].reduceRight((_,[h,t],i)=>{const a=[0,4,7][i],o={l:c[1],d:c[2],o:B[0]};
  down?boxDS(L,s,X0-h,Y0+a,X0+h,Y0+a+t,c[0],o):boxDS(L,s,X0-a-t,Y0-h,X0-a,Y0+h,c[0],o);},0);}
const PIPES=[[[186,-566],[186,-536],[105,-456],[72,-456]],[[206,-370],[187,-370],[165,-348],[113,-348],[94,-386],[72,-386]]];
// 꺾은선 q 의 길이 비율 a~b 구간
function part(q,a,b){const D=q.slice(1).map((p,i)=>Math.hypot(p[0]-q[i][0],p[1]-q[i][1])),T=D.reduce((x,y)=>x+y,0),o=[];let at=0;
 D.forEach((d,i)=>{const f=k=>[q[i][0]+(q[i+1][0]-q[i][0])*k,q[i][1]+(q[i+1][1]-q[i][1])*k],u=(a*T-at)/d,v=(b*T-at)/d;if(v>0&&u<1){if(!o.length)o.push(f(Math.max(0,u)));o.push(f(Math.min(1,v)));}at+=d;});return o;}
// 전선: 굵은 피복 + 청록 심 + 문을 향해 흐르는 화살 빛. 끊기면 심이 꺼지고 가운데가 떨어져 나간다
// which = 그릴 전선, flow = 화살 빛이 흐른 정도 0~1 (화살 한 칸 기준), -1 이면 화살 없음
function pipes(on=ON,which=[0,1,2,3],flow=0){const L=cv.layer();for(const n of which){const s=SD[n%2],q=PIPES[n>>1],T=cv.layer(),live=on[n];
  const runs=live?[q]:[part(q,.42,1)];if(!live){const e=part(q,0,.13),m=e[e.length-1];runs.push([...e,[m[0]-3,m[1]+16]]);}
  for(const c of runs.map(live?snap:c=>c)){rod(T,c,7.6,bar({t:3.2,a:1.6,edge:.2,flat:1}));rod(T,live?c:c[c.length-1][0]===q[q.length-1][0]?part(c,.09,1):part(c,0,.7),4.4,bar({t:0,a:0,edge:0,out:null}));if(live)rod(T,c,3,{r:'cyan',t:2,a:0,edge:0,wear:0,d:0,out:null});}
  // 화살 빛: 심의 칸마다 관을 따라 잰 거리를 구해 칠한다. 심 밖으로 나가거나 꺾인 데서 일그러지지 않는다
  if(live&&flow>=0){const Q=q.map(p=>[z(p[0]),z(p[1])]),D=Q.slice(1).map((p,i)=>Math.hypot(p[0]-Q[i][0],p[1]-Q[i][1])),len=D.reduce((a,b)=>a+b,0),gap=len/Math.round(len/15.3);
   for(let i=0;i<T.length;i++){if(T[i]!==C[2])continue;const x=i%cv.W-cv.CX+.5,y=(i/cv.W|0)-cv.CY+.5;let best=1e9,at=0,sum=0;D.forEach((d,k)=>{const ux=(Q[k+1][0]-Q[k][0])/d,uy=(Q[k+1][1]-Q[k][1])/d,t=cl((x-Q[k][0])*ux+(y-Q[k][1])*uy,0,d),e=Math.hypot(x-Q[k][0]-ux*t,y-Q[k][1]-uy*t);if(e<best){best=e;at=sum+t;}sum+=d;});
    if((((at+best-flow*gap)%gap)+gap)%gap<3)T[i]=C[5];}}
  // 관은 오른쪽 모양을 뒤집어 쓰고, 둥근 부품은 빛 방향이 같도록 양쪽을 따로 그린다
  for(let i=0;i<T.length;i++)if(T[i])L[s>0?i:i-i%cv.W+cv.W-1-i%cv.W]=T[i];
  const seg=q.map((p,i)=>i?Math.hypot(p[0]-q[i-1][0],p[1]-q[i-1][1]):0),sum=a=>a.reduce((x,y)=>x+y,0),at=i=>sum(seg.slice(0,i+1))/sum(seg);
  q.forEach(([x,y],i)=>{if(i===0||i===q.length-1)return;if(!live&&!(at(i)<.12||at(i)>.42))return;round(L,[x*s,y],7.4,(a,b,d)=>d>6.35?I[0]:a+b<-1?I[6]:I[4]);});
  // 양 끝: 장치 쪽 연결구, 문 쪽 잠금쇠
  if(n<2)port(L,s,186,-572,1,live);else port(L,s,214,-370,0,live);
  const g=q[q.length-1];boxS(L,s,g[0]-7,g[1]-13,g[0]+11,g[1]+13,B[2],{l:B[4],d:B[1],o:B[0]});
  for(const [x,y] of [g])round(L,[x*s,y],9,(a,b,d)=>d>7.95?B[0]:d>5.9?B[a+b<0?5:3]:d>4.9?B[0]:live?(a+b<-2?C[5]:C[3]):I[0]);
}
 return L;}

// 부술 수 있는 장치: 몸보다 밝은 뼈빛 장갑 + 붉은 보석 눈 + 가시. 셋을 함께 가진 것은 이 넷뿐이다
function gem(L,x,y,w=8,h=11){round(L,[x,y],(h+4)*Z,(i,j,d)=>d>(h+4)*Z-1.05?B[0]:d>(h+4)*Z-3?(i+j<0?B[4]:B[2]):d>(h+4)*Z-4?B[0]:E[0]);
 const G=[[0,-h],[w,0],[0,h],[-w,0]].map(p=>[p[0]+x,p[1]+y]),M=G.map(p=>[x+(p[0]-x)*.45,y+(p[1]-y)*.45]);
 for(let i=0;i<4;i++){const j=(i+1)%4;fill(cv,L,[G[i],G[j],M[j],M[i]],flat({r:'blood',t:[4,3,4,5][i]}));fill(cv,L,[M[i],M[j],[x,y]],flat({r:'blood',t:[6,5,6,7][i]}));}}
const thorn=(L,a,b,c,w=5)=>rod(L,X.bez(a,[(a[0]+c[0])/2,(a[1]+c[1])/2],b,c),v=>w*Math.pow(1-v,.75)+.7,{r:'bone',t:3.4,a:1.6,edge:.2,wear:0,d:0,gv:.8});
// 부서진 자리: 찢긴 받침과 그을린 그루터기
const JAG=(L,s,x0,x1,y,h)=>poly(L,side(s,[[x0,y],[x0,y-h*.7],[x0+(x1-x0)*.2,y-h*.35],[x0+(x1-x0)*.38,y-h],[x0+(x1-x0)*.55,y-h*.3],[x0+(x1-x0)*.75,y-h*.8],[x1,y-h*.4],[x1,y]]),{t:2,out:I[0]});
// what = t 가시, b 포신, f 몸과 받침
function batteries(on=ON,what='tbf'){const L=cv.layer();for(const s of SD){
 if(!on[s<0?0:1]){JAG(L,s,168,204,-588,22);boxS(L,s,160,-590,212,-572,B[1],{l:B[2],d:B[0],o:B[0]});boxS(L,s,182,-590,190,-572,I[0],{o:B[0]});continue;}
 const c=[186*s,-606];
 // 뒤로 뻗은 가시
 if(what.includes('t')){thorn(L,[176*s,-604],[158*s,-612],[158*s,-644],6);thorn(L,[203*s,-592],[222*s,-596],[234*s,-616],6);}
 if(what.includes('b'))twinAt(L,c,[Math.cos(.87)*s,-Math.sin(.87)]);
 if(!what.includes('f'))continue;
 ball(L,c,23,2,'bone');gem(L,c[0],c[1]);
 boxS(L,s,160,-590,212,-572,B[2],{l:B[4],d:B[1],o:B[0]});vein(L,s,182,-588,190,-572);for(const x of [168,204])stud(L,x*s,-581,'bone');}
 return L;}
// what = t 가시, h 탄두, f 몸
function silos(on=ON,what='thf'){const L=cv.layer();for(const s of SD){
 if(!on[s<0?2:3]){JAG(L,s,214,262,-350,34);boxS(L,s,210,-352,266,-341,B[1],{l:B[2],d:B[0],o:B[0]});continue;}
 if(what.includes('t')){thorn(L,[258*s,-392],[274*s,-396],[282*s,-420],6);thorn(L,[258*s,-362],[276*s,-364],[288*s,-384],6);}
 // 뚜껑 위로 솟은 유도탄 탄두
 if(what.includes('h'))for(const c of [200,214,228]){boxDS(L,s,c-6,-382,c+6,-364,B[2],{l:B[4],d:B[1],o:B[0]});poly(L,[[0,-399],[6,-387],[6,-378],[-6,-378],[-6,-387]].map(p=>[(c*s+p[0])/Z,p[1]/Z]),{r:'blood',t:3,out:B[0],fn:px=>px-cv.CX-c*s<-1?1:-1});}
 if(!what.includes('f'))continue;
 boxDS(L,s,193,z(-404),235,z(-344),B[2],{l:B[4],d:B[1],o:B[0]});boxS(L,s,219,-388,257,-352,B[1],{l:B[0],d:B[3],o:B[0]});
 vein(L,s,214,-374,226,-366);gem(L,238*s,-370);
 boxS(L,s,210,-410,266,-396,B[3],{l:B[5],d:B[1],o:B[0]});boxS(L,s,210,-352,266,-341,B[2],{l:B[4],d:B[1],o:B[0]});
 for(const x of [217,238,259]){stud(L,x*s,-403,'bone');stud(L,x*s,-346,'bone');}}
 return L;}

function wheel(L,x,y,rot=0){const co=Math.cos(rot),si=Math.sin(rot),X0=(i,j)=>Math.abs(rot?i*co+j*si:i)<3||Math.abs(rot?j*co-i*si:j)<3;round(L,[x,y],20,(i,j,d)=>d>18.9?I[0]:d>14.5?(i+j<-13?I[5]:i+j>14?I[2]:I[3]):d>13.4?I[0]:X0(i,j)?I[4]:d>11?I[4]:I[1]);ring(L,[x,y],12,I[0]);round(L,[x,y],6.5,(i,j,d)=>d>5.4?I[0]:i+j<-2?R.brass[5]:R.brass[3]);}
// ph = 궤도판이 밀린 칸 수. 판 두 장(30칸)에 바퀴가 한 살(90도)만큼 돈다
function treads(ph=0){const L=cv.layer(),slide=(s,t)=>{if(!ph)return;const T=cv.layer();t(T);const x0=cv.CX+(s>0?30:-270),y0=cv.CY-19;for(let y=y0;y<cv.CY;y++)for(let x=0;x<240;x++){const c=T[y*cv.W+x0+x];L[y*cv.W+x0+(x+ph)%240]=c;}};
 box(L,-24,-120,24,-30,I[1]);
 for(const s of SD){poly(L,side(s,P('M34 -113 L298 -113 L310 -98 L310 -20 L298 -5 L34 -5 L22 -20 L22 -98 Z')),{t:1,out:I[0]});
  for(const x of [20,270])for(let y=-88;y<-20;y+=14)boxDS(L,s,x,y,x+9,y+14,I[3],{l:I[5],d:I[1]});   // 양 끝의 궤도판은 바퀴 뒤로 돈다
  for(let k=0;k<6;k++)wheel(L,(46+48*k)*s,-56,ph/30*Math.PI/2);
  // 궤도판: 바닥과 양 끝
  const plates=T=>{for(let x=30;x<270;x+=15){boxDS(T,s,x+5,-6,x+10,-1,I[2]);boxDS(T,s,x,-19,x+15,-4,I[3],{l:I[5],d:I[1]});}};plates(L);slide(s,T=>{for(let y=cv.CY-19;y<cv.CY;y++)for(let x=0;x<cv.W;x++)T[y*cv.W+x]=L[y*cv.W+x];});
  // 바닥판이 말려 올라가는 모서리: 흐르는 판이 여기서 가려진다
  for(const q of [[[20,-20],[33,-20],[33,-4],[29.7,-4],[20,-14.3]],[[280,-20],[267,-20],[267,-4],[270.3,-4],[280,-14.3]]])poly(L,side(s,q.map(p=>[p[0]/Z,p[1]/Z])),{t:3,out:I[0]});
  // 바퀴 위를 덮는 치마 장갑: 관측자 허리 갑옷과 같은 둥근 판
  for(let k=0;k<6;k++){const x=22+48*k;fill(cv,L,side(s,P(`M${x} -124 L${x+48} -124 L${x+48} -80 L${x+38} -70 L${x+10} -70 L${x} -80 Z`)),pl({t:3,hi:2,fn:(px)=>{const u=(px-cv.CX)/Z-(x+24)*s;return u>14?-1:u<-14?1:0;}}));stud(L,(x+24)*s,-78);}
  }
 // 모서리에 잘려 가늘게 남은 바닥 돌기는 지운다
 for(let y=cv.CY-4;y<cv.CY;y++)for(let x=0,n=0;x<cv.W;x++){if(L[y*cv.W+x])n++;else{if(n&&n<4)L.fill(0,y*cv.W+x-n,y*cv.W+x);n=0;}}
 // 허리띠
 box(L,-314,-126,314,-111,I[2],{o:I[0]});row(L,-313,313,-126,B[3],1);row(L,-313,313,-126,B[2],2);row(L,-313,313,-111,B[2],-2);for(let x=20;x<278;x+=22)for(const s of SD)studD(L,x*s,-106);
 for(const s of SD)boxS(L,s,304,-130,318,-108,I[4],{l:I[6],d:I[2]});
 return L;}
// 뱃머리 충각: 궤도 사이의 쐐기와 이빨
function ram(){const L=cv.layer();
 for(const s of SD)for(const [x,w,y] of [[12,9,-6],[31,9,-12],[50,8,-20]])rod(L,[[x*s,-52],[x*s,y]],v=>w*Math.pow(1-v,.7)+.8,{r:'bone',t:2.8,a:1.5,edge:.2,wear:0,d:0,gv:.8});
 poly(L,snap(P('M-46 -138 L46 -138 L64 -104 L64 -62 L46 -42 L0 -34 L-46 -42 L-64 -62 L-64 -104 Z')),{t:4,out:I[0],fn:(x,y)=>(x>cv.CX?-1:0)+(y-cv.CY>-56?-1:0)});
 // 위쪽 빗면: 왼쪽은 밝고 오른쪽은 어둡다
 for(let y=-123;y<-95;y++){const k=41+Math.round(9*(y+124)/29);for(let x=k;x<60;x++)for(const s of SD){const i=(y+cv.CY)*cv.W+cv.CX+(s>0?x:-1-x);if(L[i]&&L[i]!==I[0])L[i]=x===k?I[0]:s<0?I[5]:I[2];}}
 for(const [x0,x1,c] of [[-40,0,I[6]],[0,40,I[5]]])for(let x=x0;x<x1;x++)plot(cv,L,x+cv.CX,-123+cv.CY,c,1);for(let y=-92;y<-57;y++)plot(cv,L,cv.CX-57,y+cv.CY,I[6],1);
 for(let y=-123;y<-32;y++){plot(cv,L,cv.CX,y+cv.CY,I[0],1);plot(cv,L,cv.CX-1,y+cv.CY,I[7],1);}
 for(const [y,w] of [[-56,57],[-95,57]])for(let x=-w;x<w;x++){plot(cv,L,x+cv.CX,y+cv.CY,I[0],1);plot(cv,L,x+cv.CX,y+1+cv.CY,x<0?I[6]:I[4],1);}
 studs(L,[[54,-96],[54,-70],[36,-52],[14,-49],[38,-122],[14,-122]]);
 // 눈: 가늘게 뜬 불빛
 for(const s of SD){const T=neat(layer(T=>fill(cv,T,side(s,P('M13 -78 L42 -90 L43 -83 L15 -74 Z')),flat({r:'blood',t:3}))));for(let i=0;i<T.length;i++)if(T[i])for(let b=-2;b<3;b++)for(let a=-2;a<3;a++)if(Math.abs(a)+Math.abs(b)<4)L[i+b*cv.W+a]=I[0];over(L,T);}
 return L;}

// 몸통은 배경 몫: 모서리선·리벳·배관의 밝은 칸과 화구 불빛을 한 단계 낮춘다. 포대·전선·자물쇠·코어·포구는 그대로라 저절로 앞에 선다
const CALM=new Map([[I[8],I[6]],[I[7],I[5]],[I[6],I[5]],[I[5],I[4]],[B[5],B[3]],[B[4],B[3]],[B[3],B[2]],[R.ember[7],R.ember[6]],[R.ember[6],R.ember[5]],[E[5],E[4]],[E[4],E[3]],[E[3],E[2]],[E[2],E[1]],[A[5],A[3]],[A[3],A[2]]]);
const calm=L=>L.map(k=>CALM.get(k)??k);

// on = 살아 있는 장치 [왼포대,오른포대,왼발사대,오른발사대], open = 문 열림 (장치를 다 부순 상태)
function assemble({open=0,on=open?[0,0,0,0]:ON,beat=0}={}){return [['smoke',smoke()],['stacks',calm(stacks())],['towers',calm(towers())],['hull',calm(hull())],['spine',calm(spine())],['roof',calm(roof())],['sponsons',sponsons()],...(open?[['core',core(beat)]]:[]),['gate',open?lit(gate(open,on)):gate(open,on)],
 ['batteries',batteries(on)],['silos',silos(on)],['pipes',pipes(on)],...(open&&beat?[['pulse',pulse()]]:[]),['treads',treads()],['ram',ram()]];}
// 실행 인자: open 또는 1010 같은 장치 상태
const state=a=>a==='open'?{open:1}:a==='beat'?{open:1,beat:1}:/^[01]{4}$/.test(a||'')?{on:[...a].map(Number)}:{};
module.exports={cv,assemble,state,calm,M,Z,z,SD,ON,GC,LC,LY,FLAME,bar,pl,flat,box,boxD,boxS,round,ball,ring,stud,neat,poly,gunAt,ciwsAt,spireAt,portAt,twinAt,towers,stacks,hull,spine,roof,core,lit,lock,gate,pipes,batteries,silos,gem,treads,ram,PIPES};
if(require.main===module){const G=assemble(state(process.argv[3])),K=cv.layer(),out=process.argv[2]||__dirname+'/../../../design/pixel/fortress';for(const [,L] of G)over(K,L);X.png(out+'.png',cv.W,cv.H,X.toRGBA(K));
 require('fs').writeFileSync(out+'.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W}" height="${cv.H}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n');}
