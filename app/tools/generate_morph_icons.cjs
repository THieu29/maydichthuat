const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const srcFile = path.join(
  root,
  'third_party',
  'morphicons',
  'website',
  'lib',
  'icon-sets',
  'lucide-outline.ts',
);
const outFile = path.join(
  root,
  'lib',
  'ui',
  'core',
  'widgets',
  'morph_icons_data.g.dart',
);

const wantedIcons = [
  'activity',
  'alert',
  'arrow-down',
  'book',
  'check',
  'check-circle',
  'chevron-down',
  'chevron-right',
  'chevron-up',
  'circle',
  'clock',
  'cloud',
  'copy',
  'edit',
  'file',
  'globe',
  'graduation',
  'info',
  'mic',
  'monitor',
  'play',
  'plus',
  'refresh',
  'search',
  'send',
  'sliders',
  'sparkles',
  'stop',
  'trash',
  'undo',
  'upload',
  'user',
  'users',
  'wifi',
  'x',
  'x-circle',
];

function toCamelCase(slug) {
  return slug.replace(/-([a-z0-9])/g, (_, c) => c.toUpperCase());
}

function parseAttrs(raw) {
  const attrs = {};
  const re = /([a-zA-Z0-9_-]+)="([^"]*)"/g;
  let m;
  while ((m = re.exec(raw)) !== null) {
    attrs[m[1]] = m[2];
  }
  return attrs;
}

function parseElements(svgMarkup) {
  const elements = [];
  const tagRe = /<(path|rect|circle|line)\b([^>]*?)\/?\s*>/g;
  let m;
  while ((m = tagRe.exec(svgMarkup)) !== null) {
    const tag = m[1];
    const attrs = parseAttrs(m[2]);
    if (tag === 'path') {
      const escapedD = attrs.d.replace(/'/g, "\\'");
      elements.push(`MorphPath('${escapedD}')`);
    } else if (tag === 'rect') {
      const parts = [
        `x: ${attrs.x ?? '0'}`,
        `y: ${attrs.y ?? '0'}`,
        `width: ${attrs.width}`,
        `height: ${attrs.height}`,
      ];
      if (attrs.rx !== undefined) parts.push(`rx: ${attrs.rx}`);
      if (attrs.ry !== undefined) parts.push(`ry: ${attrs.ry}`);
      elements.push(`MorphRect(${parts.join(', ')})`);
    } else if (tag === 'circle') {
      elements.push(
        `MorphCircle(cx: ${attrs.cx ?? '0'}, cy: ${attrs.cy ?? '0'}, r: ${attrs.r})`,
      );
    } else if (tag === 'line') {
      elements.push(
        `MorphLine(${attrs.x1 ?? '0'}, ${attrs.y1 ?? '0'}, ${attrs.x2 ?? '0'}, ${attrs.y2 ?? '0'})`,
      );
    }
  }
  return elements;
}

const tsSource = fs.readFileSync(srcFile, 'utf8');
const lines = tsSource.split(/\r?\n/);
const entries = new Map();

for (const line of lines) {
  const match = line.match(/^\s+"([^"]+)":\s*(\[.*\])\s*,?\s*$/);
  if (!match) continue;
  const key = match[1];
  if (!wantedIcons.includes(key)) continue;
  const arr = JSON.parse(match[2]);
  const svgMarkup = arr[3];
  const elements = parseElements(svgMarkup);
  if (elements.length === 0) {
    throw new Error(`No SVG elements parsed for "${key}" from: ${svgMarkup}`);
  }
  entries.set(key, { id: arr[0], elements });
}

for (const key of wantedIcons) {
  if (!entries.has(key)) {
    throw new Error(`Missing icon "${key}" in ${srcFile}`);
  }
}

const out = [
  '// GENERATED CODE - DO NOT MODIFY BY HAND.',
  '// Extracted from cloned guillermolg00/morphicons:',
  '// third_party/morphicons/website/lib/icon-sets/lucide-outline.ts',
  '',
  "import '../../../domain/morph_engine.dart';",
  '',
  'abstract final class GeneratedMorphIcons {',
];

for (const key of wantedIcons) {
  const name = toCamelCase(key);
  const { id, elements } = entries.get(key);
  out.push(`  static const MorphIconData ${name} = MorphIconData('${id}', [`);
  for (const el of elements) {
    out.push(`    ${el},`);
  }
  out.push('  ]);');
  out.push('');
}

out.push('}');
out.push('');

fs.writeFileSync(outFile, out.join('\n'), 'utf8');
console.log(`Generated ${wantedIcons.length} icons -> ${outFile}`);
