// 메뉴 화면의 작은 그림: 조작법 칸 여덟 개, 코어 장착 화면의 기체 청사진과 자물쇠, 연습용 포탑
const X=require('./pix.js'),U=require('./ui.js'),F=require('./fx.js'),{R}=X,{W,H,px,rect,cv}=U,I=R.iron,B=R.bone,C=R.cyan,S=R.steel,D=R.blood,E=Math.PI/2; // E = 오른쪽을 보는 각도
const lay=(L,f)=>{const T=cv.layer();f(T);U.over(L,T);};
const ship=(L,x,y,a,fl)=>lay(L,T=>{if(fl)F.flame(cv,T,[x,y],a,fl);F.ship(cv,T,[x,y],a);});
const ghost=(L,x,y,a,c)=>{const T=cv.layer();F.ship(cv,T,[x,y],a);for(let j=1;j<H-1;j++)for(let i=1;i<W-1;i++)if(T[j*W+i])px(L,i,j,c);};
// 근접공격 궤적: 진홍 초승달
const cut=(L,cx,cy,r)=>{for(let j=1-r;j<r;j++)for(let i=0;i<=r;i++){const d=Math.hypot(i,j),e=Math.hypot(i+r*.42,j);if(d>r||e<r*1.0)continue;px(L,cx-i,cy+j,d>r-1.1?D[5]:d>r-2.4?D[4]:D[3]);}};
// 조작법 칸 그림 (44×24칸). (x, y) = 왼쪽 위
const ICON={
 dodge(T,x,y){ghost(T,x+9,y+12,E,C[0]);ghost(T,x+17,y+12,E,C[1]);ship(T,x+31,y+12,E);},
 charge(T,x,y){lay(T,L=>F.flame(cv,L,[x+21,y+12],E,9));ship(T,x+22,y+12,E);for(const s of [-1,1])for(let k=0;k<2;k++){const X0=x+37+k*4;for(let q=0;q<4;q++)px(T,X0-q,y+12+s*q,C[k?4:3]);}},
 parry(T,x,y){lay(T,L=>F.bolt(cv,L,[x+33,y+12],'amber'));ship(T,x+12,y+12,E);for(let j=-9;j<=9;j++){const e=Math.round(Math.sqrt(144-j*j))-12;px(T,x+24+e,y+12+j,C[4]);px(T,x+23+e,y+12+j,C[2]);}},
 unparry(T,x,y){ghost(T,x+8,y+12,E,C[0]);ghost(T,x+15,y+12,E,C[1]);lay(T,L=>F.bolt(cv,L,[x+13,y+12],'violet'));ship(T,x+31,y+12,E);},
 intercept(T,x,y){cut(T,x+38,y+12,11);ship(T,x+14,y+12,E);const cx=x+27,cy=y+12;for(let k=1;k<=5;k++){for(const [u,v] of [[1,0],[-1,0],[0,1],[0,-1]])px(T,cx+u*k,cy+v*k,k<3?C[5]:C[4]);if(k<3)for(const [u,v] of [[1,1],[-1,1],[1,-1],[-1,-1]])px(T,cx+u*k,cy+v*k,C[3]);}px(T,cx,cy,C[5]);},
 barrage(T,x,y){for(const [i,j] of [[10,7],[22,12],[34,7],[10,17],[34,17]])lay(T,L=>F.small(cv,L,[x+i,y+j]));},
 dashparry(T,x,y){lay(T,L=>F.bolt(cv,L,[x+35,y+12],'amber'));ghost(T,x+8,y+12,E,C[1]);ship(T,x+17,y+12,E);for(let j=-9;j<=9;j++){const e=Math.round(Math.sqrt(144-j*j))-12;px(T,x+29+e,y+12+j,C[5]);px(T,x+28+e,y+12+j,C[3]);}},
 purple_bolt(T,x,y){const V=R.violet;ghost(T,x+10,y+15,E,C[0]);ship(T,x+24,y+13,E);for(const [bx,by] of [[34,7],[36,16]]){for(let j=-4;j<=4;j++)for(let i=-3;i<=3;i++){const d=Math.abs(i)/3+Math.abs(j)/4;if(d>1.08)continue;px(T,x+bx+i,y+by+j,d>0.82?R.steel[0]:d>0.55?V[2]:d>0.28?V[5]:V[6]);}}for(let k=0;k<6;k++)px(T,x+28+k,y+8+Math.round(k*0.6),V[4]);},
 tentacle(T,x,y){for(let k=0;k<3;k++)cut(T,x+13+k*13,y+12,10);},
 purple_snipe(T,x,y){const V=R.violet;for(let i=2;i<42;i++){px(T,x+i,y+12,V[6]);px(T,x+i,y+11,V[4]);px(T,x+i,y+13,V[4]);px(T,x+i,y+10,V[2]);px(T,x+i,y+14,V[2]);}for(const [dx,dy] of [[-5,-5],[5,-5],[-5,5],[5,5]]){px(T,x+28+dx,y+12+dy,C[4]);px(T,x+28+dx-Math.sign(dx),y+12+dy,C[4]);px(T,x+28+dx,y+12+dy-Math.sign(dy),C[4]);}ghost(T,x+14,y+18,0,C[1]);ship(T,x+28,y+10,0);}
};
const inP=(P,x,y)=>{let c=0;for(let i=0,j=P.length-1;i<P.length;j=i++){const [a,b]=P[i],[d,e]=P[j];if((b>y)!==(e>y)&&x<(d-a)*(y-b)/(e-b)+a)c^=1;}return c;};
// 청사진: 기체 도트의 비율을 따라 새로 그린 도면 (오른쪽 절반만 그리고 뒤집는다)
const SHIPQ=[[[[-1,-5],[.6,-5],[4.6,12],[9,26],[13,46],[18,56],[34,72],[42,82],[42,90],[35,91],[22,82],[15,82],[15,91],[4,91],[3,86],[-1,86]],1],
 [[[-1,-5],[.6,-5],[4.6,12],[6.2,17],[-1,17]],5],[[[-1,25],[4,26],[7.5,38],[7.5,48],[4,53],[-1,53]],2],[[[-1,30],[3,30],[4.5,38],[-1,38]],3],
 [[[14,59],[16,60],[26.5,71],[23.5,76],[15.5,72]],4],[[[33,75.5],[39.5,83],[39.5,87.5],[36,88],[31,81]],5],[[[5,59],[13,59],[14,74],[5,74]],4],[[[5.5,79],[13.5,79],[13.5,89],[5.5,89]],6]];
