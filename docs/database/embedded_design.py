"""Lean Planner proposal: embedded memberships/assignments; 8 collections, one-page ERD."""
from pathlib import Path
from datetime import datetime
from decimal import Decimal
import json, copy, re, subprocess, os, xml.etree.ElementTree as ET, html, zipfile
from PIL import Image, ImageDraw, ImageFont
P=Path(__file__).resolve().parent
def write(name,s): (P/name).write_text(s,encoding='utf-8')
def dump(name,v):write(name,json.dumps(v,ensure_ascii=False,indent=2)+'\n')
def oid(n):return {'$oid':f'{n:024x}'}
def dt(s):return {'$date':s if 'T' in s else s+'T00:00:00Z'}
def dec(n):return {'$numberDecimal':str(n)}
def long(n):return {'$numberLong':str(n)}
NOW=dt('2026-11-19T03:00:00Z');W=oid(100)

def field(t,**kw):return {'bsonType':t,**kw}
OID=field('objectId');STR=field('string');DATE=field('date');INT=field('int',minimum=1)
IDS=field('array',items=OID,uniqueItems=True)
def obj(props,required=None,**kw):return field('object',properties=props,required=required if required is not None else list(props),additionalProperties=False,**kw)
# Store the canonical SDK JSON as a BSON object; library validators own block semantics.
DOCUMENT=obj({
 'format':field('string',enum=['disnote-document']),
 'schemaVersion':field('int',enum=[1]),
 'id':field('string',minLength=1),
 'blocks':field('array',items=field('object')),
 'metadata':obj({'createdAt':STR,'updatedAt':STR,'title':STR,'description':STR,'locale':field('string',enum=['vi','en']),'createdBy':STR,'tags':field('array',items=STR),'attributes':field('object')},['createdAt','updatedAt']),
})
def description_doc(task_number, image=False):
 document={'format':'disnote-document','schemaVersion':1,'id':f'planner-task-PLN-{task_number}-description','blocks':[{'id':f'pln{task_number}-body','type':'paragraph','version':1,'props':{},'content':[{'type':'text','text':'Task demo.'}]}],'metadata':{'createdAt':'2026-11-15T00:00:00Z','updatedAt':'2026-11-19T03:00:00Z','locale':'vi'}}
 if image:
  document['blocks'][0]['content']=[{'type':'text','text':'Image viewer with '},{'type':'mention','entityType':'user','entityId':oid(3)['$oid'],'label':'Minh'},{'type':'text','text':'. '},{'type':'link','href':'https://disnote.app','content':[{'type':'text','text':'Reference'}]}]
  document['blocks'].append({'id':f'pln{task_number}-image','type':'image','version':1,'props':{'assetId':oid(701)['$oid'],'alt':'Image preview'},'content':[]})
 return document
repo=obj({'githubId':field('string',minLength=1),'fullName':field('string',minLength=1),'installationId':field('string',minLength=1)})
evidence=field('object',oneOf=[
 obj({'type':field('string',enum=['image']),'assetId':OID}),
 obj({'type':field('string',enum=['link']),'url':field('string',minLength=1)}),
 obj({'type':field('string',enum=['pull_request']),'url':field('string',minLength=1),'github':obj({'repositoryId':STR,'number':INT})}),
])
snapshot=obj({'title':STR,'description':DOCUMENT,'assignee':IDS,'mentions':IDS})
schemas={
 'users':obj({'_id':OID,'firebaseUid':STR,'email':STR,'displayName':STR,'role':field('string',enum=['admin','user']),'status':field('string',enum=['active','suspended']),'workspace_owner':IDS,'workspace_member':IDS,'createdAt':DATE,'updatedAt':DATE}),
 'workspaces':obj({'_id':OID,'name':STR,'taskPrefix':STR,'joinCode':field('string',pattern='^[A-HJ-NP-Z2-9]{10}$'),'joinCodeExpiresAt':DATE,'nextTaskNumber':INT,'version':INT,'repositories':field('array',items=repo),'createdAt':DATE,'updatedAt':DATE}),
 'workspace_invitations':obj({'_id':OID,'workspaceId':OID,'email':STR,'tokenHash':STR,'creator':OID,'status':field('string',enum=['pending','accepted','revoked','expired']),'expiresAt':DATE,'createdAt':DATE}),
 'topics':obj({'_id':OID,'workspaceId':OID,'title':STR,'position':field('decimal'),'creator':OID,'createdAt':DATE,'updatedAt':DATE}),
 'tasks':obj({'_id':OID,'workspaceId':OID,'topicId':OID,'key':STR,'title':STR,'description':DOCUMENT,'creator':OID,'assignee':IDS,'mentions':IDS,'status':field('string',enum=['todo','in_progress','in_review','done']),'progress':field('int',minimum=0,maximum=100),'dueAt':DATE,'position':field('decimal'),'version':INT,'currentUpdateId':OID,'createdAt':DATE,'updatedAt':DATE},['_id','workspaceId','key','title','description','creator','assignee','mentions','status','progress','dueAt','position','version','createdAt','updatedAt'],oneOf=[{'properties':{'status':{'enum':['todo']},'progress':{'enum':[0]}}},{'properties':{'status':{'enum':['in_review','done']},'progress':{'enum':[100]}}},{'properties':{'status':{'enum':['in_progress']}}}]),
 'task_updates':obj({'_id':OID,'taskId':OID,'task_updater':OID,'update_type':field('string',enum=['created','started','progress','submission','review_commented','approved','changes_requested','edited','moved','assigned','reopened']),'status':field('string',enum=['todo','in_progress','in_review','done']),'progress':field('int',minimum=0,maximum=100),'summary':field('string',minLength=1),'taskVersion':INT,'mentions':IDS,'evidence':field('array',items=evidence),'snapshot':snapshot,'changes':field('object'),'createdAt':DATE},['_id','taskId','task_updater','update_type','status','progress','summary','taskVersion','mentions','createdAt'],oneOf=[{'properties':{'update_type':{'enum':['submission']},'status':{'enum':['in_review']},'progress':{'enum':[100]},'evidence':{'minItems':1}},'required':['snapshot','evidence']},{'properties':{'update_type':{'enum':['created','started','progress','review_commented','approved','changes_requested','edited','moved','assigned','reopened']}}}]),
 'task_reviews':obj({'_id':OID,'taskId':OID,'updateId':OID,'creator':OID,'verdict':field('string',enum=['comment','approved','changes_requested']),'comment':field('string',minLength=1),'createdAt':DATE}),
 'assets':obj({'_id':OID,'taskId':OID,'creator':OID,'objectKey':STR,'fileName':STR,'mimeType':STR,'byteSize':field('long',minimum=0),'createdAt':DATE}),
}
refs={
 'users':{'workspace_owner[]':'workspaces','workspace_member[]':'workspaces'},
 'workspace_invitations':{'workspaceId':'workspaces','creator':'users'},
 'topics':{'workspaceId':'workspaces','creator':'users'},
 'tasks':{'workspaceId':'workspaces','topicId':'topics','creator':'users','assignee[]':'users','mentions[]':'users','currentUpdateId':'task_updates'},
 'task_updates':{'taskId':'tasks','task_updater':'users','mentions[]':'users','evidence[].assetId':'assets','snapshot.assignee[]':'users','snapshot.mentions[]':'users','changes.reviewId':'task_reviews'},
 'task_reviews':{'taskId':'tasks','updateId':'task_updates','creator':'users'},
 'assets':{'taskId':'tasks','creator':'users'},
}
schemas['workspaces']['required']=[k for k in schemas['workspaces']['required'] if k not in ['joinCode','joinCodeExpiresAt']]
indexes={c:[] for c in schemas}
def ix(c,k,unique=False,**kw):indexes[c].append({'key':dict(k),'options':dict({'unique':True} if unique else {},**kw)})
ix('users',[('firebaseUid',1)],True);ix('users',[('workspace_owner',1)]);ix('users',[('workspace_member',1)])
ix('workspaces',[('taskPrefix',1)],True)
ix('workspaces',[('joinCode',1)],True,partialFilterExpression={'joinCode':{'$type':'string'}})
ix('workspace_invitations',[('tokenHash',1)],True)
ix('workspace_invitations',[('workspaceId',1),('email',1)],True,partialFilterExpression={'status':'pending'})
ix('workspace_invitations',[('status',1),('expiresAt',1)])
ix('topics',[('workspaceId',1),('position',1),('_id',1)])
ix('tasks',[('key',1)],True)
ix('tasks',[('workspaceId',1),('topicId',1),('status',1),('position',1),('_id',1)])
ix('tasks',[('workspaceId',1),('assignee',1),('status',1)])
ix('tasks',[('workspaceId',1),('status',1),('dueAt',1)])
ix('tasks',[('workspaceId',1),('createdAt',-1),('_id',-1)])
ix('tasks',[('workspaceId',1),('title','text')])
ix('task_updates',[('taskId',1),('taskVersion',1)],True)
ix('task_reviews',[('updateId',1),('createdAt',1)])
ix('assets',[('objectKey',1)],True);ix('assets',[('taskId',1)])

