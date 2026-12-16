// Asset Library - may chu luu kho asset (khong can thu vien ngoai, chi dung Node co san).
// Chay trong Docker tren portal deploy: phuc vu trang tool (index.html) va kho file o thu muc DATA_DIR.
'use strict';
const http = require('http');
const fs = require('fs');
const fsp = require('fs/promises');
const path = require('path');

const PORT = +process.env.PORT || 80;
const DATA = path.resolve(process.env.DATA_DIR || '/data');
const PAGE = process.env.PAGE_FILE || [path.join(__dirname, 'index.html'), path.join(__dirname, '..', 'app', 'index.html')].find(p => fs.existsSync(p)) || path.join(__dirname, 'index.html');   // trong Docker: ./index.html; khi chạy thử trên máy: ..\app\index.html
const MIME = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.gif': 'image/gif', '.svg': 'image/svg+xml', '.json': 'application/json; charset=utf-8', '.psd': 'application/octet-stream' };

fs.mkdirSync(DATA, { recursive: true });

// ---- duong dan an toan: khong cho thoat khoi DATA ----
function safe(rel) {
  rel = decodeURIComponent(rel || '').replace(/\\/g, '/');
  if (rel.includes('\0')) return null;
  const parts = rel.split('/').filter(Boolean);
  if (parts.some(p => p === '..' || p === '.')) return null;
  const full = path.resolve(DATA, ...parts);
  if (full !== DATA && !full.startsWith(DATA + path.sep)) return null;
  return { full, rel: parts.join('/') };
}

// ---- chi muc nhanh: gom moi file .json trong assets/<nhom>/ thanh mot lan tra ve ----
let indexCache = null, indexBuilding = null;
async function buildIndex() {
  const out = [], root = path.join(DATA, 'assets');
  let cats = []; try { cats = await fsp.readdir(root, { withFileTypes: true }); } catch { return out; }
  for (const c of cats) {
    if (!c.isDirectory()) continue;
    let files = []; try { files = await fsp.readdir(path.join(root, c.name)); } catch { continue; }
    const js = files.filter(f => f.endsWith('.json'));
    for (let i = 0; i < js.length; i += 64) {
      await Promise.all(js.slice(i, i + 64).map(async f => {
        try { out.push({ c: c.name, f: f.slice(0, -5), m: JSON.parse(await fsp.readFile(path.join(root, c.name, f), 'utf8')) }); } catch { }
      }));
    }
  }
  return out;
}
async function getIndex() {
  if (indexCache) return indexCache;
  if (!indexBuilding) indexBuilding = buildIndex().then(r => { indexCache = r; indexBuilding = null; return r; }, e => { indexBuilding = null; throw e; });
  return indexBuilding;
}
const touch = rel => { if (rel === 'assets' || rel.startsWith('assets/')) indexCache = null; };

function send(res, code, body, headers) {
  res.writeHead(code, Object.assign({ 'Cache-Control': 'no-cache' }, headers || {}));
  res.end(body);
}
const json = (res, code, obj) => send(res, code, JSON.stringify(obj), { 'Content-Type': 'application/json; charset=utf-8' });

async function handle(req, res) {
  const u = new URL(req.url, 'http://x'), p = u.pathname;

  if (p === '/' || p === '/index.html') {
    return send(res, 200, await fsp.readFile(PAGE), { 'Content-Type': 'text/html; charset=utf-8' });
  }
  if (p === '/api/ping') return json(res, 200, { storage: true, name: 'server' });

  if (p === '/api/index') {
    const idx = await getIndex();
    return json(res, 200, idx);
  }

  if (p === '/api/ls') {
    const s = safe(u.searchParams.get('p') || ''); if (!s) return json(res, 400, { error: 'bad path' });
    let ents; try { ents = await fsp.readdir(s.full, { withFileTypes: true }); } catch { return json(res, 404, { error: 'not found' }); }
    const out = [];
    for (const e of ents) {
      try { const st = await fsp.stat(path.join(s.full, e.name)); out.push({ n: e.name, k: e.isDirectory() ? 'd' : 'f', s: st.size, t: Math.round(st.mtimeMs) }); } catch { }
    }
    return json(res, 200, out);
  }

  if (p.startsWith('/lib/')) {
    const s = safe(p.slice(5)); if (!s || !s.rel) return json(res, 400, { error: 'bad path' });
    if (req.method === 'GET' || req.method === 'HEAD') {
      let st; try { st = await fsp.stat(s.full); } catch { return send(res, 404, 'not found'); }
      if (!st.isFile()) return send(res, 404, 'not found');
      const headers = { 'Content-Type': MIME[path.extname(s.full).toLowerCase()] || 'application/octet-stream', 'Content-Length': st.size, 'Last-Modified': st.mtime.toUTCString(), 'Cache-Control': 'no-cache' };
      const ims = req.headers['if-modified-since'];
      if (ims && Math.floor(st.mtimeMs / 1000) <= Math.floor(Date.parse(ims) / 1000)) { res.writeHead(304, headers); return res.end(); }
      res.writeHead(200, headers);
      if (req.method === 'HEAD') return res.end();
      return fs.createReadStream(s.full).on('error', () => res.destroy()).pipe(res);
    }
    if (req.method === 'PUT') {
      await fsp.mkdir(path.dirname(s.full), { recursive: true });
      const tmp = s.full + '.' + Math.random().toString(36).slice(2) + '.part';
      await new Promise((ok, bad) => {
        const w = fs.createWriteStream(tmp);
        req.pipe(w); w.on('finish', ok); w.on('error', bad); req.on('error', bad); req.on('aborted', () => bad(new Error('aborted')));
      }).catch(async e => { try { await fsp.unlink(tmp); } catch { } throw e; });
      await fsp.rename(tmp, s.full); touch(s.rel);
      return json(res, 201, { ok: true });
    }
    if (req.method === 'DELETE') {
      try { await fsp.rm(s.full, { recursive: u.searchParams.get('r') === '1', force: false }); } catch (e) { return json(res, e.code === 'ENOENT' ? 404 : 409, { error: e.code || 'fail' }); }
      touch(s.rel); return json(res, 200, { ok: true });
    }
    return json(res, 405, { error: 'method' });
  }
  return send(res, 404, 'not found');
}

http.createServer((req, res) => {
  handle(req, res).catch(e => { console.error(req.method, req.url, e); try { if (!res.headersSent) json(res, 500, { error: 'server' }); else res.destroy(); } catch { } });
}).listen(PORT, () => console.log('Asset Library server :' + PORT + '  data=' + DATA));
