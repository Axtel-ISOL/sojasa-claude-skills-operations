(() => {
  const subj=[...document.querySelectorAll('input[aria-label="Subject"]')].map(i=>i.value);
  const rec=[...document.querySelectorAll('div[role="textbox"][aria-label], div[aria-label="To"], div[aria-label="Cc"]')].filter(e=>/^(To|Cc|Bcc)/.test(e.getAttribute('aria-label'))).map(e=>e.getAttribute('aria-label')+': '+e.innerText.replace(/\s+/g,' ').slice(0,400));
  const att=[...document.querySelectorAll('[aria-label]')].map(e=>e.getAttribute('aria-label')).filter(a=>/\.(csv|xlsx|pdf|png|jpg)\b/i.test(a)).slice(0,10);
  const sens=[...document.querySelectorAll('button')].filter(b=>/sensitiv/i.test(b.getAttribute('aria-label')||'')).map(b=>(b.getAttribute('aria-label')||'')+' | '+b.innerText.replace(/\s+/g,' ').trim());
  const body=(document.querySelector('div[aria-label="Message body"][contenteditable=true]')||{}).innerText||'';
  return JSON.stringify({subj, rec, att, sens, bodyLen: body.length, bodyIni: body.slice(0,120)});
})()
