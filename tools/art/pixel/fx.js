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
function bolt(cv,L,c,p='amber',ph=0){const O=R.steel[0];paint(cv,L,c,8,(i,j)=>{const d=Math.hypot(i,j);if(d>7.4)return;if(d>6.3)return O;const l=d-(i+j)*-.13;if(d<2.9+ph*.6)return tone(p,6);if(d<4.1+ph*.6)return tone(p,5);return l>6?tone(p,2):l>4.7?tone(p,3):tone(p,4);});}
// 패리 불가 보라 탄: A1안 길쭉한 다이아몬드(17×23, 비행 방향 회전) + 밝은 흰보라 심지(violet[6]→[5]→[3]→[2]) + 검은 1px 외곽선
function purple(cv,L,c,ang=0){const O=R.steel[0],ca=Math.cos(ang),sa=Math.sin(ang);
 const norm=(i,j)=>{const u=Math.abs(i*ca+j*sa)/10.2,v=Math.abs(-i*sa+j*ca)/7.2;return Math.pow(Math.pow(u,1.20)+Math.pow(v,1.20),1/1.20);};
 paint(cv,L,c,13,(i,j)=>{const d=norm(i,j);if(d<=1.0){if(d>0.78)return R.violet[2];if(d>0.56)return R.violet[3];if(d>0.34)return R.violet[5];return R.violet[6];}
  if(norm(i-1,j)<=1.0||norm(i+1,j)<=1.0||norm(i,j-1)<=1.0||norm(i,j+1)<=1.0)return O;});}
function small(cv,L,c,p='amber'){const a=p==='amber'?R.blood[5]:R.cyan[3],b=p==='amber'?R.blood[4]:R.cyan[2],w=p==='amber'?R.blood[6]:R.cyan[5],y=p==='amber'?R.blood[5]:R.cyan[4],O=R.steel[0];
 spr(cv,L,c,['....ooo....','....obo....','...ooaoo...','..ooyyyoo..','oooyywyyooo','obaywwwyabo','oooyywyyooo','..ooyyyoo..','...ooaoo...','....obo....','....ooo....'],{o:O,a,b,w,y});}
// 유도탄: 금탄(bolt)을 키워 뒤로 길게 뺀 물방울 하나. 장식 없이 윤곽만으로 일반 탄과 구별한다. u = 나는 쪽, ph = 꼬리 길이
function homing(cv,L,c,ang=0,p='enemy',ph=0){const t=i=>p==='enemy'?R.amber[i]:R.cyan[Math.max(0,i-1)],ca=Math.cos(ang),sa=Math.sin(ang),n=[17,15.5,14][ph],r=8.6;
 const inside=(i,j,m)=>{const u=i*ca+j*sa,v=Math.abs(-i*sa+j*ca),R1=r-m;return u>=0?Math.hypot(u,v)<=R1:v+.3<R1*Math.pow(Math.max(0,1+u/(n-m*1.8)),.8);};
 paint(cv,L,c,24,(i,j)=>{if(inside(i,j,0)){const e=Math.hypot(i,j);return e<3.6?t(6):inside(i,j,3.4)?t(5):inside(i,j,1.7)?t(4):t(3);}
  if(inside(i-1,j,0)||inside(i+1,j,0)||inside(i,j-1,0)||inside(i,j+1,0))return R.steel[0];});}
// 요새의 거대 탄: 금탄(bolt)을 그대로 키운 금색 구슬에 얇은 강철 테만 두른다. 금색이 지름의 3/4 — 껍질이 두꺼우면 폭탄으로 보여 패리할 탄인지 헷갈린다
// 강철 새의 거대탄: 무쇠 고리 여섯 조각이 큰 금빛 불덩이를 물고 돈다 (f = 도는 단계 0~5)
function shellBig(cv,L,c,p='amber',f=0){const O=R.steel[0],t=i=>tone(p,p==='amber'?i:i-1);paint(cv,L,c,31,(i,j)=>{const d=Math.hypot(i,j);if(d>30.4)return;const a=((Math.atan2(j,i)/(Math.PI/3)+f/6)%1+1)%1,l=(i+j)/30;
  if(d>22.6){if(a<.1)return d<28?t(d<25?5:4):undefined;if(d>29.3||d<23.6||a<.16||a>.94)return O;if(Math.hypot((a-.55)*27,d-26.5)<1.4)return O;return d>28?R.steel[l<0?7:4]:l<-.5?R.steel[6]:l<.3?R.steel[5]:R.steel[3];}
  if(d>21.6)return O;const w=d+(i+j)*.1+Math.sin(Math.atan2(j,i)*5-d*.42+f*Math.PI/3)*1.7;return d<9?t(6):w<12.5?t(5):w<17?t(4):w<20?t(3):t(2);});}
