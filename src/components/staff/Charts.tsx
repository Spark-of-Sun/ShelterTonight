import { Bar, BarChart, Cell, Legend, Pie, PieChart, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { motion } from 'motion/react';

type Occ = { name: string; free: number; taken: number; unit: string };
type Fresh = { confirmed: number; callFirst: number; hidden: number };
const tick = { fill: '#6b5a4e', fontSize: 12, fontWeight: 700 };
const tip = { contentStyle: { borderRadius: 14, border: 'none', boxShadow: '0 12px 30px rgba(0,0,0,.18)', fontWeight: 700 } };

export default function Charts({ occupancy, fresh }: { occupancy: Occ[]; fresh: Fresh }) {
  const pie = [
    { name: 'Confirmed (<4h)', value: fresh.confirmed, c: '#0f6e62' },
    { name: 'Call first (4–24h)', value: fresh.callFirst, c: '#e39a1f' },
    { name: 'Hidden (>24h)', value: fresh.hidden, c: '#e04654' },
  ];
  const height = Math.max(220, occupancy.length * 46);
  return (
    <div className="grid cols-2" style={{ marginBottom: '1.25rem' }}>
      <motion.div className="card" initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: 0.2 }}>
        <h2>🛏️ Beds right now</h2>
        <ResponsiveContainer width="100%" height={height}>
          <BarChart data={occupancy} layout="vertical" margin={{ left: 10, right: 10 }} barCategoryGap={10}>
            <XAxis type="number" tick={tick} axisLine={false} tickLine={false} allowDecimals={false} />
            <YAxis type="category" dataKey="name" tick={tick} width={150} axisLine={false} tickLine={false} />
            <Tooltip {...tip} cursor={{ fill: 'rgba(238,120,0,.08)' }} />
            <Legend wrapperStyle={{ fontWeight: 700, fontSize: 13 }} />
            <Bar dataKey="free" name="Free" stackId="a" fill="#0f6e62" radius={[8, 0, 0, 8]} animationDuration={1400} />
            <Bar dataKey="taken" name="Taken" stackId="a" fill="#e04654" radius={[0, 8, 8, 0]} animationDuration={1400} animationBegin={300} />
          </BarChart>
        </ResponsiveContainer>
      </motion.div>
      <motion.div className="card" initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: 0.3 }}>
        <h2>⏱️ How fresh the counts are</h2>
        <ResponsiveContainer width="100%" height={260}>
          <PieChart>
            <Pie data={pie} dataKey="value" nameKey="name" innerRadius={62} outerRadius={100} paddingAngle={4} cornerRadius={8} animationDuration={1500} startAngle={90} endAngle={-270}>
              {pie.map((p) => <Cell key={p.name} fill={p.c} stroke="none" />)}
            </Pie>
            <Tooltip {...tip} />
            <Legend wrapperStyle={{ fontWeight: 700, fontSize: 13 }} />
          </PieChart>
        </ResponsiveContainer>
        <p className="muted small" style={{ margin: 0 }}>Visitors see "Call to check" instead of a number once a count is over 24 hours old.</p>
      </motion.div>
    </div>
  );
}
