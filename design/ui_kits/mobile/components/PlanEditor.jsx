// PlanEditor.jsx — edit a meal plan: schedule + slot list with time + meal/food picker.

function PlanEditor({ plan, onBack, onSave }) {
  const [name, setName] = React.useState(plan.name);
  const [schedType, setSchedType] = React.useState(plan.schedule_type || 'recurring_weekly');
  const [activeDays, setActiveDays] = React.useState(plan.active_days || ['Mon','Tue','Wed','Thu','Fri']);
  const [slots, setSlots] = React.useState(plan.editorSlots || [
    { id: 1, label: 'Breakfast',   hour: 8,  min: 0,  target: 'Morning yogurt stack', kcal: 405 },
    { id: 2, label: 'Mid-morning', hour: 10, min: 30, target: 'Greek yogurt, plain',  kcal: 120 },
    { id: 3, label: 'Lunch',       hour: 13, min: 0,  target: 'Ground turkey bowl',   kcal: 520 },
    { id: 4, label: 'Snack',       hour: 16, min: 0,  target: 'Almond butter',        kcal: 200 },
    { id: 5, label: 'Dinner',      hour: 19, min: 0,  target: 'Chicken & rice',       kcal: 610 },
  ]);

  const DAYS = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
  const toggleDay = (d) => setActiveDays(dd => dd.includes(d) ? dd.filter(x => x !== d) : [...dd, d]);
  const fmt = (h, m) => `${((h + 11) % 12) + 1}:${String(m).padStart(2,'0')} ${h < 12 ? 'AM' : 'PM'}`;
  const totalKcal = slots.reduce((a, s) => a + s.kcal, 0);

  return (
    <div style={{ background: NS.t('paper50'), minHeight: '100%', paddingBottom: 180 }}>
      <Header title="Edit plan"
        left={<div onClick={onBack} style={{ cursor: 'pointer' }}><Icon name="arrow-left" size={22} color={NS.t('ink900')} /></div>}
        right={<div onClick={() => onSave({ ...plan, name, schedule_type: schedType, active_days: activeDays, editorSlots: slots })} style={{ fontFamily: NS.fontUI, fontSize: 14, fontWeight: 600, color: NS.t('moss700'), cursor: 'pointer' }}>Save</div>} />
      <div style={{ padding: '14px 20px' }}>
        <Field label="Plan name" value={name} onChange={setName} />
      </div>

      <div style={{ padding: '12px 20px' }}>
        <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.t('ink500'), letterSpacing: 2, textTransform: 'uppercase', marginBottom: 8 }}>Schedule</div>
        <div style={{ display: 'flex', gap: 6, background: NS.t('paper100'), padding: 4, borderRadius: 10 }}>
          {[['recurring_weekly','Recurring'], ['date_range','Date range']].map(([k, lbl]) => (
            <div key={k} onClick={() => setSchedType(k)} style={{
              flex: 1, textAlign: 'center', padding: '8px 10px', borderRadius: 8,
              background: schedType === k ? NS.t('surface') : 'transparent',
              boxShadow: schedType === k ? NS.hairline : 'none',
              fontFamily: NS.fontUI, fontSize: 13, fontWeight: 600,
              color: schedType === k ? NS.t('ink900') : NS.t('ink500'),
              cursor: 'pointer',
            }}>{lbl}</div>
          ))}
        </div>
        {schedType === 'recurring_weekly' ? (
          <div style={{ display: 'flex', gap: 6, marginTop: 12 }}>
            {DAYS.map(d => {
              const on = activeDays.includes(d);
              return (
                <div key={d} onClick={() => toggleDay(d)} style={{
                  flex: 1, padding: '10px 0', textAlign: 'center', borderRadius: 10,
                  background: on ? NS.t('moss700') : NS.t('surface'),
                  color: on ? NS.t('fgOnBrand') : NS.t('ink700'),
                  boxShadow: on ? NS.shadow2 : NS.hairline,
                  fontFamily: NS.fontUI, fontSize: 12, fontWeight: 600, cursor: 'pointer',
                }}>{d}</div>
              );
            })}
          </div>
        ) : (
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10, marginTop: 12 }}>
            <Field label="Start date" value="Apr 1" />
            <Field label="End date"   value="Apr 30" />
          </div>
        )}
      </div>

      <div style={{ padding: '16px 20px 0' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
          <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.t('ink500'), letterSpacing: 2, textTransform: 'uppercase' }}>Slots</div>
          <div style={{ fontFamily: NS.fontUI, fontSize: 13, fontWeight: 600, color: NS.t('moss700'), cursor: 'pointer' }}>+ Add slot</div>
        </div>
        {slots.map((s, i) => (
          <div key={s.id} style={{
            display: 'flex', alignItems: 'center', gap: 12,
            padding: '12px 14px', marginBottom: 8,
            background: NS.t('surface'), borderRadius: 12, boxShadow: `${NS.shadow1}, ${NS.hairline}`,
          }}>
            <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', minWidth: 58 }}>
              <div style={{ fontFamily: NS.fontMono, fontSize: 15, fontWeight: 600, color: NS.t('ink900') }}>{fmt(s.hour, s.min).split(' ')[0]}</div>
              <div style={{ fontFamily: NS.fontUI, fontSize: 10, color: NS.t('ink500'), letterSpacing: 1 }}>{fmt(s.hour, s.min).split(' ')[1]}</div>
            </div>
            <div style={{ width: 1, alignSelf: 'stretch', background: NS.t('paper200') }} />
            <div style={{ flex: 1 }}>
              <div style={{ fontFamily: NS.fontUI, fontSize: 14, fontWeight: 600, color: NS.t('ink900') }}>{s.label}</div>
              <div style={{ fontFamily: NS.fontUI, fontSize: 12.5, color: NS.t('ink500'), marginTop: 2, display: 'flex', alignItems: 'center', gap: 4 }}>
                <Icon name="bowl-food" size={12} color={NS.t('ink500')} />
                {s.target}
              </div>
            </div>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontFamily: NS.fontMono, fontSize: 14, color: NS.t('ink700') }}>{s.kcal}</div>
              <div style={{ fontFamily: NS.fontUI, fontSize: 10, color: NS.t('ink500'), textTransform: 'uppercase', letterSpacing: 1 }}>kcal</div>
            </div>
            <Icon name="dots-three" size={18} color={NS.t('ink500')} />
          </div>
        ))}
      </div>

      {/* Totals strip */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0,
        padding: '14px 20px 26px', background: NS.t('surface'),
        boxShadow: NS.shadow3, borderTop: `2px solid ${NS.t('ink900')}` }}>
        <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between' }}>
          <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.t('ink500'), letterSpacing: 2, textTransform: 'uppercase' }}>Daily total</div>
          <div style={{ fontFamily: NS.fontMono, fontSize: 26, fontWeight: 500, color: NS.t('ink900') }}>{totalKcal} <span style={{ fontFamily: NS.fontUI, fontSize: 12, color: NS.t('ink500'), letterSpacing: 1 }}>KCAL</span></div>
        </div>
        <div style={{ fontFamily: NS.fontUI, fontSize: 12, color: NS.t('ink500'), marginTop: 4 }}>
          {schedType === 'recurring_weekly' ? activeDays.join(', ') : 'Apr 1 – Apr 30'}
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { PlanEditor });