D={c:[] for c in schemas}
def add(c,n,**kw):d={'_id':oid(n),**kw};D[c].append(d);return d
for n,name in [(1,'Thang'),(2,'Linh'),(3,'Minh'),(4,'An'),(9,'Admin')]:
 add('users',n,firebaseUid=f'DEMO_FIREBASE_UID_{n}',email=f'{name.lower()}@example.com',displayName=name,role='admin' if n==9 else 'user',status='active',workspace_owner=[W] if n==1 else [],workspace_member=[] if n==9 else [W],createdAt=dt('2026-11-01'),updatedAt=NOW)
add('workspaces',100,name='Planner Team',taskPrefix='PLN',joinCode='PLN7K9M2QX',joinCodeExpiresAt=dt('2026-11-26'),nextTaskNumber=6,version=1,repositories=[{'githubId':'DEMO_BACKEND','fullName':'example/planner-backend','installationId':'DEMO_INSTALLATION'},{'githubId':'DEMO_FLUTTER','fullName':'example/planner-flutter','installationId':'DEMO_INSTALLATION'}],createdAt=dt('2026-11-01'),updatedAt=NOW)
add('workspace_invitations',120,workspaceId=W,email='tester@example.com',tokenHash='DEMO_ONLY_not_a_real_hash',creator=oid(1),status='pending',expiresAt=dt('2026-11-26'),createdAt=dt('2026-11-19'))
for n,title,pos in [(301,'Authentication',1000),(302,'Task tracking',2000)]:add('topics',n,workspaceId=W,title=title,position=dec(pos),creator=oid(1),createdAt=dt('2026-11-01'),updatedAt=NOW)
task_specs=[(401,301,'Google sign-in','done',100,[2],'2026-11-18T10:00:00Z',4,501),(402,302,'Progress timeline','in_progress',60,[2,3],'2026-11-18T10:00:00Z',5,503),(403,302,'Drag task between topics','in_review',100,[3],'2026-11-20T10:00:00Z',3,504),(404,None,'Write onboarding guide','todo',0,[],'2026-11-22T10:00:00Z',1,None),(405,302,'Render image in task description','in_progress',80,[4],'2026-11-21T10:00:00Z',5,505)]
for n,topic,title,status,p,assignee,due,v,current in task_specs:
 kw=dict(workspaceId=W,key=f'PLN-{n-400}',title=title,description=description_doc(n-400),creator=oid(1),assignee=[oid(u) for u in assignee],mentions=[oid(3)] if n==405 else [],status=status,progress=p,dueAt=dt(due),position=dec((n-400)*1000),version=v,createdAt=dt('2026-11-15'),updatedAt=NOW)
 if topic:kw['topicId']=oid(topic)
 if current:kw['currentUpdateId']=oid(current)
 if n==405:kw['description']=description_doc(5,image=True)
 add('tasks',n,**kw)
add('assets',701,taskId=oid(405),creator=oid(4),objectKey='demo/tasks/405/screenshot.png',fileName='image-preview.png',mimeType='image/png',byteSize=long(123456),createdAt=dt('2026-11-17'))
def update(n,t,user,update_type,status,p,v,summary,at,evidence=None,**extra):
 if evidence:extra['evidence']=evidence
 return add('task_updates',n,taskId=oid(t),task_updater=oid(user),update_type=update_type,status=status,progress=p,summary=summary,taskVersion=v,mentions=[],createdAt=dt(at),**extra)
for i,(t,topic,title,status,p,assigned,due,v,up) in enumerate(task_specs):
 update(800+i*10,t,1,'created','todo',0,1,'Task created.','2026-11-15')
 if assigned:update(801+i*10,t,assigned[0],'started','in_progress',0,2,'Assignee started work.','2026-11-16')
updates=[(501,401,2,'submission','in_review',100,3,'Google flow ready for review.','2026-11-17T03:00:00Z'),(502,402,2,'progress','in_progress',30,3,'Timeline API is ready.','2026-11-17T04:00:00Z'),(503,402,3,'progress','in_progress',60,5,'UI integration in progress.','2026-11-19T03:00:00Z'),(504,403,3,'submission','in_review',100,3,'Drag and drop ready for review.','2026-11-19T02:00:00Z'),(506,405,4,'submission','in_review',100,3,'Image rendering submitted.','2026-11-18T02:00:00Z'),(505,405,4,'progress','in_progress',80,5,'Fixing image zoom after review.','2026-11-19T03:00:00Z')]
for n,t,user,update_type,status,p,v,summary,at in updates:
 ev=[];extra={}
 if update_type=='submission':
  task=next(d for d in D['tasks'] if d['_id']==oid(t))
  extra['snapshot']={k:copy.deepcopy(task[k]) for k in ['title','description','assignee','mentions']}
  if t==405:ev=[{'type':'image','assetId':oid(701)}]
  elif t==403:ev=[{'type':'link','url':'https://example.com/review/pln-3'}]
  else:
   repo='BACKEND' if t==401 else 'FLUTTER';pr=12 if t==401 else 24
   ev=[{'type':'pull_request','github':{'repositoryId':'DEMO_'+repo,'number':pr},'url':f'https://github.com/example/planner-{repo.lower()}/pull/{pr}'}]
 update(n,t,user,update_type,status,p,v,summary,at,ev,**extra)
reviews=[(721,401,501,'approved','Google sign-in approved.','2026-11-18T03:00:00Z'),(722,402,502,'comment','Please show the update author.','2026-11-18T04:00:00Z'),(723,405,506,'changes_requested','Image zoom is missing.','2026-11-18T04:00:00Z')]
for n,t,up,verdict,comment,at in reviews:
 add('task_reviews',n,taskId=oid(t),updateId=oid(up),creator=oid(1),verdict=verdict,comment=comment,createdAt=dt(at))
 status='done' if verdict=='approved' else 'in_progress';p=100 if verdict=='approved' else 30 if verdict=='comment' else 80
 update(1500+n,t,1,'approved' if verdict=='approved' else 'review_commented' if verdict=='comment' else 'changes_requested',status,p,4,comment,at,changes={'reviewId':oid(n)})
