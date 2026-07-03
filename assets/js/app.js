const root=document.documentElement, saved=localStorage.getItem('theme');
if(saved) root.dataset.theme=saved;
document.getElementById('themeBtn')?.addEventListener('click',()=>{const t=root.dataset.theme==='dark'?'light':'dark';root.dataset.theme=t;localStorage.setItem('theme',t)});
document.getElementById('menuBtn')?.addEventListener('click',()=>document.getElementById('sidebar')?.classList.toggle('open'));
document.getElementById('quickBtn')?.addEventListener('click',()=>{const p=document.getElementById('quickPanel'); if(p) p.hidden=!p.hidden;});
document.querySelectorAll('[data-confirm]').forEach(el=>el.addEventListener('click',e=>{if(!confirm(el.dataset.confirm))e.preventDefault()}));
setTimeout(()=>document.querySelectorAll('.alert').forEach(x=>x.remove()),5000);

const BASE = document.querySelector('link[href*="/assets/css/style.css"]')?.href.split('/assets/css/style.css')[0] || '';
async function refreshStats(){
  const cards=document.querySelectorAll('[data-stat]');
  if(!cards.length && !document.getElementById('notificationCount')) return;
  try{const r=await fetch(`${BASE}/api/dashboard_stats.php`,{headers:{'Accept':'application/json'}}); const j=await r.json(); if(!j.ok)return;
    Object.entries(j.data).forEach(([k,v])=>{document.querySelectorAll(`[data-stat="${k}"]`).forEach(el=>el.textContent=v)});
    const n=document.getElementById('notificationCount'); if(n) n.textContent=j.data.unread_notifications ?? 0;
    document.querySelectorAll('[data-updated]').forEach(el=>el.textContent='Updated '+j.data.updated_at);
  }catch(e){}
}
refreshStats(); setInterval(refreshStats,30000);

let searchTimer; const search=document.getElementById('globalSearch'), box=document.getElementById('searchResults');
search?.addEventListener('input',()=>{clearTimeout(searchTimer); const q=search.value.trim(); if(!box) return; if(q.length<2){box.hidden=true;box.innerHTML='';return;} box.hidden=false; box.innerHTML='<div class="search-item muted">Searching...</div>'; searchTimer=setTimeout(async()=>{try{const r=await fetch(`${BASE}/api/global_search.php?q=${encodeURIComponent(q)}`); const j=await r.json(); box.innerHTML=j.results.length?j.results.map(x=>`<a class="search-item" href="${x.url}"><b>${x.type}: ${escapeHtml(x.title)}</b><small>${escapeHtml(x.subtitle||'')}</small></a>`).join(''):'<div class="search-item muted">No results found</div>';}catch(e){box.innerHTML='<div class="search-item muted">Search unavailable</div>';}},250);});
document.addEventListener('click',e=>{if(box && !e.target.closest('.global-search')) box.hidden=true;});
function escapeHtml(s){return String(s).replace(/[&<>'"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;',"'":'&#39;','"':'&quot;'}[c]));}

document.addEventListener('keydown',e=>{if(!e.altKey)return; const k=e.key.toLowerCase(); if(k==='d') location.href=`${BASE}/dashboard.php`; if(k==='r') location.href=`${BASE}/reports.php`; if(k==='s'){e.preventDefault(); search?.focus();}});

const widgetGrid=document.querySelector('[data-widgets]');
if(widgetGrid){
  const key='dashboardWidgetOrder'; const order=JSON.parse(localStorage.getItem(key)||'[]');
  order.forEach(id=>{const el=widgetGrid.querySelector(`[data-widget="${id}"]`); if(el) widgetGrid.appendChild(el);});
  let drag=null; widgetGrid.querySelectorAll('[data-widget]').forEach(w=>{w.draggable=true; w.addEventListener('dragstart',()=>{drag=w;w.classList.add('dragging')}); w.addEventListener('dragend',()=>{w.classList.remove('dragging'); localStorage.setItem(key,JSON.stringify([...widgetGrid.querySelectorAll('[data-widget]')].map(x=>x.dataset.widget)));}); w.addEventListener('dragover',e=>{e.preventDefault(); const after=[...widgetGrid.querySelectorAll('[data-widget]:not(.dragging)')].find(el=>e.clientY < el.getBoundingClientRect().top + el.offsetHeight/2); after?widgetGrid.insertBefore(drag,after):widgetGrid.appendChild(drag);});});
}

window.exportTableCSV=function(tableId='reportTable', filename='report.csv'){
 const rows=[...document.querySelectorAll(`#${tableId} tr`)].map(r=>[...r.children].map(c=>'"'+c.innerText.replaceAll('"','""')+'"').join(','));
 const a=document.createElement('a'); a.href=URL.createObjectURL(new Blob([rows.join('\n')],{type:'text/csv'})); a.download=filename; a.click(); URL.revokeObjectURL(a.href);
}
