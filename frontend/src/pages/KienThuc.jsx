/**
 * Kiến thức — bài học video hướng dẫn dùng phần mềm (/kien-thuc). Danh sách: GET /api/huong-dan/bai-hoc (kho kien-thuc/bai-hoc.json, tệp ở docs/video).
 * Cột trái: bài theo phần, ô tìm. Bên phải: trình phát, mô tả, nút mở trang mà bài nói tới. Bài đang xem nhớ trên ?bai= để gửi link cho nhau.
 * Video nằm ở kho Supabase 'kien_thuc' (624, chỉ người đăng nhập đọc): trình duyệt ký link 1 giờ bằng phiên của mình rồi phát thẳng (tua được, không tải cả tệp).
 */
import { useEffect, useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { Clock, ExternalLink, Loader2, PlayCircle, Search } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { layClient } from '../lib/chat';
import { BaoLoi, DauTrang } from '../components/HuyHieu';

const boDau = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase();

function TrinhPhat({ bai }) {
  const [s, setS] = useState({});   // { video: link ký 1 giờ, phuDe: URL trong bộ nhớ } | { loi }
  useEffect(() => {
    let con = true; let pd = null;
    setS({});
    (async () => {
      const kho = (await layClient()).storage.from('kien_thuc');
      const { data, error } = await kho.createSignedUrl(bai.video, 3600);
      if (error || !data?.signedUrl) throw new Error('Bài học này chưa có video trên kho.');
      // phụ đề tải về rồi phát từ bộ nhớ: thẻ <track> khác nguồn đòi CORS, tệp chỉ vài KB
      if (bai.phu_de) { const r = await kho.download(bai.phu_de); if (r.data) pd = URL.createObjectURL(r.data); }
      if (con) setS({ video: data.signedUrl, phuDe: pd }); else if (pd) URL.revokeObjectURL(pd);
    })().catch((e) => con && setS({ loi: e.message || 'Không tải được video.' }));
    return () => { con = false; if (pd) URL.revokeObjectURL(pd); };
  }, [bai.video, bai.phu_de]);
  if (s.loi) return <BaoLoi>{s.loi}</BaoLoi>;
  if (!s.video) return <div id="xem-bai" className="grid aspect-video place-items-center rounded-xl bg-slate-100 text-[13px] text-slate-500" role="status"><span className="flex items-center gap-2"><Loader2 className="size-4 animate-spin" aria-hidden />Đang mở video…</span></div>;
  return (
    <video id="xem-bai" key={s.video} controls autoPlay className="aspect-video w-full rounded-xl bg-black" aria-label={bai.ten}>
      <source src={s.video} type="video/mp4" />
      {s.phuDe && <track kind="subtitles" srcLang="vi" label="Tiếng Việt" src={s.phuDe} default />}
    </video>
  );
}

export default function KienThuc() {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [tham, setTham] = useSearchParams();
  useEffect(() => { api.get('/huong-dan/bai-hoc').then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e))); }, []);
  const loc = useMemo(() => (ds || []).filter((b) => !tim.trim() || boDau(`${b.ten} ${b.phan} ${b.mo_ta}`).includes(boDau(tim.trim()))), [ds, tim]);
  const phan = [...new Set(loc.map((b) => b.phan))];
  const bai = ds?.find((b) => b.ma === tham.get('bai')) || null;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Kiến thức', 'Bài học video']} tieuDe="Kiến thức" phu={<span className="text-[13px] font-normal text-slate-500">Bài học video hướng dẫn dùng phần mềm</span>} />
      <BaoLoi>{loi}</BaoLoi>
      {!ds && !loi ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" /> : ds && (
        <div className="grid items-start gap-4 lg:grid-cols-[22rem_minmax(0,1fr)]">
          <nav className="the p-3" aria-label="Danh sách bài học">
            <label className="relative mb-2 block">
              <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
              <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm bài học…" aria-label="Tìm bài học" className="o-nhap !pl-9" />
            </label>
            {!loc.length && <p className="px-2 py-4 text-[13px] text-slate-500">Không có bài nào khớp.</p>}
            {phan.map((p) => (
              <div key={p} className="mb-2">
                <h2 className="nhan-nho px-2 py-1.5">{p}</h2>
                <ul>
                  {loc.filter((b) => b.phan === p).map((b) => (
                    <li key={b.ma}>
                      <button type="button" onClick={() => { setTham({ bai: b.ma }); if (window.innerWidth < 1024) requestAnimationFrame(() => document.getElementById('xem-bai')?.scrollIntoView({ behavior: 'smooth', block: 'center' })); }} aria-current={bai?.ma === b.ma ? 'true' : undefined}
                        className={clsx('flex w-full items-start gap-2 rounded-lg px-2 py-2 text-left text-[13px] transition', bai?.ma === b.ma ? 'bg-navy-900 text-white' : 'text-slate-700 hover:bg-slate-100')}>
                        <PlayCircle className="mt-0.5 size-4 shrink-0" aria-hidden />
                        <span className="min-w-0 flex-1"><span className="block font-semibold leading-snug">{b.ten}</span>
                          <span className={clsx('so block text-xs', bai?.ma === b.ma ? 'text-slate-300' : 'text-slate-500')}>{b.dai}</span></span>
                      </button>
                    </li>))}
                </ul>
              </div>))}
          </nav>
          <section className="the min-w-0 p-4 sm:p-5" aria-label="Bài học đang xem">
            {!bai ? <p className="py-16 text-center text-[13px] text-slate-500">Chọn một bài học ở danh sách để xem.</p> : (<>
              <TrinhPhat bai={bai} />
              <h2 className="mt-4 text-lg font-semibold text-navy-900">{bai.ten}</h2>
              <p className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-slate-500"><span>{bai.phan}</span>
                <span className="so flex items-center gap-1"><Clock className="size-3.5" aria-hidden />{bai.dai}</span>{bai.phu_de && <span>Có phụ đề</span>}</p>
              <p className="mt-2 text-[13px] text-slate-700">{bai.mo_ta}</p>
              <p className="mt-1 text-xs text-slate-500">Video chụp trên dữ liệu thử.</p>
              {bai.duong_dan && <Link to={bai.duong_dan} className="nut nut-phu mt-3 !h-9 text-[13px]"><ExternalLink className="size-4" aria-hidden />Mở trang này</Link>}
            </>)}
          </section>
        </div>)}
    </div>
  );
}