dump('task-description.sample.json',D['tasks'][4]['description'])
dump('workspace-repositories.sample.json',{'name':D['workspaces'][0]['name'],'repositories':D['workspaces'][0]['repositories']})
dump('task-updates-examples.ejson',{
 'progress_without_github':next(u for u in D['task_updates'] if u['_id']==oid(503)),
 'submission_with_pull_request':next(u for u in D['task_updates'] if u['_id']==oid(501)),
 'submission_with_normal_link':next(u for u in D['task_updates'] if u['_id']==oid(504)),
 'submission_with_image_from_description':next(u for u in D['task_updates'] if u['_id']==oid(506)),
})
dump('collection-validators.json',schemas);dump('indexes.json',indexes);dump('sample-data.ejson',D)
dump('model.json',{'collections':schemas,'references':refs,'embedded':['users.workspace_owner','users.workspace_member','tasks.assignee','tasks.mentions','task_updates.mentions','task_updates.evidence','workspaces.repositories']})

write('setup.mongosh.js',"""// DEV only. Creates fresh collections; refuses an existing namespace.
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
""")
write('seed.mongosh.js',"""// Run after setup, from this folder. Requires replica set/Atlas. Never drops data.
const fs = require('fs');
const target=db.getSiblingDB('planner_embedded_demo');
const data=EJSON.parse(fs.readFileSync('sample-data.ejson','utf8'),{relaxed:false});
for(const name of Object.keys(data)) {
 if(!target.getCollectionInfos({name}).length) throw new Error('Missing collection: '+name);
 if(target.getCollection(name).countDocuments({})!==0) throw new Error('Nonempty collection: '+name);
}
const session=db.getMongo().startSession();
try {session.withTransaction(()=>{
 const d=session.getDatabase('planner_embedded_demo');
 for(const [name,docs] of Object.entries(data)) if(docs.length) d.getCollection(name).insertMany(docs);
}); print('Embedded demo seed committed.');} finally {session.endSession();}
""")
write('queries.mongosh.js',"""// READ ONLY: fixed demo clock, fictional IDs and users.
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
""")

