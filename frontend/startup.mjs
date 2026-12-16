const megabytes = bytes => Math.round(bytes / 1e6);

export function createStartup(element) {
  const title = element.querySelector('[data-startup-title]');
  const progress = element.querySelector('progress');
  const detail = element.querySelector('[data-startup-detail]');
  const elapsed = element.querySelector('[data-startup-elapsed]');
  const errorText = element.querySelector('[data-startup-error]');
  const log = element.querySelector('pre');
  let error = false;
  let cacheSource = '';

  function updateElapsed() {
    const seconds = performance.now() / 1000;
    elapsed.textContent = seconds < 60
      ? Math.floor(seconds) + ' s'
      : Math.floor(seconds / 60) + ' min ' + Math.floor(seconds % 60) + ' s';
  }
  updateElapsed();
  const clock = setInterval(updateElapsed, 500);

  function writeLog(line) {
    log.textContent += line.endsWith('\n') ? line : line + '\n';
    if (log.textContent.length > 200000) log.textContent = log.textContent.slice(-150000);
  }

  function showProgress(text, value, max) {
    if (value === undefined) {
      progress.removeAttribute('value');
    } else {
      progress.max = max;
      progress.value = value;
    }
    progress.setAttribute('aria-valuetext', text);
    detail.textContent = text;
  }

  return {
    stage(text, step, total) {
      if (error || element.hidden) return;
      title.textContent = text;
      const label = `Step ${step} of ${total}`;
      showProgress(cacheSource ? `${label} · ${cacheSource}` : label, step - 1, total);
      writeLog(`[${elapsed.textContent}] ${text}`);
    },
    download(loaded, total, stored) {
      if (error || element.hidden || total <= 0) return;
      const text = `${megabytes(loaded)} of ${megabytes(total)} MB`;
      const source = loaded && stored === loaded ? 'From cache'
        : stored ? `${megabytes(stored)} MB from cache` : 'Downloading';
      if (loaded >= total) {
        cacheSource = stored === loaded ? `${megabytes(total)} MB from cache`
          : stored ? `${megabytes(stored)} MB cached, ${megabytes(total - stored)} MB downloaded`
          : `${megabytes(total)} MB downloaded`;
        writeLog(`[${elapsed.textContent}] ${cacheSource}`);
      }
      showProgress(`${text} · ${source}`, loaded, total);
    },
    log: writeLog,
    fail(heading, message) {
      error = true;
      clearInterval(clock);
      updateElapsed();
      element.hidden = false;
      title.textContent = heading;
      errorText.textContent = String(message).split('\n', 1)[0];
      errorText.hidden = false;
      progress.hidden = true;
      detail.hidden = true;
      writeLog(`[${elapsed.textContent}] ${heading}: ${message}`);
    },
    finish() {
      clearInterval(clock);
      element.hidden = true;
    },
  };
}
