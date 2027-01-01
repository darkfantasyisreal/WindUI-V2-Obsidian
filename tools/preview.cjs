// Approximate 2D layout of the Luau test output. Node 22+, lucide-static, @resvg/resvg-js.
const fs = require("node:fs"),
  path = require("node:path"),
  z = require("node:zlib");
const { Resvg } = require("@resvg/resvg-js");
const icons =
  path.dirname(require.resolve("lucide-static/package.json")) + "/icons/";
const motion = process.argv.includes("--motion");
const controls = process.argv.includes("--controls");
const v2Motion = process.argv.includes("--v2-motion");
let dir =
  process.env.SCENE_DIR ||
  (v2Motion || process.argv.includes("--v2")
    ? "tests/out/v2/"
    : controls
      ? "tests/out/controls/"
      : motion
        ? "tests/out/motion/"
        : process.argv.includes("--landscape")
          ? "tests/out/landscape/"
          : "tests/out/");
const textures = new Map();
const sprites = new Map();
async function prepareSprites(scene) {
  const names = new Set();
  function visit(n) {
    if (n.sprite && !sprites.has(n.sprite)) names.add(n.sprite);
    for (const c of children(n)) visit(c);
  }
  visit(scene);
  if (!names.size) return;
  const {loadImage} = require("@napi-rs/canvas");
  await Promise.all([...names].map(async name => {
    if (!/^[A-Za-z]+$/.test(name)) throw Error("Invalid sprite");
    sprites.set(name,await loadImage("dist/WindUI/" + name + ".png"));
  }));
}
// Reconstruct ImageRect and ScaleType.Slice from the actual exported properties.
function spritePng(n,w,h) {
  const image=sprites.get(n.sprite);
  if (!image) throw Error("Load sprites before rendering");
  const [x,y,sw,sh]=n.crop||[0,0,image.width,image.height];
  const {createCanvas}=require("@napi-rs/canvas");
  const out=createCanvas(n.slice?Math.max(2,Math.round(w*2)):sw,n.slice?Math.max(2,Math.round(h*2)):sh);
  const ctx=out.getContext("2d");
  if (!n.slice) ctx.drawImage(image,x,y,sw,sh,0,0,sw,sh);
  else {
    const cap = Math.min(88*n.slice*2,out.width/2,out.height/2);
    const src=[0,88,296,384],dx=[0,cap,out.width-cap,out.width],dy=[0,cap,out.height-cap,out.height];
    for (let j=0;j<3;j++) for (let i=0;i<3;i++) {
      ctx.drawImage(image,src[i],src[j],src[i+1]-src[i],src[j+1]-src[j],
        dx[i],dy[j],dx[i+1]-dx[i],dy[j+1]-dy[j]);
    }
  }
  return out.toBuffer("image/png").toString("base64");
}
function png([id, w, h]) {
  if (textures.has(id)) return textures.get(id);
  const raw = fs.readFileSync(dir + "tex" + id + ".rgba");
  const be = (x) => {
    let b = Buffer.alloc(4);
    b.writeUInt32BE(x);
    return b;
  };
  function chunk(k, b) {
    const data = Buffer.concat([Buffer.from(k), b]);
    return Buffer.concat([be(b.length), data, be(z.crc32(data))]);
  }
  const lines = Array.from({ length: h }, (_, i) =>
    Buffer.concat([Buffer.from([0]), raw.subarray(i * w * 4, (i + 1) * w * 4)]),
  );
  const data = Buffer.concat([
    Buffer.from("89504e470d0a1a0a", "hex"),
    chunk("IHDR", Buffer.concat([be(w), be(h), Buffer.from([8, 6, 0, 0, 0])])),
    chunk("IDAT", z.deflateSync(Buffer.concat(lines))),
    chunk("IEND", Buffer.alloc(0)),
  ]).toString("base64");
  textures.set(id, data);
  return data;
}
const fonts = ["400Regular", "500Medium", "700Bold"].map((id) =>
  require.resolve("@expo-google-fonts/inter/" + id + "/Inter_" + id + ".ttf"),
);
let serial = 0;
const esc = (x) =>
  String(x)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");
const measure = (s, t) =>
  [...s].reduce(
    (a, c) =>
      a +
      t *
        (" .,ilI|!:'".includes(c)
          ? 0.26
          : "MwW@".includes(c)
            ? 0.86
            : /[A-Z0-9]/.test(c)
              ? 0.64
              : 0.55),
    0,
  );