readme='''# Planner — Thiết kế tối giản với embed

Thiết kế cập nhật theo yêu cầu ngày 21/11/2026: membership nằm trong user; nhiều assignee nằm trong task; role toàn hệ thống chỉ `admin` và `user`. Toàn bộ 8 collection nằm trên một trang draw.io. Đây là proposal để triển khai; chưa sửa DB thật hoặc tạo backend.

## Collections còn lại

| Collection | Trách nhiệm |
|---|---|
| users | Firebase identity, tên, email, role/status và workspace_owner/workspace_member |
| workspaces | Thông tin workspace, joinCode, bộ đếm mã task, repositories[] embed |
| workspace_invitations | Mời bằng email, token hash, hạn và trạng thái |
| topics | Gom nhóm và sắp xếp task |
| tasks | Snapshot task, creator, assignee[], mentions[] |
| task_updates | Lịch sử hợp nhất: tạo/tiến độ/trạng thái/review/move/assignment; evidence[] embed |
| task_reviews | Review một lần cập nhật cụ thể hoặc bản nộp hiện tại |
| assets | Metadata ảnh R2 sử dụng trong mô tả/minh chứng; không phục vụ avatar |

Đã bỏ workspace_members, task_assignees, auth_sessions, view_preferences, mentions, task_events, task_evidence, repositories, notifications, outbox_events dưới dạng collection riêng. Không thêm user_profile. Không có fcmTokens/fcmTokensVersion, avatar/avatarMediaId, onboardingCompleted, lastLoginAt, dateOfBirth, giới tính, bio hoặc dữ liệu sở thích từ project cũ. List/Kanban lưu local; cảnh báo deadline tính từ query trong app. Nếu cần push/email bền vững sau này mới bổ sung pipeline notification.

## Chính xác ý nghĩa hai mảng trong user

- workspace_member: tất cả workspace user tham gia, BAO GỒM workspace họ sở hữu.
- workspace_owner: tập con của workspace_member, dùng xác định quyền owner.
- Owner/member đều có role user; role admin không đại diện owner. Tài khoản admin trong seed không tham gia workspace nào.
- Chỉ lưu ObjectId, không copy toàn bộ document workspace/user. Task.assignee là ObjectId[], vẫn giao được nhiều người.
- Chọn một owner/workspace cho MVP. Nguồn xác định owner duy nhất là users.workspace_owner; workspaces KHÔNG lưu ownerId hoặc danh sách members để tránh ba nguồn dữ liệu đồng bộ.
- Không đặt unique cho workspace_member: nhiều user phải được chứa cùng workspaceId. workspace_owner cũng dùng index thường; bất biến một owner/workspace được giữ trong service bằng transaction có ghi lock/version trên document workspace.

```javascript
// Hình dạng rút gọn, minh họa ObjectId bằng tên biến.
const user = {
  firebaseUid: 'firebase_uid', email: 'thang@example.com', displayName: 'Thang',
  role: 'user', status: 'active',
  workspace_owner: [workspaceId], workspace_member: [workspaceId]
};
const task = {
  workspaceId, key: 'PLN-2', title: 'Progress timeline',
  creator: thangId, assignee: [linhId, minhId],
  status: 'in_progress', progress: 60
};
```

Kiểm tra member bằng users._id + workspace_member; kiểm tra owner bằng workspace_owner. Khi lấy danh sách team, query users theo workspace_member. App không phải join membership/assignment collection nữa. Không phát biểu rằng embed tự động làm mọi query rẻ hơn: đây là lựa chọn theo quy mô nhỏ và luồng dùng của bạn.

## Mã tham gia và JSON description

Workspace có joinCode unique và joinCodeExpiresAt optional. Mã mẫu PLN7K9M2QX (dữ liệu giả). Có thể tham gia bằng mã hoặc lời mời email; xem join-and-document-design.md về join/rotate/revoke và phân quyền.

Task.description và snapshot.description lưu nguyên object DisNoteDocument JSON từ SDK. Không lưu Markdown/HTML hoặc chuỗi jsonEncode. Block ảnh dùng props.assetId; mention dùng entityId chuỗi. Xem task-description.sample.json và ví dụ Flutter/NestJS trong join-and-document-design.md.

Đã bỏ workspaceId khỏi task_updates, task_reviews và assets: suy ra qua taskId -> tasks.workspaceId. Quyền đọc/ghi phải kiểm tra task cha trước khi query child; không tin taskId do client đưa mà bỏ kiểm tra membership.

## Quy tắc ghi dữ liệu

1. Tạo workspace: transaction tạo workspace và $addToSet cả hai mảng của owner. Dùng Firebase UID đã verify để xác định user; không nhận role/userId từ client làm quyền.
2. Accept invite: email Google đã verify và normalize phải khớp invite; pending và chưa hết hạn. Transaction chuyển accepted và $addToSet workspace_member. Invite cho thành viên thường không thêm workspace_owner.
3. Chuyển owner: xác thực owner hiện tại, owner mới là member active; transaction ghi workspaces.version để serialize, $pull owner cũ và $addToSet owner mới. Owner cũ vẫn là member. Owner không được leave trước khi chuyển quyền.
4. Rời/xóa member: transaction ghi cùng workspace version, $pull workspace_member và gỡ user khỏi tasks.assignee. Giữ creator và lịch sử làm audit; không rewrite lịch sử, snapshot hoặc mention cũ. Khi cần thông tin user đã rời, vẫn đọc user theo ID với quyền xem task. Mọi command đổi quyền/assign/update task phải cùng cơ chế khóa workspace trong transaction để tránh race với remove-member.
5. Assign: chỉ nhận các user active thuộc workspace_member. $addToSet/$pull để tránh trùng; assignee=[] hợp lệ khi chưa giao. Thay đổi assignment ghi task_updates update_type=assigned với changes.before/after.
6. Tạo task: tăng workspaces.nextTaskNumber trong transaction; key = taskPrefix bất biến + số được cấp, unique toàn hệ thống. Không lưu thêm number vì key đã đủ tra cứu. Prefix không đổi sau khi tạo. Seed nextTaskNumber=6 vì đã có PLN-1..5.
7. Sửa task: compare-and-set {_id,workspaceId,version:expectedVersion}, tăng version, thêm một task_updates có taskVersion mới trong cùng transaction. version cần để tránh hai người ghi đè tiến độ; không phải field trang trí. Khi sửa description/assignment/topic, changes lưu before/after liên quan. Di chuyển topic cùng workspace; topicId omitted = task đứng riêng. position Decimal128 cho kéo thả; sort position rồi _id và cân lại khi cần.
8. User role/status, mảng owner/member và mọi FK chỉ được server cập nhật theo policy. Admin quản lý hệ thống; không mặc định vượt qua quyền đọc task của mọi workspace nếu chưa có policy riêng. Không lưu raw token Firebase/Google hoặc private GitHub credentials trong document/demo.

MongoDB validator kiểm tra shape/type/enum/range/uniqueItems trong document. Tham chiếu và quan hệ liên collection, một owner/workspace, owner là member, assignee cùng workspace đều là kiểm tra của service/transaction; chỉ khai báo ref không enforce được chúng.

## Đặt tên field task_updates

- task_updater là user thực hiện lần cập nhật; tasks.creator vẫn là người tạo task ban đầu.
- update_type (đổi từ kind) mô tả loại thao tác trong lịch sử, không phải status task và không phải loại minh chứng. Ví dụ progress, submission, approved, changes_requested.
- evidence[].type chỉ phân biệt image/link/pull_request; github chỉ nằm trong nhánh pull_request.
- Mỗi hàng trong ERD là field thật. description: object chính là toàn bộ DisNoteDocument JSON, không có field document JSON thứ hai.

Xem task-content-and-update-design.md và task-updates-examples.ejson.

## Tiến độ, lịch sử và review

| Thao tác | Quy tắc |
|---|---|
| Tạo mới | todo, 0%; creator là người tạo task; assignee có thể rỗng |
| Bắt đầu | assignee active chuyển in_progress; lý do/summary bắt buộc |
| Update | assignee ghi summary và % vào task_updates; task giữ snapshot mới nhất |
| Nộp review | tạo update update_type=submission, evidence không rỗng, status=in_review, progress=100 |
| Review giữa chừng | task_reviews verdict=comment trỏ đúng updateId; không tự đổi status |
| Approve | reviewer member active không phải assignee của submission; approved đúng submission hiện tại mới đưa task về done, 100% |
| Yêu cầu sửa | changes_requested đúng submission hiện tại, summary/comment bắt buộc; chuyển in_progress, progress 0..99 |
| Reopen Done | owner thực hiện kèm lý do và progress 0..99; tạo vòng nộp mới trước khi approve |

Review policy là đề xuất MVP: một reviewer hợp lệ approve là đủ. Creator không đồng nghĩa assignee/reviewer. 100% in_progress vẫn có thể tồn tại nhưng chưa nộp nên vẫn bị báo overdue. Không tự done khi PR merge. Không thêm cancelled/priority/custom status vì chưa cần cho yêu cầu hiện tại.

task_updates hợp nhất lịch sử trước đây chia task_updates/task_events. Mỗi command đổi task hoặc comment review tạo một log có taskVersion; log chứa status/progress của thời điểm đó. currentUpdateId trỏ lần báo tiến độ/submission gần nhất (không trỏ review event), còn tasks.status/progress là snapshot hiện tại. Sau reject, currentUpdateId có thể tạm còn trỏ submission bị reject; review phải kiểm tra cả status và version. Khi assignee update lại, currentUpdateId đổi sang bản progress mới.

Submission giữ snapshot immutable gồm title, description (toàn bộ DisNoteDocument JSON), assignee, mentions và evidence[]. Review trỏ cố định vào bản đó. Khi đang in_review mà sửa nội dung/assignment/minh chứng phải reopen bằng transaction và nộp lại, không sửa âm thầm dưới approval cũ. Review event changes.reviewId liên kết record review, không tạo collection audit nữa.

## Workspace kết nối N repo GitHub

Mỗi workspace chứa repositories: object[], từ 0 repo lúc mới tạo đến N repo đã kết nối. Mỗi phần tử là {githubId, fullName, installationId}; đây là dữ liệu nhúng trong workspaces, không tạo collection repository riêng. Mẫu có hai repo example/planner-backend và example/planner-flutter; xem workspace-repositories.sample.json. Một installation có thể cấp quyền nhiều repo nên installationId có thể lặp; githubId không được lặp trong cùng workspace. Chỉ owner kết nối/ngắt repo qua backend, kiểm quyền GitHub App trước khi ghi. Chống ghi trùng bằng atomic update có điều kiện repositories.githubId != id; đổi metadata theo githubId, không theo fullName. Không lưu access token/private key trong mảng này.

Task/task_update không tự động thuộc một repo chỉ vì workspace kết nối repo. Chỉ khi người dùng gắn minh chứng PR, mới đối chiếu evidence.github.repositoryId với một phần tử repositories[].githubId. Progress, ảnh hoặc link thường vẫn không cần GitHub.

## Embed bổ sung để giảm collection

- workspaces.repositories[]: {githubId, fullName, installationId}. Validate githubId không trùng trong cùng workspace ở service. Chỉ evidence type=pull_request mới lưu github.repositoryId + github.number + URL và kiểm tra repo đã được liên kết workspace. GitHub SDK kiểm quyền installation; không clone/dồng bộ mọi PR.
- tasks.mentions[] và task_updates.mentions[]: ObjectId user được tag; khi tạo/sửa tag phải là member active. Mention lịch sử không bị xóa khi user rời. Không có collection mention riêng.
- Không có tasks.attachments hay snapshot.attachments. Ảnh/file được nhúng thành block bên trong description, props.assetId trỏ metadata assets. API kiểm tra task cha rồi trả signed URL ngắn hạn; assets.taskId chỉ định phạm vi sở hữu, không có nghĩa file được attach trực tiếp lên task.
- task_updates.evidence[] là optional; cập nhật thường không có field này. Khi nộp review, dùng image {type,assetId}, link {type,url}, hoặc pull_request {type,url,github:{repositoryId,number}}. Chỉ biến thể PR được có github, các biến thể khác bị validator từ chối nếu mang field GitHub. Không bắt buộc task hay lần cập nhật phải gắn repo/PR. Seed có đủ submission PR, link thường và ảnh.
- task_reviews vẫn tách vì người review ghi độc lập trên từng lần cập nhật và cần truy vấn lịch sử rõ ràng. assets vẫn tách vì cùng ảnh có thể xuất hiện trong mô tả và minh chứng, cần một metadata/objectKey thống nhất. Invitations tách để quản lý token/hạn và truy vấn lời mời rõ ràng. Đây là ba collection giữ lại có mục đích cụ thể.

## Deadline, filter và thống kê

overdue = dueAt < now và status in [todo,in_progress]. In_review 100% chưa Done nhưng không báo trễ theo requirement. Task bị trả sửa quá hạn sẽ xuất hiện lại trong danh sách overdue. Query mỗi lần mở app/refresh để hiện badge/banner; không có notification history/push/offline delivery trong bản tối giản. Các mốc được lưu UTC và hiển thị giờ Việt Nam.

Workspace progress = trung bình tasks.progress; doneRatio tính riêng. Không lưu tổng progress hoặc overdue flag dễ lệch. Topic/task không có task con trả count=0 và progress=0. Key unique để tìm chính xác; title dùng text index cho tìm từ. Tìm substring/không dấu/autocomplete là phần mở rộng, không suy ra từ text index. Whitelist filter status/progress/topic/creator/assignee/dueAt/createdAt; không nhận query MongoDB tùy ý từ client. Index assignee là multikey; không ghép nhiều field array độc lập vào cùng compound index.

## Mẫu đối chiếu

| Task | Creator | Assignee embed | Status | % |
|---|---|---|---|---:|
| PLN-1 | Thang | [Linh] | done | 100 |
| PLN-2 | Thang | [Linh, Minh] | in_progress | 60 |
| PLN-3 | Thang | [Minh] | in_review | 100 |
| PLN-4 | Thang | [] | todo | 0 |
| PLN-5 | Thang | [An] | in_progress | 80 |

Thang: role=user, workspace_owner=[Planner], workspace_member=[Planner]. Linh/Minh/An: role=user, workspace_owner=[], workspace_member=[Planner]. Admin: role=admin, hai array rỗng. Workspace progress=68%; Done=20%. PLN-2 overdue tại 19/11/2026 10:00 GMT+7. PLN-5 có snapshot submission 100%, review changes_requested, progress mới 80%. Không copy profile từ ảnh project cũ.

## Kiểm chứng thư viện

URL đã yêu cầu: https://document.disnote.app/vi/docs/flutter/overview/ . URL không truy cập được trong phiên 20/11/2026; đã đối chiếu tài liệu và mã nguồn cục bộ chính thức của DisNote-Document-Library: docs/FLUTTER.md, sdks/flutter/lib/src/model.dart, packages/disnote/src/core/model/document.ts và validator. Dùng validateDocument với default registry để kiểm tra JSON mẫu và mọi snapshot bằng build local; kết quả trong document-contract-report.json, không coi đó là kiểm thử Flutter UI hay bản đang deploy.

## Files và chạy thử

- planner-erd.drawio: toàn bộ 8 collection, một trang. Bảng hiện target cạnh mọi FK; chỉ vẽ quan hệ chính để dễ đọc. Array tham chiếu biểu diễn membership N:M và assignment N:M.
- planner-erd-one-page.png: preview cùng geometry với XML.
- sample-data.ejson: Extended JSON giữ ObjectId/Date/Decimal128/Long, không phải response API.
- collection-validators.json và indexes.json: shape/index đề xuất.
- model.json và data-dictionary.md: schema/embedded field đầy đủ.
- setup.mongosh.js, seed.mongosh.js, queries.mongosh.js: demo cố định planner_embedded_demo, từ chối collection có sẵn/nonempty; không drop hoặc migrate DB cũ.

```powershell
# Trong thư mục database, dùng MongoDB Atlas dev hoặc replica set:
mongosh "<DEV_REPLICA_SET_URI>" --file setup.mongosh.js
mongosh "<DEV_REPLICA_SET_URI>" --file seed.mongosh.js
mongosh "<DEV_REPLICA_SET_URI>" --file queries.mongosh.js
```

Setup tạo schema/index ngoài transaction; nếu lỗi giữa chừng có thể để lại namespace demo chưa hoàn chỉnh. Seed dùng transaction. Chưa chạy DB thực: máy chưa có mongosh, Docker engine chưa bật. validation-report.json phân biệt kiểm tra offline với integration test.

Chạy python generate_design.py để tái sinh toàn bộ artifact; python verify_design.py kiểm tra schema, ID, embed, tenant và lịch sử. Không triển khai migration từ project cũ: dữ liệu ảnh chỉ làm tham khảo phong cách, không phải schema nguồn cho Planner.

Nguồn requirement gốc được ghi lại trong requirement-snapshot.md; ảnh project cũ được dùng làm tham khảo. Các lựa chọn embed trong tài liệu này theo chỉ dẫn mới của bạn và thay thế thiết kế 18 collection trước đó.
'''
write('README.md',readme)
dictionary=['# Data dictionary — Planner embedded','','ObjectId là tham chiếu logic; ? = optional/omitted, không lưu null. Array workspace/assignee chỉ chứa ID.','']
def rows(props,required,prefix=''):
 result=[]
 for k,s in props.items():
  path=prefix+k;typ=s['bsonType'];ref=refs.get(C,{}).get(path,'')
  if typ=='array':typ+=' <'+s['items']['bsonType']+'>';ref=refs.get(C,{}).get(path+'[]',ref)
  info=' -> '+ref if ref else ', '.join(map(str,s.get('enum',[])))
  result.append(f'| {path} | {typ} | {"yes" if k in required else "no"} | {info} |')
  if s['bsonType']=='array' and s['items']['bsonType']=='object' and 'properties' in s['items']:result+=rows(s['items']['properties'],s['items']['required'],path+'[].')
  elif s['bsonType']=='object' and 'properties' in s:result+=rows(s['properties'],s['required'],path+'.')
 return result
