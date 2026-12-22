// 이펙트·탄·기체 견본표 → design/pixel/effects.svg · .png   (실행: node tools/art/pixel/sheet.js)
const X=require('./pix.js'),F=require('./fx.js');const {R}=X;const cv=new X.Canvas(640,400,0,0,1);const G=[];const lay=(id,f)=>{const L=cv.layer();f(L);G.push([id,L]);};
lay('ship',L=>{for(let i=0;i<9;i++)F.ship(cv,L,[16+i*28,20],i*Math.PI/16);});
lay('bullets_enemy',L=>{F.bolt(cv,L,[270,20]);F.bolt(cv,L,[292,20],'amber',1);F.small(cv,L,[314,20]);F.homing(cv,L,[352,22],0);F.shell(cv,L,[398,22]);});
lay('bullets_mine',L=>{F.bolt(cv,L,[450,20],'cyan');F.bolt(cv,L,[472,20],'cyan',1);F.small(cv,L,[494,20],'cyan');F.homing(cv,L,[532,22],0,'mine');F.shell(cv,L,[578,22],.6,'cyan');});
lay('explosion',L=>{for(let f=0;f<6;f++){F.boom(cv,L,[45+f*76,88],24,f,3);if(f>0&&f<5)F.shards(cv,L,[45+f*76,88],8,16+f*6,f+2);}});
lay('explosion_small',L=>{for(let f=0;f<5;f++)F.boom(cv,L,[500+f*30,74],9,f,5);});
lay('shockwave',L=>{const C=[R.steel[0],R.amber[4],R.amber[5],R.amber[6]];[[8,5,0],[14,4,0],[21,3,.3]].forEach(([r,w,g],i)=>F.ringfx(cv,L,[494+i*50,112],r,w,i<2?C:[R.amber[3],R.amber[4]],g,2));});
lay('parry',L=>{for(let f=0;f<4;f++)F.parry(cv,L,[46+f*82,182],f);});
lay('muzzle',L=>{for(let f=0;f<3;f++)F.muzzle(cv,L,[370+f*52,178],0,f);F.muzzle(cv,L,[520,178],0,3);});
lay('reticle',L=>{[[35,0],[27,.35],[18,.8],[10,1.4]].forEach(([r,a],i)=>F.reticle(cv,L,[46+i*78,276],r,a));F.reticle(cv,L,[340,276],10,1.57,1);});
lay('aim_line',L=>F.sniperLine(cv,L,[370,240],[625,262]));
lay('wave',L=>{F.wave(cv,L,[410,316],24,1);F.wave(cv,L,[410,316],58,2);});
lay('slash',L=>F.slash(cv,L,[520,272],20,110,-.2,1.5));
const C=cv.layer();for(const [,L] of G)X.over(C,L);X.png(__dirname+'/../../../design/pixel/effects.png',cv.W,cv.H,X.toRGBA(C));
const svg=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W}" height="${cv.H}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n';require('fs').writeFileSync(__dirname+'/../../../design/pixel/effects.svg',svg);console.log('ok',svg.length);
