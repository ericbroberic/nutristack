// FoodsList.jsx — searchable list of foods.

function FoodsList({ foods, onOpen, onScan, onManual }) {
  const [q, setQ] = React.useState('');
  const [sheetOpen, setSheetOpen] = React.useState(false);
  const filtered = foods.filter(f => (f.name + ' ' + (f.brand || '')).toLowerCase().includes(q.toLowerCase()));

  return (
    <div style={{ background: NS.paper50, minHeight: '100%', paddingBottom: 120 }}>
      <Header title="Foods" floating={false} left={<Icon name="dots-three" size={22} color={NS.ink700} />} right={<Icon name="gear-six" size={20} color={NS.ink700} />} />
      <div style={{ padding: '12px 20px' }}>
        <Field icon="magnifying-glass" placeholder="Search by name or brand" value={q} onChange={setQ} />
      </div>
      <div style={{ padding: '0 20px' }}>
        <div style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.ink500, letterSpacing: 2, textTransform: 'uppercase', margin: '8px 0 8px' }}>Recent</div>
        {filtered.map((f, i) => (
          <div key={f.id} onClick={() => onOpen(f)} style={{
            display: 'flex', alignItems: 'center', padding: '12px 0',
            borderBottom: i === filtered.length - 1 ? 'none' : `1px solid ${NS.paper200}`, cursor: 'pointer',
          }}>
            <div style={{ flex: 1 }}>
              <div style={{ fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600, color: NS.ink900 }}>{f.name}</div>
              <div style={{ fontFamily: NS.fontUI, fontSize: 12.5, color: NS.ink500, marginTop: 2 }}>
                {f.brand && <span>{f.brand} · </span>}{f.serving}
                {f.source === 'scan_label' && <span> · <span style={{ color: NS.ember700, fontWeight: 600 }}>scanned</span></span>}
              </div>
            </div>
            <div style={{ textAlign: 'right', marginRight: 10 }}>
              <div style={{ fontFamily: NS.fontMono, fontSize: 16, fontWeight: 500, color: NS.ink900 }}>{f.kcal}</div>
              <div style={{ fontFamily: NS.fontUI, fontSize: 10, color: NS.ink500, textTransform: 'uppercase', letterSpacing: 1 }}>kcal</div>
            </div>
            <Icon name="caret-right" size={16} color={NS.ink300} />
          </div>
        ))}
        {filtered.length === 0 && (
          <div style={{ textAlign: 'center', padding: 60 }}>
            <div style={{ fontFamily: NS.fontUI, fontSize: 14, color: NS.ink500 }}>No foods match "{q}".</div>
          </div>
        )}
      </div>
      {sheetOpen && (
        <div onClick={() => setSheetOpen(false)} style={{ position: 'absolute', inset: 0, background: 'rgba(28,42,34,0.4)', zIndex: 20, display: 'flex', alignItems: 'flex-end' }}>
          <div onClick={e => e.stopPropagation()} style={{
            width: '100%', background: NS.paper50, borderRadius: '28px 28px 0 0',
            padding: '18px 20px 34px', boxShadow: NS.shadow4,
          }}>
            <div style={{ width: 40, height: 4, background: NS.paper300, borderRadius: 2, margin: '0 auto 14px' }} />
            <div style={{ fontFamily: NS.fontDisplay, fontSize: 22, fontWeight: 500, color: NS.ink900, marginBottom: 14 }}>Add a food</div>
            <div onClick={() => { setSheetOpen(false); onScan(); }} style={{
              display: 'flex', alignItems: 'center', gap: 14, padding: '14px 16px',
              background: NS.surface, borderRadius: 12, boxShadow: NS.hairline, marginBottom: 10,
            }}>
              <div style={{ width: 44, height: 44, borderRadius: 10, background: NS.ember100, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="camera" size={22} color={NS.ember700} /></div>
              <div style={{ flex: 1 }}>
                <div style={{ fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600, color: NS.ink900 }}>Scan a label</div>
                <div style={{ fontFamily: NS.fontUI, fontSize: 13, color: NS.ink500 }}>Point the camera at a nutrition facts panel.</div>
              </div>
              <Icon name="caret-right" size={18} color={NS.ink500} />
            </div>
            <div onClick={() => { setSheetOpen(false); onManual(); }} style={{
              display: 'flex', alignItems: 'center', gap: 14, padding: '14px 16px',
              background: NS.surface, borderRadius: 12, boxShadow: NS.hairline,
            }}>
              <div style={{ width: 44, height: 44, borderRadius: 10, background: NS.moss100, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="pencil-simple" size={22} color={NS.moss700} /></div>
              <div style={{ flex: 1 }}>
                <div style={{ fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600, color: NS.ink900 }}>Enter manually</div>
                <div style={{ fontFamily: NS.fontUI, fontSize: 13, color: NS.ink500 }}>Type the values yourself.</div>
              </div>
              <Icon name="caret-right" size={18} color={NS.ink500} />
            </div>
          </div>
        </div>
      )}
      {/* FAB swapped to plus here — opens the add-food sheet */}
      <div onClick={() => setSheetOpen(true)} style={{
        position: 'absolute', right: 20, bottom: 92,
        width: 58, height: 58, borderRadius: '50%',
        background: NS.ember500, color: '#fff',
        display: 'flex', alignItems: 'center', justifyContent: 'center',
        boxShadow: NS.shadowFab, cursor: 'pointer', zIndex: 5,
      }}><Icon name="plus" size={26} color="#fff" bold /></div>
    </div>
  );
}

Object.assign(window, { FoodsList });
