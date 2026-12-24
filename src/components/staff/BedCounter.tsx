// Bed counter for a shelter manager. The buttons change the number on screen; Save shows it to visitors.
import { useEffect, useRef, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import { FRESH_FOR, HIDE_AFTER } from '../../lib/limits';
import { toast } from './toast';

type Props = { shelter: string; grp: string; label: string; capacity: number; unit: string; free: number; version: number; updatedAt: string | null; by: string | null };

function fresh(at: string | null) {
  if (!at) return { cls: 'bad', text: 'Never updated: hidden from visitors' };
  const m = Math.round((Date.now() - new Date(at).getTime()) / 60000);
  const age = m < 60 ? `${m} min ago` : `${Math.round(m / 60)} h ago`;
  if (m < FRESH_FOR * 60) return { cls: 'ok', text: `Confirmed · ${age}` };
  if (m <= HIDE_AFTER * 60) return { cls: 'warn', text: `Visitors see "Call first" · ${age}` };
  return { cls: 'bad', text: `Too old, hidden from visitors · ${age}` };
}

export default function BedCounter(p: Props) {
  const [saved, setSaved] = useState({ free: p.free, version: p.version });   // what visitors see
  const [free, setFree] = useState(p.free);                                   // what the manager is choosing
  const [exact, setExact] = useState(String(p.free));
  const [at, setAt] = useState(p.updatedAt);
  const [by, setBy] = useState(p.by);
  const [dir, setDir] = useState(1);
  const [saving, setSaving] = useState(false);
  const [, tick] = useState(0);
  const bad = exact === '' || !Number.isInteger(Number(exact)) || Number(exact) < 0 || Number(exact) > p.capacity;
  const changed = bad || free !== saved.free;
  const open = useRef(false);   // for the page-level checks below
  open.current = changed || saving;

  useEffect(() => {
    const t = setInterval(() => tick((n) => n + 1), 30000);
    const leave = (e: BeforeUnloadEvent) => { if (open.current) e.preventDefault(); };
    // "Update status" says the saved numbers are right, so a new number must be saved or cancelled first.
    const status = (e: SubmitEvent) => {
      const form = e.target as HTMLFormElement;
      if (!open.current || !form.matches('.still') || new FormData(form).get('shelter') !== p.shelter) return;
      e.preventDefault(); e.stopImmediatePropagation();
      toast({ kind: 'warn', text: `${p.label}: save or cancel your new number first.` });
    };
    window.addEventListener('beforeunload', leave); document.addEventListener('submit', status, true);
    return () => { clearInterval(t); window.removeEventListener('beforeunload', leave); document.removeEventListener('submit', status, true); };
  }, []);

  /** Changes the number on this screen only. Visitors see it after Save. */
  function pick(n: number) {
    const v = Math.min(p.capacity, Math.max(0, n));
    setDir(v >= free ? 1 : -1); setFree(v); setExact(String(v));
    if (navigator.vibrate) navigator.vibrate(15);
  }
  function type(text: string) {
    setExact(text);
    const n = Number(text);
    if (text !== '' && Number.isInteger(n) && n >= 0 && n <= p.capacity) { setDir(n >= free ? 1 : -1); setFree(n); }
  }

  async function save(value: number, base: { free: number; version: number }) {
    if (saving) return;
    setSaving(true);
    try {
      const r = await fetch('/dash/api/bed', { method: 'POST', headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ shelter: p.shelter, grp: p.grp, value, version: base.version, force: false }) });
      if (r.redirected || r.status === 401) { toast({ kind: 'bad', text: 'Not saved: your session ended. Please sign in again.', sticky: true }); return; }
      const d = await r.json();
      if (d.result === 'error') throw new Error('server');
      if (d.result === 'ok') {
        const now = { free: d.free_count, version: d.version };
        setSaved(now); setFree(now.free); setExact(String(now.free)); setAt(new Date().toISOString()); setBy('you');
        toast({ kind: 'ok', text: `Saved. ${p.label}: ${now.free} free (was ${base.free}).`, action: base.free === now.free ? undefined : { label: 'Undo', run: () => save(base.free, now) } });
      } else if (d.result === 'conflict') {
        setSaved({ free: d.free_count, version: d.version }); setAt(d.updated_at); setBy(d.updated_by_name ?? null);
        toast({ kind: 'warn', sticky: true, text: `Not saved: ${p.label} was just set to ${d.free_count} on another device. Check your number, then press Save again.` });
      } else {
        toast({ kind: 'bad', text: d.result === 'invalid' ? `Must be between 0 and ${d.capacity ?? p.capacity}. Ask your admin to change capacity.` : 'Not saved: you no longer manage this shelter.' });
      }
    } catch {
      toast({ kind: 'bad', sticky: true, text: 'Not saved: no connection. Your number is still here. Press Save again.' });
    } finally { setSaving(false); }
  }

  const f = fresh(at);
  const pct = p.capacity ? Math.round((free / p.capacity) * 100) : 0;
  return (
    <div className="counter">
      <div>
        <div className="row" style={{ gap: '.75rem' }}>
          <div className="ring" style={{ background: `conic-gradient(${free === 0 ? 'var(--red)' : 'var(--teal)'} ${pct}%, var(--line) 0)` }}><b>{pct}%</b></div>
          <div>
            <div style={{ fontWeight: 800 }}>{p.label}</div>
            <div style={{ overflow: 'hidden', height: '3rem' }}>
              <AnimatePresence mode="popLayout" initial={false}>
                <motion.span key={free} className="num" style={{ color: free === 0 ? 'var(--red)' : 'var(--ink)' }}
                  initial={{ y: dir * 50, opacity: 0, scale: 0.6 }} animate={{ y: 0, opacity: 1, scale: 1 }} exit={{ y: dir * -50, opacity: 0, scale: 0.6 }}
                  transition={{ type: 'spring', stiffness: 500, damping: 28 }}>{free}</motion.span>
              </AnimatePresence>
              <span className="muted" style={{ fontWeight: 800, marginLeft: '.4rem' }}>/ {p.capacity} {p.unit} free</span>
            </div>
          </div>
        </div>
        <div style={{ marginTop: '.5rem' }}><span className={`pill ${f.cls}`}>{f.text}</span>{by && <span className="muted small"> · last by {by}</span>}</div>
        <form className="row" style={{ marginTop: '.6rem' }} onSubmit={(e) => { e.preventDefault(); if (changed && !bad) save(free, saved); }}>
          <label className="small muted" htmlFor={`x-${p.shelter}-${p.grp}`}>Or type it</label>
          <input id={`x-${p.shelter}-${p.grp}`} type="number" min={0} max={p.capacity} value={exact} aria-invalid={bad} disabled={saving} onChange={(e) => type(e.target.value)} style={{ width: '6rem', minHeight: 38 }} />
        </form>
      </div>
      <div className="ctl">
        <motion.button whileTap={{ scale: 0.9 }} className="btn ghost" type="button" disabled={saving || free <= 0} aria-label={`One fewer of the ${p.unit} free for ${p.grp}`} onClick={() => pick(free - 1)}>−</motion.button>
        <motion.button whileTap={{ scale: 0.9 }} className="btn teal" type="button" disabled={saving || free >= p.capacity} aria-label={`One more of the ${p.unit} free for ${p.grp}`} onClick={() => pick(free + 1)}>+</motion.button>
        <motion.button whileTap={{ scale: 0.92 }} className="btn danger" type="button" disabled={saving || (free === 0 && !bad)} style={{ fontSize: '1rem', width: 'auto', padding: '0 1rem' }} onClick={() => pick(0)}>⛔ Full</motion.button>
      </div>
      {changed && (
        <div className="unsaved" role="status">
          <span className="grow">{bad ? <strong>Type a number from 0 to {p.capacity}.</strong>
            : <><strong>Not saved yet: {saved.free} → {free}</strong><br /><span className="small">Visitors still see {saved.free}.</span></>}</span>
          <button className="btn ghost" type="button" disabled={saving} onClick={() => pick(saved.free)}>Cancel</button>
          <button className="btn" type="button" disabled={saving || bad} onClick={() => save(free, saved)}>{saving ? 'Saving…' : '💾 Save and update'}</button>
        </div>
      )}
    </div>
  );
}
