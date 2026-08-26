import { FormEvent, useEffect, useMemo, useState } from 'react'
import { AnimatePresence, motion } from 'motion/react'
import {
  Activity, Bell, CalendarCheck2, CalendarDays, Check, CheckCircle2, ChevronDown,
  ChevronRight, ClipboardCheck, Clock3, Download, FileBarChart, Filter, HeartPulse,
  LayoutDashboard, LockKeyhole, LogOut, Mail, Menu, Moon, MoreHorizontal, Plus,
  Search, Settings, ShieldCheck, Sparkles, Stethoscope, Sun, UserRoundCheck,
  UsersRound, WandSparkles, X, XCircle,
} from 'lucide-react'
import { Area, AreaChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { Role, sampleShifts, Shift, supabase, useApp } from './lib'
import { can, permissions, roleLabels, type UserRole } from './modules/erp/roles'
import { hospitals } from './modules/erp/hospitals'
import { exportRosterCsv, printRoster } from './modules/roster/export'

type Page = 'Dashboard' | 'Duty Roster' | 'Nurses' | 'Leave Requests' | 'Attendance' | 'Reports' | 'Settings'
type Notice = { type: 'success' | 'info'; message: string } | null

const chart = [
  { day: 'Mon', hours: 168 }, { day: 'Tue', hours: 174 }, { day: 'Wed', hours: 162 },
  { day: 'Thu', hours: 181 }, { day: 'Fri', hours: 176 }, { day: 'Sat', hours: 184 }, { day: 'Sun', hours: 170 },
]
const nav: Array<{ name: Page; icon: typeof LayoutDashboard; badge?: number }> = [
  { name: 'Dashboard', icon: LayoutDashboard }, { name: 'Duty Roster', icon: CalendarDays },
  { name: 'Nurses', icon: UsersRound }, { name: 'Leave Requests', icon: Clock3, badge: 4 },
  { name: 'Attendance', icon: ClipboardCheck }, { name: 'Reports', icon: FileBarChart },
  { name: 'Settings', icon: Settings },
]
const roleKey = (role: Role): UserRole => ({ 'Super Admin':'SUPER_ADMIN', 'Hospital Admin':'HOSPITAL_ADMIN', Sister:'SISTER', Nurse:'NURSE', Doctor:'DOCTOR' })[role] as UserRole
const pageAccess: Record<Page, UserRole[]> = {
  Dashboard:['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER','NURSE','DOCTOR'], 'Duty Roster':['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER','NURSE','DOCTOR'],
  Nurses:['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER'], 'Leave Requests':['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER','NURSE'],
  Attendance:['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER','NURSE','DOCTOR'], Reports:['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER'], Settings:['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER','NURSE'],
}
const nurses = [
  { initials: 'AS', name: 'Amara Silva', id: 'NUR-0018', ward: 'Intensive Care', skill: 'Senior RN · ICU', shift: 'Morning', status: 'On duty' },
  { initials: 'NP', name: 'Nimali Perera', id: 'NUR-0023', ward: 'Surgical', skill: 'RN · Surgical', shift: 'Evening', status: 'On duty' },
  { initials: 'FR', name: 'Fathima Rizvi', id: 'NUR-0031', ward: 'Emergency', skill: 'RN · Emergency', shift: 'Night', status: 'On leave' },
  { initials: 'SF', name: 'Sajini Fernando', id: 'NUR-0040', ward: 'Pediatric', skill: 'RN · Pediatric', shift: 'Morning', status: 'On duty' },
  { initials: 'KS', name: 'Kavindi Jayasuriya', id: 'NUR-0046', ward: 'Medical', skill: 'RN · General', shift: 'Evening', status: 'Off duty' },
]
const leaveRequests = [
  { name: 'Fathima Rizvi', initials: 'FR', type: 'Medical leave', dates: '26–28 Aug 2026', days: 3, requested: 'Today, 08:42', reason: 'Medical appointment', status: 'Pending' },
  { name: 'Dinithi Lakmal', initials: 'DL', type: 'Annual leave', dates: '01–05 Sep 2026', days: 5, requested: 'Yesterday, 16:10', reason: 'Family commitment', status: 'Pending' },
  { name: 'Sajini Fernando', initials: 'SF', type: 'Casual leave', dates: '30 Aug 2026', days: 1, requested: '24 Aug, 11:25', reason: 'Personal matter', status: 'Approved' },
  { name: 'Tharushi Senanayake', initials: 'TS', type: 'Annual leave', dates: '10–12 Sep 2026', days: 3, requested: '23 Aug, 09:05', reason: 'Planned travel', status: 'Pending' },
]

export default function App() {
  const { role, setRole, dark, toggleDark } = useApp()
  const [page, setPage] = useState<Page>('Dashboard')
  const [mobileOpen, setMobileOpen] = useState(false)
  const [collapsed, setCollapsed] = useState(false)
  const [loggedIn, setLoggedIn] = useState(false)
  const [shifts, setShifts] = useState<Shift[]>(sampleShifts)
  const [notice, setNotice] = useState<Notice>(null)
  const accessRole = roleKey(role)
  const visibleNav = nav.filter(item => pageAccess[item.name].includes(accessRole))

  useEffect(() => {
    if (!notice) return
    const timer = window.setTimeout(() => setNotice(null), 3200)
    return () => window.clearTimeout(timer)
  }, [notice])

  if (!loggedIn) return <Login onLogin={() => setLoggedIn(true)} />

  const notify = (message: string, type: 'success' | 'info' = 'success') => setNotice({ message, type })
  const renderPage = () => {
    if (page === 'Dashboard') return <Dashboard shifts={shifts} setShifts={setShifts} goRoster={() => setPage('Duty Roster')} notify={notify} role={accessRole} />
    if (page === 'Duty Roster') return <Roster shifts={shifts} setShifts={setShifts} notify={notify} role={accessRole} />
    if (page === 'Nurses') return <NursesPage notify={notify} role={accessRole} />
    if (page === 'Leave Requests') return <LeavePage notify={notify} role={accessRole} />
    if (page === 'Attendance') return <AttendancePage />
    if (page === 'Reports') return <ReportsPage notify={notify} />
    return <SettingsPage dark={dark} toggleDark={toggleDark} notify={notify} role={accessRole} />
  }

  return <div className={`app ${dark ? 'dark' : ''} ${collapsed ? 'sidebar-collapsed' : ''}`}>
    <aside className={`sidebar ${mobileOpen ? 'open' : ''}`} aria-label="Main navigation">
      <div className="brand">
        <div className="brand-mark"><HeartPulse size={22} /></div>
        <div className="brand-copy"><strong>NurseFlow</strong><span>Hospital intelligence</span></div>
        <button className="mobile-close icon-button" aria-label="Close menu" onClick={() => setMobileOpen(false)}><X /></button>
      </div>
      <div className="nav-label">WORKSPACE</div>
      <nav>{visibleNav.map(({ name, icon: Icon, badge }) => <button key={name} title={collapsed ? name : undefined} className={page === name ? 'active' : ''} onClick={() => { setPage(name); setMobileOpen(false) }}><Icon size={19} /><span>{name}</span>{badge && <b>{badge}</b>}</button>)}</nav>
      <div className="help-card"><Sparkles size={20} /><strong>Need assistance?</strong><span>Hospital setup and roster guide</span><button onClick={() => notify('Quick-start guide is ready to connect.', 'info')}>Open guide <ChevronRight size={15} /></button></div>
      <button className="profile" onClick={() => setLoggedIn(false)} title="Sign out"><Avatar initials="AS" /><span className="profile-copy"><strong>Amara Silva</strong><small>{role} workspace</small></span><LogOut size={17} /></button>
    </aside>
    {mobileOpen && <button className="overlay" aria-label="Close navigation" onClick={() => setMobileOpen(false)} />}
    <main className="content">
      <header>
        <button className="icon-button mobile-menu" aria-label="Open menu" onClick={() => setMobileOpen(true)}><Menu /></button>
        <button className="icon-button desktop-toggle" aria-label={collapsed ? 'Expand sidebar' : 'Collapse sidebar'} onClick={() => setCollapsed(!collapsed)}><Menu /></button>
        <div className="global-search"><Search size={18} /><input aria-label="Global search" placeholder="Search nurses, wards or shifts…" /></div>
        <div className="header-actions">
          <label className="role-select"><span>View as</span><select aria-label="Role preview" value={role} onChange={e => { const next=e.target.value as Role; setRole(next); if(!pageAccess[page].includes(roleKey(next))) setPage('Dashboard') }}><option>Super Admin</option><option>Hospital Admin</option><option>Sister</option><option>Doctor</option><option>Nurse</option></select><ChevronDown size={14} /></label>
          <button className="icon-button" aria-label={dark ? 'Use light mode' : 'Use dark mode'} onClick={toggleDark}>{dark ? <Sun /> : <Moon />}</button>
          <button className="icon-button notification-button" aria-label="Notifications" onClick={() => notify('You have 4 leave requests to review.', 'info')}><Bell /><i /></button>
          <Avatar initials="AS" compact />
        </div>
      </header>
      <AnimatePresence mode="wait"><motion.section key={page} className="page" initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -6 }} transition={{ duration: .18 }}>{renderPage()}</motion.section></AnimatePresence>
    </main>
    <AnimatePresence>{notice && <motion.div className={`toast ${notice.type}`} role="status" initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: 12 }}><CheckCircle2 size={19} /><span>{notice.message}</span><button aria-label="Dismiss notification" onClick={() => setNotice(null)}><X size={15} /></button></motion.div>}</AnimatePresence>
  </div>
}

