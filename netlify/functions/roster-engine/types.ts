export type ShiftName = 'Morning' | 'Evening' | 'Night'

export interface Nurse {
  id: string
  name: string
  hospitalId: string
  wardId: string
  grade: string
  skills: string[]
  maxMonthlyHours: number
  maxConsecutiveDays: number
  maxNightDuties: number
  previousMonthHours: number
  unavailableDates: string[]
  approvedLeaveDates: string[]
  medicalRestrictions: string[]
  preferredShifts?: ShiftName[]
}

export interface ShiftRequirement {
  date: string
  hospitalId: string
  wardId: string
  ward: string
  shift: ShiftName
  requiredSkills: string[]
  requiredCount: number
  durationHours: number
  weekend: boolean
  publicHoliday: boolean
}

export interface Assignment {
  id: number
  date: string
  hospitalId: string
  wardId: string
  ward: string
  shift: ShiftName
  nurseId: string
  nurse: string
  skill: string
  score: number
  locked: boolean
  status: 'Draft'
}

export interface ValidationIssue {
  level: 'critical' | 'warning' | 'recommendation' | 'passed'
  rule: string
  message: string
  date?: string
  wardId?: string
}

export interface GenerationResult {
  assignments: Assignment[]
  issues: ValidationIssue[]
  fairnessScore: number
  coveragePercentage: number
  nurseSummaries: Array<{ nurseId: string; nurse: string; hours: number; morning: number; evening: number; night: number; weekends: number }>
}
