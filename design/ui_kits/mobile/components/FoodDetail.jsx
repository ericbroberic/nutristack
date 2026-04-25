// FoodDetail.jsx — nutrition panel + meta.

function FoodDetail({ food, onBack }) {
  return (
    <div style={{ background: NS.paper50, minHeight: '100%', paddingBottom: 140 }}>
      <Header title={food.name}
        left={<div onClick={onBack} style={{ cursor: 'pointer' }}><Icon name="arrow-left" size={22} color={NS.ink900} /></div>}
        right={<Icon name="pencil-simple" size={20} color={NS.ink700} />} />
      <div style={{ padding: '16px 20px' }}>
        <div style={{ fontFamily: NS.fontDisplay, fontSize: 26, fontWeight: 500, color: NS.ink900, letterSpacing: '-0.015em', fontVariationSettings: "'opsz' 96" }}>{food.name}</div>
        <div style={{ fontFamily: NS.fontUI, fontSize: 13, color: NS.ink500, marginTop: 4 }}>{food.brand ? `${food.brand} · ` : ''}{food.serving}</div>
        <div style={{ display: 'flex', gap: 6, marginTop: 10, flexWrap: 'wrap' }}>
          {food.source === 'scan_label' && <Chip tone="scan"><Icon name="camera" size={12} color={NS.ember700} />&nbsp;Scanned</Chip>}
          <Chip tone="neutral">Used in 3 meals</Chip>
        </div>

        {/* The printed-label panel */}
        <div style={{
          marginTop: 18, background: '#FFFFFF', border: `2px solid ${NS.ink900}`, borderRadius: 4, padding: '14px 16px',
        }}>
          <div style={{ fontFamily: NS.fontDisplay, fontWeight: 700, fontSize: 22, color: NS.ink900, letterSpacing: '-0.01em' }}>Nutrition Facts</div>
          <div style={{ fontFamily: NS.fontUI, fontSize: 12, color: NS.ink700, marginTop: 2 }}>{food.serving}</div>
          <div style={{ borderTop: `8px solid ${NS.ink900}`, margin: '8px 0 6px' }} />
          <PanelRow label="Calories" value={food.kcal} bold big />
          <div style={{ borderTop: `2px solid ${NS.ink900}`, margin: '4px 0' }} />
          <PanelRow label="Total Fat" value={`${food.fat}g`} bold suffix="10%" />
          <PanelRow label="Saturated Fat" value={`${food.satfat || 2}g`} indent suffix="10%" />
          <PanelRow label="Sodium" value={`${food.sodium}mg`} bold suffix="3%" />
          <PanelRow label="Total Carbohydrate" value={`${food.carbs}g`} bold suffix="0%" />
          <PanelRow label="Dietary Fiber" value="0g" indent suffix="0%" />
          <PanelRow label="Protein" value={`${food.protein}g`} bold suffix="44%" />
          <div style={{ borderTop: `2px solid ${NS.ink900}`, margin: '8px 0 0' }} />
          <PanelRow label="Iron" value="2mg" suffix="11%" />
          <PanelRow label="Potassium" value="—" suffix="—" />
        </div>
      </div>
    </div>
  );
}

function PanelRow({ label, value, bold, indent, big, suffix }) {
  return (
    <div style={{
      display: 'flex', justifyContent: 'space-between', alignItems: 'baseline',
      padding: '4px 0', paddingLeft: indent ? 14 : 0,
      borderTop: !indent && !big ? `1px solid ${NS.paper300}` : undefined,
      marginTop: !indent && !big ? 2 : 0,
    }}>
      <span style={{ fontFamily: NS.fontUI, fontSize: 13, fontWeight: bold ? 700 : 400, color: bold ? NS.ink900 : NS.ink700 }}>{label}</span>
      <span style={{ display: 'flex', alignItems: 'baseline', gap: 12 }}>
        <span style={{ fontFamily: big ? NS.fontDisplay : NS.fontUI, fontWeight: 700, fontSize: big ? 26 : 13, color: NS.ink900 }}>{value}</span>
        {suffix && <span style={{ fontFamily: NS.fontUI, fontSize: 12, color: NS.ink700 }}>{suffix}</span>}
      </span>
    </div>
  );
}

Object.assign(window, { FoodDetail });