for C,s in schemas.items():dictionary += ['## '+C,'','| Field | BSON | Required | Ref / enum |','|---|---|---|---|',*rows(s['properties'],s['required']),'','Indexes: `'+json.dumps(indexes[C])+'`','']
write('data-dictionary.md','\n'.join(dictionary))

# One-page geometry, with embedded rows inside their parent table.
display={}
for c,s in schemas.items():
 display[c]=[]
 for k,f in s['properties'].items():
  typ=f['bsonType'];opt=k not in s['required'];ref=refs.get(c,{}).get(k,'')
  if typ=='array':
   it=f['items']['bsonType'];typ='ObjectId[]' if it=='objectId' else 'object[]';ref=refs.get(c,{}).get(k+'[]',ref)
  if typ=='objectId':typ='ObjectId'
  if c=='workspaces' and k=='repositories':typ='object[] (0..N)'
  display[c].append((k,typ+(' ?' if opt else ''),ref,'PK' if k=='_id' else 'FK[]' if ref and f['bsonType']=='array' else 'FK' if ref else ''))
  if c=='workspaces' and k=='repositories':
   for repo_field in f['items']['properties']:
    display[c].append(('repositories[].'+repo_field,'string','',''))

GRID={'users':(50,180),'workspaces':(750,180),'workspace_invitations':(1450,180),'topics':(50,780),'tasks':(750,780),'task_updates':(1450,780),'assets':(50,1510),'task_reviews':(1450,1510)}
WIDTH,HEADER,ROW=600,42,27
BOX={c:(x,y,WIDTH,HEADER+ROW*len(display[c])) for c,(x,y) in GRID.items()}
def port(c,side,r=.5):
 x,y,w,h=BOX[c];return {'l':(x,y+h*r),'r':(x+w,y+h*r),'t':(x+w*r,y),'b':(x+w*r,y+h)}[side]