function shell(cv,L,c,p='amber'){const O=R.steel[0],t=i=>tone(p,p==='amber'?i:i-1);paint(cv,L,c,16,(i,j)=>{const d=Math.hypot(i,j);if(d>15.4)return;if(d>14.4)return O;
  if(d>12.4){const l=(i+j)/15;return l<-.5?R.steel[6]:l<.3?R.steel[5]:R.steel[3];}
  if(d>11.4)return O;const l=d+(i+j)*.16;return d<5?t(6):d<7.4?t(5):l>11.6?t(2):l>9.4?t(3):t(4);});}

// 모함 함포의 폭발탄: 패리하지 않고 피하는 포탄이라 두꺼운 강철 껍질로 거대 금탄과 구별한다
function bomb(cv,L,c,ang=.6,p='amber'){const O=R.steel[0];paint(cv,L,c,16,(i,j)=>{const d=Math.hypot(i,j);if(d>15.4)return;if(d>14.3)return O;const a=Math.atan2(j,i)-ang,s=((a/TAU*8)%1+1)%1,l=(i+j)/15;
  if(d<7.4){if(d>6.3)return O;return d<2.3?tone(p,6):d<3.6?tone(p,5):d<5?tone(p,4):tone(p,3);}
  if(d>8.3&&d<12.3&&s>.41&&s<.59)return tone(p,d<10.4?4:3);
  if(d>13)return l<-.5?R.steel[6]:l<.3?R.steel[5]:R.steel[3];if(d>12)return R.steel[1];
  return R.steel[l<-.45?5:l<.45?4:3];});}

// ---- 기체: 19×23 도트, 위를 본다. 왼쪽 절반과 가운데 줄만 적고, 오른쪽은 한 단계 어둡게 뒤집는다 ----
const HALF=[
 '..........o','.........or','.........or','........ocr','........occ','.......owcc','.......ochg','......owcgg','......ocihg','......octgg',
 '......octgg','.....owcttt','.....ocrccr','....owcrccr','....occrtcr','...owcttttc','..owccttttc','..occcotnnt','.owcccotnnt','.ocrrootnnt','.orro.ommmo','..oo..offfo','.......ooo.'];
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
// 역추진: 두 노즐 불꽃 사이를 가운데 긴 불꽃이 채워 굵고 뾰족한 분사 하나가 된다
function retro(cv,L,c,ang,n,p='cyan'){const d=[-Math.sin(ang),Math.cos(ang)];for(const [e,m,wide] of [[-3,n*.7,1.9],[3,n*.7,1.9],[0,n,2.4]])for(let k=0;k<m;k+=.5){const w=(1-k/m)*wide;for(let q=-w;q<=w+.01;q+=Math.max(.25,w/4)){const x=Math.floor(c[0]+.5+d[0]*(11+k)+d[1]*(q+e)),y=Math.floor(c[1]+.5+d[1]*(11+k)-d[0]*(q+e));if(x>=0&&y>=0&&x<cv.W&&y<cv.H&&(k<m*.75||chk(x,y)))L[y*cv.W+x]=tone(p,k<m*.3?5:k<m*.55?4:k<m*.8?3:2);}}}
function flame(cv,L,c,ang,n=12,p='cyan'){const d=[-Math.sin(ang),Math.cos(ang)];for(const e of [-3,3])for(let k=0;k<n;k++){const w=(1-k/n)*1.7;for(const q of [0,-w/2,w/2,-w,w]){const x=Math.floor(c[0]+.5+d[0]*(11+k)+d[1]*(q+e)),y=Math.floor(c[1]+.5+d[1]*(11+k)-d[0]*(q+e));if(x>=0&&y>=0&&x<cv.W&&y<cv.H&&(k<n*.7||chk(x,y)))L[y*cv.W+x]=tone(p,k<n*.3?5:k<n*.55?4:k<n*.8?3:2);}}}

