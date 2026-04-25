// Scanner.jsx — live camera + detection frame + review form states.

function Scanner({ stage, onClose, onCapture, onSave }) {
  // stage: 'aim' | 'locked' | 'review'
  if (stage === 'review') return <ReviewForm onClose={onClose} onSave={onSave} />;
  return (
    <div style={{ position: 'absolute', inset: 0, background: '#0B0F0D', overflow: 'hidden', zIndex: 30 }}>
      {/* fake camera feed — dark green gradient + blurred nutrition silhouette */}
      <div style={{
        position: 'absolute', inset: 0,
        background: 'radial-gradient(120% 80% at 50% 40%, #243029 0%, #0B0F0D 80%)',
      }} />
      <div style={{ position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <div style={{ transform: 'rotate(-4deg)', opacity: 0.7 }}>
          <img src="../../assets/nutrition-label-placeholder.svg" width={200} height={260} style={{ filter: 'grayscale(1) brightness(0.9) blur(0.3px)' }} />
        </div>
      </div>
      {/* Detection frame */}
      <div style={{
        position: 'absolute', top: '22%', left: '18%', right: '18%', bottom: '28%',
        border: `3px solid ${stage === 'locked' ? NS.ember500 : '#FFFFFFCC'}`,
        borderRadius: 14,
        boxShadow: stage === 'locked' ? `0 0 0 3px rgba(224,122,45,0.15), 0 0 40px rgba(224,122,45,0.3)` : 'none',
        transform: stage === 'locked' ? 'scale(1.02)' : 'scale(1)',
        transition: 'all 220ms cubic-bezier(0.2,0,0,1.2)',
      }}>
        {/* corner ticks */}
        {[[0,0],[0,1],[1,0],[1,1]].map(([x, y], i) => (
          <div key={i} style={{
            position: 'absolute',
            [y ? 'bottom' : 'top']: -2,
            [x ? 'right' : 'left']: -2,
            width: 22, height: 22,
            borderTop: !y && `4px solid ${stage === 'locked' ? NS.ember500 : '#fff'}`,
            borderBottom: y && `4px solid ${stage === 'locked' ? NS.ember500 : '#fff'}`,
            borderLeft: !x && `4px solid ${stage === 'locked' ? NS.ember500 : '#fff'}`,
            borderRight: x && `4px solid ${stage === 'locked' ? NS.ember500 : '#fff'}`,
            borderTopLeftRadius: !x && !y ? 12 : 0,
            borderTopRightRadius: x && !y ? 12 : 0,
            borderBottomLeftRadius: !x && y ? 12 : 0,
            borderBottomRightRadius: x && y ? 12 : 0,
          }} />
        ))}
      </div>
      {/* Top instruction */}
      <div style={{ position: 'absolute', top: 68, left: 24, right: 24, textAlign: 'center' }}>
        <div style={{ fontFamily: NS.fontUI, fontSize: 13, color: 'rgba(255,255,255,0.8)', letterSpacing: 0.5 }}>
          {stage === 'locked' ? 'Hold steady…' : 'Point at a nutrition facts label'}
        </div>
      </div>
      {/* Close */}
      <div onClick={onClose} style={{ position: 'absolute', top: 58, right: 20, width: 40, height: 40, borderRadius: 20, background: 'rgba(0,0,0,0.4)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
        <Icon name="x" size={20} color="#fff" />
      </div>
      {/* Bottom: shutter + manual entry */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 40, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 24 }}>
        <div style={{ width: 44, height: 44 }} />
        <div onClick={onCapture} style={{
          width: 72, height: 72, borderRadius: '50%', background: NS.ember500, border: '4px solid #fff',
          display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer',
          boxShadow: NS.shadowFab,
        }}>
          <Icon name="camera" size={28} color="#fff" />
        </div>
        <div style={{ width: 44, height: 44, borderRadius: 22, background: 'rgba(255,255,255,0.15)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
          <Icon name="pencil-simple" size={20} color="#fff" />
        </div>
      </div>
    </div>
  );
}

function ReviewForm({ onClose, onSave }) {
  const [name, setName] = React.useState('Ground turkey, 93/7');
  return (
    <div style={{ position: 'absolute', inset: 0, background: NS.paper50, overflow: 'auto', zIndex: 30 }}>
      <Header title="Review scan"
        left={<div onClick={onClose} style={{ cursor: 'pointer' }}><Icon name="x" size={22} color={NS.ink900} /></div>}
        right={<div onClick={onSave} style={{ fontFamily: NS.fontUI, fontSize: 14, fontWeight: 600, color: NS.moss700, cursor: 'pointer' }}>Save</div>} />
      <div style={{ padding: '16px 20px 120px' }}>
        <div style={{ display: 'flex', gap: 8, marginBottom: 14 }}>
          <Chip tone="scan"><Icon name="camera" size={12} color={NS.ember700} />&nbsp;Scanned · 94% confidence</Chip>
        </div>
        <div style={{ display: 'grid', gap: 12 }}>
          <Field label="Name" value={name} onChange={setName} />
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <Field label="Serving" value="113" unit="g" />
            <Field label="Calories" value="170" unit="kcal" />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <Field label="Total fat" value="8" unit="g" />
            <Field label="Sat. fat" value="2" unit="g" />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <Field label="Carbs" value="0" unit="g" />
            <Field label="Protein" value="22" unit="g" />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
            <Field label="Sodium" value="75" unit="mg" />
            <Field label="Added sugars" value="4.5" unit="g" error="Low OCR confidence · check the label" />
          </div>
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { Scanner, ReviewForm });
