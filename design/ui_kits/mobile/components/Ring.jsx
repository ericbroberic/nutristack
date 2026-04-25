// Ring.jsx — single-ring calorie meter. P/C/F segments are each macro's
// share of CONSUMED kcal (P & C: 4kcal/g, F: 9kcal/g), drawn in order
// protein → carbs → fats around the ring. The unconsumed remainder to
// the daily target shows as a muted track color.

function Ring({ size = 200, target = 2200, protein = { v: 132 }, carbs = { v: 186 }, fats = { v: 58 } }) {
  const cx = size / 2, cy = size / 2;
  const r = size * 0.42;
  const sw = size * 0.08;
  const circ = 2 * Math.PI * r;

  const pKcal = protein.v * 4;
  const cKcal = carbs.v   * 4;
  const fKcal = fats.v    * 9;
  const totalKcal = pKcal + cKcal + fKcal;
  const denom = Math.max(totalKcal, target);

  // Each macro's slice of the full ring, scaled to target-or-consumed (whichever is larger)
  const frac = (kcal) => kcal / denom;
  const segs = [
    { color: NS.protein, len: circ * frac(pKcal) },
    { color: NS.carbs,   len: circ * frac(cKcal) },
    { color: NS.fats,    len: circ * frac(fKcal) },
  ];

  // Accumulate offsets for concatenated arcs
  let offset = 0;
  const arcs = segs.map((s, i) => {
    const el = {
      color: s.color,
      dasharray: `${s.len} ${circ - s.len}`,
      dashoffset: -offset,
    };
    offset += s.len;
    return el;
  });

  const pctOfTarget = Math.round((totalKcal / target) * 100);

  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`}>
      <g transform={`rotate(-90 ${cx} ${cy})`}>
        {/* Track */}
        <circle cx={cx} cy={cy} r={r} fill="none"
                stroke={NS.paper200} strokeWidth={sw} />
        {/* Macro arcs, butted end-to-end */}
        {arcs.map((a, i) => (
          <circle key={i} cx={cx} cy={cy} r={r} fill="none"
                  stroke={a.color} strokeWidth={sw}
                  strokeDasharray={a.dasharray} strokeDashoffset={a.dashoffset} />
        ))}
      </g>
      <text x={cx} y={cy - size * 0.02} textAnchor="middle"
            fontFamily={NS.fontMono} fontSize={size * 0.19} fontWeight={500}
            fill={NS.ink900} style={{ fontFeatureSettings: "'tnum' 1" }}>
        {Math.round(totalKcal).toLocaleString()}
      </text>
      <text x={cx} y={cy + size * 0.11} textAnchor="middle"
            fontFamily={NS.fontUI} fontSize={size * 0.058} fill={NS.ink500}
            letterSpacing={1.4}>
        {`KCAL · ${pctOfTarget}% OF ${target.toLocaleString()}`}
      </text>
    </svg>
  );
}
Object.assign(window, { Ring });
