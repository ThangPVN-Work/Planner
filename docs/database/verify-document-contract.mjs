// Verifies Planner samples against the actual DisNote core validator, without modifying it.
// Usage: node verify-document-contract.mjs [path/to/installed/core/index.js]
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath,pathToFileURL} from 'node:url';
import assert from 'node:assert/strict';
const dir=path.dirname(fileURLToPath(import.meta.url));
const target=process.argv[2] ? pathToFileURL(path.resolve(process.argv[2])).href : '@disnote/core';
const {validateDocument,createDefaultRegistry}=await import(target);
const data=JSON.parse(fs.readFileSync(path.join(dir,'sample-data.ejson'),'utf8'));
const registry=createDefaultRegistry();
const documents=[...data.tasks.map(t=>({location:`${t.key}.description`,task:t,document:t.description})),...data.task_updates.filter(u=>u.snapshot).map(u=>({location:`update-${u._id.$oid}.snapshot.description`,task:data.tasks.find(t=>t._id.$oid===u.taskId.$oid),document:u.snapshot.description}))];
let assetRefs=0,mentions=0;
function walk(blocks,task,seen=new Set()) {
 for(const b of blocks) {
  assert(!seen.has(b.id),'Duplicate block id');seen.add(b.id);
  if(b.type==='image') {
   assert.equal(typeof b.props.assetId,'string');
   const asset=data.assets.find(a=>a._id.$oid===b.props.assetId);
   assert(asset,'Unknown image asset');assert.equal(asset.taskId.$oid,task._id.$oid);
   assetRefs++;
  }
  for(const inline of b.content??[]) if(inline.type==='mention' && inline.entityType==='user') {
   const user=data.users.find(u=>u._id.$oid===inline.entityId);
   assert(user,'Unknown mention user');
   assert(user.workspace_member.some(w=>w.$oid===task.workspaceId.$oid),'Mention crosses workspace');mentions++;
  }
  walk(b.children??[],task,seen);
 }
}
for(const {location,task,document} of documents) {
 assert(!Object.hasOwn(task,'attachments'),'Task must not duplicate attachment refs');
 const result=validateDocument(document,{registry});
 assert(result.ok,`${location}: ${JSON.stringify(result.issues)}`);
 assert.deepEqual(JSON.parse(JSON.stringify(document)),document,'JSON round-trip changed canonical content');
 walk(document.blocks,task);
}
function imageIds(blocks) {
 return blocks.flatMap(b=>[...(b.type==='image' ? [b.props.assetId] : []),...imageIds(b.children??[])]);
}
for(const u of data.task_updates) {
 assert(!Object.hasOwn(u,'creator') && !Object.hasOwn(u,'kind'));
 assert(!Object.hasOwn(u,'githubRepositoryId') && !Object.hasOwn(u,'github'));
 if(u.snapshot) assert(!Object.hasOwn(u.snapshot,'attachments'));
 for(const evidence of u.evidence??[]) {
  if(evidence.type==='image') assert(imageIds(u.snapshot?.description.blocks??[]).includes(evidence.assetId.$oid),'Image evidence must reference submitted description');
  if(evidence.type!=='pull_request') assert(!Object.hasOwn(evidence,'github'));
 }
}
const original=documents[0].document;
const future=structuredClone(original);future.schemaVersion=999;
const badImage=structuredClone(data.tasks.find(t=>t.key==='PLN-5').description);
badImage.blocks.find(b=>b.type==='image').props.assetId='';
const invalid=[JSON.stringify(original),{...original,blocks:undefined},future,badImage];
for(const value of invalid) assert.equal(validateDocument(value,{registry}).ok,false,'Invalid document accepted');
const report={status:'passed',validator:'DisNote core validateDocument + createDefaultRegistry',verifiedAgainst:'Installed local core build; public documentation URL could not be fetched',documentsChecked:documents.length,invalidCasesRejected:invalid.length,canonicalJsonRoundTrips:documents.length,imageAssetRefsChecked:assetRefs,userMentionsChecked:mentions,flutterUI:'not run',mongoDatabase:'not run'};
fs.writeFileSync(path.join(dir,'document-contract-report.json'),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report,null,2));
