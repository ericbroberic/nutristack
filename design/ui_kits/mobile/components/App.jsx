// App.jsx — top-level state machine and routing for the NutriStack mobile prototype.

const SEED_FOODS = [
  { id: 1, name: 'Ground turkey, 93/7',  brand: 'Butterball',  serving: '1 patty · 113 g', kcal: 170, fat: 8,  satfat: 2, carbs: 0,  protein: 22, sodium: 75,  source: 'scan_label' },
  { id: 2, name: 'Jasmine rice, cooked',  brand: null,          serving: '1 cup · 158 g',    kcal: 205, fat: 0,  satfat: 0, carbs: 45, protein: 4,  sodium: 2,   source: 'manual' },
  { id: 3, name: 'Greek yogurt, plain',   brand: 'Fage 2%',     serving: '¾ cup · 170 g',    kcal: 120, fat: 4,  satfat: 2, carbs: 7,  protein: 17, sodium: 65,  source: 'scan_label' },
  { id: 4, name: 'Almond butter',         brand: 'Justin\'s',    serving: '2 tbsp · 32 g',    kcal: 200, fat: 18, satfat: 1.5, carbs: 6, protein: 7, sodium: 0, source: 'scan_label' },
  { id: 5, name: 'Blueberries, fresh',    brand: null,          serving: '1 cup · 148 g',    kcal: 85,  fat: 0,  satfat: 0, carbs: 21, protein: 1,  sodium: 1,   source: 'manual' },
  { id: 6, name: 'Whole-grain sourdough', brand: 'Dave\'s',      serving: '1 slice · 45 g',   kcal: 110, fat: 1,  satfat: 0, carbs: 21, protein: 5,  sodium: 180, source: 'scan_label' },
];

const SEED_MEALS = [
  { id: 10, name: 'Ground turkey bowl', count: 4, kcal: 520, p: 38, c: 48, f: 18,
    components: [
      { name: 'Ground turkey, 93/7', serving: '1 patty', mult: 1,   kcal: 170, p: 22, c: 0,  f: 8 },
      { name: 'Jasmine rice, cooked', serving: '1 cup',   mult: 1,   kcal: 205, p: 4,  c: 45, f: 0 },
      { name: 'Avocado', serving: '½ fruit', mult: 1, kcal: 120, p: 1, c: 6, f: 11 },
      { name: 'Olive oil', serving: '1 tsp', mult: 1, kcal: 40, p: 0, c: 0, f: 5 },
    ],
  },
  { id: 11, name: 'Morning yogurt stack', count: 3, kcal: 405, p: 25, c: 34, f: 22,
    components: [
      { name: 'Greek yogurt, plain', serving: '¾ cup', mult: 1, kcal: 120, p: 17, c: 7, f: 4 },
      { name: 'Almond butter', serving: '2 tbsp', mult: 1, kcal: 200, p: 7, c: 6, f: 18 },
      { name: 'Blueberries', serving: '1 cup', mult: 1, kcal: 85, p: 1, c: 21, f: 0 },
    ],
  },
  { id: 12, name: 'Chicken & rice', count: 3, kcal: 610, p: 54, c: 72, f: 8 },
];

const SEED_PLANS = [
  { id: 20, name: 'Primary, Mon–Fri', schedule: 'Mon, Tue, Wed, Thu, Fri', slots: 5, active: true },
  { id: 21, name: 'Weekend split',    schedule: 'Sat, Sun',                slots: 4, active: false },
  { id: 22, name: 'April cut',        schedule: 'Apr 1 – Apr 30',          slots: 5, active: false },
];

const SEED_LOG = [
  { id: 1, type: 'meal', name: 'Morning yogurt stack', slot: 'Breakfast',   time: '8:00 AM',  kcal: 405, p: 25, c: 34, f: 22, checked: true },
  { id: 2, type: 'meal', name: 'Ground turkey bowl',   slot: 'Lunch',       time: '1:00 PM',  kcal: 520, p: 38, c: 48, f: 18, checked: true },
  { id: 3, type: 'food', name: 'Blueberries',          slot: 'Snack',       time: '3:30 PM',  kcal: 85,  p: 1,  c: 21, f: 0,  checked: true },
  { id: 4, type: 'meal', name: 'Chicken & rice',       slot: 'Dinner',      time: '7:00 PM',  kcal: 610, p: 54, c: 72, f: 8,  checked: false },
  { id: 5, type: 'food', name: 'Almond butter',        slot: 'Evening',     time: '9:00 PM',  kcal: 200, p: 7,  c: 6,  f: 18, checked: false },
];

