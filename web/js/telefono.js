// Il telefono del giocatore: entra nella stanza col QR code, vede la sua mano e la sua città e sceglie da qui.
// Il tavolo con tutte le città resta sullo schermo grande (TV, iPad o computer).
import { creaRete, RADICE, unisci } from './rete.js';

const VERSIONE = '__VERSIONE__';
const q = new URLSearchParams(location.search);
const vera = document.getElementById('app');
let app = vera;
let ditoGiu = false;
let daRifare = false;
const COLORI = ['#cc3d29', '#2673bf', '#459938', '#e0ab1f', '#8545a8', '#eb7821', '#249e9e'];
const ORDINE = ['marrone', 'grigio', 'giallo', 'rosso', 'blu', 'verde', 'viola', 'nero', 'bianco'];
const ERE = ['', 'I', 'II', 'III'];

let TESTI = {};
let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
let mioVolto = Math.floor(Math.random() * 12);
try {
  nome = localStorage.getItem('settemeraviglie_nome') || '';
  const v = localStorage.getItem('settemeraviglie_volto');
  if (v !== null) mioVolto = Number(v);
} catch (e) { /* ok */ }
let stato = null;
let dentro = false;
let sel = -1;
let pag = {};
let nd = -1;
let inviata = -1;
let errore = '';
let grande = '';
let scheda = 'mano';
let chi = -1;
let consiglioChiesto = false;

function el(tag, attr, figli) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attr || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === 'testo') e.textContent = v;
    else if (k === 'tocca') e.addEventListener('click', v);
    else if (k === 'classe') e.className = v;
    else e.setAttribute(k, v === true ? '' : v);
  }
  for (const f of figli || []) if (f) e.appendChild(f);
  return e;
}
const icona = (n) => el('img', { src: `img/icone/${n}.png`, alt: '' });
const ris = (ic, n) => el('span', { classe: 'ris' }, [icona(ic), document.createTextNode(String(n))]);
const volto = (g, attr) => el('div', { classe: 'volto ' + (attr?.classe || ''), style: `background:${COLORI[g.col % 7]}`, tocca: attr?.tocca }, [el('img', { src: `img/volti/${(g.volto ?? 0) % 12}.webp`, alt: g.nome || '' })]);
const imgCarta = (id) => `img/carte/${id}.webp`;
const militare = (g) => (g.mil || []).reduce((a, b) => a + b, 0);

// ---------------------------------------------------------------- rete
async function entra() {
  errore = '';
  try {
    if (!Object.keys(TESTI).length) TESTI = await (await fetch('dati/testi.json?v=' + VERSIONE)).json();
    if (!rete) { const r = creaRete(); uid = await r.init(); rete = r; }
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = 'La stanza ' + codice + ' non esiste. Controlla il codice sulla TV.'; disegna(); return; }
    try { localStorage.setItem('settemeraviglie_nome', nome); localStorage.setItem('settemeraviglie_volto', String(mioVolto)); } catch (e) { /* ok */ }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.trim().slice(0, 14) || 'Giocatore', volto: mioVolto });
    dentro = true;
    try { if ('wakeLock' in navigator) await navigator.wakeLock.request('screen'); } catch (e) { /* ok */ }
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) return;
      try { stato = JSON.parse(j); } catch (e) { return; }
      if (stato.attesa) { stato = null; nd = -1; inviata = -1; sel = -1; scheda = 'mano'; disegna(); return; }
      const p = stato.mani?.[uid]?.pend;
      if ((p ? p.nd : -1) !== nd) {
        nd = p ? p.nd : -1;
        sel = -1;
        pag = {};
        if (p) { scheda = 'mano'; grande = ''; try { navigator.vibrate?.(40); } catch (e) { /* ok */ } }
      }
      const c = stato.mani?.[uid]?.cons;
      if (c && c.nd === nd && consiglioChiesto) {
        consiglioChiesto = false;
        if (c.r && c.r.length > 1 && p?.k !== 'scarti') sel = c.r[1];
      }
      disegna();
    });
  } catch (e) {
    errore = 'Non riesco a collegarmi: ' + (e?.message || e);
  }
  disegna();
}
document.addEventListener('visibilitychange', async () => {
  if (dentro && document.visibilityState === 'visible') { try { await navigator.wakeLock.request('screen'); } catch (e) { /* ok */ } }
});
const manda = (k, v) => rete.push(`${RADICE}/${codice}/acts`, { s: uid, k, v: JSON.stringify(v) });
function invia(d, sc) {
  if (inviata === d.nd) return;
  inviata = d.nd;
  manda('a', { nd: d.nd, sc });
  // se la TV non risponde entro qualche secondo si può riprovare
  setTimeout(() => { if (inviata === d.nd && nd === d.nd) { inviata = -1; disegna(); } }, 8000);
  disegna();
}

