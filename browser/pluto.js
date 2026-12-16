import { prepareDistribution, createJulia } from './src/index.mjs';
import { deleteStore } from './host/idbfs.mjs';

const tag = [...document.scripts].find(s => s.src === import.meta.url);
const endpoints = new Set(['ping', 'auth-check', 'possible_binder_token_please', 'new', 'open', 'shutdown', 'move',
  'notebooklist', 'sample', 'notebookfile', 'statefile', 'notebookexport', 'notebookupload']);
const $ = id => document.getElementById(id);
let startup;

async function installPage(assets) {
  const { page, port } = assets.descriptor.features.server;
  const { PLUTO_PORT, PLUTO_NOTEBOOK } = assets.descriptor.launch.env;
  if (String(port) !== PLUTO_PORT || !PLUTO_NOTEBOOK?.endsWith('.jl')) throw Error('Expected a Pluto notebook distribution.');
  const base = document.createElement('base');
  base.href = assets.options.mirror;
  document.head.prepend(base);
  const response = await fetch(new URL(page, base.href));
  if (!response.ok) throw Error('Could not load the notebook page.');
  const template = new DOMParser().parseFromString(await response.text(), 'text/html');
  for (const node of [...template.head.children]) {
    if (node.type === 'importmap') {
      const map = document.createElement('script');
      map.type = 'importmap';
      map.textContent = node.textContent;
      document.head.append(map);
    } else document.head.append(node);
  }
  document.body.replaceWith(template.body);
  document.title = PLUTO_NOTEBOOK.split('/').pop() + ' · Pluto';
  const { createStartup } = await import(new URL('startup.mjs', base.href).href);
  startup = createStartup($('boot'));
}

function controls(session, assets, home, status) {
  const action = $('storage-action');
  const link = $('switch-notebook');
  const plants = assets.descriptor.name === 'pluto-plants';
  const target = new URL(location.href);
  target.hash = plants ? 'pluto-welcome' : 'pluto-plants';
  link.href = target.href;
  link.textContent = plants ? 'Open Welcome' : 'Open Plant growth';
  link.hidden = false;
  link.onclick = async event => {
    event.preventDefault();
    if (status.persistent) await session.fs.flush().catch(warn);
    history.replaceState(null, '', target);
    location.reload();
  };
  function button(id, fn) {
    const b = $(id);
    b.hidden = b.disabled = false;
    b.onclick = async () => {
      action.hidden = false;
      b.disabled = true;
      action.textContent = 'Working…';
      try { action.textContent = await fn(); }
      catch (error) { action.textContent = error.message; }
      finally { b.disabled = false; }
    };
  }
  button('save-offline', async () => {
    await assets.saveOffline();
    return 'Ready offline';
  });
  button('export-home', async () => {
    const a = document.createElement('a');
    a.href = URL.createObjectURL(new Blob([await session.fs.exportHome()], { type: 'application/x-tar' }));
    a.download = $('export-home').dataset.filename;
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 60000);
    return 'Home exported';
  });
  if (status.persistent) {
    $('home-help').hidden = false;
    $('home-size').textContent = Math.ceil(status.bytes / 1e6) + ' MB at startup';
    button('clear-home', async () => {
      if (!confirm($('clear-home').dataset.confirm)) return '';
      await session.terminate();
      await deleteStore(home.name);
      location.reload();
      return 'Home cleared';
    });
  } else warn(status.reason);
}

function warn(reason) {
  $('storage-warning').hidden = false;
  $('storage-warning').textContent = 'Changes may be lost on reload. Download your home before leaving. ' + reason;
}

function route(session, writable) {
  const root = new URL(document.baseURI);
  const server = session.server({
    path: u => '/' + u.pathname.slice(root.pathname.length) + u.search,
    socketPath: u => '/' + u.search,
    beforeMessage: async () => { if (writable) await session.fs.flush().catch(warn); },
  });
  const realFetch = window.fetch.bind(window);
  window.fetch = (input, init) => {
    const u = new URL(input instanceof Request ? input.url : input, root);
    if (u.origin === root.origin && u.pathname.startsWith(root.pathname) &&
        endpoints.has(u.pathname.slice(root.pathname.length).split('/')[0])) return server.fetch(input, init);
    if (u.origin !== root.origin && !['data:', 'blob:'].includes(u.protocol))
      return Promise.reject(new TypeError('External requests are disabled.'));
    return realFetch(input, init);
  };
  window.WebSocket = class extends server.WebSocket {
    constructor(url, protocols) {
      const u = new URL(url, root);
      if (u.host !== root.host) throw new DOMException('External socket', 'SecurityError');
      super(u.href, protocols);
    }
  };
}

