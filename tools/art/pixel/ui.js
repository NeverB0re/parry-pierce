// UI 부품: 로고·명판·글자·메뉴 줄·게이지·칸 그림. 화면 640×360 도트, 좌표 1 = 1도트.
// 규격은 docs/ART_PIXEL.md. 기울기는 어디서나 같다: 4줄마다 1칸 (SL).
const X=require('./pix.js'),F=require('./fx.js');const {R,h2}=X;
const W=640,H=360,cv=new X.Canvas(W,H,0,0,1),I=R.iron,B=R.bone,C=R.cyan,A=R.amber,S=R.steel,SL=4;
const px=(L,x,y,c)=>{if(x>=0&&y>=0&&x<W&&y<H)L[y*W+x]=c;};
const rect=(L,x,y,w,h,c)=>{for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)px(L,i,j,c);};
const over=(L,T,dx=0,dy=0)=>{for(let y=0;y<H;y++)for(let x=0;x<W;x++){const c=T[y*W+x];if(c)px(L,x+dx,y+dy,c);}};
// ---- 글자 ----
let FONT=null;const useFont=f=>{FONT=f;};
const glyphs=(s,b)=>{let x=0;const q=[];for(const ch of s){const g=FONT[b?'b':'r'][ch]||FONT.r['?'];q.push([g,x]);x+=g[0];}return [q,x];};
const width=(s,b=0)=>glyphs(s,b)[1];
function mask(s,b){const [q,w]=glyphs(s,b),M=Array.from({length:14},()=>new Uint8Array(w+2));for(const [g,x] of q)g[3].forEach((r,j)=>[...r].forEach((ch,i)=>{const X0=x+g[1]+i,Y0=12+g[2]+j;if(ch==='#'&&X0>=0&&X0<w+2&&Y0>=0&&Y0<14)M[Y0][X0]=1;}));return M;}
// 두 배 글자: 가는 글꼴을 써야 획이 뭉치지 않는다. 가로로 1도트 굵게. 늘린 뒤 계단을 깎아 1도트 단위로 다시 만든다 (EPX)
function big(M){const h=M.length,w=M[0].length,at=(x,y)=>x<0||y<0||x>=w||y>=h?0:M[y][x],O=Array.from({length:h*2},()=>new Uint8Array(w*2));
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){const p=at(x,y),a=at(x,y-1),b=at(x+1,y),c=at(x-1,y),d=at(x,y+1);O[2*y][2*x]=c===a&&c!==d&&a!==b?a:p;O[2*y][2*x+1]=a===b&&a!==c&&b!==d?b:p;O[2*y+1][2*x]=d===c&&d!==b&&c!==a?c:p;O[2*y+1][2*x+1]=b===d&&b!==a&&d!==c?d:p;}return O;}
// al 0 왼쪽 .5 가운데 1 오른쪽. out 외곽선 색, hi 윗부분 색
function text(L,s,x,y,c,{b=0,al=0,x2=0,out=0,hi=0,dn=0}={}){if(x2)b=b===2?1:0; /* b:2 = 숫자처럼 굵어도 뭉치지 않는 글자 */ let M=mask(s,b);if(x2){M=big(M);if(!b)M=M.map(r=>r.map((v,i)=>v||(i&&r[i-1])));}x=Math.round(x-al*width(s,b)*(x2?2:1));
 const each=f=>M.forEach((r,j)=>r.forEach((v,i)=>v&&f(x+i,y+j,j)));
 if(out)each((i,j)=>{for(let v=-1;v<=1;v++)for(let u=-1;u<=1;u++)px(L,i+u,j+v,out);if(dn)px(L,i,j+2,out);});
 each((i,j,k)=>px(L,i,j,hi&&k<(x2?9:5)?hi:c));return x+width(s,b)*(x2?2:1);}
