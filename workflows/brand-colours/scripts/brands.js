#!/usr/bin/osascript -l JavaScript
// Brand Colours - Alfred Script Filter. Prints Alfred JSON listing every brand colour;
// Alfred itself filters the list as you type (name, hex, group or brand, via each item's "match").
//
// Brands are JSON files in <alfred_workflow_data>/brands/ (survives updates). The editor window
// (brands.alfredui) writes them, so nobody has to touch JSON; a brand's id is its file name.
// Files whose name starts with "_" or "." are ignored. A fresh install has none: the list then
// offers to set up the first brand.
ObjC.import('AppKit');

const env = ObjC.deepUnwrap($.NSProcessInfo.processInfo.environment);
const fm = $.NSFileManager.defaultManager;

function abs(p) {
  const s = $(p);
  return ObjC.unwrap((s.isAbsolutePath ? s : $(ObjC.unwrap(fm.currentDirectoryPath) + '/' + p)).stringByStandardizingPath);
}
function dirname(p) { return ObjC.unwrap($(p).stringByDeletingLastPathComponent); }
function readText(p) { return ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError($(p), $.NSUTF8StringEncoding, null)); }
function list(dir) {
  const items = fm.contentsOfDirectoryAtPathError($(dir), null);
  return items.js ? items.js.map(function (x) { return ObjC.unwrap(x); }).sort() : [];
}

const scriptPath = abs(ObjC.deepUnwrap($.NSProcessInfo.processInfo.arguments)[3]);
const workflowRoot = dirname(dirname(scriptPath));   // <workflow>/scripts/brands.js
const dataDir = env.alfred_workflow_data
  || (ObjC.unwrap($.NSHomeDirectory()) + '/Library/Application Support/Alfred/Workflow Data/brand-colours.sommer.co');
const cacheDir = env.alfred_workflow_cache
  || (ObjC.unwrap($.NSTemporaryDirectory()) + 'brand-colours-cache');

const problems = [];

function normaliseHex(v) {
  const m = /^#?([0-9a-f]{3}|[0-9a-f]{6})$/i.exec(String(v || '').trim());
  if (!m) return null;
  let h = m[1].toLowerCase();
  if (h.length === 3) h = h.replace(/(.)/g, '$1$1');
  return h;                                    // six lower-case digits, no "#"
}

function loadBrands() {
  const dir = dataDir + '/brands';
  const brands = [];
  list(dir).forEach(function (file) {
    if (!/\.json$/i.test(file) || /^[_.]/.test(file)) return;
    try {
      const b = JSON.parse(readText(dir + '/' + file));
      if (!Array.isArray(b.colours)) throw new Error('"colours" must be a list');
      const id = file.replace(/\.json$/i, '');
      const colours = [];
      b.colours.forEach(function (c, i) {
        const hex = normaliseHex(c.hex);
        if (!hex || !c.name) { problems.push(file + ': colour ' + (i + 1) + ' needs a name and a hex like #aabbcc'); return; }
        colours.push({ name: String(c.name), hex: hex, group: c.group ? String(c.group) : '' });
      });
      if (colours.length) brands.push({ id: id, name: String(b.name || id), colours: colours });
    } catch (e) {
      problems.push(file + ': ' + e.message);
    }
  });
  return brands.sort(function (a, b) { return a.name.localeCompare(b.name); });
}

// Rounded colour square, drawn once per hex and cached.
function swatch(hex) {
  const path = cacheDir + '/swatch-' + hex + '.png';
  if (fm.fileExistsAtPath($(path))) return path;
  try {
    fm.createDirectoryAtPathWithIntermediateDirectoriesAttributesError($(cacheDir), true, $(), null);
    const n = 128, c = function (i) { return parseInt(hex.substr(i, 2), 16) / 255; };
    const img = $.NSImage.alloc.initWithSize($.NSMakeSize(n, n));
    img.lockFocus;
    const shape = $.NSBezierPath.bezierPathWithRoundedRectXRadiusYRadius($.NSMakeRect(6, 6, n - 12, n - 12), 22, 22);
    $.NSColor.colorWithSRGBRedGreenBlueAlpha(c(0), c(2), c(4), 1).setFill;
    shape.fill;
    $.NSColor.colorWithSRGBRedGreenBlueAlpha(0, 0, 0, 0.18).setStroke;   // keeps white visible
    shape.lineWidth = 3;
    shape.stroke;
    img.unlockFocus;
    const png = $.NSBitmapImageRep.imageRepWithData(img.TIFFRepresentation)
      .representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $());
    return png.writeToFileAtomically($(path), true) ? path : null;
  } catch (e) { return null; }
}

