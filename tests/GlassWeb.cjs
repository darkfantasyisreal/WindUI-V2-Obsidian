// Exercise the offline page's own canvas drawing and event handlers in Node.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const {createCanvas,loadImage} = require("@napi-rs/canvas");
const {createHash} = require("node:crypto");

async function test() {
  const html = fs.readFileSync("dist/WindUI-Glass.html","utf8");
  const code = html.split("<script>")[1].split("</script>")[0];
  const assets = JSON.parse(code.match(/const assets=(.*);/)[1]);
  const decoded = {};
  for(const [name,url] of Object.entries(assets)){
    const bytes = Buffer.from(url.split(",")[1],"base64");
    assert(bytes.equals(fs.readFileSync("dist/WindUI/"+name+".png")),name);
    decoded[name] = await loadImage(bytes);
  }
  const node = () => ({style:{}, setAttribute(k,v){this[k]=String(v)}});
  const buttons = Array.from(html.matchAll(/<button>(\w+)<\/button>/g), m=>({...node(), textContent:m[1]}));
  assert.deepEqual(buttons.map(b=>b.textContent),["Normal","Reflection","Oil","Morph"]);
  const canvas = createCanvas(4,4);
  const stage = {...node(),getBoundingClientRect:()=>({left:0,width:600}),
    setPointerCapture(id){this.pointer=id}, hasPointerCapture(id){return id===this.pointer}};
  const nodes = {"#stage":stage,canvas,svg:node(),"#size":node()};
  const document = {querySelector:k=>nodes[k],querySelectorAll:()=>buttons};
  // Preload the embedded PNGs so no network or DOM image decoder is required.
  vm.runInNewContext(code.replace('choose(buttons[1]);','Object.assign(images,decoded);choose(buttons[1]);'),{document,decoded});
  const unique = new Set();
  const stills = createCanvas(576,116*4);
  for(let wide=0;wide<2;wide++){
    if(wide) nodes["#size"].onclick();
    for(const [index,b] of buttons.entries()){
      b.onclick();
      assert.equal(b["aria-pressed"],"true");
      assert.equal(canvas.width,wide?1050:1728);
      const sheet=decoded["Glass"+b.textContent+(wide?"Wide":"")];
      assert.equal(sheet.width,1008);
      assert.equal(sheet.height,1008);
      for(const position of [0,50,100]){
        const e={clientX:position*6,pointerId:2};
        if(position===0) stage.onpointerdown(e);
        else stage.onpointermove(e);
        assert.equal(stage["aria-valuenow"],String(position));
        const pixels=canvas.data();
        assert.equal(pixels[3],255);
        unique.add(createHash("sha256").update(pixels).digest("hex"));
        if(!wide && position===50) stills.getContext("2d").drawImage(canvas,0,index*116,576,116);
      }
      for(const [key,value] of [["Home","0"],["ArrowRight","3"],["ArrowLeft","0"],["End","100"]]){
        stage.onkeydown({key,preventDefault(){}});
        assert.equal(stage["aria-valuenow"],value);
      }
    }
  }
  assert.equal(unique.size,24);
  fs.mkdirSync("tests/out",{recursive:true});
  fs.writeFileSync("tests/out/web-materials.png",stills.toBuffer("image/png"));
  console.log("Glass page OK", Object.keys(assets).length, "embedded PNGs match, 24 distinct states, keyboard and pointer");
}
test().catch(e=>{console.error(e.message,e.stack.split("\n").filter(s=>s.length<180).slice(-5));process.exitCode=1});