const children = (n) => Object.values(n?.children ?? {});
const get = (n, k) => children(n).find((c) => c.class === k);
function paint(base, g) {
  if (!g || !base || !(g.colors || g.fade)) return ["", base];
  const id = "g" + ++serial,
    angle = (g.angle * Math.PI) / 180,
    dx = Math.cos(angle) * 0.5,
    dy = Math.sin(angle) * 0.5;
  const stops = (g.fade || g.colors).map(([v, a], i) => {
    const tint = g.colors?.[i]?.[1] || "#ffffff";
    const rgb = [1, 3, 5].map((j) =>
      Math.round(
        (parseInt(base.slice(j, j + 2), 16) *
          parseInt(tint.slice(j, j + 2), 16)) /
          255,
      ),
    );
    return (
      '<stop offset="' +
      v +
      '" stop-color="rgb(' +
      rgb +
      ')" stop-opacity="' +
      (g.fade ? 1 - a : 1) +
      '"/>'
    );
  });
  return [
    '<linearGradient id="' +
      id +
      '" x1="' +
      (0.5 - dx) +
      '" y1="' +
      (0.5 - dy) +
      '" x2="' +
      (0.5 + dx) +
      '" y2="' +
      (0.5 + dy) +
      '">' +
      stops.join("") +
      "</linearGradient>",
    "url(#" + id + ")",
  ];
}
// AutomaticSize and theme tinting are approximated. All lens colors come from the Luau renderer.
function layout(n, pw, ph) {
  const list = get(n, "UIListLayout"),
    pad = get(n, "UIPadding"),
    corner = get(n, "UICorner");
  const l = pad?.left || 0,
    t = pad?.top || 0,
    right = pad?.right ?? 0,
    btm = pad?.bottom ?? 0;
  const [a, b, c, d] = n.sz;
  const txt = String(n.text || n.placeholder || "").replace(/<[^>]+>/g, "");
  let w = Math.max(0, a * pw + b),
    h = Math.max(0, c * ph + d);
  if (n.name === "Bar") {
    const scale = get(n, "UIScale")?.scale ?? 1;
    w *= scale;
    h *= scale;
  }
  const panels = children(n)
    .filter((k) => k.sz)
    .sort((a, b) => a.order - b.order);
  if (n.autoX && !w) {
    const widths = panels.map(
      (k) =>
        k.sz[1] || (k.autoX ? layout(k, 0, h).w : measure(k.text || "", k.ts)),
    );
    w =
      l +
      right +
      Math.max(
        measure(txt, n.ts),
        list?.horizontal
          ? widths.reduce((a, b) => a + b, 0) +
              Math.max(0, panels.length - 1) * list.pad
          : Math.max(0, ...widths),
      );
  }
  const inner = Math.max(0, w - l - right),
    lines = [];
  if (txt) {
    for (let line of txt.split("\n")) {
      while (n.wrap && line.length > 1 && measure(line, n.ts) > inner) {
        let end = 1;
        while (
          end < line.length &&
          measure(line.slice(0, end + 1), n.ts) <= inner
        )
          end++;
        const breakAt = line.lastIndexOf(" ", end);
        if (breakAt > 0) end = breakAt;
        lines.push(line.slice(0, end));
        line = line.slice(end).trimStart();
      }
      if (measure(line, n.ts) > inner + 1) {
        while (line.length && measure(line + "…", n.ts) > inner)
          line = line.slice(0, -1);
        line += "…";
      }
      lines.push(line);
    }
    if (n.auto) h = Math.max(h, lines.length * n.ts * 1.3 + t + btm);
  }
  const parts = panels.map((k) => layout(k, inner, Math.max(0, h - t - btm)));
  if (list) {
    let total =
      parts.reduce((sum, p) => sum + (list.horizontal ? p.w : p.h), 0) +
      Math.max(0, parts.length - 1) * list.pad;
    if (n.auto)
      h = Math.max(
        h,
        t +
          btm +
          (list.horizontal ? Math.max(0, ...parts.map((p) => p.h)) : total),
      );
    const x0 = (len) =>
      list.center ? (inner - len) / 2 : list.endAlign ? inner - len : 0;
    let pos = list.horizontal ? x0(total) : 0;
    for (const p of parts) {
      p.x = list.horizontal ? pos : x0(p.w);
      p.y = list.horizontal ? (list.middle ? (h - t - btm - p.h) / 2 : 0) : pos;
      pos += (list.horizontal ? p.w : p.h) + list.pad;
    }
  } else if (n.auto) {
    h = Math.max(h, t + btm + Math.max(0, ...parts.map((p) => p.y + p.h)));
  }
  const x = n.pos[0] * pw + n.pos[1] - n.a[0] * w,
    y = n.pos[2] * ph + n.pos[3] - n.a[1] * h;
  let svg = "",
    edge = "";
  const bitmap =
    n.tex && ["OpticalSurface", "Satin", "Desktop", "Fold"].includes(n.name);
  const shape = n.tex && !bitmap;
  const radius = Math.min(
    w / 2,
    h / 2,
    corner
      ? (corner.radius || 0) + (corner.radiusScale || 0) * Math.min(w, h)
      : shape
        ? Math.min(n.tex[1], n.tex[2]) / 6
        : 0,
  );
  let rect =
    '<rect width="' + w + '" height="' + h + '" rx="' + radius + '" ';
  if (corner?.corners) {
    const [a,b,c,d] = corner.corners.map(r => Math.min(r, w/2, h/2));
    const turn = (r,x,y) => r ? `A${r} ${r} 0 0 1 ${x} ${y}` : `L${x} ${y}`;
    rect = `<path d="M${a} 0H${w-b}${turn(b,w,b)}V${h-c}${turn(c,w-c,h)}H${d}${turn(d,0,h-d)}V${a}${turn(a,a,0)}Z" `;
  }
  const clip = "c" + ++serial;
  const clipped = (content) =>
    '<clipPath id="' +
    clip +
    '">' +
    rect +
    '/></clipPath><g clip-path="url(#' +
    clip +
    ')">' +
    content +
    "</g>";
  const base = shape ? n.color : n.bg,
    alpha = shape ? n.imageAlpha : n.alpha;
  if (
    base &&
    alpha < 1 &&
    (!shape ||
      fs.readFileSync(dir + "tex" + n.tex[0] + ".rgba")[
        (Math.floor(n.tex[2] / 2) * n.tex[1] + Math.floor(n.tex[1] / 2)) * 4 + 3
      ])
  ) {
    const [def, fill] = paint(base, get(n, "UIGradient"));
    svg += def + rect + 'fill="' + fill + '" opacity="' + (1 - alpha) + '"/>';
  }
  for (const stroke of children(n).filter(
    (c) => c.class === "UIStroke" && c.opacity < 1,
  )) {
    const [def, color] = paint(stroke.color, get(stroke, "UIGradient"));
    edge +=
      def +
      rect +
      'fill="none" stroke="' +
      color +
      '" opacity="' +
      (1 - stroke.opacity) +
      '"/>';
  }
  if (bitmap || (n.sprite && n.imageAlpha < 1)) {
    const img =
      '<image opacity="' +
      (1 - n.imageAlpha) +
      '" width="' +
      w +
      '" height="' +
      h +
      '" preserveAspectRatio="none" href="data:image/png;base64,' +
      (n.sprite?spritePng(n,w,h):png(n.tex)) +
      '"/>';
    svg += radius || corner?.corners ? clipped(img) : img;
  }
  if (n.name === "Cartouche" && n.color) {
    const flip =
      n.angle === 180 ? ' transform="translate(0 ' + h + ') scale(1 -1)"' : "";
    svg +=
      '<path d="M0 0 Q8 0 ' +
      w / 2 +
      " " +
      h +
      " Q" +
      (w - 8) +
      " 0 " +
      w +
      ' 0Z" fill="' +
      n.color +
      '"' +
      flip +
      "/>";
  }
  const icon = n.name.replace(/^lucide:/, "");
  if (
    n.class === "ImageLabel" &&
    /^[a-z0-9-]+$/.test(icon) &&
    fs.existsSync(icons + icon + ".svg")
  ) {
    const lines = fs
      .readFileSync(icons + icon + ".svg", "utf8")
      .replace(/^[\s\S]*?<svg[^>]*>/, "")
      .replace("</svg>", "");
    svg +=
      '<g transform="' + (n.angle ? 'rotate(' + n.angle + ' ' + w/2 + ' ' + h/2 + ') ' : '') + 'scale(' +
      w / 24 +
      ')" fill="none" stroke="' +
      n.color +
      '" opacity="' +
      (1 - n.imageAlpha) +
      '" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.85">' +
      lines +
      "</g>";
  }
  if (txt) {
    const align =
      n.align === "Center" ? "middle" : n.align === "Right" ? "end" : "start";
    const tx =
      align === "middle" ? l + inner / 2 : align === "end" ? w - right : l;
    lines.forEach((line, i) => {
      svg +=
        '<text x="' +
        tx +
        '" y="' +
        ((h + t - btm) / 2 +
          n.ts * (0.36 + (i - (lines.length - 1) / 2) * 1.27)) +
        '" font-size="' +
        n.ts +
        '" font-weight="' +
        (n.bold ? 700 : n.medium ? 500 : 400) +
        '" text-anchor="' +
        align +
        '" fill="' +
        (n.text ? n.color : "#b9b9c0") +
        '">' +
        esc(line) +
        "</text>";
    });
  }
  const body =
    '<g transform="translate(' +
    l +
    " " +
    t +
    ')">' +
    parts
      .sort((a, b) => a.z - b.z)
      .map(
        (p) =>
          '<g opacity="' + (["Darkening","Dismiss"].includes(p.n.name) ? 1 : 1-(n.contentFade || 0)) +
          '" transform="translate(' + p.x + " " + p.y + ')">' + p.svg + "</g>",
      )
      .join("") +
    "</g>";
  svg += (n.clip || n.class === "CanvasGroup" ? clipped(body) : body) + edge;
  return {
    h,
    w,
    x,
    y,
    z: n.z,
    svg: n.detached ? "" : svg,
    n,
    parts,
    l,
    t,
    pw,
    ph,
  };
}
function render(root) {
  const v = layout(root, 0, 0);
  const svg =
    '<svg xmlns="http://www.w3.org/2000/svg" font-family="Inter" width="' +
    v.w +
    '" height="' +
    v.h +
    '">' +
    v.svg +
    "</svg>";
  const res = new Resvg(svg, {
    font: {
      fontFiles: fonts,
      loadSystemFonts: false,
      defaultFontFamily: "Inter",
    },
    fitTo: { mode: "zoom", value: Number(process.env.PREVIEW_SCALE || 2) },
  });
  return res.render().asPng();
}
if (require.main !== module) {
  function setSource(folder) {
    if (dir !== folder) textures.clear();
    dir = folder;
  }
  module.exports = { layout, render, fonts, children, setSource, prepareSprites };
} else if (v2Motion) {
  const scene = JSON.parse(fs.readFileSync(dir + "rest390.json"));
  const frames = JSON.parse(fs.readFileSync(dir + "v2.frames"));
  const sliders = [];
  function collect(n) {
    if (n.name === "Slider" && n.class === "Frame") sliders.push(n);
    children(n).forEach(collect);
  }
  collect(scene);
  if (sliders.length !== 6) throw Error("Expected six V2 sample controls");
  for (const [i, frame] of frames.entries()) {
    Object.assign(sliders[frame.index - 1], frame.slider);
    fs.writeFileSync(
      dir + "frame" + String(i).padStart(3, "0") + ".png",
      render(scene),
    );
  }
} else if (motion || controls) {
  // Substitute each recorded native tile subtree. No image warping or simulated refraction.
  const scene = JSON.parse(fs.readFileSync(dir + "workspace390.json"));
  const frames = JSON.parse(
    fs.readFileSync(dir + (controls ? "controls.frames" : "motion.frames")),
  );
  function find(n, name) {
    return n.name === name
      ? n
      : children(n)
          .map((c) => find(c, name))
          .find(Boolean);
  }
  const tile = find(scene, "Move glass");
  const area = find(scene, "Adjust");
  const slot = find(scene, "Control");
  for (const [i, frame] of frames.entries()) {
    if (controls) {
      Object.assign(area, frame.selection);
      Object.assign(slot, frame.slider);
    } else {
      Object.assign(tile, frame);
    }
    fs.writeFileSync(
      dir + "frame" + String(i).padStart(3, "0") + ".png",
      render(scene),
    );
  }
} else {
  async function renderFolder() {
  for (const name of fs.readdirSync(dir).filter((n) => n.endsWith(".json"))) {
    if (
      process.env.SCENE_FILTER &&
      !new RegExp(process.env.SCENE_FILTER).test(name)
    )
      continue;
    const root = JSON.parse(fs.readFileSync(dir + name));
    await prepareSprites(root);
    if (process.argv.includes("--assets")) {
      const savePhoto = n => {
        if ((n.name === "Desktop" || n.name === "Satin") && n.tex) {
          fs.mkdirSync("dist/WindUI", { recursive: true });
          fs.writeFileSync("dist/WindUI/" + n.name + ".png", Buffer.from(png(n.tex), "base64"));
        }
        for (const child of children(n)) savePhoto(child);
      };
      savePhoto(root);
    } else if (root.class === "ScreenGui")
      fs.writeFileSync(dir + name.replace(".json", ".png"), render(root));
  }
  }
  renderFolder().catch(error=>{console.error(error);process.exitCode=1;});
}
