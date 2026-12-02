function protocol() {
  const idPattern = /^[a-z0-9][a-z0-9-]{2,39}$/;
  const shaPattern = /^[a-f0-9]{64}$/;
  const colors = new Set(["sandstone","cedar","brick"]);
  const cameras = new Set(["street","door"]);
  const outputs = ["model.blend","model.glb"];
  const own = (object,k) => Object.prototype.hasOwnProperty.call(object,k);
  function validate(raw) {
    if (!raw || typeof raw !== "object" || Array.isArray(raw)) throw Error("Request must be an object");
    const allowed = new Set(["version","id","color","camera","reference","resume_run_id"]);
    for (const key of Object.keys(raw)) if (!allowed.has(key)) throw Error("Unknown key: " + key);
    if (raw.version !== 1 || typeof raw.id !== "string" || !idPattern.test(raw.id)) throw Error("Invalid version/id");
    if (!colors.has(raw.color) || !cameras.has(raw.camera)) throw Error("Invalid color/camera");
    if (own(raw,"reference") && (typeof raw.reference !== "string" || !idPattern.test(raw.reference))) throw Error("Invalid reference");
    if (own(raw,"resume_run_id") && (typeof raw.resume_run_id !== "string" || !/^[1-9][0-9]{0,17}$/.test(raw.resume_run_id))) throw Error("Invalid resume_run_id");
    return {version:1,id:raw.id,color:raw.color,camera:raw.camera,
      reference:raw.reference??null,resume_run_id:raw.resume_run_id??null};
  }
  function identity(job) {
    return JSON.stringify({version:job.version,id:job.id,color:job.color,camera:job.camera,reference:job.reference});
  }
  function checkpoint(fingerprint, hashes) {
    return {version:1,stage:"blender",fingerprint,files:Object.fromEntries(outputs.map(k=>[k,hashes[k]]))};
  }
  function canResume(state, fingerprint, hashes) {
    if (!state || state.version !== 1 || state.stage !== "blender" || state.fingerprint !== fingerprint
      || !state.files || typeof state.files !== "object" || Object.keys(state.files).length !== outputs.length) return false;
    return outputs.every(k=>own(state.files,k) && typeof state.files[k]==="string"
      && shaPattern.test(state.files[k]) && state.files[k]===hashes[k]);
  }
  function phase(stage, ok) {
    const order=["admission","blender","scene","smoke","capture","review"];
    const index=order.indexOf(stage);
    if (index===-1 || typeof ok !== "boolean") throw Error("Invalid transition");
    return ok ? order[index+1]??"done" : "failed";
  }
  return {validate,identity,checkpoint,canResume,phase,outputs};
}
module.exports=protocol();

