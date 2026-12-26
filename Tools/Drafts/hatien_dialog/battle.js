// The river at Rạch Gầm – Xoài Mút, sketched after a diagram of the battle, not measured.
// The creeks, islands, boats and guns are as in Đặng Việt Thủy's account. Times 0..3 match "map battle N" in the dialog.
const B={
title:'Rạch Gầm – Xoài Mút',lede:'The ambush on the Tiền river, 19 January 1785.',
view:[1280,541],base:'land',
terrain:[
{t:'water',w:66,d:'M-60,380C100,375 200,320 300,268C380,228 520,222 640,192C740,165 820,125 900,128C980,131 1040,175 1100,215C1180,268 1240,292 1340,290'},
{t:'water',w:24,d:'M-60,262C80,258 260,226 420,234'},
{t:'water',w:46,d:'M420,575C290,525 190,460 130,366'},
{t:'water',w:48,d:'M600,202C660,232 690,266 750,258C840,244 910,200 1000,150'},
{t:'water',w:36,d:'M420,-20C412,70 428,150 476,224'},
{t:'water',w:36,d:'M988,-20C1004,50 942,80 958,134'}],
clock:{from:0,to:3,show:0,seconds:18,fmt:t=>['Ambush set','Night, 18 January','Before dawn','Sunrise'][Math.round(t)]},
sides:{tayson:['#a8322a','#a8322a'],siam:['#27408b','#27408b']},
marks:[['town',1150,112,1],['tree',170,130],['tree',215,165],['tree',535,75],['tree',562,108],['tree',760,370],['tree',1040,330],['tree',560,330],['bush',850,196],['bush',682,206]],
places:[['Rạch Gầm',330,40],['Xoài Mút',1076,30],['Mỹ Tho',1150,80],['Tiền river',1180,268,'w'],['← to Trà Ôn',100,208],['to the sea →',1180,385]],
units:[
{s:'tayson',type:'ship',n:4,name:'In the creek',hush:1.2,l:[-132,0],k:Object.assign([[0,425,96],[1,425,96],[1.4,457,190],[1.6,492,220],[2,594,202],[3,640,192]],{lin:1})},
{s:'tayson',type:'ship',n:4,name:'In the creek',hush:1.2,l:[-132,-8],k:Object.assign([[0,966,77],[1,966,77],[1.4,956,126],[1.7,929,131],[2,900,128],[3,870,129]],{lin:1})},
{s:'tayson',type:'ship',n:3,k:Object.assign([[0,207,455],[1.2,207,455],[1.5,135,373],[1.8,300,268],[2.4,501,219],[3,548,211]],{lin:1})},
{s:'tayson',type:'ship',n:3,name:'Behind the island',hush:1.2,l:[0,36],k:Object.assign([[0,863,223],[1.2,863,223],[1.6,741,259],[1.9,640,225],[2.4,691,177],[3,718,168]],{lin:1})},
{s:'tayson',type:'artillery',n:2,name:'Guns',l:[0,-32],k:[[0,650,112],[3,650,112]]},
{s:'tayson',type:'artillery',n:2,name:'Guns',l:[80,0],k:[[0,760,204],[3,760,204]]},
{s:'siam',type:'ship',big:1,n:8,name:'Siamese fleet',l:[40,-46],k:Object.assign([[0,116,351],[0.5,116,351],[1,333,254],[2,803,141],[3,803,141]],{lin:1}),lose:[2,2.95]}],
arrows:[
{s:'siam',f:.5,e:1,o:1.7,d:'M134,345L168,332L200,318L232,303L262,288L292,272L312,262L340,252L370,243L403,236L437,229L473,223L510,217L548,211L585,204L622,196L640,192'},
{s:'tayson',f:1.3,e:2,o:2.6,d:'M427,108L433,132L441,156L451,179L463,202L476,224L476,224'},
{s:'tayson',f:1.3,e:2,o:2.6,d:'M960,90L957,104L955,118L958,134L958,134'},
{s:'tayson',f:1.3,e:2.2,o:2.7,d:'M227,471L201,449L176,425L154,400L135,373L130,366'},
{s:'tayson',f:1.3,e:2.4,o:2.8,d:'M851,228L827,238L802,246L776,253L750,258L737,259L721,259L706,256L692,252L678,246L665,239L651,231L637,222L621,213L621,213'}],
clashes:[[800,148,1.9,2.9],[862,124,2,3],[762,168,2.1,3]],
phases:[[0,'Waiting',''],[1,'They come',''],[2,'Closed',''],[3,'Gone','']],
footer:'Sketch.'};
