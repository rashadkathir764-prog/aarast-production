import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { decidePortfolioPhoto, getPortfolioPhotos, type PortfolioPhoto } from './api';
import { PhotosPage } from './PhotosPage';

vi.mock('./api', () => ({ getPortfolioPhotos: vi.fn(), decidePortfolioPhoto: vi.fn() }));

let permissions = ['PROVIDERS_READ', 'REVIEWS_WRITE'];
vi.mock('../auth/AuthProvider', () => ({
  useAuth: () => ({ user: { id: 'admin-1', name: 'سارة', adminPermissions: permissions } }),
}));

const page = <T,>(items: T[]) => ({ items, page: 1, limit: 24, total: items.length, totalPages: 1 });

const photo = (overrides: Partial<PortfolioPhoto> = {}): PortfolioPhoto => ({
  id: 'photo-1',
  imageUrl: 'https://media.example/provider-portfolio/u/1.jpg',
  album: 'الزفة',
  forWomen: false,
  noFaces: false,
  status: 'PENDING',
  rejectionReason: null,
  reviewedAt: null,
  createdAt: '2026-10-25T10:00:00.000Z',
  provider: { id: 'provider-1', businessName: 'استوديو ضوء صنعاء', status: 'ACTIVE' },
  ...overrides,
});

function renderPage() {
  return render(
    <MemoryRouter>
      <PhotosPage />
    </MemoryRouter>,
  );
}

/** The images arrive, as they do in the browser: «سليمة» waits for this. */
async function drawImages() {
  await screen.findAllByRole('img');
  for (const image of screen.getAllByRole('img')) fireEvent.load(image);
}

