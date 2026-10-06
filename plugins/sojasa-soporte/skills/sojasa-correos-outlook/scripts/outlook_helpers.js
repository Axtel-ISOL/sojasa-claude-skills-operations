// Helpers para crear borradores en Outlook web (outlook.office.com / outlook.cloud.microsoft)
// desde la plantilla "Plantilla SOJASA". Probados el 06/10/2026 (24 borradores).
//
// Cómo se usan (desde la herramienta de JavaScript del navegador, en la pestaña de Outlook):
//   1. Pegar ESTE archivo completo una vez. Se pierden si la página se recarga.
//   2. Por cada lote (máx. 4 correos por llamada; la herramienta corta a los ~45 s):
//        window.__Q = [{subject, html}, ...];   // contenido de lote_NN.js
//        await __runQ()
//   3. Al final: await __sleep(25000) para que se autoguarde el último y luego
//        await __listDrafts()  para verificar la carpeta Borradores.
//
// NUNCA se hace clic en "Send"/"Enviar". Estos helpers solo abren la plantilla,
// escriben el asunto y pegan el cuerpo; Outlook guarda el borrador solo.

window.__sleep = ms => new Promise(r => setTimeout(r, ms));

// Texto "Draft saved at 2:29 AM" del compose abierto (resolución de minutos: sirve de pista, no de prueba).
window.__savedText = () => ([...document.querySelectorAll('div,span')]
  .filter(e => e.children.length === 0 && /Draft saved|Borrador guardado/i.test(e.textContent))
  .map(e => e.textContent.trim())[0] || null);

// Compara (sin espacios) el texto del cuerpo antes de la firma contra el HTML esperado.
window.__checkBody = (html) => {
  const body = document.querySelector('[aria-label="Message body"][contenteditable=true]');
  const tmp = document.createElement('div'); tmp.innerHTML = html;
  const norm = x => x.replace(/\s+/g, '');
  const t = body.innerText; const got = t.slice(0, t.indexOf('Martin De La Torre'));
  return norm(got) === norm(tmp.textContent);
};

// Llena el compose abierto (recién creado desde la plantilla, o un borrador vacío "(No subject)").
// Se niega a escribir si hay más de un compose, si el asunto ya tiene texto o si el cuerpo no es la plantilla vacía.
window.__fillDraft = async (DATA) => {
  const subs = document.querySelectorAll('input[aria-label="Subject"]');
  const bodies = document.querySelectorAll('[aria-label="Message body"][contenteditable=true]');
  if (subs.length !== 1 || bodies.length !== 1) throw new Error(`composes abiertos: asunto ${subs.length}, cuerpo ${bodies.length}`);
  const s = subs[0], body = bodies[0];
  if (s.value) throw new Error('el asunto ya tiene texto: ' + s.value);
  if (body.innerText.trim().indexOf('Martin De La Torre') !== 0) throw new Error('el cuerpo no es la plantilla vacía');

  // Asunto: setter nativo + eventos para que React lo registre
  s.focus();
  Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(s, DATA.subject);
  s.dispatchEvent(new Event('input', { bubbles: true }));
  s.dispatchEvent(new Event('change', { bubbles: true }));
  await __sleep(500);

  // Cuerpo: pegado sintético en la primera línea vacía (arriba de la firma)
  const html = DATA.html.replace(/(<div><br><\/div>)+$/, '');
  const first = body.firstElementChild;
  body.focus();
  let sel = window.getSelection(), rg = document.createRange();
  rg.setStart(first, 0); rg.collapse(true); sel.removeAllRanges(); sel.addRange(rg);
  const tmp = document.createElement('div'); tmp.innerHTML = html;
  const dt = new DataTransfer();
  dt.setData('text/html', html); dt.setData('text/plain', tmp.textContent);
  body.dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true }));
  await __sleep(1500);

  // Quitar la línea vacía original que queda entre "Saludos cordiales," y la firma
  const sig = body.querySelector('#Signature'); const C = sig && sig.previousElementSibling;
  if (C && C.textContent.trim() === '' && C.previousElementSibling && /Saludos cordiales/.test(C.previousElementSibling.textContent)) {
    body.focus(); sel = window.getSelection(); rg = document.createRange();
    rg.setStart(C, 0); rg.collapse(true); sel.removeAllRanges(); sel.addRange(rg);
    document.execCommand('delete');
    await __sleep(400);
  }
  return {
    subject: s.value, subjectOk: s.value === DATA.subject, bodyOk: __checkBody(DATA.html),
    beforeSig: body.querySelector('#Signature').previousElementSibling.textContent,
    lis: body.querySelectorAll('li').length, tables: body.querySelectorAll('table').length,
  };
};

// Clic "real" (pointer + mouse events) para menús de Fluent UI que ignoran element.click().
window.__realClick = (el) => {
  const r = el.getBoundingClientRect();
  const o = { bubbles: true, cancelable: true, composed: true, clientX: r.x + r.width / 2, clientY: r.y + r.height / 2, button: 0, pointerId: 1, pointerType: 'mouse', isPrimary: true };
  el.dispatchEvent(new PointerEvent('pointerdown', o)); el.dispatchEvent(new MouseEvent('mousedown', o));
  el.dispatchEvent(new PointerEvent('pointerup', o)); el.dispatchEvent(new MouseEvent('mouseup', o));
  el.dispatchEvent(new MouseEvent('click', o));
};