// 달아오른 선체의 금: [줄, 칸]. 앞의 것은 약한 단계, 심한 단계는 전부
const HULL_CRACKS=[[[13,4],[14,5],[15,4],[16,5],[17,4]],[[12,15],[13,16],[14,15],[15,16],[16,17],[16,15],[17,16],[11,10],[12,11],[13,10],[15,6]]];
function cracked(severe){const g=SHIP.map(r=>[...r]);HULL_CRACKS.slice(0,severe?2:1).flat().forEach(([y,x],i)=>{if(!'.o'.includes(g[y][x]))g[y][x]=i%3===1?'Y':'X';});return g.map(r=>r.join(''));}
const CMAP={...SMAP,X:R.blood[5],Y:R.blood[6]};
// 호위기 9×9: 기체와 같은 크림색 몸통에 청록 창
function wingman(cv,L,c,f=0){spr(cv,L,c,['..ooooo..','.owcccso.','owcccccso','oooooooo'+'o',f?'ohhgggggo':'oghhggggo','ooooooooo','.occccso.','..ofrfo..','...ooo...'],{...SMAP});}

// ---- 폭발: 섬광 → 덩어리가 부풀고 → 속이 비고 → 어두운 조각으로 흩어진다. f = 0..5 ----
function boom(cv,L,c,size=24,f=2,seed=1,pal='fire'){
 const P=pal==='fire'?R.blood:Array.isArray(pal)?pal:R[pal],T=i=>P[Math.round(i/7*(P.length-1))];
 if(f===0){paint(cv,L,c,size,(i,j)=>{const a=Math.abs(i),b=Math.abs(j),d=Math.hypot(i,j),k=(a+1)*(b+1)<size*.95&&a+b<size*.92;if(d<size*.32)return T(7);if(d<size*.44||k)return T(d<size*.5?6:5);});return;}
 // 덩어리는 뒤에서 앞으로 겹친다. 덩어리마다 밝은 면(왼쪽 위)·바탕·그늘 세 색만 쓴다
 const g=[0,.58,.72,.9,1.08,1.2][f],s=[0,.92,1.06,.9,.6,.34][f],B=[];
 for(let i=0;i<8;i++){const o=(i*3)%8,a=(o+.5)/8*TAU+(hash(o,seed)-.5)*.3,q=size*(o&1?.66:.56)*g;B.push([Math.cos(a)*q,Math.sin(a)*q,size*(o&1?.3:.4)*(1+(hash(o,seed+7)-.5)*.3)*s]);}
 if(f<3)B.push([0,0,size*.6*g]);
 const [lit,base,dark,rim]=[0,[7,6,5,4],[6,5,4,2],[5,4,3,1],[4,2,1,0],[3,1,1,0]][f];
 paint(cv,L,c,Math.ceil(size*1.7),(i,j)=>{let h=null,edge=-9;for(const b of B){const dx=i-b[0],dy=j-b[1],e=b[2]-Math.hypot(dx,dy);if(e>0)h=[Math.hypot(dx/b[2]+.38,dy/b[2]+.42)];edge=Math.max(edge,e);}
  if(!h)return;if(edge<1.1)return T(rim);const d=Math.hypot(i,j)/size;if(f<3&&d<[0,.34,.2][f])return T(7);if(f===2&&d<.36)return T(6);
  return T(h[0]<.5?lit:h[0]<1.12?base:dark);});}