async function editor(id) {
  window.pluto_notebook_id = id;
  window.pluto_injected_environment = { environment: undefined };
  const assets = JSON.parse($('pluto-assets').textContent);
  for (const href of assets.styles) document.head.append(Object.assign(document.createElement('link'), { rel: 'stylesheet', href }));
  await Promise.all(assets.scripts.map(s => new Promise((resolve, reject) => {
    const el = document.createElement('script');
    el.src = s.src;
    el.async = false;
    if (s.module) el.type = 'module';
    if (s.id) el.id = s.id;
    el.onload = resolve;
    el.onerror = () => reject(Error('Could not load ' + s.src));
    document.head.append(el);
  })));
  const timeout = AbortSignal.timeout(180000);
  while (!document.querySelector('pluto-editor:not(.loading) pluto-cell')) {
    timeout.throwIfAborted();
    await new Promise(resolve => setTimeout(resolve, 150));
  }
  $('editor-shell').inert = false;
  startup.finish();
}

async function start() {
  const { distribution: initial, scope, assets: policy, mirror, packageServer } = tag.dataset;
  const distribution = /^#pluto-(plants|welcome)$/.test(location.hash) ? location.hash.slice(1) : initial;
  document.body.textContent = 'Checking browser and loading Pluto…';
  const assets = await prepareDistribution({ distribution, scope, assets: policy, mirror,
    sw: new URL('./juliaw-sw.js', import.meta.url) });
  await installPage(assets);
  const home = { kind: 'indexeddb', name: 'pluto-home', flush: 'manual' };
  const network = packageServer ? { mode: 'packages', proxyURL: new URL(packageServer, location.href).href } : { mode: 'offline' };
  if (performance.getEntriesByType('navigation')[0]?.type === 'reload') {
    try { await navigator.locks?.request(home.name, { signal: AbortSignal.timeout(30000) }, () => {}); } catch {}
  }
  const session = createJulia({ ...assets.options, network, home });
  const ready = Promise.withResolvers();
  let output = '';
  const decoder = new TextDecoder();
  session.on('output', ({ bytes, fd }) => {
    if (fd === 2) return startup.log(new TextDecoder().decode(bytes));
    output += decoder.decode(bytes, { stream: true });
    const lines = output.split('\n');
    output = lines.pop();
    for (const line of lines) {
      startup.log(line);
      if (line.startsWith('PLUTO_STAGE loading')) startup.stage('Loading Pluto', 5, 6);
      if (line.startsWith('PLUTO_STAGE starting')) startup.stage('Starting Pluto', 5, 6);
      const match = /^PLUTO_READY port=(\d+) notebook=(\S+)/.exec(line);
      if (match && Number(match[1]) === assets.descriptor.features.server.port) ready.resolve(match[2]);
    }
  });
  const off = session.on('progress', ({ loaded, total, cached }) => startup.download(loaded, total, cached));
  startup.stage('Loading Julia runtime', 2, 6);
  try {
    const { persistent: [status] } = await session.boot({ signal: AbortSignal.timeout(600000) });
    off();
    startup.stage('Starting Julia', 4, 6);
    const ended = session.done.then(end => {
      if (end.kind !== 'terminated') throw end.error ?? Error('Julia stopped with status ' + end.code);
    });
    const id = await Promise.race([ready.promise, ended, new Promise((_, reject) =>
      AbortSignal.timeout(180000).addEventListener('abort', () => reject(Error('Notebook server timed out.'))))]);
    route(session, status.persistent);
    controls(session, assets, home, status);
    startup.stage('Opening notebook', 6, 6);
    await Promise.race([editor(id), ended]);
    ended.catch(fail);
    return { session, assets };
  } catch (error) {
    await session.terminate();
    await assets.release();
    throw error;
  }
}

function fail(error) {
  if (startup) {
    $('editor-shell').inert = true;
    startup.fail('Could not run Pluto', error.message);
  } else document.body.textContent = 'Could not run Pluto. ' + error.message;
}

window.pluto = start();
window.pluto.catch(fail);
