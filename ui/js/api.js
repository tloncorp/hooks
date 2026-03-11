const HooksAPI = {
  base: '/apps/hooks/api',

  async get(path) {
    const res = await fetch(`${this.base}${path}`, { credentials: 'include' });
    if (!res.ok) throw new Error(`GET ${path}: ${res.status}`);
    return res.json();
  },

  async poke(action) {
    const res = await fetch(`${this.base}/action`, {
      method: 'POST',
      credentials: 'include',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(action),
    });
    if (!res.ok) throw new Error(`POST action: ${res.status}`);
    return res.json();
  },

  getHooks() { return this.get('/hooks'); },
  getLogs() { return this.get('/logs'); },

  addHook(hook) { return this.poke({ add: hook }); },

  editHook(id, hook) { return this.poke({ edit: { id, ...hook } }); },

  deleteHook(id) { return this.poke({ del: { id } }); },

  toggleHook(id) { return this.poke({ toggle: { id } }); },

  testHook(id) { return this.poke({ test: { id } }); },

  clearLogs() { return this.poke({ 'clear-logs': null }); },
};

window.HooksAPI = HooksAPI;