// Home → ▾ junto a "New mail" → "Mail from template" → "Plantilla SOJASA".
// Regresa 'ok' cuando ya hay un compose nuevo con asunto vacío y el cuerpo es solo la firma.
// Al abrir uno nuevo, Outlook guarda y minimiza el anterior (pestaña abajo).
window.__openTemplate = async () => {
  const find = (sel, re) => [...document.querySelectorAll(sel)].find(e => re.test((e.getAttribute('aria-label') || e.textContent || '').trim()));
  const waitFor = async (fn, ms = 6000) => { for (let t = 0; t < ms; t += 300) { const v = fn(); if (v) return v; await __sleep(300); } return null; };
  // aria-label real: " Expand to see more New options" (con espacio inicial; por eso el trim)
  const getEx = () => find('button', /^Expand to see more New options$/);
  let ex = getEx();
  if (!ex) {
    // La pestaña Home es un <button role=tab> cuyo texto es "HomeHome"; se busca por su span
    const homeSpan = [...document.querySelectorAll('span.fui-Tab__content')].find(e => e.textContent.trim() === 'Home');
    if (!homeSpan) throw new Error('sin pestaña Home');
    (homeSpan.closest('button,[role=tab]') || homeSpan).click();
    ex = await waitFor(getEx);
    if (!ex) throw new Error('sin botón ▾ de New mail');
  }
  let item = find('[role=menuitem]', /^Mail from template$/);
  for (let i = 0; i < 3 && !item; i++) {
    if (i === 0) ex.click(); else __realClick(ex);
    item = await waitFor(() => find('[role=menuitem]', /^Mail from template$/), 2500);
  }
  if (!item) throw new Error('no abrió el menú de New mail (abrirlo con un clic real y reintentar)');
  item.click();
  const dlg = await waitFor(() => [...document.querySelectorAll('[role=dialog]')].find(d => /New mail from template/.test(d.textContent) && /Plantilla SOJASA/.test(d.textContent)));
  if (!dlg) throw new Error('no apareció el diálogo de plantillas');
  const opts = [...dlg.querySelectorAll('*')].filter(e => /^Plantilla SOJASA/.test(e.textContent.trim()));
  const clickable = opts.find(e => e.matches('button,[role=option],[role=button],[role=listitem],[role=gridcell],[role=row],li,[tabindex]'));
  (clickable || opts[opts.length - 1]).click();
  const ok = await waitFor(() => {
    const dl = [...document.querySelectorAll('[role=dialog]')].some(d => /New mail from template/.test(d.textContent));
    const s = document.querySelector('input[aria-label="Subject"]');
    const b = document.querySelector('[aria-label="Message body"][contenteditable=true]');
    return !dl && s && !s.value && b && b.innerText.trim().startsWith('Martin De La Torre');
  }, 12000);
  if (!ok) throw new Error('no apareció el compose nuevo');
  return 'ok';
};

// Procesa la cola window.__Q (se va vaciando; si algo falla, se puede reanudar con otro __runQ()).
window.__results = window.__results || [];
window.__runQ = async () => {
  const out = [];
  while (window.__Q && window.__Q.length) {
    const DATA = window.__Q[0];
    await __openTemplate();
    await __sleep(1200);
    const r = await __fillDraft(DATA);
    window.__Q.shift();
    await __sleep(3000);
    const row = { sub: r.subject.slice(0, 60), subjectOk: r.subjectOk, bodyOk: r.bodyOk, beforeSig: r.beforeSig, lis: r.lis, tables: r.tables, saved: __savedText() };
    window.__results.push(row); out.push(row);
  }
  return out;
};

// Recorre la lista (virtualizada) de la carpeta abierta y regresa asunto | hora | inicio del cuerpo.
// Usar con la carpeta Borradores/Drafts abierta.
window.__listDrafts = async () => {
  const opt = document.querySelector('[role=option]');
  if (!opt) return 'no hay lista de mensajes visible';
  let sc = opt; while (sc && !(sc.scrollHeight > sc.clientHeight + 5 && /auto|scroll/.test(getComputedStyle(sc).overflowY))) sc = sc.parentElement;
  const seen = new Map();
  for (let y = 0; y <= sc.scrollHeight + 400; y += 250) {
    sc.scrollTop = y; await __sleep(500);
    for (const e of document.querySelectorAll('[role=option]')) {
      const t = (e.getAttribute('aria-label') || e.innerText || '').replace(/\s+/g, ' ').trim();
      const m = t.match(/^\[Draft\] (.*?) (\d{1,2}:\d\d [AP]M|\w{3} \d+\/\d+) (.*)$/);
      const key = m ? m[1] : t.slice(0, 120);
      if (!seen.has(key)) seen.set(key, m ? `${m[2]} | ${m[3].slice(0, 45)}` : t.slice(0, 80));
    }
  }
  sc.scrollTop = 0;
  return [...seen.entries()].map(([k, v]) => `${k} | ${v}`);
};
