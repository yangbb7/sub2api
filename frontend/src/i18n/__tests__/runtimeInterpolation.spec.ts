import { afterAll, describe, expect, it } from 'vitest'
import { i18n, setLocale } from '../index'

describe('runtime locale interpolation', () => {
  afterAll(async () => {
    await setLocale('en')
  })

  it('renders account and registration placeholders in Chinese', async () => {
    await setLocale('zh')
    const t = i18n.global.t

    expect(t('admin.accounts.autoRefreshCountdown', { seconds: 15 })).toBe('自动刷新：15s')
    expect(t('admin.accounts.bulkActions.selectAllResults', { count: 5 })).toBe('全选所有结果（5）')
    expect(t('admin.accounts.openaiQuotaReset.expiresAt', { time: '11/11 14:37' })).toBe('到期 11/11 14:37')
    expect(t('common.time.minutesAgo', { n: 7 })).toBe('7分钟前')
    expect(t('auth.signUpToStart', { siteName: 'AI Gateway' })).toBe('注册以开始使用 AI Gateway')
  })

  it('interpolates and selects plural messages after switching to English', async () => {
    await setLocale('en')
    const t = i18n.global.t

    expect(t('admin.accounts.autoRefreshCountdown', { seconds: 15 })).toBe('Auto refresh: 15s')
    expect(t('common.time.minutesAgo', { n: 7 })).toBe('7m ago')
    expect(t('announcements.newCount', 2)).toBe('2 new announcements')
    expect(t('auth.signUpToStart', { siteName: 'AI Gateway' })).toBe('Sign up to start using AI Gateway')
  })
})
