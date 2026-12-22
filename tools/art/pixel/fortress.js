// 탄막 요새 초안 → design/pixel/fortress.svg · .png   (실행: node tools/art/pixel/fortress.js [출력 이름] [open])
// 1칸 = 1도트 = 게임 1/0.27 유닛. 원점 = 바닥 가운데, 위가 음수. 포좌·코어·잠금등 위치는 fortress.gd 유닛 × 0.27 이다.
// 재질·빛·외곽선 규칙은 관측자(observer.js)와 같다: 면마다 한 색, 빛 받는 모서리만 밝은 1도트, 얼룩 없음.
const X=require('./pix.js');const {R,P,mir,cl,fill,tube,plot,line,over}=X;
const cv=new X.Canvas(760,980,380,950,1);
const I=R.iron,B=R.bone,E=R.blood,C=R.cyan,A=R.amber;
const pl=o=>Object.assign({r:'iron',t:3,bev:0,bk:.7,hi:2,wear:0,d:0,chip:-1},o);
const flat=o=>Object.assign({r:'iron',t:1,bev:0,hi:0,wear:0,d:0,out:null},o);
const bar=o=>Object.assign({r:'iron',t:3,a:2.4,edge:.3,wear:0,d:0},o);
const side=(s,p)=>s>0?p:mir(p), SD=[-1,1];
// 네모: [x0,x1) × [y0,y1). 왼쪽·위 모서리가 밝고 오른쪽·아래가 어둡다. c = 면, l = 밝은 모서리, d = 어두운 모서리, o = 외곽선
function box(L,x0,y0,x1,y1,c,{l=null,d=null,o=I[0]}={}){for(let y=y0;y<y1;y++)for(let x=x0;x<x1;x++){let k=c;
 if(o!==null&&(x===x0||x===x1-1||y===y0||y===y1-1))k=o;else{const e=o===null?0:1;if(l!==null&&(y===y0+e||x===x0+e))k=l;else if(d!==null&&(y===y1-1-e||x===x1-1-e))k=d;}
 plot(cv,L,x+cv.CX,y+cv.CY,k);}}
const boxS=(L,s,x0,y0,x1,y1,c,o)=>s>0?box(L,x0,y0,x1,y1,c,o):box(L,-x1,y0,-x0,y1,c,o);
const row=(L,x0,x1,y,c)=>{for(let x=x0;x<x1;x++)plot(cv,L,x+cv.CX,y+cv.CY,c,1);};
const seam=(L,x0,x1,y)=>{row(L,x0,x1,y,I[0]);row(L,x0,x1,y+1,I[5]);};
// 원: 중심이 칸 모서리라 좌우 짝이 칸 단위로 맞는다
function round(L,c,r,f){const n=Math.ceil(r)+1,gx=Math.round(c[0])+cv.CX,gy=Math.round(c[1])+cv.CY;for(let y=-n;y<n;y++)for(let x=-n;x<n;x++){const i=x+.5,j=y+.5,d=Math.hypot(i,j);if(d<=r){const k=f(i,j,d);if(k)plot(cv,L,gx+x,gy+y,k);}}}
function ball(L,c,r,t=2.6,ramp='iron'){const q=R[ramp];round(L,c,r,(i,j,d)=>{if(d>r-1.05)return q[0];
 const a=Math.hypot(i+r*.36,j+r*.42)/r,e=Math.hypot(i+r*.2,j+r*.24)/r;return q[cl(Math.round(a<.1?t+3.6:a<.25?t+2.3:e<.62?t+1:e<.93?t:t-1),1,q.length-1)];});}
const ring=(L,c,r,k)=>round(L,c,r,(i,j,d)=>d>r-1.05?k:0);
const STUD=['.75.','7631','5310','.10.'],stud=(L,x,y,r='iron')=>STUD.forEach((s,j)=>[...s].forEach((ch,i)=>{if(ch!=='.')plot(cv,L,x-2+i+cv.CX,y-2+j+cv.CY,R[r][Math.min(+ch,R[r].length-1)],1);}));
const studs=(L,q)=>q.forEach(([x,y])=>{stud(L,x,y);stud(L,-x,y);});
function pair(L,pts,c,cl2=c,o={}){const T=cv.layer();line(cv,T,pts,c,Object.assign({},o,{keep:false}));for(let i=0;i<T.length;i++)if(T[i]){const k=i-i%cv.W+cv.W-1-i%cv.W;if(L[i])L[i]=c;if(L[k])L[k]=cl2;}}

