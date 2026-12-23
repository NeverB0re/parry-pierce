// UI·메인 화면 도트 → art/pixel/ui.png (1칸 = 화면 도트 1개) + scripts/ui_dots.gd
// 실행: node tools/art/pixel/export_ui.js   (ui.js 와 title_scene.js 의 그림을 그대로 잘라 낸다)
const fs=require('fs'),path=require('path'),X=require('./pix.js'),U=require('./ui.js'),{core,GEM}=require('./core.js'),T=require('./title_scene.js'),M=require('./menu_art.js'),{R}=X,I=R.iron,ROOT=path.resolve(__dirname,'../../..');
const sprites=[],one={};
// ax, ay = 기준 칸. 게임은 (기준 칸 + ox, oy) 에 왼쪽 위 모서리를 맞춘다
function add(id,L,W,H,ax,ay,whole){let x0=W,y0=H,x1=-1,y1=-1;if(whole){x0=y0=0;x1=W-1;y1=H-1;}else for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림: '+id);const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)d.set(L.subarray((y0+y)*W+x0,(y0+y)*W+x0+w),y*w);one[id]={id,w,h,d,ox:x0-ax,oy:y0-ay};sprites.push(one[id]);}
const ui=(id,ax,ay,f)=>{const L=U.cv.layer();f(L);add(id,L,U.W,U.H,ax,ay);};
const map=(L,f)=>L.map(c=>c?f(c):0),up={};for(const k in R)R[k].forEach((c,i)=>{up[c]=R[k][Math.min(R[k].length-1,i+1)];});
// ---- 메인 화면: 기준 칸 = 기준 화면(640×360)의 왼쪽 위 ----
const G=T.giant();add('sky',T.sky(),T.W,T.H,T.OX,T.OY,1);add('front',T.front(),T.W,T.H,T.OX,T.OY);add('giant',G.body,T.W,T.H,T.OX,T.OY);
add('giant_edge',G.edge,T.W,T.H,T.OX,T.OY);add('giant_dim',map(G.lit,c=>X.DARK[c]),T.W,T.H,T.OX,T.OY);add('giant_lit',map(G.lit,c=>up[c]),T.W,T.H,T.OX,T.OY);
ui('logo',0,0,L=>U.logo(L,139,20,{one:1}));
// ---- 부품 ----
for(const [n,sx,sy] of [['tl',1,1],['tr',-1,1],['bl',1,-1],['br',-1,-1]])ui('cap_'+n,100,100,L=>U.corner(L,100,100,sx,sy));
for(const id in U.SIGN)for(const st of id==='lock'||id==='goal'?[0,1,2]:[1,2,3])ui(`medal_${id}_${st}`,100,100,L=>U.medal(L,100,100,id,st));
for(const id in U.SIGN)ui('plaque_'+id,100,100,L=>U.medal(L,100,100,id,id==='lock'?0:2,20));
ui('heart',100,100,L=>U.stamp(L,100,100,U.HEART,{o:I[0],r:R.blood[4],w:R.bone[5],d:R.blood[2]}));
ui('mouse_l',100,100,L=>U.mouse(L,100,100,0));ui('mouse_r',100,100,L=>U.mouse(L,100,100,1));
for(const f of ['us','kr'])for(const on of [0,1])ui(`flag_${f}_${on}`,100,100,L=>U.flagBtn(L,100,100,f,on));
ui('fang_l',200,100,L=>{U.bossBar(L,200,100,100,1,1);for(let y=0;y<U.H;y++)for(let x=198;x<U.W;x++)L[y*U.W+x]=0;});
ui('fang_r',300,100,L=>{U.bossBar(L,200,100,100,1,1);for(let y=0;y<U.H;y++)for(let x=0;x<302;x++)L[y*U.W+x]=0;});
for(const k in GEM)for(const st of [0,1])ui('core_'+k+(st?'':'_off'),100,100,L=>core((x,y,c)=>U.px(L,x,y,c),100,100,k,st));
for(const id in M.ICON)ui('help_'+id,100,100,L=>{const T=U.cv.layer();M.ICON[id](T,100,100);for(let y=100;y<124;y++)for(let x=100;x<144;x++)L[y*U.W+x]=T[y*U.W+x];});
ui('blueprint',200,150,L=>M.blueprint(L,200,150));ui('padlock',100,100,L=>M.lock(L,100,100));ui('turret',100,100,L=>M.turret(L,100,100));
// ---- 그림판 ----
const AW=2048;let x=1,y=1,row=0;for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);}
const AH=y+row+1;if(AH>4096)throw new Error('그림판이 너무 크다 '+AH);
const px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
X.png(ROOT+'/art/pixel/ui.png',AW,AH,px);
const rec=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`;
fs.writeFileSync(ROOT+'/scripts/ui_dots.gd','# 자동 생성: node tools/art/pixel/export_ui.js — 손으로 고치지 않는다\nextends RefCounted\n## UI 도트: [그림판 x, y, 폭, 높이, 기준 칸에서의 왼쪽 위 x, y] (단위 = 화면 도트)\n\nconst SHEET := preload("res://art/pixel/ui.png")\nconst ONE := {\n'+Object.values(one).map(s=>`\t"${s.id}": ${rec(s)},\n`).join('')+'}\n## 메인 화면에서 반짝이는 별 자리\nconst STARS := ['+T.STARS.map(p=>`Vector2(${p})`).join(', ')+']\n');
console.log('ui.png',AW,AH,sprites.length,'stars',T.STARS.length);
