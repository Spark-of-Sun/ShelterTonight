import { useEffect, useRef } from 'react';
import { animate, motion } from 'motion/react';

type Stat = { label: string; value: number; icon: string; hint?: string; tone?: 'ok' | 'warn' | 'bad' | 'pri' | 'vio'; suffix?: string };
const toneColor = { ok: 'var(--teal)', warn: 'var(--amber)', bad: 'var(--red)', pri: 'var(--primary)', vio: 'var(--violet)' };

function CountUp({ to, suffix = '' }: { to: number; suffix?: string }) {
  const ref = useRef<HTMLSpanElement>(null);
  useEffect(() => {
    const c = animate(0, to, { duration: 1.4, ease: [0.16, 1, 0.3, 1], onUpdate: (v) => { if (ref.current) ref.current.textContent = Math.round(v) + suffix; } });
    return () => c.stop();
  }, [to]);
  return <span ref={ref}>0{suffix}</span>;
}

export default function StatCards({ items }: { items: Stat[] }) {
  return (
    <div className="grid cols-4" style={{ marginBottom: '1.25rem' }}>
      {items.map((s, i) => (
        <motion.div key={s.label} className="card stat lift"
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.4, delay: i * 0.06 }}
          >
          <div className="ico" aria-hidden="true">{s.icon}</div>
          <div className="k">{s.label}</div>
          <div className="v" style={{ color: toneColor[s.tone ?? 'pri'] }}><CountUp to={s.value} suffix={s.suffix} /></div>
          {s.hint && <div className="muted small">{s.hint}</div>}
        </motion.div>
      ))}
    </div>
  );
}
