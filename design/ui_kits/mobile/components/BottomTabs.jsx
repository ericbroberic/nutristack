// BottomTabs.jsx — sticky bottom tab bar with Phosphor icons.

function BottomTabs({ tab, onTab }) {
  const items = [
    { id: 'dashboard', label: 'Dashboard', icon: 'house' },
    { id: 'foods',     label: 'Foods',     icon: 'carrot' },
    { id: 'meals',     label: 'Meals',     icon: 'bowl-food' },
    { id: 'plans',     label: 'Plans',     icon: 'calendar-blank' },
  ];
  return (
    <div style={{
      position: 'absolute', left: 0, right: 0, bottom: 0,
      paddingBottom: 18, paddingTop: 6,
      background: 'rgba(251,248,243,0.82)', backdropFilter: 'blur(20px)', WebkitBackdropFilter: 'blur(20px)',
      borderTop: `1px solid ${NS.paper200}`,
      display: 'flex', justifyContent: 'space-around',
    }}>
      {items.map(it => {
        const active = it.id === tab;
        return (
          <div key={it.id} onClick={() => onTab(it.id)} style={{
            display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3,
            padding: '6px 14px', cursor: 'pointer',
            color: active ? NS.moss700 : NS.ink500,
          }}>
            <Icon name={it.icon} size={22} color={active ? NS.moss700 : NS.ink500} bold={active} />
            <div style={{ fontFamily: NS.fontUI, fontSize: 10.5, fontWeight: active ? 600 : 500 }}>{it.label}</div>
          </div>
        );
      })}
    </div>
  );
}

function FAB({ onClick }) {
  return (
    <div onClick={onClick} style={{
      position: 'absolute', right: 20, bottom: 92,
      width: 58, height: 58, borderRadius: '50%',
      background: NS.ember500, color: '#fff',
      display: 'flex', alignItems: 'center', justifyContent: 'center',
      boxShadow: NS.shadowFab, cursor: 'pointer', zIndex: 5,
    }}>
      <Icon name="camera" size={26} color="#fff" />
    </div>
  );
}

Object.assign(window, { BottomTabs, FAB });
