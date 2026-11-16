import { useState } from 'react';
import clsx from 'clsx';
import { Briefcase, Building2, Globe2, MapPin, Plus, Users } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { DauTrang } from '../components/HuyHieu';

/** Ô thêm nhanh một dòng (tên) vào phòng ban / khu vực / chức danh / công ty. */
function ThemNhanh({ nhan, guiDi }) {
  const [mo, setMo] = useState(false);
  const [ten, setTen] = useState('');
  const [loi, setLoi] = useState('');
  if (!mo) {
    return (
      <button onClick={() => setMo(true)} className="flex items-center gap-1 text-[13px] font-semibold text-accent-600 hover:underline">
        <Plus className="size-3.5" aria-hidden /> {nhan}
      </button>
    );
  }
  async function gui(e) {
    e.preventDefault(); setLoi('');
    try { await guiDi(ten.trim()); setTen(''); setMo(false); } catch (err) { setLoi(loiCua(err)); }
  }
  return (
    <form onSubmit={gui} className="flex flex-wrap items-center gap-2">
      <input autoFocus value={ten} onChange={(e) => setTen(e.target.value)} placeholder={nhan} aria-label={nhan} required className="o-nhap min-w-0 flex-1 !h-8" />
      <button className="nut nut-chinh !h-8 !px-3">Thêm</button>
      <button type="button" onClick={() => { setMo(false); setLoi(''); }} className="text-[13px] text-slate-500">Huỷ</button>
      {loi && <p role="alert" className="w-full text-[13px] text-red-700">{loi}</p>}
    </form>
  );
}

function Nhanh({ icon: Icon, tieuDe, ds, soNguoi, coSua, them }) {
  return (
    <div>
      <h4 className="nhan-nho mb-2 flex items-center gap-1.5"><Icon className="size-3.5" aria-hidden /> {tieuDe} <span className="font-normal">({ds.length})</span></h4>
      <ul className="mb-2 divide-y divide-slate-100 rounded border border-slate-200">
        {ds.map((x) => (
          <li key={x.id} className={clsx('flex items-center justify-between gap-2 px-3 py-2', !x.dang_hoat_dong && 'text-slate-400 line-through')}>
            <span className="min-w-0 truncate">{x.ten}{x.dia_chi && <span className="ml-1 text-xs text-slate-400">· {x.dia_chi}</span>}</span>
            {soNguoi && <span className="so flex shrink-0 items-center gap-1 text-xs text-slate-500"><Users className="size-3" aria-hidden />{soNguoi[x.id] || 0}</span>}
          </li>
        ))}
        {ds.length === 0 && <li className="px-3 py-2 text-[13px] text-slate-400">Chưa có</li>}
      </ul>
      {coSua && <ThemNhanh nhan={`Thêm ${tieuDe.toLowerCase()}`} guiDi={them} />}
    </div>
  );
}

export default function ToChuc() {
  const { coQuyen, laQuanTriHst, taiToi } = useAuth();
  const { cay, loi, taiLai } = useCay();

  if (loi) return <p role="alert" className="m-8 rounded border border-[#fecaca] bg-[#fef2f2] p-4 text-[#991b1b]">{loi}</p>;
  if (!cay) return <div className="m-8 h-60 animate-pulse rounded-lg bg-slate-100" />;

  const themVao = (loai, congTyId) => async (ten) => { await api.post(`/to-chuc/${loai}`, { cong_ty_id: congTyId, ten }); await taiLai(); };
  const themCongTy = (hstId) => async (ten) => {
    // mã công ty: viết tắt không dấu từ tên — đổi được sau
    const ma = ten.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'D').split(/\s+/).map((w) => w[0]).join('').toUpperCase().slice(0, 10);
    await api.post('/to-chuc/cong-ty', { he_sinh_thai_id: hstId, ma: ma || 'CT', ten });
    await Promise.all([taiLai(), taiToi()]);
  };

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Quản trị nhân lực', 'Sơ đồ tổ chức']} tieuDe="Sơ đồ tổ chức"
        phu={<span className="text-sm font-normal text-slate-500">Hệ sinh thái → Công ty → Phòng ban · Khu vực · Chức danh</span>} />
      <div className="space-y-8">
        {cay.he_sinh_thai.map((h) => {
          const dsCongTy = cay.cong_ty.filter((c) => c.he_sinh_thai_id === h.id);
          return (
            <section key={h.id}>
              <h2 className="mb-3 flex items-center gap-2 text-lg font-semibold tracking-[-0.02em]">
                <span className="flex size-8 items-center justify-center rounded bg-navy-900 text-white"><Globe2 className="size-4" aria-hidden /></span>
                {h.ten}<span className="text-sm font-normal text-slate-500">· {dsCongTy.length} công ty</span>
              </h2>
              <div className="space-y-4 border-l-2 border-slate-200 pl-4 md:ml-4 md:pl-6">
                {dsCongTy.map((c) => {
                  const cua = (ds) => ds.filter((x) => x.cong_ty_id === c.id);
                  const coSua = coQuyen('to_chuc.sua', c.id);
                  return (
                    <article key={c.id} className="the p-5">
                      <h3 className="mb-4 flex flex-wrap items-center gap-2 font-semibold">
                        <Building2 className="size-4 text-slate-500" aria-hidden /> {c.ten}
                        <span className="rounded bg-slate-100 px-1.5 py-0.5 font-mono text-xs font-semibold">{c.ma}</span>
                        <span className="so ml-auto rounded-full bg-accent-50 px-2.5 py-0.5 text-xs font-semibold text-accent-700">{cay.so_nguoi[c.id] || 0} nhân sự</span>
                      </h3>
                      <div className="grid gap-6 md:grid-cols-3">
                        <Nhanh icon={Briefcase} tieuDe="Phòng ban" ds={cua(cay.phong_ban)} soNguoi={cay.so_nguoi} coSua={coSua} them={themVao('phong-ban', c.id)} />
                        <Nhanh icon={MapPin} tieuDe="Khu vực" ds={cua(cay.khu_vuc)} soNguoi={cay.so_nguoi} coSua={coSua} them={themVao('khu-vuc', c.id)} />
                        <Nhanh icon={Users} tieuDe="Chức danh" ds={cua(cay.chuc_danh)} coSua={coSua} them={themVao('chuc-danh', c.id)} />
                      </div>
                    </article>
                  );
                })}
                {laQuanTriHst(h.id) && <ThemNhanh nhan="Thêm công ty" guiDi={themCongTy(h.id)} />}
              </div>
            </section>
          );
        })}
      </div>
    </div>
  );
}