// ---- 포 ----
// 포신: a = 세운 각도(라디안, 오른쪽 기준), 끝에 굵은 포구
function barrel(L,c,s,a,len,w,o={}){const d=[Math.cos(a)*s,-Math.sin(a)],at=k=>[c[0]+d[0]*k,c[1]+d[1]*k];
 tube(cv,L,[at(0),at(len)],w,bar({flat:1,...o}));tube(cv,L,[at(len-w*1.7),at(len+1)],w+2,bar({flat:1,...o,t:(o.t??3)+.5}));
 if(w>3.5)tube(cv,L,[at(len-w*.75),at(len-w*.75+1.6)],w+1,{r:o.r||'iron',t:1,a:0,edge:0,wear:0,d:0,flat:1,out:null});}
function sponson(L,s,x,y,r,a,len,w){barrel(L,[x*s,y],s,a,len,w,{t:2.8});ball(L,[x*s,y],r,2.6);ring(L,[x*s,y],r-3,I[1]);round(L,[x*s,y],r*.42,(i,j,d)=>d>r*.42-1.05?I[0]:i+j<-2?I[7]:I[5]);}
function ciws(L,s,x,y){barrel(L,[x*s,y-4],s,1.0,15,2.2,{t:3.6});ball(L,[x*s,y],7,2.8);}

// ---- 몸통 ----
// 한 층: 앞면 + 왼쪽 밝은 모서리면 + 오른쪽 어두운 모서리면. e = 모서리면 폭
function tier(L,[bw,tw,by,ty],e){tw+=.02;bw+=.02;const q=P(`M${-tw} ${ty} L${tw} ${ty} L${bw} ${by} L${-bw} ${by} Z`);
 fill(cv,L,q,flat({t:3,out:I[0]}));
 const T=cv.layer();fill(cv,T,P(`M${-tw+1} ${ty} L${-tw+e} ${ty} L${-bw+e+8} ${by} L${-bw+1} ${by} Z`),flat({t:4}));
 fill(cv,T,P(`M${tw-1} ${ty} L${tw-e} ${ty} L${bw-e-8} ${by} L${bw-1} ${by} Z`),flat({t:1}));
 for(let i=0;i<T.length;i++)if(T[i]&&L[i]&&L[i]!==I[0])L[i]=T[i];
 pair(L,[[tw-e,ty],[bw-e-8,by-1]],I[0]);line(cv,L,[[-tw+e-1.5,ty],[-bw+e+6.5,by-1]],I[6]);line(cv,L,[[-tw+1.5,ty],[-bw+1.5,by-1]],I[6]);line(cv,L,[[tw-e+1.5,ty],[bw-e-6.5,by-1]],I[2]);}
// 층 난간: 앞으로 나온 두꺼운 띠 + 흉벽. skip = 흉벽을 비울 자리
function cornice(L,hw,y,skip=()=>false,h=13){
 for(let x=-hw+8;x<=hw-8;x+=1)for(let k=0;k<6;k++)if(L[(y+h+k+cv.CY)*cv.W+x+cv.CX])plot(cv,L,x+cv.CX,y+h+k+cv.CY,k<4?I[1]:I[2]);
 for(let x=9;x+15<=hw;x+=26)for(const s of SD){if(skip(x+7.5))continue;boxS(L,s,x,y-14,x+15,y+2,I[4],{l:I[6],d:I[2]});boxS(L,s,x+5,y-10,x+10,y-4,I[1],{o:null});}
 box(L,-hw,y,hw,y+h,I[4],{l:I[7],d:I[2]});row(L,-hw+3,hw-3,y+h-4,I[1]);
 for(let x=13;x<hw-6;x+=26)studs(L,[[x,y+6]]);}
