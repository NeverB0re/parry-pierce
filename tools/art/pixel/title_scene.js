// 메인 화면 배경 "거인의 무덤": 별·해·먼지 / 거인 / 잔해, 세 겹. 실행하지 않고 export_ui.js 가 불러 쓴다.
// 기준 화면 640×360 도트를 넓은 판(960×540)의 한가운데에 그려, 화면 비율이 달라도 빈 곳이 없다.
const X=require('./pix.js'),O=require('./observer.js'),{R,h2}=X,I=R.iron,B=R.bone,A=R.amber,S=R.steel,E=R.ember,D=R.blood;
const W=960,H=540,OX=160,OY=90,SUN=[320,178,118],HY=966+Math.round(-1790*.27),BW=O.cv.W,BH=O.cv.H;
const cv=new X.Canvas(W,H,0,0,1),layer=()=>cv.layer();
const px=(L,x,y,c)=>{x+=OX;y+=OY;if(x>=0&&y>=0&&x<W&&y<H)L[y*W+x]=c;};
const each=f=>{for(let y=-OY;y<H-OY;y++)for(let x=-OX;x<W-OX;x++)f(x,y);};
const boss=(()=>{const L=O.cv.layer();for(const [,l] of O.assemble({}))X.over(L,l);return L;})();
const STARS=[];
// n 개는 기준 화면 안, 나머지는 그 바깥
function stars(L,n,seed){for(let i=0;i<n*3;i++){const inn=i<n,x=inn?h2(i,1,seed)*640|0:Math.floor(h2(i,1,seed)*W)-OX,y=inn?h2(i,2,seed)*360|0:Math.floor(h2(i,2,seed)*H)-OY,k=h2(i,3,seed);if(!inn&&x>=0&&x<640&&y>=0&&y<360)continue;
 px(L,x,y,k>.8?B[4]:k>.45?S[5]:S[3]);if(k>.93)for(const [u,v] of [[1,0],[-1,0],[0,1],[0,-1]])px(L,x+u,y+v,S[4]);if(k>.8&&Math.hypot(x-320,y-178)>176&&y<250)STARS.push([x,y]);}}
const disc=(L,cx,cy,r,c)=>each((x,y)=>{if((x+.5-cx)**2+(y+.5-cy)**2<r*r)px(L,x,y,c);});
function sky(){const L=layer();L.fill(S[0]);stars(L,170,9);const [,sy]=SUN;disc(L,320,sy,170,E[0]);disc(L,320,sy,142,E[1]);disc(L,320,sy,118,E[4]);disc(L,320,sy,108,E[5]);
 for(const [y,h,a,b] of [[214,2,196,300],[222,3,210,444],[236,3,190,420],[248,5,180,470]])for(let j=0;j<h;j++)for(let x=a+j*7;x<b-j*9;x++)if((x-320)**2+(y+j-sy)**2<118**2)px(L,x,y+j,E[4]);return L;}
const lum=c=>{const q=X.RGB[c];return q[0]*.3+q[1]*.59+q[2]*.11;},LIT=new Set([...D.slice(2),...A.slice(2)]);
// 관측자를 1/3 로 줄인 그림자. lit = 심장·눈처럼 빛나는 칸, edge = 맞는 순간 밝아지는 테두리
function giant(){const L=layer(),lit=layer(),edge=layer(),k=3,ox=320-117,oy=190-Math.round(HY/3),w=Math.ceil(BW/k),h=Math.ceil(BH/k),M=new Uint8Array(w*h),Q=new Uint8Array(w*h);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){let n=0,s=0,t=0;const cnt=new Map();for(let v=0;v<k;v++)for(let u=0;u<k;u++){const a=x*k+u,b=y*k+v;if(a>=BW||b>=BH)continue;t++;const c=boss[b*BW+a];if(!c)continue;n++;s+=lum(c);cnt.set(c,(cnt.get(c)||0)+1);}
  if(n*2>=t){M[y*w+x]=s/n<34?1:s/n<62?2:3;const c=[...cnt].sort((a,b)=>b[1]-a[1])[0][0];if(LIT.has(c)&&Math.abs(x-w/2)<24&&y<200)Q[y*w+x]=c;}}
 const seen=new Uint8Array(w*h);for(let i=0;i<w*h;i++){if(!M[i]||seen[i])continue;const q=[i];seen[i]=1;for(let j=0;j<q.length;j++){const x=q[j]%w,y=q[j]/w|0;for(const [a,b] of [[x-1,y],[x+1,y],[x,y-1],[x,y+1]])if(a>=0&&b>=0&&a<w&&b<h&&M[b*w+a]&&!seen[b*w+a]){seen[b*w+a]=1;q.push(b*w+a);}}if(q.length<40)for(const v of q)M[v]=0;}
 const at=(x,y)=>x<0||y<0||x>=w||y>=h?0:M[y*w+x];
 const thick=(x,y,u,v)=>at(x+u,y+v)&&at(x+2*u,y+2*v)&&at(x+3*u,y+3*v)&&at(x+4*u,y+4*v)&&at(x+6*u,y+6*v)&&at(x+8*u,y+8*v)&&!at(x-u,y-v)&&!at(x-2*u,y-2*v);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){const c=at(x,y);if(!c)continue;const X0=ox+x,Y0=oy+y,ins=(X0+.5-SUN[0])**2+(Y0+.5-SUN[1])**2<(SUN[2]+2)**2,rim=thick(x,y,1,0)||thick(x,y,-1,0)||thick(x,y,0,1);
  px(L,X0,Y0,Q[y*w+x]||(rim?(ins?E[6]:S[4]):[0,I[0],I[1],I[2]][c]));if(Q[y*w+x])px(lit,X0,Y0,Q[y*w+x]);else if(rim)px(edge,X0,Y0,ins?E[7]:S[6]);}
 return {body:L,lit,edge};}
