// The large map: Bangkok to Quy Nhơn. Times 0..7 match "map region N" in Documents/Design/hatien-dialog.md.
const at=(t,lon,lat)=>[t,...GEO.xy(lon,lat)],path=(...p)=>'M'+p.map(q=>GEO.xy(...q)).join('L');
const label=(s,lon,lat,dx=0,dy=26,c='')=>{const[x,y]=GEO.xy(lon,lat);return[s,x+dx,y+dy,c]};
const town=(lon,lat)=>['town',...GEO.xy(lon,lat),.7];
const siamSea=[[100.65,13.05],[100.6,12.4],[102.2,11.0],[103.3,10.0],[104.4,9.7],[105.05,10.0]];
const siamLand=[[100.6,13.8],[102.0,13.7],[103.2,13.1],[104.9,11.6],[105.45,10.8],[105.75,10.35]];
const tayson=[[109.75,13.55],[109.75,12.2],[109.0,10.9],[107.4,10.2],[107.05,10.1]];
// East Sea inset: the Hoàng Sa and Trường Sa islands lie off this map (IN = a second, wider GEO)
const IX=1036,IY=132,move=d=>d.replace(/(-?[\d.]+),(-?[\d.]+)/g,(m,x,y)=>`${Math.max(0,Math.min(IN.view[0],+x))+IX},${Math.max(0,Math.min(IN.view[1],+y))+IY}`);
const dot=(lon,lat,r=3)=>{const[x,y]=IN.xy(lon,lat);return{t:'land',d:`M${x+IX-r},${y+IY}a${r},${r} 0 1 0 ${2*r},0a${r},${r} 0 1 0 ${-2*r},0Z`}};
const box=`M${IX},${IY}h${IN.view[0]}v${IN.view[1]}h${-IN.view[0]}Z`;
const inset=[{t:'water',d:box},...IN.terrain.filter(q=>q.t==='land').map(q=>({t:'land',d:move(q.d)})),
 {t:'wall',w:4,d:box},
 ...[[111.6,16.53],[112.33,16.83],[112.73,16.67],[111.2,15.78],[111.75,16.45],[112.2,16.1]].map(p=>dot(...p)),
 ...[[111.92,8.64],[112.92,7.89],[113.68,8.97],[114.33,9.88],[114.36,10.38],[114.29,11.05],[114.33,11.43],[113.3,9.8]].map(p=>dot(...p))];
