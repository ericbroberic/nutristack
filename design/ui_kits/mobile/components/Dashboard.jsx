// Dashboard.jsx — Today view: hero ring card + planned slots list.

function Dashboard({ log, onOpenSlot, onAddEntry, dark, onToggleDark }) {
  const consumed = log.filter(e => e.checked);
  const totals = consumed.reduce((acc, e) => ({
    kcal: acc.kcal + e.kcal, p: acc.p + e.p, c: acc.c + e.c, f: acc.f + e.f,
  }), { kcal: 0, p: 0, c: 0, f: 0 });

  return (
    <div style={{ padding: '0 20px 120px', background: NS.paper50, minHeight: '100%' }}>
      <div style={{ padding: '56px 0 14px', display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: 12 }}>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.ink500, letterSpacing: 2, textTransform: 'uppercase' }}>Today · Fri 24 Apr</div>
          <h1 style={{ margin: '4px 0 0', fontFamily: NS.fontDisplay, fontSize: 28, fontWeight: 500, letterSpacing: '-0.015em', color: NS.ink900, fontVariationSettings: "'opsz' 96", whiteSpace: 'nowrap' }}>{dark ? 'Good evening' : 'Good morning'}</h1>
          <div style={{ marginTop: 6 }}><Chip tone="plan"><Icon name="calendar-blank" size={12} color={NS.moss900} />&nbsp;Mon–Fri plan</Chip></div>
        </div>
        <div onClick={onToggleDark} style={{
          width: 40, height: 40, borderRadius: 999, background: NS.surface,
          boxShadow: NS.hairline, display: 'flex', alignItems: 'center', justifyContent: 'center',
          cursor: 'pointer', marginTop: 18, flexShrink: 0,
        }}>
          <Icon name={dark ? 'sun' : 'moon'} size={18} color={NS.ink700} />
        </div>
      </div>

      <Card hero>
        <div style={{ display: 'flex', gap: 18, alignItems: 'center' }}>
          <Ring size={168} target={2200} protein={{ v: totals.p }} carbs={{ v: totals.c }} fats={{ v: totals.f }} />
          <div style={{ flex: 1, display: 'flex', flexDirection: 'column', gap: 10 }}>
            <MacroRow color={NS.protein} label="Protein" value={totals.p} target={150} unit="g" />
            <MacroRow color={NS.carbs}   label="Carbs"   value={totals.c} target={240} unit="g" />
            <MacroRow color={NS.fats}    label="Fats"    value={totals.f} target={80}  unit="g" />
          </div>
        </div>
      </Card>

      <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between', margin: '22px 0 8px' }}>
        <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.ink500, letterSpacing: 2, textTransform: 'uppercase' }}>Planned today</div>
        <div onClick={onAddEntry} style={{ fontFamily: NS.fontUI, fontSize: 13, color: NS.moss700, fontWeight: 600, cursor: 'pointer' }}>+ Add entry</div>
      </div>

      <div>
        {log.map((e, i) => (
          <SlotRow key={e.id} entry={e} onTap={() => onOpenSlot(e)} isLast={i === log.length - 1} />
        ))}
      </div>
    </div>
  );
}

function MacroRow({ color, label, value, target, unit }) {
  const pct = Math.min(100, Math.round((value / target) * 100));
  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline' }}>
        <span style={{ fontFamily: NS.fontUI, fontSize: 13, fontWeight: 600, color }}>{label}</span>
        <span style={{ fontFamily: NS.fontMono, fontSize: 13, color: NS.ink700, fontFeatureSettings: "'tnum' 1" }}>{value} / {target}{unit}</span>
      </div>
      <div style={{ height: 4, background: NS.paper200, borderRadius: 2, marginTop: 4 }}>
        <div style={{ height: 4, width: `${pct}%`, background: color, borderRadius: 2 }} />
      </div>
    </div>
  );
}

function SlotRow({ entry, onTap, isLast }) {
  const checked = entry.checked;
  return (
    <div onClick={onTap} style={{
      display: 'flex', alignItems: 'center', padding: '14px 2px',
      borderBottom: isLast ? 'none' : `1px solid ${NS.paper200}`, cursor: 'pointer',
    }}>
      <div style={{
        width: 44, height: 44, borderRadius: 8,
        background: checked ? NS.moss100 : NS.paper100,
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <Icon name={entry.type === 'meal' ? 'bowl-food' : 'carrot'} size={22} color={checked ? NS.moss700 : NS.ink500} />
      </div>
      <div style={{ marginLeft: 12, flex: 1 }}>
        <div style={{ fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600, color: checked ? NS.ink900 : NS.ink700 }}>{entry.name}</div>
        <div style={{ fontFamily: NS.fontUI, fontSize: 12.5, color: NS.ink500, marginTop: 2 }}>
          {entry.slot} · {entry.time}{!checked && ' · planned'}
        </div>
      </div>
      <div style={{ textAlign: 'right', opacity: checked ? 1 : 0.55, marginRight: 10 }}>
        <div style={{ fontFamily: NS.fontMono, fontSize: 17, fontWeight: 500, color: NS.ink900 }}>{entry.kcal}</div>
        <div style={{ fontFamily: NS.fontUI, fontSize: 10, color: NS.ink500, textTransform: 'uppercase', letterSpacing: 1 }}>kcal</div>
      </div>
      <Icon name={checked ? 'check-circle' : 'circle'} size={24} color={checked ? NS.ok : NS.ink300} />
    </div>
  );
}

Object.assign(window, { Dashboard });
