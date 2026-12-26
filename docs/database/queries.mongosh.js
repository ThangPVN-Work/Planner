// READ ONLY: fixed demo clock, fictional IDs and users.
const d=db.getSiblingDB('planner_embedded_demo');
const w=ObjectId('000000000000000000000064');
const linh=ObjectId('000000000000000000000002');
print('Owner: Thang; active members: Thang, Linh, Minh, An');
printjson(d.users.find({workspace_owner:w},{displayName:1,role:1}).toArray());
printjson(d.users.find({workspace_member:w,status:'active'},{displayName:1,role:1}).toArray());
print('Linh assigned tasks: PLN-1, PLN-2');
printjson(d.tasks.find({workspaceId:w,assignee:linh},{key:1,assignee:1,creator:1}).toArray());
print('Overdue: PLN-2');
printjson(d.tasks.find({workspaceId:w,status:{$in:['todo','in_progress']},dueAt:{$lt:ISODate('2026-11-19T03:00:00Z')}},{key:1,status:1,progress:1}).toArray());
print('Task snapshot average: 68%; done 1/5');
printjson(d.tasks.aggregate([{$match:{workspaceId:w}},{$group:{_id:null,progress:{$avg:'$progress'},done:{$sum:{$cond:[{$eq:['$status','done']},1,0]}},count:{$sum:1}}}]).toArray());
print('Join-code lookup, authenticated owner/demo inspection only');
printjson(d.workspaces.findOne({joinCode:'PLN7K9M2QX',joinCodeExpiresAt:{$gt:ISODate('2026-11-19T03:00:00Z')}},{_id:1,name:1}));
print('PLN-5 complete history after checking permission on the parent task');
printjson(d.task_updates.find({taskId:ObjectId('000000000000000000000195')}).sort({taskVersion:1}).toArray());
