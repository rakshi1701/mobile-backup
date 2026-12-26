/// Single-page local Web UI for Phone Backup (USB/MTP).
/// Embedded as a Dart constant so compiled binaries need no external assets.
const String kDesktopBackupHtml = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Phone Backup (USB)</title>
<style>
  :root {
    --bg: #f4f6fa;
    --card: #ffffff;
    --text: #141c27;
    --muted: #596579;
    --border: #dde3ec;
    --accent: #0f766e;
    --accent-hover: #0d625b;
    --accent-soft: #e6f6f4;
    --accent-text: #ffffff;
    --ok-bg: #ecfdf3;
    --ok-border: #86efac;
    --ok-text: #14532d;
    --fail-bg: #fef2f2;
    --fail-border: #fca5a5;
    --fail-text: #7f1d1d;
    --warn-bg: #fffbeb;
    --warn-border: #fcd34d;
    --warn-text: #78350f;
    --subtle: #f1f4f9;
    --input-bg: #ffffff;
    --shadow: 0 1px 3px rgba(15, 23, 42, 0.06);
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #0e141b;
      --card: #161f29;
      --text: #edf2f7;
      --muted: #98a6b8;
      --border: #273344;
      --accent: #14b8a6;
      --accent-hover: #0d9488;
      --accent-soft: #102f2d;
      --accent-text: #04201d;
      --ok-bg: #0f291c;
      --ok-border: #1e6b43;
      --ok-text: #86efac;
      --fail-bg: #2c1416;
      --fail-border: #7f2930;
      --fail-text: #fca5a5;
      --warn-bg: #2b210d;
      --warn-border: #7a5c14;
      --warn-text: #fcd34d;
      --subtle: #1e2835;
      --input-bg: #111821;
      --shadow: none;
    }
  }
  * { box-sizing: border-box; }
  body {
    margin: 0;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Ubuntu, sans-serif;
    background: var(--bg);
    color: var(--text);
    line-height: 1.5;
  }
  .container {
    max-width: 1020px;
    margin: 0 auto;
    padding: 24px 20px 64px;
  }
  header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    margin-bottom: 22px;
    flex-wrap: wrap;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .logo {
    width: 42px;
    height: 42px;
    border-radius: 12px;
    background: var(--accent);
    color: var(--accent-text);
    display: grid;
    place-items: center;
    flex-shrink: 0;
  }
  h1 { font-size: 21px; margin: 0; letter-spacing: -0.01em; }
  .subtitle { font-size: 13px; color: var(--muted); margin: 2px 0 0; }
  .card {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 14px;
    padding: 20px;
    margin-bottom: 16px;
    box-shadow: var(--shadow);
  }
  .step-title {
    display: flex;
    align-items: center;
    gap: 10px;
    margin: 0 0 6px;
    font-size: 16px;
  }
  .step-num {
    width: 24px;
    height: 24px;
    border-radius: 999px;
    background: var(--accent-soft);
    color: var(--accent);
    display: inline-grid;
    place-items: center;
    font-size: 12px;
    font-weight: 700;
  }
  .hint { font-size: 13px; color: var(--muted); margin: 0 0 14px; }
  .row { display: flex; gap: 10px; align-items: center; flex-wrap: wrap; }
  .row-between { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
  input[type="text"], select {
    flex: 1 1 280px;
    min-width: 0;
    padding: 9px 12px;
    font-size: 14px;
    border: 1px solid var(--border);
    border-radius: 8px;
    background: var(--input-bg);
    color: var(--text);
  }
  input[type="text"].mono { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 13px; }
  input[type="text"]:focus, select:focus {
    outline: 2px solid var(--accent);
    outline-offset: -1px;
    border-color: transparent;
  }
  button {
    padding: 9px 15px;
    font-size: 14px;
    font-weight: 600;
    border-radius: 8px;
    border: 1px solid var(--border);
    background: var(--subtle);
    color: var(--text);
    cursor: pointer;
    white-space: nowrap;
  }
  button:hover:not(:disabled) { opacity: 0.92; }
  button:disabled { opacity: 0.45; cursor: not-allowed; }
  button.primary {
    background: var(--accent);
    border-color: var(--accent);
    color: var(--accent-text);
  }
  button.primary:hover:not(:disabled) { background: var(--accent-hover); }
  button.danger {
    background: var(--fail-bg);
    border-color: var(--fail-border);
    color: var(--fail-text);
  }
  button.ghost {
    background: transparent;
    color: var(--muted);
    font-weight: 500;
    font-size: 13px;
    padding: 6px 10px;
  }
  .devices-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
    gap: 10px;
    margin-bottom: 12px;
  }
  .device-btn {
    text-align: left;
    padding: 12px 14px;
    border-radius: 10px;
    border: 1px solid var(--border);
    background: var(--subtle);
    cursor: pointer;
    display: flex;
    flex-direction: column;
    gap: 3px;
    width: 100%;
    white-space: normal;
  }
  .device-btn.active {
    border-color: var(--accent);
    background: var(--accent-soft);
  }
  .device-name { font-weight: 700; font-size: 14px; }
  .device-sub { font-size: 12px; color: var(--muted); word-break: break-all; }
  .cat-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(170px, 1fr));
    gap: 10px;
    margin-bottom: 16px;
  }
  .cat-card {
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 12px;
    background: var(--subtle);
    cursor: pointer;
    transition: border-color 0.12s ease, background 0.12s ease;
  }
  .cat-card.active {
    border-color: var(--accent);
    background: var(--accent-soft);
  }
  .cat-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    font-weight: 700;
    font-size: 14px;
  }
  .cat-head label {
    display: flex;
    align-items: center;
    gap: 7px;
    cursor: pointer;
  }
  .cat-meta { font-size: 12px; color: var(--muted); margin-top: 6px; }
  .cat-selected { font-size: 12px; color: var(--accent); font-weight: 600; margin-top: 2px; }
  .browser-split {
    display: grid;
    grid-template-columns: 240px 1fr;
    gap: 12px;
    align-items: start;
  }
  @media (max-width: 720px) {
    .browser-split { grid-template-columns: 1fr; }
  }
  .folder-panel {
    border: 1px solid var(--border);
    border-radius: 10px;
    max-height: 360px;
    overflow-y: auto;
    background: var(--input-bg);
  }
  .folder-item {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 10px;
    border-bottom: 1px solid var(--border);
    font-size: 13px;
    cursor: pointer;
  }
  .folder-item:last-child { border-bottom: none; }
  .folder-item.active { background: var(--accent-soft); }
  .folder-item .fname {
    flex: 1;
    min-width: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }
  .folder-item .fcount { font-size: 11px; color: var(--muted); }
  .file-panel {
    border: 1px solid var(--border);
    border-radius: 10px;
    background: var(--input-bg);
    overflow: hidden;
  }
  .file-toolbar {
    padding: 10px;
    background: var(--subtle);
    border-bottom: 1px solid var(--border);
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
    align-items: center;
  }
  .file-toolbar input[type="text"] { flex: 1 1 160px; padding: 6px 10px; font-size: 13px; }
  .file-toolbar button { padding: 6px 10px; font-size: 12px; }
  .file-list { max-height: 310px; overflow-y: auto; }
  table { width: 100%; border-collapse: collapse; font-size: 13px; }
  th, td {
    text-align: left;
    padding: 7px 10px;
    border-bottom: 1px solid var(--border);
  }
  tr:last-child td { border-bottom: none; }
  th { font-size: 11px; text-transform: uppercase; color: var(--muted); background: var(--subtle); position: sticky; top: 0; }
  td.name-cell { word-break: break-word; font-weight: 500; }
  td.sub-cell { font-size: 11px; color: var(--muted); font-family: ui-monospace, SFMono-Regular, Menlo, monospace; }
  td.size-cell { white-space: nowrap; text-align: right; color: var(--muted); }
  .pager {
    padding: 8px 10px;
    border-top: 1px solid var(--border);
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 12px;
    color: var(--muted);
    background: var(--subtle);
  }
  .pager button { padding: 4px 10px; font-size: 12px; }
  .check-label { display: inline-flex; align-items: center; gap: 7px; font-size: 13px; color: var(--muted); cursor: pointer; }
  .progress-wrap { margin-top: 14px; }
  .bar-bg { height: 10px; background: var(--subtle); border-radius: 999px; overflow: hidden; }
  .bar-fill { height: 100%; width: 0%; background: var(--accent); transition: width 0.15s ease; }
  .bar-fill.indeterminate { width: 35%; animation: slide 1.2s infinite ease-in-out; }
  @keyframes slide {
    0% { margin-left: 0%; }
    50% { margin-left: 65%; }
    100% { margin-left: 0%; }
  }
  .progress-meta {
    display: flex;
    justify-content: space-between;
    gap: 12px;
    font-size: 12px;
    color: var(--muted);
    margin-top: 6px;
  }
  .progress-path { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; }
  .banner {
    padding: 12px 14px;
    border-radius: 10px;
    border: 1px solid transparent;
    font-size: 14px;
    font-weight: 600;
    margin-top: 12px;
  }
  .banner small { display: block; font-weight: 400; margin-top: 3px; opacity: 0.92; }
  .banner.ok { background: var(--ok-bg); border-color: var(--ok-border); color: var(--ok-text); }
  .banner.fail { background: var(--fail-bg); border-color: var(--fail-border); color: var(--fail-text); }
  .banner.warn { background: var(--warn-bg); border-color: var(--warn-border); color: var(--warn-text); }
  .stats {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(120px, 1fr));
    gap: 10px;
    margin-top: 12px;
  }
  .stat { background: var(--subtle); border-radius: 10px; padding: 10px 12px; }
  .stat .label { font-size: 12px; color: var(--muted); }
  .stat .val { font-size: 19px; font-weight: 700; margin-top: 2px; }
  details.issue-group {
    border: 1px solid var(--border);
    border-radius: 10px;
    margin-top: 10px;
    overflow: hidden;
  }
  details.issue-group summary {
    padding: 9px 12px;
    cursor: pointer;
    font-size: 13px;
    font-weight: 600;
    background: var(--subtle);
  }
  details.issue-group ul {
    margin: 0;
    padding: 8px 14px 8px 28px;
    max-height: 220px;
    overflow-y: auto;
    font-size: 12px;
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  }
  details.issue-group li { margin: 3px 0; word-break: break-all; }
  .selection-summary {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 10px 14px;
    background: var(--accent-soft);
    border: 1px solid var(--accent);
    border-radius: 10px;
    font-size: 13px;
    font-weight: 600;
    margin-top: 12px;
    flex-wrap: wrap;
    gap: 8px;
  }
  .hidden { display: none !important; }