describe('n07 photos waiting for review (B-16)', () => {
  beforeEach(() => {
    permissions = ['PROVIDERS_READ', 'REVIEWS_WRITE'];
    vi.mocked(getPortfolioPhotos).mockReset();
    vi.mocked(decidePortfolioPhoto).mockReset();
    vi.mocked(decidePortfolioPhoto).mockResolvedValue(photo() as never);
  });

  it('lists the waiting photos oldest first, the women\'s album marked, and approves one', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(
      page([
        photo(),
        photo({ id: 'photo-2', album: 'حفلات النساء', forWomen: true, noFaces: true }),
      ]) as never,
    );
    renderPage();

    expect(await screen.findByText('استوديو ضوء صنعاء · الزفة')).toBeInTheDocument();
    expect(getPortfolioPhotos).toHaveBeenCalledWith({ status: 'PENDING', page: 1, limit: 24 });
    expect(screen.getByText('للعرائس فقط · أكّد المزوّد: بلا وجوه')).toBeInTheDocument();

    await drawImages();
    const first = screen.getByText('استوديو ضوء صنعاء · الزفة').closest('li')!;
    fireEvent.click(within(first).getByRole('button', { name: 'سليمة' }));
    await waitFor(() => expect(decidePortfolioPhoto).toHaveBeenCalledWith('photo-1', { decision: 'APPROVE' }));
  });

  // RA-AD-12: the server answers a page past the end with no rows; deciding
  // the last photo of page 2 said «ما فيه صور تنتظر المراجعة» while 24 waited.
  it('goes back to the last page when the last photo of a later page is decided', async () => {
    const firstPage = Array.from({ length: 24 }, (_, index) =>
      photo({ id: `p${index}`, album: `ألبوم ${index}` }),
    );
    let lastOneDecided = false;
    vi.mocked(getPortfolioPhotos).mockImplementation(async (params) => {
      const asked = params?.page;
      const total = lastOneDecided ? 24 : 25;
      const items = asked === 1 ? firstPage : !lastOneDecided && asked === 2 ? [photo({ id: 'last', album: 'الأخيرة' })] : [];
      return { items, page: asked ?? 1, limit: 24, total, totalPages: Math.ceil(total / 24) } as never;
    });
    vi.mocked(decidePortfolioPhoto).mockImplementation(async () => {
      lastOneDecided = true;
      return photo() as never;
    });
    renderPage();
    fireEvent.click(await screen.findByRole('button', { name: 'الصفحة التالية' }));
    const last = (await screen.findByText('استوديو ضوء صنعاء · الأخيرة')).closest('li')!;
    await drawImages();
    fireEvent.click(within(last).getByRole('button', { name: 'سليمة' }));

    expect(await screen.findByText('استوديو ضوء صنعاء · ألبوم 0')).toBeInTheDocument();
    expect(screen.queryByText('لا صور تنتظر المراجعة.')).not.toBeInTheDocument();
  });

  // RA-AD-18: «حاول مرة ثانية» after a failed decision reloaded the list and
  // left the red line of the failure.
  it('clears a failed decision’s error when the list is tried again', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(page([photo()]) as never);
    vi.mocked(decidePortfolioPhoto).mockRejectedValueOnce(new Error('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.'));
    renderPage();
    await drawImages();
    fireEvent.click(await screen.findByRole('button', { name: 'سليمة' }));
    expect(await screen.findByText('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'أعد المحاولة' }));
    await waitFor(() =>
      expect(screen.queryByText('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.')).not.toBeInTheDocument(),
    );
  });

  it('approves a women\'s photo only after the no-faces check', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(
      page([photo({ id: 'photo-2', album: 'حفلات النساء', forWomen: true, noFaces: true })]) as never,
    );
    renderPage();
    await drawImages();
    fireEvent.click(await screen.findByRole('button', { name: 'سليمة' }));
    expect(decidePortfolioPhoto).not.toHaveBeenCalled();
    fireEvent.click(await screen.findByRole('button', { name: 'سليمة، بلا وجوه' }));
    await waitFor(() =>
      expect(decidePortfolioPhoto).toHaveBeenCalledWith('photo-2', { decision: 'APPROVE', noFacesChecked: true }),
    );
  });

  it('refuses a photo with the reason the provider reads', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(page([photo()]) as never);
    renderPage();
    fireEvent.click(await screen.findByRole('button', { name: 'احذف' }));
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByRole('textbox'), { target: { value: 'الصورة مأخوذة من حساب ثاني' } });
    fireEvent.click(within(dialog).getByRole('button', { name: 'احذف' }));
    await waitFor(() =>
      expect(decidePortfolioPhoto).toHaveBeenCalledWith('photo-1', {
        decision: 'REJECT',
        reason: 'الصورة مأخوذة من حساب ثاني',
      }),
    );
  });

  it('shows the queue without the decisions to who may only read', async () => {
    permissions = ['PROVIDERS_READ'];
    vi.mocked(getPortfolioPhotos).mockResolvedValue(page([photo()]) as never);
    renderPage();
    expect(await screen.findByText('استوديو ضوء صنعاء · الزفة')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'سليمة' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'احذف' })).not.toBeInTheDocument();
  });

  it('does not approve a photo that did not show, and still refuses it', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(
      page([
        photo(),
        photo({ id: 'photo-2', album: 'حفلات النساء', forWomen: true, noFaces: true }),
      ]) as never,
    );
    renderPage();
    await screen.findByText('استوديو ضوء صنعاء · الزفة');
    for (const image of screen.getAllByRole('img')) fireEvent.error(image);

    for (const button of screen.getAllByRole('button', { name: 'سليمة' })) expect(button).toBeDisabled();
    expect(screen.getAllByText('لم تظهر الصورة. أعد فتح الصفحة قبل أن تقبلها.')).toHaveLength(2);
    for (const button of screen.getAllByRole('button', { name: 'احذف' })) expect(button).toBeEnabled();
  });

  // Review 2026-12-09: «سليمة» was open while the image was still on its
  // way (a slow line, or a lazy image not yet scrolled to).
  it('holds «سليمة» until the image is drawn, with no failure note meanwhile', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(page([photo()]) as never);
    renderPage();
    const approve = await screen.findByRole('button', { name: 'سليمة' });
    expect(approve).toBeDisabled();
    expect(screen.queryByText('لم تظهر الصورة. أعد فتح الصفحة قبل أن تقبلها.')).toBeNull();
    await drawImages();
    expect(screen.getByRole('button', { name: 'سليمة' })).toBeEnabled();
  });

  it('says when nothing waits', async () => {
    vi.mocked(getPortfolioPhotos).mockResolvedValue(page([]) as never);
    renderPage();
    expect(await screen.findByText('لا صور تنتظر المراجعة.')).toBeInTheDocument();
  });
});