function blueprint(L,cx,cy,k=1.36){
 const hw=60,hh=136,M=Array.from({length:hh},()=>new Uint8Array(hw)),FI=[0,C[0],C[1],C[2],S[2],C[1],S[3]];
 for(let y=1;y<hh;y++)for(let x=0;x<hw;x++)SHIPQ.forEach(([P,v],n)=>{if((n===0||M[y][x])&&inP(P,(x+.01)/k,(y-8+.01)/k))M[y][x]=n+1;});
 const at=(x,y)=>x<0?at(-x,y):y<0||y>=hh||x>=hw?0:M[y][x],top=cy-66;
 for(let y=0;y<hh;y++)for(let x=0;x<hw;x++){const v=at(x,y),n=[at(x-1,y),at(x+1,y),at(x,y-1),at(x,y+1)];let c=0;
  if(!v){if(n.some(q=>q))c=C[4];}else{c=FI[SHIPQ[v-1][1]];if(n.some(q=>q&&q<v))c=C[3];}
  if(c){px(L,cx+x,top+y,c);px(L,cx-x,top+y,c);}}
}
const lock=(L,cx,cy)=>U.stamp(L,cx-4,cy-5,['..ooooo..','.obbbbbo.','obboooddo','obo...odo','obo...odo','ooooooooo','obbbbbbdo','obbboobdo','obbboobdo','obbbbbbdo','ooooooooo'],{o:I[0],b:I[6],d:I[5]});
// 연습용 포탑의 몸통과 붉은 조준 렌즈, 목의 뼈 고리. 포신과 기둥은 게임이 그린다 (겨누는 각과 높이가 바뀐다)
function turret(L,cx,cy){
 const r=16;for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){const d=Math.hypot(i,j);if(d>r+.3)continue;const e=Math.hypot(i+5,j+6);px(L,cx+i,cy+j,d>r-.7?I[0]:e<6?I[6]:e<12?I[5]:e<17?I[4]:I[3]);}
 for(let j=-8;j<=8;j++)for(let i=-8;i<=8;i++){const d=Math.hypot(i,j);if(d>8.3)continue;px(L,cx+i,cy+j,d>7.3?I[0]:d>5.3?(i+j<0?B[4]:B[2]):d>4.3?D[0]:d>2.3?D[3]:D[5]);}
 px(L,cx-1,cy-1,D[7]);
}
module.exports={ICON,blueprint,lock,turret};
