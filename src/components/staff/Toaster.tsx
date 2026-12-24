import { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import type { ToastItem } from './toast';

type Item = ToastItem & { id: number };
const icon = { ok: '✅', warn: '⚠️', bad: '⛔' };

export default function Toaster({ initial }: { initial?: ToastItem | null }) {
  const [items, setItems] = useState<Item[]>([]);
  const remove = (id: number) => setItems((xs) => xs.filter((x) => x.id !== id));
  const push = (t: ToastItem) => {
    const id = Date.now() + Math.random();
    // A newer result replaces an old warning, and at most two stay, so they never pile up over the buttons on a phone.
    setItems((xs) => [...xs.filter((x) => !x.sticky).slice(-1), { ...t, id }]);
    if (!t.sticky) setTimeout(() => remove(id), t.action ? 8000 : 4500);
  };
  useEffect(() => {
    if (initial) push(initial);
    const on = (e: Event) => push((e as CustomEvent<ToastItem>).detail);
    window.addEventListener('ss-toast', on);
    return () => window.removeEventListener('ss-toast', on);
  }, []);
  return (
    <div className="toasts" role="status" aria-live="polite">
      <AnimatePresence>
        {items.map((t) => (
          <motion.div key={t.id} className="toast" layout
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, transition: { duration: 0.2 } }}
            transition={{ duration: 0.25 }}>
            <span className="t-ico">{icon[t.kind]}</span>
            <span className="grow">{t.text}</span>
            {t.action && <button type="button" onClick={() => { t.action!.run(); remove(t.id); }}>{t.action.label}</button>}
            <button type="button" aria-label="Dismiss" onClick={() => remove(t.id)} style={{ textDecoration: 'none' }}>✕</button>
          </motion.div>
        ))}
      </AnimatePresence>
    </div>
  );
}
