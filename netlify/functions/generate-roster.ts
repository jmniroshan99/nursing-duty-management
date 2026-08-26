import type { Handler } from '@netlify/functions'
import { createClient } from '@supabase/supabase-js'
import { z } from 'zod'
import { generateRoster } from './roster-engine/generator'
import type { Nurse, ShiftName, ShiftRequirement } from './roster-engine/types'

type RosterInput = { hospitalId:string; wardId:string; month:string; actorRole:'SUPER_ADMIN'|'HOSPITAL_ADMIN'|'SISTER'; requiredPerShift:number; maxMonthlyHours:number; maxConsecutiveDays:number; maxNightDuties:number }

const inputSchema = z.object({
  hospitalId: z.string().uuid().default('10000000-0000-0000-0000-000000000001'),
  wardId: z.string().default('all'),
  month: z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/).default('2026-09'),
  actorRole: z.enum(['SUPER_ADMIN','HOSPITAL_ADMIN','SISTER']).default('HOSPITAL_ADMIN'),
  requiredPerShift: z.number().int().min(1).max(10).default(1),
  maxMonthlyHours: z.number().int().min(48).max(240).default(180),
  maxConsecutiveDays: z.number().int().min(1).max(10).default(6),
  maxNightDuties: z.number().int().min(1).max(15).default(8),
})

const hospitals = {
  '10000000-0000-0000-0000-000000000001': [{ id:'20000000-0000-0000-0000-000000000001', name:'Intensive Care Unit', skill:'ICU' },{ id:'20000000-0000-0000-0000-000000000002', name:'Medical Ward', skill:'General' },{ id:'20000000-0000-0000-0000-000000000003', name:'Emergency Unit', skill:'Emergency' }],
  '10000000-0000-0000-0000-000000000002': [{ id:'20000000-0000-0000-0000-000000000004', name:'Surgical Ward', skill:'Surgical' },{ id:'20000000-0000-0000-0000-000000000005', name:'Pediatric Ward', skill:'Pediatric' }],
  '10000000-0000-0000-0000-000000000003': [{ id:'20000000-0000-0000-0000-000000000006', name:'Medical Ward', skill:'General' },{ id:'20000000-0000-0000-0000-000000000007', name:'Maternity Ward', skill:'Maternity' }],
} as const

const firstNames = ['Amara','Nimali','Fathima','Sajini','Kavindi','Tharushi','Dinithi','Ishara','Shalini','Hiruni']
const lastNames = ['Silva','Perera','Rizvi','Fernando','Jayasuriya','Senanayake','Lakmal','Kumari','Dias','De Silva']

function demoNurses(hospitalId: keyof typeof hospitals, wardId: string, skill: string, options: RosterInput): Nurse[] {
  return firstNames.map((firstName, index) => ({
    id: `${wardId}-n${index + 1}`, name: `${firstName} ${lastNames[index]}`, hospitalId, wardId,
    grade: index < 2 ? 'Senior RN' : 'RN', skills: ['General', skill],
    maxMonthlyHours: options.maxMonthlyHours, maxConsecutiveDays: options.maxConsecutiveDays,
    maxNightDuties: options.maxNightDuties, previousMonthHours: 120 + index * 4,
    unavailableDates: index === 3 ? [`${options.month}-08`] : [],
    approvedLeaveDates: index === 2 ? [`${options.month}-14`,`${options.month}-15`] : [],
    medicalRestrictions: index === 8 ? ['Night'] : [], preferredShifts: index % 3 === 0 ? ['Morning'] : undefined,
  }))
}

function requirementsForMonth(hospitalId: keyof typeof hospitals, wards: ReadonlyArray<{id:string;name:string;skill:string}>, month: string, requiredCount: number): ShiftRequirement[] {
  const [year, monthNumber] = month.split('-').map(Number)
  const days = new Date(Date.UTC(year, monthNumber, 0)).getUTCDate()
  const result: ShiftRequirement[] = []
  for (const ward of wards) for (let day = 1; day <= days; day++) {
    const date = `${month}-${String(day).padStart(2, '0')}`
    const weekDay = new Date(`${date}T12:00:00Z`).getUTCDay()
    for (const shift of ['Morning','Evening','Night'] as ShiftName[]) result.push({ date, hospitalId, wardId: ward.id, ward: ward.name, shift, requiredSkills: [ward.skill], requiredCount, durationHours: shift === 'Night' ? 12 : 6, weekend: weekDay === 0 || weekDay === 6, publicHoliday: false })
  }
  return result
}