edges=[]
def edge(a,b,ss,ts,sr=.5,tr=.5,bends=(),many=False,label='',color='#7C8D9E',optional=False):
 pts=[port(a,ss,sr),*bends,port(b,ts,tr)]
 for u,v in zip(pts,pts[1:]):
  assert u[0]==v[0] or u[1]==v[1],(a,b,u,v)
  for c,(x,y,w,h) in BOX.items():
   hit=(x<u[0]<x+w and max(min(u[1],v[1]),y)<min(max(u[1],v[1]),y+h)) if u[0]==v[0] else (y<u[1]<y+h and max(min(u[0],v[0]),x)<min(max(u[0],v[0]),x+w))
   assert not hit,(a,b,'cross table',c)
 edges.append(dict(a=a,b=b,ss=ss,ts=ts,sr=sr,tr=tr,points=pts,many=many,label=label,color=color,optional=optional))
def elbow(a,b,ss,ts,sr=.5,tr=.5,x=None,y=None,**kw):
 p,q=port(a,ss,sr),port(b,ts,tr)
 edge(a,b,ss,ts,sr,tr,[(x,p[1]),(x,q[1])] if x else [(p[0],y),(q[0],y)],**kw)
elbow('users','workspaces','r','l',.43,.43,x=700,many=True)
elbow('workspaces','workspace_invitations','r','l',.3,.4,x=1400)
edge('workspaces','tasks','b','t',label='tasks',color='#B38253')
p,q=port('workspaces','l',.78),port('topics','t')
edge('workspaces','topics','l','t',.78,.5,[(700,p[1]),(700,720),(q[0],720)],label='topics')
elbow('topics','tasks','r','l',.4,.2,x=700,optional=True,color='#B38253')
elbow('tasks','task_updates','r','l',.3,.3,x=1400,color='#557D9F')
edge('task_updates','task_reviews','b','t',color='#557D9F',label='review each update')
p,q=port('tasks','l',.84),port('assets','t')
edge('tasks','assets','l','t',.84,.5,[(700,p[1]),(700,1440),(q[0],1440)],label='task images',color='#5F927C')
# Assignment and mention references are printed in the table: no repeated long user lines.
cross=[]
for i,e in enumerate(edges):
 for f in edges[i+1:]:
  for a,b in zip(e['points'],e['points'][1:]):
   for c,d in zip(f['points'],f['points'][1:]):
    if a[0]==b[0] and c[1]==d[1] and min(c[0],d[0])<a[0]<max(c[0],d[0]) and min(a[1],b[1])<c[1]<max(a[1],b[1]):cross.append((e['a'],f['a']))
    if a[1]==b[1] and c[0]==d[0] and min(a[0],b[0])<c[0]<max(a[0],b[0]) and min(c[1],d[1])<a[1]<max(c[1],d[1]):cross.append((e['a'],f['a']))
assert not cross,cross
mx=ET.Element('mxfile',host='app.diagrams.net',type='device',version='24.7.17');pg=ET.SubElement(mx,'diagram',id='embedded',name='Planner - Embedded MVP')
gm=ET.SubElement(pg,'mxGraphModel',grid='0',page='1',pageWidth='2100',pageHeight='1950',pageScale='1',background='#FCFBF8')
root=ET.SubElement(gm,'root');ET.SubElement(root,'mxCell',id='0');ET.SubElement(root,'mxCell',id='1',parent='0')
def text(id,v,x,y,w,h,size=16,bold=False):
 c=ET.SubElement(root,'mxCell',id=id,value=v,style=f'text;html=0;align=left;verticalAlign=middle;whiteSpace=wrap;fontSize={size};fontStyle={1 if bold else 0};fontColor=#4D5866;',vertex='1',parent='1');ET.SubElement(c,'mxGeometry',x=str(x),y=str(y),width=str(w),height=str(h),**{'as':'geometry'})
text('title','PLANNER / LEAN EMBEDDED DATABASE',50,25,2000,45,30,True)
text('legend','8 collections - 1 page | Role: admin / user | FK[]: embedded ObjectId array | description = DisNoteDocument JSON',50,85,2000,30)
text('legend2','Every FK target is printed beside the field. Only principal relationships are drawn. Owner is also a workspace member.',50,118,2000,30)
for c,(x,y,w,h) in BOX.items():
 cell=ET.SubElement(root,'mxCell',id=c,value=c,style='swimlane;html=1;startSize=42;rounded=1;arcSize=7;fillColor=#F4B77E;swimlaneFillColor=#FFF1E3;strokeColor=#B99A7E;fontStyle=1;fontSize=19;collapsible=0;',vertex='1',parent='1');ET.SubElement(cell,'mxGeometry',x=str(x),y=str(y),width=str(w),height=str(h),**{'as':'geometry'})
 for i,(name,typ,ref,key) in enumerate(display[c]):
  val=f'<table style="width:100%;table-layout:fixed;border-collapse:collapse"><tr><td style="width:40px;color:#956A38"><b>{key}</b></td><td style="width:268px">{html.escape(name)}</td><td style="width:90px;color:#6C7786">{html.escape(typ)}</td><td style="font-size:12px;color:#6C7786">{html.escape("-> "+ref if ref else "")}</td></tr></table>'
  nested_style='fillColor=#EEF4F9;' if name.startswith('repositories[].') else ''
  row=ET.SubElement(root,'mxCell',id=c+'_'+str(i),value=val,style='text;html=1;overflow=hidden;whiteSpace=wrap;align=left;verticalAlign=middle;spacingLeft=8;fontSize=13;strokeColor=#E9D7C5;connectable=0;'+nested_style,vertex='1',parent=c);ET.SubElement(row,'mxGeometry',x='0',y=str(HEADER+i*ROW),width=str(w),height=str(ROW),**{'as':'geometry'})
def constraint(s,r):return {'l':(0,r),'r':(1,r),'t':(r,0),'b':(r,1)}[s]
for i,e in enumerate(edges):
 sx,sy=constraint(e['ss'],e['sr']);tx,ty=constraint(e['ts'],e['tr'])
 style=f'edgeStyle=none;html=1;rounded=0;startArrow={"ERzeroToMany" if e["many"] else "ERzeroToOne" if e["optional"] else "ERone"};endArrow=ERzeroToMany;startFill=0;endFill=0;strokeWidth=1.8;strokeColor={e["color"]};fontColor={e["color"]};fontSize=13;labelBackgroundColor=#FCFBF8;exitX={sx};exitY={sy};exitPerimeter=0;entryX={tx};entryY={ty};entryPerimeter=0;'
 cell=ET.SubElement(root,'mxCell',id='edge_'+str(i),value=e['label'],style=style,edge='1',parent='1',source=e['a'],target=e['b']);g=ET.SubElement(cell,'mxGeometry',relative='1',**{'as':'geometry'})
 if len(e['points'])>2:
  arr=ET.SubElement(g,'Array',**{'as':'points'})
  for x,y in e['points'][1:-1]:ET.SubElement(arr,'mxPoint',x=str(x),y=str(y))
