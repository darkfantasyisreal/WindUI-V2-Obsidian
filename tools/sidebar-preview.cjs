// Record the popover tree at the Luau scheduler's native 60 Hz.
// The page is stationary, so only rasterize the changing popover each frame.
const fs = require("node:fs");
const { once } = require("node:events");
const { spawn } = require("node:child_process");
const { createCanvas, loadImage } = require("@napi-rs/canvas");
const { children, render, setSource, prepareSprites } = require("./preview.cjs");
const dir = "tests/out/web/";
const read = name => JSON.parse(fs.readFileSync(dir+name));
async function run() {
  setSource(dir);
  const scene=read("sidebarStart.json");
  const shell=children(scene).at(-1), overlay=children(shell).at(-1);
  if(overlay.name!=="Dismiss") throw Error("No overlay on shell");
  shell.children=children(shell).slice(0,-1);
  await prepareSprites(scene);
  const page=await loadImage(render(scene));
  const canvas=createCanvas(page.width,page.height),ctx=canvas.getContext("2d");
  const opening=read("sidebar.frames");
  const closing=read("sidebar-close.frames");
  const video=spawn("ffmpeg",["-loglevel","error","-y","-f","rawvideo","-pixel_format","rgba","-video_size",canvas.width+"x"+canvas.height,"-framerate","60","-i","pipe:0","-c:v","libx264","-threads","3","-preset","veryfast","-crf","14","-pix_fmt","yuv420p","-an","-movflags","+faststart",dir+"WindUI-Sidebar.mp4"],{stdio:["pipe","ignore","inherit"]});
  const closed=once(video,"close");
  const cache=new Map();
  async function show(node,n) {
    ctx.fillStyle="#09090b";
    ctx.fillRect(0,0,canvas.width,canvas.height);
    ctx.drawImage(page,0,0);
    if(node){
      if(!cache.has(node)){
        await prepareSprites(node);
        const plane={...scene,children:[{...shell,alpha:1,children:[node]}]};
        cache.set(node,await loadImage(render(plane)));
      }
      ctx.drawImage(cache.get(node),0,0);
    }
    const bytes=canvas.data();
    for(let i=0;i<n;i++) if(!video.stdin.write(bytes)) await once(video.stdin,"drain");
  }
  await show(null,24);
  await show(overlay,1);
  for(const frame of opening) await show(frame,1);
  await show(opening.at(-1),68);
  for(const frame of closing) await show(frame,1);
  await show(null,24);
  video.stdin.end();
  const [code]=await closed;
  if(code)throw Error("Sidebar video encoding failed");
}
run().catch(error=>{console.error(error);process.exit(1);});
