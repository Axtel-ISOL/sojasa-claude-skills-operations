(() => {
  const filas = [...document.querySelectorAll('tr')].filter(tr => tr.querySelector('[role=switch], input[type=checkbox]'));
  return JSON.stringify(filas.map(tr => {
    const sw = tr.querySelector('[role=switch], input[type=checkbox]');
    const on = sw.getAttribute('aria-checked') ?? (sw.checked ? 'true' : 'false');
    return on + ' | ' + tr.innerText.replace(/\s+/g, ' ').trim().slice(0, 80);
  }));
})()