// ---- 명판 ----
const slant=(y,y0)=>Math.floor((y0-y)/SL);                     // y0 에서 0, 위로 갈수록 오른쪽
function rivet(L,x,y){px(L,x,y,I[7]);px(L,x+1,y,I[5]);px(L,x,y+1,I[5]);px(L,x+1,y+1,I[0]);}
// 네모 명판: 모서리 3칸 깎기, 외곽선 1, 위·왼쪽 밝은 1줄. cap = 뼈 모서리쇠
function plate(L,x,y,w,h,{f=I[2],lt=I[5],dk=I[1],cap=0,riv=1,ch=3,o=I[0]}={}){
 const cut=(i,j)=>Math.min(i,w-1-i)+Math.min(j,h-1-j);
 for(let j=0;j<h;j++)for(let i=0;i<w;i++){const k=cut(i,j);if(k<ch)continue;const e=Math.min(i,j,w-1-i,h-1-j),d=Math.min(e,k-ch);
  px(L,x+i,y+j,d===0?o:d===1?((j<=i&&j<h/2)||i<w/2&&i<=h-1-j&&!(j>h/2&&j>h-4)?lt:dk):f);}
 if(riv)for(const [a,b] of [[6,6],[w-8,6],[6,h-8],[w-8,h-8]])rivet(L,x+a,y+b);
 if(cap)for(const [sx,sy] of [[1,1],[-1,1],[1,-1],[-1,-1]])corner(L,sx>0?x-2:x+w+1,sy>0?y-2:y+h+1,sx,sy);
}
const CORNER=['...oooooooooo.','..obbbbbbbbbbo','.obccccccccco.','obccooooooooo.','obcordo.......','obcodno.......','obcooo........','obco..........','obco..........','obco..........','obco..........','obco..........','ooco..........','.oo...........'];
function corner(L,x,y,sx,sy){const m={o:I[0],b:sy>0?B[4]:B[3],c:sy>0?B[3]:B[2],r:B[5],d:B[3],n:B[2]};CORNER.forEach((r,j)=>[...r].forEach((ch,i)=>{if(m[ch])px(L,x+i*sx,y+j*sy,m[ch]);}));}
// 기운 띠: 왼쪽·오른쪽 끝이 SL 기울기
function band(L,x,y,w,h,{f=C[1],lt=C[3],dk=C[0],o=I[0],flatL=0}={}){for(let j=0;j<h;j++){const s=slant(j,h-1),a=flatL?x:x+s,b=x+w+s;for(let i=a;i<b;i++){const e=i===a||i===b-1||j===0||j===h-1;px(L,i,y+j,e?o:j===1?lt:j===h-2?dk:f);}}}
// ---- 로고 ----
const LET={
 P:(x,y,w,h,s,t)=>{const b=Math.round(h*.62);return y<b&&!(y+(w-1-x)<4)&&!((b-1-y)+(w-1-x)<4)&&!(x>=s&&x<w-s&&y>=t&&y<b-t)||x<s;},
 A:(x,y,w,h,s,t)=>{const k=Math.min(x,w-1-x);if(y+k<5)return 0;const c=Math.round(h*.36);return k<s||y<t||(y>=c&&y<c+t)&&1||(y<c&&y>=t&&k<s);},
 R:(x,y,w,h,s,t)=>{const b=Math.round(h*.58);if(x<s)return 1;if(y<b)return !(y+(w-1-x)<4)&&!((b-1-y)+(w-1-x)<3)&&!(x>=s&&x<w-s&&y>=t&&y<b-t);return x>=w-s&&x<w-(y<b+3?3-(y-b):0)||(y<b+3&&x>=w-s-3&&x<w-3);},
 Y:(x,y,w,h,s,t)=>{const k=Math.min(x,w-1-x),m=Math.round(h*.4);if(y<m)return k<s||y>=m-3&&k>=s-1;const c=Math.floor((w-s)/2);if(y<m+t-1)return k>=Math.min(c,Math.floor((y-m)*1)+1);return x>=c&&x<c+s;},
 I:()=>1,
 E:(x,y,w,h,s,t)=>{const m=Math.round((h-t)/2);return x<s||y<t||y>=h-t||(y>=m&&y<m+t&&x<w-3);},
 C:(x,y,w,h,s,t)=>{const k=Math.min(y,h-1-y),z=Math.min(x,w-1-x);if(k+z<5)return 0;return x<s||y<t||y>=h-t||(x>=w-s&&(y<t+4||y>=h-t-4));},
};
function word(s,o){let x=0;const q=[];[...s].forEach((ch,i)=>{const f=i===0,h=f?o.H:o.h,w=ch==='I'?o.s:f?o.w+2:o.w;q.push([ch,x,o.H-h-(f?0:o.up||0),w,h]);x+=w+o.gap;});return q;}
// one = 한 줄 로고: 두 낱말 사이를 금색 칼자국이 가른다
function logo(L,x0,y0,{one=0}={}){
 const o={H:43,h:37,w:29,s:10,t:8,gap:3,up:3},M=new Uint8Array(W*H),rows=one?[[word('PARRY',o),0,0],[word('PIERCE',o),186,0]]:[[word('PARRY',o),0,0],[word('PIERCE',o),14,45]],base=one?42:88;
 for(const [q,dx,dy] of rows)for(const [ch,lx,ly,w,h] of q)for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(LET[ch](x,y,w,h,o.s,o.t)){const Y=y0+dy+ly+y;const a=x0+dx+lx+x+slant(Y,y0+base);M[Y*W+a]=y<3&&1?2:1;}
 // 베인 자리: 왼쪽 아래에서 오른쪽 위로 한 줄. 가운데가 굵고 끝이 뾰족하다
 const [cx0,cy0,cx1,cy1]=one?[x0+128,y0+61,x0+236,y0-15]:[x0-6,y0+73,x0+232,y0+25],cutM=new Uint8Array(W*H),gold=new Uint8Array(W*H);
 for(let x=cx0;x<=cx1;x++){const u=(x-cx0)/(cx1-cx0),yc=Math.round(cy0+(cy1-cy0)*u),k=Math.round(3*Math.min(1,Math.min(u,1-u)*5));for(let j=-k;j<=k;j++)cutM[(yc+j)*W+x]=1;if(k>1)for(let j=0;j<k-1;j++)gold[(yc+j)*W+x]=1;else if(k>0)gold[yc*W+x]=1;}
 const T=new Uint8Array(W*H);for(let i=0;i<T.length;i++)if(M[i]&&!cutM[i])T[i]=M[i];
 const G=new Uint8Array(W*H);
 const dil=(K,r,c,dx=0,dy=0)=>{for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(K[y*W+x])for(let v=-r;v<=r;v++)for(let u=-r;u<=r;u++)if(Math.abs(u)+Math.abs(v)<=r+(r>1?1:0))px(G,x+u+dx,y+v+dy,c);};
 dil(M,2,I[0],3,4);for(let k=3;k>=1;k--)dil(M,1,C[1],k,k+1);dil(M,2,I[0]);
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){const i=y*W+x;if(T[i])G[i]=T[i]===2?A[4]:!T[i+W]&&T[i-W]?B[4]:B[5];if(gold[i])G[i]=A[4];}
 // 별
 const [sx,sy]=one?[x0+182,y0+23]:[x0+187,y0+34];for(let j=-9;j<=9;j++)for(let i=-7;i<=7;i++){const a=Math.abs(i),b=Math.abs(j),d=Math.min(a*3+b,a+b*2.2);if(d<=11)px(G,sx+i,sy+j,I[0]);}
 for(let j=-7;j<=7;j++)for(let i=-5;i<=5;i++){const a=Math.abs(i),b=Math.abs(j);if(Math.min(a*3+b,a+b*2.4)<=7)px(G,sx+i,sy+j,a+b<2?A[6]:A[4]);}
 // 획 사이로 새는 조각 그림자(14칸 미만)는 지운다
 const seen=new Uint8Array(W*H);for(let i=0;i<G.length;i++)if(G[i]===C[1]&&!seen[i]){const q=[i];seen[i]=1;for(let k=0;k<q.length;k++)for(const d of [1,-1,W,-W])if(G[q[k]+d]===C[1]&&!seen[q[k]+d]){seen[q[k]+d]=1;q.push(q[k]+d);}if(q.length<14)for(const j of q)G[j]=I[0];}
 over(L,G);}
