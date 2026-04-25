// primitives.jsx — tiny reusable atoms for the NutriStack mobile kit.
// Depends on Phosphor icon font being loaded in the host HTML.

// Theme tokens — light and dark. Use NS.t('moss700') in components to resolve
// the active theme. NS.setDark(bool) flips the active palette globally.
const NS_LIGHT = {
  paper50: '#FBF8F3', paper100: '#F5F0E6', paper200: '#EBE4D4', paper300: '#D9CFB8',
  ink900: '#1C2A22', ink700: '#3B4A40', ink500: '#6B7A70', ink300: '#A6B0A8',
  moss900: '#1F3A2B', moss700: '#2F5B41', moss500: '#4E8561', moss300: '#9BBBA4', moss100: '#D9E6DC', moss50: '#ECF2EE',
  ember700: '#B85A1C', ember500: '#E07A2D', ember300: '#F2B279', ember100: '#FBE4CC',
  protein: '#C0573B', carbs: '#D9A441', fats: '#6C8A6A', fiber: '#8A6FAE',
  surface: '#FFFFFF', surfaceMuted: '#F5F0E6',
  fgOnBrand: '#F8F4EC',
  ok: '#4E8561', warn: '#D9A441', err: '#B14B3B',
  shadow1: '0 1px 0 rgba(28,42,34,.04), 0 1px 2px rgba(28,42,34,.05)',
  shadow2: '0 1px 0 rgba(28,42,34,.04), 0 2px 6px rgba(28,42,34,.06)',
  shadow3: '0 6px 16px -4px rgba(28,42,34,.12), 0 2px 4px rgba(28,42,34,.04)',
  shadow4: '0 18px 40px -12px rgba(28,42,34,.22), 0 4px 8px rgba(28,42,34,.06)',
  shadowFab: '0 10px 24px -6px rgba(184,90,28,.45), 0 4px 10px rgba(28,42,34,.1)',
  hairline: 'inset 0 0 0 1px rgba(28,42,34,.06)',
  chipProteinBg: '#F4DCD4', chipProteinFg: '#7A2F1E',
  chipCarbsBg:   '#F7E8C4', chipCarbsFg:   '#7A5A15',
  chipFatsBg:    '#DDE5DC', chipFatsFg:    '#324930',
  chipFiberBg:   '#E3DBEE', chipFiberFg:   '#44336B',
};

const NS_DARK = {
  paper50: '#141916', paper100: '#1C2320', paper200: '#242C28', paper300: '#323B36',
  ink900: '#F2EEE3', ink700: '#C4C8BF', ink500: '#8A8F87', ink300: '#5A5F58',
  moss900: '#D9E6DC', moss700: '#8BB79A', moss500: '#6DA083', moss300: '#3E6B52', moss100: '#243129', moss50: '#1A2320',
  ember700: '#F2B279', ember500: '#E89358', ember300: '#B56E30', ember100: '#33231A',
  protein: '#E37C5E', carbs: '#E8BA5B', fats: '#8CA98A', fiber: '#AD94CF',
  surface: '#1F2622', surfaceMuted: '#1C2320',
  fgOnBrand: '#0F1411',
  ok: '#6DA083', warn: '#E8BA5B', err: '#E08374',
  shadow1: '0 1px 2px rgba(0,0,0,.45)',
  shadow2: '0 2px 8px rgba(0,0,0,.45)',
  shadow3: '0 8px 20px -4px rgba(0,0,0,.55)',
  shadow4: '0 24px 48px -14px rgba(0,0,0,.7)',
  shadowFab: '0 10px 24px -6px rgba(232,147,88,.45), 0 4px 10px rgba(0,0,0,.4)',
  hairline: 'inset 0 0 0 1px rgba(255,255,255,.05)',
  chipProteinBg: '#3A1F18', chipProteinFg: '#F2A88E',
  chipCarbsBg:   '#3A2E14', chipCarbsFg:   '#F2D27C',
  chipFatsBg:    '#1F2A1E', chipFatsFg:    '#B8CFB6',
  chipFiberBg:   '#2A2236', chipFiberFg:   '#CDB8E8',
};

const NS = {
  ...NS_LIGHT,
  fontUI: '"Inter Tight", -apple-system, system-ui, sans-serif',
  fontDisplay: '"Fraunces", Georgia, serif',
  fontMono: '"JetBrains Mono", ui-monospace, Menlo, monospace',
  _dark: false,
  t(key) { return (this._dark ? NS_DARK : NS_LIGHT)[key]; },
  tok(key, dark) { return (dark ? NS_DARK : NS_LIGHT)[key]; },
  setDark(d) {
    this._dark = !!d;
    const src = d ? NS_DARK : NS_LIGHT;
    Object.keys(NS_LIGHT).forEach(k => { this[k] = src[k]; });
  },
};

function Icon({ name, size = 20, color = NS.ink900, bold = false, style = {} }) {
  const cls = bold ? 'ph-bold' : 'ph';
  return <i className={`${cls} ph-${name}`} style={{ fontSize: size, color, lineHeight: 1, ...style }} />;
}

