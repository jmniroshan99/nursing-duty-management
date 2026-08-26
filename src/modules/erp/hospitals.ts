export type Hospital = { id: string; name: string; code: string; admin: string; wards: Ward[] }
export type Ward = { id: string; name: string; sister: string; nurseCount: number }

export const hospitals: Hospital[] = [
  { id: '10000000-0000-0000-0000-000000000001', name: 'Colombo General Hospital', code: 'CGH', admin: 'Amara Silva', wards: [
    { id: '20000000-0000-0000-0000-000000000001', name: 'Intensive Care Unit', sister: 'Nimali Perera', nurseCount: 10 },
    { id: '20000000-0000-0000-0000-000000000002', name: 'Medical Ward', sister: 'Sajini Fernando', nurseCount: 10 },
    { id: '20000000-0000-0000-0000-000000000003', name: 'Emergency Unit', sister: 'Fathima Rizvi', nurseCount: 10 },
  ] },
  { id: '10000000-0000-0000-0000-000000000002', name: 'Kandy Teaching Hospital', code: 'KTH', admin: 'Ruwan Jayasinghe', wards: [
    { id: '20000000-0000-0000-0000-000000000004', name: 'Surgical Ward', sister: 'Ishara Kumari', nurseCount: 10 },
    { id: '20000000-0000-0000-0000-000000000005', name: 'Pediatric Ward', sister: 'Dilani Wijesinghe', nurseCount: 10 },
  ] },
  { id: '10000000-0000-0000-0000-000000000003', name: 'Galle District Hospital', code: 'GDH', admin: 'Hiruni De Silva', wards: [
    { id: '20000000-0000-0000-0000-000000000006', name: 'Medical Ward', sister: 'Nadeesha Gamage', nurseCount: 10 },
    { id: '20000000-0000-0000-0000-000000000007', name: 'Maternity Ward', sister: 'Shalini Dias', nurseCount: 10 },
  ] },
]