const rib=(L,s,x,y0,y1,w=11)=>{boxS(L,s,x,y0,x+w,y1,I[4],{l:I[6],d:I[2]});for(const y of [y0+8,y1-8])stud(L,s*(x+w/2|0),y);};
// 아치 화구: 안쪽 불빛은 붉고 어둡게 (표적의 금빛·청록과 헷갈리지 않게)
function furnace(L,s,cx,y0,y1,w){const h=w/2,arch=(g,c)=>{for(let y=y0-g;y<y1+g;y++)for(let x=-h-g;x<h+g;x++){const j=y+.5-(y0+h);if(j<0&&Math.hypot(x+.5,j)>h+g)continue;const k=typeof c==='function'?c(x,y):c;plot(cv,L,cx*s+x+cv.CX,y+cv.CY,k);}};
 arch(4,I[0]);arch(3,(x,y)=>x<0||y<y0?I[5]:I[2]);arch(1,I[0]);
 arch(0,(x,y)=>{const v=y1-y-Math.abs(x+.5)*.5;return v<4?R.ember[6]:v<10?E[3]:v<20?E[2]:E[1];});
 for(const x of [Math.floor(-h/2),(h/2|0)-1])for(let y=y0;y<y1;y++){plot(cv,L,cx*s+x+cv.CX,y+cv.CY,I[0]);plot(cv,L,cx*s+x+1+cv.CX,y+cv.CY,I[0]);}
 for(let x=-h;x<h;x++){plot(cv,L,cx*s+x+cv.CX,y0+h+cv.CY,I[0]);plot(cv,L,cx*s+x+cv.CX,y0+h+1+cv.CY,I[0]);}
 boxS(L,1,cx*s-h-6,y1+1,cx*s+h+6,y1+7,I[4],{l:I[6],d:I[2]});}

function towers(){const L=cv.layer();for(const s of SD){
 boxS(L,s,225,-690,277,-300,I[2],{l:I[4],d:I[1]});for(let y=-640;y<-320;y+=56){row(L,...(s>0?[226,276]:[-276,-226]),y,I[0]);row(L,...(s>0?[226,276]:[-276,-226]),y+1,I[3]);}
 for(const y of [-664,-608]){boxS(L,s,247,y,255,y+17,E[2],{o:I[0]});boxS(L,s,248,y+11,254,y+16,E[3],{o:null});}
 barrel(L,[251*s,-706],s,1.05,38,5,{t:2.8});ball(L,[251*s,-706],13,2.4);
 for(const x of [220,237,254,271])boxS(L,s,x,-701,x+11,-688,I[2],{l:I[4]});boxS(L,s,220,-692,282,-681,I[3],{l:I[5],d:I[1]});}
 return L;}

function stacks(){const L=cv.layer();for(const s of SD){
 boxS(L,s,140,-846,168,-720,I[3],{l:I[5]});boxS(L,s,158,-845,167,-721,I[1],{o:null});boxS(L,s,146,-845,149,-721,I[4],{o:null});
 for(const y of [-816,-786,-756])boxS(L,s,137,y,171,y+7,I[4],{l:I[6],d:I[2]});
 boxS(L,s,135,-856,173,-843,I[4],{l:I[7],d:I[2]});boxS(L,s,139,-856,169,-853,E[2],{o:I[0]});}
 return L;}
// 굴뚝 불과 연기: 색 단계로만
const FLAME=['.....2......','.....22.....','....232.....','...2332..2..','...23332.2..','..2334332...','..23444332..','.2334554332.','.2344554432.','.2345665432.','..23566532..','..23455432..'];
function smoke(){const L=cv.layer();for(const s of SD){for(let k=5;k>=0;k--)round(L,[154*s+s*Math.round(Math.sin(k*1.4+1)*5+k*2),-874-k*13],8+(k<3?k:6-k)*1.5,(i,j)=>I[k<4&&Math.hypot(i+2.5,j+2.5)<5.5?4:3]);
 FLAME.forEach((t,j)=>[...t].forEach((ch,i)=>{if(ch!=='.')for(const [a,b] of [[0,0],[1,0],[0,1],[1,1]])plot(cv,L,154*s-12+i*2+a+cv.CX,-878+j*2+b+cv.CY,E[+ch]);}));}
 return L;}