function Login({ onLogin }: { onLogin: () => void }) {
  const [email, setEmail] = useState('admin@nurseflow.lk')
  const [password, setPassword] = useState('nurseflow123')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  useEffect(() => { supabase?.auth.getSession().then(({ data }) => { if (data.session) onLogin() }) }, [onLogin])
  async function submit(e: FormEvent) {
    e.preventDefault(); setError(''); setBusy(true)
    try {
      if (supabase) { const { error: authError } = await supabase.auth.signInWithPassword({ email, password }); if (authError) throw authError }
      onLogin()
    } catch (err) { setError(err instanceof Error ? err.message : 'Unable to sign in. Please try again.') } finally { setBusy(false) }
  }
  return <div className="login-shell">
    <section className="login-visual"><div className="login-logo"><span><HeartPulse /></span>NurseFlow</div><div className="login-message"><span className="eyebrow light">SMART HOSPITAL OPERATIONS</span><h1>Better rosters.<br />Healthier teams.</h1><p>Fair, safe nursing schedules built for modern Sri Lankan hospitals.</p><div className="trust-row"><span><Check /> Safe staffing</span><span><Check /> Fair allocation</span><span><Check /> 24/7 visibility</span></div></div><div className="pulse-orb"><Activity size={46} /><span>96%</span><small>attendance today</small></div></section>
    <section className="login-panel"><form className="login-card" onSubmit={submit}><div className="mobile-brand"><span><HeartPulse /></span>NurseFlow</div><span className="eyebrow">WELCOME BACK</span><h2>Sign in to your workspace</h2><p>Use your hospital account to continue.</p>
      <label>Email address<div className="input-with-icon"><Mail size={17} /><input required type="email" autoComplete="email" value={email} onChange={e => setEmail(e.target.value)} /></div></label>
      <label>Password<div className="input-with-icon"><LockKeyhole size={17} /><input required type="password" autoComplete="current-password" value={password} onChange={e => setPassword(e.target.value)} /></div></label>
      {error && <div className="form-error"><XCircle size={16} />{error}</div>}
      <div className="login-options"><label><input type="checkbox" /> Remember me</label><button type="button">Forgot password?</button></div>
      <button className="primary full" type="submit" disabled={busy}>{busy ? 'Signing in…' : 'Sign in securely'}<ChevronRight size={18} /></button>
      <small className="secure-note"><ShieldCheck size={15} />Protected with role-based access</small>
    </form><span className="copyright">© 2026 JM Solutions. All rights reserved.</span></section>
  </div>
}

