// The maps rebuild their SVG and dialogs after navigation. Keep internal IDs,
// event handlers and the original model intact, and translate only display text.
(() => {
  const messages = new Map(Object.entries(JSON.parse(document.getElementById('zh-TW').textContent)));
  const attributes = ['title', 'aria-label', 'alt', 'placeholder', 'data-tip', 'data-detail', 'data-tooltip'];
  const selector = attributes.map(a => '[' + a + ']').join(',');
  const normalize = value => value.trim().replace(/\s+/g, ' ');
  function translate(value) {
    const key = normalize(value);
    if (!key || !/[a-z]/i.test(key)) return value;
    const detail = key.match(/^(Public skill|External skill|Board lane|Process step|Script|Hook) · (.+)$/);
    if (detail) return (messages.get(detail[1]) || detail[1]) + ' · ' + (messages.get(detail[2]) || detail[2]);
    const result = messages.get(key) ?? key
      .replace(/^(\d+) nodes · here$/, '$1 個節點 · 目前位置')
      .replace(/^Nothing called “(.*)”$/, '找不到「$1」')
      .replace(/^Showing (.+) skills · (\d+) greyed out ·$/, '顯示 $1 技能 · 已淡化 $2 個 ·')
      .replace(/^Show (\d+) more rows$/, '再顯示 $1 列')
      .replace(/^Show all (\d+)$/, '顯示全部 $1 項')
      .replace(/^(\d+) nodes?$/, '$1 個節點')
      .replace(/^Open (.+\.(?:md|js|sh|py|json).*)$/, '開啟 $1');
    return key === result ? value : value.replace(value.trim(), () => result);
  }
  function translateText(node) {
    const element = node.parentElement;
    if (!element || element.closest('script, style, pre, code, #m-res .fr b:has(mark), kbd, samp, textarea, [contenteditable]')) return;
    const id = element.closest('[data-id]')?.dataset.id;
    if (id && id === node.data.trim()) return;
    const text = translate(node.data);
    if (text !== node.data) node.data = text;
  }
  function translateAttributes(element) {
    for (const name of attributes) {
      const original = element.getAttribute(name);
      if (!original) continue;
      const result = translate(original);
      if (result !== original) element.setAttribute(name, result);
    }
  }
  function visit(root) {
    if (root.nodeType === Node.TEXT_NODE) return translateText(root);
    if (root.nodeType !== Node.ELEMENT_NODE) return;
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    while (walker.nextNode()) translateText(walker.currentNode);
    translateAttributes(root);
    root.querySelectorAll(selector).forEach(translateAttributes);
  }
  const observer = new MutationObserver(records => {
    for (const record of records) {
      if (!record.target.isConnected) continue;
      if (record.type === 'attributes') translateAttributes(record.target);
      else if (record.type === 'characterData') translateText(record.target);
      else record.addedNodes.forEach(visit);
    }
  });
  visit(document.documentElement);
  observer.observe(document.documentElement, {
    subtree: true, childList: true, characterData: true, attributeFilter: attributes
  });
  const search = window.SMDATA?.search;
  if (search) {
    for (const node of document.querySelectorAll('#hero svg [data-id]')) {
      const id = node.dataset.id;
      if (search[id]) search[id] += ' ' + node.textContent;
    }
  }
})();
