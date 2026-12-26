/// Single-page local Web UI for Phone Backup (served on 127.0.0.1 only).
/// Embedded as a Dart string so compiled binaries need no external asset files.
const String kWebUiHtml = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Phone Backup</title>
<style>
  :root {
    --bg: #f5f7fa;
    --card: #ffffff;
    --text: #141b24;
    --muted: #5a6577;
    --border: #dfe4ec;
    --accent: #2563eb;
    --accent-hover: #1d4ed8;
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
    --input-bg: #ffffff;
    --subtle-bg: #f0f3f8;
    --shadow: 0 1px 3px rgba(16, 24, 40, 0.06), 0 1px 2px rgba(16, 24, 40, 0.04);
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #0f141c;
      --card: #171e29;
      --text: #edf2f7;
      --muted: #98a6ba;
      --border: #283244;
      --accent: #3b82f6;
      --accent-hover: #2563eb;
      --ok-bg: #0f291c;
      --ok-border: #1e6b43;
      --ok-text: #86efac;
      --fail-bg: #2c1416;
      --fail-border: #7f2930;
      --fail-text: #fca5a5;
      --warn-bg: #2b210d;
      --warn-border: #7a5c14;
      --warn-text: #fcd34d;
      --input-bg: #111722;
      --subtle-bg: #1f2836;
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
    max-width: 820px;
    margin: 0 auto;
    padding: 28px 20px 60px;
  }
  header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    margin-bottom: 24px;
    flex-wrap: wrap;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .logo {
    width: 40px;
    height: 40px;
    border-radius: 10px;
    background: var(--accent);
    display: grid;
    place-items: center;
    color: #fff;
    flex-shrink: 0;
  }
  h1 {
    font-size: 20px;
    margin: 0;
    letter-spacing: -0.01em;
  }
  .subtitle {
    font-size: 13px;
    color: var(--muted);
    margin: 2px 0 0;
  }
  .card {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 14px;
    padding: 20px;
    margin-bottom: 16px;
    box-shadow: var(--shadow);
  }
  .card h2 {
    font-size: 16px;
    margin: 0 0 6px;
  }
  .card p.hint {
    margin: 0 0 14px;
    font-size: 13px;
    color: var(--muted);
  }
  .row {
    display: flex;
    gap: 10px;
    flex-wrap: wrap;
  }
  input[type="text"] {
    flex: 1 1 320px;
    min-width: 0;
    padding: 10px 12px;
    font-size: 14px;
    border: 1px solid var(--border);
    border-radius: 8px;
    background: var(--input-bg);
    color: var(--text);
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  }
  input[type="text"]:focus {
    outline: 2px solid var(--accent);
    outline-offset: -1px;
    border-color: transparent;
  }
  button {
    padding: 10px 16px;
    font-size: 14px;
    font-weight: 600;
    border-radius: 8px;
    border: 1px solid var(--border);
    background: var(--subtle-bg);
    color: var(--text);
    cursor: pointer;
    transition: background 0.12s ease, opacity 0.12s ease;
    white-space: nowrap;
  }
  button:hover:not(:disabled) { opacity: 0.9; }
  button:disabled { opacity: 0.5; cursor: not-allowed; }
  button.primary {
    background: var(--accent);
    border-color: var(--accent);
    color: var(--accent-text);
  }
  button.primary:hover:not(:disabled) { background: var(--accent-hover); }
  button.ghost {
    background: transparent;
    color: var(--muted);
    font-weight: 500;
    font-size: 13px;
    padding: 7px 12px;
  }
  .progress-wrap {
    margin-top: 16px;
    display: none;
  }
  .progress-wrap.active { display: block; }
  .bar-bg {
    height: 10px;
    background: var(--subtle-bg);
    border-radius: 999px;
    overflow: hidden;
  }
  .bar-fill {
    height: 100%;
    width: 0%;
    background: var(--accent);
    transition: width 0.15s ease;
  }
  .progress-meta {
    display: flex;
    justify-content: space-between;
    font-size: 12px;
    color: var(--muted);
    margin-top: 6px;
    gap: 12px;
  }
  .progress-path {
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  }
  .banner {
    padding: 14px 16px;
    border-radius: 10px;
    border: 1px solid transparent;
    font-weight: 600;
    margin-bottom: 16px;
  }
  .banner.ok { background: var(--ok-bg); border-color: var(--ok-border); color: var(--ok-text); }
  .banner.fail { background: var(--fail-bg); border-color: var(--fail-border); color: var(--fail-text); }
  .banner.warn { background: var(--warn-bg); border-color: var(--warn-border); color: var(--warn-text); }
  .banner small { display: block; font-weight: 400; margin-top: 3px; opacity: 0.92; }
  .stats {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(115px, 1fr));
    gap: 10px;
    margin-bottom: 16px;
  }
  .stat {
    background: var(--subtle-bg);
    border-radius: 10px;
    padding: 10px 12px;
  }
  .stat .label { font-size: 12px; color: var(--muted); }
  .stat .val { font-size: 20px; font-weight: 700; margin-top: 2px; }
  details.issue-group {
    border: 1px solid var(--border);
    border-radius: 10px;
    margin-top: 10px;
    overflow: hidden;
  }
  details.issue-group summary {
    padding: 10px 14px;
    cursor: pointer;
    font-size: 14px;
    font-weight: 600;
    background: var(--subtle-bg);
  }
  details.issue-group ul {
    margin: 0;
    padding: 10px 14px 10px 30px;
    max-height: 240px;
    overflow-y: auto;
    font-size: 13px;
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  }
  details.issue-group li { margin: 4px 0; word-break: break-all; }
  .hidden { display: none; }
  .muted-card { opacity: 0.72; }
  .badge {
    display: inline-block;
    font-size: 11px;
    font-weight: 600;
    padding: 2px 8px;
    border-radius: 999px;
    background: var(--subtle-bg);
    color: var(--muted);
    vertical-align: middle;
    margin-left: 6px;
  }
  #inlineError { margin-top: 12px; margin-bottom: 0; }
