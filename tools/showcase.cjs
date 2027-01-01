// Composite real Luau snapshots and isolated gesture frames on a 60 Hz camera path.
// See docs/Testing.md for capture and encoding. The camera never warps the UI.
const fs = require("node:fs");
const { spawn } = require("node:child_process");
const { once } = require("node:events");
const { createCanvas } = require("@napi-rs/canvas");
const { Resvg } = require("@resvg/resvg-js");
const { layout, children, fonts, setSource } = require("./preview.cjs");
const root = "tests/out/",
  clips = root + "showcase/",
  v2 = root + "v2/";
const read = (file) => JSON.parse(fs.readFileSync(file));
const clamp = (v, hi = 1) => Math.max(0, Math.min(v, hi));
function ease(t, a, b) {
  const v = clamp((t - a) / (b - a));
  return v * v * v * (10 + v * (6 * v - 15));
}
const frameAt = (t, start, n) => clamp(Math.floor((t - start) * 30), n - 1);
const draft = process.argv.includes("--proof");
const phone = process.argv.includes("--phone");
const sliderCount = 6;
const samplesPerSlider = 60;
const sliderSamples = sliderCount * samplesPerSlider;
const scale = draft ? 0.5 : 1;
const width = phone ? 780 : 1920,
  height = phone ? 1520 : 1080;
