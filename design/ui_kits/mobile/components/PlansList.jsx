// PlansList.jsx — list of meal plans with a simple detail view.

function PlansList({ plans, onOpen }) {
  return (
    <div style={{ background: NS.paper50, minHeight: '100%', paddingBottom: 120 }}>
      <Header title="Plans" left={<Icon name="dots-three" size={22} color={NS.ink700} />} right={<Icon name="plus" size={22} color={NS.moss700} />} />
      <div style={{ padding: '12px 20px' }}>
        {plans.map(p => (
          <div key={p.id} onClick={() => onOpen(p)} style={{ marginBottom: 12, cursor: 'pointer' }}>
            <Card>
              <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                <div style={{ width: 44, height: 44, borderRadius: 10, background: p.active ? NS.moss100 : NS.paper100, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                  <Icon name="calendar-blank" size={22} color={p.active ? NS.moss700 : NS.ink500} />
                </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
                    <div style={{ fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600, color: NS.ink900 }}>{p.name}</div>
                    {p.active && <Chip tone="plan">Active today</Chip>}
                  </div>
                  <div style={{ fontFamily: NS.fontUI, fontSize: 13, color: NS.ink500, marginTop: 2 }}>{p.schedule} · {p.slots} slots</div>
                </div>
                <Icon name="caret-right" size={18} color={NS.ink300} />
              </div>
            </Card>
          </div>
        ))}
        <div style={{ padding: '18px 4px', fontFamily: NS.fontUI, fontSize: 12, color: NS.ink500, lineHeight: 1.5 }}>
          When two plans could both apply, the more specific wins: date-ranged plans override recurring ones.
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { PlansList });