function hull(){const L=cv.layer();
 // 3층
 tier(L,[213,192,-526,-729],22);seam(L,-180,180,-640);for(const s of SD){rib(L,s,118,-711,-552);furnace(L,s,152,-706,-672,14);}
 cornice(L,202,-737,x=>x<118||Math.abs(x-150)<16);for(const s of SD)ciws(L,s,150,-740);
 // 2층
 tier(L,[259,243,-310,-527],24);seam(L,-226,226,-430);for(const s of SD)rib(L,s,170,-506,-338);
 cornice(L,253,-534,x=>x<18||Math.abs(x-84)<20||Math.abs(x-154)<14||Math.abs(x-193)<18);for(const s of SD)ciws(L,s,193,-538);
 for(const s of SD){boxS(L,s,122,-420,158,-372,I[2],{l:I[1],d:I[4]});for(const a of [128,152])for(const y of [-414,-378])stud(L,a*s,y);}
 // 1층
 tier(L,[310,297,-113,-312],28);seam(L,-272,272,-196);for(const s of SD)for(const x of [60,126,192,258])rib(L,s,x,-292,-128);
 for(const s of SD)for(const x of [99,165,231])furnace(L,s,x,-278,-222,26);
 for(const s of SD)for(const x of [99,165,231]){boxS(L,s,x-20,-184,x+20,-140,I[2],{l:I[1],d:I[4]});for(const a of [-14,14])for(const y of [-178,-146])stud(L,(x+a)*s,y);}
 // 1층 가운데: 방패꼴 장갑판
 fill(cv,L,P('M-46 -286 L46 -286 L46 -200 L0 -160 L-46 -200 Z'),pl({t:4,fn:x=>x>cv.CX?-1:0}));fill(cv,L,P('M-37 -277 L37 -277 L37 -205 L0 -172 L-37 -205 Z'),flat({t:2,out:I[0],fn:x=>x>cv.CX?-1:0}));
 pair(L,[[0,-268],[29,-268],[29,-208],[0,-181]],B[2],B[3]);fill(cv,L,P('M0 -250 L15 -228 L0 -200 L-15 -228 Z'),pl({t:4,fn:x=>x>cv.CX?-2:1}));studs(L,[[41,-281],[41,-242],[41,-204],[21,-184]]);stud(L,0,-281);
 cornice(L,307,-320,x=>x<30||[48,143,239].some(a=>Math.abs(x-a)<15));for(const s of SD)for(const x of [48,143,239])ciws(L,s,x,-324);
 return L;}

function sponsons(){const L=cv.layer();for(const s of SD){sponson(L,s,190,-668,14,.8,48,5);sponson(L,s,241,-462,16,.8,56,6);sponson(L,s,293,-251,18,.82,62,7);sponson(L,s,300,-170,18,.62,56,7);}return L;}

// 가운데 척추: 방열판과 도관 둘
function spine(){const L=cv.layer();for(const s of SD){boxS(L,s,78,-724,91,-474,I[3],{l:I[5]});boxS(L,s,86,-723,90,-475,I[1],{o:null});
  for(let y=-700;y<-490;y+=42)boxS(L,s,74,y,95,y+8,I[4],{l:I[6],d:I[2]});for(const y of [-676,-586])boxS(L,s,64,y,80,y+8,I[3],{l:I[5]});}
 box(L,-70,-700,70,-549,I[4],{l:I[7],d:I[2]});box(L,-63,-693,63,-556,I[0]);
 for(let k=0;k<10;k++){const y=-691+k*13+(k>4?1:0);box(L,-60,y,60,y+7,I[3],{l:I[5],d:I[2],o:null});row(L,-60,60,y+7,I[0]);row(L,-60,60,y+9,E[k>6?3:k>3?2:1]);row(L,-60,60,y+10,E[k>6?2:1]);}
 box(L,-6,-694,6,-555,I[4],{l:I[6],d:I[2]});studs(L,[[66,-696],[66,-625],[66,-553]]);
 return L;}