const inPoly=(p,x,y)=>{let r=false;for(let i=0,j=p.length-1;i<p.length;j=i++){const [a,b]=p[i],[c,d]=p[j];if((b>y)!==(d>y)&&x<(c-a)*(y-b)/(d-b)+a)r=!r;}return r;};
// 잔해: 도형들을 한 덩어리 그림자로 합치고 해를 향한 가장자리만 밝힌다
function mass(L,ps,body,rim,ring=[]){const K=new Uint8Array(W*H);each((x,y)=>{if(ps.some(p=>inPoly(p,x+.5,y+.5)))K[(y+OY)*W+x+OX]=1;for(const [cx,cy,r,t,a,b] of ring){const d=Math.hypot(x+.5-cx,y+.5-cy),g=Math.atan2(y-cy,x-cx);if(d<r&&d>r-t&&g>a&&g<b)K[(y+OY)*W+x+OX]=1;}});
 const k=(x,y)=>K[Math.min(H-1,Math.max(0,y+OY))*W+Math.min(W-1,Math.max(0,x+OX))];
 each((x,y)=>{if(!k(x,y))return;const s=x<320?1:-1,top=(a,b)=>k(a,b)&&!k(a,b-1),side=(a,b)=>k(a,b)&&!k(a+s,b);let n=1;if(top(x,y)){for(let a=x-1;a>=-OX&&top(a,y);a--)n++;for(let a=x+1;a<W-OX&&top(a,y);a++)n++;}
  const e=(top(x,y)&&(n>1||side(x,y)))||(side(x,y)&&(side(x,y-1)||side(x,y+1)||top(x+s,y+1)));px(L,x,y,e?rim(Math.abs(x-320)):body);});}
const rot=(ps,x,y,a)=>ps.map(([u,v])=>[x+u*Math.cos(a)-v*Math.sin(a),y+u*Math.sin(a)+v*Math.cos(a)]);
// 땅에 꽂힌 대검: (0,0)=땅, 위로 자란다
const sword=(x,y,a,k=1)=>[[[-5,10],[-6,-52],[6,-52],[5,10]],[[-17,-52],[-17,-57],[17,-57],[17,-52]],[[-2,-57],[-2,-74],[2,-74],[2,-57]],[[-4,-74],[-4,-80],[4,-80],[4,-74]]].map(p=>rot(p.map(([u,v])=>[u*k,v*k]),x,y,a));
const spike=(x,y,w,h,l)=>[[x-w,y],[x+l,y-h],[x+w,y]];
function ridge(base,amp,seed,step){const B0=H-OY+5,p=[[-OX-60,B0]];for(let x=-step*Math.ceil((OX+30)/step);x<=W-OX+step*2;x+=step){const d=Math.min(1.12,Math.abs(x-320)/320);p.push([x+h2(x,1,seed)*step*.6,base-amp*d*d-h2(x,2,seed)*7]);}p.push([W-OX+80,B0]);return p;}
function front(){const L=layer();
 mass(L,[],E[1],()=>E[2],[[124,264,48,7,-3.1,-.72]]);
 mass(L,[ridge(272,34,3,17),...sword(206,262,-.2,.8),...sword(452,258,.26,.75),spike(168,262,7,40,-8),spike(180,262,6,26,5),spike(486,256,8,46,10),[[418,278],[422,252],[438,247],[446,278]]],E[2],d=>d<175?E[4]:E[3]);
 for(let y=178;y<196;y++)for(let x=108;x<124;x++)if(L[(y+OY)*W+x+OX])L[(y+OY)*W+x+OX]=0;
 mass(L,[ridge(293,66,11,23),...sword(84,250,.3,1.15),...sword(560,246,-.22,1.3),spike(24,236,12,66,14),spike(48,244,9,38,-6),spike(620,232,12,58,-16),spike(596,240,8,30,8),spike(-40,226,13,58,12),spike(-96,222,10,40,-9),spike(690,224,13,62,-12),spike(744,222,9,36,8),[[136,282],[146,254],[166,250],[184,262],[188,284]]],S[1],d=>d<190?E[3]:S[4]);
 return L;}
module.exports={W,H,OX,OY,cv,sky,giant,front,STARS};
