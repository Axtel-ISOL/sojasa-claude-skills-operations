((inicio, fin) => {
  // Selecciona un bloque de varias líneas en el editor Lexical marcado como #ed_skill_tmp: desde el inicio de `inicio`
  // hasta el final de la primera aparición de `fin` que venga después (27/10/2026). Luego se teclea el texto nuevo con
  // `cmux browser type --selector '#ed_skill_tmp'` y Lexical reemplaza todo el bloque.
  const ed = document.querySelector('#ed_skill_tmp');
  if (!ed) return 'sin editor';
  const w = document.createTreeWalker(ed, NodeFilter.SHOW_TEXT);
  const nodos = []; let n;
  while ((n = w.nextNode())) nodos.push(n);
  let a = -1, aOff = -1;
  for (let i = 0; i < nodos.length; i++) { const k = nodos[i].nodeValue.indexOf(inicio); if (k >= 0) { a = i; aOff = k; break; } }
  if (a < 0) return 'inicio no encontrado';
  let b = -1, bOff = -1;
  for (let i = a; i < nodos.length; i++) {
    const k = nodos[i].nodeValue.indexOf(fin, i === a ? aOff : 0);
    if (k >= 0) { b = i; bOff = k + fin.length; break; }
  }
  if (b < 0) return 'fin no encontrado';
  nodos[a].parentElement.scrollIntoView({ block: 'center' });
  ed.focus();
  const r = document.createRange(); r.setStart(nodos[a], aOff); r.setEnd(nodos[b], bOff);
  const s = window.getSelection(); s.removeAllRanges(); s.addRange(r);
  const t = s.toString();
  return 'seleccionado ' + (b - a + 1) + ' nodos, ' + t.length + ' caracteres: ' + t.slice(0, 60) + ' … ' + t.slice(-60);
})
