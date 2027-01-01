// Make sure the exported alpha channel is empty outside the actual window.
// This catches a full-screen wallpaper even if it happens to be almost black.
const assert=require("node:assert/strict");
const fs=require("node:fs");
const {createCanvas,loadImage}=require("@napi-rs/canvas");
async function run() {
 const dir="tests/out/web/";
 const keys=fs.readdirSync(dir).filter(k=>k.endsWith(".json"));
 const surface=createCanvas(1,1);
 const ctx=surface.getContext("2d");
 for(const key of keys) {
  const scene=JSON.parse(fs.readFileSync(dir+key,"utf8"));
  assert.equal(scene.children.length,1,key);
  const shell=scene.children[0];
  const windowGlass=shell.children.find(n=>n.name==="WindowGlass");
  assert(windowGlass?.children.some(n=>n.name==="Fold"&&n.sprite==="Desktop"),key);
  const pic=await loadImage(dir+key.replace(".json",".png"));
  const {width,height}=pic;
  const w=scene.sz[1],h=scene.sz[3];
  const scale=width/w;
  assert.equal(scale,2,key);
  assert.equal(height/h,scale,key);
  surface.width=width;surface.height=height;
  ctx.drawImage(pic,0,0);
  const bytes=surface.data();
  const x=Math.round((w*shell.pos[0]+shell.pos[1])*scale);
  const y=Math.round((h*shell.pos[2]+shell.pos[3])*scale);
  const right=x+shell.sz[1]*scale, bottom=y+shell.sz[3]*scale;
  for(let j=0;j<height;j++) {
   const base=j*width;
   for(let i=0;i<width;i++) {
    if(j>=y&&j<bottom&&i===x)i=right;
    if(i<width&&bytes[(base+i)*4+3]!==0) throw Error(key+" outside window at "+i+", "+j);
   }
  }
  assert(bytes[4*(Math.floor(height/2)*width+Math.floor(width/2))+3]>0,key+" empty");
 }
 console.log(keys.length,"window-only PNGs verified at 2x");
}
run().catch(e=>{console.error(e);process.exitCode=1;});
