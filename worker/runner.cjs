const fs=require("node:fs");
const cp=require("node:child_process");
const crypto=require("node:crypto");
const path=require("node:path");
const spec=require("./protocol.cjs");
const root=path.resolve(__dirname,"..");
process.chdir(root);
const out=path.join(root,"out");
const logs=path.join(out,"logs");
fs.mkdirSync(logs,{recursive:true});
const read=p=>JSON.parse(fs.readFileSync(p,"utf8").replace(/^\uFEFF/,""));
const sha=b=>crypto.createHash("sha256").update(b).digest("hex");
function write(p,data) {
  fs.writeFileSync(p+".tmp",JSON.stringify(data,null,2)+"\n");
  fs.renameSync(p+".tmp",p);
}
function hashOutputs(folder) {
  return Object.fromEntries(spec.outputs.map(name=>{
    const file=path.join(folder,name), stat=fs.lstatSync(file);
    if(!stat.isFile()||stat.size<64||stat.size>8*1024*1024) throw Error("Invalid output "+name);
    return [name,sha(fs.readFileSync(file))];
  }));
}
function run(stage,cmd,args,needle,timeout) {
  const result=cp.spawnSync(cmd,args,{encoding:"utf8",timeout,maxBuffer:3*1024*1024});
  const log=(result.stdout??"")+"\n"+(result.stderr??"")+(result.error?"\n"+result.error.message:"");
  fs.writeFileSync(path.join(logs,stage+".log"),log.slice(-350000));
  console.log(log.slice(-8500));
  if(result.status!==0 || !log.includes(needle) || /SCRIPT ERROR|Parse Error|Shader compilation failed|(?:^|\n)ERROR:/m.test(log)) throw Error(stage+" failed");
}
const action=process.argv[2];
let stage="admission",job,fingerprint;
function status(status,details={}) {
  write(path.join(out,"status.json"),{job:job?.id??null,commit:process.env.GITHUB_SHA??null,fingerprint:fingerprint??null,
    stage,status,at:new Date().toISOString(),...details});
}
try {
  job=spec.validate(read("requests/current.json"));
  const trusted=["blender/build_model.py","godot/project.godot","godot/author.gd","godot/capture.gd","godot/smoke.gd","worker/protocol.cjs","worker/runner.cjs","worker/install.sh"];
  fingerprint=sha(JSON.stringify([spec.identity(job), ...trusted.map(p=>[p,sha(fs.readFileSync(p))])]));
  if(action==="prepare"){
    const githubOutput=process.env.GITHUB_OUTPUT;
    if(githubOutput) fs.appendFileSync(githubOutput,"id="+job.id+"\nresume="+(job.resume_run_id??"")+"\n");
    status("accepted");
  } else if(action==="blender"){
    stage="blender"; status("running");
    const checkpoint=path.join(out,"checkpoint");
    fs.mkdirSync(checkpoint,{recursive:true});
    let resumed=false;
    if(job.resume_run_id!==null){
      const prev=path.join(root,".resume");
      const receipt=read(path.join(prev,"checkpoint.json"));
      const hashes=hashOutputs(prev);
      if(!spec.canResume(receipt,fingerprint,hashes)) throw Error("Checkpoint validation failed");
      for(const name of spec.outputs) fs.copyFileSync(path.join(prev,name),path.join(checkpoint,name));
      resumed=true;
      fs.writeFileSync(path.join(logs,"blender.log"),"BLENDER_REUSED from run "+job.resume_run_id+"\n");
      console.log("BLENDER_REUSED from run "+job.resume_run_id);
    } else {
      run(stage,process.env.BLENDER,["-b","-t","2","--factory-startup","--python-use-system-env","--python-exit-code","3",
        "--python","blender/build_model.py","--",checkpoint,job.color],"BLENDER_PASS",130000);
    }
    write(path.join(checkpoint,"checkpoint.json"),spec.checkpoint(fingerprint,hashOutputs(checkpoint)));
    status("checkpoint", {resumed});
  } else if(action==="finish"){
    const prior=read(path.join(out,"status.json"));
    const begin=(name)=>{stage=name;status("running",{resumed:prior.resumed});};
    const godot=process.env.GODOT;
    const g=path.join(root,"godot");
    const generated=path.join(g,"generated");
    fs.mkdirSync(generated,{recursive:true});
    fs.copyFileSync(path.join(out,"checkpoint","model.glb"),path.join(generated,"model.glb"));
    begin("scene");
    run("import",godot,["--headless","--editor","--path",g,"--import"],"Godot Engine",90000);
    run("author",godot,["--headless","--path",g,"--script","res://author.gd","--",job.camera],"SCENE_PASS",50000);
    fs.copyFileSync(path.join(generated,"workshop.tscn"),path.join(out,"workshop.tscn"));
    begin("smoke");
    run("smoke",godot,["--headless","--path",g,"--quit-after","600","--script","res://smoke.gd"],"SMOKE_PASS",45000);
    begin("capture");
    run("capture","xvfb-run",["-a","-s","-screen 0 800x450x24",godot,"--path",g,
      "--rendering-method","forward_plus","--rendering-driver","vulkan","--audio-driver","Dummy",
      "--resolution","800x450","res://generated/workshop.tscn","--","--capture="+path.join(out,"game.png")],
      "CAPTURE_PASS method=forward_plus driver=vulkan",160000);
    begin("review");
    run("review","/usr/bin/python3",["worker/visual.py",out,job.reference??""],"VISUAL_PASS",20000);
    stage=spec.phase(stage,true);
    status("ok",{resumed:prior.resumed,reference:job.reference});
    if(process.env.GITHUB_STEP_SUMMARY)fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
      "## "+job.id+"\n- Rendering: Forward+ Vulkan\n- Checkpoint reused: "+prior.resumed+"\n- Job status: ok\n");
  } else throw Error("Unexpected action");
} catch(e) {
  status("failed",{error:e.message});
  console.error(e.message);process.exitCode=1;
}

