// Run after setup, from this folder. Standalone MongoDB. Never drops data.
const fs = require('fs');
const target=db.getSiblingDB('planner_embedded_demo');
const data=EJSON.parse(fs.readFileSync('sample-data.ejson','utf8'),{relaxed:false});
for(const name of Object.keys(data)) {
 if(!target.getCollectionInfos({name}).length) throw new Error('Missing collection: '+name);
 if(target.getCollection(name).countDocuments({})!==0) throw new Error('Nonempty collection: '+name);
}
// Standalone writes can leave a partial demo if a later collection fails.
// Keep the preflight above so retries refuse to overwrite existing documents.
for (const [name, docs] of Object.entries(data)) {
  if (docs.length) target.getCollection(name).insertMany(docs, {ordered: true});
}
print('Embedded demo seed complete.');
