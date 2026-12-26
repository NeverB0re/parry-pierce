// 시안 A — 강철 독수리: 겹겹의 칼날 깃을 두른 중장갑 맹금. 꼬리는 부채꼴 깃 + 가운데 추진구
const M=require('./bird_draft_lib.js'),{poly,part,blade,limb,piston,joint,sq,jet,bnozzle,spark,smoke,mir,put,hl,vl,stud,SD,I,S,E,Z,h2}=M;
const mix=(a,b,t)=>a+(b-a)*t,P=(p,q,t)=>[mix(p[0],q[0],t),mix(p[1],q[1],t)];
// 날개: 어깨 sh, 팔꿈치 el, 손목 wr. pr = 첫째날개깃 각도 범위·길이, se = 둘째날개깃
function wing(L,s,w){const {sh,el,wr,pr,se}=w;
 for(let i=0;i<9;i++){const t=i/8;blade(L,s,P(wr,el,.05+t*.95),mix(se[0],se[1],t),mix(se[2],se[3],t),21,i&1?2:1);}
 for(let i=8;i>=0;i--){const t=i/8;blade(L,s,[wr[0]+Math.sin(mix(pr[0],pr[1],t))*8,wr[1]+Math.cos(mix(pr[0],pr[1],t))*8],mix(pr[0],pr[1],t),mix(pr[2],pr[3],Math.pow(t,.8))*(i===0?.9:1),25,i&1?3:2);}
 for(let i=0;i<8;i++){const t=i/7;blade(L,s,P(wr,el,t),mix(se[0],se[1],t),mix(se[2],se[3],t)*.52,20,i&1?4:3);}
 for(let i=7;i>=0;i--){const t=i/7,a=mix(pr[0],pr[1],t);blade(L,s,[wr[0]+Math.sin(a)*4,wr[1]+Math.cos(a)*4],a,mix(pr[2],pr[3],t)*.46,20,i&1?4:3);}
 // 어깨깃과 팔 장갑
 for(let i=0;i<4;i++)blade(L,s,P(el,sh,i/3.4),mix(se[1],.12,i/3),mix(se[3]*.62,64,i/3),22,3);
 limb(L,s,sh,el,17,13,3);piston(L,s,P(sh,el,.15).map((v,i)=>v-(i?17:0)),P(el,wr,.3),5);
 limb(L,s,el,wr,14,11,(u,v,d)=>{const k=(d|0)%30;return k===0?0:k===1?6:u<-.4?5:u<.35?4:3;});
 joint(L,s,el,13);joint(L,s,sh,17);
 const a=Math.atan2(wr[0]-el[0],wr[1]-el[1]);part(L,s,P(el,wr,.72),a,[[-15,0],[13,-4],[17,28],[9,56],[-3,62],[-15,34]],(u,v)=>u<-6?5:4,{hi:2});joint(L,s,wr,9);}
const headSide=(L,s,y)=>{const p=(q,t,o)=>poly(L,q.map(([u,v])=>[u*s,v+y]),t,o);
 for(const [a,l,x,v] of [[4.0,46,-20,-22],[4.35,54,-14,-32],[4.75,44,-22,-8]])blade(L,s,[x,y+v],a,l,13,3);
 p([[-30,34],[-33,2],[-24,-26],[-4,-40],[20,-36],[38,-22],[40,-6],[26,14],[30,34]],(x,yy)=>yy-y<-20?5:yy-y<4?4:3,{hi:2});
 for(let i=0;i<3;i++)p([[-32+i*2,14+i*8],[28,18+i*8],[31,26+i*8],[-32,24+i*8]],3+(i&1),{hi:2});
 p([[24,-28],[44,-26],[66,-14],[75,4],[71,24],[62,10],[46,2],[28,0]],(x,yy)=>yy-y<-14?7:yy-y<-2?6:5,{hi:1});
 p([[24,4],[46,6],[56,14],[42,19],[22,15]],4);
 p([[-6,-22],[34,-15],[30,-5],[8,-6]],1,{hi:0});p([[4,-16],[30,-11],[26,-7],[10,-9]],-Z[7],{hi:0,out:0});p([[-12,-34],[18,-32],[42,-20],[38,-13],[-4,-22]],6,{hi:2});};
const headBack=(L,y)=>{for(const s of SD){blade(L,s,[12,y+4],.55,40,13,3);blade(L,s,[16,y-10],.85,34,12,3);}
 poly(L,[[-9,y-44],[0,y-78],[9,y-44],[7,y-30],[-7,y-30]],(x)=>x<0?7:5,{hi:1});
 poly(L,[[-12,y-52],[12,y-52],[25,y-28],[27,y+6],[18,y+30],[-18,y+30],[-27,y+6],[-25,y-28]],(x)=>x<-9?5:x<9?4:3,{hi:2});
 for(const s of SD)poly(L,mir([[13,y-42],[23,y-26],[24,y-14],[15,y-26]],s),-Z[6],{hi:0});poly(L,[[-5,y-46],[5,y-46],[7,y+24],[-7,y+24]],5,{hi:2});};
