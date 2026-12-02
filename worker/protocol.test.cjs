function testProtocol(p) {
  let pass=0;
  const eq=(a,b)=>{if(a!==b)throw Error(JSON.stringify([a,b]));pass++;};
  const rejects=(f)=>{let bad=false;try{f()}catch{bad=true}eq(bad,true);};
  const request={version:1,id:"ridge-smoke-001",color:"cedar",camera:"street"};
  const job=p.validate(request);
  eq(job.color,"cedar");
  eq(job.resume_run_id,null);
  const continued=p.validate({...request,resume_run_id:"124567"});
  eq(p.identity(job),p.identity(continued));
  eq(p.identity(job)===p.identity(p.validate({...request,camera:"door"})),false);
  rejects(()=>p.validate({...request,id:"../escape"}));
  rejects(()=>p.validate({...request,command:"shell"}));
  rejects(()=>p.validate({...request,resume_run_id:"100;anything"}));
  rejects(()=>p.validate({...request,reference:"../outside"}));
  rejects(()=>p.validate({...request,color:["cedar"]}));
  const hashes={"model.blend":"a".repeat(64),"model.glb":"b".repeat(64)};
  const checkpoint=p.checkpoint("fixture-key",hashes);
  eq(p.canResume(checkpoint,"fixture-key",hashes),true);
  eq(p.canResume(checkpoint,"other-key",hashes),false);
  eq(p.canResume(checkpoint,"fixture-key",{...hashes,"model.glb":"c".repeat(64)}),false);
  eq(p.canResume({...checkpoint,files:{...hashes,"unknown.txt":"a".repeat(64)}},"fixture-key",hashes),false);
  eq(p.phase("blender",true),"scene");
  eq(p.phase("capture",false),"failed");
  eq(p.phase("review",true),"done");
  return {passed:pass, failed:0};
}
console.log(JSON.stringify(testProtocol(require("./protocol.cjs"))));