// ---------------------------------------------------------------- disegno
function disegna() {
  if (ditoGiu) { daRifare = true; return; }
  daRifare = false;
  app = document.createElement('div');
  if (!dentro) paginaIngresso();
  else if (!stato) paginaAttesa();
  else paginaGioco();
  if (grande) {
    const t = TESTI.carte?.[grande] || ['', '', ''];
    app.appendChild(el('div', { id: 'grande', tocca: () => { grande = ''; disegna(); } }, [
      el('img', { src: imgCarta(grande) }),
      el('div', { classe: 'nota' }, [el('div', { classe: 'titoletto', testo: t[0] }), el('div', { testo: 'Costo: ' + t[2] }), el('div', { testo: t[1] })])]));
  }
  const nuovi = [...app.children];
  const vecchi = [...vera.children];
  nuovi.forEach((n, i) => {
    if (!vecchi[i]) vera.appendChild(n);
    else if (vecchi[i].outerHTML !== n.outerHTML) vera.replaceChild(n, vecchi[i]);
  });
  for (const x of vecchi.slice(nuovi.length)) x.remove();
}
document.addEventListener('pointerdown', () => { ditoGiu = true; }, true);
const alza = () => setTimeout(() => { ditoGiu = false; if (daRifare) disegna(); }, 30);
document.addEventListener('pointerup', alza, true);
document.addEventListener('pointercancel', alza, true);
document.addEventListener('contextmenu', (e) => e.preventDefault());
window.addEventListener('resize', () => disegna());

// una carta: si tocca per sceglierla, si tiene premuta per leggerla
function carta(id, o = {}) {
  const e = el('div', { classe: 'carta ' + (o.classe || ''), style: o.style || '' }, [
    el('img', { src: imgCarta(id), alt: TESTI.carte?.[id]?.[0] || '' }),
    o.nastro ? el('div', { classe: 'nastro ' + (o.colNastro || 'bronzo'), testo: o.nastro }) : null]);
  let t = 0;
  let lungo = false;
  const apri = () => { grande = id; ditoGiu = false; disegna(); };
  e.addEventListener('pointerdown', () => { lungo = false; t = setTimeout(() => { lungo = true; apri(); }, 480); });
  for (const n of ['pointerup', 'pointerleave', 'pointercancel']) e.addEventListener(n, () => clearTimeout(t));
  e.addEventListener('click', () => { if (lungo) return; if (o.tocca) o.tocca(); else apri(); });
  return e;
}

