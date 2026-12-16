import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { parseArgs } from 'node:util';
import { pathToFileURL } from 'node:url';

const { values } = parseArgs({ options: {
  ts: { type: 'string' }, stage: { type: 'string' }, chromium: { type: 'string' }, firefox: { type: 'string' },
  notebook: { type: 'string' },
} });
if (!values.ts || !values.stage || !(values.chromium || values.firefox)) throw Error('Provide --ts DIR --stage DIR and --chromium EXE or --firefox EXE');
const tools = pathToFileURL(resolve(values.ts, 'tools') + '/');
const { launch } = await import(new URL('tests/driver.mjs', tools));
const { listen, serveMirror } = await import(new URL('serve.mjs', tools));
const { planRelease } = await import(new URL('edge/plan.mjs', tools));
const plan = await planRelease({ stage: values.stage, base: 'http://127.0.0.1/',
  approved: 'distributions/release-candidates.json', catalogue: 'distributions/catalogue.json' });
const sizes = new Map([...plan.objects, ...plan.descriptors].map(r => [r.key, r.size]));

async function poll(browser, inspect, arg) {
  const end = Date.now() + 240000;
  do {
    const result = await browser.eval(inspect, arg);
    if (result) return result;
    await new Promise(resolve => setTimeout(resolve, 300));
  } while (Date.now() < end);
  throw Error(await browser.eval(() => document.body.innerText.slice(0, 900) + document.querySelector('#boot-log')?.textContent.slice(-1200)));
}

function settled(plants) {
  if (document.body.innerText.startsWith('Could not run Pluto') || document.querySelector('#boot-error-text:not([hidden])'))
    throw Error(document.body.innerText + document.querySelector('#boot-log')?.textContent.slice(-900));
  const n = window.editor_state?.notebook;
  if (!document.querySelector('#boot[hidden]') || n?.cell_order.length !== (plants ? 10 : 17)) return;
  if (n.cell_order.some(id => {
    const c = n.cell_results[id];
    return !c?.output?.last_run_timestamp || c.running || c.queued;
  })) return;
  if (!plants && !document.body.innerText.includes('Row 10 of Pascal')) return;
  const traces = document.querySelector('.js-plotly-plot')?.data;
  if (plants && !(traces?.length === 2 && traces.every(t => Math.max(...t.x) === 4))) return;
  if (n.cell_order.some(id => n.cell_results[id].errored)) throw Error(JSON.stringify(n.cell_order.filter(id => n.cell_results[id].errored).map(id => [n.cell_inputs[id].code, n.cell_results[id].output.body])).slice(0,3200));
  return true;
}

async function run(engine, notebook) {
  const dir = await mkdtemp(join(tmpdir(), 'notebook-'));
  const site = join(dir, 'site');
  const plants = notebook === 'plants';
  let app, mirror, browser;
  try {
    execFileSync(process.execPath, ['tools/site.mjs', site]);
    mirror = await serveMirror(plan);
    const config = join(site, 'juliaw-site.js');
    await writeFile(config, (await readFile(config, 'utf8')).replace('https://wasm-dist.julialang.workers.dev/', mirror.url));
    await writeFile(join(site, 'index.html'), await readFile('examples/' + notebook + '.html'));
    const types = { js: 'text/javascript', mjs: 'text/javascript', html: 'text/html' };
    let bytes = 0;
    app = await listen(async (req, res) => {
      const file = req.url.slice('/demo/'.length) || 'index.html';
      if (!req.url.startsWith('/demo/') || !/^[\w./-]+$/.test(file) || file.includes('..')) return res.writeHead(404).end();
      const data = await readFile(join(site, file));
      bytes += data.length;
      res.writeHead(200, { 'Content-Type': types[file.split('.').pop()], 'Cache-Control': 'no-store' }).end(data);
    });
    const profile = join(dir, 'profile');
    await mkdir(profile);
    browser = await launch(engine, values[engine], profile);
    const url = app.url + 'demo/';
    console.log(engine, notebook, url);
    await browser.visit(url);
    await poll(browser, settled, plants);
    const gets = mirror.requests.filter(req => req.method === 'GET');
    assert(gets.length && gets.every(req => req.origin === new URL(url).origin));
    console.log('cold body bytes', app.url, bytes, mirror.url, gets.reduce((s, req) => s + sizes.get(req.key), 0), gets.length, 'GETs');
    const changed = () => window.editor_state.notebook.cell_results[window.testCell].output.body === '42';
    if (!plants) {
      await browser.eval(async () => {
        const n = window.editor_state.notebook;
        const id = window.testCell = n.cell_order.find(k => n.cell_inputs[k].code.trim() === '1 + 1');
        if (n.cell_results[id].output.body !== '2') throw Error('Initial result');
        const actions = document.querySelector('pluto-cell')._internal_pluto_actions;
        await actions.set_local_cell(id, '6 * 7');
        await actions.set_and_run_multiple([id]);
        localStorage.setItem('testCell', id);
      });
      await poll(browser, changed);
      console.log('Welcome cell edit 2 → 42');
    } else {
      await browser.eval(() => {
        const slider = document.querySelector('pluto-output input[type=range]');
        slider.value = 6;
        slider.dispatchEvent(new Event('input', { bubbles: true }));
      });
      await poll(browser, () => document.querySelector('.js-plotly-plot')?.data.every(t => Math.max(...t.x) === 6));
      console.log('Plant growth traces day 4 → 6');
    }
    await browser.eval(async () => {
      const { session } = await window.pluto;
      await session.fs.flush();
      document.querySelector('#save-offline').click();
    });
    await poll(browser, () => {
      const text = document.querySelector('#storage-action').textContent;
      if (text && !['Working…', 'Ready offline'].includes(text)) throw Error(text);
      return text === 'Ready offline';
    });
    await browser.eval(async () => (await window.pluto).session.terminate());
    await Promise.all([app.close(), mirror.close()]);
    await assert.rejects(fetch(url));
    await assert.rejects(fetch(mirror.url));
    app = mirror = null;
    await browser.reload();
    await poll(browser, settled, plants);
    if (!plants) {
      await browser.eval(() => { window.testCell = localStorage.getItem('testCell'); });
      await poll(browser, changed);
    }
    assert.equal(await browser.eval(async () => (await (await window.pluto).session.boot()).downloaded), 0);
    assert.ok(await browser.eval(async () => {
      const link = document.querySelector('#notebooks a[href="./THIRD-PARTY-NOTICES.html"]');
      const response = await fetch(link.href);
      const text = await response.text();
      return response.ok && text.includes('Copyright (c) 2020-2026 the Pluto.jl authors') &&
        text.includes('Jon Malmaud') && text.includes('Copyright Executable Books Project') &&
        !text.includes('vmsg.wasm') && !document.getElementById('vmsg-wasm');
    }), 'The offline notebook must retain its source and frontend notices');
    console.log(engine, notebook, 'offline reload with both origins stopped, zero downloads, notices available');
  } catch (error) {
    if (browser) console.error(await browser.eval(() => document.querySelector('#boot-log')?.textContent.slice(-1000)).catch(() => null));
    throw error;
  } finally {
    await browser?.close();
    await Promise.all([app?.close(), mirror?.close()]);
    await rm(dir, { recursive: true, force: true, maxRetries: 5 });
  }
}
for (const engine of ['chromium', 'firefox']) if (values[engine]) {
  for (const notebook of values.notebook ? [values.notebook] : ['welcome', 'plants']) await run(engine, notebook);
}
