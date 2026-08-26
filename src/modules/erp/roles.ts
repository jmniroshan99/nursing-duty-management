export type UserRole = 'SUPER_ADMIN' | 'HOSPITAL_ADMIN' | 'SISTER' | 'NURSE' | 'DOCTOR'

export type Permission =
  | 'hospitals.manage' | 'admins.manage' | 'wards.manage' | 'nurses.manage'
  | 'availability.manage' | 'leave.review' | 'leave.request' | 'swap.request'
  | 'roster.generate.hospital' | 'roster.generate.ward' | 'roster.edit'
  | 'roster.submit' | 'roster.approve' | 'roster.publish' | 'roster.lock'
  | 'roster.reopen' | 'roster.archive' | 'roster.view.own' | 'roster.view.ward'
  | 'roster.export' | 'attendance.view' | 'reports.view' | 'audit.view'

export const permissions: Record<UserRole, readonly Permission[]> = {
  SUPER_ADMIN: ['hospitals.manage','admins.manage','wards.manage','nurses.manage','availability.manage','leave.review','roster.generate.hospital','roster.generate.ward','roster.edit','roster.submit','roster.approve','roster.publish','roster.lock','roster.reopen','roster.archive','roster.view.ward','roster.export','attendance.view','reports.view','audit.view'],
  HOSPITAL_ADMIN: ['wards.manage','nurses.manage','availability.manage','leave.review','roster.generate.hospital','roster.generate.ward','roster.edit','roster.submit','roster.approve','roster.publish','roster.lock','roster.reopen','roster.archive','roster.view.ward','roster.export','attendance.view','reports.view','audit.view'],
  SISTER: ['availability.manage','leave.review','roster.generate.ward','roster.edit','roster.submit','roster.view.ward','roster.export','attendance.view','reports.view'],
  NURSE: ['leave.request','swap.request','roster.view.own','roster.view.ward','attendance.view','roster.export'],
  DOCTOR: ['roster.view.ward','attendance.view'],
}

export const can = (role: UserRole, permission: Permission) => permissions[role].includes(permission)

export const roleLabels: Record<UserRole, string> = {
  SUPER_ADMIN: 'Super Admin', HOSPITAL_ADMIN: 'Hospital Admin', SISTER: 'Sister', NURSE: 'Nurse', DOCTOR: 'Doctor',
}
