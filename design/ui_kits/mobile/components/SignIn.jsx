// SignIn.jsx — Google-only sign-in per spec. Wordmark, tagline, one button.

function SignIn({ onSignIn, dark }) {
  return (
    <div style={{
      position: 'absolute', inset: 0, background: NS.tok('paper50', dark),
      display: 'flex', flexDirection: 'column', justifyContent: 'center',
      padding: '60px 28px',
    }}>
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', justifyContent: 'center', alignItems: 'center', gap: 16 }}>
        <div style={{
          width: 88, height: 88, borderRadius: 22, background: NS.tok('moss700', dark),
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          boxShadow: dark ? NS.shadowFab : NS.shadow3,
        }}>
          <img src="../../assets/logo-mark.svg" width="60" height="60"
               style={{ filter: dark ? 'none' : 'none' }} />
        </div>
        <div style={{ fontFamily: NS.fontDisplay, fontSize: 34, fontWeight: 500, color: NS.tok('ink900', dark), letterSpacing: '-0.02em', marginTop: 10, fontVariationSettings: "'opsz' 144" }}>NutriStack</div>
        <div style={{ fontFamily: NS.fontUI, fontSize: 15, color: NS.tok('ink700', dark), textAlign: 'center', maxWidth: 260, lineHeight: 1.45 }}>
          Scan a nutrition label. Build a meal. See your day.
        </div>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        <div onClick={onSignIn} style={{
          display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 12,
          background: NS.tok('surface', dark), color: NS.tok('ink900', dark),
          border: `1px solid ${NS.tok('paper300', dark)}`, borderRadius: 999,
          padding: '14px 20px', fontFamily: NS.fontUI, fontSize: 15, fontWeight: 600,
          boxShadow: NS.hairline, cursor: 'pointer',
        }}>
          <GoogleG />
          Continue with Google
        </div>
        <div style={{ fontFamily: NS.fontUI, fontSize: 11.5, color: NS.tok('ink500', dark), textAlign: 'center', lineHeight: 1.4, padding: '4px 16px 0' }}>
          Your foods, meals, and plans are private to your account. We don't share or sell any tracked data.
        </div>
      </div>
    </div>
  );
}

function GoogleG() {
  return (
    <svg width="18" height="18" viewBox="0 0 48 48">
      <path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
      <path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
      <path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
      <path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
    </svg>
  );
}

Object.assign(window, { SignIn });