// 지붕: 투구처럼 생긴 함교. 창이 눈구멍이 된다
function roof(){const L=cv.layer();
 for(const s of SD){tube(cv,L,X.bez([88*s,-800],[126*s,-818],[128*s,-868],[104*s,-908]),v=>10*Math.pow(1-v,.75)+1,{r:'bone',t:2.7,a:1.7,edge:.2,wear:0,d:0,gv:1.4,ring:11,rk:.8});}
 fill(cv,L,P('M0 -822 L70 -818 L97 -806 L104 -776 L116 -737 L-116 -737 L-104 -776 L-97 -806 L-70 -818 Z'),pl({t:4,fn:(x,y)=>{const u=x-cv.CX,a=Math.abs(u),v=y-cv.CY;return (u>0?-1:0)+(a>84+(v+800)*.3?-1:0)+(v>-782?-1:0);}}));
 fill(cv,L,P('M-96 -809 L96 -809 L101 -788 L-101 -788 Z'),pl({t:5,hi:2,fn:x=>x>cv.CX?-1:0}));
 box(L,-91,-806,91,-791,I[0]);for(let k=-3;k<=3;k++){const x=k*22;box(L,x-8,-803,x+8,-794,A[3],{l:A[5],o:null});}
 for(const s of SD)boxS(L,s,82,-812,96,-784,I[4],{l:I[6],d:I[2]});studs(L,[[89,-807],[89,-789]]);
 // 볏
 box(L,-6,-838,6,-806,I[4],{l:I[6],d:I[1]});box(L,-10,-812,10,-805,I[4],{l:I[6],d:I[2]});
 for(const s of SD)for(let k=0;k<4;k++)boxS(L,s,44+k*12,-774,49+k*12,-750,I[0],{o:null,l:I[1]});
 // 회전 포탑
 for(const s of SD)for(const a of [.785,-.785])barrel(L,[0,-756],s,a,27,4,{t:3});
 ball(L,[0,-756],19,2.8);ring(L,[0,-756],15,I[1]);round(L,[0,-756],8,(i,j,d)=>d>6.9?I[0]:i+j<-2?R.brass[5]:R.brass[4]);
 return L;}

// 포대 문과 코어. open = 0 닫힘, 1 열림
const GC=[0,-418];
function core(){const L=cv.layer(),oct=(r,o=Math.PI/8)=>[...Array(8)].map((_,i)=>[GC[0]+Math.cos(o+i*Math.PI/4)*r,GC[1]+Math.sin(o+i*Math.PI/4)*r]);
 box(L,-68,-472,68,-364,I[1]);for(const s of SD)for(const a of [.785,-.785])tube(cv,L,[[s*36,GC[1]-Math.sign(a)*36],[s*66,GC[1]-Math.sign(a)*52]],6,bar({t:3.4}));
 fill(cv,L,oct(56),pl({t:4,hi:2,fn:x=>x>cv.CX?-1:0}));fill(cv,L,oct(47),flat({r:'blood',t:1,out:I[0]}));
 for(let i=0;i<8;i++){const a=i*Math.PI/4,h=Math.PI/8-.07,q=(r,b)=>[GC[0]+Math.cos(b)*r,GC[1]+Math.sin(b)*r];
  fill(cv,L,[q(43.5,a-h),q(43.5,a+h),q(20,a+h*.72),q(20,a-h*.72)],flat({t:[3,2,2,3,5,6,6,4][i],out:I[0]}));}
 const G=[[0,-21],[13,0],[0,21],[-13,0]].map(p=>[p[0],p[1]+GC[1]]),M=G.map(p=>[p[0]*.5,GC[1]+(p[1]-GC[1])*.5]);
 fill(cv,L,G.map(p=>[p[0]*1.25,GC[1]+(p[1]-GC[1])*1.2]),flat({r:'blood',t:0}));
 [0,1,2,3].forEach(i=>{const j=(i+1)%4;fill(cv,L,[G[i],G[j],M[j],M[i]],flat({r:'blood',t:[4,3,4,5][i]}));fill(cv,L,[M[i],M[j],GC],flat({r:'blood',t:[6,5,6,7][i]}));});
 return L;}
function gate(open=0){const L=cv.layer();
 // 틀: 두꺼운 문설주와 뼈빛 테
 for(const s of SD){const x0=1+(open?57:0);                      // 문짝: 열리면 양옆으로 밀려 끝만 보인다
  boxS(L,s,x0,-472,68,-364,I[3],{l:I[5],d:I[1]});if(!open){for(const y of [-436,-400]){row(L,...(s>0?[2,67]:[-67,-2]),y,I[0]);row(L,...(s>0?[2,67]:[-67,-2]),y+1,I[5]);}
   for(const x of [9,59])for(const y of [-466,-442,-430,-406,-394,-370])stud(L,x*s,y);boxS(L,s,18,-430,50,-408,I[2],{l:I[1],d:I[4]});}
  for(const y of [-456,-386]){boxS(L,s,x0,y-4,68,y+4,C[1],{o:I[0]});row(L,...(s>0?[x0+1,67]:[-67,-x0-1]),y-2,C[3]);row(L,...(s>0?[x0+1,67]:[-67,-x0-1]),y-1,C[2]);}}
 if(!open){for(let y=-471;y<-365;y++){plot(cv,L,cv.CX-1,y+cv.CY,I[0]);plot(cv,L,cv.CX,y+cv.CY,I[0]);}}
 const F=(x0,y0,x1,y1)=>box(L,x0,y0,x1,y1,I[4],{l:I[6],d:I[2]});F(-86,-489,86,-471);F(-86,-365,86,-347);for(const s of SD)boxS(L,s,67,-472,86,-364,I[4],{l:I[6],d:I[2]});
 for(const y of [-473,-365]){row(L,-67,67,y,B[y<-400?2:3]);}
 for(const s of SD)boxS(L,s,67,-472,69,-364,B[3],{o:null});
 studs(L,[[77,-480],[40,-480],[77,-356],[40,-356]]);stud(L,0,-480);
 // 문 아래 포구
 box(L,-18,-362,18,-346,I[2],{l:I[5],d:I[1]});tube(cv,L,[[0,-354],[0,-334]],6,bar({t:3.4,flat:1}));tube(cv,L,[[0,-338],[0,-331]],8,bar({t:3.8,flat:1}));ball(L,[0,-354],8,3);
 return L;}

