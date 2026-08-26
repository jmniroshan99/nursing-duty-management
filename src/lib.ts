import { createClient } from '@supabase/supabase-js'
import { create } from 'zustand'

export type Role = 'Super Admin' | 'Hospital Admin' | 'Sister' | 'Doctor' | 'Nurse'
export type Shift = { id: number; day: string; date: string; type: 'Morning' | 'Evening' | 'Night'; ward: string; nurse: string; skill: string; status: 'Published' | 'Draft' }

const url = import.meta.env.VITE_SUPABASE_URL
const key = import.meta.env.VITE_SUPABASE_ANON_KEY
export const supabase = url && key ? createClient(url, key) : null

type AppState = { role: Role; dark: boolean; setRole: (role: Role) => void; toggleDark: () => void }
export const useApp = create<AppState>((set) => ({
  role: 'Hospital Admin', dark: false,
  setRole: (role) => set({ role }),
  toggleDark: () => set((state) => ({ dark: !state.dark })),
}))

export const sampleShifts: Shift[] = [
  { id: 1, day: 'MON', date: '24', type: 'Morning', ward: 'Medical Ward', nurse: 'Amara Silva', skill: 'RN · ICU', status: 'Published' },
  { id: 2, day: 'MON', date: '24', type: 'Evening', ward: 'Surgical Ward', nurse: 'Nimali Perera', skill: 'RN · Surgical', status: 'Published' },
  { id: 3, day: 'MON', date: '24', type: 'Night', ward: 'Emergency Unit', nurse: 'Fathima Rizvi', skill: 'RN · Emergency', status: 'Draft' },
  { id: 4, day: 'TUE', date: '25', type: 'Morning', ward: 'Pediatric Ward', nurse: 'Sajini Fernando', skill: 'RN · Pediatric', status: 'Published' },
  { id: 5, day: 'TUE', date: '25', type: 'Evening', ward: 'Medical Ward', nurse: 'Kavindi Jayasuriya', skill: 'RN · General', status: 'Draft' },
  { id: 6, day: 'TUE', date: '25', type: 'Night', ward: 'ICU', nurse: 'Tharushi Senanayake', skill: 'Senior RN · ICU', status: 'Published' },
]