</style>
</head>
<body>
<div class="container">
  <header>
    <div class="brand">
      <div class="logo" aria-hidden="true">
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
          <rect x="6" y="2" width="12" height="20" rx="2.5"/>
          <path d="M12 18h.01"/>
          <path d="M9.5 10.5 11.2 12l3.5-3.5"/>
        </svg>
      </div>
      <div>
        <h1>Phone Backup (USB)</h1>
        <p class="subtitle">Connect Android via USB &middot; Scan &middot; Separate &middot; Select &middot; Read-only on phone</p>
      </div>
    </div>
    <button id="quitBtn" class="ghost" type="button">Quit App</button>
  </header>

  <!-- Step 1: Device & Scan -->
  <section class="card">
    <div class="row-between">
      <h2 class="step-title"><span class="step-num">1</span> Connect &amp; Scan Android Device</h2>
      <button id="refreshDevicesBtn" type="button">Refresh Devices</button>
    </div>
    <p class="hint">Plug in your phone, unlock it, and choose <strong>File Transfer (MTP)</strong>. Source files are only ever read — never modified or deleted.</p>

    <div id="devicesList" class="devices-grid"></div>
    <div id="noDeviceBanner" class="banner warn hidden">
      No Android MTP device detected yet.
      <small>Connect your phone with USB, grant File Transfer permission on the phone screen, then click <strong>Refresh Devices</strong> — or browse to any folder below.</small>
    </div>

    <div class="row" style="margin-top: 12px;">
      <input id="sourceInput" class="mono" type="text" placeholder="/run/user/1000/gvfs/mtp:.../Internal storage" autocomplete="off" spellcheck="false">
      <button id="browseSourceBtn" type="button">Choose Folder&hellip;</button>
      <button id="scanBtn" class="primary" type="button">Scan Phone</button>
      <button id="cancelScanBtn" class="danger hidden" type="button">Cancel Scan</button>
    </div>
    <div style="margin-top: 10px;">
      <label class="check-label">
        <input id="includeHiddenChk" type="checkbox">
        Include hidden folders (names starting with <code>.</code>)
      </label>
    </div>

    <div id="scanError" class="banner fail hidden" role="alert"></div>
    <div id="scanProgress" class="progress-wrap hidden" aria-live="polite">
      <div class="bar-bg"><div class="bar-fill indeterminate"></div></div>
      <div class="progress-meta">
        <span id="scanProgressPath" class="progress-path">Scanning&hellip;</span>
        <span id="scanProgressCount">0 files</span>
      </div>
    </div>
    <div id="scanSummaryBanner" class="banner ok hidden"></div>
    <div id="scanUnreadableWrap"></div>
  </section>

  <!-- Step 2: Separate & Select -->
  <section id="selectCard" class="card hidden">
    <div class="row-between" style="margin-bottom: 10px;">
      <h2 class="step-title" style="margin:0;"><span class="step-num">2</span> Select Files to Back Up</h2>
      <div class="row">
        <button id="selectMainBtn" type="button">Select Main Categories</button>
        <button id="clearAllBtn" type="button">Clear All</button>
      </div>
    </div>
    <p class="hint">Files are automatically separated into <strong>Images</strong>, <strong>Videos</strong>, <strong>Documents</strong>, <strong>Contacts</strong> (<code>.vcf</code>/<code>.vcard</code>), plus <strong>Audio</strong> and <strong>Other</strong>. Click a category to browse folders or pick individual files.</p>
    <p id="contactsTip" class="hint hidden" style="margin-top:-6px;">Tip: Android does not share the live Contacts database over USB/MTP. To include all contacts, export them once on your phone (<strong>Contacts app &rarr; Settings &rarr; Export to file</strong> as <code>.vcf</code>), then click <strong>Scan Phone</strong> again.</p>

    <div id="categoryGrid" class="cat-grid"></div>

    <div class="browser-split">
      <div id="folderPanel" class="folder-panel"></div>
      <div class="file-panel">
        <div class="file-toolbar">
          <input id="searchInput" type="text" placeholder="Filter filenames in this category…" autocomplete="off">
          <button id="selectCatBtn" type="button">Select category</button>
          <button id="clearCatBtn" type="button">Clear category</button>
        </div>
        <div class="file-list">
          <table>
            <thead>
              <tr>
                <th style="width: 34px;"></th>
                <th>File</th>
                <th style="width: 96px; text-align:right;">Size</th>
              </tr>
            </thead>
            <tbody id="fileTableBody"></tbody>
          </table>
        </div>
        <div class="pager">
          <span id="pagerInfo">0 files</span>
          <div class="row" style="gap:6px;">
            <button id="prevPageBtn" type="button">Prev</button>
            <button id="nextPageBtn" type="button">Next</button>
          </div>
        </div>
      </div>
    </div>

    <div class="selection-summary">
      <span id="selectionSummaryText">0 files selected (0 B)</span>
      <span id="selectionHint" style="font-weight:400; color:var(--muted);">Ready for Step 3</span>
    </div>
  </section>

  <!-- Step 3: Destination & Backup -->
  <section id="backupCard" class="card hidden">
    <h2 class="step-title"><span class="step-num">3</span> Choose Destination &amp; Start Backup</h2>
    <p class="hint">Copies selected files with SHA-256 verification and writes a safe <code>manifest.json</code>. Never overwrites existing different files.</p>

    <div class="row">
      <input id="destInput" class="mono" type="text" placeholder="/home/you/PhoneBackup" autocomplete="off" spellcheck="false">
      <button id="browseDestBtn" type="button">Browse&hellip;</button>
      <button id="startBackupBtn" class="primary" type="button">Start Backup</button>
      <button id="cancelBackupBtn" class="danger hidden" type="button">Cancel</button>
    </div>

    <div class="row" style="margin-top: 12px; gap: 18px;">
      <label class="check-label">
        Layout:
        <select id="layoutSelect" style="flex:0 0 auto; padding:6px 10px; font-size:13px;">
          <option value="preserve">Keep original phone folders</option>
          <option value="category">Group into Images / Videos / Documents</option>
        </select>
      </label>
      <label class="check-label">
        <input id="verifyChk" type="checkbox" checked>
        Verify SHA-256 after copying
      </label>
      <span id="freeSpaceLabel" style="font-size:12px; color:var(--muted);"></span>
    </div>

    <div id="backupError" class="banner fail hidden" role="alert"></div>
    <div id="backupProgress" class="progress-wrap hidden" aria-live="polite">
      <div class="bar-bg"><div id="backupBarFill" class="bar-fill"></div></div>
      <div class="progress-meta">
        <span id="backupProgressPath" class="progress-path">Preparing&hellip;</span>
        <span id="backupProgressCount">0 / 0</span>
      </div>
    </div>

    <div id="backupResultWrap" class="hidden">
      <div id="backupResultBanner" class="banner"></div>
      <div id="backupStatsGrid" class="stats"></div>
      <div id="backupIssuesWrap"></div>
    </div>
  </section>
