// Offline, in physical pixels. The web preview and Roblox sample these exact texels.
import { createRequire } from "node:module";
import fs from "node:fs";
const {createCanvas,loadImage}=createRequire(import.meta.url)("@napi-rs/canvas");
const dir="dist/WindUI/";
const {cos,sin,abs,max,min,sqrt,pow,exp,floor,round,PI,hypot}=Math;
const clip=(n:number,lo=0,hi=1)=>min(hi,max(lo,n));
const gauss=(d:number,w:number)=>exp(-d*d/(w*w));
const modes = ["Normal","Reflection","Oil","Morph"] as const;
type Color = [number,number,number,number];
const profiles = [
  {eta:1.47,depth:.89,frost:.19,mirror:.42,prism:.023},
  {eta:1.56,depth:1.15,frost:.025,mirror:.96,prism:.036},
  {eta:1.46,depth:1.3,frost:.08,mirror:.65,prism:.15},
  {eta:1.35,depth:-1.07,frost:.79,mirror:.31,prism:.055},
];
const assets:Record<string,string>={};
function write(name:string,canvas:any){
  const png=canvas.toBuffer("image/png");
  fs.writeFileSync(dir+name+".png",png);
  assets[name]="data:image/png;base64,"+png.toString("base64");
}
function paint(name:string,w:number,h:number,fn:(x:number,y:number)=>Color){
  const c=createCanvas(w,h),ctx=c.getContext("2d"),img=ctx.createImageData(w,h);
  for(let y=0,i=0;y<h;y++)for(let x=0;x<w;x++){
    const p=fn(x+.5,y+.5);
    for(let k=0;k<4;k++)img.data[i++]=p[k]*255;
  }
  ctx.putImageData(img,0,0);
  write(name,c);
  return c;
}
// A satin fold has a narrow specular return and a much broader reflected softbox.
const silk=paint("Satin",960,194,(x,y)=>{
  const u=x/960,v=y/194;
  const a=v-.45-.30*cos(7.65*u-1.53),b=v-.5+.29*cos(u*6.8+.65);
  const c=v-.61+.245*sin(7.35*u-1.12);
  const grain=(sin(411.3*x+51.87*y)*536.1)%1;
  let l=.034+.04*(1-v)+.004*grain;
  l+=.6*gauss(a,.15)*(.23+.77*clip(.5-a*120))+.38*gauss(a,.009);
  l*=.25+.75*clip(.5-b*122);
  l+=.46*gauss(b,.11)*(.25+.75*clip(.5-b*160))+.36*gauss(b,.0075);
  l*=.35+.65*clip(.5-c*130);
  l+=.38*gauss(c,.124)*(.18+.82*clip(.5+c*180))+.35*gauss(c,.009);
  return [l*.949,l*.97,l+.015,1];
});
function soften(image:any,w:number,h:number,r:number){
  const c=createCanvas(w,h),ctx=c.getContext("2d");
  ctx.filter="blur("+r+"px)";
  ctx.drawImage(image,-r*2,-r*2,w+r*4,h+r*4);
  return c;
}
const desktop=await loadImage(dir+"Desktop.png");
write("Veil",soften(desktop,1024,640,9));
const tex=(c:any)=>c.getContext("2d").getImageData(0,0,960,194).data;
const sharp=tex(silk),diffuse=tex(soften(silk,960,194,5.5));
function sample(data:Uint8ClampedArray,u:number,v:number){
  const x=clip(u*960-.5,0,958.9999),y=clip(v*194-.5,0,192.9999);
  const i=(floor(x)+floor(y)*960)*4,a=x%1,b=y%1;
  return ((1-b)*((1-a)*data[i]+a*data[i+4])+b*((1-a)*data[i+3840]+a*data[i+3844]))/255;
}
function normal(x:number,y:number,w:number,h:number,r:number){
  const ax=abs(x)-w+r,ay=abs(y)-h+r;
  const len=hypot(max(0,ax),max(0,ay));
  const nx=len?max(0,ax)/len:+(ax>ay),ny=len?max(0,ay)/len:+(ay>=ax);
  return {d:r-len-min(max(ax,ay),0), nx:x<0?-nx:nx,ny:y<0?-ny:ny};
}
// Guard the physical edge and the corner cutout before baking any sheets.
if(normal(82,0,82,82,46).d!==0 || normal(82,82,82,82,46).d>=0
   || normal(0,0,82,82,46).d!==82) throw Error("Incorrect lens profile");
