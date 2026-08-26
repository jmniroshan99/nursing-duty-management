import type { Shift } from '../../lib'

const csvCell = (value: string | number) => `"${String(value).replaceAll('"', '""')}"`

export function exportRosterCsv(shifts: Shift[], hospital: string, ward: string, month: string) {
  const columns = ['Hospital','Ward','Staff ID','Nurse name','Date','Day','Shift','Start time','End time','Duty hours','Roster status','Approval status']
  const times = { Morning: ['07:00','13:00','6'], Evening: ['13:00','19:00','6'], Night: ['19:00','07:00','12'] } as const
  const rows = shifts.map((shift, index) => {
    const [start, end, hours] = times[shift.type]
    return [hospital, ward === 'all' ? shift.ward : ward, `NUR-${String(index + 1).padStart(4, '0')}`, shift.nurse, `${month}-${shift.date.padStart(2, '0')}`, shift.day, shift.type, start, end, hours, shift.status, shift.status === 'Published' ? 'Approved' : 'Pending']
  })
  const csv = '\uFEFF' + [columns, ...rows].map(row => row.map(csvCell).join(',')).join('\r\n')
  download(new Blob([csv], { type: 'text/csv;charset=utf-8' }), `NurseFlow_${month}_${ward.replaceAll(' ', '_')}.csv`)
}

export function printRoster() {
  window.print()
}

function download(blob: Blob, filename: string) {
  const url = URL.createObjectURL(blob)
  const anchor = document.createElement('a')
  anchor.href = url; anchor.download = filename; anchor.click()
  window.setTimeout(() => URL.revokeObjectURL(url), 1000)
}
