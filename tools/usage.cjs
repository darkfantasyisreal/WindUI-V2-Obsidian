// Ship the same example modules that run in the Studio showcase.
const fs = require("node:fs");
function moduleBody(name) {
  return fs.readFileSync("examples/" + name + ".luau", "utf8").trimEnd();
}
fs.mkdirSync("dist", { recursive: true });
fs.writeFileSync("dist/WindUI Usage.luau", [
  'local WindUI = loadstring(readfile("main.lua"))()',
  '-- Generated from examples/Showcase and examples/V2Sliders by tools/usage.cjs.',
  'local function showcaseModule()', moduleBody("Showcase"), 'end',
  'local function slidersModule()', moduleBody("V2Sliders"), 'end',
  'local w, home, _, background, sample = showcaseModule()(WindUI)',
  'slidersModule()(w)',
  'return w, home, background, sample, WindUI', ''
].join("\n"));
