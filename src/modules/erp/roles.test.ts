import { describe, expect, it } from 'vitest'
import { can } from './roles'

describe('role privileges', () => {
  it('allows a hospital admin to publish', () => expect(can('HOSPITAL_ADMIN','roster.publish')).toBe(true))
  it('allows a sister to generate only ward rosters', () => {
    expect(can('SISTER','roster.generate.ward')).toBe(true)
    expect(can('SISTER','roster.generate.hospital')).toBe(false)
  })
  it('keeps nurses and doctors read-only for generation and publishing', () => {
    expect(can('NURSE','roster.publish')).toBe(false)
    expect(can('DOCTOR','roster.generate.ward')).toBe(false)
  })
})
