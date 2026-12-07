// Task 13e: deterministic READ-ONLY inventory of the mobile UI.
// Usage: node inventory.mjs <repo-root> <out-dir>
// Reads mobile/lib only; writes tab-separated tables into <out-dir>.
// No product file is written. Heuristics are token searches (stated in the
// output header of each table); a "-" means the token set was not found,
// not that the state is proven missing: the report verifies the main
// screens by reading.
import fs from 'node:fs';
import path from 'node:path';

const root = process.argv[2];
const out = process.argv[3];
if (!root || !out) {
  console.error('usage: node inventory.mjs <repo-root> <out-dir>');
  process.exit(2);
}
const lib = path.join(root, 'mobile', 'lib');
fs.mkdirSync(out, { recursive: true });

// ---------------------------------------------------------------- files
const files = new Map(); // rel path (from mobile/lib, posix) -> text
function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p);
    else if (e.name.endsWith('.dart')) {
      const rel = path.relative(lib, p).split(path.sep).join('/');
      files.set(rel, fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n'));
    }
  }
}
walk(lib);

// Strip line comments (crude but enough for token counting).
function code(text) {
  return text
    .split('\n')
    .map((l) => l.replace(/(^|[^:'"\\])\/\/.*$/, '$1'))
    .join('\n');
}
const codeOf = new Map([...files].map(([k, v]) => [k, code(v)]));
const lineOf = (text, idx) => text.slice(0, idx).split('\n').length;

// ---------------------------------------------------------------- classes
const widgetBases =
  'StatelessWidget|StatefulWidget|ConsumerWidget|ConsumerStatefulWidget|HookWidget';
const classRe = new RegExp(
  `^(?:abstract\\s+)?class\\s+(\\w+)(?:<[^>]*>)?\\s+extends\\s+(${widgetBases})\\b`,
  'gm',
);
const classes = new Map(); // name -> {file,line}
for (const [f, t] of codeOf) {
  for (const m of t.matchAll(classRe)) {
    if (!classes.has(m[1])) classes.set(m[1], { file: f, line: lineOf(t, m.index) });
  }
}

// ---------------------------------------------------------------- routes
const routerFiles = [...files.keys()].filter((f) =>
  /^core\/routing\/app_router(\.\w+)?\.dart$/.test(f),
);
const consts = new Map();
for (const m of codeOf
  .get('core/routing/app_router.dart')
  .matchAll(/static const (?:String )?(\w+)\s*=\s*'([^']*)'/g)) {
  consts.set(m[1], m[2]);
}
function balanced(text, openIdx) {
  // text[openIdx] === '(' ; returns index after the matching ')'
  let depth = 0;
  let q = null;
  for (let i = openIdx; i < text.length; i++) {
    const c = text[i];
    if (q) {
      if (c === '\\') i++;
      else if (c === q) q = null;
      continue;
    }
    if (c === "'" || c === '"') q = c;
    else if (c === '(') depth++;
    else if (c === ')') {
      depth--;
      if (depth === 0) return i + 1;
    }
  }
  return text.length;
}
const routes = [];
for (const f of routerFiles) {
  const t = codeOf.get(f);
  for (const m of t.matchAll(/GoRoute\(/g)) {
    const open = m.index + 'GoRoute'.length;
    const block = t.slice(open, balanced(t, open));
    const pm = block.match(/path:\s*(?:AppRouter\.(\w+)|'([^']*)')/);
    if (!pm) continue;
    const p = pm[2] ?? consts.get(pm[1]) ?? `?${pm[1]}`;
    const used = [
      ...new Set(
        [...block.matchAll(/\b([A-Z]\w+)\s*\(/g)].map((x) => x[1]),
      ),
    ].filter((n) => classes.has(n));
    const gates = used.filter((n) => /Gate$/.test(n));
    const gateFlags = [
      ...block.matchAll(
        /\b(providerAccountRequired|providerOperationsRequired|providerProfileManageRequired|registerAsProvider)\s*:\s*true/g,
      ),
    ].map((x) => x[1]);
    const screens = used.filter((n) => !/Gate$|Scope$/.test(n));
    const redirect = /redirect:/.test(block);
    routes.push({
      path: p.split('?')[0],
      file: f,
      line: lineOf(t, m.index),
      screens,
      gates,
      gateFlags,
      redirect,
      participantTab: /participantPlanTab/.test(block),
      explicitAccess: (block.match(/requiredAccess:\s*WeddingPlanRouteAccess\.(\w+)/) ?? [])[1] ?? '',
    });
  }
}
// Shell wrapping: routes inside _planShellRoutes' ShellRoute go through
// WeddingPlanContextGate with weddingPlanRouteAccessForPath.
const shellFile = 'core/routing/app_router.plan_shell.dart';
const shellText = codeOf.get(shellFile);
const shellStart = shellText.indexOf('ShellRoute(');
for (const r of routes) {
  r.inShell = r.file === shellFile && shellStart >= 0;
  r.planRoute = /^\/wedding-plans\/:id\//.test(r.path);
}

// Port of weddingPlanRouteAccessForPath (app_router.dart:581-646). Checked
// against the app by the probe test (route-access.txt), not trusted alone.
function planAccess(p) {
  const seg = p.split('/').filter(Boolean);
  if (seg.length < 3 || seg[0] !== 'wedding-plans') return 'unknown';
  const section = seg[2];
  const tabRoot = seg.length === 3;
  const isTaskPage = seg.length === 4 && seg[3] !== 'create';
  const mutation = ['create', 'edit', 'pay'];
  const readOnlyMoney = () => {
    if (seg.length === 3) return true;
    if (seg[seg.length - 1] === 'mahr') return false;
    return !seg.some((s) => mutation.includes(s));
  };
  const settlement = () => {
    if (seg.length < 7 || seg[3] !== 'costs') return false;
    const tail = seg.slice(5);
    return (
      (tail.length === 2 && tail[0] === 'payments' && tail[1] === 'create') ||
      (tail.length === 3 && tail[0] === 'schedules' && tail[2] === 'pay')
    );
  };
  switch (section) {
    case 'dashboard':
    case 'plan-center':
    case 'events':
    case 'week':
    case 'notifications':
    case 'contributions':
      return 'viewPlan';
    case 'timeline':
      return 'manageTasks';
    case 'tasks':
      return tabRoot || isTaskPage ? 'viewPlan' : 'manageTasks';
    case 'guests':
      return tabRoot ? 'viewPlan' : 'manageGuests';
    case 'providers':
      return tabRoot ? 'viewPlan' : 'manageProviders';
    case 'sharing':
      return 'inviteMembers';
    case 'money':
      if (seg.length > 3 && seg[3] === 'funding') return 'ownerMoney';
      if (seg.length === 4 && seg[3] === 'mahr') return 'ownerManageMoney';
      if (seg.length > 4 && seg[3] === 'mahr') return 'ownerMoney';
      return readOnlyMoney()
        ? 'viewMoney'
        : settlement()
          ? 'settleMoney'
          : 'manageMoney';
    default:
      return 'unknown';
  }
}
const accessWho = {
  viewPlan: 'عريس، عروسة، مشارك (كل الأدوار)',
  viewMoney: 'عريس، عروسة، مشارك بحق رؤية المال',
  manageMoney: 'عريس، عروسة، مشارك بحق إدارة المال',
  settleMoney: 'عريس، عروسة، مشارك بحق إدارة المال، وصاحب الذكرى',
  ownerMoney: 'عريس، عروسة (صاحب الخطة) بحق رؤية المال',
  ownerManageMoney: 'عريس، عروسة (صاحب الخطة) بحق إدارة المال',
  manageTasks: 'عريس، عروسة، مشارك بحق تعديل المهام',
  manageGuests: 'عريس، عروسة، مشارك بحق تعديل الضيوف',
  manageProviders: 'عريس، عروسة، مشارك بحق تعديل المزودين',
  inviteMembers: 'عريس، عروسة، مشارك بحق دعوة المشاركين',
  unknown: 'لا أحد (الحارس يرفض unknown)',
};

// Port of AarastV3ScreenCatalog.resolve (aarast_v3_adaptive.dart:351-421):
// which declared screen contract a route resolves to. Returns the contract id
// and whether it came from the catch-all `planDetail` fallback.
function resolveContract(loc) {
  const n = (loc.replace(/\/+$/, '') || '/');
  const m = (re) => re.test(n);
  if (n === '/') return ['startup', false];
  if (['/welcome', '/onboarding', '/guest-onboarding-preview', '/dev/guest-onboarding'].includes(n)) return ['welcome', false];
  if (['/login', '/register', '/reset-password', '/otp'].includes(n)) return ['auth', false];
  if (n === '/home') return ['context-selection', false];
  if (n === '/providers' || n === '/providers/favorites') return ['providers', false];
  if (m(/^\/providers\/[^/]+\/quote(?:-request)?$/)) return ['provider-form', false];
  if (m(/^\/providers\/[^/]+$/)) return ['provider-detail', false];
  if (['/provider/apply', '/provider/profile/edit', '/provider/services/new', '/provider/packages/new'].includes(n)) return ['provider-form', false];
  if (n === '/provider/dashboard') return ['provider-workspace', false];
  if (n === '/conversations') return ['conversations', false];
  if (m(/^\/(?:conversations|quotes)\/[^/]+(?:\/conversation)?$/)) return ['conversation', false];
  if (n === '/notifications') return ['notifications', false];
  if (n === '/invites' || n === '/invites/access' || m(/^\/invites\/[^/]+$/)) return ['sharing', false];
  if (['/more', '/settings', '/support'].includes(n)) return ['utility', false];
  if (n === '/wedding-plans') return ['plans', false];
  if (n === '/wedding-plans/create') return ['plan-form', false];
  if (n === '/shared/wedding-plans' || n === '/shared-wedding-plans') return ['plans', false];
  if (!n.startsWith('/wedding-plans/')) return ['unmapped', false];
  if (n.endsWith('/dashboard')) return ['home', false];
  if (n.endsWith('/plan-center')) return ['plan-detail', false];
  if (n.endsWith('/events')) return ['plan-events', false];
  if (n.endsWith('/timeline')) return ['tasks', false];
  if (n.endsWith('/contributions')) return ['contribution-history', false];
  if (n.endsWith('/notifications')) return ['notifications', false];
  if (n.endsWith('/sharing/add') || m(/\/sharing\/[^/]+\/edit$/)) return ['sharing-form', false];
  if (n.endsWith('/sharing')) return ['sharing', false];
  if (n.endsWith('/tasks/create') || m(/\/tasks\/[^/]+\/edit$/)) return ['task-form', false];
  if (n.endsWith('/tasks')) return ['tasks', false];
  if (n.endsWith('/guests/add')) return ['guest-form', false];
  if (n.endsWith('/guests')) return ['guests', false];
  if (n.endsWith('/providers')) return ['providers', false];
  if (n.endsWith('/money')) return ['money', false];
  if (
    n.endsWith('/money/budget') ||
    n.endsWith('/money/categories/create') ||
    m(/\/money\/categories\/[^/]+\/edit$/) ||
    n.endsWith('/money/costs/create') ||
    m(/\/money\/costs\/[^/]+\/edit$/) ||
    m(/\/money\/costs\/[^/]+\/payments\/create$/) ||
    m(/\/money\/costs\/[^/]+\/schedules\/[^/]+\/pay$/)
  ) return ['money-form', false];
  if (n.includes('/money/')) return ['money-detail', false];
  return ['plan-detail', true];
}

function roleOf(r) {
  if (r.path.startsWith('/provider/') || r.path === '/provider') {
    return { who: 'مزود', gate: r.gateFlags.join('+') || 'ProviderAuthGate' };
  }
  if (r.planRoute && r.inShell) {
    const a = planAccess(r.path);
    return { who: accessWho[a], gate: `WeddingPlanContextGate:${a}` };
  }
  if (r.planRoute && r.explicitAccess) {
    const a = r.explicitAccess;
    const mapped = planAccess(r.path);
    return {
      who: accessWho[a],
      gate: `WeddingPlanContextGate(explicit):${a}${mapped !== a ? ` [path-map says ${mapped}]` : ''}`,
    };
  }
  if (r.gates.length) {
    return { who: 'حسب الحارس', gate: r.gates.join('+') };
  }
  if (
    ['/', '/welcome', '/onboarding', '/login', '/register', '/otp', '/reset-password', '/dev/guest-onboarding'].includes(
      r.path,
    ) ||
    r.path.startsWith('/invites')
  ) {
    return { who: 'زائر وكل المستخدمين (قبل الدخول)', gate: '-' };
  }
  return { who: 'عريس، عروسة (مسجّل الدخول)', gate: '-' };
}

// ---------------------------------------------------------------- units
// A screen "unit" is its own file, its `part` files, and the project files
// it imports (features/ and shared/ only, one level). Core infra is not
// traversed: its own tokens would match every screen. Core widgets are
// detected by the token a screen writes when it uses them.
function unitOf(file) {
  const text = files.get(file);
  const dir = path.posix.dirname(file);
  const set = new Set([file]);
  for (const m of text.matchAll(/^part\s+'([^']+)';/gm)) {
    set.add(path.posix.normalize(path.posix.join(dir, m[1])));
  }
  const direct = [...set].filter((f) => files.has(f));
  const imported = new Set();
  for (const f of direct) {
    for (const m of files.get(f).matchAll(/^(?:import|export)\s+'([^']+)'/gm)) {
      let target = null;
      if (m[1].startsWith('package:aarast_mobile/')) {
        target = m[1].slice('package:aarast_mobile/'.length);
      } else if (!m[1].includes(':')) {
        target = path.posix.normalize(path.posix.join(path.posix.dirname(f), m[1]));
      }
      if (
        target &&
        files.has(target) &&
        (target.startsWith('features/') || target.startsWith('shared/')) &&
        !set.has(target)
      ) {
        imported.add(target);
      }
    }
  }
  return { direct, imported: [...imported] };
}

const tokens = {
  loading:
    /AarastLoadingState|AarastScreenLoading|AarastInlineSpinner|AarastSkeleton|JourneyListPhase\.loading|CircularProgressIndicator|LinearProgressIndicator|RefreshProgressIndicator|\bisLoading\b|\.loading\b|\b_loading\b|\bisRefreshing\b|\bisFirstLoad\b/,
  empty:
    /JourneyListPhase\.empty|JourneyEmpty|EmptyState|\b_empty\w*|\bisEmpty\b/,
  error:
    /AarastErrorState|JourneyListPhase\.error|\berrorMessage\b|ErrorState|\bloadError\b|\bhasError\b|AarastToast\.showError|\bshowError\b|JourneyListNotice|JourneyListState\(/,
  retry:
    /\bonRetry\b|\bretry\w*|إعادة المحاولة|أعد المحاولة|حاول مرة|حاولي مرة|أعيدي المحاولة|\bRefreshIndicator\b|onRefresh/,
  offline:
    /JourneyListPhase\.offline|OfflineStatusBanner|OfflineAudience|OfflinePendingBadge|\bisOffline\b|\bOffline\w+|readCachedFirst|\bfromCache\b|\bisStale\b|\bOfflineReads\b|\bOfflineWrites\b/,
  permission:
    /\bcan[A-Z]\w+|\bpermissions\b|\bisOwner\b|\bisReadOnly\b|\breadOnly\b|AccountContextRole|\bisOwnerMemory\b|\bsharedMember\b|\bsurface\.can/,
  manyData:
    /ListView\.builder|ListView\.separated|SliverList|SliverChildBuilderDelegate|GridView\.builder|\bloadMore\b|\bhasMore\b|\bnextPage\b|\bhasNextPage\b|Pagination|\bpaginat/,
  longText:
    /\bmaxLines\b|TextOverflow\.|\bellipsis\b|\boverflow:|\bsoftWrap\b|FittedBox|\bFlexible\(|\bExpanded\(|\bWrap\(/,
  submitGuard:
    /\b_?(isSubmitting|submitting|_busy|isBusy|_saving|isSaving|saving|_sending|sending|_working|working|_pending|_submitted|_inFlight|inFlight|isDeleting|_deleting|_acting)\b|AarastButton\([^)]*isLoading|\bbusy\b|onPressed:\s*_?(busy|submitting|saving|sending)\w*\s*\?\s*null/,
  form: /TextFormField|TextField\(|\bForm\(|JourneyField|AarastTextField|JourneyInput|AarastV3Field/,
  semantics:
    /\bSemantics\(|\bsemanticsLabel\b|\bsemanticLabel\b|\btooltip:|ExcludeSemantics|MergeSemantics|\bsemanticsSort|liveRegion/,
  touchTarget:
    /minimumSize|minHeight:\s*4\d|AarastV3Size\.touch|tapTarget|kMinInteractiveDimension|touchTarget/,
  leaveGuard:
    /confirmLeaveUnsaved|\bPopScope\b|\bWillPopScope\b|onPopInvoked|\bcanPop:|FormDraft|\b_draft\b|\bDraftKeeper\b|restoreDraft/,
};
function has(texts, re) {
  return texts.some((t) => re.test(t));
}
function stateRow(file) {
  const u = unitOf(file);
  const d = u.direct.map((f) => codeOf.get(f));
  const i = u.imported.map((f) => codeOf.get(f));
  const row = {};
  for (const [k, re] of Object.entries(tokens)) {
    row[k] = has(d, re) ? 'D' : has(i, re) ? 'I' : '-';
  }
  row.lines = u.direct.reduce((n, f) => n + files.get(f).split('\n').length, 0);
  return row;
}

// ---------------------------------------------------------------- screens
// class name -> references that are a real use: any file, but in its own file
// the declaration, the constructor, createState and State<Name> do not count.
const referencedBy = new Map();
const testRefs = new Map();
for (const name of classes.keys()) {
  referencedBy.set(name, 0);
  testRefs.set(name, 0);
}
const nameRe = new RegExp(`\\b(${[...classes.keys()].join('|')})\\b`, 'g');
for (const [f, t] of codeOf) {
  for (const m of t.matchAll(nameRe)) {
    const name = m[1];
    if (classes.get(name).file === f) {
      const ls = t.lastIndexOf('\n', m.index) + 1;
      const le = t.indexOf('\n', m.index);
      const line = t.slice(ls, le < 0 ? t.length : le);
      if (
        /^(?:abstract\s+)?class\s/.test(line) ||
        new RegExp(`^ {2}(?:const )?${name}(?:\\.\\w+)?\\(`).test(line) ||
        new RegExp(`State<${name}>`).test(line)
      ) {
        continue;
      }
    }
    referencedBy.set(name, referencedBy.get(name) + 1);
  }
}
const testDir = path.join(root, 'mobile', 'test');
const testFiles = [];
(function walkT(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) walkT(p);
    else if (e.name.endsWith('.dart')) testFiles.push(p);
  }
})(testDir);
for (const p of testFiles) {
  const t = fs.readFileSync(p, 'utf8');
  for (const m of t.matchAll(nameRe)) testRefs.set(m[1], testRefs.get(m[1]) + 1);
}
const screenClasses = [...classes.entries()].filter(
  ([n, c]) =>
    !n.startsWith('_') &&
    (/(Screen|Page)$/.test(n) || /\/screens\//.test(c.file)),
);
const routedClasses = new Set(routes.flatMap((r) => r.screens));

// ---------------------------------------------------------------- overlays
const openers = [
  ['showModalBottomSheet', 'ورقة (Flutter مباشرة)'],
  ['showAarastBottomSheet', 'ورقة (غلاف أعرست)'],
  ['showJourneySheet', 'ورقة (رحلة)'],
  ['showAarastShareSheet', 'ورقة مشاركة'],
  ['showDialog', 'نافذة'],
  ['showAdaptiveDialog', 'نافذة'],
  ['showGeneralDialog', 'نافذة'],
  ['AarastDialog', 'نافذة (غلاف أعرست)'],
  ['AlertDialog', 'نافذة (Flutter مباشرة)'],
  ['showDatePicker', 'منتقي تاريخ'],
  ['showDateRangePicker', 'منتقي تاريخ'],
  ['showTimePicker', 'منتقي وقت'],
  ['DraggableScrollableSheet', 'ورقة قابلة للسحب'],
  ['PopupMenuButton', 'قائمة منبثقة'],
  ['showMenu', 'قائمة منبثقة'],
  ['DropdownButton', 'قائمة منسدلة'],
  ['DropdownMenu', 'قائمة منسدلة'],
  ['MenuAnchor', 'قائمة منبثقة'],
];
const overlayRe = new RegExp(
  `(?<![\\w.])(${openers.map((o) => o[0]).join('|')})(?:<[^>(]*>)?\\(`,
  'g',
);
const kindOf = Object.fromEntries(openers);
function enclosing(text, idx) {
  // nearest preceding top-level / member declaration line
  const before = text.slice(0, idx).split('\n');
  for (let i = before.length - 1; i >= 0; i--) {
    const l = before[i];
    let m = l.match(/^(?:abstract\s+)?class\s+(\w+)/);
    if (m) return `class ${m[1]}`;
    m = l.match(/^(?:Future<[^>]*>\??|Future|void|bool|Widget|String\??|Object\??|\w+\??)\s+(\w+)\s*(?:<[^>]*>)?\(/);
    if (m && !/^\s/.test(l)) return `fn ${m[1]}`;
    m = l.match(/^  (?:static\s+)?(?:Future<[^>]*>\??|Future|void|bool|Widget)\s+(\w+)\s*\(/);
    if (m) return `method ${m[1]}`;
  }
  return '?';
}
const overlays = [];
for (const [f, t] of codeOf) {
  if (f === 'core/widgets/aarast_bottom_sheet.dart' || f === 'core/widgets/aarast_dialog.dart') {
    // the wrappers themselves are listed once, below
  }
  for (const m of t.matchAll(overlayRe)) {
    const lineStart = t.lastIndexOf('\n', m.index) + 1;
    const lineText = t.slice(lineStart, m.index);
    // declaration (e.g. "Future<T?> showAarastBottomSheet<T>(") is not a call
    if (/(Future<[^>]*>\??|Future|void|class|Widget)\s+$/.test(lineText)) continue;
    const open = t.indexOf('(', m.index + m[1].length);
    const block = t.slice(open, balanced(t, open));
    const content = [
      ...new Set([...block.matchAll(/\b([A-Z]\w+)\s*\(/g)].map((x) => x[1])),
    ].filter((n) => classes.has(n) || /JourneySheetBody|AarastDialog|AlertDialog/.test(n));
    overlays.push({
      api: m[1],
      kind: kindOf[m[1]],
      file: f,
      line: lineOf(t, m.index),
      enc: enclosing(t, m.index),
      content: content.slice(0, 4).join(','),
    });
  }
}
// callers of named opener functions
const fnCallers = new Map();
for (const o of overlays) {
  const m = o.enc.match(/^(?:fn|method) (\w+)/);
  if (!m) continue;
  const name = m[1];
  if (fnCallers.has(name)) continue;
  // a call `name(` or a tear-off `onTap: name,` both count as an entry
  const re = new RegExp(`(?<![\\w])${name}\\b`, 'g');
  let n = 0;
  for (const [f, t] of codeOf) {
    for (const x of t.matchAll(re)) {
      const ls = t.lastIndexOf('\n', x.index) + 1;
      const pre = t.slice(ls, x.index);
      if (/(Future<[^>]*>\??|Future|void|bool|Widget)\s+$/.test(pre)) continue;
      n++;
    }
  }
  fnCallers.set(name, n);
}

// ---------------------------------------------------------------- write
function tsv(name, header, rows, note) {
  const text =
    `# ${note}\n` + [header, ...rows].map((r) => r.join('\t')).join('\n');
  fs.writeFileSync(path.join(out, name), text + '\n');
}

routes.sort((a, b) => a.path.localeCompare(b.path));
tsv(
  'routes.tsv',
  ['path', 'screens', 'router_file:line', 'role_or_gate', 'who_can_open', 'redirect', 'tabs_for_participant', 'declared_contract', 'contract_is_fallback'],
  routes.map((r) => {
    const role = roleOf(r);
    const [contract, fallback] = resolveContract(r.path.replace(/:\w+/g, 'x1'));
    return [
      r.path,
      r.screens.join(','),
      `${r.file}:${r.line}`,
      role.gate,
      role.who,
      r.redirect ? 'redirect' : '',
      r.participantTab ? 'participantPlanTab' : '',
      contract,
      fallback ? 'fallback' : '',
    ];
  }),
  `routes: ${routes.length} GoRoute entries parsed from ${routerFiles.length} router files; access column is the node port of weddingPlanRouteAccessForPath`,
);

const routedFiles = new Map();
for (const r of routes) {
  for (const s of r.screens) {
    const c = classes.get(s);
    if (c) routedFiles.set(s, c.file);
  }
}
const stateRows = [];
for (const [name, c] of [...classes.entries()].filter(([n]) => routedClasses.has(n)).sort((a, b) => a[0].localeCompare(b[0]))) {
  const s = stateRow(c.file);
  stateRows.push([
    name,
    `${c.file}:${c.line}`,
    s.lines,
    s.loading,
    s.empty,
    s.error,
    s.retry,
    s.offline,
    s.permission,
    s.manyData,
    s.longText,
    s.submitGuard,
    s.form,
    s.semantics,
    s.touchTarget,
    s.leaveGuard,
  ]);
}
tsv(
  'screen-states.tsv',
  ['screen', 'file:line', 'unit_lines', 'loading', 'empty', 'error', 'retry', 'offline', 'permission', 'many_data', 'long_text', 'submit_guard', 'has_form', 'semantics', 'touch_target', 'leave_guard_or_draft'],
  stateRows,
  'routed screens x state tokens. D = token in the screen file or its part files; I = only in a project file it imports (one level, features/ and shared/); - = not found by token search (a candidate gap, verified by reading in the report)',
);

const overlayRows = overlays
  .sort((a, b) => (a.file + a.line).localeCompare(b.file + b.line, 'en', { numeric: true }))
  .map((o) => {
    const m = o.enc.match(/^(?:fn|method) (\w+)/);
    const callers = m ? fnCallers.get(m[1]) : '';
    const sf = stateRow(o.file);
    const role = /provider_portal/.test(o.file)
      ? 'مزود'
      : /sharing/.test(o.file)
        ? 'عريس، عروسة (دعوة وإدارة المشاركين)'
        : 'عريس، عروسة، مشارك حسب الشاشة';
    return [
      `${o.file}:${o.line}`,
      o.api,
      o.kind,
      o.enc,
      callers,
      o.content,
      role,
      sf.submitGuard,
      sf.error,
      sf.loading,
    ];
  });
tsv(
  'overlays.tsv',
  ['file:line', 'api', 'kind', 'enclosing', 'callers_of_enclosing_fn', 'content_classes', 'role_by_folder', 'submit_guard_in_file', 'error_in_file', 'loading_in_file'],
  overlayRows,
  `overlay call sites: ${overlays.length}; callers is the count of call sites of the enclosing named function (0 = no entry, an orphan sheet)`,
);

// Distinct overlay instances: no wrapper internals, and AarastDialog /
// AlertDialog inside a showDialog of the same file within 4 lines counted once.
const wrapperFiles = new Set([
  'core/widgets/aarast_bottom_sheet.dart',
  'core/widgets/aarast_dialog.dart',
  'core/experience_v3/aarast_journey_sheet.dart:27',
]);
const instances = overlays.filter((o, idx, arr) => {
  if (wrapperFiles.has(o.file) || wrapperFiles.has(`${o.file}:${o.line}`)) return false;
  if (o.api === 'AarastDialog' || o.api === 'AlertDialog') {
    return !arr.some(
      (p) => p.file === o.file && /^(showDialog|showAdaptiveDialog|showGeneralDialog)$/.test(p.api) && Math.abs(p.line - o.line) <= 4,
    );
  }
  return true;
});
const instanceKinds = {};
for (const o of instances) instanceKinds[o.kind] = (instanceKinds[o.kind] ?? 0) + 1;
tsv(
  'overlay-instances.tsv',
  ['file:line', 'api', 'kind', 'enclosing', 'entries_to_enclosing_fn'],
  instances.map((o) => {
    const m = o.enc.match(/^(?:fn|method) (\w+)/);
    return [`${o.file}:${o.line}`, o.api, o.kind, o.enc, m ? fnCallers.get(m[1]) : ''];
  }),
  `distinct overlay instances: ${instances.length} (wrapper internals removed, a dialog wrapper next to its showDialog counted once)`,
);

const screenRows = screenClasses
  .sort((a, b) => a[0].localeCompare(b[0]))
  .map(([n, c]) => [
    n,
    `${c.file}:${c.line}`,
    routedClasses.has(n) ? 'routed' : '-',
    referencedBy.get(n),
    testRefs.get(n),
    routedClasses.has(n)
      ? ''
      : referencedBy.get(n) === 0
        ? testRefs.get(n) === 0
          ? 'ORPHAN (no use, no test)'
          : 'ORPHAN (tests only)'
        : 'used-as-widget',
  ]);
tsv(
  'screens-all.tsv',
  ['class', 'file:line', 'route', 'uses_in_lib', 'refs_in_test', 'class_of_use'],
  screenRows,
  `classes named *Screen/*Page or under /screens/: ${screenClasses.length}; routed = named inside a GoRoute block`,
);

const summary = {
  libFiles: files.size,
  widgetClasses: classes.size,
  screenClasses: screenClasses.length,
  routes: routes.length,
  uniqueRoutePaths: new Set(routes.map((r) => r.path)).size,
  routedScreenClasses: screenClasses.filter(([n]) => routedClasses.has(n)).length,
  unroutedScreenClasses: screenClasses.filter(([n]) => !routedClasses.has(n)).length,
  routedClassesAll: routedClasses.size,
  routedOutsideScreenClasses: [...routedClasses].filter((n) => !screenClasses.some(([s]) => s === n)).sort(),
  orphanScreens: screenRows.filter((r) => /^ORPHAN/.test(r[5])).length,
  overlayCallSites: overlays.length,
  overlayInstances: instances.length,
  overlayInstancesByKind: instanceKinds,
  overlayInstancesWithNoEntry: instances
    .filter((o) => {
      const m = o.enc.match(/^(?:fn|method) (\w+)/);
      return m && fnCallers.get(m[1]) === 0;
    })
    .map((o) => `${o.file}:${o.line}`),
  overlaysByKind: Object.fromEntries(
    [...new Set(overlays.map((o) => o.kind))].map((k) => [k, overlays.filter((o) => o.kind === k).length]),
  ),
  routesUnmappedContract: routes
    .filter((r) => resolveContract(r.path.replace(/:\w+/g, 'x1'))[0] === 'unmapped')
    .map((r) => r.path),
  routesFallbackContract: routes
    .filter((r) => resolveContract(r.path.replace(/:\w+/g, 'x1'))[1])
    .map((r) => r.path),
  planRoutesAccessUnknown: routes
    .filter((r) => r.planRoute && r.inShell && planAccess(r.path) === 'unknown')
    .map((r) => r.path),
};
fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(summary, null, 2) + '\n');
console.log(JSON.stringify(summary, null, 2));