function PageHeading({ eyebrow, title, description, actions }: { eyebrow: string; title: string; description: string; actions?: React.ReactNode }) {
  return <div className="page-heading"><div><span className="eyebrow">{eyebrow}</span><h1>{title}</h1><p>{description}</p></div>{actions && <div className="page-actions">{actions}</div>}</div>
}

function Dashboard({ shifts, setShifts, goRoster, notify, role }: { shifts: Shift[]; setShifts: (s: Shift[]) => void; goRoster: () => void; notify: (m: string) => void; role: UserRole }) {
  const [generating, setGenerating] = useState(false)
  const generate = () => { setGenerating(true); window.setTimeout(() => { setShifts(shifts.map(s => ({ ...s, status: 'Draft' }))); setGenerating(false); notify('Draft roster generated. Open Duty Roster to review and approve.') }, 800) }
  return <>
    <PageHeading eyebrow="WEDNESDAY, 26 AUGUST 2026" title="Good afternoon, Amara" description={role === 'NURSE' ? 'Here is your personal duty and leave overview.' : role === 'DOCTOR' ? 'Here is the authorised ward coverage overview.' : role === 'SISTER' ? 'Here is today’s staffing overview for Intensive Care Unit.' : 'Here’s today’s hospital staffing overview.'} actions={can(role,'roster.generate.hospital') || can(role,'roster.generate.ward') ? <button className="primary" onClick={generate} disabled={generating}><WandSparkles size={18} />{generating ? 'Generating fair roster…' : 'Generate duty roster'}</button> : undefined} />
    <div className="stats">{role === 'NURSE' ? <><Stat icon={Stethoscope} tone="blue" value="Morning" label="Today’s duty" delta="Medical Ward"/><Stat icon={CalendarDays} tone="green" value="28 Aug" label="Next duty" delta="Evening shift"/><Stat icon={Clock3} tone="amber" value="126h" label="Monthly hours" delta="Within limit"/><Stat icon={CalendarCheck2} tone="purple" value="12 days" label="Leave balance" delta="2 pending"/></> : <><Stat icon={UsersRound} tone="blue" value="42" label="Nurses on duty" delta="92% coverage" /><Stat icon={CalendarDays} tone="green" value="18" label="Today’s shifts" delta="All wards covered" /><Stat icon={Clock3} tone="amber" value={role === 'DOCTOR' ? '3' : '4'} label={role === 'DOCTOR' ? 'Wards covered' : 'Leave requests'} delta={role === 'DOCTOR' ? 'Clinical view' : 'Need review'} warning={role !== 'DOCTOR'} /><Stat icon={UserRoundCheck} tone="purple" value="96%" label="Attendance" delta="+2.4% this week" /></>}</div>
    <div className="dashboard-grid"><article className="card workload"><CardHead title="Weekly staffing hours" description="Assigned nursing hours by day" action={<button className="icon-plain" aria-label="Chart options"><MoreHorizontal /></button>} /><div className="chart"><ResponsiveContainer width="100%" height="100%"><AreaChart data={chart}><defs><linearGradient id="hours" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#1677ff" stopOpacity={.28} /><stop offset="100%" stopColor="#1677ff" stopOpacity={0} /></linearGradient></defs><CartesianGrid strokeDasharray="4 4" vertical={false} stroke="var(--grid)" /><XAxis dataKey="day" axisLine={false} tickLine={false} tick={{ fill: 'var(--muted)', fontSize: 11 }} /><YAxis axisLine={false} tickLine={false} domain={[140, 200]} tick={{ fill: 'var(--muted)', fontSize: 11 }} /><Tooltip contentStyle={{ borderRadius: 12, border: '1px solid var(--border)', background: 'var(--panel)', color: 'var(--text)' }} /><Area type="monotone" dataKey="hours" stroke="#1677ff" strokeWidth={3} fill="url(#hours)" /></AreaChart></ResponsiveContainer></div></article>
      <article className="card coverage"><CardHead title="Ward coverage" description="Live staffing status" action={<span className="live"><i />Live</span>} />{[['Emergency','12 / 12','100%'],['ICU','8 / 8','100%'],['Medical','9 / 10','90%'],['Surgical','7 / 8','88%'],['Pediatric','6 / 6','100%']].map(([ward,count,percent]) => <div className="coverage-row" key={ward}><div><strong>{ward}</strong><span>{count} nurses</span></div><div className="progress"><i style={{ width: percent }} /></div><b>{percent}</b></div>)}</article></div>
    <article className="card schedule"><CardHead title="Upcoming duty schedule" description="Next assigned shifts across all wards" action={<button className="text-button" onClick={goRoster}>View full roster <ChevronRight size={16} /></button>} /><ShiftTable shifts={shifts.slice(0, 4)} /></article>
  </>
}