// 때린 순간의 파열: 들쭉날쭉한 흰 조각별이 한 번에 벌어지고(f 0·1), 길이가 제각각인 날로 갈라져 바깥으로 날아가며 가늘어진다(f 2~5)
function slam(cv,L,c,size=24,f=1,seed=1,pal='bone'){
 const n=size<16?7:11,Y=pal==='cyan'?[R.cyan[1],R.cyan[3],R.cyan[4],R.cyan[5]]:[R.bone[2],R.bone[4],R.bone[5],R.cyan[5]];
 const dir=k=>(k+(hash(k,seed)-.5)*.75)/n*TAU,len=k=>.62+hash(k,seed+5)*.5;
 if(f<2){
  const P=[],q=size*[.85,1.4][f];for(let k=0;k<n;k++){const a=dir(k),b=k<n-1?dir(k+1):dir(0)+TAU;P.push([a,len(k)],[(a+b)/2,.42+hash(k,seed+3)*.08]);}
  const pts=P.map(([a,r])=>[Math.cos(a)*r*q,Math.sin(a)*r*q]),core=pts.map(p=>[p[0]*.66,p[1]*.66]);
  paint(cv,L,c,Math.ceil(size*1.8),(i,j)=>{const at=(u,v)=>X.inside(pts,u,v);if(!at(i,j))return;if(!at(i-1,j)||!at(i+1,j)||!at(i,j-1)||!at(i,j+1))return Y[0];return X.inside(core,i,j)?Y[3]:Y[2];});return;}
 const from=size*[0,0,.34,.72,1.02,1.22][f],to=size*[0,0,1.42,1.52,1.6,1.64][f],w=size*[0,0,.15,.1,.065,.04][f];
 for(let k=0;k<n;k++){if(f>3&&k%3===2)continue;const a=dir(k),l=len(k),u=[Math.cos(a),Math.sin(a)],r0=from*(.75+l*.35),r1=Math.max(r0+2,to*l),m=r0+(r1-r0)*.3,h=Math.max(.7,w*(.7+hash(k,seed+9)*.7)),p=(r,s)=>[c[0]+u[0]*r-u[1]*s,c[1]+u[1]*r+u[0]*s],tri=[p(r0,0),p(m,h),p(r1,0),p(m,-h)];
  paint(cv,L,c,Math.ceil(size*1.9),(i,j,x,y)=>X.inside(tri,x+.5,y+.5)?Y[f===2?(pal==='cyan'?2:3):f===3?2:f===4?2:1]:undefined);}}
function shards(cv,L,c,n,r,seed,pal='steel'){for(let k=0;k<n;k++){const a=k/n*TAU+hash(k,seed)*1.1,q=r*(.75+hash(k,seed+1)*.55),x=c[0]+Math.cos(a)*q,y=c[1]+Math.sin(a)*q,s=1.6+hash(k,seed+2)*2.6,w=a+hash(k,seed+4)*3;const tri=[0,2.3,4.1].map(d=>[x+Math.cos(w+d)*s*1.3,y+Math.sin(w+d)*s*1.3]);
  paint(cv,L,[x,y],5,(i,j,X0,Y0)=>{if(X.inside(tri,X0+.5,Y0+.5))return R[pal][i+j<0?6:i+j<2?4:2];});
  for(let t=2;t<6;t++){const X0=Math.floor(x-Math.cos(a)*(t+s)),Y0=Math.floor(y-Math.sin(a)*(t+s));if(X0>0&&Y0>0&&X0<cv.W&&Y0<cv.H&&t%2===0)L[Y0*cv.W+X0]=R.blood[t<4?6:4];}}}
// 충격파 고리: 반지름·두께가 정수 칸, 뒤로 갈수록 끊긴다
function ringfx(cv,L,c,r,w,cols,gap=0,seed=1){paint(cv,L,c,Math.ceil(r+w+1),(i,j)=>{const d=Math.hypot(i,j);if(Math.abs(d-r)>w/2)return;if(gap){const q=((Math.atan2(j,i)/TAU*8+.5)%1+1)%1;if(Math.min(q,1-q)<gap*.5)return;}const k=cl((d-(r-w/2))/w,0,.999);return cols[Math.floor(k*cols.length)];});}
// 패리 성공: 십자 섬광 + 방사 불티 + 고리. q = 크기 배율
function parry(cv,L,c,f=1,q=1,pal='cyan'){const S=Math.round([9,17,22,25][f]*q),w=Math.max(1,[4,3,2,1][f]*q),Y=pal==='cyan'?R.cyan:R[pal].slice(1);
 if(f>0)ringfx(cv,L,c,Math.round([0,13,21,28][f]*q),Math.max(1,Math.round([0,3,2,1][f]*q)),f===1?[Y[4],Y[5],Y[3]]:f===2?[Y[4],Y[3]]:[Y[2]],[0,0,.25,.5][f],3);
 for(let k=0;k<12;k++){const a=k/12*TAU+.26,r0=Math.round([8,17,26,33][f]*q),r1=r0+[4,8,7,3][f]*(k%3===0?1.5:.8)*q;for(let r=r0;r<r1;r++){const x=Math.floor(c[0])+Math.round(Math.cos(a)*r),y=Math.floor(c[1])+Math.round(Math.sin(a)*r);if(x>=0&&y>=0&&x<cv.W&&y<cv.H)L[y*cv.W+x]=Y[r-r0<2?5:r-r0<5?4:3];}}
 paint(cv,L,c,S+4,(i,j)=>{const a=Math.abs(i),b=Math.abs(j),th=(q)=>w*(1-q/(S+3));if((a<=th(b)&&b<=S+2)||(b<=th(a)&&a<=S+2)){return a+b<S*.55?Y[5]:a+b<S*.85?Y[4]:Y[3];}const d=Math.hypot(i,j);if(d<[7,6,3,0][f]*q)return Y[5];if(d<[8,7,4,0][f]*q)return Y[4];});}
