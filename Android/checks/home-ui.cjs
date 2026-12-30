const fs=require('node:fs'),assert=require('node:assert/strict');
const page=fs.readFileSync("home/src/main/assets/index.html","utf8");
const code=page.slice(page.lastIndexOf("<script>")+8,page.lastIndexOf("</script>"));
const create=new Function("Device","document","window","setInterval","clearTimeout","setTimeout","scrollTo","confirm",
  code+";return {university,commitPlan,today,settings,schedules,go,start,get:()=>draft};");
const names=["Instagram","Facebook","WhatsApp"];
const ids=["com.instagram.android","com.facebook.katana","com.whatsapp"];
const state={apps:ids.map((id,i)=>({id,name:names[i]})),plans:[],log:[],settings:{study:ids}};
const saved=[], elements={};
let approve=false;
const noop=()=>{};
const app=create({call(k,v){if(k==='save')saved.push(JSON.parse(v));return JSON.stringify(state)}},
  {getElementById:id=>(elements[id]??={})},{},noop,noop,noop,noop,msg=>{
    assert.match(msg,/08:00 – 16:00/);
    assert.ok(names.every(n=>msg.includes(n)));
    return approve;
  });
app.university();
app.commitPlan();
assert.equal(saved.length,0);
approve=true;
app.commitPlan();
assert.equal(saved.length,1);
const x=saved[0];
assert.deepEqual([x.days,x.from,x.to,x.strict,x.apps],[31,480,960,true,ids]);
state.active={...x,id:"test",actualEnd:Date.now()+7200000};
state.plans=[state.active];app.go(0);
for(const screen of [app.today(),app.settings(),app.schedules()]){
  assert.doesNotMatch(screen,/stopAll\(|finish\(|extend\(|switchPlan\(|del\(/);
}
state.active.strict=false;app.go(0);
assert.match(app.today(),/End session/);
console.log("PASS university preset, confirmation, strict controls and normal mode");

for(const screen of [app.today(),app.settings()]){
  assert.match(screen,/Open my apps/);
  assert.match(screen,/Choose default home app/);
  assert.match(screen,/only in this launcher/);
}
assert.doesNotMatch(page,/accessibility|send\('access'\)|d\.ready/i);
console.log("PASS Home setup and launch paths");