function Stat({ icon: Icon, tone, value, label, delta, warning }: { icon: typeof UsersRound; tone: string; value: string; label: string; delta: string; warning?: boolean }) { return <article className="stat"><div className={`stat-icon ${tone}`}><Icon /></div><div className="stat-copy"><span>{label}</span><strong>{value}</strong><small className={warning ? 'warning' : ''}><CheckCircle2 size={13} />{delta}</small></div></article> }

function Roster({ shifts, setShifts, notify, role }: { shifts: Shift[]; setShifts: (s: Shift[]) => void; notify: (m: string) => void; role: UserRole }) {
  const [busy, setBusy] = useState(false)
  const [hospitalId, setHospitalId] = useState('10000000-0000-0000-0000-000000000001')
  const [wardId, setWardId] = useState(role === 'SISTER' ? '20000000-0000-0000-0000-000000000001' : 'all')
  const [month, setMonth] = useState('2026-09')
  const [workflow, setWorkflow] = useState('Draft')
  const [fairness, setFairness] = useState(94)
  const [coverage, setCoverage] = useState(100)
  const [critical, setCritical] = useState(0)
  useEffect(() => { if (role === 'SISTER') { setHospitalId(hospitals[0].id); setWardId(hospitals[0].wards[0].id) } }, [role])
  const hospital = hospitals.find(item => item.id === hospitalId) ?? hospitals[0]
  const wards = hospital.wards
  const wardName = wardId === 'all' ? 'All wards' : wards.find(item => item.id === wardId)?.name ?? 'Selected ward'
  const drafts = useMemo(() => shifts.filter(s => s.status === 'Draft').length, [shifts])
  const canGenerate = can(role, wardId === 'all' ? 'roster.generate.hospital' : 'roster.generate.ward')
  const canApprove = can(role, 'roster.approve')
  const canPublish = can(role, 'roster.publish')
  const generate = async () => {
    if (!canGenerate) return notify('Your role has read-only roster access.')
    setBusy(true)
    try {
      const token = (await supabase?.auth.getSession())?.data.session?.access_token
      const headers: Record<string,string> = {'content-type':'application/json'}
      if (token) headers.authorization = `Bearer ${token}`
      const res = await fetch('/api/generate-roster', { method:'POST', headers, body:JSON.stringify({ hospitalId, wardId, month, actorRole:role, requiredPerShift:1 }) })
      if (!res.ok) throw new Error((await res.json()).error ?? 'Generation failed')
      const data = await res.json(); setShifts(data.shifts); setFairness(data.fairnessScore); setCoverage(data.coveragePercentage); setCritical(data.issues.filter((item:{level:string}) => item.level === 'critical').length); setWorkflow('Generated'); notify('Monthly draft roster generated and validated.')
    } catch (error) { notify(error instanceof Error ? error.message : 'Roster generation failed.') } finally { setBusy(false) }
  }
  const approve = () => { if (critical) return notify('Critical validation errors must be resolved first.'); setWorkflow('Approved'); notify('Roster approved successfully.') }
  const publish = () => { if (critical || workflow !== 'Approved') return notify('Approve the valid roster before publishing.'); setShifts(shifts.map(s => ({...s,status:'Published'}))); setWorkflow('Published'); notify('Roster published and staff notifications prepared.') }
  return <div className="roster-print-area"><div className="print-heading"><strong>{hospital.name}</strong><span>{wardName} · {month} monthly duty roster</span></div><PageHeading eyebrow="ROSTER PLANNING" title="Monthly duty roster" description="Generate, validate, approve and publish fair nursing assignments." actions={<>{role === 'SISTER' && workflow === 'Generated' && <button className="secondary" onClick={() => { setWorkflow('Admin Review'); notify('Roster submitted to the Hospital Admin.') }}><CheckCircle2 size={18}/>Submit for approval</button>}{canApprove && workflow !== 'Approved' && workflow !== 'Published' && <button className="secondary" onClick={approve}><CheckCircle2 size={18}/>Approve</button>}{canPublish && <button className="secondary" onClick={publish} disabled={workflow === 'Published'}><ShieldCheck size={18}/>{workflow === 'Published' ? 'Published' : 'Publish'}</button>}<button className="primary" onClick={generate} disabled={busy || !canGenerate}><WandSparkles size={18}/>{busy ? 'Optimizing month…' : canGenerate ? 'Generate roster' : 'Read-only access'}</button></>} />
    <div className="card roster-controls"><label>Hospital<select value={hospitalId} disabled={role !== 'SUPER_ADMIN'} onChange={event => { setHospitalId(event.target.value); setWardId('all') }}>{hospitals.map(item => <option key={item.id} value={item.id}>{item.name}</option>)}</select></label><label>Ward<select value={wardId} disabled={role === 'NURSE' || role === 'DOCTOR' || role === 'SISTER'} onChange={event => setWardId(event.target.value)}>{role !== 'SISTER' && <option value="all">All wards</option>}{wards.map(ward => <option key={ward.id} value={ward.id}>{ward.name} · Sister {ward.sister}</option>)}</select></label><label>Month<input type="month" value={month} onChange={event => setMonth(event.target.value)} /></label><div><span>Workflow</span><Status value={workflow} /></div></div>
    <div className="roster-metrics"><MiniStat label="Fairness score" value={`${fairness}%`} note="Night and weekend balance"/><MiniStat label="Coverage" value={`${coverage}%`} note="Required positions filled"/><MiniStat label="Validation" value={critical ? `${critical} critical` : 'Passed'} note={critical ? 'Resolve before publish' : 'Safe to approve'}/><MiniStat label="Assignments" value={String(shifts.length)} note={`${drafts} draft duties`}/></div>
    <div className="insight-banner"><Sparkles /><div><strong>Smart monthly assignment engine</strong><span>Checks ward ownership, skills, approved leave, unavailable dates, medical restrictions, monthly hours, consecutive days and night-duty fairness.</span></div><span className="score">{workflow}</span></div>
    <article className="card schedule"><CardHead title={`${month} roster`} description={`${hospital.name} · ${wardName} · ${shifts.length} assignments`} action={<div className="table-actions"><button className="secondary" onClick={() => exportRosterCsv(shifts,hospital.name,wardName,month)} disabled={!can(role,'roster.export')}><Download size={16}/>CSV</button><button className="secondary" onClick={printRoster} disabled={!can(role,'roster.export')}><FileBarChart size={16}/>Print / PDF</button></div>} /><ShiftTable shifts={shifts} /></article><div className="print-footer">Generated by NurseFlow · © 2026 JM Solutions · Administrator: {hospital.admin}</div></div>
}