function paginaIngresso() {
  const b = el('div', { classe: 'ingresso' });
  b.appendChild(el('img', { classe: 'ill', src: 'img/copertina_piccola.webp', alt: '7 Wonders' }));
  const ic = el('input', { id: 'codice', placeholder: 'Codice di 4 lettere', maxlength: '4', value: codice, autocapitalize: 'characters', autocomplete: 'off' });
  ic.addEventListener('input', () => { codice = ic.value.toUpperCase().trim(); });
  const inn = el('input', { id: 'nome', placeholder: 'Il tuo nome', maxlength: '14', value: nome, autocomplete: 'off' });
  inn.addEventListener('input', () => { nome = inn.value; });
  b.appendChild(ic);
  b.appendChild(inn);
  b.appendChild(el('div', { classe: 'ritratti' }, [...Array(12).keys()].map((i) => volto({ col: 0, volto: i }, { classe: i === mioVolto ? 'qui2' : '', tocca: () => { mioVolto = i; disegna(); } }))));
  if (errore) b.appendChild(el('div', { classe: 'errore', testo: errore }));
  b.appendChild(el('button', { classe: 'ok', testo: 'Entra', style: 'flex:none;width:min(360px,88vw)', tocca: () => {
    if (codice.length !== 4) { errore = 'Scrivi le 4 lettere che vedi sulla TV'; disegna(); return; }
    if (!nome.trim()) { errore = 'Scrivi il tuo nome'; disegna(); return; }
    entra();
  } }));
  app.appendChild(b);
}
function paginaAttesa() {
  app.appendChild(el('div', { classe: 'ingresso' }, [
    el('img', { classe: 'ill', src: 'img/copertina_piccola.webp', alt: '' }),
    el('div', { classe: 'nota' }, [el('div', { classe: 'titoletto', testo: 'Ci sei, ' + (nome.trim() || 'Giocatore') + '!' }), el('div', { testo: 'Stanza ' + codice + '. Si comincia quando il tavolo dà il via: qui arriveranno le tue carte.' })])]));
}
// chi entra a partita cominciata prende il posto di un giocatore artificiale
function paginaPosto() {
  const b = el('div', { classe: 'ingresso' }, [el('div', { classe: 'nota' }, [el('div', { classe: 'titoletto', testo: 'La partita è già cominciata' }), el('div', { testo: 'Puoi prendere il posto di un giocatore artificiale:' })])]);
  stato.g.forEach((g, i) => { if (g.ia) b.appendChild(el('button', { style: 'flex:none;width:min(360px,88vw)', testo: g.nome + ' (' + (TESTI.mer?.[g.mer] || g.mer) + ')', tocca: () => manda('posto', { i, nome: nome.trim() || 'Giocatore' }) })); });
  app.appendChild(b);
}

function paginaGioco() {
  const mia = stato.mani?.[uid];
  if (!mia) { paginaPosto(); return; }
  const io = stato.g[mia.i];
  const d = mia.pend && inviata !== mia.pend.nd ? mia.pend : null;
  app.appendChild(el('div', { classe: 'testa' }, [volto(io), el('div', { classe: 'nome', testo: io.nome }), ris('moneta', io.monete), ris('scudo', io.scudi), ris('militare', militare(io)),
    ris('punti', stato.fine ? stato.punti[mia.i].tot : io.ora)]));
  if (stato.fine) { paginaFine(mia); return; }
  let t = `Era ${ERE[stato.era]} · turno ${Math.min(stato.turno, stato.turni || 6)}`;
  if (d) {
    t = sel < 0 ? 'Tocca una carta per sceglierla' : 'Che cosa ne fai?';
    if (d.k === 'scarti') t = 'Alicarnasso: scegli una carta dagli scarti';
    else if (d.k === 'settima') t = 'Babilonia: puoi giocare l\'ultima carta';
    else if (d.k === 'draft') t = 'Scegli il leader da tenere';
    else if (d.k === 'capo') t = sel < 0 ? 'Inizio dell\'era: gioca un leader' : 'Che cosa ne fai?';
    else if (d.k === 'recluta') t = 'Roma: puoi reclutare subito un leader';
    else if (d.k === 'mummia') t = 'Abu Simbel: scegli il leader da mummificare';
    else if (d.k === 'debito') t = 'Devi pagare: monete o debiti?';
    else if (d.k === 'babele') t = 'Scegli la tessera della torre da tenere';
    else if (d.k === 'nave') t = 'Armada: quale flotta avanza?';
    else if (d.k === 'isola') t = 'Armada: scegli l\'isola da scoprire';
  }
  else {
    const aspetta = stato.g.filter((g) => g.attesa).map((g) => g.nome);
    t = aspetta.length ? 'Aspetto ' + aspetta.join(', ') : 'Si passa la mano...';
  }
  app.appendChild(el('div', { classe: 'cosa' + (d ? '' : ' fermo'), testo: t }));
  const c = el('div', { classe: 'corpo' });
  let piede = null;
  if (scheda === 'mano') piede = corpoMano(c, mia, io, d);
  else if (scheda === 'citta') corpoCitta(c, mia.i);
  else corpoVicini(c, mia.i);
  app.appendChild(c);
  if (piede) app.appendChild(piede);
  app.appendChild(el('div', { classe: 'schede' }, [['mano', 'Mano'], ['citta', 'La mia città'], ['vicini', 'Le altre']].map(([k, n]) => el('div', { classe: k === scheda ? 'qui2' : '', testo: n, tocca: () => { scheda = k; disegna(); } }))));
}