export const handler: Handler = async event => {
  if (event.httpMethod !== 'POST') return response(405, { error: 'Method not allowed' })
  try {
    const requested = inputSchema.parse(JSON.parse(event.body ?? '{}')) as RosterInput
    const actor = await resolveActor(event.headers.authorization, requested)
    if (!actor) return response(401, { error: 'A valid signed-in user is required.' })
    const input = { ...requested, actorRole:actor.role, hospitalId:actor.hospitalId ?? requested.hospitalId, wardId:actor.role === 'SISTER' ? actor.wardId ?? requested.wardId : requested.wardId }
    if (actor.role !== 'SUPER_ADMIN' && actor.hospitalId && requested.hospitalId !== actor.hospitalId) return response(403, { error: 'Cross-hospital roster access is not permitted.' })
    if (input.actorRole === 'SISTER' && (!input.wardId || input.wardId === 'all')) return response(403, { error: 'Sisters may generate a roster only for their assigned ward.' })
    const hospitalWards = hospitals[input.hospitalId as keyof typeof hospitals]
    if (!hospitalWards) return response(404, { error: 'Hospital roster configuration was not found.' })
    const wards = input.wardId === 'all' ? [...hospitalWards] : hospitalWards.filter(ward => ward.id === input.wardId)
    if (!wards.length) return response(404, { error: 'Ward does not belong to the selected hospital.' })
    const hospitalKey = input.hospitalId as keyof typeof hospitals
    const nurses = wards.flatMap(ward => demoNurses(hospitalKey, ward.id, ward.skill, input))
    const result = generateRoster(nurses, requirementsForMonth(hospitalKey, wards, input.month, input.requiredPerShift))
    return response(200, { month: input.month, hospitalId: input.hospitalId, wardId: input.wardId, status: 'Generated', ...result, shifts: result.assignments.map(item => ({ id:item.id, day:new Date(`${item.date}T12:00:00Z`).toLocaleDateString('en',{weekday:'short'}).toUpperCase(), date:item.date.slice(-2), type:item.shift, ward:item.ward, nurse:item.nurse, skill:item.skill, status:item.status })) })
  } catch (error) {
    if (error instanceof z.ZodError) return response(400, { error: 'Invalid roster request.', details: error.flatten() })
    return response(500, { error: 'Roster generation failed safely.' })
  }
}

async function resolveActor(authorization: string | undefined, fallback: RosterInput): Promise<{role:RosterInput['actorRole'];hospitalId:string|null;wardId:string|null}|null> {
  const url = process.env.SUPABASE_URL
  const key = process.env.SUPABASE_ANON_KEY
  if (!url || !key) return { role:fallback.actorRole, hospitalId:fallback.hospitalId, wardId:fallback.wardId }
  const token = authorization?.replace(/^Bearer\s+/i, '')
  if (!token) return null
  const client = createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}})
  const { data:{user}, error } = await client.auth.getUser(token)
  if (error || !user) return null
  const { data:profile } = await client.from('profiles').select('role,hospital_id,primary_ward_id').eq('id',user.id).single()
  if (!profile || !['super_admin','hospital_admin','admin','sister'].includes(profile.role)) return null
  const role = profile.role === 'super_admin' ? 'SUPER_ADMIN' : profile.role === 'sister' ? 'SISTER' : 'HOSPITAL_ADMIN'
  return { role, hospitalId:profile.hospital_id as string | null, wardId:profile.primary_ward_id as string | null }
}

const response = (statusCode: number, body: unknown) => ({ statusCode, headers: { 'content-type': 'application/json', 'cache-control': 'no-store' }, body: JSON.stringify(body) })