// 동력관과 잠금등 (청록 = 문을 잠근 힘)
const PIPES=[[[174,-593],[154,-572],[154,-508],[105,-456],[72,-456]],[[223,-364],[200,-348],[113,-348],[94,-386],[72,-386]]];
function pipes(on=1){const L=cv.layer();
 for(const q of PIPES){const T=cv.layer();tube(cv,T,q,6,bar({t:3,a:0,edge:0}));tube(cv,T,q,3.4,bar({t:0,a:0,edge:0,out:null}));tube(cv,T,q,2,{r:'cyan',t:on?2:0,a:0,edge:0,wear:0,d:0,out:null});
  // 오른쪽을 그린 뒤 칸 단위로 뒤집는다
  for(let i=0;i<T.length;i++)if(T[i]){const k=i-i%cv.W+cv.W-1-i%cv.W;L[i]=T[i];L[k]=T[i];}
  for(const s of SD)q.forEach(([x,y],i)=>{const end=i===0||i===q.length-1,r=end?8:6;round(L,[x*s,y],r,(a,b,d)=>d>r-1.05?I[0]:end?(d>r-2.6?B[a+b<0?4:2]:d>r-3.6?I[0]:on?(a+b<-2?C[5]:C[3]):C[0]):a+b<-1?I[6]:I[4]);});}
 return L;}

// 부술 수 있는 장치: 몸보다 밝은 뼈빛
function batteries(){const L=cv.layer();for(const s of SD){const c=[186*s,-602],d=[Math.cos(.87)*s,-Math.sin(.87)],n=[-d[1],d[0]];
 for(const k of [-4,4]){const a=[c[0]+n[0]*k,c[1]+n[1]*k];barrel(L,a,s,.87,40,3.2,{r:'bone',t:2.6,a:1.8});}
 ball(L,[186*s,-602],14,2,'bone');ring(L,[186*s,-602],10,B[1]);boxS(L,s,165,-595,207,-584,B[2],{l:B[4],d:B[1],o:B[0]});}
 return L;}
function silos(){const L=cv.layer();for(const s of SD){boxS(L,s,222,-392,254,-355,B[2],{l:B[4],d:B[1],o:B[0]});boxS(L,s,219,-398,257,-388,B[3],{l:B[5],d:B[1],o:B[0]});
 for(const x of [236,248])for(const y of [-380,-366])round(L,[x*s,y],5.5,(i,j,d)=>d>4.4?B[0]:d>2.6?B[1]:i+j<0?E[4]:E[3]);}
 return L;}

function wheel(L,x,y){round(L,[x,y],22,(i,j,d)=>d>20.9?I[0]:d>16?(i+j<-14?I[5]:i+j>16?I[2]:I[3]):d>14.9?I[0]:(Math.abs(i)<3||Math.abs(j)<3)?I[4]:d>12?I[4]:I[1]);ring(L,[x,y],12,I[0]);
 for(const [a,b] of [[-8,-8],[8,-8],[-8,8],[8,8]])round(L,[x+a,y+b],1.5,()=>I[0]);round(L,[x,y],7,(i,j,d)=>d>5.9?I[0]:i+j<-2?R.brass[5]:R.brass[3]);}