// 적중 불꽃: 여덟 갈래 별 → 튀는 토막 → 점. f = 0..3
function hit(cv,L,c,f=1,pal='amber'){const Y=R[pal].length===6?R[pal]:R[pal].slice(1);
 if(f<2){const S=[5,9][f];paint(cv,L,c,S+2,(i,j)=>{const a=Math.abs(i),b=Math.abs(j),d=Math.hypot(i,j),m=Math.max(a,b),n=Math.min(a,b),t=n*2.6+m,g=Math.abs(m-n)*1.5+(m+n)*.8;const e=Math.min(t/S,g/(S*.92),d/(S*.62));return e<=.55?Y[5]:e<=.8?Y[4]:e<=1?Y[3]:e<=1.22?Y[1]:undefined;});return;}
 for(let k=0;k<8;k++){const a=(k+.5)/8*TAU,r=[0,0,8,12][f]+(k&1)*2,n=f===2?(k&1?3:5):2;for(let t=0;t<n;t++){const x=Math.floor(c[0])+Math.round(Math.cos(a)*(r+t)),y=Math.floor(c[1])+Math.round(Math.sin(a)*(r+t));for(const [u,v] of f===2&&t<n-1?[[0,0],[1,0],[0,1]]:[[0,0]])L[(y+v)*cv.W+x+u]=Y[f===2?(t<2?3:5):2];}}}
// 요격 성공: 네 날 별(청록·뼈색) → 네 쐐기가 흩어진다
function intercept(cv,L,c,f=1){const A=[R.bone[0],...R.bone],B=R.cyan,O=R.steel[0];
 if(f<2){const S=[7,13][f];paint(cv,L,c,S+2,(i,j)=>{const u=Math.abs(i+j)*.7071,v=Math.abs(i-j)*.7071,m=Math.max(u,v),n=Math.min(u,v),e=(m+n*3.4)/S;if(e>1.16)return;if(e>1)return O;const P=v>u?A:B,d=Math.hypot(i,j);if(d<[3.2,2.2][f])return f?O:A[6];if(d<3.6)return A[6];return P[(i+j*(v>u?-1:1))*(i<0?1:-1)>0?P.length-2:P.length-3];});return;}
 for(let k=0;k<4;k++){const a=k*TAU/4+TAU/8,r=[0,0,12,17][f],s=[0,0,4.5,2.6][f],P=k&1?A:B;const d=[Math.cos(a),Math.sin(a)];paint(cv,L,[c[0]+d[0]*r,c[1]+d[1]*r],7,(i,j)=>{const u=i*d[0]+j*d[1],v=Math.abs(-i*d[1]+j*d[0]),w=(s-u)*.6;if(u<-s||u>s||v>w)return;return P[P.length-(f===2?2:4)];});}}