</div>

<script>
(() => {
  const params = new URLSearchParams(window.location.search);
  const TOKEN = params.get('token') || '';
  const PAGE_SIZE = 100;

  let pollTimer = null;
  let lastScanSeq = -1;
  let lastBackupSeq = -1;
  let activeCategory = 'images';
  let activeFolder = null; // null = all folders in category
  let searchQuery = '';
  let pageOffset = 0;
  let currentState = null;

  const $ = (id) => document.getElementById(id);
  const devicesList = $('devicesList');
  const noDeviceBanner = $('noDeviceBanner');
  const sourceInput = $('sourceInput');
  const includeHiddenChk = $('includeHiddenChk');
  const scanBtn = $('scanBtn');
  const cancelScanBtn = $('cancelScanBtn');
  const refreshDevicesBtn = $('refreshDevicesBtn');
  const browseSourceBtn = $('browseSourceBtn');
  const scanError = $('scanError');
  const scanProgress = $('scanProgress');
  const scanProgressPath = $('scanProgressPath');
  const scanProgressCount = $('scanProgressCount');
  const scanSummaryBanner = $('scanSummaryBanner');
  const scanUnreadableWrap = $('scanUnreadableWrap');

  const selectCard = $('selectCard');
  const categoryGrid = $('categoryGrid');
  const folderPanel = $('folderPanel');
  const searchInput = $('searchInput');
  const fileTableBody = $('fileTableBody');
  const pagerInfo = $('pagerInfo');
  const prevPageBtn = $('prevPageBtn');
  const nextPageBtn = $('nextPageBtn');
  const selectionSummaryText = $('selectionSummaryText');

  const backupCard = $('backupCard');
  const destInput = $('destInput');
  const browseDestBtn = $('browseDestBtn');
  const startBackupBtn = $('startBackupBtn');
  const cancelBackupBtn = $('cancelBackupBtn');
  const layoutSelect = $('layoutSelect');
  const verifyChk = $('verifyChk');
  const freeSpaceLabel = $('freeSpaceLabel');
  const backupError = $('backupError');
  const backupProgress = $('backupProgress');
  const backupBarFill = $('backupBarFill');
  const backupProgressPath = $('backupProgressPath');
  const backupProgressCount = $('backupProgressCount');
  const backupResultWrap = $('backupResultWrap');
  const backupResultBanner = $('backupResultBanner');
  const backupStatsGrid = $('backupStatsGrid');
  const backupIssuesWrap = $('backupIssuesWrap');

  function fmtBytes(b) {
    if (!b || b <= 0) return '0 B';
    if (b < 1024) return b + ' B';
    if (b < 1024 * 1024) return (b / 1024).toFixed(1) + ' KB';
    if (b < 1024 * 1024 * 1024) return (b / (1024 * 1024)).toFixed(1) + ' MB';
    return (b / (1024 * 1024 * 1024)).toFixed(2) + ' GB';
  }

  function showBanner(el, type, text, sub) {
    if (!text) {
      el.classList.add('hidden');
      el.textContent = '';
      return;
    }
    el.className = 'banner ' + type;
    el.textContent = text;
    if (sub) {
      const s = document.createElement('small');
      s.textContent = sub;
      el.appendChild(s);
    }
  }

  async function api(path, options = {}) {
    const res = await fetch(path, {
      ...options,
      headers: {
        'X-Session-Token': TOKEN,
        ...(options.body ? { 'Content-Type': 'application/json' } : {}),
        ...(options.headers || {}),
      },
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(data.error || ('Request failed (' + res.status + ')'));
    return data;
  }

  function renderDevices(devices) {
    devicesList.innerHTML = '';
    if (!devices || devices.length === 0) {
      noDeviceBanner.classList.remove('hidden');
      return;
    }
    noDeviceBanner.classList.add('hidden');
    for (const d of devices) {
      const targets = (d.storageRoots && d.storageRoots.length > 0)
        ? d.storageRoots.map((s) => ({ label: d.name + ' — ' + s, path: d.rootPath + '/' + s }))
        : [{ label: d.name, path: d.rootPath }];
      for (const t of targets) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'device-btn' + (sourceInput.value === t.path ? ' active' : '');
        const name = document.createElement('span');
        name.className = 'device-name';
        name.textContent = t.label;
        const sub = document.createElement('span');
        sub.className = 'device-sub';
        sub.textContent = t.path;
        btn.append(name, sub);
        btn.addEventListener('click', () => {
          sourceInput.value = t.path;
          renderDevices(devices);
        });
        devicesList.appendChild(btn);
      }
    }
    if (!sourceInput.value && devices[0]) {
      const first = devices[0];
      sourceInput.value = (first.storageRoots && first.storageRoots.length > 0)
        ? first.rootPath + '/' + first.storageRoots[0]
        : first.rootPath;
      renderDevices(devices);
    }
  }

  function renderCategories(categories) {
    categoryGrid.innerHTML = '';
    for (const c of categories) {
      const card = document.createElement('div');
      card.className = 'cat-card' + (c.id === activeCategory ? ' active' : '');

      const head = document.createElement('div');
      head.className = 'cat-head';
      const label = document.createElement('label');
      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.checked = c.totalCount > 0 && c.selectedCount === c.totalCount;
      cb.indeterminate = c.selectedCount > 0 && c.selectedCount < c.totalCount;
      cb.disabled = c.totalCount === 0 || (currentState && currentState.backupRunning);
      cb.addEventListener('click', (e) => e.stopPropagation());
      cb.addEventListener('change', async () => {
        await updateSelection({ action: 'category', category: c.id, selected: cb.checked });
      });
      const title = document.createElement('span');
      title.textContent = c.label;
      label.append(cb, title);
      head.appendChild(label);

      const meta = document.createElement('div');
      meta.className = 'cat-meta';
      meta.textContent = c.totalCount + ' files · ' + fmtBytes(c.totalBytes);

      const sel = document.createElement('div');
      sel.className = 'cat-selected';
      sel.textContent = c.selectedCount + ' selected (' + fmtBytes(c.selectedBytes) + ')';

      card.append(head, meta, sel);
      card.addEventListener('click', () => {
        activeCategory = c.id;
        activeFolder = null;
        pageOffset = 0;
        renderCategories(categories);
        loadFoldersAndFiles();
      });
      categoryGrid.appendChild(card);
    }
  }

  function renderIssueList(container, title, items, openByDefault) {
    if (!items || items.length === 0) return;
    const details = document.createElement('details');
    details.className = 'issue-group';
    if (openByDefault) details.open = true;
    const summary = document.createElement('summary');
    summary.textContent = title + ' (' + items.length + ')';
    const ul = document.createElement('ul');
    for (const item of items) {
      const li = document.createElement('li');
      li.textContent = item;
      ul.appendChild(li);
    }
    details.append(summary, ul);
    container.appendChild(details);
  }

  function renderBackupResult(r) {
    backupResultWrap.classList.remove('hidden');
    backupIssuesWrap.innerHTML = '';

    if (r.fatalError) {
      showBanner(backupResultBanner, 'fail', 'Backup failed', r.fatalError);
      backupStatsGrid.innerHTML = '';
      return;
    }

    if (r.cancelled) {
      showBanner(backupResultBanner, 'warn', 'Backup cancelled', 'Already-copied verified files were kept safely.');
    } else if (r.isOk) {
      showBanner(
        backupResultBanner,
        'ok',
        'Backup complete' + (r.verified ? ' and SHA-256 verified' : ''),
        'Saved to ' + r.destination + (r.manifestWritten ? ' with manifest.json.' : '.')
      );
    } else {
      showBanner(
        backupResultBanner,
        'fail',
        'Backup finished with issues',
        'Check failed items, conflicts, or manifest status below.'
      );
    }

    const metrics = [
      ['Copied', r.copied],
      ['Already backed up', r.skippedAlreadyBackedUp],
      ['Conflicts', (r.conflicts || []).length],
      ['Failed', (r.failed || []).length],
      ['Total processed', fmtBytes(r.totalBytesCopied)],
      ['manifest.json', r.manifestWritten ? 'Written' : (r.manifestError ? 'Error' : 'Skipped')],
    ];
    backupStatsGrid.innerHTML = '';
    for (const [label, value] of metrics) {
      const box = document.createElement('div');
      box.className = 'stat';
      const l = document.createElement('div');
      l.className = 'label';
      l.textContent = label;
      const v = document.createElement('div');
      v.className = 'val';
      v.textContent = String(value);
      box.append(l, v);
      backupStatsGrid.appendChild(box);
    }

    if (r.manifestError) {
      renderIssueList(backupIssuesWrap, 'Manifest error', [r.manifestError], true);
    }
    renderIssueList(backupIssuesWrap, 'Conflicts (not overwritten)', r.conflicts, true);
    renderIssueList(backupIssuesWrap, 'Failed files', r.failed, true);
  }

  async function loadFoldersAndFiles() {
    if (!currentState || !currentState.hasScan) return;
    $('contactsTip').classList.toggle('hidden', activeCategory !== 'contacts');
    const foldersData = await api('/api/folders?category=' + encodeURIComponent(activeCategory));
    folderPanel.innerHTML = '';

    const allRow = document.createElement('div');
    allRow.className = 'folder-item' + (activeFolder === null ? ' active' : '');
    const allName = document.createElement('span');
    allName.className = 'fname';
    allName.textContent = 'All folders';
    const allCount = document.createElement('span');
    allCount.className = 'fcount';
    allCount.textContent = foldersData.totalCount;
    allRow.append(allName, allCount);
    allRow.addEventListener('click', () => {
      activeFolder = null;
      pageOffset = 0;
      loadFoldersAndFiles();
    });
    folderPanel.appendChild(allRow);

    for (const f of foldersData.folders) {
      const row = document.createElement('div');
      row.className = 'folder-item' + (activeFolder === f.folder ? ' active' : '');
      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.checked = f.totalCount > 0 && f.selectedCount === f.totalCount;
      cb.indeterminate = f.selectedCount > 0 && f.selectedCount < f.totalCount;
      cb.addEventListener('click', (e) => e.stopPropagation());
      cb.addEventListener('change', async () => {
        await updateSelection({
          action: 'folder',
          category: activeCategory,
          folder: f.folder,
          selected: cb.checked,
        });
      });
      const name = document.createElement('span');
      name.className = 'fname';
      name.title = f.folder || '(root)';
      name.textContent = f.folder || '(root)';
      const cnt = document.createElement('span');
      cnt.className = 'fcount';
      cnt.textContent = f.selectedCount + '/' + f.totalCount;
      row.append(cb, name, cnt);
      row.addEventListener('click', () => {
        activeFolder = f.folder;
        pageOffset = 0;
        loadFoldersAndFiles();
      });
      folderPanel.appendChild(row);
    }

    await loadFiles();
  }

  async function loadFiles() {
    if (!currentState || !currentState.hasScan) return;
    const qs = new URLSearchParams({
      category: activeCategory,
      offset: String(pageOffset),
      limit: String(PAGE_SIZE),
    });
    if (activeFolder !== null) qs.set('folder', activeFolder);
    if (searchQuery) qs.set('query', searchQuery);

    const data = await api('/api/files?' + qs.toString());
    fileTableBody.innerHTML = '';

    if (data.files.length === 0) {
      const tr = document.createElement('tr');
      const td = document.createElement('td');
      td.colSpan = 3;
      td.style.color = 'var(--muted)';
      td.style.padding = '18px 12px';
      td.textContent = 'No files match this filter.';
      tr.appendChild(td);
      fileTableBody.appendChild(tr);
    } else {
      for (const f of data.files) {
        const tr = document.createElement('tr');
        const tdCheck = document.createElement('td');
        const cb = document.createElement('input');
        cb.type = 'checkbox';
        cb.checked = f.selected;
        cb.addEventListener('change', async () => {
          await updateSelection({ action: 'files', paths: [f.relativePath], selected: cb.checked });
        });
        tdCheck.appendChild(cb);

        const tdName = document.createElement('td');
        const nameDiv = document.createElement('div');
        nameDiv.className = 'name-cell';
        nameDiv.textContent = f.name;
        const folderDiv = document.createElement('div');
        folderDiv.className = 'sub-cell';
        folderDiv.textContent = f.folder || '(root)';
        tdName.append(nameDiv, folderDiv);

        const tdSize = document.createElement('td');
        tdSize.className = 'size-cell';
        tdSize.textContent = fmtBytes(f.size);

        tr.append(tdCheck, tdName, tdSize);
        fileTableBody.appendChild(tr);
      }
    }

    const start = data.total === 0 ? 0 : pageOffset + 1;
    const end = Math.min(data.total, pageOffset + data.files.length);
    pagerInfo.textContent = 'Showing ' + start + '–' + end + ' of ' + data.total;
    prevPageBtn.disabled = pageOffset === 0;
    nextPageBtn.disabled = pageOffset + PAGE_SIZE >= data.total;
  }

  async function updateSelection(payload) {
    try {
      await api('/api/selection', {
        method: 'POST',
        body: JSON.stringify(payload),
      });
      await refreshState();
      await loadFoldersAndFiles();
    } catch (err) {
      showBanner(scanError, 'fail', err.message);
    }
  }

  function applyState(state) {
    currentState = state;
    renderDevices(state.devices || []);

    const busyScan = Boolean(state.scanRunning);
    const busyBackup = Boolean(state.backupRunning);

    scanBtn.disabled = busyScan || busyBackup;
    browseSourceBtn.disabled = busyScan || busyBackup;
    refreshDevicesBtn.disabled = busyScan || busyBackup;
    cancelScanBtn.classList.toggle('hidden', !busyScan);
    scanProgress.classList.toggle('hidden', !busyScan);
    if (busyScan) {
      scanProgressPath.textContent = state.scanProgress.folder || 'Scanning…';
      scanProgressCount.textContent =
        state.scanProgress.count + ' files · ' + fmtBytes(state.scanProgress.bytes);
    }

    startBackupBtn.disabled = busyScan || busyBackup || state.selectedCount === 0;
    browseDestBtn.disabled = busyBackup;
    cancelBackupBtn.classList.toggle('hidden', !busyBackup);
    backupProgress.classList.toggle('hidden', !busyBackup);
    if (busyBackup) {
      const bp = state.backupProgress;
      const pct = bp.totalBytes > 0
        ? Math.min(100, Math.round((bp.bytesCopied / bp.totalBytes) * 100))
        : (bp.totalFiles > 0 ? Math.round((bp.currentFile / bp.totalFiles) * 100) : 0);
      backupBarFill.style.width = pct + '%';
      const label = bp.phase === 'verifying' ? 'Verifying: '
        : bp.phase === 'manifest' ? 'Writing: '
        : 'Copying: ';
      backupProgressPath.textContent = label + (bp.currentPath || '');
      backupProgressCount.textContent =
        bp.currentFile + '/' + bp.totalFiles + ' · ' + fmtBytes(bp.bytesCopied) + ' / ' + fmtBytes(bp.totalBytes);
    }

    if (state.hasScan) {
      selectCard.classList.remove('hidden');
      backupCard.classList.remove('hidden');
      renderCategories(state.categories || []);
      selectionSummaryText.textContent =
        state.selectedCount + ' file(s) selected (' + fmtBytes(state.selectedBytes) + ')';

      if (state.scanSeq !== lastScanSeq && !busyScan) {
        lastScanSeq = state.scanSeq;
        const unreadableCount = (state.scanUnreadable || []).length;
        const cancelledNote = state.scanCancelled ? ' (scan cancelled early)' : '';
        showBanner(
          scanSummaryBanner,
          unreadableCount > 0 || state.scanCancelled ? 'warn' : 'ok',
          'Found ' + state.totalFiles + ' files (' + fmtBytes(state.totalBytes) + ')' + cancelledNote,
          unreadableCount > 0
            ? unreadableCount + ' item(s) could not be read. Images, Videos, Documents, and Contacts are pre-selected below.'
            : 'Images, Videos, Documents, and Contacts are pre-selected below.'
        );
        scanUnreadableWrap.innerHTML = '';
        renderIssueList(scanUnreadableWrap, 'Unreadable items during scan', state.scanUnreadable, false);
        activeFolder = null;
        pageOffset = 0;
        loadFoldersAndFiles();
      }
    }

    if (state.backupResult && state.backupSeq !== lastBackupSeq && !busyBackup) {
      lastBackupSeq = state.backupSeq;
      renderBackupResult(state.backupResult);
    }

    if (busyScan || busyBackup) {
      ensurePolling();
    } else if (pollTimer) {
      clearInterval(pollTimer);
      pollTimer = null;
    }
  }

  function ensurePolling() {
    if (pollTimer) return;
    pollTimer = setInterval(async () => {
      try {
        await refreshState();
      } catch (_) {
        clearInterval(pollTimer);
        pollTimer = null;
        showBanner(scanError, 'fail', 'Lost connection to the local Phone Backup app.');
      }
    }, 300);
  }

  async function refreshState() {
    const state = await api('/api/state');
    applyState(state);
  }

  async function checkFreeSpace(path) {
    if (!path || !path.trim()) {
      freeSpaceLabel.textContent = '';
      return;
    }
    try {
      const data = await api('/api/free-space', {
        method: 'POST',
        body: JSON.stringify({ path: path.trim() }),
      });
      freeSpaceLabel.textContent = (data.availableBytes != null)
        ? 'Free space: ' + fmtBytes(data.availableBytes)
        : '';
    } catch (_) {
      freeSpaceLabel.textContent = '';
    }
  }

  refreshDevicesBtn.addEventListener('click', async () => {
    showBanner(scanError, 'fail', '');
    try {
      await api('/api/devices/refresh', { method: 'POST' });
      await refreshState();
    } catch (err) {
      showBanner(scanError, 'fail', err.message);
    }
  });

  browseSourceBtn.addEventListener('click', async () => {
    showBanner(scanError, 'fail', '');
    try {
      const data = await api('/api/pick-folder', {
        method: 'POST',
        body: JSON.stringify({ title: 'Select Android Device or Source Folder' }),
      });
      if (data.path) {
        sourceInput.value = data.path;
      }
    } catch (err) {
      showBanner(scanError, 'fail', err.message);
    }
  });

  scanBtn.addEventListener('click', async () => {
    showBanner(scanError, 'fail', '');
    const src = sourceInput.value.trim();
    if (!src) {
      showBanner(scanError, 'fail', 'Connect your phone and click Refresh Devices, or choose a folder first.');
      return;
    }
    try {
      await api('/api/scan', {
        method: 'POST',
        body: JSON.stringify({ sourcePath: src, includeHidden: includeHiddenChk.checked }),
      });
      await refreshState();
    } catch (err) {
      showBanner(scanError, 'fail', err.message);
    }
  });

  cancelScanBtn.addEventListener('click', async () => {
    await api('/api/scan/cancel', { method: 'POST' }).catch(() => {});
  });

  $('selectMainBtn').addEventListener('click', async () => {
    await updateSelection({ action: 'main' });
  });

  $('clearAllBtn').addEventListener('click', async () => {
    await updateSelection({ action: 'all', selected: false });
  });

  $('selectCatBtn').addEventListener('click', async () => {
    await updateSelection({ action: 'category', category: activeCategory, selected: true });
  });

  $('clearCatBtn').addEventListener('click', async () => {
    await updateSelection({ action: 'category', category: activeCategory, selected: false });
  });

  let searchTimer = null;
  searchInput.addEventListener('input', () => {
    clearTimeout(searchTimer);
    searchTimer = setTimeout(() => {
      searchQuery = searchInput.value.trim();
      pageOffset = 0;
      loadFiles();
    }, 200);
  });

  prevPageBtn.addEventListener('click', () => {
    pageOffset = Math.max(0, pageOffset - PAGE_SIZE);
    loadFiles();
  });

  nextPageBtn.addEventListener('click', () => {
    pageOffset += PAGE_SIZE;
    loadFiles();
  });

  browseDestBtn.addEventListener('click', async () => {
    showBanner(backupError, 'fail', '');
    try {
      const data = await api('/api/pick-folder', {
        method: 'POST',
        body: JSON.stringify({ title: 'Choose Backup Destination Folder' }),
      });
      if (data.path) {
        destInput.value = data.path;
        checkFreeSpace(data.path);
      }
    } catch (err) {
      showBanner(backupError, 'fail', err.message);
    }
  });

  destInput.addEventListener('change', () => checkFreeSpace(destInput.value));

  startBackupBtn.addEventListener('click', async () => {
    showBanner(backupError, 'fail', '');
    const dest = destInput.value.trim();
    if (!dest) {
      showBanner(backupError, 'fail', 'Choose a destination folder first.');
      return;
    }
    backupResultWrap.classList.add('hidden');
    try {
      await api('/api/backup', {
        method: 'POST',
        body: JSON.stringify({
          destination: dest,
          layout: layoutSelect.value,
          verifyAfterCopy: verifyChk.checked,
        }),
      });
      await refreshState();
    } catch (err) {
      showBanner(backupError, 'fail', err.message);
    }
  });

  cancelBackupBtn.addEventListener('click', async () => {
    await api('/api/backup/cancel', { method: 'POST' }).catch(() => {});
  });

  $('quitBtn').addEventListener('click', async () => {
    $('quitBtn').disabled = true;
    try {
      await api('/api/shutdown', { method: 'POST' });
    } catch (_) {}
    document.body.innerHTML =
      '<div class="container"><div class="card"><h2>Phone Backup (USB) stopped</h2>' +
      '<p class="hint" style="margin-bottom:0;">You can close this browser tab. Reopen anytime from your Applications menu.</p></div></div>';
  });

  refreshState().catch((err) => {
    showBanner(scanError, 'fail', 'Could not connect to Phone Backup: ' + err.message);
  });
})();
</script>
</body>
</html>
''';
