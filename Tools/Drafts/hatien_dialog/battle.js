// The river at Rạch Gầm – Xoài Mút, sketched, not measured. Times 0..3 match "map battle N" in the dialog.
const B={
title:'Rạch Gầm – Xoài Mút',lede:'The ambush on the Tiền river, 19 January 1785.',
view:[1280,541],base:'land',
terrain:[
{t:'water',w:170,d:'M-60,268C200,240 420,262 640,268S1060,248 1340,270'},
{t:'water',w:30,d:'M390,200C380,150 330,120 350,60S330,0 340,-20'},
{t:'water',w:30,d:'M900,200C905,140 960,120 940,60S960,0 955,-20'},
{t:'land',d:'M520,292C600,262 820,262 960,290C860,316 640,320 520,292Z'}],
clock:{from:0,to:3,show:0,seconds:18,fmt:t=>['Ambush set','Night, 18 January','Before dawn','Sunrise'][Math.round(t)]},
sides:{tayson:['#a8322a','#a8322a'],siam:['#27408b','#27408b']},
marks:[['town',1215,128,1],['tree',160,90],['tree',200,120],['tree',660,80],['tree',700,110],['tree',1100,440],['tree',260,450],['bush',760,288],['bush',800,292],['bush',690,290]],
places:[['Rạch Gầm',262,40],['Xoài Mút',1040,40],['Thới Sơn island',1050,296],['Mỹ Tho',1215,96],['Tiền river',130,314,'w'],['← from Sa Đéc',120,400],['to the sea →',1180,400]],
units:[
{s:'tayson',type:'ship',n:4,name:'In the creek',l:[-86,6],k:[[0,366,110],[1,366,110],[1.5,389,188],[2,450,250],[3,520,246]]},
{s:'tayson',type:'ship',n:4,name:'In the creek',l:[86,6],k:[[0,928,110],[1,928,110],[1.5,903,188],[2,880,246],[3,800,244]]},
{s:'tayson',type:'ship',n:3,name:'Behind the island',l:[124,4],k:Object.assign([[0,720,336],[1.2,720,336],[1.45,620,337],[1.65,540,334],[1.8,496,314],[1.95,486,288],[2.1,506,264],[2.35,558,254],[2.6,596,252],[3,596,252]],{lin:1})},
{s:'tayson',type:'artillery',n:2,name:'Guns',l:[0,-32],k:[[0,620,150],[3,620,150]]},
{s:'tayson',type:'artillery',n:2,name:'Guns',l:[0,44],k:[[0,640,390],[3,640,390]]},
{s:'siam',type:'ship',big:1,n:8,name:'Siamese fleet',l:[0,-34],k:[[0,90,262],[.5,90,262],[1,330,262],[2,665,240],[3,665,240]],lose:[2,2.95]}],
arrows:[
{s:'siam',f:.5,e:1,o:1.7,d:'M150,262C300,246 480,256 600,250'},
{s:'tayson',f:1.5,e:2,o:2.6,d:'M350,90C385,150 385,200 455,240'},
{s:'tayson',f:1.5,e:2,o:2.6,d:'M945,90C905,150 935,200 862,244'},
{s:'tayson',f:1.6,e:2.4,o:2.8,d:'M700,338C600,342 500,346 486,300C478,268 510,252 580,252'}],
clashes:[[600,232,1.9,2.9],[730,248,2,3],[665,262,2.1,3]],
phases:[[0,'Waiting',''],[1,'They come',''],[2,'Closed',''],[3,'Gone','']],
footer:'Sketch.'};
