(() => {
  const pages = [...document.querySelectorAll('section')];
  const nav = [...document.querySelectorAll('nav a')];
  const select = document.querySelector('select');
  const title = document.title;
  let active, frame;

  function picture(page, still) {
    page.querySelector('.still').hidden = !still;
    page.querySelector('.switch').textContent = still ? 'Back to the experiment' : 'Show the drawing';
    page.querySelector('.switch').setAttribute('aria-pressed', String(still));
    if (frame && page === active) frame.hidden = still;
  }

  function explain(page, show) {
    page.querySelector('.answer').setAttribute('aria-expanded', String(show));
    page.querySelector('.answer').textContent = show ? 'Hide the answer' : 'What happened?';
    page.querySelector('.solution').hidden = !show;
  }

  function open(page, focus) {
    // Keep only one sandbox alive. A fresh frame also resets the controls.
    if (frame) frame.remove();
    active = page;
    for (const p of pages) p.hidden = p !== page;
    for (const a of nav) {
      if (a.hash === '#'+page.id) a.setAttribute('aria-current','page');
      else a.removeAttribute('aria-current');
    }
    select.value = page.id;
    const heading = page.querySelector('h2');
    document.title = heading.textContent+' · '+title;
    frame = document.createElement('iframe');
    frame.title = heading.textContent;
    frame.setAttribute('sandbox','allow-scripts');
    frame.srcdoc = page.querySelector('template').content.textContent;
    page.querySelector('figure').prepend(frame);
    picture(page,false);
    explain(page,false);
    if (focus) heading.focus({preventScroll:true});
    window.scrollTo(0,0);
  }

  for (const page of pages) {
    page.querySelector('.utility').hidden = false;
    page.querySelector('.switch').addEventListener('click', () => picture(page,page.querySelector('.still').hidden));
    page.querySelector('.answer').addEventListener('click', () => explain(page,page.querySelector('.solution').hidden));
    page.querySelector('.restart').addEventListener('click', () => open(page,true));
  }
  window.addEventListener('message', e => {
    if (!frame || e.source !== frame.contentWindow || !e.data ||
        e.data.type !== 'moat-'+active.id+'-height') return;
    const h = e.data.height;
    if (Number.isFinite(h) && h > 35 && h <= 8192) frame.style.height = (Math.ceil(h)+2)+'px';
  });

  select.parentElement.hidden = false;
  select.addEventListener('change', () => { location.hash = select.value; });
  const current = () => pages.find(p=>'#'+p.id === location.hash) || pages[0];
  window.addEventListener('hashchange', () => open(current(),true));
  open(current(),false);
})();