const stride=168,side=164,cols=6,frames=35;
function lens(m:number,wide:boolean,x:number,y:number):Color{
  const p=profiles[m],index=floor(x/stride)+cols*floor(y/stride);
  if(index>=frames)return [0,0,0,0];
  const fx=x%stride-84,fy=y%stride-84;
  const {d,nx,ny}=normal(fx,fy,82,82,wide?48.4:46.25);
  if(d<-.5)return [0,0,0,0];
  const t=index/(frames-1),w=wide?350:576,h=wide?50:116,size=wide?44:78;
  const bx=(size/2+8+t*(w-size-16))/w;
  const sx=size/(w*side),sy=size/(h*side);
  // Refract through a convex meniscus, switch the sign for concave glass.
  const z=clip(1-d/29),theta=z*z*1.495;
  const transmitted=Math.asin(sin(theta)/p.eta);
  const bend=p.depth*Math.tan(theta-transmitted)*(24+7*sqrt(1-z*z));
  const dx=nx*bend+p.depth*fx*.052,dy=ny*bend+p.depth*fy*.052;
  const u=bx+(fx-dx)*sx,v=.5+(fy-dy)*sy;
  const view=1-cos(theta);
  const fresnel=.044+.956*pow(view,4);
  const facing=nx*(.45-.75*t)-ny*.88;
  const soft=sample(diffuse,u,v);
  const reflected=sample(sharp,bx-(fx+dx)*sx,.5+(fy+dy)*sy);
  const rim=gauss(d-1.45,1.24)*(.1+.86*pow(abs(facing),2.1));
  const caustic=(.06+.32*pow(abs(facing),4))*gauss(d-6,3.6);
  const returnLight=(reflected*.88+.23)*(.12*z+fresnel*.74+gauss(d-3,2)*.3);
  const streak=gauss(fy+fx*.24+50,18)*.082+gauss(fy+fx*.24-75,13)*.04;
  const shade=clip(.86-.28*gauss(d-12,6)-.15*gauss(d-1,2));
  const phase=5.4*nx-4.1*ny+d*.32+8*t;
  function channel(ch:number){
    const k=(ch-1)*p.prism;
    const refr=sample(sharp,u+k*dx*sx,v+k*dy*sy);
    const interference=m===2?(1+cos(phase-ch*2*PI/3))*(.15*gauss(d-5,7)+.023):0;
    return .031+.012*ch+shade*((1-p.frost)*refr+soft*p.frost)
      +p.mirror*(returnLight+streak)+rim*(.48+.48*p.mirror)+caustic+interference;
  }
  return [channel(0),channel(1),channel(2),clip(d+.5)];
}
for(const [i,mode] of modes.entries()){
  for(const wide of [false,true]){
    paint("Glass"+mode+(wide?"Wide":""),1008,1008,(x,y)=>lens(i,wide,x,y));
  }
  console.log(mode,"2 x 35 frames");
}
// Separate specular layer. The centre is transparent so native content stays sharp.
paint("ReturnLight",384,384,(x,y)=>{
  const {d,nx,ny}=normal(x-192,y-192,192,192,72);
  const key=clip(-.73*nx-.68*ny),fill=clip(.68*nx+.73*ny);
  const s=.065+.65*key**3+.38*fill**4;
  const intensity=gauss(d-2.1,1.5)*s+gauss(d-6,3)*s*.29+gauss(d-12,10)*s*.11;
  return [.94,.968,1,clip(d+.5)*intensity];
});
// Contact highlight atlas. Four materials and eight angular samples per material.
paint("Contact",1008,1024,(x,y)=>{
  const col=floor(x/252),row=floor(y/128),m=floor(row/2);
  const tilt=((row%2)*4+col)/7-.5;
  const {d,nx,ny}=normal(x%252-126,y%128-64,124,62,62);
  const dot=nx*tilt*1.3-ny*.86;
  const key=abs(dot)**4;
  const phase=(nx+ny)*4+tilt*5+d*.15;
  const peak=gauss(d-3,2.4)*(.24+.74*key)+gauss(d-9,6)*(.06+.3*key);
  const a=clip(d+.5)*clip((peak+.085*gauss(d-17,15))*(.65+profiles[m].mirror*.55));
  const rgb=(n:number)=>m===2?.78+.21*cos(phase+n*2*PI/3):.93+n*.035;
  return [rgb(0),rgb(1),rgb(2),a];
});
const template=fs.readFileSync("tools/glass/preview.html","utf8");
fs.writeFileSync("dist/WindUI-Glass.html",template.replace("/*GLASS_ASSETS*/{}",JSON.stringify(assets)));
