import type { Assignment, GenerationResult, Nurse, ShiftRequirement, ValidationIssue } from './types'
import { assignmentScore, isEligible } from './scoring'

export function generateRoster(nurses: Nurse[], requirements: ShiftRequirement[], lockedAssignments: Assignment[] = []): GenerationResult {
  const assignments: Assignment[] = lockedAssignments.map(item => ({...item,locked:true}))
  const issues: ValidationIssue[] = []
  let requiredSlots = 0

  for (const requirement of requirements) {
    requiredSlots += requirement.requiredCount
    const lockedForRequirement = assignments.filter(item => item.locked && item.date === requirement.date && item.wardId === requirement.wardId && item.shift === requirement.shift).length
    const remaining = Math.max(0, requirement.requiredCount - lockedForRequirement)
    const eligible = nurses
      .filter(nurse => isEligible(nurse, requirement, assignments))
      .sort((a, b) => assignmentScore(b, requirement, assignments) - assignmentScore(a, requirement, assignments))
    const selected = eligible.slice(0, remaining)
    selected.forEach(nurse => assignments.push({
      id: assignments.length + 1, date: requirement.date, hospitalId: requirement.hospitalId,
      wardId: requirement.wardId, ward: requirement.ward, shift: requirement.shift,
      nurseId: nurse.id, nurse: nurse.name, skill: `${nurse.grade} · ${requirement.requiredSkills[0] ?? 'General'}`,
      score: assignmentScore(nurse, requirement, assignments), locked: false, status: 'Draft',
    }))
    if (selected.length < remaining) issues.push({ level: 'critical', rule: 'safe-coverage', date: requirement.date, wardId: requirement.wardId, message: `${requirement.ward} ${requirement.shift}: ${remaining - selected.length} position(s) remain uncovered.` })
  }

  const summaries = nurses.map(nurse => {
    const own = assignments.filter(item => item.nurseId === nurse.id)
    return { nurseId: nurse.id, nurse: nurse.name, hours: own.reduce((sum, item) => sum + (item.shift === 'Night' ? 12 : 6), 0), morning: own.filter(item => item.shift === 'Morning').length, evening: own.filter(item => item.shift === 'Evening').length, night: own.filter(item => item.shift === 'Night').length, weekends: own.filter(item => [0, 6].includes(new Date(`${item.date}T12:00:00Z`).getUTCDay())).length }
  })
  const activeHours = summaries.filter(item => item.hours > 0).map(item => item.hours)
  const spread = activeHours.length ? Math.max(...activeHours) - Math.min(...activeHours) : 0
  const fairnessScore = Math.max(0, Math.round(100 - spread * 1.5))
  const coveragePercentage = requiredSlots ? Math.round(assignments.length / requiredSlots * 100) : 100
  if (!issues.some(issue => issue.level === 'critical')) issues.push({ level: 'passed', rule: 'publish-validation', message: 'Coverage, leave, overlap, skill and workload checks passed.' })
  if (fairnessScore < 80) issues.push({ level: 'warning', rule: 'fairness', message: 'Duty-hour distribution should be reviewed before approval.' })
  return { assignments, issues, fairnessScore, coveragePercentage, nurseSummaries: summaries }
}