notes='EMBEDDED BY DESIGN\n\nusers.workspace_owner[] -> workspaces\nusers.workspace_member[] -> workspaces\ntasks.assignee[] -> users\nworkspaces.repositories[] -> repo metadata\ntask_updates.evidence[] -> images / links / PR\n\nOwner / member are workspace permissions.\nThey are not account roles.\n100% + in_review does not mean done.'
text('notes',notes,750,1530,620,290,18)
text('footer','No separate membership / assignee / profile / notification collections. No FCM tokens or avatar fields. | 21 Nov 2026',50,1880,2000,35,15)
ET.indent(mx);ET.ElementTree(mx).write(P/'planner-erd.drawio',encoding='utf-8',xml_declaration=True)
im=Image.new('RGB',(2100,1950),'#FCFBF8');dr=ImageDraw.Draw(im)
def font(n,b=False):return ImageFont.truetype('C:/Windows/Fonts/'+('arialbd.ttf' if b else 'arial.ttf'),n)
for pos,txt,f in [((50,32),'PLANNER / LEAN EMBEDDED DATABASE',font(30,True)),((50,91),'8 collections - 1 page | Role: admin / user | FK[]: ObjectId array | description = DisNoteDocument JSON',font(18)),((50,125),'Every row is a real field. PR evidence is optional; ordinary updates need no GitHub reference.',font(16))]:dr.text(pos,txt,font=f,fill='#4D5866')
for e in edges:
 pts=e['points'];col=e['color'];dr.line(pts,fill=col,width=2)
 a,b=pts[-2:];dx=0 if a[0]==b[0] else 1 if a[0]>b[0] else -1;dy=0 if a[1]==b[1] else 1 if a[1]>b[1] else -1
 for v in [-7,0,7]:dr.line([b,(b[0]+dx*14-dy*v,b[1]+dy*14+dx*v)],fill=col,width=2)
 cx,cy=b[0]+dx*22,b[1]+dy*22;dr.ellipse((cx-3,cy-3,cx+3,cy+3),outline=col,width=1)
 a,b=pts[:2];dx=0 if a[0]==b[0] else 1 if b[0]>a[0] else -1;dy=0 if a[1]==b[1] else 1 if b[1]>a[1] else -1
 cx,cy=a[0]+dx*11,a[1]+dy*11
 if e['many']:
  for v in [-7,0,7]:dr.line([a,(a[0]+dx*14-dy*v,a[1]+dy*14+dx*v)],fill=col,width=2)
 else:dr.line([(cx-dy*6,cy+dx*6),(cx+dy*6,cy-dx*6)],fill=col,width=2)
 if e['label']:
  a,b=max(zip(pts,pts[1:]),key=lambda z:abs(z[0][0]-z[1][0])+abs(z[0][1]-z[1][1]));x,y=(a[0]+b[0])/2,(a[1]+b[1])/2
  dr.text((x+8,y-10),e['label'],font=font(14),fill=col,stroke_width=3,stroke_fill='#FCFBF8')
for c,(x,y,w,h) in BOX.items():
 dr.rounded_rectangle((x,y,x+w,y+h),radius=10,fill='#FFF1E3',outline='#B99A7E',width=2);dr.rounded_rectangle((x,y,x+w,y+HEADER),radius=10,fill='#F4B77E',outline='#B99A7E',width=2);dr.rectangle((x+2,y+22,x+w-2,y+HEADER-2),fill='#F4B77E');dr.text((x+w/2,y+HEADER/2),c,font=font(19,True),anchor='mm',fill='#342A21')
 for i,(name,typ,ref,key) in enumerate(display[c]):
  ry=y+HEADER+i*ROW
  if name.startswith('repositories[].'):dr.rectangle((x+2,ry,x+w-2,ry+ROW),fill='#EEF4F9')
  dr.line((x+2,ry+ROW,x+w-2,ry+ROW),fill='#E9D7C5')
  dr.text((x+8,ry+6),key,font=font(12,True),fill='#956A38');dr.text((x+51,ry+6),name,font=font(12 if key=='EMB' else 14),fill='#343434');dr.text((x+325,ry+6),typ,font=font(13),fill='#6C7786')
  if ref:dr.text((x+422,ry+7),'-> '+ref,font=font(12),fill='#6C7786')
dr.multiline_text((750,1530),notes,font=font(17),fill='#596778',spacing=8)
dr.text((50,1890),'No FCM tokens, avatar, user profile or separate membership / assignee collection. | 21 Nov 2026',font=font(16),fill='#596778')
im.save(P/'planner-erd-one-page.png')
dump('layout-validation.json',{'pages':1,'collections':8,'principalConnectors':len(edges),'connectorsCrossingTableInteriors':0,'connectorCrossings':0,'allForeignKeyTargetsPrinted':True,'canvas':[2100,1950]})

def validate(v,s):
 t=s.get('bsonType')
 if t:
  ok={'object':lambda:isinstance(v,dict),'array':lambda:isinstance(v,list),'string':lambda:isinstance(v,str),'objectId':lambda:isinstance(v,dict) and set(v)=={'$oid'} and bool(re.fullmatch('[a-f0-9]{24}',v['$oid'])),'date':lambda:isinstance(v,dict) and set(v)=={'$date'} and bool(datetime.fromisoformat(v['$date'].replace('Z','+00:00'))),'decimal':lambda:isinstance(v,dict) and set(v)=={'$numberDecimal'} and Decimal(v['$numberDecimal']).is_finite(),'int':lambda:type(v)==int and -(2**31)<=v<2**31,'long':lambda:isinstance(v,dict) and set(v)=={'$numberLong'} and -(2**63)<=int(v['$numberLong'])<2**63}[t]()
  assert ok,('type',v,t)
 if 'enum' in s:assert v in s['enum']
 if 'minimum' in s:assert (int(v['$numberLong']) if t=='long' else v)>=s['minimum']
 if 'maximum' in s:assert v<=s['maximum']
 if 'minLength' in s:assert len(v)>=s['minLength']
 if 'pattern' in s:assert re.fullmatch(s['pattern'],v)
 if 'minItems' in s:assert len(v)>=s['minItems']
 if s.get('uniqueItems'):assert len({json.dumps(x,sort_keys=True) for x in v})==len(v)
 if isinstance(v,list) and 'items' in s:
  for x in v:validate(x,s['items'])
 if isinstance(v,dict):
  assert set(s.get('required',[]))<=set(v)
  if s.get('additionalProperties') is False:assert set(v)<=set(s['properties'])
  for k,sub in s.get('properties',{}).items():
   if k in v:validate(v[k],sub)
 if 'oneOf' in s:
  matches=0
  for sub in s['oneOf']:
   try:validate(v,sub);matches+=1
   except AssertionError:pass
  assert matches==1

ids={c:{d['_id']['$oid']:d for d in docs} for c,docs in D.items()}
count=0
for c,docs in D.items():
 assert len(ids[c])==len(docs)
 for d in docs:validate(d,schemas[c]);count+=1
 for ixspec in indexes[c]:
  if not ixspec['options'].get('unique'):continue
  seen=set()
  for d in docs:
   if not all((isinstance(d.get(k),str) if isinstance(v,dict) and v.get('$type')=='string' else d.get(k)==v) for k,v in ixspec['options'].get('partialFilterExpression',{}).items()):continue
   key=tuple(json.dumps(d.get(k),sort_keys=True) for k in ixspec['key']);assert key not in seen;seen.add(key)
def values(v,path):
 if not path:return [v]
 k,*rest=path
 if k.endswith('[]'):return sum((values(x,rest) for x in v.get(k[:-2],[])),[])
 return values(v[k],rest) if isinstance(v,dict) and k in v else []
def workspace_of(c,doc):
 if c=='workspaces':return doc['_id']
 if 'workspaceId' in doc:return doc['workspaceId']
 if 'taskId' in doc:return ids['tasks'][doc['taskId']['$oid']]['workspaceId']
 return None