</style>
</head>
<body>
<div class="container">
  <header>
    <div class="brand">
      <div class="logo" aria-hidden="true">
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>
          <path d="m9 12 2 2 4-4"/>
        </svg>
      </div>
      <div>
        <h1>Phone Backup</h1>
        <p class="subtitle">Local Web UI &middot; Strictly read-only</p>
      </div>
    </div>
    <button id="quitBtn" class="ghost" type="button">Quit App</button>
  </header>

  <section class="card">
    <h2>Verify a Backup Folder</h2>
    <p class="hint">Checks <code>manifest.json</code>, file sizes, and SHA-256 hashes. Never modifies or deletes your files.</p>
    <form id="verifyForm" class="row">
      <input id="dirInput" type="text" placeholder="/media/you/USB-DRIVE/backup" autocomplete="off" spellcheck="false">
      <button id="browseBtn" type="button">Browse&hellip;</button>
      <button id="verifyBtn" class="primary" type="submit">Verify Backup</button>
    </form>
    <div id="inlineError" class="banner fail hidden" role="alert"></div>
    <div id="progressWrap" class="progress-wrap" aria-live="polite">
      <div class="bar-bg"><div id="barFill" class="bar-fill"></div></div>
      <div class="progress-meta">
        <span id="progressPath" class="progress-path">Preparing&hellip;</span>
        <span id="progressCount">0 / 0</span>
      </div>
    </div>
  </section>

  <section id="resultCard" class="card hidden" aria-live="polite">
    <h2>Verification Result</h2>
    <p id="resultDir" class="hint" style="font-family: ui-monospace, SFMono-Regular, Menlo, monospace; word-break: break-all;"></p>
    <div id="resultBanner" class="banner"></div>
    <div id="statsGrid" class="stats hidden"></div>
    <div id="issueLists"></div>
  </section>

  <section class="card muted-card">
    <h2>Wi-Fi Receiver <span class="badge">Planned &middot; Sprint 4</span></h2>
    <p class="hint" style="margin-bottom:0;">QR code pairing and phone-to-PC Wi-Fi backups will appear right here in the same dashboard.</p>
  </section>
</div>