function NursesPage({ notify, role }: { notify: (m: string) => void; role: UserRole }) {
  const [query, setQuery] = useState('')
  const filtered = nurses.filter(n => `${n.name} ${n.ward} ${n.id}`.toLowerCase().includes(query.toLowerCase()))
  return <><PageHeading eyebrow="WORKFORCE DIRECTORY" title="Nursing team" description="Manage staff profiles, skills, wards and availability." actions={can(role,'nurses.manage') && <button className="primary" onClick={() => notify('New nurse form is ready to connect.')}><Plus size={18} />Add nurse</button>} />
    <div className="mini-stats"><MiniStat label="Total nurses" value="68" note="Across 7 wards" /><MiniStat label="On duty now" value="42" note="61.8% of team" /><MiniStat label="On approved leave" value="6" note="Next 7 days" /></div>
    <article className="card data-card"><div className="toolbar"><div className="table-search"><Search size={17} /><input value={query} onChange={e => setQuery(e.target.value)} placeholder="Search by name, ID or ward" /></div><button className="secondary"><Filter size={16} />All wards</button></div><div className="table-wrap"><table><thead><tr><th>Nurse</th><th>Staff ID</th><th>Ward</th><th>Current shift</th><th>Status</th><th aria-label="Actions" /></tr></thead><tbody>{filtered.map(n => <tr key={n.id}><td><div className="person-cell"><Avatar initials={n.initials} /><span><strong>{n.name}</strong><small>{n.skill}</small></span></div></td><td>{n.id}</td><td>{n.ward}</td><td><span className={`shift ${n.shift.toLowerCase()}`}>{n.shift}</span></td><td><Status value={n.status} /></td><td><button className="row-action" aria-label={`View ${n.name}`}><ChevronRight /></button></td></tr>)}</tbody></table></div>{filtered.length === 0 && <div className="empty-inline">No nurses match your search.</div>}</article></>
}