const claw=(L,s,c,a,k=1)=>{limb(L,s,[c[0]-20*k,c[1]-52*k],c,17*k,8*k,3);joint(L,s,c,Math.round(8*k));for(const d of [-.5,0,.5])part(L,s,c,a+d,[[-4.5*k,4],[4.5*k,4],[4*k,20*k],[-3*k,38*k],[-4*k,20*k]],(u)=>u<0?6:5,{hi:0});};
function tail(L,y,spread,len,bk){const n=9;
 for(let i=0;i<n;i++){const k=i<n/2?i:n-1-i,s=i<n/2?-1:1;if(i===4)continue;const a=(1-k/4)*spread+.06;if(bk&&!(k===0&&s<0)){part(L,s,[14-k*2,y],a,[[-8,0],[8,0],[9,32],[4,24],[1,37],[-4,27],[-9,34]],3,{hi:0});continue;}blade(L,s,[14-k*2,y],a,len*(1-.16*(1-k/4)),24,k&1?3:2);}
 if(!bk)for(let i=0;i<6;i++){const k=i<3?i:5-i,s=i<3?-1:1;blade(L,s,[13-k*3,y-4],(1-k/3)*spread*.95+.1,len*.52,20,4);}}
M.D.birdA=(L,pose)=>{const ch=pose!=='hover',bk=pose==='broken',y0=ch?-34:0;
 const W=ch?{sh:[46,-52+y0],el:[100,-12+y0],wr:[128,-112+y0],pr:[.36,.1,262,214],se:[.12,.03,196,124]}:{sh:[50,-46],el:[132,-18],wr:[222,-134],pr:[1.86,.32,186,196],se:[.36,.08,176,118]};
 const ty=74+y0;if(ch&&!bk)jet(L,1,[0,ty+44],0,21,142);if(ch&&bk){jet(L,1,[0,ty+34],.22,12,70);smoke(L,[20,ty+40],8,5);}if(!ch)jet(L,1,[0,ty+48],0,13,54);
 tail(L,ty-8,ch?.42:.74,ch?132:134,bk);
 bnozzle(L,1,[0,ty-6],0,20,bk?34:54,3);if(bk){spark(L,[-20,ty+26],16,3);spark(L,[24,ty+20],16,9);for(const [x,y,a] of [[-96,ty+100,1.2],[84,ty+52,-.9],[-34,ty+128,.4],[60,ty+112,.2]])blade(L,1,[x,y],a,52,20,3);}
 for(const s of SD)wing(L,s,W);
 if(!ch)for(const s of SD)claw(L,s,[44,98],.1);else for(const s of SD)claw(L,s,[34,82+y0],.05,.7);
 // 몸통: 겹친 가슴 장갑
 poly(L,[[-56,-72+y0],[56,-72+y0],[62,-24+y0],[46,44+y0],[24,88+y0],[-24,88+y0],[-46,44+y0],[-62,-24+y0]],2,{hi:2});
 for(let r=4;r>=0;r--){const y=-58+r*27+y0,w=54-r*r*1.9;for(const s of SD)poly(L,mir([[0,y],[w,y-10],[w+3,y+14],[w*.55,y+30],[0,y+40]],s),(s<0?4:3)+(r===0?1:0),{hi:2});}
 poly(L,[[-20,-46+y0],[20,-46+y0],[27,-30+y0],[27,-2+y0],[0,30+y0],[-27,-2+y0],[-27,-30+y0]],5,{hi:2});poly(L,[[-13,-38+y0],[13,-38+y0],[19,-27+y0],[19,-6+y0],[0,17+y0],[-19,-6+y0],[-19,-27+y0]],1,{hi:0});vl(L,0,-37+y0,14+y0,Z[5]);for(let i=0;i<4;i++){hl(L,-12,-4,-30+i*8+y0,I[3]);hl(L,4,12,-30+i*8+y0,I[3]);}
 for(const s of SD)poly(L,mir([[8,-86+y0],[50,-82+y0],[66,-58+y0],[56,-48+y0],[14,-62+y0]],s),s<0?5:4,{hi:2});
 if(ch)headBack(L,-104+y0);else{for(let i=0;i<3;i++)poly(L,[[-28,-92+i*9],[28,-92+i*9],[32,-80+i*9],[-32,-80+i*9]],3+(i&1),{hi:2});headSide(L,-1,-128);}
};