function testoPaga(p, m, i) {
  const n = stato.g.length;
  const s = [];
  const banca = m + (p[2] || 0);
  if (banca > 0) s.push(`${banca} alla banca`);
  if (p[0] > 0) s.push(`${p[0]} a ${stato.g[(i + 1) % n].nome}`);
  if (p[1] > 0) s.push(`${p[1]} a ${stato.g[(i + n - 1) % n].nome}`);
  return s.length ? ' (' + s.join(', ') + ')' : '';
}

// Babele: la torre e il Grande progetto, in una striscia sopra la mano
function strisciaBabele(c, mia) {
  const esp = stato.esp || [];
  if (!esp.includes('torre') && !esp.includes('progetti')) return;
  const pezzi = [];
  if (esp.includes('torre')) {
    pezzi.push(el('span', { classe: 'titoletto', testo: 'Torre:' }));
    for (const t of stato.attive || []) pezzi.push(el('img', { classe: 'tess', src: `img/babele/t${t}.webp`, alt: TESTI.tessere?.[t] || '', tocca: () => avviso(`Tessera ${t}: ${TESTI.tessere?.[t] || ''}`) }));
  }
  if (esp.includes('progetti') && stato.progetto) {
    const P = TESTI.progetti?.[stato.progetto] || [];
    pezzi.push(el('img', { classe: 'prog', src: `img/babele/${stato.progetto}.webp`, alt: P[0] || '', tocca: () => avviso(`${P[0]}: per partecipare paghi in più ${P[2]} costruendo una carta ${P[1]}. Se riesce: ${P[3]} Se fallisce, chi non partecipa: ${P[4]}`) }));
    pezzi.push(el('span', { classe: 'piccola', testo: `${stato.pedine} ${stato.pedine === 1 ? 'pedina' : 'pedine'}` }));
  }
  if ((mia.tessere || []).length) pezzi.push(el('span', { classe: 'piccola', testo: `Le tue tessere: ${mia.tessere.join(', ')}` }));
  c.appendChild(el('div', { classe: 'babele' }, pezzi));
}
function avviso(t) {
  const n = el('div', { classe: 'avviso', testo: t, tocca: () => n.remove() });
  document.body.appendChild(n);
  setTimeout(() => n.remove(), 7000);
}
let tessK = -1;
function corpoMano(c, mia, io, d) {
  const M = mia.mano || [];
  const O = mia.opz || [];
  const W = Math.min(620, window.innerWidth) - 16;
  const H = window.innerHeight;
  strisciaBabele(c, mia);
  if (d && d.k === 'nave') {
    const N = stato.g[mia.i].navi || [0, 0, 0, 0];
    const us = mia.navi_usate || [];
    const nomi = ['rossa', 'gialla', 'blu', 'verde'];
    c.appendChild(el('div', { classe: 'nota', testo: 'Quale flotta fai avanzare di uno spazio, gratis?' }));
    return el('div', { classe: 'azioni' }, [0, 1, 2, 3].map((k) => el('button', { classe: 'flotta f' + k, disabled: N[k] >= 6 || us.includes(k), testo: `Flotta ${nomi[k]} (${N[k]})`, tocca: () => invia(d, [k]) })));
  }
  if (d && d.k === 'isola') {
    const IS = mia.isola_scelta || [];
    c.appendChild(el('div', { classe: 'mano', style: 'grid-template-columns:repeat(2,1fr)' }, IS.map((id, k) => el('img', { classe: 'tessgrande' + (sel === k ? ' sel' : ''), src: `img/isole/${id}.webp`, tocca: () => { sel = k; disegna(); } }))));
    if (sel >= 0 && sel < IS.length) c.appendChild(el('div', { classe: 'nota', testo: (TESTI.isole?.[IS[sel]] || [])[1] || '' }));
    return el('div', { classe: 'azioni' }, [el('button', { classe: 'ok', disabled: sel < 0, testo: 'Scopri questa isola', tocca: () => invia(d, [sel]) })]);
  }
  if (d && d.k === 'babele') {
    const T = mia.tess_mano || [];
    c.appendChild(el('div', { classe: 'mano', style: `grid-template-columns:repeat(${T.length},1fr)` }, T.map((t, k) => el('img', { classe: 'tessgrande' + (sel === k ? ' sel' : ''), src: `img/babele/t${t}.webp`, tocca: () => { sel = k; disegna(); } }))));
    if (sel >= 0 && sel < T.length) c.appendChild(el('div', { classe: 'nota', testo: TESTI.tessere?.[T[sel]] || '' }));
    return el('div', { classe: 'azioni' }, [el('button', { classe: 'ok', disabled: sel < 0, testo: 'Tieni questa tessera', tocca: () => invia(d, [sel]) })]);
  }
  if (d && tessK >= 0 && (d.k === 'carta' || d.k === 'settima')) {
    const T = mia.tessere || [];
    c.appendChild(el('div', { classe: 'nota', testo: 'Quale tessera costruisci? La carta va negli scarti.' }));
    c.appendChild(el('div', { classe: 'mano', style: `grid-template-columns:repeat(${T.length},1fr)` }, T.map((t, k) => el('div', {}, [el('img', { classe: 'tessgrande', src: `img/babele/t${t}.webp`, tocca: () => { const kk = tessK; tessK = -1; invia(d, [4, kk, k]); } }), el('div', { classe: 'piccola', testo: TESTI.tessere?.[t] || '' })]))));
    return el('div', { classe: 'azioni' }, [el('button', { testo: 'Annulla', tocca: () => { tessK = -1; disegna(); } })]);
  }
  if (d && d.k === 'debito') {
    const due = mia.deve || 0;
    const pu = Math.min(due, stato.g[mia.i].monete);
    c.appendChild(el('div', { classe: 'nota', testo: `Devi pagare ${due} ${due === 1 ? 'moneta' : 'monete'} alla banca. Ogni moneta che non paghi diventa un debito: -1 punto a fine partita.` }));
    return el('div', { classe: 'azioni' }, [el('div', { classe: 'riga' }, [
      el('button', { testo: `Prendi ${due} ${due === 1 ? 'debito' : 'debiti'}`, tocca: () => invia(d, [0]) }),
      el('button', { classe: 'ok', testo: `Paga ${pu}` + (due > pu ? ` e prendi ${due - pu} debiti` : ''), tocca: () => invia(d, [pu]) })])]);
  }
  if (d && d.k === 'scarti') {
    const L = stato.sca || [];
    const ok = mia.ok_scarti || [];
    const col = Math.min(5, Math.max(3, Math.ceil(Math.sqrt(L.length * 1.4))));
    c.appendChild(el('div', { classe: 'mano', style: `grid-template-columns:repeat(${col},1fr)` }, L.map((id, k) => carta(id, { classe: ok[k] ? (sel === k ? 'sel' : '') : 'spenta', tocca: ok[k] ? () => { sel = k; disegna(); } : undefined }))));
    return el('div', { classe: 'azioni' }, [el('div', { classe: 'riga' }, [
      el('button', { testo: 'Nessuna', tocca: () => invia(d, [-1]) }),
      el('button', { classe: 'ok', disabled: sel < 0, testo: 'Costruisci gratis', tocca: () => invia(d, [sel]) })])]);
  }
  if (!M.length) {
    c.appendChild(el('div', { classe: 'nota piccola', testo: 'Le carte arrivano all\'inizio dell\'era.' }));
    return null;
  }
  const leader = d && ['draft', 'capo', 'recluta'].includes(d.k);
  // le carte più grandi possibile, senza scorrere: colonne e righe secondo lo spazio
  const spazio = H - 120 - (sel >= 0 ? 210 : 70);
  let best = { cw: 0, col: 4 };
  for (let col = 2; col <= 4; col++) {
    const righe = Math.ceil(M.length / col);
    const cw = Math.min((W - (col - 1) * 7) / col, (spazio / righe - 7) * 520 / 801);
    if (cw > best.cw) best = { cw, col };
  }
  const cons = mia.cons && mia.cons.nd === nd ? mia.cons : null;
  c.appendChild(el('div', { classe: 'mano', style: `grid-template-columns:repeat(${best.col},${Math.floor(best.cw)}px)` }, M.map((id, k) => {
    const o = O[k] || {};
    let nastro = '';
    let colN = 'bronzo';
    if (d && (d.k === 'draft' || d.k === 'mummia')) nastro = '';
    else if (leader) { if (!o.c || !o.c.length) { nastro = 'Troppo caro'; colN = 'grigio'; } else nastro = o.m ? `Costa ${o.m}` : 'Gratis'; }
    else if (o.doppia) { nastro = 'Già costruita'; colN = 'grigio'; } else if (o.gratis) { nastro = o.gratis === 'catena' ? 'Gratis: catena' : 'Gratis: Ramses'; colN = 'verde'; } else if (!o.c || !o.c.length) { nastro = 'Non puoi costruirla'; colN = 'grigio'; } else {
      const tot = o.c[0][0] + o.c[0][1] + (o.m || 0);
      if (tot > 0) nastro = `Costa ${tot}`;
    }
    const spenta = !d || (!o.c?.length && !o.f?.length && !o.o) ? ' spenta' : '';
    return carta(id, { classe: (sel === k ? 'sel' : (cons && cons.r[1] === k ? 'cons' : '')) + (d ? '' : ' spenta'), nastro: d ? nastro : '', colNastro: colN, tocca: d ? () => { sel = sel === k ? -1 : k; disegna(); } : undefined });
  })));
  if (cons && cons.t) c.appendChild(el('div', { classe: 'nota piccola', testo: cons.t }));
  if (!d) {
    if ((mia.capi || []).length) c.appendChild(el('div', { classe: 'pile' }, [el('div', { classe: 'titoletto', style: 'color:var(--oro2);align-self:center', testo: 'I tuoi leader:' }), ...mia.capi.map((id) => carta(id, { style: 'width:62px' }))]));
    return null;
  }
  if (d.k === 'draft' || d.k === 'mummia') {
    return el('div', { classe: 'azioni' }, [el('button', { classe: 'ok', disabled: sel < 0, testo: d.k === 'mummia' ? 'Mummifica questo leader' : 'Tieni questo leader', tocca: () => invia(d, [sel]) })]);
  }
  if (d.k === 'recluta') {
    const o = O[sel] || {};
    return el('div', { classe: 'azioni' }, [el('div', { classe: 'riga' }, [el('button', { testo: 'Nessuno', tocca: () => invia(d, [-1]) }),
      el('button', { classe: 'ok', disabled: sel < 0 || !o.c || !o.c.length, testo: 'Recluta subito', tocca: () => invia(d, [sel]) })])]);
  }
  if (sel < 0 || sel >= M.length) {
    return el('div', { classe: 'azioni' }, [el('button', { classe: 'blu', testo: 'Consiglio', tocca: () => { consiglioChiesto = true; manda('cons', {}); } })]);
  }
  const o = O[sel] || {};
  const B = [];
  if (leader) {
    if (o.c && o.c.length) B.push(el('button', { classe: 'ok', testo: o.m ? `Recluta (${o.m} ${o.m === 1 ? 'moneta' : 'monete'})` : 'Recluta gratis', tocca: () => invia(d, [0, sel, 0, 0, 0]) }));
  } else if (!o.doppia) {
    if (o.gratis) B.push(el('button', { classe: 'ok', testo: 'Costruisci gratis', tocca: () => invia(d, [0, sel, 0, 0, 0]) }));
    else if (o.c && o.c.length) {
      const ip = (pag[sel] || 0) % o.c.length;
      const p = o.c[ip];
      B.push(el('button', { classe: 'ok', testo: 'Costruisci' + testoPaga(p, o.m || 0, mia.i), tocca: () => invia(d, [0, sel, p[0], p[1], p[2] || 0]) }));
      if (o.c.length > 1) B.push(el('button', { testo: `Altro modo di pagare (${ip + 1} di ${o.c.length})`, tocca: () => { pag[sel] = ip + 1; disegna(); } }));
    }
    if (o.o) B.push(el('button', { classe: 'ok', testo: (TESTI.carte?.[M[sel]]?.[3] === 'nero') ? 'Costruisci gratis (Caligola)' : 'Costruisci gratis (Olimpia)', tocca: () => invia(d, [3, sel, 0, 0, 0]) }));
  }
  const NF = { rosso: 'rossa', giallo: 'gialla', blu: 'blu', verde: 'verde' };
  const colc = TESTI.carte?.[M[sel]]?.[3];
  if (o.cn && o.cn.length) {
    const p = o.cn[0];
    B.push(el('button', { classe: 'ok', testo: `Costruisci e flotta ${NF[colc]}` + testoPaga(p, o.nm || 0, mia.i), tocca: () => invia(d, [0, sel, p[0], p[1], p[2], 0, 0, 1]) }));
  }
  if (o.on && o.on.length) {
    const p = o.on[0];
    B.push(el('button', { classe: 'ok', testo: `Gratis e flotta ${NF[colc]}` + testoPaga(p, o.onm || 0, mia.i), tocca: () => invia(d, [3, sel, p[0], p[1], p[2], 0, 0, 1]) }));
  }
  if (o.cp && o.cp.length) {
    const p = o.cp[0];
    B.push(el('button', { classe: 'ok', testo: `Costruisci e partecipa al progetto` + testoPaga(p, o.cm || 0, mia.i), tocca: () => invia(d, [0, sel, p[0], p[1], p[2], 0, 1]) }));
  }
  const riga = [];
  const FF = o.ff && o.ff.length ? o.ff : (o.f && o.f.length ? [[stato.g[mia.i].fasi, o.f, []]] : []);
  FF.forEach((ff, q) => {
    const p = ff[1][0];
    let et = 'Meraviglia';
    if (ff[2] && ff[2].length) et = `Copia fase ${ff[2][1] + 1} di ${TESTI.mer?.[stato.g[ff[2][0]].mer] || ''}`;
    else if (FF.length > 1) et = `Fase ${ff[0] + 1}`;
    const b = el('button', { testo: et + testoPaga(p, 0, mia.i), tocca: () => invia(d, [1, sel, p[0], p[1], p[2] || 0, q]) });
    if (FF.length > 1) B.push(b); else riga.push(b);
    if (ff[3] && ff[3].length) {
      const pn = ff[3][0];
      B.push(el('button', { testo: `${FF.length > 1 ? 'Fase ' + (ff[0] + 1) : 'Fase'} e flotta` + testoPaga(pn, ff[4] || 0, mia.i), tocca: () => invia(d, [1, sel, pn[0], pn[1], pn[2], q, 0, 1]) }));
    }
  });
  riga.push(el('button', { testo: 'Vendi: +3', tocca: () => invia(d, [2, sel, 0, 0, 0]) }));
  if ((stato.esp || []).includes('armada') && (stato.g[mia.i].navi || [0, 0, 0, 0])[1] < 6 && d.k !== 'capo') B.push(el('button', { testo: 'Scarta: flotta gialla avanza', tocca: () => invia(d, [2, sel, 1]) }));
  if ((mia.tessere || []).length && d.k !== 'capo') riga.push(el('button', { testo: 'Tessera', tocca: () => { tessK = sel; disegna(); } }));
  B.push(el('div', { classe: 'riga' }, riga));
  return el('div', { classe: 'azioni' }, B);
}