function App() {
  const [signedIn, setSignedIn] = React.useState(false);
  const [dark, setDark] = React.useState(false);
  const [tab, setTab] = React.useState('dashboard');
  const [route, setRoute] = React.useState(null); // {kind, data}
  const [scanStage, setScanStage] = React.useState(null);
  const [foods]  = React.useState(SEED_FOODS);
  const [meals, setMeals] = React.useState(SEED_MEALS);
  const [plans, setPlans] = React.useState(SEED_PLANS);
  const [log, setLog] = React.useState(SEED_LOG);

  // Sync NS palette to active theme so all components resolve correctly.
  React.useLayoutEffect(() => { NS.setDark(dark); }, [dark]);

  // Scan flow: aim → (750ms) locked → (600ms) review.
  React.useEffect(() => {
    if (scanStage === 'aim')    { const t = setTimeout(() => setScanStage('locked'), 900); return () => clearTimeout(t); }
    if (scanStage === 'locked') { const t = setTimeout(() => setScanStage('review'), 700); return () => clearTimeout(t); }
  }, [scanStage]);

  const openScan = () => setScanStage('aim');
  const closeScan = () => setScanStage(null);

  const body = (() => {
    if (!signedIn) return <SignIn dark={dark} onSignIn={() => setSignedIn(true)} />;
    if (route?.kind === 'food')     return <FoodDetail food={route.data} onBack={() => setRoute(null)} />;
    if (route?.kind === 'meal')     return <MealBuilder meal={route.data} onBack={() => setRoute(null)} onSave={(m) => { setMeals(ms => ms.map(x => x.id === m.id ? { ...x, ...m } : x)); setRoute(null); }} />;
    if (route?.kind === 'plan')     return <PlanEditor plan={route.data} onBack={() => setRoute(null)} onSave={(p) => { setPlans(ps => ps.map(x => x.id === p.id ? { ...x, ...p } : x)); setRoute(null); }} />;
    if (tab === 'dashboard') return <Dashboard log={log} onOpenSlot={(e) => setLog(l => l.map(x => x.id === e.id ? { ...x, checked: !x.checked } : x))} onAddEntry={openScan} dark={dark} onToggleDark={() => setDark(d => !d)} />;
    if (tab === 'foods')     return <FoodsList foods={foods} onOpen={(f) => setRoute({ kind: 'food', data: f })} onScan={openScan} onManual={openScan} />;
    if (tab === 'meals')     return <MealsList meals={meals} onOpen={(m) => setRoute({ kind: 'meal', data: m.components ? m : { ...m, components: [{ name: 'Add a food…', serving: '', mult: 1, kcal: 0, p: 0, c: 0, f: 0 }] } })} onNew={() => {}} />;
    if (tab === 'plans')     return <PlansList plans={plans} onOpen={(p) => setRoute({ kind: 'plan', data: p })} />;
    return null;
  })();

  const showFab = signedIn && !route && tab !== 'plans' && tab !== 'foods';
  const showTabs = signedIn && !route;

  return (
    <div style={{ position: 'absolute', inset: 0, background: NS.t('paper50'), fontFamily: NS.fontUI, color: NS.t('ink900') }}>
      <div style={{ position: 'absolute', inset: 0, overflow: 'auto' }}>{body}</div>
      {showFab && <FAB onClick={openScan} />}
      {showTabs && <BottomTabs tab={tab} onTab={(t) => { setRoute(null); setTab(t); }} />}
      {scanStage && <Scanner stage={scanStage} onClose={closeScan} onCapture={() => setScanStage('locked')} onSave={closeScan} />}
    </div>
  );
}

Object.assign(window, { App });