function Button({ children, variant = 'primary', icon, size = 'md', onClick, disabled, style = {} }) {
  const sizes = { sm: { fs: 13, py: 8, px: 14 }, md: { fs: 15, py: 12, px: 20 }, lg: { fs: 16, py: 14, px: 22 } };
  const s = sizes[size];
  const variants = {
    primary:   { bg: NS.moss700,   fg: '#F8F4EC', shadow: NS.shadow2, border: 'none' },
    ember:     { bg: NS.ember500,  fg: '#fff',    shadow: NS.shadowFab, border: 'none' },
    secondary: { bg: NS.surface,   fg: NS.ink900, shadow: NS.hairline, border: `1px solid ${NS.paper300}` },
    ghost:     { bg: 'transparent', fg: NS.moss700, shadow: 'none', border: 'none' },
    destructive:{bg: 'transparent', fg: NS.err, shadow: 'none', border: `1px solid ${NS.err}` },
  };
  const v = variants[variant];
  return (
    <button onClick={disabled ? undefined : onClick} disabled={disabled} style={{
      fontFamily: NS.fontUI, fontWeight: 600, fontSize: s.fs, borderRadius: 999,
      padding: `${s.py}px ${s.px}px`, background: v.bg, color: v.fg, border: v.border, boxShadow: v.shadow,
      display: 'inline-flex', alignItems: 'center', gap: 8, cursor: disabled ? 'not-allowed' : 'pointer',
      opacity: disabled ? 0.4 : 1, transition: 'transform 120ms', ...style,
    }}>
      {icon && <Icon name={icon} size={s.fs + 3} color={v.fg} />}
      {children}
    </button>
  );
}

function Card({ children, hero = false, style = {} }) {
  return <div style={{
    background: NS.surface,
    borderRadius: hero ? 18 : 12,
    boxShadow: hero ? `${NS.shadow3}, ${NS.hairline}` : `${NS.shadow2}, ${NS.hairline}`,
    padding: hero ? 20 : 16,
    borderTop: hero ? `2px solid ${NS.ink900}` : undefined,
    ...style,
  }}>{children}</div>;
}

function Chip({ children, tone = 'neutral' }) {
  const tones = {
    neutral: { bg: 'transparent', fg: NS.ink700, border: `1px solid ${NS.paper300}` },
    protein: { bg: '#F4DCD4', fg: '#7A2F1E' },
    carbs:   { bg: '#F7E8C4', fg: '#7A5A15' },
    fats:    { bg: '#DDE5DC', fg: '#324930' },
    fiber:   { bg: '#E3DBEE', fg: '#44336B' },
    plan:    { bg: NS.moss100, fg: NS.moss900 },
    scan:    { bg: NS.ember100, fg: NS.ember700 },
    warn:    { bg: '#F7E8C4', fg: '#7A5A15' },
  };
  const t = tones[tone];
  return <span style={{
    display: 'inline-flex', alignItems: 'center', gap: 4,
    padding: '4px 10px', borderRadius: 999,
    fontFamily: NS.fontUI, fontSize: 11.5, fontWeight: 600, letterSpacing: 0.02,
    background: t.bg, color: t.fg, border: t.border || 'none',
  }}>{children}</span>;
}

function Field({ label, value, unit, placeholder, error, icon, onChange }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
      {label && <label style={{ fontFamily: NS.fontUI, fontSize: 11, fontWeight: 600, color: NS.ink700, letterSpacing: 0.04, textTransform: 'uppercase' }}>{label}</label>}
      <div style={{ position: 'relative' }}>
        {icon && <div style={{ position: 'absolute', left: 12, top: '50%', transform: 'translateY(-50%)' }}><Icon name={icon} size={18} color={NS.ink500} /></div>}
        <input
          value={value || ''}
          placeholder={placeholder}
          onChange={e => onChange && onChange(e.target.value)}
          style={{
            width: '100%', boxSizing: 'border-box',
            fontFamily: NS.fontUI, fontSize: 15,
            padding: `12px ${unit ? 36 : 14}px 12px ${icon ? 38 : 14}px`,
            background: NS.surface, color: NS.ink900,
            border: `1px solid ${error ? NS.err : NS.paper300}`, borderRadius: 8,
            boxShadow: NS.hairline, outline: 'none',
          }}
        />
        {unit && <span style={{ position: 'absolute', right: 12, top: '50%', transform: 'translateY(-50%)', fontFamily: NS.fontMono, color: NS.ink500, fontSize: 13 }}>{unit}</span>}
      </div>
      {error && <span style={{ fontFamily: NS.fontUI, fontSize: 12, color: NS.err }}>{error}</span>}
    </div>
  );
}

function Header({ title, left, right, floating = false }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: '10px 16px 12px',
      background: floating ? 'transparent' : NS.paper50,
      borderBottom: floating ? 'none' : `1px solid ${NS.paper200}`,
      position: 'sticky', top: 0, zIndex: 10,
    }}>
      <div style={{ width: 36, display: 'flex', justifyContent: 'flex-start' }}>{left}</div>
      <div style={{
        fontFamily: NS.fontUI, fontSize: 16, fontWeight: 600, color: NS.ink900,
      }}>{title}</div>
      <div style={{ width: 36, display: 'flex', justifyContent: 'flex-end' }}>{right}</div>
    </div>
  );
}

Object.assign(window, { NS, Icon, Button, Card, Chip, Field, Header });
