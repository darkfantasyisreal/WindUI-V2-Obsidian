// The Lune adapter has no UIListLayout solver. Feed the measured field
// rectangles from a first layout pass back to the Luau popup tests.
const fs = require("node:fs");
const assert = require("node:assert/strict");
const {layout, children, setSource} = require("../tools/preview.cjs");
const dir="tests/out/web/";
setSource(dir);
const anchors={};
function measure(scene) {
 const root=JSON.parse(fs.readFileSync(dir+scene+".json","utf8"));
 function geometry(n) {
  delete n.sprite;
  for(const child of children(n)) geometry(child);
 }
 geometry(root);
 const nodes=[];
 function visit(p,x,y,parent) {
  x+=p.x; y+=p.y;
  const node={x,y,w:p.w,h:p.h,n:p.n,parent};
  nodes.push(node);
  for(const child of p.parts)visit(child,x+p.l,y+p.t,node);
 }
 visit(layout(root,0,0),0,0);
 return nodes;
}
const inside=(child,parent)=>child.x>=parent.x-.1&&child.y>=parent.y-.1&&child.x+child.w<=parent.x+parent.w+.1&&child.y+child.h<=parent.y+parent.h+.1;
const hasParent=(a,name)=>a&&(a.n.name===name||hasParent(a.parent,name));
for(const width of [320,390,606,844,1366]){
 for(const [page,menu] of [["inputs","dropdown"],["settings","themeMenu"]]){
  const key=page+width;
  const nodes=measure(key);
  const button=nodes.find(a=>a.n.name==="Dropdown"&&a.n.class==="TextButton"&&!!hasParent(a,"SettingsBody")===(page==="settings"));
  assert(button,key);
  const field=nodes.find(a=>a.n.name==="Value"&&a.parent?.parent===button.parent&&a.n.class==="Frame");
  assert(field,key+" value");
  assert(button.w>90&&button.h>=26,key+" hit area");
  assert(inside(field,button),key+" value outside button "+JSON.stringify([field.x,field.y,field.w,field.h,button.x,button.y,button.w,button.h]));
  anchors[key]=[field.x,field.y,field.w,field.h];
  if(process.argv.includes("--verify")){
   const nodes=measure(menu+width);
   const popup=nodes.find(a=>a.n.name==="Popover");
   const shell=nodes.find(a=>a.n.name==="Background");
   assert(popup&&inside(popup,shell),key+" bounds");
   assert(popup.y>=field.y+field.h||popup.y+popup.h<=field.y,key+" covers the field");
   const rows=nodes.filter(a=>a.n.class==="TextButton"&&a.parent?.n.name==="Menu");
   assert(rows.length>=2&&inside(rows[0],popup)&&inside(rows[1],popup),key+" first options");
   console.log(menu+width,"OK",Math.round(popup.x),Math.round(popup.y),popup.w,popup.h);
  }
 }
}
fs.writeFileSync(dir+"anchors.layout",JSON.stringify(anchors));
console.log("10 trigger bounds OK");
