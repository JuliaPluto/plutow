import { createHash } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';

const [site, out] = process.argv.slice(2);
const digest = data => createHash('sha256').update(data).digest('hex');
const assets = JSON.parse(await readFile('licenses/assets.json'));
await mkdir(join(out, 'pluto'));
for (const [path, { sha256 }] of Object.entries(assets)) {
  const data = await readFile(join(site, path));
  if (digest(data) !== sha256) throw Error('Review changed frontend asset and licence: ' + path);
  await writeFile(join(out, path), data);
}

const file = 'THIRD-PARTY-NOTICES.html';
const original = await readFile(join(site, file), 'utf8');
// Only replace the reviewed frontend inventory between the runtime and package notices.
const start = original.indexOf('&#64;codemirror/autocomplete\nVersion:');
const end = original.indexOf('\n\npackages/', start);
if (start < 0 || end < 0 || digest(original.slice(start, end)) !== '7cac1e57170320d0eac87404a015fcae8b9cf7cc5681df80f86be0dae31e4e4c') {
  throw Error('Review the assembled frontend notices before replacing them');
}
const sections = [];
for (const path of ['NOTICE.md', 'LICENSE.md', 'licenses/sources.txt', 'licenses/editor.txt',
  'licenses/plots.txt', 'licenses/assets.json']) {
  const text = await readFile(path, 'utf8');
  sections.push(path + '\n\n' + text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;'));
}
await writeFile(join(out, file), original.slice(0, start) + sections.join('\n') + original.slice(end));