// 기운 조각·회복 반짝임
function twinkle(cv,L,c,f=1,pal='cyan'){const Y=R[pal],n=Y.length,S=[3,6,4,2][f];paint(cv,L,c,9,(i,j)=>{const a=Math.abs(i),b=Math.abs(j),m=Math.max(a,b),k=Math.min(a,b);if(m+k*1.9<=S)return m+k<=S*.45?Y[n-1]:i+j<0?Y[n-2]:Y[n-3];if(f>0&&k===0&&m===S+2)return Y[n-3];});}
// 위험 표시 세모 25×23
function warn(cv,L,c,pal='blood'){const Y=R[pal],O=R.steel[0],T=(q,oy)=>[[0,-13.5+q*1.9+oy],[13.8-q*1.7,10.8-q],[-13.8+q*1.7,10.8-q]];paint(cv,L,c,14,(i,j)=>{const at=q=>X.inside(T(q,0),i,j+.01);if(!at(0))return;if(!at(1))return O;if(!at(3))return pal==='violet'?Y[i<0?4:3]:Y[i<0?4:3];if(!at(3.9))return O;if(Math.abs(i)<=1&&((j>=-4&&j<=3)||(j>=5&&j<=6)))return Y[Y.length-1];return R.steel[1];});}
// 연기: 어두운 강철색 뭉치. f = 0..3
function smoke(cv,L,c,size,f,seed=2){const S=R.steel;boom(cv,L,c,size,[1,2,3,4][f],seed,[S[0],S[0],S[1],S[2],S[3],S[4],S[4],S[5]]);}

// ---- 저격 ----
function sniperLine(cv,L,a,b,t=0){const dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy),n=Math.ceil(l*1.4);const px=[-dy/l,dx/l];
 for(let pass=0;pass<2;pass++)for(let i=0;i<=n;i++){const x=a[0]+dx*i/n,y=a[1]+dy*i/n,m=i/n*l;if(pass===0)for(const s of [-1,1]){const X0=Math.floor(x+px[0]*s),Y0=Math.floor(y+px[1]*s);if(X0>=0&&Y0>=0&&X0<cv.W&&Y0<cv.H)L[Y0*cv.W+X0]=R.amber[0];}
  else{const X0=Math.floor(x),Y0=Math.floor(y);if(X0>=0&&Y0>=0&&X0<cv.W&&Y0<cv.H)L[Y0*cv.W+X0]=((m+t)%26)<5?R.amber[6]:R.amber[4];}}}
function reticle(cv,L,c,r,ang,hot=0){const O=R.blood[0],A=hot?R.blood[6]:R.blood[3],B=hot?R.blood[7]:R.blood[4],n=Math.max(4,r*.3);
 paint(cv,L,c,Math.ceil(r+5),(i,j)=>{const d=Math.hypot(i,j);let v=null;
  const q=(((Math.atan2(j,i)-ang)/TAU*4)%1+1)%1,gap=Math.min(q,1-q);if(Math.abs(d-r)<=2.1&&gap>.1)v=O;if(Math.abs(d-r)<=1.05&&gap>.125)v=A;
  for(let k=0;k<4;k++){const a=ang+k*TAU/4,u=i*Math.cos(a)+j*Math.sin(a),w=Math.abs(-i*Math.sin(a)+j*Math.cos(a));if(u>r+2-n-1&&u<r+3.5&&w<1.7)v=O;}
  for(let k=0;k<4;k++){const a=ang+k*TAU/4,u=i*Math.cos(a)+j*Math.sin(a),w=Math.abs(-i*Math.sin(a)+j*Math.cos(a));if(u>r+2-n&&u<r+2.5&&w<.71)v=B;}
  return v;});}
function muzzle(cv,L,c,ang,f=2){ // 0..2 = 모이는 빛, 3 = 섬광
 if(f<3){const r=[3,5,8][f];for(let k=0;k<8;k++){const a=(k+.5)/8*TAU,q=[20,14,11][f]+(k&1)*5,n=[2,4,5][f];for(let t=0;t<n;t++){const x=Math.floor(c[0])+Math.round(Math.cos(a)*(q+t)),y=Math.floor(c[1])+Math.round(Math.sin(a)*(q+t));if(x>=0&&y>=0&&x<cv.W&&y<cv.H)L[y*cv.W+x]=R.amber[t<1?5:t<3?4:2];}}
  paint(cv,L,c,r+3,(i,j,x,y)=>{const d=Math.hypot(i,j);if(d<r*.5)return R.amber[6];if(d<r*.8)return R.amber[5];if(d<r)return R.amber[4];if(d<r+1.2)return R.amber[2];});return;}
 const d=[Math.cos(ang),Math.sin(ang)];paint(cv,L,c,32,(i,j)=>{const u=i*d[0]+j*d[1],v=Math.abs(-i*d[1]+j*d[0]);if(u>-3&&u<30){const w=u<8?3+u*.55:7.4*(1-(u-8)/22);if(v<w*.45)return R.amber[6];if(v<w*.75)return R.amber[5];if(v<w)return R.amber[4];}
  const s=Math.abs(u-2);if(v<15&&s<2.4*(1-v/15))return R.amber[v<7?6:4];const e=Math.hypot(i,j);if(e<6)return R.amber[6];});}

