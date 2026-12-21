(function () {
  'use strict';

  var toastTimer = null;
  function toast(message) {
    var el = document.querySelector('.toast');
    if (!el) {
      el = document.createElement('div');
      el.className = 'toast';
      el.setAttribute('role', 'status');
      el.setAttribute('aria-live', 'polite');
      document.body.appendChild(el);
    }
    el.textContent = message;
    el.classList.add('is-show');
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(function () { el.classList.remove('is-show'); }, 2600);
  }

  function closeDialog(dialog) {
    if (dialog && typeof dialog.close === 'function' && dialog.open) dialog.close();
  }

  /* ---------- 管理登录 ---------- */
  var loginForm = document.querySelector('[data-admin-login-form]');
  if (loginForm) {
    loginForm.addEventListener('submit', function (event) {
      event.preventDefault();
      var username = loginForm.querySelector('#admin-username');
      var password = loginForm.querySelector('#admin-password');
      if (!username || !username.value.trim() || !password || !password.value.trim()) {
        toast('请输入管理员账号和密码。');
        if (username && !username.value.trim()) username.focus();
        else if (password) password.focus();
        return;
      }
      var submit = loginForm.querySelector('button[type="submit"]');
      if (submit) {
        submit.disabled = true;
        submit.textContent = '正在进入…';
      }
      window.setTimeout(function () { window.location.href = 'index.html'; }, 450);
    });
  }

  /* 通用密码显示切换 / 演示提示 */
  document.addEventListener('click', function (event) {
    var target = event.target instanceof Element ? event.target : null;
    if (!target) return;

    var toggle = target.closest('[data-admin-toggle-password]');
    if (toggle) {
      var input = document.getElementById(toggle.getAttribute('data-admin-toggle-password'));
      if (!input) return;
      var show = input.type === 'password';
      input.type = show ? 'text' : 'password';
      toggle.setAttribute('aria-label', show ? '隐藏密码' : '显示密码');
      toggle.setAttribute('aria-pressed', show ? 'true' : 'false');
      return;
    }

    var demo = target.closest('[data-admin-demo]');
    if (demo) {
      event.preventDefault();
      toast(demo.getAttribute('data-admin-demo') || '这个入口在完整版本里展开。');
      return;
    }

    var closeBtn = target.closest('[data-dialog-close]');
    if (closeBtn) {
      closeDialog(closeBtn.closest('dialog'));
      return;
    }

    if (target.matches('dialog.admin-dialog')) {
      closeDialog(target);
      return;
    }

    /* ---------- 举报筛选 ---------- */
    var filterBtn = target.closest('[data-report-filter]');
    if (filterBtn) {
      applyReportFilter(filterBtn.getAttribute('data-report-filter'));
      return;
    }

    /* ---------- 举报打开 ---------- */
    var reportOpen = target.closest('[data-report-open]');
    if (reportOpen) {
      openReportDialog(reportOpen);
      return;
    }

    /* ---------- 举报确认 ---------- */
    var reportConfirm = target.closest('[data-report-confirm]');
    if (reportConfirm) {
      confirmReport();
      return;
    }

    /* ---------- 通用确认操作 ---------- */
    var confirmTrigger = target.closest('[data-confirm-action]');
    if (confirmTrigger) {
      pending = {
        kind: confirmTrigger.getAttribute('data-confirm-action'),
        id: confirmTrigger.getAttribute('data-target-id') || ''
      };
      setActionDialog(confirmTrigger);
      return;
    }

    var actionConfirm = target.closest('[data-action-confirm]');
    if (actionConfirm) {
      if (pending && typeof pending.kind === 'string') {
        executePendingAction();
      }
      return;
    }

    /* ---------- 解封 ---------- */
    var unban = target.closest('[data-admin-unban]');
    if (unban) {
      var userRow = unban.closest('[data-user-id]');
      if (userRow) setUserState(userRow, 'active');
      var banDialog = document.getElementById('action-dialog');
      closeDialog(banDialog);
      toast('已解除封禁，用户可以重新登录。');
      return;
    }

    /* ---------- 搜索 ---------- */
    // 输入事件在下面单独处理
  });

  /* ---------- 举报数据与处理 ---------- */
  var reportDialog = document.getElementById('report-dialog');
  var reportActions = {
    user: ['dismiss', 'ban'],
    post: ['dismiss', 'delete', 'ban'],
    team: ['dismiss', 'dissolve']
  };
  var reportActionMessages = {
    dismiss: '已驳回这条举报。',
    delete: '动态已下架，App 端不再展示。',
    ban: '已封禁该用户，账号将同步下线。',
    dissolve: '队伍已解散，成员会收到通知。'
  };
  var reportLabels = {
    user: { icon: '用', label: '用户' },
    post: { icon: '帖', label: '动态' },
    team: { icon: '队', label: '队伍' }
  };

  function applyReportFilter(filter) {
    document.querySelectorAll('[data-report-filter]').forEach(function (btn) {
      var active = btn.getAttribute('data-report-filter') === filter;
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-selected', active ? 'true' : 'false');
    });
    var visible = 0;
    document.querySelectorAll('[data-report-row]').forEach(function (row) {
      var show = row.getAttribute('data-report-status') === filter;
      row.hidden = !show;
      if (show) visible += 1;
    });
    var empty = document.getElementById('report-empty');
    if (empty) empty.hidden = visible > 0;
    var count = document.getElementById('report-showing');
    if (count) count.textContent = String(visible);
    var label = document.getElementById('report-current-label');
    if (label) {
      label.textContent = filter === 'pending' ? '待处理' : (filter === 'processed' ? '已处理' : '已驳回');
    }
    updateReportCounts();
  }

  function updateReportCounts() {
    ['pending', 'processed', 'rejected'].forEach(function (status) {
      var total = document.querySelectorAll('[data-report-row][data-report-status="' + status + '"]').length;
      document.querySelectorAll('[data-count-for="' + status + '"]').forEach(function (el) { el.textContent = String(total); });
    });
    var sideBadge = document.getElementById('side-pending-badge');
    if (sideBadge) sideBadge.textContent = String(document.querySelectorAll('[data-report-row][data-report-status="pending"]').length);
  }

  function openReportDialog(button) {
    if (!reportDialog) return;
    var type = button.getAttribute('data-report-type') || 'user';
    var info = reportLabels[type] || reportLabels.user;
    reportDialog.dataset.reportId = button.getAttribute('data-report-id') || '';
    reportDialog.dataset.reportType = type;
    var setText = function (id, text) {
      var el = document.getElementById(id);
      if (el) el.textContent = text || '';
    };
    setText('report-dialog-sub', (button.getAttribute('data-report-id') || '') + ' · ' + info.label);
    setText('report-preview-icon', info.icon);
    setText('report-preview-title', button.getAttribute('data-report-object'));
    setText('report-preview-summary', button.getAttribute('data-report-summary'));
    setText('report-preview-extra', button.getAttribute('data-report-extra') || '');
    setText('report-context-reason', button.getAttribute('data-report-reason'));
    setText('report-context-reporter', button.getAttribute('data-report-reporter'));
    setText('report-context-time', button.getAttribute('data-report-time'));
    var allowed = reportActions[type] || ['dismiss'];
    reportDialog.querySelectorAll('input[name="report-action"]').forEach(function (input) {
      var value = input.value;
      input.checked = false;
      input.disabled = !allowed.includes(value);
    });
    if (typeof reportDialog.showModal === 'function') reportDialog.showModal();
    else reportDialog.setAttribute('open', '');
  }

  function confirmReport() {
    if (!reportDialog) return;
    var selected = reportDialog.querySelector('input[name="report-action"]:checked');
    if (!selected) {
      toast('先选择一种处理方式。');
      return;
    }
    var action = selected.value;
    var id = reportDialog.dataset.reportId;
    var type = reportDialog.dataset.reportType;
    var row = document.querySelector('[data-report-row][data-report-id="' + id + '"]');
    if (row) {
      var rejected = action === 'dismiss';
      row.setAttribute('data-report-status', rejected ? 'rejected' : 'processed');
      var status = row.querySelector('[data-report-status-cell]');
      if (status) {
        status.textContent = rejected ? '已驳回' : '已处理';
        status.className = 'status ' + (rejected ? 'is-neutral' : 'is-ok');
      }
      var actionCell = row.querySelector('[data-report-actions]');
      if (actionCell) actionCell.innerHTML = '<span class="subtle">已归档</span>';
    }
    closeDialog(reportDialog);
    var currentFilter = document.querySelector('[data-report-filter].is-active');
    applyReportFilter(currentFilter ? currentFilter.getAttribute('data-report-filter') : 'pending');
    toast(reportActionMessages[action] || '处理完成。');
  }

  /* ---------- 通用操作确认 ---------- */
  var actionDialog = document.getElementById('action-dialog');
  var pending = null;

  function setActionDialog(trigger) {
    if (!actionDialog) return;
    var title = trigger.getAttribute('data-confirm-title') || '确认要处理吗？';
    var sub = trigger.getAttribute('data-confirm-sub') || '这个操作完成后会立即生效。';
    var label = trigger.getAttribute('data-confirm-label') || '确认';
    var eyebrow = trigger.getAttribute('data-confirm-eyebrow') || '请确认';
    var titleEl = document.getElementById('action-title');
    var subEl = document.getElementById('action-sub');
    var eyebrowEl = document.getElementById('action-eyebrow');
    var confirmEl = document.getElementById('action-confirm');
    if (titleEl) titleEl.textContent = title;
    if (subEl) subEl.textContent = sub;
    if (eyebrowEl) eyebrowEl.textContent = eyebrow;
    if (confirmEl) {
      confirmEl.textContent = label;
      confirmEl.className = 'btn btn-danger';
    }
    if (typeof actionDialog.showModal === 'function') actionDialog.showModal();
    else actionDialog.setAttribute('open', '');
  }

  function setUserState(row, state) {
    var banned = state === 'banned';
    row.dataset.userState = state;
    var status = row.querySelector('[data-user-status]');
    if (status) {
      status.textContent = banned ? '已封禁' : '正常';
      status.className = 'status ' + (banned ? 'is-bad' : 'is-ok');
    }
    var action = row.querySelector('[data-user-action]');
    if (action) {
      if (banned) {
        action.outerHTML = '<button class="btn btn-soft btn-sm" type="button" data-user-action data-admin-unban>解封</button>';
      } else {
        action.outerHTML = '<button class="btn btn-danger-soft btn-sm" type="button" data-user-action data-confirm-action="user-ban" data-target-id="' + (row.dataset.userId || '') + '" data-confirm-eyebrow="用户管理 / 封禁" data-confirm-title="封禁 ' + (row.querySelector('[data-user-nickname]') ? row.querySelector('[data-user-nickname]').textContent : '这位用户') + '？" data-confirm-sub="封禁后，该用户会立即下线，无法登录或继续互动。" data-confirm-label="确认封禁">封禁</button>';
      }
    }
  }

  function executePendingAction() {
    var kind = pending.kind;
    var id = pending.id;
    if (kind === 'user-ban') {
      var userRow = document.querySelector('[data-user-id="' + id + '"]');
      if (userRow) setUserState(userRow, 'banned');
      closeDialog(actionDialog);
      toast('已封禁该用户，账号将同步下线。');
    } else if (kind === 'post-takedown') {
      var postRow = document.querySelector('[data-post-id="' + id + '"]');
      if (postRow) {
        var postStatus = postRow.querySelector('[data-post-status]');
        if (postStatus) {
          postStatus.textContent = '已下架';
          postStatus.className = 'status is-neutral';
        }
        var postCell = postRow.querySelector('[data-post-actions]');
        if (postCell) postCell.innerHTML = '<span class="subtle">已下架</span>';
      }
      closeDialog(actionDialog);
      toast('动态已下架，App 端不再展示。');
    } else if (kind === 'team-dissolve') {
      var teamRow = document.querySelector('[data-team-id="' + id + '"]');
      if (teamRow) {
        var teamStatus = teamRow.querySelector('[data-team-status]');
        if (teamStatus) {
          teamStatus.textContent = '已解散';
          teamStatus.className = 'status is-neutral';
        }
        var teamCell = teamRow.querySelector('[data-team-actions]');
        if (teamCell) teamCell.innerHTML = '<span class="subtle">已解散</span>';
      }
      closeDialog(actionDialog);
      toast('队伍已解散，成员会收到通知。');
    } else if (kind === 'tag-delete') {
      var tagRow = document.querySelector('[data-tag-id="' + id + '"]');
      if (tagRow) tagRow.remove();
      var table = document.querySelector('[data-tag-table]');
      var left = table ? table.querySelectorAll('[data-tag-id]').length : 0;
      var empty = document.querySelector('[data-tag-empty]');
      if (empty) empty.hidden = left > 0;
      var tagCount = document.getElementById('tag-count');
      if (tagCount) tagCount.textContent = String(left) + ' 个自定义标签';
      document.querySelectorAll('[data-tag-total]').forEach(function (el) { el.textContent = String(left); });
      closeDialog(actionDialog);
      toast('标签已删除，App 端不会再出现这个标签。');
    }
    pending = null;
  }

  /* ---------- 用户解封（由委托处理）---------- */
  // data-admin-unban handled above

  /* ---------- 搜索过滤 ---------- */
  document.addEventListener('input', function (event) {
    var input = event.target;
    if (!(input instanceof HTMLElement)) return;
    if (!input.matches('[data-admin-search]')) return;
    var query = input.value.trim().toLowerCase();
    var rows = Array.prototype.slice.call(document.querySelectorAll('[data-search-row]'));
    var visible = 0;
    rows.forEach(function (row) {
      var match = !query || row.textContent.toLowerCase().indexOf(query) !== -1;
      row.classList.toggle('is-hidden', !match);
      if (match) visible += 1;
    });
    var empty = document.querySelector('[data-search-empty]');
    if (empty) empty.hidden = visible > 0;
    var count = document.querySelector('[data-search-count]');
    if (count) count.textContent = String(visible);
  });

  /* ---------- 初始状态 ---------- */
  document.addEventListener('DOMContentLoaded', function () {
    if (document.querySelector('[data-report-row]')) {
      var defaultFilter = document.querySelector('[data-report-filter].is-active');
      applyReportFilter(defaultFilter ? defaultFilter.getAttribute('data-report-filter') : 'pending');
    }
  });
})();
