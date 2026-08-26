import type { Assignment, Nurse, ShiftRequirement } from './types'

export function assignmentScore(nurse: Nurse, requirement: ShiftRequirement, previous: Assignment[]): number {
  const nurseAssignments = previous.filter(item => item.nurseId === nurse.id)
  const hours = nurseAssignments.reduce((sum, item) => sum + (item.shift === 'Night' ? 12 : 6), 0)
  const nights = nurseAssignments.filter(item => item.shift === 'Night').length
  const weekends = nurseAssignments.filter(item => [0, 6].includes(new Date(`${item.date}T12:00:00Z`).getUTCDay())).length
  const skillMatches = requirement.requiredSkills.filter(skill => nurse.skills.includes(skill)).length
  let score = 100
  score += skillMatches * 30
  score -= hours * 1.8
  score -= nurse.previousMonthHours * .15
  score -= nights * (requirement.shift === 'Night' ? 22 : 4)
  score -= weekends * (requirement.weekend ? 14 : 2)
  if (nurse.preferredShifts?.includes(requirement.shift)) score += 12
  if (nurse.grade.toLowerCase().includes('senior')) score += 5
  return score
}

export function isEligible(nurse: Nurse, requirement: ShiftRequirement, previous: Assignment[]) {
  if (nurse.hospitalId !== requirement.hospitalId || nurse.wardId !== requirement.wardId) return false
  if (nurse.unavailableDates.includes(requirement.date) || nurse.approvedLeaveDates.includes(requirement.date)) return false
  if (nurse.medicalRestrictions.includes(requirement.shift)) return false
  if (previous.some(item => item.nurseId === nurse.id && item.date === requirement.date)) return false
  const previousDate = new Date(`${requirement.date}T12:00:00Z`)
  previousDate.setUTCDate(previousDate.getUTCDate() - 1)
  const priorDuty = previous.find(item => item.nurseId === nurse.id && item.date === previousDate.toISOString().slice(0,10))
  if (priorDuty?.shift === 'Night' && requirement.shift !== 'Night') return false
  const assignedHours = previous.filter(item => item.nurseId === nurse.id).reduce((sum, item) => sum + (item.shift === 'Night' ? 12 : 6), 0)
  if (assignedHours + requirement.durationHours > nurse.maxMonthlyHours) return false
  const nights = previous.filter(item => item.nurseId === nurse.id && item.shift === 'Night').length
  if (requirement.shift === 'Night' && nights >= nurse.maxNightDuties) return false
  if (requirement.requiredSkills.length && !requirement.requiredSkills.some(skill => nurse.skills.includes(skill))) return false
  return !exceedsConsecutiveDays(nurse, requirement.date, previous)
}

function exceedsConsecutiveDays(nurse: Nurse, date: string, previous: Assignment[]) {
  const dates = new Set(previous.filter(item => item.nurseId === nurse.id).map(item => item.date))
  dates.add(date)
  const sorted = [...dates].sort()
  let run = 1; let maximum = 1
  for (let index = 1; index < sorted.length; index++) {
    const prior = new Date(`${sorted[index - 1]}T12:00:00Z`).getTime()
    const current = new Date(`${sorted[index]}T12:00:00Z`).getTime()
    run = current - prior === 86_400_000 ? run + 1 : 1
    maximum = Math.max(maximum, run)
  }
  return maximum > nurse.maxConsecutiveDays
}
