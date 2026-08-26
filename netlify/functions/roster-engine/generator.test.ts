import { describe, expect, it } from 'vitest'
import { generateRoster } from './generator'
import type { Nurse, ShiftRequirement } from './types'

const nurse = (overrides: Partial<Nurse> = {}): Nurse => ({ id:'n1',name:'Test Nurse',hospitalId:'h1',wardId:'w1',grade:'RN',skills:['General'],maxMonthlyHours:180,maxConsecutiveDays:6,maxNightDuties:8,previousMonthHours:120,unavailableDates:[],approvedLeaveDates:[],medicalRestrictions:[],...overrides })
const need = (overrides: Partial<ShiftRequirement> = {}): ShiftRequirement => ({ date:'2026-09-01',hospitalId:'h1',wardId:'w1',ward:'Medical Ward',shift:'Morning',requiredSkills:['General'],requiredCount:1,durationHours:6,weekend:false,publicHoliday:false,...overrides })

describe('monthly roster generator safety rules', () => {
  it('never assigns a nurse on approved leave', () => {
    const result = generateRoster([nurse({approvedLeaveDates:['2026-09-01']})],[need()])
    expect(result.assignments).toHaveLength(0)
    expect(result.issues[0].level).toBe('critical')
  })
  it('never crosses hospital or ward boundaries', () => {
    const result = generateRoster([nurse({hospitalId:'h2',wardId:'w2'})],[need()])
    expect(result.assignments).toHaveLength(0)
  })
  it('prevents overlapping same-day duties', () => {
    const result = generateRoster([nurse()],[need(),need({shift:'Evening'})])
    expect(result.assignments).toHaveLength(1)
  })
  it('enforces rest after a night duty', () => {
    const result = generateRoster([nurse()],[need({date:'2026-09-01',shift:'Night',durationHours:12}),need({date:'2026-09-02',shift:'Morning'})])
    expect(result.assignments).toHaveLength(1)
    expect(result.issues.some(issue => issue.rule === 'safe-coverage')).toBe(true)
  })
  it('reports full coverage when qualified nurses are available', () => {
    const result = generateRoster([nurse(),nurse({id:'n2',name:'Second Nurse'})],[need({requiredCount:2})])
    expect(result.coveragePercentage).toBe(100)
    expect(result.issues.some(issue => issue.level === 'critical')).toBe(false)
  })
})
