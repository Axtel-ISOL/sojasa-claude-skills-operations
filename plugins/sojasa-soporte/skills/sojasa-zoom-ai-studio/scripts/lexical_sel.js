((buscar) => {
  // Editor marcado por z_abrir_skill / z_abrir_orientacion; si no hay, el del diálogo "Editar habilidad".
  const d = [...document.querySelectorAll('[role=dialog]')].find(x => /Editar habilidad/.test(x.innerText));
  const ed = document.querySelector('#ed_skill_tmp') || (d && d.querySelector('.prism-TextEditor-contentEditable'));
  if (!ed) return 'sin editor';
  const w = document.createTreeWalker(ed, NodeFilter.SHOW_TEXT);
  let n, hallados = 0, objetivo = null, off = -1;
  while ((n = w.nextNode())) { const i = n.nodeValue.indexOf(buscar); if (i >= 0) { hallados++; if (!objetivo) { objetivo = n; off = i; } } }
  if (!objetivo) return 'no encontrado';
  objetivo.parentElement.scrollIntoView({ block: 'center' });
  ed.focus();
  const r = document.createRange(); r.setStart(objetivo, off); r.setEnd(objetivo, off + buscar.length);
  const s = window.getSelection(); s.removeAllRanges(); s.addRange(r);
  return 'seleccionado (' + hallados + ' coincidencia/s): ' + s.toString();
})
