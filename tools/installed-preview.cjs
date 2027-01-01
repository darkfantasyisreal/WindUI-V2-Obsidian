// Camera moves over complete frames exported by Headless installed.
// No substitute buttons, window frame, interactions or backdrop.
const { createCanvas, loadImage } = require("@napi-rs/canvas");
const { once } = require("node:events");
const { spawn } = require("node:child_process");
const { Resvg } = require("@resvg/resvg-js");
const { fonts } = require("./preview.cjs");
const path = process.env.SCENE_DIR || "tests/out/installed/";
const width = 1280, height = 720, fps = 30;
const stage = createCanvas(width, height);
const ctx = stage.getContext("2d");
const ease = n => (1 - Math.cos(Math.PI * Math.min(1, Math.max(0,n)))) / 2;
const frames = [
  ["workspace1366", 2.5, 1, 1.21, .5, .5],
  ["workspace606", 2.4, 1, 1.09, .67, .5],
  ...(path.includes("/web/") ? [["toggle606", 1.6, 1.09, 1.22, .82, .42]] : []),
  ["appearance844", 2.1, 1, 1.27, .61, .32],
  ...["Normal", "Reflection", "Oil", "Morph"].map(mode =>
    ["glass" + mode, 1.45, 1.54, 1.56, .67, .28, mode]),
  ["settings606", 1.7, 1.06, 1, .5, .5],
  ...(path.includes("/web/") ? [["themeMenu606", 1.55, 1, 1.06, .51, .55]] : []),
  ["elements606", 2.5, 1, 1.09, .67, .48],
  ...(path.includes("/web/") ? [["inputs606", 1.2, 1, 1.05, .55, .5], ["dropdown606", 1.55, 1.05, 1.13, .76, .47]] : []),
  ["workspace1366", 2, 1.24, 1, .5, .5],
];
async function run() {
  let time = 0;
  const scenes = [];
  for (const [key, duration, from, to, x, y, mode] of frames) {
    const image = await loadImage(path + key + ".png");
    let caption;
    if (mode) {
      const svg = '<svg width="280" height="56" xmlns="http://www.w3.org/2000/svg"><text x="0" y="39" fill="#f8f8fa" font-size="27" font-family="Inter" font-weight="500">' + mode + '</text></svg>';
      caption = await loadImage(new Resvg(svg, {font: {fontFiles:fonts,loadSystemFonts:false}}).render().asPng());
    }
    scenes.push({image, caption, start:time, duration, from, to, x, y});
    time += duration;
  }
  const encoder = spawn("ffmpeg", ["-loglevel","error","-y","-f","rawvideo","-pixel_format","rgba","-video_size","1280x720","-framerate",String(fps),"-i","pipe:0","-c:v","libx264","-threads","3","-preset","veryfast","-crf","15","-pix_fmt","yuv420p","-movflags","+faststart","-an",path+"WindUI-HD.mp4"], {stdio:["pipe","ignore","inherit"]});
  const closed = once(encoder,"close");
  function draw(s, t, alpha) {
    const scale = s.from + (s.to-s.from) * ease((t-s.start)/s.duration);
    const ratio = Math.min((width-60)/s.image.width,(height-68)/s.image.height)*scale;
    const w = s.image.width*ratio, h = s.image.height*ratio;
    const offset = (target,dim,len) => len < dim ? (dim-len)/2 : Math.min(0,Math.max(dim-len,dim/2-target*len));
    ctx.globalAlpha = alpha;
    ctx.drawImage(s.image, offset(s.x,width,w), offset(s.y,s.caption ? 596 : height,h), w,h);
    if (s.caption) {
      ctx.fillStyle="#09090b";
      ctx.fillRect(0,620,width,100);
      ctx.drawImage(s.caption,55,640);
    }
  }
  for (let i=0; i<Math.round(time*fps); i++) {
    const t=i/fps;
    const current=scenes.findLastIndex(s=>t>=s.start);
    const s=scenes[current], fade=current ? ease((t-s.start)/.24) : 1;
    ctx.globalAlpha=1;
    ctx.fillStyle="#09090b";
    ctx.fillRect(0,0,width,height);
    if (fade<1) {
      draw(scenes[current-1],t,1);
      ctx.globalAlpha=fade;
      ctx.fillRect(0,0,width,height);
    }
    draw(s,t,fade);
    if (!encoder.stdin.write(stage.data())) await once(encoder.stdin,"drain");
  }
  encoder.stdin.end();
  const [code] = await closed;
  if (code) throw Error("Video encoding failed");
}
run().catch(err=>{console.error(err);process.exitCode=1;});
