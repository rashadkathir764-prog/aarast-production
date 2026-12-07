import { render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AdminMethodsPage } from './AdminMethodsPage';

const mocks = vi.hoisted(() => ({
  getMethods: vi.fn(),
  getLinked: vi.fn(),
}));

vi.mock('./admin-methods', () => ({
  getAdminMethods: mocks.getMethods,
  getLinkedAdminMethods: mocks.getLinked,
  linkAdminEmail: vi.fn(),
  linkAdminSocial: vi.fn(),
  removeAdminMethod: vi.fn(),
  requestAdminLinkEmailCode: vi.fn(),
  requestAdminLinkPhoneCode: vi.fn(),
}));

vi.mock('./admin-federated-login', () => ({ chooseAdminIdentity: vi.fn() }));

const none = { google: false, apple: false, email: null };
const noneOffered = 'لا طريقة دخول أخرى مفعّلة للإدارة الآن. يفعّلها الفريق من إعدادات الخادم.';

describe('AdminMethodsPage', () => {
  beforeEach(() => {
    mocks.getMethods.mockReset();
    mocks.getLinked.mockReset();
  });

  it('says no other method is on when the server offers none and none is linked', async () => {
    mocks.getMethods.mockResolvedValue({ email: false, firebase: null });
    mocks.getLinked.mockResolvedValue(none);

    render(<AdminMethodsPage />);

    expect(await screen.findByText(noneOffered)).toBeTruthy();
    expect(screen.getByText('الدخول برقم الجوال وكلمة المرور يبقى متاحًا لحسابك.')).toBeTruthy();
  });

  it('lists an offered method and does not claim none is on', async () => {
    mocks.getMethods.mockResolvedValue({ email: true, firebase: null });
    mocks.getLinked.mockResolvedValue(none);

    render(<AdminMethodsPage />);

    expect(await screen.findByText('البريد الإلكتروني')).toBeTruthy();
    expect(screen.queryByText(noneOffered)).toBeNull();
  });

  it('keeps a linked method listed after the server stops offering it, so it can be removed', async () => {
    mocks.getMethods.mockResolvedValue({ email: false, firebase: null });
    mocks.getLinked.mockResolvedValue({ ...none, email: 'team@example.test' });

    render(<AdminMethodsPage />);

    expect(await screen.findByText('team@example.test')).toBeTruthy();
    expect(screen.getByRole('button', { name: 'إزالة الربط' })).toBeTruthy();
    expect(screen.queryByText(noneOffered)).toBeNull();
  });
});