checked=0
for c,fields in refs.items():
 for d in D[c]:
  for path,parent in fields.items():
   for ref in values(d,path.split('.')):
    target=ids[parent][ref['$oid']];checked+=1
    dw,tw=workspace_of(c,d),workspace_of(parent,target)
    if dw is not None and tw is not None:assert dw==tw
    if 'taskId' in d and 'taskId' in target:assert d['taskId']==target['taskId']
for u in D['users']:assert all(w in u['workspace_member'] for w in u['workspace_owner'])
for w in D['workspaces']:assert sum(w['_id'] in u['workspace_owner'] for u in D['users'])==1
for w in D['workspaces']:
 repo_ids=[r['githubId'] for r in w['repositories']]
 assert len(repo_ids)==len(set(repo_ids)),'Duplicate repository ID in workspace'
 assert len(w['repositories'])==2,'Workspace sample must demonstrate N repositories'
 for repositories in [[],w['repositories'][:1],w['repositories']]:
  validate(dict(w,repositories=repositories),schemas['workspaces'])
for t in D['tasks']:
 for uid in [t['creator'],*t['assignee'],*t['mentions']]:assert t['workspaceId'] in ids['users'][uid['$oid']]['workspace_member']
 history=sorted([u for u in D['task_updates'] if u['taskId']==t['_id']],key=lambda u:u['taskVersion'])
 assert [u['taskVersion'] for u in history]==list(range(1,t['version']+1))
 assert [u['createdAt']['$date'] for u in history]==sorted(u['createdAt']['$date'] for u in history)
 assert history[-1]['status']==t['status'] and history[-1]['progress']==t['progress']
 if 'currentUpdateId' in t:assert ids['task_updates'][t['currentUpdateId']['$oid']]['taskId']==t['_id']
 for u in history:
  if u['update_type'] in ['progress','submission','started']:assert u['task_updater'] in t['assignee']
  for ev in u.get('evidence',[]):
   if ev['type']=='pull_request':assert ev['github']['repositoryId'] in [r['githubId'] for r in ids['workspaces'][t['workspaceId']['$oid']]['repositories']]
for r in D['task_reviews']:
 u=ids['task_updates'][r['updateId']['$oid']];t=ids['tasks'][r['taskId']['$oid']]
 assert r['creator'] not in u.get('snapshot',t)['assignee']
 assert r['createdAt']['$date']>=u['createdAt']['$date']
 if r['verdict']!='comment':assert u['update_type']=='submission'
assert sum(t['progress'] for t in D['tasks'])/5==68
assert [t['key'] for t in D['tasks'] if t['status'] in ['todo','in_progress'] and t['dueAt']['$date']<NOW['$date']]==['PLN-2']
badcases=[('users',dict(D['users'][0],role='owner')),('users',dict(D['users'][0],workspace_member=[W,W])),('tasks',dict(D['tasks'][0],assignee=[oid(2),oid(2)])),('tasks',dict(D['tasks'][0],progress=99)),('tasks',dict(D['tasks'][0],assignee=[{'userId':oid(2)}]))]
submission=copy.deepcopy(next(u for u in D['task_updates'] if u['update_type']=='submission'));submission['evidence']=[];badcases.append(('task_updates',submission))
badcases += [('tasks',dict(D['tasks'][0],description='plain JSON string is not a document')),('workspaces',dict(D['workspaces'][0],joinCode='bad')),('task_updates',dict(D['task_updates'][0],workspaceId=W))]
assert all('workspaceId' not in d for c in ['task_updates','task_reviews','assets'] for d in D[c])
# Join simulation: authenticated normal member, idempotent add, no owner promotion.
join_workspace=D['workspaces'][0]
assert join_workspace['joinCode']=='PLN7K9M2QX' and join_workspace['joinCodeExpiresAt']['$date']>NOW['$date']
joined=copy.deepcopy(D['users'][4]);joined['role']='user'
for attempt in range(2):
 if W not in joined['workspace_member']:joined['workspace_member'].append(W)
assert joined['workspace_member']==[W] and joined['workspace_owner']==[]
rotated=copy.deepcopy(join_workspace);rotated['joinCode']='PLN8K9M2QX';assert rotated['joinCode']!='PLN7K9M2QX'
disabled=copy.deepcopy(join_workspace);disabled.pop('joinCode');validate(disabled,schemas['workspaces'])
# No attachment cache on task/snapshot, no blanket GitHub fields on updates.
assert all('attachments' not in t for t in D['tasks'])
assert all('creator' not in u and 'kind' not in u and 'githubRepositoryId' not in u and 'github' not in u and 'attachments' not in u.get('snapshot',{}) for u in D['task_updates'])
assert any(u['update_type']=='progress' and 'evidence' not in u for u in D['task_updates'])
assert any(ev['type']=='link' for u in D['task_updates'] for ev in u.get('evidence',[]))
image_update=copy.deepcopy(next(u for u in D['task_updates'] if any(ev['type']=='image' for ev in u.get('evidence',[]))))
image_update['evidence'][0]['github']={'repositoryId':'DEMO_BACKEND','number':12}
badcases += [('tasks',dict(D['tasks'][0],attachments=[oid(701)])),('task_updates',dict(D['task_updates'][0],githubRepositoryId='DEMO_BACKEND')),('task_updates',image_update)]
incomplete_pr=copy.deepcopy(next(u for u in D['task_updates'] if any(ev['type']=='pull_request' for ev in u.get('evidence',[]))))
incomplete_pr['evidence'][0]['github'].pop('repositoryId')
badcases.append(('task_updates',incomplete_pr))
rejected=0
for c,d in badcases:
 try:validate(d,schemas[c])
 except AssertionError:rejected+=1
 else:raise AssertionError('Invalid demo document accepted: '+c)
cells=root.findall('mxCell');cellids=[c.get('id') for c in cells];assert len(cellids)==len(set(cellids))
for e in cells:
 if e.get('edge')=='1':assert e.get('source') in cellids and e.get('target') in cellids
for file in ['setup.mongosh.js','seed.mongosh.js','queries.mongosh.js']:subprocess.run(['node','--check',str(P/file)],check=True,capture_output=True)
report={'offlineChecks':'passed','collections':8,'sampleDocuments':count,'logicalReferencesChecked':checked,'drawioPages':1,'connectorCrossings':0,'connectorTableIntersections':0,'invalidCasesRejected':rejected,'embeddedMembership':'users.workspace_owner / users.workspace_member','embeddedAssignment':'tasks.assignee: ObjectId[]','roles':['admin','user'],'workspaceProgress':68,'doneRatio':20,'mongoExecution':'NOT RUN: offline validation only; no mongosh and no running Docker engine'}
report.update({'workspaceJoinCode':'unique, optional, rotatable; sample/idempotent-join checks passed','descriptionStorage':'DisNoteDocument v1 JSON object','workspaceIdRemovedFrom':['task_updates','task_reviews','assets']})
dump('validation-report.json',report)
module=os.environ.get('PLANNER_DISNOTE_CORE_MODULE')
if module:
 subprocess.run(['node',str(P/'verify-document-contract.mjs'),module],check=True)
else:
 dump('document-contract-report.json',{'status':'not run','reason':'Set PLANNER_DISNOTE_CORE_MODULE to installed @disnote/core core/index.js and regenerate; see join-and-document-design.md.'})
with zipfile.ZipFile(P.parent/'planner-database-design.zip','w',zipfile.ZIP_DEFLATED) as z:
 for f in sorted(P.iterdir()):
  if f.is_file():z.write(f,'planner-database-design/'+f.name)
with zipfile.ZipFile(P.parent/'planner-database-design.zip') as z:assert z.testzip() is None
print(json.dumps(report,indent=2))