// ---- 메뉴 줄·게이지·입력 그림 ----
function item(L,s,x,y,on,{w=190,dim=0}={}){if(on){band(L,x-22,y-4,w,21);const T=cv.layer();F.ship(cv,T,[x-5,y+6],Math.PI/2);over(L,T);text(L,s,x+16,y,B[5],{b:1,out:C[0]});}else text(L,s,x+8,y,dim?I[6]:B[4]);}
function gauge(L,x,y,v,on,n=10){for(let i=0;i<n;i++){const f=i<Math.round(v*n),a=x+i*11;rect(L,a,y,10,10,I[0]);rect(L,a+1,y+1,8,8,f?(on?C[3]:S[5]):I[1]);if(f){rect(L,a+1,y+1,8,1,on?C[4]:S[6]);rect(L,a+1,y+8,8,1,on?C[2]:S[4]);}}}
const MOUSE=['..ooooooo..','.olllorrro.','ollllorrrro','ollllorrrro','ollllorrrro','ooooooooooo','ommmmmmmmmo','ommmmmmmmmo','ommmmmmmmmo','ommmmmmmmmo','.ommmmmmmo.','..ooooooo..'];
function mouse(L,x,y,b){const m={o:I[0],l:b===0?C[3]:I[6],r:b===1?C[3]:I[6],m:I[7]};MOUSE.forEach((r,j)=>[...r].forEach((ch,i)=>{if(m[ch])px(L,x+i,y+j,m[ch]);}));}
function key(L,x,y,s){const w=width(s)+8;rect(L,x+1,y,w-2,17,I[0]);rect(L,x,y+1,w,15,I[0]);rect(L,x+1,y+1,w-2,13,I[7]);rect(L,x+1,y+1,w-2,1,I[8]);rect(L,x+1,y+14,w-2,1,I[5]);text(L,s,x+4,y+1,I[0]);return x+w;}
// 큰 제목: 두 배 글자 + 윗부분 금색 (로고와 같은 방식)
const head=(L,s,x,y,o={})=>text(L,s,x,y,B[5],{b:1,x2:1,out:I[0],hi:A[4],dn:1,...o});
const small=(L,p,q,c)=>{for(let i=0;i<=Math.max(Math.abs(q[0]-p[0]),Math.abs(q[1]-p[1]));i++){const u=i/Math.max(Math.abs(q[0]-p[0]),Math.abs(q[1]-p[1]),1);px(L,Math.round(p[0]+(q[0]-p[0])*u),Math.round(p[1]+(q[1]-p[1])*u),c);}};
const stamp=(L,x,y,rows,m)=>rows.forEach((r,j)=>[...r].forEach((ch,i)=>{if(m[ch])px(L,x+i,y+j,m[ch]);}));
const mirror=q=>q.map(r=>r+[...r.slice(0,-1)].reverse().join(''));
// 기운 판: 화면 왼쪽을 로고 각도로 자른다. e0 = 맨 아래 폭
function blade(L,e0,f=S[0]){for(let y=0;y<H;y++){const e=e0+slant(y,H-1);for(let x=0;x<e-6;x++)px(L,x,y,f);[I[0],B[2],B[4],B[3],B[2],I[0],I[0]].forEach((c,k)=>px(L,e-6+k,y,c));}}
// 보스 휘장
const SIGN={
 observer:mirror(['.....oooo','...ooaaah','..oabbbbd','.oabbbbbd','.oeeeeeee','.oboooooa','.obooyyoa','.obooyyoa','.oboooooa','.obbbbbbd','.obbobobd','..obrbrbd','..obrbrbd','..obbbbbd','...obbbbd','....obbbd','.....oood']),
 fortress:mirror(['oooo.oooo','oaao.oaaa','oabooobbb','oabbbbbbb','oabbbbbbb','eeeeeeeee','obbbooooo','obboorrrr','obboorqqq','obboorqyy','obboorqyy','obboorqqq','obboorrrr','obbbooooo','oabbbbbbb','odddddddd','ooooooooo']),
 kraken:mirror(['......ooo','.....osss','....ostss','...ostsss','...osssss','..ossssss','..osyysss','..osyysss','...osssss','..oosssso','.osossoso','.osososos','.osososos','.oSoSooSo','..ooSo.oS','....oo.oo']),
 ward:mirror(['........o','.......oe','........o','.....oooo','....osttt','...ostsss','..oossssS','.oeeossss','oeooeeess','.oeooooee','..oeeeooo','...ooeeee','....osooo','.....osSS','......ooo']),
 carrier:mirror(['.......oo','......oaa','.....oabe','.....obbe','..ooooobb','.oaaobobe','oabbbbobe','oabddbobb','oabrrbobe','oabqqbobe','oabddbobb','oabbbbobe','.obbbbobe','..ooooobb','.....obdd','......oyy','.......oo']),
 reactor:mirror(['....ooooo','..ooaaaaa','.oabbbbbb','.oabbbooo','oabbooqqq','oabboqqyy','oabooqyyy','oaborqyww','eeeorqyww','oaborqyww','oabooqyyy','oabboqqyy','oabbooqqq','.oabbbooo','.oabbbbbb','..ooddddd','....ooooo']),
 bird:mirror(['........o','.......oa','oo.....oa','oaoo...oa','oaaaoo.ob','.obaaaoob','.odbbaabb','..obdbbab','..oddbdbb','...oddooo','....oorqq','.....orqy','....ooorr','...oqoobb','...ooobbb','.....obdb','.....odoo']),
 lock:mirror(['...ooooo','..onnnnn','.onnoooo','.ono....','.ono....','ooooooooo'.slice(0,8),'onnnnnnn','onnnnnoo','onnnnnoo','onnnnnno','onnnnnnn','oooooooo']),
 goal:mirror(['......o','.....oy','.....oy','....ooy','.oooyyy','oyyyyyw','.oooyyy','....ooy','.....oy','.....oy','......o']),
};
const SC={o:I[0],a:I[6],b:I[4],d:I[2],h:I[7],e:B[3],y:R.blood[6],w:B[5],r:R.blood[2],q:R.blood[4],s:S[4],S:S[3],t:S[6],n:I[4]};
// st: 0 잠김 1 깸 2 고른 곳 3 갈 수 있음
function medal(L,x,y,id,st,r=17){for(let j=-r;j<r;j++)for(let i=-r;i<r;i++){const d=Math.hypot(i+.5,j+.5);if(d>r)continue;const up=(i+j)<0;px(L,x+i,y+j,d>r-1?I[0]:d>r-3?(st===2?(up?C[4]:C[3]):st?(up?B[4]:B[2]):up?I[4]:I[3]):d>r-4?I[0]:st?S[1]:I[0]);}
 const g=SIGN[id];stamp(L,x-Math.floor(g[0].length/2),y-Math.floor(g.length/2),g,SC);}