const isle=(s,lon,lat,dy)=>{const[x,y]=IN.xy(lon,lat);return[s,x+IX,y+IY+dy,'s isle']};
const B={
title:'Before Hà Tiên',lede:'From the Tây Sơn rising to the Siamese landing.',
view:GEO.view,base:'water',
terrain:[...GEO.terrain,...inset,{t:'water',w:5,d:path([105.45,10.8],[105.75,10.35])},
 {t:'water',w:28,d:path([104.9,9.92],[105.07,10.01],[105.75,10.35],[106.1,10.34],[106.45,10.33],[106.8,10.25])}],
clock:{from:0,to:7,show:0,seconds:28,fmt:t=>['Before 1771','1771','1777','1783','1784','July 1784','November 1784','January 1785'][Math.round(t)]},
sides:{tayson:['#a8322a','#a8322a'],nguyen:['#3f7a3a','#3f7a3a'],siam:['#27408b','#27408b']},
marks:[town(100.5,13.75),town(109.1,13.85),town(106.7,10.8),town(104.9,11.56),['hill',...GEO.xy(108.15,13.9),.8],['hill',...GEO.xy(108.55,13.95),1]],
places:[label('Bangkok',100.5,13.75,0,-16),label('Quy Nhơn',109.1,13.85,62,4),label('Cambodia',104.6,12.5,0,0),
 label('Siam',101.3,14.1,0,0),label('Phú Quốc',103.95,10.2,-52,4,'w'),label('Gulf of Siam',102.5,9.3,0,0,'w'),
 isle('Hoàng Sa',112,16.83,-25),isle('(Việt Nam)',112,16.83,-9),isle('Trường Sa',113.2,11.43,-25),isle('(Việt Nam)',113.2,11.43,-9)],
units:[
// the rising: the three brothers appear one after another at Tây Sơn, then march as one
...[['Nhạc',108.0,13.55,.2,[-6,34]],['Huệ',108.55,13.35,.45,[0,34]],['Lữ',109.0,13.1,.7,[20,34]]].map(([name,lon,lat,from,l],i)=>{const[x,y]=GEO.xy(108.55,13.35);
  return{s:'tayson',type:'infantry',n:1,name,l,in:from,out:1.3,joins:true,k:[at(from,lon,lat),at(.95,lon,lat),[1.3,x+(i-1)*56,y]]}}),
{s:'tayson',type:'infantry',n:3,name:'Tây Sơn',l:[0,-32],in:1.3,merged:true,k:[at(1.3,108.55,13.35),at(2,107.0,11.55),at(2.4,107.0,11.55),at(3,106.95,11.4),at(7,106.95,11.4)]},
{s:'tayson',type:'ship',n:4,name:'Nguyễn Huệ',l:[40,30],in:6,k:Object.assign([at(6,...tayson[0]),...tayson.slice(1).map((p,i)=>at(6+(i+1)/4,...p))],{lin:1})},
{s:'nguyen',type:'infantry',n:2,name:'Nguyễn lords',l:[-100,22],out:2.35,k:[at(0,106.2,11.05),at(2.35,106.2,11.05)],lose:[1.8,2.3,2]},
{s:'nguyen',type:'commander',name:'Nguyễn Ánh',l:[0,34],in:1.9,k:[at(1.9,105.9,10.4),at(2.4,105.9,10.4),at(3,103.95,10.3),at(3.4,103.95,10.3),at(4,100.9,13.15),at(4.3,100.9,13.15),at(5,105.5,9.5),at(6,106.0,9.8),at(7,106.05,9.85)]},
{s:'siam',type:'ship',n:4,name:'Siamese fleet',l:[-10,38],file:1,in:4.4,k:Object.assign([at(4.4,...siamSea[0]),...siamSea.slice(1,-1).map((p,i)=>at(4.45+(i+1)*.11,...p)),at(5,104.4,9.9),at(5.3,104.9,9.975),at(5.6,105.32,10.14),at(5.75,105.64,10.28),at(6,106.02,10.338),at(7,106.08,10.336)],{lin:1})},
{s:'siam',type:'infantry',n:3,name:'Siamese by land',l:[0,-32],in:4.4,k:Object.assign([at(4.4,...siamLand[0]),...siamLand.slice(1,-1).map((p,i)=>at(4.45+(i+1)*.11,...p)),at(5,105.3,10.8),at(6,105.55,10.65),at(7,105.55,10.65)],{lin:1})}],
arrows:[
{s:'tayson',h:1,f:.8,e:1,o:1.2,d:path([108.5,13.4],[108.0,12.6],[108.1,12.0])},
{s:'tayson',h:1,f:.8,e:1,o:1.2,d:path([108.6,13.5],[109.1,12.7],[109.0,12.0])},
{s:'tayson',f:1.3,e:2,o:2.7,d:path([108.6,13.0],[108.3,12.2],[107.2,11.7])},
{s:'nguyen',h:1,f:2.4,e:3,o:3.6,d:path([105.9,10.3],[105.0,9.5],[104.1,10.0])},
{s:'nguyen',h:1,f:3.4,e:4,o:4.6,d:path([103.7,10.3],[101.9,11.4],[101.0,12.9])},
{s:'siam',f:4.4,e:5,o:6,d:path(...siamSea)},
{s:'siam',f:4.4,e:5,o:6,d:path(...siamLand)},
{s:'tayson',f:6.1,e:7,d:path(...tayson)}],
clashes:[...[[108.0,13.55,.2],[108.55,13.35,.45],[109.0,13.1,.7]].map(([lon,lat,t])=>[...GEO.xy(lon,lat+.3),t,t+.45]),[...GEO.xy(105.95,10.15),5.8,6.3]],
phases:[[0,'The south',''],[1,'Rising',''],[2,'The south falls',''],[3,'Hunted',''],[4,'Bangkok',''],[5,'Siam lands',''],[6,'The delta',''],[7,'Huệ arrives','']],
footer:'Coast and rivers: Natural Earth.'};
