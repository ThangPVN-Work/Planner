// DEV only. Creates fresh collections; refuses an existing namespace.
const fs = require('fs');
const target = db.getSiblingDB('planner_embedded_demo');
const validators = JSON.parse(fs.readFileSync('collection-validators.json','utf8'));
const indexes = JSON.parse(fs.readFileSync('indexes.json','utf8'));
for(const name of Object.keys(validators)) if(target.getCollectionInfos({name}).length) throw new Error('Collection already exists: '+name);
for(const [name,rule] of Object.entries(validators)) {
 target.createCollection(name,{validator:{$jsonSchema:rule},validationLevel:'strict',validationAction:'error'});
 for(const i of indexes[name]) target.getCollection(name).createIndex(i.key,i.options);
}
print('Created 8 collections in planner_embedded_demo.');