function treads(){const L=cv.layer();
 box(L,-24,-120,24,-30,I[1]);
 for(const s of SD){fill(cv,L,side(s,P('M34 -113 L298 -113 L310 -98 L310 -20 L298 -5 L34 -5 L22 -20 L22 -98 Z')),flat({t:1,out:I[0]}));
  for(let k=0;k<6;k++)wheel(L,(46+48*k)*s,-56);
  // 궤도판: 바닥과 양 끝
  for(let x=32;x+16<=304;x+=16)boxS(L,s,x,-21,x+16,-5,I[3],{l:I[5],d:I[1]});
  for(let x=32;x+16<=304;x+=16)boxS(L,s,x+6,-6,x+10,-2,I[2]);
  for(const [a,b] of [[22,32],[300,310]])for(let y=-98;y<-24;y+=15)boxS(L,s,a,y,b,y+15,I[3],{l:I[5],d:I[1]});
  // 바퀴 위를 덮는 치마 장갑: 관측자 허리 갑옷과 같은 둥근 판
  for(let k=0;k<6;k++){const x=22+48*k;fill(cv,L,side(s,P(`M${x} -124 L${x+48} -124 L${x+48} -80 L${x+38} -70 L${x+10} -70 L${x} -80 Z`)),pl({t:3,hi:2,fn:(px)=>{const u=(px-cv.CX)-(x+24)*s;return u>14?-1:u<-14?1:0;}}));stud(L,(x+24)*s,-78);}
  }
 // 허리띠
 box(L,-314,-126,314,-111,I[2],{o:I[0]});row(L,-313,313,-125,B[3]);row(L,-313,313,-124,B[2]);row(L,-313,313,-113,B[2]);for(let x=22;x<310;x+=24)studs(L,[[x,-118]]);
 return L;}
// 뱃머리 충각: 궤도 사이의 쐐기와 이빨
function ram(){const L=cv.layer();
 for(const s of SD)for(const [x,w,y] of [[12,9,-6],[31,9,-12],[50,8,-20]])tube(cv,L,[[x*s,-52],[x*s,y]],v=>w*Math.pow(1-v,.7)+.8,{r:'bone',t:2.8,a:1.5,edge:.2,wear:0,d:0,gv:.8});
 fill(cv,L,P('M-46.02 -138 L46.02 -138 L64 -104 L64 -62 L46 -42 L0 -34 L-46 -42 L-64 -62 L-64 -104 Z'),pl({t:4,hi:2,fn:(x,y)=>{const u=x-cv.CX,v=y-cv.CY;return (u>0?-1:0)+(v>-62?-1:0)+0;}}));
 pair(L,[[46,-137],[56,-104],[63.5,-103]],I[0]);line(cv,L,[[0,-137],[0,-35]],I[0]);line(cv,L,[[-1,-137],[-1,-36]],I[7]);
 row(L,-63,63,-62,I[0]);row(L,-63,0,-61,I[6]);row(L,1,63,-61,I[4]);row(L,-55,55,-106,I[0]);row(L,-55,0,-105,I[6]);row(L,1,55,-105,I[4]);
 studs(L,[[54,-96],[54,-70],[36,-52],[14,-49],[38,-122],[14,-122]]);
 // 눈: 가늘게 뜬 불빛
 for(const s of SD){fill(cv,L,side(s,P('M10 -78 L44 -92 L46 -82 L14 -72 Z')),flat({t:0}));fill(cv,L,side(s,P('M14 -78 L42 -89 L43 -84 L16 -75 Z')),flat({r:'blood',t:3}));}
 return L;}

function assemble(p={}){return [['smoke',smoke()],['stacks',stacks()],['towers',towers()],['hull',hull()],['spine',spine()],['roof',roof()],['sponsons',sponsons()],...(p.open?[['core',core()]]:[]),['gate',gate(p.open)],
 ['batteries',batteries()],['silos',silos()],['pipes',pipes(!p.open)],['treads',treads()],['ram',ram()]];}
module.exports={cv,assemble};
if(require.main===module){const G=assemble({open:process.argv[3]==='open'}),K=cv.layer(),out=process.argv[2]||__dirname+'/../../../design/pixel/fortress';for(const [,L] of G)over(K,L);X.png(out+'.png',cv.W,cv.H,X.toRGBA(K));
 require('fs').writeFileSync(out+'.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W}" height="${cv.H}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n');}
