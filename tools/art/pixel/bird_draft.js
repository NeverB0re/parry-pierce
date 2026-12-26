// 강철 새 외형 시안 실행기. node tools/art/pixel/bird_draft.js [abc] → design/pixel/bird-draft-*.png
// 안마다 떠 있는 자세 · 추격 자세 · 꼬리가 부서진 모습. 비교 한 장은 세 줄(A,B,C) × 세 칸
const M=require('./bird_draft_lib.js'),{D,cv,X,F,shot,OUT,W,H}=M;for(const k of 'abc')require(`./bird_draft_${k}.js`);
const ks=[...'abc'].filter(k=>!process.argv[2]||process.argv[2].includes(k)),cw=480,sheetW=W+cw*2,sheet=new Uint8Array(sheetW*H*ks.length*4);
const blit=(p,w,x0,y0)=>{for(let y=0;y<H;y++)sheet.set(p.subarray(y*w*4,(y+1)*w*4),((y0+y)*sheetW+x0)*4);};
const layer=(k,pose)=>{const L=cv.layer();D['bird'+k.toUpperCase()](L,pose);F.ship(cv,L,[cv.CX+(pose==='hover'?-190:-150),cv.CY+(pose==='hover'?178:200)],0);return L;};
ks.forEach((k,i)=>{const h=layer(k,'hover'),c=layer(k,'chase'),b=layer(k,'broken');
 X.png(OUT+`bird-draft-${k}.png`,W*2,H*2,shot(h));X.png(OUT+`bird-draft-${k}-chase.png`,W*2,H*2,(()=>{const o=new Uint8Array(W*H*16),l=shot(c,2,240,0,480,H),r=shot(b,2,240,0,480,H);for(let y=0;y<H*2;y++){o.set(l.subarray(y*960*4,(y+1)*960*4),y*1920*4);o.set(r.subarray(y*960*4,(y+1)*960*4),(y*1920+960)*4);}return o;})());
 blit(shot(h,1),W,0,i*H);blit(shot(c,1,240,0,cw,H),cw,W,i*H);blit(shot(b,1,240,0,cw,H),cw,W+cw,i*H);});
if(ks.length===3)X.png(OUT+'bird-draft-compare.png',sheetW,H*3,sheet);console.log(ks.join());