const stage = createCanvas(width * scale, height * scale);
const ctx = stage.getContext("2d");
ctx.scale(scale, scale);
ctx.imageSmoothingEnabled = true;
ctx.imageSmoothingQuality = "low";
function raster(svg, w, h, ratio = 2, pad = 0) {
  const image = new Resvg(
    '<svg xmlns="http://www.w3.org/2000/svg" font-family="Inter" width="' +
      (w + pad * 2) +
      '" height="' +
      (h + pad * 2) +
      '"><g transform="translate(' +
      pad +
      " " +
      pad +
      ')">' +
      svg +
      "</g></svg>",
    {
      font: {
        fontFiles: fonts,
        loadSystemFonts: false,
        defaultFontFamily: "Inter",
      },
      fitTo: { mode: "zoom", value: ratio },
    },
  ).render();
  const canvas = createCanvas(image.width, image.height);
  // Both renderers store premultiplied RGBA.
  canvas.data().set(image.pixels);
  return { canvas, w: w + 2 * pad, h: h + 2 * pad, pad };
}
function draw(layer, x, y) {
  ctx.drawImage(layer.canvas, x - layer.pad, y - layer.pad, layer.w, layer.h);
}
function visit(node, fn) {
  fn(node);
  children(node).forEach((c) => visit(c, fn));
}
function frame(dir, name, mode, ratio) {
  setSource(dir);
  const scene = read(dir + name + ".json");
  const window = scene.children.at(-1);
  let count = 0;
  visit(window, (n) => {
    if (mode === "home") {
      if (n.name === "Move glass") n.channel = "logo";
      if (n.name === "Adjust") n.channel = "selection";
      if (n.name === "Control" && count++ === 0) n.channel = "slider";
    }
    if (
      mode === "v2" &&
      n.name === "Slider" &&
      n.class === "Frame" &&
      count++ < sliderCount
    )
      n.channel = String(count);
    if (n.channel) n.detached = true;
  });
  const node = layout(window, scene.sz[1], scene.sz[3]);
  const parts = {};
  function place(n, x, y) {
    if (n.n.channel) {
      parts[n.n.channel] = { x, y, node: n };
      return;
    }
    for (const child of n.parts)
      place(child, x + n.l + child.x, y + n.t + child.y);
  }
  place(node, 0, 0);
  const base = raster(node.svg, node.w, node.h, ratio, 3);
  const cache = {};
  function update(channel, frame, key) {
    const part = parts[channel];
    if (cache[channel]?.key === key) return;
    const area = part.node;
    const next = layout(frame, area.pw, area.ph);
    const y = part.y + (channel === "logo" ? next.y - area.y : 0);
    const x = part.x + (channel === "logo" ? next.x - area.x : area.w - next.w);
    const pad =
      channel === "logo"
        ? 3
        : channel === "selection"
          ? 8
          : channel === "slider"
            ? 30
            : 64;
    cache[channel] = {
      image: raster(next.svg, next.w, next.h, ratio, pad),
      key,
      x,
      y,
    };
  }
  function paint() {
    draw(base, 0, 0);
    for (const { image, x, y } of Object.values(cache)) draw(image, x, y);
  }
  return { paint, update, parts, w: node.w, h: node.h };
}
function backdrop(dir, name) {
  setSource(dir);
  const scene = read(dir + name + ".json");
  if (scene.children.length === 1) {
    return () => {ctx.fillStyle = "#09090b"; ctx.fillRect(0,0,width,height);};
  }
  const bg = layout(scene.children[0], scene.sz[1], scene.sz[3]);
  const layer = raster(bg.svg, bg.w, bg.h, width / bg.w);
  return function (k = 1, dark = 0) {
    ctx.drawImage(
      layer.canvas,
      width * (1 - k) * 0.5,
      height * (1 - k) * 0.5,
      width * k,
      height * k,
    );
    if (dark > 0) {
      ctx.fillStyle = "rgba(7,7,10," + dark + ")";
      ctx.fillRect(0, 0, width, height);
    }
  };
}
function sliders() {
  const dir = v2;
  const frames = read(dir + (phone ? "v2.frames" : "v2-desktop.frames"));
  if (frames.length !== sliderSamples) throw Error("Capture all six sliders before rendering");
  const view = frame(dir, phone ? "rest390" : "rest1366", "v2", phone ? 2 : 3);
  return (i) => {
    setSource(dir);
    for (let j = 0; j < sliderCount; j++) {
      const start = j * samplesPerSlider;
      const k = clamp(i - start, samplesPerSlider - 1) + start;
      view.update(j + 1, frames[k].slider, k);
    }
    return view;
  };
}
function workspace() {
  const moves = read(clips + "motion.frames"),
    controls = read(clips + "controls.frames");
  const view = frame(root, "workspace1366", "home", 3);
  return (i, j) => {
    setSource(clips);
    view.update("logo", moves[i], i);
    view.update("slider", controls[j].slider, j);
    view.update("selection", controls[j].selection, j);
    return view;
  };
}
function camera(view, z, x, y, alpha = 1, px = 960, py = 540) {
  if (alpha <= 0) return;
  ctx.save();
  ctx.globalAlpha = clamp(alpha);
  ctx.translate(px, py);
  ctx.scale(z, z);
  ctx.translate(-x, -y);
  view.paint();
  ctx.restore();
}
function opening() {
  const icon = fs
    .readFileSync(require.resolve("lucide-static/icons/wind.svg"), "utf8")
    .replace(/^[\s\S]*?<svg[^>]*>/, "")
    .replace("</svg>", "");
  const logo = raster(
    '<g transform="translate(22,20) scale(5)" fill="none" stroke="#ffffff" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round">' +
      icon +
      "</g>" +
      '<text x="163" y="118" font-weight="700" letter-spacing="-5" font-size="104" fill="#fff">WindUI</text>',
    548,
    160,
    2,
  );
  const subtitle = raster(
    '<text x="270" y="38" font-size="31" letter-spacing="1" text-anchor="middle" fill="#c8c9cf">Obsidian &#x2002; / &#x2002; V2</text>',
    540,
    62,
    2,
  );
  return (t) => {
    const out = ease(t, 1.35, 2.12),
      k = 1.06 - 0.08 * ease(t, 0, 2) + 0.23 * out;
    ctx.save();
    ctx.translate(960, 525 - 65 * out);
    ctx.scale(k, k);
    ctx.globalAlpha = ease(t, -0.2, 0.56) * (1 - out);
    draw(logo, -274, -111 + 24 * (1 - ease(t, 0, 0.68)));
    ctx.globalAlpha = ease(t, 0.2, 0.85) * (1 - out);
    draw(subtitle, -270, 46 + 14 * (1 - ease(t, 0.2, 0.88)));
    ctx.restore();
  };
}
function film() {
  const background = backdrop(root, "workspace1366");
  const intro = opening();
  const home = workspace(),
    rails = sliders();
  const look = frame(root, "appearance1366", null, 1.7);
  const mobile = frame(root, "workspace390", null, 2);
  const chat = frame(root, "chat390", null, 2);
  return (t) => {
    const enter = ease(t, 1.48, 2.65);
    const lens = ease(t, 2.95, 4.2);
    const controls = ease(t, 6.34, 7.68);
    const overview = ease(t, 10.55, 11.7);
    const switchPage = ease(t, 11.24, 11.91);
    const focus = ease(t, 11.77, 12.86);
    const retreat = ease(t, 17.86, 18.99);
    const gallery = ease(t, 18.49, 19.15);
    const end = ease(t, 21.18, 22);
    background(
      1.09 -
        0.065 * enter +
        0.11 * (lens - overview) +
        0.06 * (focus - retreat),
      0.52 - 0.37 * enter + 0.1 * gallery,
    );
    if (t < 2.13) intro(t);
    if (enter > 0 && switchPage < 1) {
      const k = frameAt(t, 3.05, 120),
        j = frameAt(t, 7.04, 120);
      const view = home(k, j);
      const z =
        1.56 -
        0.34 * (1 - enter) +
        1.28 * (lens - controls) +
        1.35 * (controls - overview);
      const follow = Math.sin((k * Math.PI) / 60) * 12;
      const x =
        421 + (105 + follow) * (lens - controls) + 105 * (controls - overview);
      const y =
        288 -
        (1 - enter) * 72 -
        134 * (lens - controls) +
        (49 - 49 * ease(t, 8.64, 9.89)) * (controls - overview);
      camera(
        view,
        z,
        x,
        y,
        enter * (1 - switchPage),
        960,
        540 - 75 * switchPage,
      );
    }
    if (switchPage > 0 && gallery < 1) {
      // Move down the six controls in order, then pull back for the gallery.
      const phase = clamp((t - 11.88) / 6.42) * sliderCount;
      const view = rails(clamp(Math.floor(phase * samplesPerSlider), sliderSamples - 1));
      const close = focus - retreat;
      const wide = ease(phase, 0.60, 1.38) - ease(phase, 1.62, 2.44);
      const sensitivity = ease(phase, 2.55, 3.48);
      const row =
        153 + 31 * ease(phase, 0.56, 1.36) + 69 * ease(phase, 1.56, 2.45) +
        122 * sensitivity + 80 * ease(phase, 3.32, 5.52);
      const z = 1.56 + close * (1.31 - 0.34 * wide + 0.12 * sensitivity);
      const x = 421 + close * (108 - 6 * wide + 8 * sensitivity);
      camera(
        view,
        z,
        x,
        288 + (row - 288) * close,
        switchPage * (1 - gallery),
        960,
        540 + 60 * (1 - switchPage) - 45 * gallery,
      );
    }
    if (gallery > 0) {
      const left = ease(t, 18.62, 19.62),
        right = ease(t, 18.76, 19.76);
      const k = 1.39 - 0.18 * left + 0.025 * ease(t, 19.66, 21.8);
      camera(look, k, 421, 288, gallery, 960, 540 + 44 * (1 - gallery));
      camera(
        mobile,
        1.02,
        187,
        288,
        left,
        104 + 120 * left,
        540 + 90 * (1 - left),
      );
      camera(
        chat,
        1.02,
        187,
        288,
        right,
        1816 - 120 * right,
        540 + 95 * (1 - right),
      );
    }
    if (end) {
      ctx.fillStyle = "rgba(6,6,8," + end + ")";
      ctx.fillRect(0, 0, width, height);
    }
  };
}
function mobileDemo() {
  const bg = backdrop(v2, "rest390"),
    change = sliders();
  return (t) => {
    bg();
    const view = change(frameAt(t, 0, sliderSamples));
    camera(view, 2, view.w / 2, view.h / 2, 1, 390, 760);
  };
}
async function main() {
  const render = phone ? mobileDemo() : film();
  if (draft) {
    for (const t of [
      1, 2.7, 4.47, 7.95, 10, 11.8, 12.84, 14.62, 15.74, 16.84, 17.8, 20.45,
    ]) {
      render(t);
      fs.writeFileSync(
        clips + "proof" + t + ".png",
        stage.toBuffer("image/png"),
      );
    }
    return;
  }
  const fps = phone ? 30 : 60,
    duration = phone ? sliderSamples / fps : 22;
  const dest = phone ? v2 + "sliders.mp4" : clips + "WindUI-Showcase.mp4";
  const encoder = spawn(
    "ffmpeg",
    [
      "-loglevel",
      "error",
      "-y",
      "-f",
      "rawvideo",
      "-pixel_format",
      "rgba",
      "-video_size",
      width + "x" + height,
      "-framerate",
      String(fps),
      "-i",
      "pipe:0",
      "-c:v",
      "libx264",
      "-threads",
      "4",
      "-preset",
      "veryfast",
      "-crf",
      "15",
      "-pix_fmt",
      "yuv420p",
      "-movflags",
      "+faststart",
      "-an",
      dest,
    ],
    { stdio: ["pipe", "ignore", "inherit"] },
  );
  const finished = once(encoder, "close");
  for (let i = 0; i < fps * duration; i++) {
    render(i / fps);
    if (!encoder.stdin.write(stage.data())) await once(encoder.stdin, "drain");
    if (i % (fps * 2) === 0) console.log("Rendered", i / fps, "s");
  }
  encoder.stdin.end();
  if ((await finished)[0] !== 0) throw Error("Video encoding failed");
}
main().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