function update() {
  // Update check (GitHub Releases). update.sh answers from its cache and refreshes it in the
  // background, so it never slows the list. Prints "<version>\t<url>" only when a newer release exists.
  try {
    const app = Application.currentApplication();
    app.includeStandardAdditions = true;
    const line = app.doShellScript("export UPDATE_REPO='stevensommer/alfred-workflows' UPDATE_TAG_PREFIX='brand-colours-v'; '"
      + workflowRoot + "/scripts/update.sh' check 2>/dev/null").trim();
    if (!line) return null;
    const parts = line.split('\t');
    return { version: parts[0], url: parts[1] };
  } catch (e) { return null; }
}

function run() {
  const upper = (env.hex_case || 'upper') !== 'lower';
  const hash = (env.hex_hash || '1') !== '0';
  const brands = loadBrands();
  const items = [];

  const up = update();
  if (up) {
    items.push({
      title: 'Update available: Brand Colours ' + up.version,
      subtitle: 'You have ' + (env.alfred_workflow_version || '?') + '  ·  ↩ download and install',
      arg: up.url,
      variables: { kind: 'update' },
      mods: { cmd: { valid: false, subtitle: 'Press ↩ to update' }, alt: { valid: false, subtitle: 'Press ↩ to update' } },
      valid: true
    });
  }
  problems.forEach(function (p) {
    items.push({ title: 'Skipped brand file: ' + p, subtitle: 'Fix or remove it in your brands folder', valid: false,
      match: 'problem skipped brand file error' });
  });

  brands.forEach(function (b) {
    b.colours.forEach(function (c) {
      const hex = (hash ? '#' : '') + (upper ? c.hex.toUpperCase() : c.hex);
      const rgb = 'rgb(' + [0, 2, 4].map(function (i) { return parseInt(c.hex.substr(i, 2), 16); }).join(', ') + ')';
      const item = {
        title: c.name,
        subtitle: [hex, brands.length > 1 ? b.name : '', c.group].filter(Boolean).join('  ·  '),
        match: [c.name, b.name, c.group, c.hex, '#' + c.hex].filter(Boolean).join(' '),
        arg: hex,
        text: { copy: hex, largetype: hex },
        variables: { kind: 'copy' },
        mods: {
          cmd: { subtitle: 'Paste ' + hex + ' into the frontmost app', arg: hex },
          alt: { subtitle: 'Copy ' + rgb, arg: rgb }
        },
        valid: true
      };
      const icon = swatch(c.hex);
      if (icon) item.icon = { path: icon };
      items.push(item);
    });
  });

  const noMods = { cmd: { valid: false, subtitle: 'Press ↩ to open the editor' }, alt: { valid: false, subtitle: 'Press ↩ to open the editor' } };
  if (brands.length === 0) {
    items.push({
      title: 'Set up your first brand',
      subtitle: 'No brand colours yet  ·  ↩ name your brand and add its colours',
      arg: '',
      variables: { kind: 'manage' },
      mods: noMods,
      valid: true
    });
  } else {
    brands.forEach(function (b) {
      items.push({
        title: 'Edit ' + b.name + '…',
        subtitle: b.colours.length + (b.colours.length === 1 ? ' colour' : ' colours') + '  ·  add, change or remove colours, or delete the brand',
        match: 'edit manage brand ' + b.name,
        arg: b.id,
        variables: { kind: 'manage' },
        mods: noMods,
        valid: true
      });
    });
    items.push({
      title: 'Add a brand…',
      subtitle: 'Open the editor to add another brand',
      match: 'add new brand manage',
      arg: '',
      variables: { kind: 'manage' },
      mods: noMods,
      valid: true
    });
  }

  return JSON.stringify({ variables: { kind: 'copy' }, items: items });
}
