const assert = require('node:assert/strict');
const fs = require('node:fs');
const crypto = require('node:crypto');
const vm = require('node:vm');
const rows = [['received_at_utc','tester_alias','event_id','app_version','os','ram_bucket','screen','event_type']];
const digest = s => crypto.createHash('sha256').update(s).digest();
const code = 'ab'.repeat(32);
const codeB = 'cd'.repeat(32);
const invalidAliasCode = 'ef'.repeat(32);
const values = new Map([
  ['DIAGNOSTICS_SHEET_ID','mock'],
  ['INVITE_'+digest(code).toString('hex'),'active:tester_a01'],
  ['INVITE_'+digest(codeB).toString('hex'),'active:tester_b02'],
  ['INVITE_'+digest(invalidAliasCode).toString('hex'),'active:name@example.test'],
]);
let held = false;
const sheet = {
  getLastRow: () => rows.length,
  getRange: (r) => r === 1 ? {getValues: () => [rows[0]]} :
    {createTextFinder: id => ({matchEntireCell(){return this;},matchCase(){return this;},findNext(){return rows.slice(1).some(row=>row[2]===id);}})},
  appendRow: row => rows.push(row),
};
const ctx = vm.createContext({
  Utilities: {computeDigest: (_,s)=>[...digest(s)],DigestAlgorithm:{SHA_256:1},Charset:{UTF_8:1}},
  PropertiesService:{getScriptProperties:()=>({getProperty:k=>values.get(k),setProperty:(k,v)=>values.set(k,v)})},
  SpreadsheetApp:{openById:()=>({getSheetByName:()=>sheet}),flush(){}},
  LockService:{getScriptLock:()=>({tryLock(){assert.equal(held,false); held=true;return true;},releaseLock(){held=false;}})},
  ContentService:{MimeType:{JSON:1},createTextOutput:value=>({setMimeType:()=>JSON.parse(value)})},
});
vm.runInContext(fs.readFileSync(__dirname+'/Code.gs','utf8'),ctx);
const sample={invite_code:code,event_id:'12345678-1234-4abc-8abc-123456789abc',app_version:'1.8.2-alpha.2',os:'windows',ram_bucket:'4to7',screen:'navigation',event_type:'navigation_ok'};
const send = x => ctx.doPost({postData:{type:'application/json; charset=utf-8',contents:JSON.stringify(x)}});
assert.equal(ctx.doGet().error,'method_not_allowed');
assert.equal(send({...sample,invite_code:'bb'.repeat(32)}).error,'unauthorized');
assert.equal(send({...sample,screen:'unknown'}).error,'invalid_report');
assert.equal(send({...sample,extra:'example'}).error,'invalid_report');
assert.equal(send(sample).ok,true);
assert.equal(send(sample).ok,true);
assert.equal(rows.length,2);
assert.equal(rows[1].includes(code),false);
assert.equal(rows[1][1],'tester_a01');
const sampleB = {...sample, invite_code: codeB, event_id: '42345678-1234-4abc-8abc-123456789abc'};
assert.equal(send(sampleB).ok,true);
assert.deepEqual(rows.slice(1).map(row=>row[1]),['tester_a01','tester_b02']);
assert.equal(send({...sampleB,invite_code:invalidAliasCode}).error,'unauthorized');
assert.equal(rows.length,3);
for (let i=0;i<18;i++) assert.equal(send(sample).ok,true);
assert.equal(send(sample).error,'rate_limit');
values.delete('INVITE_'+digest(code).toString('hex'));
assert.equal(send(sample).error,'unauthorized');
assert.equal(rows.length,3);
assert.equal(held,false);
console.log('Pass: schema, authentication, write, retry deduplication, quota, revocation and lock release.');
