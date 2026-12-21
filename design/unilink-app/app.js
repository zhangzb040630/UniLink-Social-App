/* UniLink · 日光会客厅
   主题切换、底部弹层与核心流程的原型交互。所有数据均为界面演示数据。 */
(function () {
  'use strict';

  var root = document.documentElement;
  var THEME_KEY = 'unilink-theme-mode';
  var params = new URLSearchParams(location.search);
  var overrideTheme = params.get('theme');
  var overrideActive = overrideTheme === 'light' || overrideTheme === 'dark';
  var mql = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
  var mode = 'light';
  var resolved = 'light';
  var toastTimer = 0;

  try {
    var saved = localStorage.getItem(THEME_KEY);
    if (saved === 'light' || saved === 'dark' || saved === 'system') mode = saved;
  } catch (e) { /* file:// 预览下可能没有 localStorage */ }

  function systemTheme() { return mql && mql.matches ? 'dark' : 'light'; }
  function resolveMode(value) { return value === 'system' ? systemTheme() : (value === 'dark' ? 'dark' : 'light'); }

  resolved = overrideActive ? overrideTheme : resolveMode(mode);
  root.dataset.theme = resolved;
  root.dataset.themeMode = mode;
  root.style.colorScheme = resolved;

  function saveMode(value) {
    mode = value;
    root.dataset.themeMode = mode;
    try { localStorage.setItem(THEME_KEY, mode); } catch (e) { /* 忽略 */ }
  }

  function cleanThemeParam() {
    try {
      var url = new URL(location.href);
      url.searchParams.delete('theme');
      history.replaceState(null, '', url.pathname.split('/').pop() + url.search + url.hash);
    } catch (e) { /* 忽略 */ }
  }

  function syncThemeControls() {
    document.querySelectorAll('[data-theme-toggle]').forEach(function (btn) {
      var toDark = resolved !== 'dark';
      btn.setAttribute('aria-label', toDark ? '切换为夜色模式' : '切换为日光模式');
      btn.setAttribute('title', toDark ? '切换到夜色模式' : '切换到日光模式');
    });
    document.querySelectorAll('[data-theme-choice]').forEach(function (btn) {
      var choice = btn.getAttribute('data-theme-choice');
      var active = choice === 'system'
        ? (mode === 'system' && !overrideActive)
        : (choice === resolved);
      btn.setAttribute('aria-pressed', active ? 'true' : 'false');
    });
  }

  function setTheme(nextResolved, nextMode) {
    if (nextMode) saveMode(nextMode);
    overrideActive = false;
    cleanThemeParam();
    resolved = nextResolved || resolveMode(mode);
    root.dataset.theme = resolved;
    root.style.colorScheme = resolved;
    syncThemeControls();
  }

  function toggleTheme() {
    var next = resolved === 'dark' ? 'light' : 'dark';
    setTheme(next, next);
  }

  syncThemeControls();

  if (typeof MutationObserver !== 'undefined') {
    new MutationObserver(function () {
      var theme = root.getAttribute('data-theme');
      if (theme !== 'dark' && theme !== 'light') return;
      resolved = theme;
      root.style.colorScheme = resolved;
      syncThemeControls();
    }).observe(root, { attributes: true, attributeFilter: ['data-theme'] });
  }

  if (mql) {
    var onSystemChange = function () {
      if (mode === 'system' && !overrideActive) {
        resolved = systemTheme();
        root.dataset.theme = resolved;
        root.style.colorScheme = resolved;
        syncThemeControls();
      }
    };
    if (mql.addEventListener) mql.addEventListener('change', onSystemChange);
    else if (mql.addListener) mql.addListener(onSystemChange);
  }

  window.addEventListener('storage', function (event) {
    if (event.key !== THEME_KEY || !event.newValue) return;
    var next = event.newValue;
    if (next !== 'light' && next !== 'dark' && next !== 'system') return;
    mode = next;
    overrideActive = false;
    resolved = resolveMode(mode);
    root.dataset.themeMode = mode;
    root.dataset.theme = resolved;
    root.style.colorScheme = resolved;
    syncThemeControls();
  });

  function toast(message) {
    var el = document.querySelector('.toast');
    if (!el) {
      el = document.createElement('div');
      el.className = 'toast';
      el.setAttribute('role', 'status');
      el.setAttribute('aria-live', 'polite');
      var app = document.querySelector('.app') || document.body;
      app.appendChild(el);
    }
    el.textContent = message;
    el.classList.add('is-show');
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(function () { el.classList.remove('is-show'); }, 2300);
  }

  function openSheet(id) {
    var el = typeof id === 'string' ? document.getElementById(id) : id;
    if (!el) return;
    document.querySelectorAll('.sheet-layer.is-open').forEach(function (other) {
      if (other !== el) closeSheet(other);
    });
    el.classList.add('is-open');
    el.setAttribute('aria-hidden', 'false');
  }

  function closeSheet(el) {
    if (!el) return;
    el.classList.remove('is-open');
    el.setAttribute('aria-hidden', 'true');
  }

  function closeAllSheets() {
    document.querySelectorAll('.sheet-layer.is-open').forEach(closeSheet);
  }

  function updateFriendButtons(name) {
    document.querySelectorAll('[data-friend-for]').forEach(function (btn) {
      if (btn.getAttribute('data-friend-for') !== name) return;
      btn.disabled = true;
      if (btn.classList.contains('icon-btn')) {
        btn.classList.add('is-sent');
        btn.setAttribute('aria-label', '已向' + name + '发送好友申请');
        btn.innerHTML = '<svg class="icon" width="23" height="23" aria-hidden="true"><use href="icons.svg#ic-tabler-check-outline"></use></svg>';
        return;
      }
      btn.classList.remove('btn-primary');
      btn.classList.add('btn-soft');
      btn.textContent = '申请中';
    });
  }

  function refreshUnreadBadge() {
    var total = 0;
    document.querySelectorAll('.chat-unread-badge').forEach(function (el) {
      if (!el.hidden) total += parseInt(el.textContent, 10) || 0;
    });
    document.querySelectorAll('.notice-list .unread-dot').forEach(function (dot) {
      if (!dot.hidden) total += 1;
    });
    document.querySelectorAll('.bottom-nav .bn-badge').forEach(function (badge) {
      badge.hidden = total <= 0;
      badge.textContent = String(total);
    });
  }

  function setTab(rootEl, target) {
    if (!rootEl) return;
    rootEl.querySelectorAll('[data-tab-btn]').forEach(function (btn) {
      var on = btn.getAttribute('data-tab-btn') === target;
      btn.setAttribute('aria-selected', on ? 'true' : 'false');
    });
    rootEl.querySelectorAll('[data-tab-panel]').forEach(function (panel) {
      panel.hidden = panel.getAttribute('data-tab-panel') !== target;
    });
  }

  document.addEventListener('click', function (event) {
    if (!(event.target instanceof Element)) return;
    var target = event.target;

    var themeToggle = target.closest('[data-theme-toggle]');
    if (themeToggle) {
      toggleTheme();
      return;
    }

    var passwordToggle = target.closest('[data-toggle-password]');
    if (passwordToggle) {
      var passwordInput = document.getElementById(passwordToggle.getAttribute('data-toggle-password'));
      if (passwordInput) {
        var reveal = passwordInput.type === 'password';
        passwordInput.type = reveal ? 'text' : 'password';
        passwordToggle.setAttribute('aria-label', reveal ? '隐藏密码' : '显示密码');
        passwordToggle.setAttribute('aria-pressed', reveal ? 'true' : 'false');
      }
      return;
    }

    var themeChoice = target.closest('[data-theme-choice]');
    if (themeChoice) {
      var choice = themeChoice.getAttribute('data-theme-choice');
      saveMode(choice);
      setTheme(choice === 'system' ? systemTheme() : choice, choice);
      toast(choice === 'system' ? '外观已设为跟随系统。' : (choice === 'dark' ? '夜色模式已打开，慢慢聊。' : '日光模式已打开。'));
      return;
    }

    var anchor = target.closest('a[href]');
    if (anchor) {
      var href = anchor.getAttribute('href');
      if (href && !event.defaultPrevented && !event.metaKey && !event.ctrlKey && !event.shiftKey && !event.altKey && anchor.target !== '_blank' && !/^(#|https?:|mailto:|javascript:)/i.test(href) && href.indexOf('.html') !== -1) {
        var url;
        try { url = new URL(href, location.href); } catch (e) { url = null; }
        if (url) {
          event.preventDefault();
          url.searchParams.set('theme', resolved);
          location.href = url.pathname.split('/').pop() + url.search + url.hash;
          return;
        }
      }
    }

    var closer = target.closest('[data-sheet-close]');
    if (closer) {
      closeSheet(closer.closest('.sheet-layer'));
      return;
    }

    var sheetOpener = target.closest('[data-open-sheet]');
    if (sheetOpener) {
      openSheet(sheetOpener.getAttribute('data-open-sheet'));
      return;
    }

    var tabBtn = target.closest('[data-tab-btn]');
    if (tabBtn) {
      setTab(tabBtn.closest('[data-tab-root]'), tabBtn.getAttribute('data-tab-btn'));
      return;
    }

    var friendOpen = target.closest('[data-open-friend]');
    if (friendOpen) {
      var friendName = friendOpen.getAttribute('data-name') || 'TA';
      var friendField = document.getElementById('friend-name');
      if (friendField) friendField.textContent = friendName;
      var friendInput = document.querySelector('#friend-form textarea');
      if (friendInput) friendInput.value = '';
      var friendSheet = document.getElementById('friend-sheet');
      if (friendSheet) friendSheet.dataset.targetName = friendName;
      openSheet('friend-sheet');
      return;
    }

    var joinOpen = target.closest('[data-open-join]');
    if (joinOpen) {
      openSheet('join-sheet');
      return;
    }

    var confirmJoin = target.closest('[data-confirm-join]');
    if (confirmJoin) {
      closeAllSheets();
      document.querySelectorAll('[data-joined-before]').forEach(function (el) { el.hidden = true; });
      document.querySelectorAll('[data-joined-after]').forEach(function (el) { el.hidden = false; });
      document.querySelectorAll('[data-member-count]').forEach(function (el) {
        var count = parseInt(el.getAttribute('data-member-count'), 10);
        el.setAttribute('data-member-count', String(count + 1));
        el.textContent = String(count + 1);
      });
      toast('已加入队伍，今晚见。');
      return;
    }

    var likeBtn = target.closest('[data-toggle-like], [data-toggle-save]');
    if (likeBtn) {
      var on = !likeBtn.classList.contains('is-on');
      likeBtn.classList.toggle('is-on', on);
      likeBtn.setAttribute('aria-pressed', on ? 'true' : 'false');
      var countEl = likeBtn.querySelector('[data-count]');
      if (countEl) {
        var base = parseInt(countEl.getAttribute('data-count-base') || countEl.textContent, 10);
        if (isNaN(base)) base = 0;
        var diff = on ? 1 : 0;
        countEl.textContent = String(base + diff);
      }
      return;
    }

    var filterTag = target.closest('[data-filter-tag]');
    if (filterTag) {
      filterTag.classList.toggle('is-selected');
      filterTag.setAttribute('aria-pressed', filterTag.classList.contains('is-selected') ? 'true' : 'false');
      var countLabel = document.querySelector('[data-filter-count]');
      if (countLabel) {
        var n = document.querySelectorAll('[data-filter-tag].is-selected').length;
        countLabel.textContent = n ? '已选 ' + n + ' 项' : '不限';
      }
      return;
    }

    var filterReset = target.closest('[data-filter-reset]');
    if (filterReset) {
      document.querySelectorAll('[data-filter-tag].is-selected').forEach(function (btn) {
        btn.classList.remove('is-selected');
        btn.setAttribute('aria-pressed', 'false');
      });
      var countReset = document.querySelector('[data-filter-count]');
      if (countReset) countReset.textContent = '不限';
      toast('筛选条件已清空。');
      return;
    }

    var filterConfirm = target.closest('[data-filter-confirm]');
    if (filterConfirm) {
      closeSheet(filterConfirm.closest('.sheet-layer'));
      toast('已按新的筛选条件整理广场。');
      return;
    }

    var tagBtn = target.closest('[data-onboard-tag]');
    if (tagBtn) {
      if (tagBtn.classList.contains('is-selected')) {
        tagBtn.classList.remove('is-selected');
        tagBtn.setAttribute('aria-pressed', 'false');
      } else {
        var selectedNow = document.querySelectorAll('[data-onboard-tag].is-selected').length;
        if (selectedNow >= 5) {
          toast('最多先选 5 个标签，留点空间慢慢认识。');
          return;
        }
        tagBtn.classList.add('is-selected');
        tagBtn.setAttribute('aria-pressed', 'true');
      }
      var total = document.querySelectorAll('[data-onboard-tag].is-selected').length;
      var labels = document.querySelectorAll('[data-tag-count]');
      if (labels.length) labels[labels.length - 1].textContent = String(total);
      var nextBtn = document.querySelector('[data-onboarding-next]');
      if (nextBtn) nextBtn.disabled = total < 3;
      return;
    }

    var onboardNext = target.closest('[data-onboarding-next]');
    if (onboardNext) {
      var statusInput = document.querySelector('[data-status-input]');
      if (!statusInput || !statusInput.value.trim()) {
        toast('写一句此刻的状态，更容易被同频的人看见。');
        if (statusInput) statusInput.focus();
        return;
      }
      toast('欢迎来到日光会客厅。');
      window.setTimeout(function () { location.href = 'plaza.html'; }, 450);
      return;
    }

    var addPhoto = target.closest('[data-add-photo]');
    if (addPhoto) {
      var photoWrap = document.querySelector('[data-photo-grid]');
      if (photoWrap) {
        var count = photoWrap.querySelectorAll('.photo-tile:not(.add-tile)').length;
        if (count >= 9) {
          toast('最多放 9 张照片，留一点给文字吧。');
          return;
        }
        var tile = document.createElement('div');
        tile.className = 'photo-tile';
        var artMood = ['sunset', 'green', 'lake', 'cream', 'photo', 'night'][count % 6];
        tile.innerHTML = '<button type="button" class="photo-remove" aria-label="移除这张图片" data-remove-photo><svg class="icon" width="16" height="16" aria-hidden="true"><use href="icons.svg#ic-tabler-x-outline"></use></svg></button><div class="art ' + artMood + '"></div>';
        var addTile = addPhoto.closest('.photo-tile');
        photoWrap.insertBefore(tile, addTile);
        var photoCount = document.querySelector('[data-photo-count]');
        if (photoCount) photoCount.textContent = String(count + 1);
      }
      return;
    }

    var removePhoto = target.closest('[data-remove-photo]');
    if (removePhoto) {
      var tile2 = removePhoto.closest('.photo-tile');
      if (tile2) tile2.remove();
      var photoCount2 = document.querySelector('[data-photo-count]');
      if (photoCount2) photoCount2.textContent = String(document.querySelectorAll('[data-photo-grid] .photo-tile:not(.add-tile)').length);
      return;
    }

    var visibility = target.closest('[data-visibility]');
    if (visibility) {
      var group = visibility.closest('[data-visibility-group]') || document;
      group.querySelectorAll('[data-visibility]').forEach(function (btn) {
        var on = btn === visibility;
        btn.classList.toggle('is-active', on);
        btn.setAttribute('aria-pressed', on ? 'true' : 'false');
      });
      return;
    }

    var suggestion = target.closest('[data-search-suggestion]');
    if (suggestion) {
      var searchInput = document.querySelector('[data-search-input]');
      if (searchInput) {
        searchInput.value = suggestion.getAttribute('data-search-suggestion');
        searchInput.dispatchEvent(new Event('input', { bubbles: true }));
        searchInput.focus();
      }
      return;
    }

    var switchBtn = target.closest('[data-switch]');
    if (switchBtn) {
      var checked = switchBtn.getAttribute('aria-checked') !== 'true';
      switchBtn.setAttribute('aria-checked', checked ? 'true' : 'false');
      var expiryFields = document.querySelector('[data-expiry-fields]');
      if (expiryFields) expiryFields.hidden = !checked;
      return;
    }

    var markRead = target.closest('[data-mark-all-read]');
    if (markRead) {
      document.querySelectorAll('.notice-list .unread-dot').forEach(function (dot) { dot.hidden = true; });
      document.querySelectorAll('.notice-tab-dot').forEach(function (dot) { dot.hidden = true; });
      document.querySelectorAll('.notice-list .unread-row').forEach(function (row) { row.classList.remove('unread-row'); });
      markRead.disabled = true;
      markRead.classList.add('is-done');
      refreshUnreadBadge();
      toast('通知都看完啦。');
      return;
    }

    var removeFromList = target.closest('[data-remove-from-list]');
    if (removeFromList) {
      var item = removeFromList.closest('[data-collection-item]');
      var panel = removeFromList.closest('[data-tab-panel]');
      if (item) item.remove();
      if (panel) {
        var empty = panel.querySelector('[data-collection-empty]');
        if (empty) empty.hidden = panel.querySelectorAll('[data-collection-item]').length > 0;
      }
      toast(removeFromList.getAttribute('data-remove-from-list') || '已从列表移除。');
      return;
    }

    var requestAction = target.closest('[data-request-action]');
    if (requestAction) {
      var requestCard = requestAction.closest('[data-request-card]');
      var requestName = requestAction.getAttribute('data-name') || 'TA';
      var action = requestAction.getAttribute('data-request-action');
      var actions = requestCard ? requestCard.querySelector('.request-actions') : null;
      if (actions) {
        var resultText = action === 'accept' ? '已同意，可以开始聊天了' : (action === 'decline' ? '已婉拒' : '已撤回');
        actions.innerHTML = '<span class="request-result' + (action === 'accept' ? '' : ' muted') + '">' + resultText + '</span>';
      }
      var requestStatus = requestCard ? requestCard.querySelector('.request-status') : null;
      if (requestStatus) {
        requestStatus.textContent = action === 'accept' ? '已同意' : (action === 'decline' ? '已婉拒' : '已撤回');
        requestStatus.classList.toggle('accepted', action === 'accept');
        requestStatus.classList.toggle('declined', action !== 'accept');
      }
      if (action === 'accept' || action === 'decline') {
        var requestCount = document.querySelector('[data-request-count]');
        if (requestCount) requestCount.textContent = String(Math.max(0, (parseInt(requestCount.textContent, 10) || 0) - 1));
      }
      toast(action === 'accept' ? '已同意' + requestName + '的好友申请。' : (action === 'decline' ? '已婉拒这次申请。' : '申请已撤回。'));
      return;
    }

    var unblockOpen = target.closest('[data-unblock]');
    if (unblockOpen) {
      var unblockName = unblockOpen.getAttribute('data-name') || 'TA';
      var unblockSheet = document.getElementById('unblock-sheet');
      var unblockLabel = document.getElementById('unblock-name');
      if (unblockLabel) unblockLabel.textContent = unblockName;
      if (unblockSheet) unblockSheet.dataset.user = unblockName;
      openSheet('unblock-sheet');
      return;
    }

    var unblockConfirm = target.closest('[data-confirm-unblock]');
    if (unblockConfirm) {
      var sheet = unblockConfirm.closest('.sheet-layer');
      var blockedName = sheet ? sheet.dataset.user : '';
      document.querySelectorAll('.blacklist-item').forEach(function (row) {
        if (row.getAttribute('data-user') === blockedName) row.remove();
      });
      closeAllSheets();
      var blockedLeft = document.querySelectorAll('.blacklist-item').length;
      var blockedCount = document.querySelector('[data-blocked-count]');
      if (blockedCount) blockedCount.textContent = String(blockedLeft);
      var blockedList = document.querySelector('[data-blacklist-list]');
      if (blockedList) blockedList.hidden = blockedLeft === 0;
      var blockedEmpty = document.querySelector('[data-blacklist-empty]');
      if (blockedEmpty) blockedEmpty.hidden = blockedLeft > 0;
      toast('已解除对' + blockedName + '的拉黑。');
      return;
    }

    var approvalAction = target.closest('[data-approval-action]');
    if (approvalAction) {
      var approvalCard = approvalAction.closest('[data-approval-card]');
      var approvalName = approvalAction.getAttribute('data-name') || 'TA';
      var approvalPanel = approvalCard ? approvalCard.closest('.approval-panel') : null;
      if (approvalCard) approvalCard.remove();
      var approvalEmpty = approvalPanel ? approvalPanel.querySelector('[data-approval-empty]') : null;
      if (approvalEmpty) approvalEmpty.hidden = false;
      toast(approvalAction.getAttribute('data-approval-action') === 'accept' ? approvalName + ' 已加入队伍。' : '已婉拒这次申请。');
      return;
    }

    var logout = target.closest('[data-logout]');
    if (logout) {
      openSheet('logout-sheet');
      return;
    }

    var logoutConfirm = target.closest('[data-logout-confirm]');
    if (logoutConfirm) {
      closeAllSheets();
      location.href = 'login.html';
      return;
    }

    var moreOpen = target.closest('[data-open-more]');
    if (moreOpen) {
      openSheet('more-sheet');
      return;
    }

    var pickConfirm = target.closest('[data-pick-confirm]');
    if (pickConfirm) {
      var picked = document.querySelectorAll('[data-pick-friend]:checked').length;
      if (!picked) {
        toast('先选一位好友吧。');
        return;
      }
      toast('已选 ' + picked + ' 位好友，可以继续发动态了。');
      window.setTimeout(function () { location.href = 'publish.html'; }, 500);
      return;
    }

    var viewerThumb = target.closest('[data-viewer-thumb]');
    if (viewerThumb) {
      var thumbs = Array.prototype.slice.call(document.querySelectorAll('[data-viewer-thumb]'));
      thumbs.forEach(function (btn) { btn.classList.toggle('is-active', btn === viewerThumb); });
      var mood = viewerThumb.getAttribute('data-viewer-thumb');
      var moodLabel = viewerThumb.getAttribute('data-label') || '';
      var viewerArt = document.querySelector('[data-viewer-art]');
      if (viewerArt) {
        viewerArt.className = 'art viewer-art ' + mood;
        viewerArt.setAttribute('aria-label', moodLabel);
      }
      var viewerCount = document.querySelector('[data-viewer-count]');
      if (viewerCount) viewerCount.textContent = (thumbs.indexOf(viewerThumb) + 1) + ' / ' + thumbs.length;
      var viewerCaption = document.querySelector('[data-viewer-caption]');
      if (viewerCaption) viewerCaption.textContent = '2 小时前 · ' + moodLabel;
      return;
    }

    var demo = target.closest('[data-demo]');
    if (demo) {
      event.preventDefault();
      toast(demo.getAttribute('data-demo') || '这个入口在完整版本里展开。');
      return;
    }
  });

  document.addEventListener('submit', function (event) {
    var form = event.target;
    if (!(form instanceof HTMLFormElement)) return;

    if (form.id === 'friend-form') {
      event.preventDefault();
      var sheet = form.closest('.sheet-layer');
      var name = sheet ? (sheet.dataset.targetName || 'TA') : 'TA';
      closeSheet(sheet);
      updateFriendButtons(name);
      toast('好友申请已发给' + name + '，等 TA 回应。');
      return;
    }

    if (form.id === 'filter-form') {
      event.preventDefault();
      closeSheet(form.closest('.sheet-layer'));
      toast('已按新的筛选条件整理广场。');
      return;
    }

    if (form.hasAttribute('data-chat-form')) {
      event.preventDefault();
      var input = form.querySelector('[data-chat-input]');
      var list = document.querySelector('[data-chat-messages]');
      if (!input || !list) return;
      var text = input.value.trim();
      if (!text) return;
      var limit = form.hasAttribute('data-limited') ? parseInt(form.getAttribute('data-remaining') || '0', 10) : null;
      if (limit !== null && limit <= 0) return;
      var row = document.createElement('div');
      row.className = 'msg-row me';
      var stack = document.createElement('div');
      stack.className = 'msg-stack';
      var bubble = document.createElement('div');
      bubble.className = 'bubble me';
      bubble.textContent = text;
      stack.appendChild(bubble);
      row.appendChild(stack);
      list.appendChild(row);
      input.value = '';
      if (limit !== null) {
        limit -= 1;
        form.setAttribute('data-remaining', String(limit));
        var quotaText = document.querySelector('[data-quota-text]');
        if (quotaText) {
          quotaText.textContent = limit > 0
            ? '你还能发 ' + limit + ' 条，每条不超过 30 字'
            : '额度用完了。加个好友，继续慢慢聊。';
        }
        var banner = document.querySelector('[data-quota-banner]');
        if (banner) banner.classList.toggle('is-exhausted', limit <= 0);
        if (limit <= 0) {
          input.disabled = true;
          var sendBtn = form.querySelector('button[type="submit"]');
          if (sendBtn) sendBtn.disabled = true;
          input.placeholder = '先加个好友，再继续聊';
          toast('陌生人的 3 条消息已经用完啦，加个好友继续聊。');
        }
      }
      list.scrollTop = list.scrollHeight;
      return;
    }

    if (form.hasAttribute('data-comment-form')) {
      event.preventDefault();
      var commentInput = form.querySelector('input, textarea');
      if (!commentInput) return;
      var commentText = commentInput.value.trim();
      if (!commentText) return;
      var commentList = document.querySelector('[data-comment-list]');
      if (commentList) {
        var item = document.createElement('div');
        item.className = 'comment';
        item.innerHTML = '<span class="avatar xs sage" aria-hidden="true">野</span><div class="comment-body"><div class="comment-meta"><strong>林野</strong><span>刚刚</span></div><p></p></div>';
        item.querySelector('p').textContent = commentText;
        commentList.appendChild(item);
        document.querySelectorAll('[data-comment-count]').forEach(function (commentCount) {
          commentCount.textContent = String((parseInt(commentCount.textContent, 10) || 0) + 1);
        });
        commentInput.value = '';
        commentList.scrollTop = commentList.scrollHeight;
      }
      return;
    }

    if (form.hasAttribute('data-publish-form')) {
      event.preventDefault();
      var body = form.querySelector('textarea');
      var hasPhotos = document.querySelectorAll('[data-photo-grid] .photo-tile:not(.add-tile)').length > 0;
      if ((!body || !body.value.trim()) && !hasPhotos) {
        toast('写点什么，或者放一张图，再发布吧。');
        if (body) body.focus();
        return;
      }
      toast('已发布，正在回到广场…');
      window.setTimeout(function () { location.href = 'plaza.html'; }, 700);
      return;
    }

    if (form.hasAttribute('data-login-form')) {
      event.preventDefault();
      var user = form.querySelector('input[name="username"]');
      var pass = form.querySelector('input[name="password"]');
      if (!user || !pass || !user.value.trim() || !pass.value.trim()) {
        toast('先填一下用户名和密码。');
        if (user && !user.value.trim()) user.focus();
        else if (pass) pass.focus();
        return;
      }
      toast('欢迎回来，林野。');
      window.setTimeout(function () { location.href = 'plaza.html'; }, 450);
      return;
    }

    if (form.hasAttribute('data-create-team-form')) {
      event.preventDefault();
      var teamTitle = form.querySelector('input[name="team-title"]');
      if (!teamTitle || !teamTitle.value.trim()) {
        toast('先给这个小局起个名字吧。');
        if (teamTitle) teamTitle.focus();
        return;
      }
      toast('小局已发起，就等大家举手了。');
      window.setTimeout(function () { location.href = 'teams.html'; }, 700);
      return;
    }

    if (form.hasAttribute('data-register-form')) {
      event.preventDefault();
      var regUsername = form.querySelector('#reg-username');
      var regPassword = form.querySelector('#reg-password');
      var regConfirm = form.querySelector('#reg-confirm');
      var regPhone = form.querySelector('#reg-phone');
      var regEmail = form.querySelector('#reg-email');
      if (!regUsername || !/^[A-Za-z0-9_]{3,20}$/.test(regUsername.value.trim())) {
        toast('用户名试试 3–20 位字母、数字或下划线。');
        if (regUsername) regUsername.focus();
        return;
      }
      if (!regPassword || regPassword.value.length < 8) {
        toast('密码至少需要 8 位。');
        if (regPassword) regPassword.focus();
        return;
      }
      if (!regConfirm || regConfirm.value !== regPassword.value) {
        toast('两次输入的密码不一样，再检查一下。');
        if (regConfirm) regConfirm.focus();
        return;
      }
      if (!regPhone || !/^1\d{10}$/.test(regPhone.value.trim())) {
        toast('手机号看起来少了几位，再检查一下。');
        if (regPhone) regPhone.focus();
        return;
      }
      if (regEmail && regEmail.value.trim() && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(regEmail.value.trim())) {
        toast('邮箱格式好像不太对。');
        regEmail.focus();
        return;
      }
      toast('账号创建好了，先选几个标签吧。');
      window.setTimeout(function () { location.href = 'onboarding-flow.html'; }, 650);
      return;
    }

    if (form.hasAttribute('data-join-answer-form')) {
      event.preventDefault();
      var answerText = form.querySelector('textarea');
      if (!answerText || !answerText.value.trim()) {
        toast('写一句回答，队长才能认识你。');
        if (answerText) answerText.focus();
        return;
      }
      toast('申请已提交，等队长回应。');
      window.setTimeout(function () { location.href = 'teams.html'; }, 650);
      return;
    }

    if (form.hasAttribute('data-join-password-form')) {
      event.preventDefault();
      var joinPassword = form.querySelector('#join-team-password');
      if (!joinPassword || !joinPassword.value.trim()) {
        toast('先输入队伍密码。');
        if (joinPassword) joinPassword.focus();
        return;
      }
      if (joinPassword.value.length < 6) {
        toast('队伍密码一般是 6–20 位。');
        joinPassword.focus();
        return;
      }
      toast('密码正确，已加入周日一起逛运河。');
      window.setTimeout(function () { location.href = 'teams.html'; }, 700);
      return;
    }

    if (form.hasAttribute('data-edit-team-form')) {
      event.preventDefault();
      var editTeamTitle = form.querySelector('input[name="team-title"]');
      if (!editTeamTitle || !editTeamTitle.value.trim()) {
        toast('队伍名称不能空着。');
        if (editTeamTitle) editTeamTitle.focus();
        return;
      }
      toast('队伍信息已更新，成员会收到提醒。');
      window.setTimeout(function () { location.href = 'my-teams.html'; }, 700);
      return;
    }

    if (form.id === 'edit-profile-form') {
      event.preventDefault();
      var nickname = form.querySelector('#edit-nickname');
      if (!nickname || !nickname.value.trim()) {
        toast('昵称不能空着。');
        if (nickname) nickname.focus();
        return;
      }
      toast('资料已保存，回会客厅看看。');
      window.setTimeout(function () { location.href = 'me.html'; }, 650);
      return;
    }

    if (form.hasAttribute('data-password-form')) {
      event.preventDefault();
      var oldPassword = form.querySelector('#old-password');
      var newPassword = form.querySelector('#new-password');
      var confirmPassword = form.querySelector('#confirm-password');
      if (!oldPassword || !oldPassword.value.trim()) {
        toast('先填一下当前密码。');
        if (oldPassword) oldPassword.focus();
        return;
      }
      if (!newPassword || newPassword.value.length < 8) {
        toast('新密码至少需要 8 位。');
        if (newPassword) newPassword.focus();
        return;
      }
      if (!confirmPassword || confirmPassword.value !== newPassword.value) {
        toast('两次输入的新密码不一样，再检查一下。');
        if (confirmPassword) confirmPassword.focus();
        return;
      }
      toast('新密码已保存，下次登录请使用它。');
      window.setTimeout(function () { location.href = 'settings.html'; }, 750);
      return;
    }

    if (form.hasAttribute('data-report-form')) {
      event.preventDefault();
      var reportReason = form.querySelector('input[name="report-reason"]:checked');
      if (!reportReason) {
        toast('先选一个举报原因吧。');
        return;
      }
      toast('举报已提交，我们会尽快核实。');
      window.setTimeout(function () { location.href = 'profile.html'; }, 800);
    }
  });

  document.addEventListener('input', function (event) {
    var input = event.target;
    if (!(input instanceof HTMLElement)) return;
    if (input.matches('[data-chat-input]')) {
      var form = input.closest('[data-chat-form]');
      if (!form) return;
      var sendBtn = form.querySelector('button[type="submit"]');
      if (sendBtn) sendBtn.disabled = !input.value.trim() || (form.hasAttribute('data-limited') && parseInt(form.getAttribute('data-remaining') || '0', 10) <= 0);
    }
    if (input.matches('[data-compose-text]')) {
      var charCount = document.querySelector('[data-char-count]');
      if (charCount) charCount.textContent = String(input.value.length);
    }
    if (input.matches('[data-search-input]')) {
      var query = input.value.trim().toLowerCase();
      document.querySelectorAll('[data-tab-panel]').forEach(function (panel) {
        var visibleCount = 0;
        panel.querySelectorAll('.search-result').forEach(function (item) {
          var match = !query || item.textContent.toLowerCase().indexOf(query) !== -1;
          item.hidden = !match;
          if (match) visibleCount += 1;
        });
        var empty = panel.querySelector('.search-empty');
        if (empty) empty.hidden = visibleCount > 0 || !query;
      });
    }
    if (input.matches('[data-friend-search]')) {
      var friendQuery = input.value.trim().toLowerCase();
      var friendRows = document.querySelectorAll('.friend-row');
      var visibleFriends = 0;
      friendRows.forEach(function (row) {
        var match = !friendQuery || row.textContent.toLowerCase().indexOf(friendQuery) !== -1;
        row.classList.toggle('is-hidden', !match);
        if (match) visibleFriends += 1;
      });
      var friendsEmpty = document.querySelector('[data-friends-empty]');
      if (friendsEmpty) friendsEmpty.hidden = visibleFriends > 0 || !friendQuery;
    }
  });

  document.addEventListener('change', function (event) {
    var input = event.target;
    if (!(input instanceof HTMLElement)) return;
    if (input.matches('[data-pick-friend]')) {
      var pickedCount = document.querySelectorAll('[data-pick-friend]:checked').length;
      document.querySelectorAll('[data-picked-count]').forEach(function (el) { el.textContent = String(pickedCount); });
      var pickConfirm = document.querySelector('[data-pick-confirm]');
      if (pickConfirm) pickConfirm.disabled = pickedCount === 0;
    }
  });

  document.addEventListener('keydown', function (event) {
    if (event.key === 'Escape') closeAllSheets();
  });

  document.addEventListener('DOMContentLoaded', function () {
    syncThemeControls();
    refreshUnreadBadge();

    document.querySelectorAll('[data-tab-root]').forEach(function (tabRoot) {
      var current = tabRoot.querySelector('[data-tab-btn][aria-selected="true"]') || tabRoot.querySelector('[data-tab-btn]');
      if (current) setTab(tabRoot, current.getAttribute('data-tab-btn'));
    });

    var requestedTab = new URLSearchParams(location.search).get('tab');
    if (requestedTab) {
      var tabRootWithParam = document.querySelector('[data-tab-root]');
      if (tabRootWithParam && tabRootWithParam.querySelector('[data-tab-btn="' + requestedTab + '"]')) {
        setTab(tabRootWithParam, requestedTab);
      }
    }

    var onboardNext = document.querySelector('[data-onboarding-next]');
    if (onboardNext) onboardNext.disabled = document.querySelectorAll('[data-onboard-tag].is-selected').length < 3;

    document.querySelectorAll('[data-chat-form]').forEach(function (form) {
      var sendBtn = form.querySelector('button[type="submit"]');
      var input = form.querySelector('[data-chat-input]');
      if (sendBtn && input) sendBtn.disabled = !input.value.trim();
    });
  });

  // 供个别页面在提交后直接调用（并方便调试）
  window.UniLink = { toast: toast, openSheet: openSheet, closeSheet: closeSheet };
})();
