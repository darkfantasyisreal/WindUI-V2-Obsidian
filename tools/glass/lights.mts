// Glossy glass caps with a softbox above and a caustic on the lower lip.
import {createRequire} from "node:module";
import {writeFileSync} from "node:fs";
const {createCanvas} = createRequire(import.meta.url)("@napi-rs/canvas");
const size=96;
const colors=[[255,86,77],[255,181,40],[41,201,77]];
const canvas=createCanvas(size*3,size), ctx=canvas.getContext("2d");
const pixels=ctx.createImageData(canvas.width,size);
const bell=(x:number)=>Math.exp(-x*x);
for(let y=0,i=0;y<size;y++){
  for(let x=0;x<size*3;x++){
    const u=(x%size+0.5-size/2)/46,v=(y+0.5-size/2)/46;
    const r=Math.hypot(u,v),z=Math.sqrt(Math.max(0,1-r*r));
    const edge=(1-z)**3;
    const transmission=.83+.12*z+.11*v-.18*bell((r-.86)/.13);
    const top=bell((v+.59-.25*u*u)/.19)*bell((u+.18)/.62);
    const bottom=bell((r-.79)/.13)*Math.max(0,v)**2;
    const light=.6*top+.63*bottom+edge*.58+.32*bell((r-.945)/.027);
    const color=colors[Math.floor(x/size)];
    for(const c of color) pixels.data[i++]=c*transmission+(255-c*.66)*light;
    pixels.data[i++]=255*Math.min(1,Math.max(0,.5+(1-r)*46));
  }
}
ctx.putImageData(pixels,0,0);
writeFileSync('dist/WindUI/WindowControls.png',canvas.toBuffer('image/png'));
