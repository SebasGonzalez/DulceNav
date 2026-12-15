const FIELDS_ = ['invite_code','event_id','app_version','os','ram_bucket','screen','event_type'];
const HEADER_ = ['received_at_utc','tester_alias','event_id','app_version','os','ram_bucket','screen','event_type'];
const ALLOWED_ = {
  os: ['windows','android'],
  ram_bucket: ['unknown','under4','4to7','8to15','16plus'],
  screen: ['startup','navigation','downloads','settings','other'],
  event_type: ['startup_ok','navigation_ok','download_ok','settings_ok','error','other'],
};
function doGet() {
  return output_({ok:false,error:'method_not_allowed'});
}
function doPost(e) {
  const data = parse_(e);
  if (!data) return output_({ok:false,error:'invalid_report'});
  let lock;
  let locked = false;
  try {
    const props = PropertiesService.getScriptProperties();
    const digest = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256,
      data.invite_code, Utilities.Charset.UTF_8)
      .map(b => (b & 255).toString(16).padStart(2,'0')).join('');
    const invite = 'INVITE_' + digest;
    if (!alias_(props.getProperty(invite))) return output_({ok:false,error:'unauthorized'});
    lock = LockService.getScriptLock();
    locked = lock.tryLock(2000);
    if (!locked) return output_({ok:false,error:'busy'});
    const alias = alias_(props.getProperty(invite));
    if (!alias) return output_({ok:false,error:'unauthorized'});
    const id = props.getProperty('DIAGNOSTICS_SHEET_ID');
    if (!id) return output_({ok:false,error:'unavailable'});
    const rateKey = 'RATE_' + digest;
    const bucket = Math.floor(Date.now() / 3600000);
    const rate = (props.getProperty(rateKey) || '').split(':');
    const count = Number(rate[0]) === bucket ? Number(rate[1]) || 0 : 0;
    // Count retries too, so repeated requests cannot bypass the quota.
    if (count >= 20) return output_({ok:false,error:'rate_limit'});
    props.setProperty(rateKey, bucket + ':' + (count + 1));
    const sheet = SpreadsheetApp.openById(id).getSheetByName('DiagnosticsV1');
    if (!sheet || sheet.getRange(1,1,1,HEADER_.length).getValues()[0].join('|') !== HEADER_.join('|')) {
      return output_({ok:false,error:'unavailable'});
    }
    const last = sheet.getLastRow();
    if (last > 1 && sheet.getRange(2,3,last-1,1)
      .createTextFinder(data.event_id).matchEntireCell(true).matchCase(true).findNext()) {
      return output_({ok:true});
    }
    if (last >= 10001) return output_({ok:false,error:'unavailable'});
    sheet.appendRow([new Date().toISOString(),alias,data.event_id,data.app_version,data.os,
      data.ram_bucket,data.screen,data.event_type]);
    SpreadsheetApp.flush();
    return output_({ok:true});
  } catch (_) {
    return output_({ok:false,error:'unavailable'});
  } finally {
    if (locked) lock.releaseLock();
  }
}
function alias_(property) {
  const result = typeof property === 'string' && /^active:(tester_[a-z0-9]{3,12})$/.exec(property);
  return result ? result[1] : null;
}
function parse_(e) {
  const p = e && e.postData;
  if (!p || typeof p.contents !== 'string' || p.contents.length > 1024 ||
      !/^application\/json(?:\s*;|$)/i.test(p.type || '') ||
      (e.queryString || e.pathInfo)) return null;
  let value;
  try { value = JSON.parse(p.contents); } catch (_) { return null; }
  if (!value || Array.isArray(value) || typeof value !== 'object' ||
      Object.keys(value).length !== FIELDS_.length ||
      !FIELDS_.every(key => Object.prototype.hasOwnProperty.call(value,key) &&
         typeof value[key] === 'string')) return null;
  if (!/^[a-f0-9]{32,64}$/.test(value.invite_code) ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(value.event_id) ||
      !/^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}(?:-[a-z0-9][a-z0-9.-]{0,23})?(?:\+[a-z0-9][a-z0-9.-]{0,15})?$/.test(value.app_version) ||
      !Object.keys(ALLOWED_).every(key => ALLOWED_[key].includes(value[key]))) return null;
  return value;
}
function output_(value) {
  return ContentService.createTextOutput(JSON.stringify(value))
    .setMimeType(ContentService.MimeType.JSON);
}
