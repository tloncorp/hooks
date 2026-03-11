const TRIGGERS = {
  'post-add': 'New post',
  'post-edit': 'Post edited',
  'post-delete': 'Post deleted',
  'reply-add': 'New reply',
  'reply-delete': 'Reply deleted',
  'react': 'Reaction',
};

const EFFECTS = {
  webhook: 'Webhook',
  'post-message': 'Post message',
  forward: 'Forward',
  react: 'React',
  delete: 'Delete',
};

const App = {
  hooks: [],
  logs: [],
  channels: [],   // temp for form
  conditions: [],  // temp for form

  async init() {
    document.getElementById('add-btn').onclick = () => this.openModal();
    document.getElementById('modal-close').onclick = () => this.closeModal();
    document.getElementById('cancel-btn').onclick = () => this.closeModal();
    document.getElementById('hook-form').onsubmit = (e) => this.handleSubmit(e);
    document.getElementById('effect-type').onchange = () => this.renderEffectFields();
    document.getElementById('add-channel-btn').onclick = () => this.addChannel();
    document.getElementById('add-condition-btn').onclick = () => this.addCondition();
    document.getElementById('clear-logs-btn').onclick = () => this.clearLogs();
    document.getElementById('modal').onclick = (e) => {
      if (e.target.id === 'modal') this.closeModal();
    };

    await this.loadAll();
  },

  async loadAll() {
    try {
      const [hooks, logs] = await Promise.all([
        HooksAPI.getHooks(),
        HooksAPI.getLogs(),
      ]);
      this.hooks = hooks;
      this.logs = logs;
      this.renderHooks();
      this.renderLogs();
    } catch (err) {
      console.error('Failed to load:', err);
    }
  },

  // -- Render hooks list --

  renderHooks() {
    const el = document.getElementById('hooks-list');
    if (!this.hooks.length) {
      el.innerHTML = '<p class="empty">No hooks configured yet.</p>';
      return;
    }
    el.innerHTML = this.hooks.map(h => {
      const chList = (h.channels || []).map(c =>
        `${c.kind}/${c.ship}/${c.name}`
      ).join(', ');
      return `
      <div class="hook-card ${h.enabled ? '' : 'disabled'}">
        <div class="hook-info">
          <div class="hook-name">
            <span class="status-dot ${h.enabled ? 'active' : 'inactive'}"></span>
            ${esc(h.name)}
          </div>
          <div class="hook-meta">
            <span class="badge event">${esc(TRIGGERS[h.trigger] || h.trigger)}</span>
            <span class="badge method">${esc(EFFECTS[h.effect.type] || h.effect.type)}</span>
            ${h.conditions && h.conditions.length ? `<span class="badge auth">${h.conditions.length} condition${h.conditions.length > 1 ? 's' : ''}</span>` : ''}
          </div>
          ${chList ? `<div class="hook-channels"><code>${esc(chList)}</code></div>` : ''}
          ${h.effect.type === 'webhook' ? `<div class="hook-url"><code>${esc(h.effect.url)}</code></div>` : ''}
        </div>
        <div class="hook-actions">
          <button class="btn small" onclick="App.toggleHook('${esc(h.id)}')">${h.enabled ? 'Disable' : 'Enable'}</button>
          <button class="btn small" onclick="App.testHook('${esc(h.id)}')">Test</button>
          <button class="btn small" onclick="App.editHook('${esc(h.id)}')">Edit</button>
          <button class="btn small danger" onclick="App.deleteHook('${esc(h.id)}')">Delete</button>
        </div>
      </div>`;
    }).join('');
  },

  // -- Render logs --

  renderLogs() {
    const el = document.getElementById('logs-list');
    if (!this.logs.length) {
      el.innerHTML = '<p class="empty">No activity yet.</p>';
      return;
    }
    el.innerHTML = `
      <table class="logs-table">
        <thead>
          <tr><th>Time</th><th>Event</th><th>Channel</th><th>Detail</th><th>Status</th></tr>
        </thead>
        <tbody>
          ${this.logs.map(d => `
            <tr>
              <td>${new Date(d.sentAt * 1000).toLocaleString()}</td>
              <td><span class="badge event">${esc(d.event)}</span></td>
              <td class="url-cell"><code>${esc(d.channel)}</code></td>
              <td>${esc(d.detail)}</td>
              <td><span class="badge status-${d.status >= 200 && d.status < 300 ? 'ok' : d.status === 0 ? 'neutral' : 'err'}">${d.status}</span></td>
            </tr>
          `).join('')}
        </tbody>
      </table>`;
  },

  // -- Modal / Form --

  openModal(hook) {
    const modal = document.getElementById('modal');
    const title = document.getElementById('modal-title');
    const form = document.getElementById('hook-form');
    form.reset();
    this.channels = [];
    this.conditions = [];

    if (hook) {
      title.textContent = 'Edit Hook';
      document.getElementById('edit-id').value = hook.id;
      document.getElementById('hook-name').value = hook.name;
      document.getElementById('hook-trigger').value = hook.trigger;
      this.channels = (hook.channels || []).slice();
      this.conditions = (hook.conditions || []).slice();
      document.getElementById('effect-type').value = hook.effect.type;
      this.renderEffectFields(hook.effect);
    } else {
      title.textContent = 'Add Hook';
      document.getElementById('edit-id').value = '';
      this.renderEffectFields();
    }

    this.renderChannelsList();
    this.renderConditionsList();
    modal.classList.remove('hidden');
  },

  closeModal() {
    document.getElementById('modal').classList.add('hidden');
  },

  // -- Channels --

  renderChannelsList() {
    const el = document.getElementById('channels-list');
    if (!this.channels.length) {
      el.innerHTML = '<p class="empty-small">All channels (none specified)</p>';
      return;
    }
    el.innerHTML = this.channels.map((c, i) => `
      <div class="tag-item">
        <code>${esc(c.kind)}/${esc(c.ship)}/${esc(c.name)}</code>
        <button type="button" class="btn-icon remove-item" onclick="App.removeChannel(${i})">&times;</button>
      </div>
    `).join('');
  },

  addChannel() {
    const kind = document.getElementById('ch-kind').value;
    const ship = document.getElementById('ch-ship').value.trim();
    const name = document.getElementById('ch-name').value.trim();
    if (!ship || !name) return;
    this.channels.push({ kind, ship, name });
    document.getElementById('ch-ship').value = '';
    document.getElementById('ch-name').value = '';
    this.renderChannelsList();
  },

  removeChannel(i) {
    this.channels.splice(i, 1);
    this.renderChannelsList();
  },

  // -- Conditions --

  renderConditionsList() {
    const el = document.getElementById('conditions-list');
    if (!this.conditions.length) {
      el.innerHTML = '';
      return;
    }
    el.innerHTML = this.conditions.map((c, i) => `
      <div class="tag-item">
        <code>${c.type === 'from-ship' ? `from ${esc(c.ship)}` : `contains "${esc(c.text)}"`}</code>
        <button type="button" class="btn-icon remove-item" onclick="App.removeCondition(${i})">&times;</button>
      </div>
    `).join('');
  },

  addCondition() {
    const type = document.getElementById('cond-type').value;
    const val = document.getElementById('cond-value').value.trim();
    if (!val) return;
    if (type === 'from-ship') {
      this.conditions.push({ type: 'from-ship', ship: val });
    } else {
      this.conditions.push({ type: 'content-contains', text: val });
    }
    document.getElementById('cond-value').value = '';
    this.renderConditionsList();
  },

  removeCondition(i) {
    this.conditions.splice(i, 1);
    this.renderConditionsList();
  },

  // -- Effect fields --

  renderEffectFields(effect) {
    const type = document.getElementById('effect-type').value;
    const el = document.getElementById('effect-fields');

    if (type === 'webhook') {
      const e = effect && effect.type === 'webhook' ? effect : {};
      el.innerHTML = `
        <label for="eff-url">URL</label>
        <input type="url" id="eff-url" placeholder="https://example.com/hook" value="${esc(e.url || '')}" required>
        <label for="eff-method">Method</label>
        <select id="eff-method">
          <option value="post" ${(e.method || 'post') === 'post' ? 'selected' : ''}>POST</option>
          <option value="get" ${e.method === 'get' ? 'selected' : ''}>GET</option>
          <option value="put" ${e.method === 'put' ? 'selected' : ''}>PUT</option>
          <option value="patch" ${e.method === 'patch' ? 'selected' : ''}>PATCH</option>
          <option value="delete" ${e.method === 'delete' ? 'selected' : ''}>DELETE</option>
        </select>
        <fieldset class="inner">
          <legend>Authentication</legend>
          <select id="auth-type" onchange="App.renderAuthFields()">
            <option value="none" ${!e.auth || e.auth.type === 'none' ? 'selected' : ''}>None</option>
            <option value="bearer" ${e.auth && e.auth.type === 'bearer' ? 'selected' : ''}>Bearer Token</option>
            <option value="api-key" ${e.auth && e.auth.type === 'api-key' ? 'selected' : ''}>API Key Header</option>
            <option value="basic" ${e.auth && e.auth.type === 'basic' ? 'selected' : ''}>Basic Auth</option>
          </select>
          <div id="auth-fields"></div>
        </fieldset>
        <fieldset class="inner">
          <legend>Custom Headers</legend>
          <div id="headers-list"></div>
          <button type="button" class="btn small" onclick="App.addHeaderRow()">+ Header</button>
        </fieldset>
      `;
      this.renderAuthFields(e.auth);
      this.renderHeaders(e.headers || []);
    } else if (type === 'post-message') {
      const e = effect && effect.type === 'post-message' ? effect : {};
      const ch = e.channel || {};
      el.innerHTML = `
        <label>Target channel</label>
        <div class="add-row">
          <select id="eff-ch-kind">
            <option value="chat" ${ch.kind === 'chat' ? 'selected' : ''}>Chat</option>
            <option value="diary" ${ch.kind === 'diary' ? 'selected' : ''}>Diary</option>
            <option value="heap" ${ch.kind === 'heap' ? 'selected' : ''}>Heap</option>
          </select>
          <input type="text" id="eff-ch-ship" placeholder="~ship" value="${esc(ch.ship || '')}">
          <input type="text" id="eff-ch-name" placeholder="channel-name" value="${esc(ch.name || '')}">
        </div>
        <label for="eff-message">Message</label>
        <input type="text" id="eff-message" placeholder="Hello from hooks!" value="${esc(e.message || '')}">
      `;
    } else if (type === 'forward') {
      const e = effect && effect.type === 'forward' ? effect : {};
      const ch = e.channel || {};
      el.innerHTML = `
        <label>Forward to channel</label>
        <div class="add-row">
          <select id="eff-ch-kind">
            <option value="chat" ${ch.kind === 'chat' ? 'selected' : ''}>Chat</option>
            <option value="diary" ${ch.kind === 'diary' ? 'selected' : ''}>Diary</option>
            <option value="heap" ${ch.kind === 'heap' ? 'selected' : ''}>Heap</option>
          </select>
          <input type="text" id="eff-ch-ship" placeholder="~ship" value="${esc(ch.ship || '')}">
          <input type="text" id="eff-ch-name" placeholder="channel-name" value="${esc(ch.name || '')}">
        </div>
      `;
    } else if (type === 'react') {
      const e = effect && effect.type === 'react' ? effect : {};
      el.innerHTML = `
        <label for="eff-emoji">Emoji</label>
        <input type="text" id="eff-emoji" placeholder="👍" value="${esc(e.emoji || '')}" maxlength="4">
      `;
    } else if (type === 'delete') {
      el.innerHTML = '<p class="hint">The triggering post will be deleted.</p>';
    }
  },

  renderAuthFields(auth) {
    const type = document.getElementById('auth-type')?.value;
    const el = document.getElementById('auth-fields');
    if (!el) return;
    if (!type || type === 'none') {
      el.innerHTML = '';
    } else if (type === 'bearer') {
      el.innerHTML = `
        <label for="auth-token">Token</label>
        <input type="text" id="auth-token" placeholder="your-token" value="${auth && auth.type === 'bearer' ? esc(auth.token) : ''}">
      `;
    } else if (type === 'api-key') {
      el.innerHTML = `
        <label for="auth-header">Header Name</label>
        <input type="text" id="auth-header" placeholder="X-API-Key" value="${auth && auth.type === 'api-key' ? esc(auth.header) : ''}">
        <label for="auth-key">Key</label>
        <input type="text" id="auth-key" placeholder="your-api-key" value="${auth && auth.type === 'api-key' ? esc(auth.key) : ''}">
      `;
    } else if (type === 'basic') {
      el.innerHTML = `
        <label for="auth-username">Username</label>
        <input type="text" id="auth-username" value="${auth && auth.type === 'basic' ? esc(auth.username) : ''}">
        <label for="auth-password">Password</label>
        <input type="password" id="auth-password" value="${auth && auth.type === 'basic' ? esc(auth.password) : ''}">
      `;
    }
  },

  renderHeaders(headers) {
    const el = document.getElementById('headers-list');
    if (!el) return;
    el.innerHTML = '';
    (headers || []).forEach(h => this.addHeaderRow(h.key, h.value));
  },

  addHeaderRow(key, value) {
    const el = document.getElementById('headers-list');
    if (!el) return;
    const row = document.createElement('div');
    row.className = 'header-row';
    row.innerHTML = `
      <input type="text" class="header-key" placeholder="Header name" value="${key ? esc(key) : ''}">
      <input type="text" class="header-value" placeholder="Value" value="${value ? esc(value) : ''}">
      <button type="button" class="btn-icon remove-header">&times;</button>
    `;
    row.querySelector('.remove-header').onclick = () => row.remove();
    el.appendChild(row);
  },

  // -- Form data --

  getFormData() {
    const effectType = document.getElementById('effect-type').value;
    let effect;

    if (effectType === 'webhook') {
      const headers = Array.from(document.querySelectorAll('.header-row')).map(row => ({
        key: row.querySelector('.header-key').value.trim(),
        value: row.querySelector('.header-value').value.trim(),
      })).filter(h => h.key);

      const authType = document.getElementById('auth-type')?.value || 'none';
      let auth = { type: 'none' };
      if (authType === 'bearer') {
        auth = { type: 'bearer', token: document.getElementById('auth-token').value };
      } else if (authType === 'api-key') {
        auth = { type: 'api-key', header: document.getElementById('auth-header').value, key: document.getElementById('auth-key').value };
      } else if (authType === 'basic') {
        auth = { type: 'basic', username: document.getElementById('auth-username').value, password: document.getElementById('auth-password').value };
      }

      effect = {
        type: 'webhook',
        url: document.getElementById('eff-url').value.trim(),
        method: document.getElementById('eff-method').value,
        headers,
        auth,
      };
    } else if (effectType === 'post-message') {
      effect = {
        type: 'post-message',
        channel: {
          kind: document.getElementById('eff-ch-kind').value,
          ship: document.getElementById('eff-ch-ship').value.trim(),
          name: document.getElementById('eff-ch-name').value.trim(),
        },
        message: document.getElementById('eff-message').value,
      };
    } else if (effectType === 'forward') {
      effect = {
        type: 'forward',
        channel: {
          kind: document.getElementById('eff-ch-kind').value,
          ship: document.getElementById('eff-ch-ship').value.trim(),
          name: document.getElementById('eff-ch-name').value.trim(),
        },
      };
    } else if (effectType === 'react') {
      effect = { type: 'react', emoji: document.getElementById('eff-emoji').value };
    } else {
      effect = { type: 'delete' };
    }

    return {
      name: document.getElementById('hook-name').value.trim(),
      trigger: document.getElementById('hook-trigger').value,
      channels: this.channels,
      conditions: this.conditions,
      effect,
    };
  },

  async handleSubmit(e) {
    e.preventDefault();
    const data = this.getFormData();
    const editId = document.getElementById('edit-id').value;

    try {
      if (editId) {
        await HooksAPI.editHook(editId, data);
      } else {
        await HooksAPI.addHook(data);
      }
      this.closeModal();
      await this.loadAll();
    } catch (err) {
      console.error('Save failed:', err);
      alert('Failed to save hook');
    }
  },

  // -- Actions --

  async toggleHook(id) {
    await HooksAPI.toggleHook(id);
    await this.loadAll();
  },

  async testHook(id) {
    try {
      await HooksAPI.testHook(id);
      setTimeout(() => this.loadAll(), 2000);
    } catch (err) {
      alert('Test failed: ' + err.message);
    }
  },

  editHook(id) {
    const h = this.hooks.find(h => h.id === id);
    if (h) this.openModal(h);
  },

  async deleteHook(id) {
    if (!confirm('Delete this hook?')) return;
    await HooksAPI.deleteHook(id);
    await this.loadAll();
  },

  async clearLogs() {
    await HooksAPI.clearLogs();
    await this.loadAll();
  },
};

function esc(s) {
  if (s == null) return '';
  const d = document.createElement('div');
  d.textContent = String(s);
  return d.innerHTML;
}

window.App = App;
document.addEventListener('DOMContentLoaded', () => App.init());