// ---- 보라 파동 고리: 판정 폭 11칸 + 외곽선 한 칸. 띠마다 단색 ----
function wave(cv,L,c,r){paint(cv,L,c,Math.ceil(r+8),(i,j)=>{const e=Math.abs(Math.hypot(i,j)-r);return e<1.1?R.violet[6]:e<2.4?R.violet[5]:e<4?R.violet[3]:e<5.5?R.violet[2]:e<6.5?R.violet[0]:undefined;});}

// ---- 붉은 검풍: 회전축 중심의 초승달. a0 → a1 이 진행 방향, 검날과 같은 평평한 색면 ----
// 참격: c = 검의 회전축, r0 = 날밑까지, r1 = 칼끝까지의 거리. 호의 끝이 칼끝과 정확히 만난다
function slash(cv,L,c,r0,r1,a0,a1){const sg=Math.sign(a1-a0),span=Math.abs(a1-a0);paint(cv,L,c,Math.ceil(r1+2),(i,j)=>{const d=Math.hypot(i,j);if(d<r0||d>r1)return;const q=(((Math.atan2(j,i)-a0)*sg)%TAU+TAU)%TAU;if(q>span)return;
  const w=(r1-r0)*.62*Math.pow(q/span,1.35),v=(r1-d)/w;return v>1?undefined:v<.16?R.blood[6]:v<.36?R.blood[5]:v<.68?R.blood[4]:R.blood[2];});}
// 깨진 껍질 조각: 울퉁불퉁한 볼록 다각형 하나. 돌아도 빛은 늘 왼쪽 위에서 온다 (탄이 아니므로 강철·뼈색만)
function chunk(cv,L,c,r,ang,p,seed){const n=5+(seed&1),v=[...Array(n)].map((_,i)=>{const a=ang+TAU*(i+.3*hash(seed,i))/n,q=r*(.72+.4*hash(i,seed));return[Math.cos(a)*q,Math.sin(a)*q];}),k=p==='bone'?[0,2,3,4,5]:[0,3,5,6,7];
 paint(cv,L,c,Math.ceil(r*1.2)+1,(i,j)=>{let m=1e9,e=0;for(let s=0;s<n;s++){const a=v[s],b=v[(s+1)%n],x=b[0]-a[0],y=b[1]-a[1],l=Math.hypot(x,y),d=(x*(j-a[1])-y*(i-a[0]))/l;if(d<m){m=d;e=(y-x)/l;}}
  if(m<-.35)return;if(m<.65)return R[p][k[0]];const lit=e*-1;return R[p][m<1.65?(lit>.25?k[4]:lit<-.25?k[1]:k[3]):(i+j<0?k[3]:k[2])];});}
function trail(cv,L,a,b){for(let k=0;k<5;k++){const t=k/5,c=[lerp(b[0],a[0],t),lerp(b[1],a[1],t)],r=5-k;paint(cv,L,c,r,(i,j,x,y)=>{if(Math.hypot(i,j)<r&&(k<2||chk(x,y)))return R.cyan[k<1?4:k<3?3:2];});}}
module.exports={slam,paint,chunk,HULL_CRACKS,cracked,wingman,bolt,purple,small,homing,shell,shellBig,bomb,ship,flame,retro,boom,shards,ringfx,parry,hit,intercept,twinkle,warn,smoke,sniperLine,reticle,muzzle,wave,slash,trail,SHIP,SMAP,CMAP,rot};
