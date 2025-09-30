(() => {
  const api = (window.API_BASE || localStorage.getItem('API_BASE')) || (location.origin.replace(':5173', ':8000'));
  document.getElementById('apiBase').textContent = api;

  const out = document.getElementById('output');
  const taskEl = document.getElementById('taskId');

  function setOutput(obj) {
    out.textContent = typeof obj === 'string' ? obj : JSON.stringify(obj, null, 2);
  }

  async function post(path, body) {
    const res = await fetch(api + path, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body)
    });
    const text = await res.text();
    let json;
    try { json = JSON.parse(text); } catch { json = text; }
    return { ok: res.ok, status: res.status, headers: res.headers, json };
  }

  async function get(path) {
    const res = await fetch(api + path);
    const text = await res.text();
    let json;
    try { json = JSON.parse(text); } catch { json = text; }
    return { ok: res.ok, status: res.status, headers: res.headers, json };
  }

  // Removed immediate cook route; use slow_cook or slow_cook_agent instead

  document.getElementById('btnSlow').onclick = async () => {
    const dish = document.getElementById('dish').value;
    const res = await post('/slow_cook', { dish });
    taskEl.textContent = res.headers.get('x-task-id') || res?.json?.task_id || '(none)';
    setOutput(res.json);
  };

  document.getElementById('btnAgent').onclick = async () => {
    const dish = document.getElementById('dish').value;
    const res = await post('/slow_cook_agent', { dish });
    taskEl.textContent = res.headers.get('x-task-id') || res?.json?.task_id || '(none)';
    setOutput(res.json);
  };

  document.getElementById('btnStatus').onclick = async () => {
    const id = taskEl.textContent;
    if (!id || id === '(none)') return setOutput('No task id');
    const res = await get('/status/' + id);
    setOutput(res.json);
  };

  document.getElementById('btnAutoPoll').onclick = async () => {
    const id = taskEl.textContent;
    if (!id || id === '(none)') return setOutput('No task id');
    for (let i = 0; i < 10; i++) {
      const res = await get('/status/' + id);
      setOutput(res.json);
      if (res?.json?.status && res.json.status !== 'processing') break;
      await new Promise(r => setTimeout(r, 2000));
    }
  };
})();
