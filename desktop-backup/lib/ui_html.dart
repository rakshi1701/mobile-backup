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
  .device-card {
    border: 1px solid var(--border);
    border-radius: 10px;
    background: var(--subtle);
    display: flex;
    align-items: stretch;
    overflow: hidden;
  }
  .device-card.active {
    border-color: var(--accent);
    background: var(--accent-soft);
  }
  .device-card .device-btn {
    border: none;
    border-radius: 0;
    background: transparent;
    flex: 1;
    min-width: 0;
  }
  .device-disconnect {
    border: none;
    border-left: 1px solid var(--border);
    border-radius: 0;
    background: transparent;
    color: var(--fail-text);
    font-size: 12px;
    font-weight: 600;
    padding: 0 12px;
    cursor: pointer;
  }
  .device-disconnect:hover:not(:disabled) {
    background: var(--fail-bg);
    opacity: 1;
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
  .file-list { max-height: 460px; overflow-y: auto; }
  .view-toggle { display: inline-flex; border: 1px solid var(--border); border-radius: 8px; overflow: hidden; }
  .view-toggle button { border: none; border-radius: 0; padding: 6px 10px; font-size: 12px; background: var(--input-bg); color: var(--muted); }
  .view-toggle button.active { background: var(--accent); color: var(--accent-text); }
  .media-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(150px, 1fr));
    gap: 10px;
    padding: 12px;
  }
  .media-tile {
    border: 1px solid var(--border);
    border-radius: 10px;
    background: var(--card);
    overflow: hidden;
    display: flex;
    flex-direction: column;
    transition: border-color 0.12s ease, transform 0.1s ease;
    cursor: pointer;
  }
  .media-tile:hover { border-color: var(--accent); transform: translateY(-1px); }
  .media-tile.selected { border-color: var(--accent); box-shadow: 0 0 0 1px var(--accent); }
  .tile-thumb {
    position: relative;
    aspect-ratio: 4 / 3;
    background: var(--subtle);
    display: grid;
    place-items: center;
    overflow: hidden;
  }
  .tile-thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
  .tile-check {
    position: absolute;
    top: 6px;
    left: 6px;
    width: 22px;
    height: 22px;
    border-radius: 6px;
    background: rgba(15, 23, 42, 0.55);
    display: grid;
    place-items: center;
    z-index: 2;
  }
  .tile-check input { width: 15px; height: 15px; margin: 0; cursor: pointer; accent-color: var(--accent); }
  .tile-badge {
    position: absolute;
    bottom: 6px;
    right: 6px;
    font-size: 10px;
    font-weight: 700;
    padding: 2px 6px;
    border-radius: 5px;
    background: rgba(15, 23, 42, 0.72);
    color: #fff;
    text-transform: uppercase;
  }
  .tile-play {
    width: 40px;
    height: 40px;
    border-radius: 999px;
    background: rgba(15, 23, 42, 0.72);
    color: #fff;
    display: grid;
    place-items: center;
    font-size: 16px;
    padding-left: 3px;
  }
  .tile-icon {
    font-size: 13px;
    font-weight: 800;
    letter-spacing: 0.04em;
    color: var(--accent);
    background: var(--accent-soft);
    padding: 10px 14px;
    border-radius: 10px;
    text-transform: uppercase;
  }
  .tile-info { padding: 7px 9px; }
  .tile-name {
    font-size: 12px;
    font-weight: 600;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .tile-meta { font-size: 11px; color: var(--muted); margin-top: 1px; }
  .pip-window {
    position: fixed;
    right: 20px;
    bottom: 20px;
    width: 500px;
    height: 460px;
    min-width: 300px;
    min-height: 240px;
    max-width: calc(100vw - 24px);
    max-height: calc(100vh - 24px);
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 14px;
    box-shadow: 0 18px 48px rgba(0, 0, 0, 0.28);
    z-index: 1000;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    resize: both;
  }
  .pip-window.expanded {
    right: 24px !important;
    bottom: 24px !important;
    left: 24px !important;
    top: 24px !important;
    width: auto !important;
    height: auto !important;
    resize: none;
  }
  .pip-header {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 10px;
    background: var(--subtle);
    border-bottom: 1px solid var(--border);
    cursor: move;
    user-select: none;
    flex-shrink: 0;
    position: relative;
    z-index: 5;
  }
  .pip-loading {
    position: absolute;
    inset: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 8px;
    background: rgba(11, 15, 20, 0.72);
    color: #fff;
    font-size: 13px;
    pointer-events: none;
    z-index: 2;
  }
  .pip-title {
    flex: 1;
    min-width: 0;
    font-size: 13px;
    font-weight: 600;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .pip-header button {
    padding: 4px 8px;
    font-size: 12px;
    border-radius: 6px;
  }
  .pip-body {
    flex: 1 1 0;
    min-height: 0;
    min-width: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #0b0f14;
    overflow: hidden;
    position: relative;
  }
  .pip-body img {
    width: 100%;
    height: 100%;
    min-width: 0;
    min-height: 0;
    object-fit: contain;
    display: block;
  }
  .pip-body video {
    width: 100%;
    height: 100%;
    min-width: 0;
    min-height: 0;
    object-fit: contain;
    background: #000;
  }
  .pip-body iframe { width: 100%; height: 100%; border: none; background: #fff; }
  .pip-body pre {
    width: 100%;
    height: 100%;
    margin: 0;
    padding: 12px;
    overflow: auto;
    font-size: 12px;
    font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
    white-space: pre-wrap;
    word-break: break-word;
    background: var(--input-bg);
    color: var(--text);
  }
  .pip-audio-wrap {
    width: 100%;
    height: 100%;
    padding: 20px;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 14px;
    text-align: center;
    background: var(--bg);
  }
  .pip-audio-wrap audio { width: 100%; max-width: 380px; }
  .pip-fallback {
    width: 100%;
    height: 100%;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 24px;
    text-align: center;
    background: var(--bg);
  }
  .pip-fallback p { font-size: 13px; color: var(--muted); margin: 8px 0 14px; max-width: 360px; }
  .pip-footer {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding: 7px 10px;
    background: var(--subtle);
    border-top: 1px solid var(--border);
    font-size: 12px;
    color: var(--muted);
    flex-wrap: wrap;
    flex-shrink: 0;
  }
  .pip-footer button { padding: 4px 10px; font-size: 12px; }
  .name-link { cursor: pointer; color: var(--text); }
  .name-link:hover { color: var(--accent); text-decoration: underline; }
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
  .progress-wrap {
    margin-top: 16px;
    padding: 12px 14px;
    border-radius: 10px;
    border: 1px solid var(--border);
    background: var(--subtle);
  }
  .progress-head {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
    font-size: 13px;
    font-weight: 600;
    margin-bottom: 8px;
  }
  .progress-stats {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(130px, 1fr));
    gap: 8px;
    margin-top: 10px;
  }
  .progress-stat {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 8px;
    padding: 7px 10px;
  }
  .progress-stat .label {
    font-size: 11px;
    color: var(--muted);
  }
  .progress-stat .val {
    font-size: 14px;
    font-weight: 700;
    margin-top: 1px;
    font-variant-numeric: tabular-nums;
  }
  .bar-bg { height: 14px; background: var(--card); border: 1px solid var(--border); border-radius: 999px; overflow: hidden; }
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
    <div id="deviceNotice" class="banner ok hidden" role="status"></div>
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
          <select id="extFilterSelect" title="Filter by file format" style="flex:0 0 auto; padding:6px 8px; font-size:12px;">
            <option value="">All formats</option>
          </select>
          <select id="selectedFilterSelect" title="Filter by selection status" style="flex:0 0 auto; padding:6px 8px; font-size:12px;">
            <option value="all">All items</option>
            <option value="yes">Selected only</option>
            <option value="no">Unselected only</option>
          </select>
          <select id="sortSelect" title="Sort files" style="flex:0 0 auto; padding:6px 8px; font-size:12px;">
            <option value="name_asc">Name (A → Z)</option>
            <option value="name_desc">Name (Z → A)</option>
            <option value="date_desc">Newest first</option>
            <option value="date_asc">Oldest first</option>
            <option value="size_desc">Largest first</option>
            <option value="size_asc">Smallest first</option>
          </select>
          <div class="view-toggle" role="group" aria-label="View mode">
            <button id="gridViewBtn" class="active" type="button">Grid</button>
            <button id="listViewBtn" type="button">List</button>
          </div>
          <button id="selectCatBtn" type="button">Select category</button>
          <button id="clearCatBtn" type="button">Clear category</button>
        </div>
        <div class="file-list">
          <div id="mediaGrid" class="media-grid"></div>
          <table id="fileTable" class="hidden">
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
      <div class="progress-head">
        <span id="backupPhaseLabel">Preparing backup&hellip;</span>
        <span id="backupPercentLabel">0%</span>
      </div>
      <div class="bar-bg"><div id="backupBarFill" class="bar-fill"></div></div>
      <div class="progress-stats">
        <div class="progress-stat">
          <div class="label">Copy speed</div>
          <div id="backupSpeedLabel" class="val">Calculating&hellip;</div>
        </div>
        <div class="progress-stat">
          <div class="label">Time taken</div>
          <div id="backupElapsedLabel" class="val">0s</div>
        </div>
        <div class="progress-stat">
          <div class="label">Time remaining</div>
          <div id="backupEtaLabel" class="val">Calculating&hellip;</div>
        </div>
      </div>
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
  <!-- Floating PiP Media / Document Viewer -->
  <div id="pipWindow" class="pip-window hidden" role="dialog" aria-label="Media preview">
    <div id="pipHeader" class="pip-header">
      <span id="pipTitle" class="pip-title">Preview</span>
      <button id="pipNativeBtn" type="button" class="hidden" title="Pop video into floating OS Picture-in-Picture">PiP</button>
      <button id="pipExpandBtn" type="button" title="Expand or restore">Expand</button>
      <button id="pipCloseBtn" type="button" title="Close (Esc)">&times;</button>
    </div>
    <div id="pipBody" class="pip-body"></div>
    <div class="pip-footer">
      <label class="check-label" style="color:var(--text);">
        <input id="pipSelectChk" type="checkbox">
        Selected for backup
      </label>
      <span id="pipMeta"></span>
      <div class="row" style="gap:6px;">
        <button id="pipPrevBtn" type="button">&larr; Prev</button>
        <button id="pipNextBtn" type="button">Next &rarr;</button>
        <button id="pipOpenExtBtn" type="button" title="Open in VLC / default Ubuntu app">Open in App</button>
        <a id="pipDownloadLink" href="#" style="text-decoration:none;"><button type="button">Download</button></a>
      </div>
    </div>
  </div>
</div>

<script>
(() => {
  const params = new URLSearchParams(window.location.search);
  const TOKEN = params.get('token') || '';
  const PAGE_SIZE_GRID = 36;
  const PAGE_SIZE_LIST = 100;

  let pollTimer = null;
  let lastSourceKey = null;
  let lastScanSeq = -1;
  let lastBackupSeq = -1;
  let activeCategory = 'images';
  let activeFolder = null; // null = all folders in category
  let searchQuery = '';
  let extFilter = '';
  let selectedFilter = 'all';
  let sortMode = 'name_asc';
  let pageOffset = 0;
  let viewMode = 'grid';
  let pageFiles = [];
  let pipIndex = -1;
  let activeVideoEl = null;
  let pipLoadTimer = null;
  let backupStartMs = 0;
  let wasBackupRunning = false;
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
  const deviceNotice = $('deviceNotice');
  const scanProgress = $('scanProgress');
  const scanProgressPath = $('scanProgressPath');
  const scanProgressCount = $('scanProgressCount');
  const scanSummaryBanner = $('scanSummaryBanner');
  const scanUnreadableWrap = $('scanUnreadableWrap');

  const selectCard = $('selectCard');
  const categoryGrid = $('categoryGrid');
  const folderPanel = $('folderPanel');
  const searchInput = $('searchInput');
  const extFilterSelect = $('extFilterSelect');
  const selectedFilterSelect = $('selectedFilterSelect');
  const sortSelect = $('sortSelect');
  const gridViewBtn = $('gridViewBtn');
  const listViewBtn = $('listViewBtn');
  const mediaGrid = $('mediaGrid');
  const fileTable = $('fileTable');
  const fileTableBody = $('fileTableBody');
  const pagerInfo = $('pagerInfo');
  const prevPageBtn = $('prevPageBtn');
  const nextPageBtn = $('nextPageBtn');
  const selectionSummaryText = $('selectionSummaryText');
  const pipWindow = $('pipWindow');
  const pipHeader = $('pipHeader');
  const pipTitle = $('pipTitle');
  const pipBody = $('pipBody');
  const pipMeta = $('pipMeta');
  const pipSelectChk = $('pipSelectChk');
  const pipPrevBtn = $('pipPrevBtn');
  const pipNextBtn = $('pipNextBtn');
  const pipNativeBtn = $('pipNativeBtn');
  const pipExpandBtn = $('pipExpandBtn');
  const pipCloseBtn = $('pipCloseBtn');
  const pipOpenExtBtn = $('pipOpenExtBtn');
  const pipDownloadLink = $('pipDownloadLink');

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
  const backupPhaseLabel = $('backupPhaseLabel');
  const backupPercentLabel = $('backupPercentLabel');
  const backupBarFill = $('backupBarFill');
  const backupSpeedLabel = $('backupSpeedLabel');
  const backupElapsedLabel = $('backupElapsedLabel');
  const backupEtaLabel = $('backupEtaLabel');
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

  function fmtDuration(totalSeconds) {
    if (!isFinite(totalSeconds) || totalSeconds < 0) return 'Calculating…';
    const secs = Math.floor(totalSeconds);
    if (secs < 60) return secs + 's';
    const mins = Math.floor(secs / 60);
    const remSecs = secs % 60;
    if (mins < 60) return mins + 'm ' + String(remSecs).padStart(2, '0') + 's';
    const hrs = Math.floor(mins / 60);
    const remMins = mins % 60;
    return hrs + 'h ' + String(remMins).padStart(2, '0') + 'm ' + String(remSecs).padStart(2, '0') + 's';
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

  function renderDevices(devices, scannedSources, busy) {
    devicesList.innerHTML = '';
    if (!devices || devices.length === 0) {
      noDeviceBanner.classList.remove('hidden');
      return;
    }
    noDeviceBanner.classList.add('hidden');
    for (const d of devices) {
      const targets = (d.storageRoots && d.storageRoots.length > 0)
        ? d.storageRoots.map((s) => ({
            label: d.name + ' — ' + s,
            path: d.rootPath.startsWith('mtp://')
              ? (d.rootPath.endsWith('\\') ? d.rootPath + s : d.rootPath + '\\' + s)
              : (d.rootPath + '/' + s),
          }))
        : [{ label: d.name, path: d.rootPath }];
      for (const t of targets) {
        const card = document.createElement('div');
        card.className = 'device-card' + (sourceInput.value === t.path ? ' active' : '');

        const btn = document.createElement('button');
        btn.type = 'button';
        btn.disabled = Boolean(busy);
        btn.className = 'device-btn';
        const cached = scannedSources && scannedSources[t.path];
        const name = document.createElement('span');
        name.className = 'device-name';
        name.textContent = cached
          ? (t.label + '  ·  Scanned (' + cached.fileCount + ' files)')
          : t.label;
        const sub = document.createElement('span');
        sub.className = 'device-sub';
        sub.textContent = t.path;
        btn.append(name, sub);
        btn.addEventListener('click', () => activateSource(t.path));

        const discBtn = document.createElement('button');
        discBtn.type = 'button';
        discBtn.disabled = Boolean(busy);
        discBtn.className = 'device-disconnect';
        discBtn.title = 'Safely disconnect and clear cached scan for ' + d.name;
        discBtn.textContent = 'Disconnect';
        discBtn.addEventListener('click', (e) => {
          e.stopPropagation();
          disconnectDevice(d);
        });

        card.append(btn, discBtn);
        devicesList.appendChild(card);
      }
    }
    if (!sourceInput.value && devices[0]) {
      const first = devices[0];
      const firstPath = (first.storageRoots && first.storageRoots.length > 0)
        ? (first.rootPath.startsWith('mtp://')
            ? (first.rootPath.endsWith('\\') ? first.rootPath + first.storageRoots[0] : first.rootPath + '\\' + first.storageRoots[0])
            : (first.rootPath + '/' + first.storageRoots[0]))
        : first.rootPath;
      sourceInput.value = firstPath;
      renderDevices(devices, scannedSources, busy);
    }
  }

  async function disconnectDevice(device) {
    showBanner(scanError, 'fail', '');
    showBanner(deviceNotice, 'ok', '');
    closePip();
    try {
      const data = await api('/api/devices/disconnect', {
        method: 'POST',
        body: JSON.stringify({ deviceId: device.id, rootPath: device.rootPath }),
      });
      if (data.state) {
        if (!data.state.activeSourcePath) {
          sourceInput.value = '';
        }
        applyState(data.state);
      }
      if (data.warning) {
        showBanner(
          deviceNotice,
          'warn',
          'Cleared ' + device.name + ' from app.',
          data.warning + ' Close any file manager/player using the phone before unplugging.'
        );
      } else if (data.unmounted) {
        showBanner(
          deviceNotice,
          'ok',
          device.name + ' disconnected safely.',
          'You can unplug the USB cable now.'
        );
      } else {
        showBanner(
          deviceNotice,
          'ok',
          device.name + ' removed from app.',
          'Cached scan cleared. You can safely unplug or reconnect the device.'
        );
      }
    } catch (err) {
      showBanner(scanError, 'fail', err.message);
    }
  }

  async function activateSource(path) {
    if (!path) return;
    showBanner(scanError, 'fail', '');
    showBanner(deviceNotice, 'ok', '');
    closePip();
    sourceInput.value = path;
    activeFolder = null;
    searchQuery = '';
    searchInput.value = '';
    extFilter = '';
    extFilterSelect.value = '';
    selectedFilter = 'all';
    selectedFilterSelect.value = 'all';
    pageOffset = 0;
    try {
      const state = await api('/api/source/activate', {
        method: 'POST',
        body: JSON.stringify({ sourcePath: path }),
      });
      applyState(state);
    } catch (err) {
      showBanner(scanError, 'fail', err.message);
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
        extFilter = '';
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

    const elapsedSec = (r.elapsedMs || 0) / 1000;
    const avgSpeed = elapsedSec > 0 && r.totalBytesCopied > 0
      ? (fmtBytes(r.totalBytesCopied / elapsedSec) + '/s')
      : '—';
    const metrics = [
      ['Copied', r.copied],
      ['Already backed up', r.skippedAlreadyBackedUp],
      ['Conflicts', (r.conflicts || []).length],
      ['Failed', (r.failed || []).length],
      ['Total processed', fmtBytes(r.totalBytesCopied)],
      ['Time taken', fmtDuration(elapsedSec)],
      ['Avg. speed', avgSpeed],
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

  function pageSize() {
    return viewMode === 'grid' ? PAGE_SIZE_GRID : PAGE_SIZE_LIST;
  }

  function fileExt(name) {
    const i = name.lastIndexOf('.');
    return (i > 0 && i < name.length - 1) ? name.substring(i + 1).toLowerCase() : 'file';
  }

  function mediaUrl(relPath, download = false) {
    const qs = new URLSearchParams({ token: TOKEN, path: relPath });
    if (download) qs.set('download', '1');
    return '/api/media?' + qs.toString();
  }

  const TEXT_PREVIEW_EXTS = new Set([
    'txt', 'md', 'log', 'csv', 'tsv', 'json', 'xml', 'yaml', 'yml', 'vcf', 'vcard',
  ]);
  const BROWSER_IMAGE_EXTS = new Set([
    'jpg', 'jpeg', 'jfif', 'png', 'gif', 'webp', 'bmp', 'svg', 'avif', 'ico',
  ]);

  function clearPipTimer() {
    if (pipLoadTimer) {
      clearTimeout(pipLoadTimer);
      pipLoadTimer = null;
    }
  }

  function stopActiveVideo() {
    clearPipTimer();
    const el = activeVideoEl;
    activeVideoEl = null;
    if (el) {
      try {
        el.onerror = null;
        el.onloadeddata = null;
        el.oncanplay = null;
        el.pause();
        el.removeAttribute('src');
        // Remove asynchronously without calling blocking .load() on a stalled MTP stream.
        if (el.parentNode) el.parentNode.removeChild(el);
      } catch (_) {}
    }
  }

  function closePip() {
    // Hide immediately so the window always closes instantly, even if a stream is stalled.
    pipIndex = -1;
    pipWindow.classList.add('hidden');
    stopActiveVideo();
    pipBody.innerHTML = '';
  }

  async function openExternal(f) {
    try {
      await api('/api/open-external', {
        method: 'POST',
        body: JSON.stringify({ path: f.relativePath }),
      });
    } catch (err) {
      showPipFallback(f, 'Could not open externally: ' + err.message);
    }
  }

  async function openPipAt(idx) {
    if (idx < 0 || idx >= pageFiles.length) return;
    stopActiveVideo();
    pipIndex = idx;
    const myIdx = idx;
    const f = pageFiles[idx];
    const ext = fileExt(f.name);
    const url = mediaUrl(f.relativePath, false);

    pipTitle.textContent = f.name;
    pipTitle.title = f.relativePath;
    pipMeta.textContent = (f.folder || '(root)') + ' · ' + fmtBytes(f.size);
    pipSelectChk.checked = Boolean(f.selected);
    pipPrevBtn.disabled = idx <= 0;
    pipNextBtn.disabled = idx >= pageFiles.length - 1;
    pipDownloadLink.href = mediaUrl(f.relativePath, true);
    pipNativeBtn.classList.add('hidden');
    pipBody.innerHTML = '';
    pipWindow.classList.remove('hidden');

    if (f.category === 'images' && BROWSER_IMAGE_EXTS.has(ext)) {
      const img = document.createElement('img');
      img.src = url;
      img.alt = f.name;
      img.onerror = () => {
        if (pipIndex === myIdx) showPipFallback(f, 'Could not preview this image format here.');
      };
      pipBody.appendChild(img);
    } else if (f.category === 'videos') {
      const loading = document.createElement('div');
      loading.className = 'pip-loading';
      loading.textContent = 'Loading video… (click Open in App if slow)';

      const video = document.createElement('video');
      video.controls = true;
      video.playsInline = true;
      video.preload = 'metadata';
      video.autoplay = true;

      const clearLoading = () => {
        clearPipTimer();
        if (loading.parentNode) loading.parentNode.removeChild(loading);
      };

      video.onloadeddata = clearLoading;
      video.oncanplay = clearLoading;
      video.onerror = () => {
        if (pipIndex !== myIdx) return;
        clearPipTimer();
        showPipFallback(
          f,
          'This video could not play inside the app window (WebKit2 may be missing the gstreamer1.0-libav codec for this format). Click Open in App to play it in VLC / Videos.'
        );
      };

      pipLoadTimer = setTimeout(() => {
        if (pipIndex !== myIdx) return;
        if (video.readyState < 2) {
          stopActiveVideo();
          showPipFallback(
            f,
            'Video is taking too long to load over USB/MTP or its codec is missing in WebKit2. Click Open in App to play it in VLC / Videos.'
          );
        }
      }, 10000);

      video.src = url;
      activeVideoEl = video;
      if (document.pictureInPictureEnabled) {
        pipNativeBtn.classList.remove('hidden');
      }
      pipBody.append(video, loading);
    } else if (f.category === 'audio') {
      const wrap = document.createElement('div');
      wrap.className = 'pip-audio-wrap';
      const icon = document.createElement('div');
      icon.className = 'tile-icon';
      icon.textContent = ext.toUpperCase();
      const name = document.createElement('div');
      name.style.fontWeight = '600';
      name.textContent = f.name;
      const audio = document.createElement('audio');
      audio.controls = true;
      audio.preload = 'metadata';
      audio.autoplay = true;
      audio.onerror = () => {
        if (pipIndex === myIdx) showPipFallback(f, 'Could not play audio here — click Open in App.');
      };
      audio.src = url;
      activeVideoEl = audio;
      wrap.append(icon, name, audio);
      pipBody.appendChild(wrap);
    } else if (ext === 'pdf') {
      const frame = document.createElement('iframe');
      frame.src = url;
      frame.title = f.name;
      pipBody.appendChild(frame);
    } else if (TEXT_PREVIEW_EXTS.has(ext)) {
      const pre = document.createElement('pre');
      pre.textContent = 'Loading preview…';
      pipBody.appendChild(pre);
      try {
        const res = await fetch(url, { headers: { 'X-Session-Token': TOKEN } });
        if (!res.ok) throw new Error('HTTP ' + res.status);
        const text = await res.text();
        if (pipIndex === myIdx) {
          pre.textContent = text.length > 200000
            ? text.substring(0, 200000) + '\n\n… (preview truncated at 200 KB — click Download for full file)'
            : text;
        }
      } catch (err) {
        if (pipIndex === myIdx) {
          pre.textContent = 'Could not load text preview: ' + err.message;
        }
      }
    } else {
      showPipFallback(
        f,
        'Preview for .' + ext + ' files is not built into the app window. Click Open in App or Download.'
      );
    }
  }

  function showPipFallback(f, message) {
    pipBody.innerHTML = '';
    const box = document.createElement('div');
    box.className = 'pip-fallback';
    const badge = document.createElement('div');
    badge.className = 'tile-icon';
    badge.style.display = 'inline-block';
    badge.textContent = fileExt(f.name);
    const p = document.createElement('p');
    p.textContent = message;
    const actions = document.createElement('div');
    actions.className = 'row';
    actions.style.justifyContent = 'center';
    const openBtn = document.createElement('button');
    openBtn.type = 'button';
    openBtn.className = 'primary';
    openBtn.textContent = 'Open in App';
    openBtn.addEventListener('click', () => openExternal(f));
    const link = document.createElement('a');
    link.href = mediaUrl(f.relativePath, true);
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.textContent = 'Download';
    link.appendChild(btn);
    actions.append(openBtn, link);
    box.append(badge, p, actions);
    pipBody.appendChild(box);
  }

  function renderGridTile(f, idx) {
    const ext = fileExt(f.name);
    const tile = document.createElement('div');
    tile.className = 'media-tile' + (f.selected ? ' selected' : '');

    const thumb = document.createElement('div');
    thumb.className = 'tile-thumb';

    const checkWrap = document.createElement('div');
    checkWrap.className = 'tile-check';
    const cb = document.createElement('input');
    cb.type = 'checkbox';
    cb.checked = f.selected;
    cb.addEventListener('click', (e) => e.stopPropagation());
    cb.addEventListener('change', async () => {
      await updateSelection({ action: 'files', paths: [f.relativePath], selected: cb.checked });
    });
    checkWrap.appendChild(cb);
    thumb.appendChild(checkWrap);

    if (f.category === 'images' && BROWSER_IMAGE_EXTS.has(ext)) {
      const img = document.createElement('img');
      img.loading = 'lazy';
      img.decoding = 'async';
      img.alt = f.name;
      img.src = mediaUrl(f.relativePath, false);
      img.onerror = () => {
        img.remove();
        const fallback = document.createElement('div');
        fallback.className = 'tile-icon';
        fallback.textContent = ext;
        thumb.appendChild(fallback);
      };
      thumb.appendChild(img);
    } else if (f.category === 'videos') {
      const play = document.createElement('div');
      play.className = 'tile-play';
      play.textContent = '▶';
      thumb.appendChild(play);
      const badge = document.createElement('span');
      badge.className = 'tile-badge';
      badge.textContent = ext;
      thumb.appendChild(badge);
    } else {
      const icon = document.createElement('div');
      icon.className = 'tile-icon';
      icon.textContent = ext;
      thumb.appendChild(icon);
    }

    const info = document.createElement('div');
    info.className = 'tile-info';
    const name = document.createElement('div');
    name.className = 'tile-name';
    name.title = f.relativePath;
    name.textContent = f.name;
    const meta = document.createElement('div');
    meta.className = 'tile-meta';
    meta.textContent = fmtBytes(f.size);
    info.append(name, meta);

    tile.append(thumb, info);
    tile.addEventListener('click', () => openPipAt(idx));
    return tile;
  }

  async function loadFiles() {
    if (!currentState || !currentState.hasScan) return;
    const limit = pageSize();
    const qs = new URLSearchParams({
      category: activeCategory,
      sort: sortMode,
      selected: selectedFilter,
      offset: String(pageOffset),
      limit: String(limit),
    });
    if (activeFolder !== null) qs.set('folder', activeFolder);
    if (searchQuery) qs.set('query', searchQuery);
    if (extFilter) qs.set('ext', extFilter);

    const data = await api('/api/files?' + qs.toString());
    pageFiles = data.files || [];

    // Populate format dropdown with actual extensions present in this category/folder.
    const exts = data.extensions || [];
    const prevExt = extFilter;
    extFilterSelect.innerHTML = '';
    const allOpt = document.createElement('option');
    allOpt.value = '';
    allOpt.textContent = 'All formats';
    extFilterSelect.appendChild(allOpt);
    let foundPrev = prevExt === '';
    for (const item of exts) {
      const opt = document.createElement('option');
      opt.value = item.ext;
      opt.textContent = '.' + item.ext.toUpperCase() + ' (' + item.count + ')';
      if (item.ext === prevExt) foundPrev = true;
      extFilterSelect.appendChild(opt);
    }
    if (!foundPrev) {
      extFilter = '';
    }
    extFilterSelect.value = extFilter;

    gridViewBtn.classList.toggle('active', viewMode === 'grid');
    listViewBtn.classList.toggle('active', viewMode === 'list');
    mediaGrid.classList.toggle('hidden', viewMode !== 'grid');
    fileTable.classList.toggle('hidden', viewMode !== 'list');

    mediaGrid.innerHTML = '';
    fileTableBody.innerHTML = '';

    if (pageFiles.length === 0) {
      if (viewMode === 'grid') {
        const empty = document.createElement('div');
        empty.style.color = 'var(--muted)';
        empty.style.padding = '18px 8px';
        empty.textContent = 'No files match this filter.';
        mediaGrid.appendChild(empty);
      } else {
        const tr = document.createElement('tr');
        const td = document.createElement('td');
        td.colSpan = 3;
        td.style.color = 'var(--muted)';
        td.style.padding = '18px 12px';
        td.textContent = 'No files match this filter.';
        tr.appendChild(td);
        fileTableBody.appendChild(tr);
      }
    } else if (viewMode === 'grid') {
      pageFiles.forEach((f, idx) => mediaGrid.appendChild(renderGridTile(f, idx)));
    } else {
      pageFiles.forEach((f, idx) => {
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
        nameDiv.className = 'name-cell name-link';
        nameDiv.textContent = f.name;
        nameDiv.addEventListener('click', () => openPipAt(idx));
        const folderDiv = document.createElement('div');
        folderDiv.className = 'sub-cell';
        folderDiv.textContent = f.folder || '(root)';
        tdName.append(nameDiv, folderDiv);

        const tdSize = document.createElement('td');
        tdSize.className = 'size-cell';
        tdSize.textContent = fmtBytes(f.size);

        tr.append(tdCheck, tdName, tdSize);
        fileTableBody.appendChild(tr);
      });
    }

    const start = data.total === 0 ? 0 : pageOffset + 1;
    const end = Math.min(data.total, pageOffset + pageFiles.length);
    pagerInfo.textContent = 'Showing ' + start + '–' + end + ' of ' + data.total;
    prevPageBtn.disabled = pageOffset === 0;
    nextPageBtn.disabled = pageOffset + limit >= data.total;

    if (pipIndex >= 0 && pipIndex < pageFiles.length) {
      pipSelectChk.checked = Boolean(pageFiles[pipIndex].selected);
    }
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
    const busyScan = Boolean(state.scanRunning);
    const busyBackup = Boolean(state.backupRunning);

    if (state.activeSourcePath) {
      sourceInput.value = state.activeSourcePath;
    }
    renderDevices(state.devices || [], state.scannedSources || {}, busyScan || busyBackup);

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
      if (!wasBackupRunning) {
        backupStartMs = Date.now();
        backupProgress.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
      }
      const bp = state.backupProgress || {};
      const totalBytes = bp.totalBytes || 0;
      const bytesCopied = bp.bytesCopied || 0;
      const pct = totalBytes > 0
        ? Math.min(100, Math.round((bytesCopied / totalBytes) * 100))
        : (bp.totalFiles > 0 ? Math.round((bp.currentFile / bp.totalFiles) * 100) : 0);

      const phaseMap = {
        preparing: 'Preparing backup…',
        checking: 'Checking existing file…',
        copying: 'Backing up files…',
        verifying: 'Verifying SHA-256…',
        manifest: 'Writing manifest.json…',
      };
      backupPhaseLabel.textContent = phaseMap[bp.phase] || 'Backing up…';
      backupPercentLabel.textContent = pct + '%';

      const showIndeterminate = pct === 0 || bp.phase === 'preparing' || bp.phase === 'manifest';
      backupBarFill.classList.toggle('indeterminate', showIndeterminate);
      backupBarFill.style.width = showIndeterminate ? '' : (pct + '%');

      const elapsedSec = Math.max(0.001, (Date.now() - (backupStartMs || Date.now())) / 1000);
      const speedBps = elapsedSec >= 0.5 && bytesCopied > 0 ? (bytesCopied / elapsedSec) : 0;
      const remainingBytes = Math.max(0, totalBytes - bytesCopied);
      backupSpeedLabel.textContent = speedBps > 0 ? (fmtBytes(speedBps) + '/s') : 'Calculating…';
      backupElapsedLabel.textContent = fmtDuration(elapsedSec);
      if (bp.phase === 'manifest') {
        backupEtaLabel.textContent = 'Almost done';
      } else if (speedBps > 0) {
        backupEtaLabel.textContent = fmtDuration(remainingBytes / speedBps);
      } else {
        backupEtaLabel.textContent = 'Calculating…';
      }
      backupProgressPath.textContent = bp.currentPath || 'Preparing…';
      backupProgressCount.textContent =
        (bp.currentFile || 0) + '/' + (bp.totalFiles || 0) +
        ' files · ' + fmtBytes(bytesCopied) + ' / ' + fmtBytes(totalBytes);
    } else {
      backupBarFill.classList.remove('indeterminate');
    }
    wasBackupRunning = busyBackup;

    const sourceChanged = state.activeSourcePath !== lastSourceKey;
    if (sourceChanged) {
      lastSourceKey = state.activeSourcePath;
      lastScanSeq = -1;
      lastBackupSeq = -1;
      backupResultWrap.classList.add('hidden');
    }

    if (state.hasScan) {
      selectCard.classList.remove('hidden');
      backupCard.classList.remove('hidden');
      renderCategories(state.categories || []);
      selectionSummaryText.textContent =
        state.selectedCount + ' file(s) selected (' + fmtBytes(state.selectedBytes) + ')';

      if ((state.scanSeq !== lastScanSeq || sourceChanged) && !busyScan) {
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
    } else {
      selectCard.classList.add('hidden');
      backupCard.classList.add('hidden');
      showBanner(scanSummaryBanner, 'ok', '');
      scanUnreadableWrap.innerHTML = '';
      backupResultWrap.classList.add('hidden');
      if (sourceChanged) closePip();
    }

    if (state.backupResult && (state.backupSeq !== lastBackupSeq || sourceChanged) && !busyBackup) {
      lastBackupSeq = state.backupSeq;
      renderBackupResult(state.backupResult);
    } else if (!state.backupResult) {
      backupResultWrap.classList.add('hidden');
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
        await activateSource(data.path);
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

  extFilterSelect.addEventListener('change', () => {
    extFilter = extFilterSelect.value;
    pageOffset = 0;
    loadFiles();
  });

  selectedFilterSelect.addEventListener('change', () => {
    selectedFilter = selectedFilterSelect.value;
    pageOffset = 0;
    loadFiles();
  });

  sortSelect.addEventListener('change', () => {
    sortMode = sortSelect.value;
    pageOffset = 0;
    loadFiles();
  });

  gridViewBtn.addEventListener('click', () => {
    if (viewMode === 'grid') return;
    viewMode = 'grid';
    pageOffset = 0;
    loadFiles();
  });

  listViewBtn.addEventListener('click', () => {
    if (viewMode === 'list') return;
    viewMode = 'list';
    pageOffset = 0;
    loadFiles();
  });

  prevPageBtn.addEventListener('click', () => {
    pageOffset = Math.max(0, pageOffset - pageSize());
    loadFiles();
  });

  nextPageBtn.addEventListener('click', () => {
    pageOffset += pageSize();
    loadFiles();
  });

  pipCloseBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    closePip();
  });
  pipOpenExtBtn.addEventListener('click', () => {
    if (pipIndex < 0 || pipIndex >= pageFiles.length) return;
    openExternal(pageFiles[pipIndex]);
  });
  pipPrevBtn.addEventListener('click', () => openPipAt(pipIndex - 1));
  pipNextBtn.addEventListener('click', () => openPipAt(pipIndex + 1));
  pipSelectChk.addEventListener('change', async () => {
    if (pipIndex < 0 || pipIndex >= pageFiles.length) return;
    const f = pageFiles[pipIndex];
    await updateSelection({ action: 'files', paths: [f.relativePath], selected: pipSelectChk.checked });
  });
  pipExpandBtn.addEventListener('click', () => {
    const expanded = pipWindow.classList.toggle('expanded');
    pipExpandBtn.textContent = expanded ? 'Restore' : 'Expand';
  });
  pipNativeBtn.addEventListener('click', async () => {
    if (activeVideoEl && activeVideoEl.tagName === 'VIDEO' && document.pictureInPictureEnabled) {
      try {
        if (document.pictureInPictureElement === activeVideoEl) {
          await document.exitPictureInPicture();
        } else {
          await activeVideoEl.requestPictureInPicture();
        }
      } catch (_) {}
    }
  });

  // Drag floating PiP popup by its title bar.
  (() => {
    let dragging = false;
    let dx = 0;
    let dy = 0;
    pipHeader.addEventListener('mousedown', (e) => {
      if (e.target.tagName === 'BUTTON' || pipWindow.classList.contains('expanded')) return;
      const rect = pipWindow.getBoundingClientRect();
      dragging = true;
      dx = e.clientX - rect.left;
      dy = e.clientY - rect.top;
      pipWindow.style.right = 'auto';
      pipWindow.style.bottom = 'auto';
      pipWindow.style.left = rect.left + 'px';
      pipWindow.style.top = rect.top + 'px';
      e.preventDefault();
    });
    window.addEventListener('mousemove', (e) => {
      if (!dragging) return;
      const maxX = Math.max(0, window.innerWidth - pipWindow.offsetWidth);
      const maxY = Math.max(0, window.innerHeight - pipWindow.offsetHeight);
      pipWindow.style.left = Math.min(maxX, Math.max(0, e.clientX - dx)) + 'px';
      pipWindow.style.top = Math.min(maxY, Math.max(0, e.clientY - dy)) + 'px';
    });
    window.addEventListener('mouseup', () => { dragging = false; });
  })();

  window.addEventListener('keydown', (e) => {
    if (pipWindow.classList.contains('hidden')) return;
    if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'SELECT')) return;
    if (e.key === 'Escape') closePip();
    if (e.key === 'ArrowLeft' && pipIndex > 0) openPipAt(pipIndex - 1);
    if (e.key === 'ArrowRight' && pipIndex < pageFiles.length - 1) openPipAt(pipIndex + 1);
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