function LeavePage({ notify, role }: { notify: (m: string) => void; role: UserRole }) {
  const [items, setItems] = useState(leaveRequests)
  const update = (name: string, status: 'Approved' | 'Declined') => { setItems(items.map(i => i.name === name ? { ...i, status } : i)); notify(`${name}'s leave request was ${status.toLowerCase()}.`) }
  return <><PageHeading eyebrow="LEAVE MANAGEMENT" title="Leave requests" description="Review requests while protecting ward coverage." actions={role === 'NURSE' ? <button className="primary"><Plus size={18} />New request</button> : undefined} />
    <div className="leave-layout"><article className="card data-card"><div className="tab-row"><button className="active">Pending <b>{items.filter(i => i.status === 'Pending').length}</b></button><button>Approved</button><button>Declined</button></div><div className="request-list">{items.filter(item => role !== 'NURSE' || item.name === 'Fathima Rizvi').map(item => <div className="request-item" key={item.name}><Avatar initials={item.initials} /><div className="request-main"><div><strong>{item.name}</strong><span>{item.type} · {item.days} {item.days === 1 ? 'day' : 'days'}</span></div><div className="request-meta"><span><CalendarDays />{item.dates}</span><span><Clock3 />{item.requested}</span></div><p>{item.reason}</p></div><div className="request-actions">{item.status === 'Pending' && can(role,'leave.review') ? <><button className="approve" onClick={() => update(item.name, 'Approved')}><Check />Approve</button><button className="decline" onClick={() => update(item.name, 'Declined')}><X />Decline</button></> : <Status value={item.status} />}</div></div>)}</div></article>
      <aside className="card coverage-summary"><CardHead title="Coverage impact" description="If all pending requests are approved" /><div className="donut"><strong>89%</strong><span>projected coverage</span></div><div className="summary-line"><span>Wards affected</span><strong>3</strong></div><div className="summary-line"><span>Replacement shifts</span><strong>7</strong></div><div className="summary-line"><span>Critical gaps</span><strong className="good">0</strong></div><p><ShieldCheck />All requests can be covered within safe staffing limits.</p></aside></div></>
}