const flag={kr(L,x,y){rect(L,x,y,28,18,B[5]);for(let j=-5;j<5;j++)for(let i=-5;i<5;i++)if(Math.hypot(i+.5,j+.5)<4.8)px(L,x+14+i,y+9+j,(j<0?!(i>=0&&j>-2):(i<0&&j<1))?R.blood[3]:S[4]);
  const t=[[0,3],[1,2],[2,1],[3,0]];for(const [sx,sy] of [[1,1],[-1,1],[1,-1],[-1,-1]])for(let n=0;n<2;n++)t.forEach(([a,b])=>px(L,x+(sx>0?3+a+n*2:24-a-n*2),y+(sy>0?2+b+n*0:15-b-n*0),I[1]));},
 us(L,x,y){for(let j=0;j<18;j++)rect(L,x,y+j,28,1,(j>>1)%2?B[5]:R.blood[3]);rect(L,x,y,12,10,S[3]);for(let j=0;j<4;j++)for(let i=0;i<5;i++)if((i+j)%2===0)px(L,x+1+i*2+(i>2?1:0),y+1+j*2+(j>1?1:0),B[5]);}};
function flagBtn(L,x,y,id,on){rect(L,x-3,y-3,34,24,I[0]);rect(L,x-2,y-2,32,22,on?C[3]:I[3]);rect(L,x-1,y-1,30,20,I[0]);flag[id](L,x,y);if(!on)for(let j=0;j<18;j++)for(let i=0;i<28;i++){const k=(y+j)*W+x+i;L[k]=X.DARK[X.DARK[L[k]]];}}
// 보스 체력: 철 틀 + 뼈 송곳니 끝. v 남은 양, u 방금 깎인 양
function bossBar(L,x,y,w,v,u,n=4){rect(L,x-2,y-2,w+4,12,I[0]);rect(L,x-1,y-1,w+2,10,I[5]);rect(L,x-1,y+8,w+2,1,I[2]);rect(L,x,y,w,8,I[0]);
 const a=Math.round(w*v),b=Math.round(w*u);rect(L,x,y+1,b,6,R.blood[2]);rect(L,x,y+1,a,6,B[4]);rect(L,x,y+1,a,2,B[5]);rect(L,x,y+6,a,1,B[3]);for(let i=1;i<n;i++){const k=x+Math.round(w*i/n);rect(L,k-1,y,2,8,I[0]);}
 // 양 끝 뼈 촉: 위아래 대칭, 바깥으로 뾰족
 const t=[1,2,3,5,7,9,9,7,5,3,2,1];t.forEach((n,j)=>{for(let i=0;i<n;i++){const c=i===n-1||j===0||j===11?I[0]:i===0?B[2]:j<5?B[5]:j<7?B[4]:j<9?B[3]:B[2];px(L,x-3-i,y-2+j,c);px(L,x+w+2+i,y-2+j,c);}});}
const HEART=['.ooo.ooo.','orrrorrro','orwrrrrro','orrrrrrdo','.orrrrdo.','..orrdo..','...odo...','....o....'];
module.exports={HEART,head,small,stamp,blade,medal,flagBtn,bossBar,SIGN,SC,cv,W,H,px,rect,over,useFont,width,text,slant,rivet,plate,corner,band,logo,item,gauge,mouse,key,SL};
