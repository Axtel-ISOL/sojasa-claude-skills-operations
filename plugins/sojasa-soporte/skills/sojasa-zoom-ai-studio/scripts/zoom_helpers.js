// Helpers para Zoom AI Studio (alestra-mx.zoom.us, subcuenta SOJASA MEXICO SC).
// Se ejecutan con la herramienta de JavaScript del navegador en la pestaña del agente virtual.
// Probados entre el 04/10 y el 06/10/2026. Se pierden al recargar la página.
//
// NO usar el botón "Depurar" de las herramientas: ejecuta la llamada real (crearía citas).
// NO prender/apagar skills ni "Publicar": eso lo hace Martin.

window.__sleep = ms => new Promise(r => setTimeout(r, ms));

// ─────────────────────────────── 1. Capturar un EXPORT ───────────────────────────────
// Zoom exporta la skill como un Blob que descarga con un <a download>. Esto lo intercepta:
// el JSON queda en window.__cap (y no se descarga nada). Después de instalarlo, usar el menú
// "…" de la skill → Exportar.
window.__instalarCapturaExport = () => {
  window.__cap = [];
  if (!window.__origCOU) {
    window.__origCOU = URL.createObjectURL;
    URL.createObjectURL = function (b) { if (b instanceof Blob) b.text().then(t => window.__cap.push(t)); return window.__origCOU.call(URL, b); };
    window.__origAClick = HTMLAnchorElement.prototype.click;
    HTMLAnchorElement.prototype.click = function () { if (this.download) { window.__cap.push('DL:' + this.download); return; } return window.__origAClick.call(this); };
  }
  return 'captura instalada';
};

// Huellas para comparar un export contra el JSON del repo (mismo cálculo que huella_skill.py)
window.__sha256 = async (txt) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(txt)))].map(x => x.toString(16).padStart(2, '0')).join('');
window.__huellas = async (jsonTexto) => {
  const j = JSON.parse(jsonTexto);
  const out = [];
  for (const sk of j.aiAgentVersionSkills || []) {
    let ins = typeof sk.instructions === 'string' ? JSON.parse(sk.instructions) : (sk.instructions || {});
    if (Array.isArray(ins)) ins = ins[0] || {};  // el export guarda una lista con un solo {richText, rawText}
    out.push({ skill: sk.name, rawText: (await __sha256(ins.rawText || '')).slice(0, 16) });
  }
  const tools = Object.values(j.toolId2Map || {}).map(t => t.basicInfo && t.basicInfo.name).filter(Boolean).sort();
  return { skills: out, tools, toolsHash: (await __sha256(JSON.stringify(tools))).slice(0, 16) };
};

// ─────────────────────────────── 2. Editar instrucciones (Quill) ───────────────────────────────
// Con el diálogo "Editar habilidad" abierto: toma el editor Quill más grande (las instrucciones).
window.__tomarEditor = () => {
  const eds = [...document.querySelectorAll('.ql-editor')];
  window.__ed = eds.sort((a, b) => b.children.length - a.children.length)[0];
  return { editores: eds.length, lineas: window.__ed.children.length, chips: window.__ed.querySelectorAll('.tool-tag,.parameter-tag').length };
};

// Busca las líneas que contienen un texto (para ubicar dónde insertar).
window.__buscarLinea = (texto) => [...window.__ed.children]
  .map((p, i) => [i, (p.innerText || '').trim()]).filter(([, t]) => t.includes(texto)).map(([i, t]) => `${i}: ${t.slice(0, 100)}`);

// Inserta párrafos nuevos DESPUÉS de la línea que empieza con `prefijo`.
// Escribe con execCommand para que Quill registre el cambio (no tocar el DOM directo:
// se pierden los chips de herramientas).
window.__insertarDespues = (prefijo, parrafos) => {
  const ed = window.__ed;
  const p = [...ed.children].find(x => (x.innerText || '').trim().startsWith(prefijo));
  if (!p) throw new Error('no encontré la línea: ' + prefijo);
  p.scrollIntoView({ block: 'center' }); ed.focus();
  const s = window.getSelection(), r = document.createRange();
  r.selectNodeContents(p); r.collapse(false); s.removeAllRanges(); s.addRange(r);
  for (const t of parrafos) { document.execCommand('insertParagraph'); document.execCommand('insertText', false, t); }
  return { chips: ed.querySelectorAll('.tool-tag,.parameter-tag').length, lineas: ed.children.length };
};

// Guarda el diálogo "Editar habilidad". El clic por coordenadas a veces no responde; por JS sí.
// Verificar siempre recargando y reabriendo la skill.
window.__guardar = async () => {
  const chips = window.__ed ? window.__ed.querySelectorAll('.tool-tag,.parameter-tag').length : null;
  const b = [...document.querySelectorAll('button')].filter(b => (b.innerText || '').trim() === 'Guardar').pop();
  if (!b) throw new Error('no hay botón Guardar');
  b.click();
  await __sleep(3000);
  return { chipsAntes: chips, aviso: (document.body.innerText.match(/Actualizaci[oó]n correcta|error[^\n]{0,80}/i) || [''])[0] };
};

// ─────────────────────────────── 3. IMPORTAR una skill ───────────────────────────────
// Paso A: cargar el JSON en la página. Para archivos grandes (~50 KB) mandar gzip+base64:
//   python3 -c "import gzip,base64,sys;print(base64.b64encode(gzip.compress(open(sys.argv[1],'rb').read())).decode())" skill.json
// y el sha256 esperado:  shasum -a 256 skill.json
window.__cargarJsonGzipB64 = async (b64, shaEsperado) => {
  const bin = atob(b64); const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  const text = await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).text();
  const hash = await __sha256(text);
  if (shaEsperado && hash !== shaEsperado) throw new Error('sha256 no coincide: ' + hash);
  const j = JSON.parse(text);
  window.__importText = text;
  return { len: text.length, hash, skill: j.aiAgentVersionSkills[0].name, tools: Object.values(j.toolId2Map || {}).map(t => t.basicInfo.name) };
};

// Paso B: con el diálogo "Importar habilidad" abierto (Crear habilidad → enlace "importar la habilidad",
// que solo responde a clic real), soltar el archivo en la zona punteada.
window.__soltarArchivo = async (nombreArchivo) => {
  const dlg = [...document.querySelectorAll('[role=dialog]')].find(d => d.innerText.includes('Importar habilidad'));
  if (!dlg) throw new Error('abre primero el diálogo Importar habilidad');
  const zoneTxt = [...dlg.querySelectorAll('*')].find(e => e.children.length === 0 && /suéltelo aquí/.test(e.innerText || ''));
  let zone = zoneTxt; for (let k = 0; k < 5; k++) { if (getComputedStyle(zone).borderStyle.includes('dashed')) break; zone = zone.parentElement; }
  const file = new File([window.__importText], nombreArchivo, { type: 'application/json' });
  const dt = new DataTransfer(); dt.items.add(file);
  for (const ev of ['dragenter', 'dragover', 'drop']) zone.dispatchEvent(new DragEvent(ev, { bubbles: true, cancelable: true, dataTransfer: dt }));
  await __sleep(2000);
  return dlg.innerText.slice(0, 300);
};
// Paso C: escribir el Nombre de la skill con clic real (triple_click + type) y pulsar "Añadir".
// Importar SIEMPRE crea una skill nueva; la vieja la apaga Martin.