<script>
(() => {
  const params = new URLSearchParams(window.location.search);
  const TOKEN = params.get('token') || '';
  let pollTimer = null;
  let lastFinishedSeq = -1;

  const $ = (id) => document.getElementById(id);
  const dirInput = $('dirInput');
  const browseBtn = $('browseBtn');
  const verifyBtn = $('verifyBtn');
  const quitBtn = $('quitBtn');
  const verifyForm = $('verifyForm');
  const inlineError = $('inlineError');
  const progressWrap = $('progressWrap');
  const barFill = $('barFill');
  const progressPath = $('progressPath');
  const progressCount = $('progressCount');
  const resultCard = $('resultCard');
  const resultDir = $('resultDir');
  const resultBanner = $('resultBanner');
  const statsGrid = $('statsGrid');
  const issueLists = $('issueLists');

  function showError(msg) {
    if (!msg) {
      inlineError.classList.add('hidden');
      inlineError.textContent = '';
      return;
    }
    inlineError.textContent = msg;
    inlineError.classList.remove('hidden');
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
    if (!res.ok) {
      throw new Error(data.error || ('Request failed (' + res.status + ')'));
    }
    return data;
  }

  function renderResult(dir, r) {
    resultCard.classList.remove('hidden');
    resultDir.textContent = dir || '';
    issueLists.innerHTML = '';

    if (r.fatalError) {
      resultBanner.className = 'banner fail';
      resultBanner.textContent = 'FAIL — ' + r.fatalError;
      statsGrid.classList.add('hidden');
      return;
    }

    const total = r.totalEntries || 0;
    const verified = r.verifiedEntries || 0;
    const extraCount = (r.extraFiles || []).length;

    if (r.isOk) {
      resultBanner.className = 'banner ok';
      resultBanner.textContent = 'PASS — Every file in manifest.json matched.';
      if (extraCount > 0) {
        const sub = document.createElement('small');
        sub.textContent = extraCount + ' extra file(s) found in this folder that are not listed in manifest.json.';
        resultBanner.appendChild(sub);
      }
    } else {
      resultBanner.className = 'banner fail';
      resultBanner.textContent = 'FAIL — Backup verification did not pass.';
      const sub = document.createElement('small');
      sub.textContent = verified + ' of ' + total + ' file(s) verified. See details below.';
      resultBanner.appendChild(sub);
    }

    const metrics = [
      ['Verified', verified + ' / ' + total],
      ['Missing', (r.missing || []).length],
      ['Size mismatch', (r.sizeMismatches || []).length],
      ['Hash mismatch', (r.hashMismatches || []).length],
      ['Invalid / unreadable', (r.badEntries || []).length + (r.unreadable || []).length],
      ['Extra files', extraCount],
    ];
    statsGrid.innerHTML = '';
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
      statsGrid.appendChild(box);
    }
    statsGrid.classList.remove('hidden');

    const sections = [
      ['Missing files', r.missing, true],
      ['Size mismatches', r.sizeMismatches, true],
      ['Hash mismatches', r.hashMismatches, true],
      ['Invalid manifest entries', r.badEntries, true],
      ['Unreadable files', r.unreadable, true],
      ['Extra files (not in manifest)', r.extraFiles, false],
    ];
    for (const [title, items, openByDefault] of sections) {
      if (!items || items.length === 0) continue;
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
      issueLists.appendChild(details);
    }
  }

  function applyState(state) {
    const running = Boolean(state.running);
    browseBtn.disabled = running;
    verifyBtn.disabled = running;
    verifyBtn.textContent = running ? 'Verifying…' : 'Verify Backup';

    if (running) {
      progressWrap.classList.add('active');
      const cur = state.progress?.current || 0;
      const tot = state.progress?.total || 0;
      const pct = tot > 0 ? Math.min(100, Math.round((cur / tot) * 100)) : 0;
      barFill.style.width = pct + '%';
      progressCount.textContent = cur + ' / ' + tot;
      progressPath.textContent = state.progress?.path || 'Reading manifest.json…';
    } else {
      progressWrap.classList.remove('active');
      if (pollTimer) {
        clearInterval(pollTimer);
        pollTimer = null;
      }
    }

    if (state.lastDir && !dirInput.value) {
      dirInput.value = state.lastDir;
    }

    if (state.result && state.seq !== lastFinishedSeq) {
      lastFinishedSeq = state.seq;
      renderResult(state.lastDir, state.result);
    }
  }

  function ensurePolling() {
    if (pollTimer) return;
    pollTimer = setInterval(async () => {
      try {
        const state = await api('/api/state');
        applyState(state);
      } catch (err) {
        clearInterval(pollTimer);
        pollTimer = null;
        showError('Lost connection to the local Phone Backup app.');
      }
    }, 250);
  }

  async function startVerify(dir) {
    showError('');
    const trimmed = (dir || '').trim();
    if (!trimmed) {
      showError('Choose or enter a backup folder path first.');
      return;
    }
    try {
      await api('/api/verify', {
        method: 'POST',
        body: JSON.stringify({ dir: trimmed }),
      });
      resultCard.classList.add('hidden');
      const state = await api('/api/state');
      applyState(state);
      if (state.running) ensurePolling();
    } catch (err) {
      showError(err.message);
    }
  }

  browseBtn.addEventListener('click', async () => {
    showError('');
    browseBtn.disabled = true;
    browseBtn.textContent = 'Opening…';
    try {
      const data = await api('/api/pick-folder', { method: 'POST' });
      if (data.path) {
        dirInput.value = data.path;
      }
    } catch (err) {
      showError(err.message);
    } finally {
      browseBtn.disabled = false;
      browseBtn.textContent = 'Browse…';
    }
  });

  verifyForm.addEventListener('submit', (e) => {
    e.preventDefault();
    startVerify(dirInput.value);
  });

  quitBtn.addEventListener('click', async () => {
    quitBtn.disabled = true;
    try {
      await api('/api/shutdown', { method: 'POST' });
    } catch (_) {
      // Server may close the socket right as it replies.
    }
    document.body.innerHTML =
      '<div class="container"><div class="card"><h2>Phone Backup stopped</h2>' +
      '<p class="hint" style="margin-bottom:0;">You can close this browser tab. Reopen Phone Backup anytime from your Applications menu.</p></div></div>';
  });

  (async () => {
    try {
      const state = await api('/api/state');
      const queryDir = params.get('dir');
      if (queryDir) {
        dirInput.value = queryDir;
      } else if (state.initialDir) {
        dirInput.value = state.initialDir;
      }
      applyState(state);
      if (state.running) {
        ensurePolling();
      } else if (queryDir || state.autoStart) {
        await startVerify(dirInput.value);
      }
    } catch (err) {
      showError('Could not connect to Phone Backup: ' + err.message);
    }
  })();
})();
</script>
</body>
</html>
''';