// la città: plancia, risorse e carte per colore
function citta(c, j, alt) {
  const g = stato.g[j];
  c.appendChild(el('img', { classe: 'plancia', src: `img/meraviglie/${g.mer}_${g.lato ? 'b' : 'a'}.webp`, alt: TESTI.mer?.[g.mer] || '' }));
  if ((stato.esp || []).includes('armada')) {
    const X = [9, 35, 60, 85.5], Y = [89, 76, 62, 48, 34.5, 20.5, 7];
    const navi = (g.navi || [0, 0, 0, 0]).map((p, k) => el('span', { classe: 'nave f' + k, style: `left:${X[k]}%;top:${Y[Math.min(p, 6)]}%` }));
    const isole = (g.isole || []).map((id) => el('img', { classe: 'isoletta', src: `img/isole/${id}.webp`, tocca: () => avviso(((TESTI.isole || {})[id] || []).join(': ')) }));
    c.appendChild(el('div', { classe: 'armada' }, [el('div', { classe: 'cantiere' }, [el('img', { src: `img/cantieri/${g.cantiere || 0}.webp` }), ...navi]),
      el('div', { classe: 'piccola' }, [document.createTextNode(`Forza navale ${g.forza_navale || 0}, livello commerciale ${g.livello || 0}`), el('div', {}, isole)])]));
  }
  const fasi = el('div', { classe: 'prod' }, [document.createTextNode(`Fasi costruite: ${g.fasi}   `)]);
  for (const f of g.prod || []) {
    const s = el('span', { classe: f[0].length > 1 ? 'scelta' : '' }, [...f[0]].map((r) => icona(r)));
    fasi.appendChild(s);
  }
  c.appendChild(fasi);
  const per = {};
  for (const id of g.carte) { const k = TESTI.carte?.[id]?.[3] || 'marrone'; (per[k] = per[k] || []).push(id); }
  const usati = ORDINE.filter((k) => per[k]);
  if (!usati.length) { c.appendChild(el('div', { classe: 'nota piccola', testo: 'Nessun edificio, per ora.' })); return; }
  const W = Math.min(620, window.innerWidth) - 16;
  const cw = Math.min((W - 6 * 5) / Math.max(usati.length, 5), 110);
  const ch = cw * 801 / 520;
  const maxn = Math.max(...usati.map((k) => per[k].length));
  const fascia = Math.min(ch * 0.26, (alt - ch) / Math.max(maxn - 1, 1));
  c.appendChild(el('div', { classe: 'pile', style: `height:${ch + fascia * (maxn - 1)}px` }, usati.map((k) => el('div', { classe: 'pila', style: `width:${cw}px;height:${ch + fascia * (per[k].length - 1)}px` },
    per[k].map((id, n) => carta(id, { style: `top:${n * fascia}px;width:${cw}px` }))))));
}
function corpoCitta(c, i) {
  const W = Math.min(620, window.innerWidth) - 16;
  citta(c, i, window.innerHeight - 200 - W / 2.27);
}
function corpoVicini(c, i0) {
  if (chi < 0 || chi >= stato.g.length) chi = (i0 + 1) % stato.g.length;
  const n = stato.g.length;
  c.appendChild(el('div', { classe: 'facce' }, stato.g.map((g, i) => volto(g, { classe: i === chi ? 'qui2' : '', tocca: () => { chi = i; disegna(); } }))));
  const g = stato.g[chi];
  const dove = chi === (i0 + 1) % n ? ' (a sinistra)' : (chi === (i0 + n - 1) % n ? ' (a destra)' : (chi === i0 ? ' (tu)' : ''));
  c.appendChild(el('div', { classe: 'titoletto', style: 'color:var(--oro2);text-align:center' }, [document.createTextNode(g.nome + dove + '  '), ris('moneta', g.monete), document.createTextNode(' '), ris('scudo', g.scudi)]));
  const W = Math.min(620, window.innerWidth) - 16;
  citta(c, chi, window.innerHeight - 290 - W / 2.27);
}
function paginaFine(mia) {
  const P = stato.punti;
  const cl = stato.classifica;
  const pos = cl.indexOf(mia.i) + 1;
  app.appendChild(el('div', { classe: 'cosa', testo: pos === 1 ? 'Hai vinto! La tua civiltà è la più grande.' : `Sei ${pos}° su ${stato.g.length}. Vince ${stato.g[cl[0]].nome}.` }));
  const c = el('div', { classe: 'corpo' });
  const righe = [['', ''], ['Militari', 'mil'], ['Tesoro', 'oro'], ['Meraviglia', 'mer'], ['Civili', 'blu'], ['Commercio', 'giallo'], ['Scienza', 'verde'], ['Gilde', 'viola']];
  if ((stato.esp || []).includes('cities')) righe.push(['Città', 'nero']);
  if ((stato.esp || []).includes('leaders')) righe.push(['Leader', 'bianco']);
  if ((stato.esp || []).includes('torre') || (stato.esp || []).includes('progetti')) righe.push(['Babele', 'babel']);
  if ((stato.esp || []).includes('armada')) righe.push(['Armada', 'armada']);
  righe.push(['Totale', 'tot']);
  const t = el('table', {});
  t.appendChild(el('tr', {}, [el('th', { testo: '' }), ...cl.map((i) => el('th', { testo: stato.g[i].nome.slice(0, 8) }))]));
  for (const [n, k] of righe.slice(1)) t.appendChild(el('tr', { classe: k === 'tot' ? 'io' : '' }, [el('td', { testo: n }), ...cl.map((i) => el('td', { testo: String(P[i][k]) }))]));
  c.appendChild(t);
  app.appendChild(c);
}

if (codice.length === 4 && nome.trim()) entra();
disegna();