function AttendancePage() {
  const rows = nurses.slice(0, 4).map((n, i) => ({ ...n, in: ['06:47','13:52','21:51','06:55'][i], out: ['14:06','22:03','—','14:10'][i], hours: ['7h 19m','8h 11m','In progress','7h 15m'][i] }))
  return <><PageHeading eyebrow="LIVE ATTENDANCE" title="Attendance" description="Track check-ins, shift hours and exceptions in real time." actions={<button className="secondary"><Download size={17} />Export log</button>} />
    <div className="stats"><Stat icon={UserRoundCheck} tone="green" value="42" label="Checked in" delta="All on time" /><Stat icon={Clock3} tone="blue" value="6" label="Due next hour" delta="Evening shift" /><Stat icon={XCircle} tone="amber" value="2" label="Late arrivals" delta="Needs review" warning /><Stat icon={CalendarCheck2} tone="purple" value="96%" label="Attendance rate" delta="Above target" /></div>
    <article className="card data-card"><CardHead title="Today’s attendance" description="Wednesday, 26 August 2026" action={<span className="live"><i />Live updates</span>} /><div className="table-wrap"><table><thead><tr><th>Nurse</th><th>Ward</th><th>Check in</th><th>Check out</th><th>Hours</th><th>Status</th></tr></thead><tbody>{rows.map((n, i) => <tr key={n.id}><td><div className="person-cell"><Avatar initials={n.initials} /><strong>{n.name}</strong></div></td><td>{n.ward}</td><td>{n.in}</td><td>{n.out}</td><td>{n.hours}</td><td><Status value={i === 2 ? 'On duty' : 'Completed'} /></td></tr>)}</tbody></table></div></article></>
}

function ReportsPage({ notify }: { notify: (m: string) => void }) {
  const cards = [{ icon: CalendarDays, title: 'Roster summary', text: 'Shift distribution, coverage and duty hours.', tone: 'blue' }, { icon: UserRoundCheck, title: 'Attendance report', text: 'Presence, lateness and monthly attendance.', tone: 'green' }, { icon: Clock3, title: 'Leave analysis', text: 'Leave patterns, balances and coverage impact.', tone: 'amber' }, { icon: UsersRound, title: 'Workforce utilization', text: 'Workload, overtime and ward allocation.', tone: 'purple' }]
  return <><PageHeading eyebrow="INSIGHTS & ANALYTICS" title="Reports" description="Generate operational reports for confident staffing decisions." actions={<button className="primary" onClick={() => notify('Custom report builder is ready to connect.')}><Plus size={18} />Create report</button>} /><div className="report-grid">{cards.map(({ icon: Icon, title, text, tone }) => <article className="card report-card" key={title}><div className={`stat-icon ${tone}`}><Icon /></div><h3>{title}</h3><p>{text}</p><div><button className="text-button">View report <ChevronRight /></button><button className="icon-plain" aria-label={`Download ${title}`} onClick={() => notify(`${title} export prepared.`)}><Download /></button></div></article>)}</div>
    <article className="card data-card"><CardHead title="Recently generated" description="Reports created by your team" /><div className="recent-report"><div className="file-icon"><FileBarChart /></div><div><strong>July 2026 monthly staffing report</strong><span>PDF · Generated 01 Aug 2026 by Amara Silva</span></div><Status value="Ready" /><button className="secondary"><Download size={16} />Download</button></div></article></>
}

