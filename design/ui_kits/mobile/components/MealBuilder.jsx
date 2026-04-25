// MealBuilder.jsx — Meals list + builder.

function MealsList({ meals, onOpen, onNew }) {
  return (
    <div style={{ background: NS.paper50, minHeight: '100%', paddingBottom: 120 }}>
      <Header title="Meals" left={<Icon name="dots-three" size={22} color={NS.ink700} />} right={<div onClick={onNew} style={{ cursor: 'pointer' }}><Icon name="plus" size={22} color={NS.moss700} /></div>} />
      <div style={{ padding: '12px 20px' }}>
        {meals.map((m, i) => (
          <div key={m.id} onClick={() => onOpen(m)} style={{ marginBottom: 12 }}>
            <Card>
              <div style={{ display: 'flex', alignItems: 'center' }}>
                <div style={{ flex: 1 }}>
                  <div style={{ fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600, color: NS.ink900 }}>{m.name}</div>
                  <div style={{ fontFamily: NS.fontUI, fontSize: 13, color: NS.ink500, marginTop: 3 }}>{m.count} foods</div>
                  <div style={{ display: 'flex', gap: 6, marginTop: 10, flexWrap: 'wrap' }}>
                    <Chip tone="protein">P {m.p}g</Chip>
                    <Chip tone="carbs">C {m.c}g</Chip>
                    <Chip tone="fats">F {m.f}g</Chip>
                  </div>
                </div>
                <div style={{ textAlign: 'right', marginLeft: 12 }}>
                  <div style={{ fontFamily: NS.fontMono, fontSize: 22, fontWeight: 500, color: NS.ink900 }}>{m.kcal}</div>
                  <div style={{ fontFamily: NS.fontUI, fontSize: 10, color: NS.ink500, textTransform: 'uppercase', letterSpacing: 1 }}>kcal</div>
                </div>
              </div>
            </Card>
          </div>
        ))}
      </div>
    </div>
  );
}

function MealBuilder({ meal, onBack, onSave }) {
  const [name, setName] = React.useState(meal.name);
  const [components, setComponents] = React.useState(meal.components);
  const totals = components.reduce((a, c) => ({
    k: a.k + c.kcal * c.mult, p: a.p + c.p * c.mult, cb: a.cb + c.c * c.mult, f: a.f + c.f * c.mult,
  }), { k: 0, p: 0, cb: 0, f: 0 });
  const setMult = (idx, mult) => setComponents(cs => cs.map((c, i) => i === idx ? { ...c, mult } : c));

  return (
    <div style={{ background: NS.paper50, minHeight: '100%', paddingBottom: 200 }}>
      <Header title="Edit meal" left={<div onClick={onBack} style={{ cursor: 'pointer' }}><Icon name="arrow-left" size={22} color={NS.ink900} /></div>} right={<div onClick={() => onSave({ ...meal, name, components })} style={{ fontFamily: NS.fontUI, fontSize: 14, fontWeight: 600, color: NS.moss700, cursor: 'pointer' }}>Save</div>} />
      <div style={{ padding: '14px 20px' }}>
        <Field label="Meal name" value={name} onChange={setName} />
      </div>
      <div style={{ padding: '0 20px' }}>
        <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.ink500, letterSpacing: 2, textTransform: 'uppercase', margin: '12px 0 8px' }}>Components</div>
        {components.map((c, i) => (
          <div key={i} style={{ display: 'flex', alignItems: 'center', padding: '12px 0', borderBottom: `1px solid ${NS.paper200}` }}>
            <div style={{ flex: 1 }}>
              <div style={{ fontFamily: NS.fontUI, fontSize: 14.5, fontWeight: 600, color: NS.ink900 }}>{c.name}</div>
              <div style={{ fontFamily: NS.fontUI, fontSize: 12.5, color: NS.ink500, marginTop: 2 }}>{c.serving} · {c.kcal} kcal</div>
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginLeft: 10 }}>
              <div onClick={() => setMult(i, Math.max(0.25, +(c.mult - 0.25).toFixed(2)))} style={{ width: 28, height: 28, borderRadius: 999, background: NS.paper100, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}><Icon name="minus" size={14} color={NS.ink900} /></div>
              <div style={{ fontFamily: NS.fontMono, fontSize: 14, fontWeight: 600, minWidth: 40, textAlign: 'center', color: NS.ink900 }}>×{c.mult}</div>
              <div onClick={() => setMult(i, +(c.mult + 0.25).toFixed(2))} style={{ width: 28, height: 28, borderRadius: 999, background: NS.paper100, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}><Icon name="plus" size={14} color={NS.ink900} /></div>
            </div>
          </div>
        ))}
        <div style={{ padding: '14px 0' }}>
          <Button variant="secondary" icon="plus" size="sm">Add a food</Button>
        </div>
      </div>
      {/* Totals bar */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: '14px 20px 26px', background: NS.surface, boxShadow: NS.shadow3, borderTop: `2px solid ${NS.ink900}` }}>
        <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between' }}>
          <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.ink500, letterSpacing: 2, textTransform: 'uppercase' }}>Total</div>
          <div style={{ fontFamily: NS.fontMono, fontSize: 28, fontWeight: 500, color: NS.ink900 }}>{Math.round(totals.k)} <span style={{ fontFamily: NS.fontUI, fontSize: 12, color: NS.ink500, letterSpacing: 1 }}>KCAL</span></div>
        </div>
        <div style={{ display: 'flex', gap: 8, marginTop: 10 }}>
          <Chip tone="protein">Protein {totals.p.toFixed(0)} g</Chip>
          <Chip tone="carbs">Carbs {totals.cb.toFixed(0)} g</Chip>
          <Chip tone="fats">Fats {totals.f.toFixed(0)} g</Chip>
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { MealsList, MealBuilder });