function SettingsPage({ dark, toggleDark, notify, role }: { dark: boolean; toggleDark: () => void; notify: (m: string) => void; role: UserRole }) {
  const [emailAlerts, setEmailAlerts] = useState(true); const [rosterAlerts, setRosterAlerts] = useState(true)
  return <><PageHeading eyebrow="SYSTEM PREFERENCES" title="Settings" description="Configure hospital details, rules, notifications and access privileges." /><div className="settings-layout"><div className="settings-nav"><button className="active"><Stethoscope />Hospital profile</button><button><ShieldCheck />Roster rules</button><button><Bell />Notifications</button><button><UsersRound />Roles & access</button></div><article className="card settings-card"><div><h3>Hospital profile</h3><p>Basic information used across schedules and reports.</p></div><div className="form-grid"><label>Hospital name<input defaultValue="Colombo General Hospital" readOnly={role !== 'SUPER_ADMIN' && role !== 'HOSPITAL_ADMIN'} /></label><label>Hospital type<select defaultValue="Government hospital" disabled={role !== 'SUPER_ADMIN' && role !== 'HOSPITAL_ADMIN'}><option>Government hospital</option><option>Private hospital</option><option>Nursing home</option></select></label><label>District<select defaultValue="Colombo" disabled={role !== 'SUPER_ADMIN' && role !== 'HOSPITAL_ADMIN'}><option>Colombo</option><option>Gampaha</option><option>Kandy</option><option>Galle</option></select></label><label>Time zone<input value="Asia/Colombo (UTC+05:30)" readOnly /></label></div><hr /><div className="preference-row"><div><strong>Dark appearance</strong><span>Reduce glare in low-light nursing stations.</span></div><Toggle checked={dark} onChange={toggleDark} /></div><div className="preference-row"><div><strong>Email notifications</strong><span>Receive important staffing and leave updates.</span></div><Toggle checked={emailAlerts} onChange={() => setEmailAlerts(!emailAlerts)} /></div><div className="preference-row"><div><strong>Roster change alerts</strong><span>Notify affected staff after published changes.</span></div><Toggle checked={rosterAlerts} onChange={() => setRosterAlerts(!rosterAlerts)} /></div><div className="settings-footer"><button className="primary" onClick={() => notify('Settings saved successfully.')}><Check size={17} />Save changes</button></div></article></div>
    <article className="card access-card"><CardHead title={`${roleLabels[role]} access privileges`} description="UI actions are mirrored by backend validation and Supabase Row Level Security."/><div className="permission-list">{permissions[role].map(permission => <span key={permission}><Check size={12}/>{permission.replaceAll('.',' ')}</span>)}</div></article>
    {(role === 'SUPER_ADMIN' || role === 'HOSPITAL_ADMIN') && <article className="card hospital-access"><CardHead title="Hospital administration" description="Minimum three hospitals with one accountable administrator and one Sister per ward."/><div className="hospital-grid">{hospitals.map(hospital => <div key={hospital.id}><strong>{hospital.name}</strong><span>Admin: {hospital.admin}</span><small>{hospital.wards.length} wards · Maximum 10 nurses per ward</small>{hospital.wards.map(ward => <p key={ward.id}>{ward.name}<b>Sister {ward.sister} · {ward.nurseCount}/10 nurses</b></p>)}</div>)}</div></article>}
  </>
}

function CardHead({ title, description, action }: { title: string; description: string; action?: React.ReactNode }) { return <div className="card-head"><div><h3>{title}</h3><p>{description}</p></div>{action}</div> }
function MiniStat({ label, value, note }: { label: string; value: string; note: string }) { return <article className="card mini-stat"><span>{label}</span><strong>{value}</strong><small>{note}</small></article> }
function Avatar({ initials, compact = false }: { initials: string; compact?: boolean }) { return <div className={`avatar ${compact ? 'compact' : ''}`}>{initials}</div> }
function Status({ value }: { value: string }) { return <span className={`status ${value.toLowerCase().replace(' ', '-')}`}><i />{value}</span> }
function Toggle({ checked, onChange }: { checked: boolean; onChange: () => void }) { return <button className={`toggle ${checked ? 'on' : ''}`} role="switch" aria-checked={checked} onClick={onChange}><i /></button> }

function ShiftTable({ shifts }: { shifts: Shift[] }) { return <div className="table-wrap"><table><thead><tr><th>Date</th><th>Shift</th><th>Ward</th><th>Assigned nurse</th><th>Status</th><th aria-label="Actions" /></tr></thead><tbody>{shifts.map(s => <tr key={s.id}><td><div className="date-cell"><b>{s.day}</b><strong>{s.date}</strong></div></td><td><span className={`shift ${s.type.toLowerCase()}`}>{s.type}</span></td><td>{s.ward}</td><td><div className="person-cell"><Avatar initials={s.nurse.split(' ').map(x => x[0]).join('')} /><span><strong>{s.nurse}</strong><small>{s.skill}</small></span></div></td><td><Status value={s.status} /></td><td><button className="row-action" aria-label={`Open shift for ${s.nurse}`}><ChevronRight /></button></td></tr>)}</tbody></table></div> }
