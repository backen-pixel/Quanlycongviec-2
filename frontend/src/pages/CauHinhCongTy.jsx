import { useEffect, useState } from 'react';
import { Building2, Globe2, Loader2, Lock, Save, Sparkles } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { BaoLoi, DauTrang } from '../components/HuyHieu';

const so = (n) => Number(n || 0).toLocaleString('vi-VN');

/** Trợ lý AI của công ty: bật / tắt, hạn mức token tháng, đã dùng (sổ ai_su_dung). */
function TheAI({ ct, sua, taiLai }) {
  const [bat, setBat] = useState(ct.ai_bat);
  const [hm, setHm] = useState(String(ct.ai_han_muc_thang));
  const [sd, setSd] = useState(null);
  const [tt, setTt] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const tai = () => Promise.all([
    api.get('/ai/su-dung', { params: { cong_ty_id: ct.id } }).then((r) => setSd(r.data)),
    api.get('/ai/tinh-trang', { params: { cong_ty_id: ct.id } }).then((r) => setTt(r.data)),
  ]).catch(() => {});
  useEffect(() => { tai(); }, [ct.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const doi = bat !== ct.ai_bat || Number(hm) !== ct.ai_han_muc_thang;
  async function luu() {
    setDang(true); setLoi('');
    try { await api.patch(`/to-chuc/cong-ty/${ct.id}`, { ai_bat: bat, ai_han_muc_thang: Number(hm) }); await taiLai(); await tai(); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  const tl = sd && ct.ai_han_muc_thang ? Math.min(100, Math.round((sd.tong_token / ct.ai_han_muc_thang) * 100)) : 0;
  return (
    <section className="the p-6">
      <h2 data-huong-dan="cau-hinh-ai" className="mb-1 flex items-center gap-2 font-semibold"><Sparkles className="size-5 text-cham-500" aria-hidden />Trợ lý AI</h2>
      <p className="mb-4 text-[12.5px] text-slate-500">Chỉ đọc, chạy bằng quyền của người hỏi. Câu hỏi và dữ liệu tra cứu được gửi tới Claude (Anthropic).</p>
      {tt && !tt.san_sang && <p className="mb-3 rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-800">{tt.ly_do}</p>}
      <label className="mb-3 flex items-center justify-between gap-3 text-[13px] font-semibold">Cho nhân viên dùng trợ lý AI
        <input type="checkbox" checked={bat} disabled={!sua} onChange={(e) => setBat(e.target.checked)} className="size-5 accent-accent-600" /></label>
      <label className="block"><span className="nhan-truong">Hạn mức token / tháng</span>
        <input type="number" min="0" step="100000" value={hm} disabled={!sua} onChange={(e) => setHm(e.target.value)} className="o-nhap so disabled:bg-slate-50" /></label>
      {sd && (
        <div className="mt-4">
          <div className="flex justify-between text-[12.5px]"><span className="text-slate-500">Đã dùng tháng này</span>
            <span className="so font-semibold">{so(sd.tong_token)} / {so(ct.ai_han_muc_thang)} ({tl}%)</span></div>
          <div className="mt-1.5 h-2 rounded-full bg-slate-100"><div className={tl >= 90 ? 'h-2 rounded-full bg-rose-500' : 'h-2 rounded-full bg-accent-600'} style={{ width: `${tl}%` }} /></div>
          <p className="so mt-1.5 text-[12px] text-slate-500">{so(sd.so_luot)} lượt hỏi{sd.so_loi ? ` · ${so(sd.so_loi)} lượt lỗi` : ''}</p>
          {sd.theo_nguoi.length > 0 && (
            <ul className="mt-2 divide-y divide-slate-100 text-[12.5px]">{sd.theo_nguoi.map((n) => (
              <li key={n.ho_ten} className="flex justify-between py-1.5"><span className="truncate">{n.ho_ten}</span><span className="so text-slate-500">{so(n.luot)} lượt · {so(n.token)}</span></li>))}</ul>
          )}
        </div>
      )}
      {loi && <p role="alert" className="mt-2 text-[12.5px] text-red-700">{loi}</p>}
      {sua && doi && <div className="mt-4 flex justify-end"><button onClick={luu} disabled={dang} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button></div>}
    </section>
  );
}

export default function CauHinhCongTy() {
  const { congTy, coQuyen, taiToi } = useAuth();
  const { cay, taiLai } = useCay();
  const ct = cay?.cong_ty.find((c) => c.id === congTy?.id);
  const hst = cay?.he_sinh_thai.find((h) => h.id === congTy?.he_sinh_thai_id);
  const [f, setF] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const sua = coQuyen('to_chuc.sua');
  useEffect(() => { if (ct) setF({ ten: ct.ten, ma: ct.ma, ma_so_thue: ct.ma_so_thue || '', dia_chi: ct.dia_chi || '', so_dien_thoai: ct.so_dien_thoai || '', email: ct.email || '' }); }, [ct]);

  if (!ct || !f) return <div className="m-8 h-64 animate-pulse rounded-lg bg-slate-100" />;
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  async function luu(e) {
    e.preventDefault(); setDangGui(true); setLoi(''); setTb('');
    try { await api.patch(`/to-chuc/cong-ty/${ct.id}`, f); setTb('Đã lưu thông tin công ty'); await Promise.all([taiLai(), taiToi()]); } catch (err) { setLoi(loiCua(err)); }
    setDangGui(false);
  }

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Hệ thống', 'Cấu hình công ty']} tieuDe="Cấu hình công ty" moTa="Thông tin pháp lý và liên hệ của công ty đang chọn." />
      <div className="grid gap-6 xl:grid-cols-[1fr_380px]">
        <form onSubmit={luu} data-huong-dan="thong-tin-cong-ty" className="the p-6">
          <h2 className="mb-5 flex items-center gap-2 text-lg font-semibold"><Building2 className="size-5 text-accent-600" aria-hidden />Thông tin công ty</h2>
          {!sua && <p className="mb-4 flex items-center gap-2 rounded bg-slate-50 px-3 py-2 text-[13px] text-slate-600"><Lock className="size-4" aria-hidden />Cần quyền "Sửa cơ cấu tổ chức" để chỉnh — đang xem ở chế độ chỉ đọc.</p>}
          <fieldset disabled={!sua} className="grid gap-4 sm:grid-cols-2">
            {[['ten', 'Tên công ty', 'text', true], ['ma', 'Mã công ty (trong hệ sinh thái)', 'text', true], ['ma_so_thue', 'Mã số thuế', 'text'],
              ['so_dien_thoai', 'Số điện thoại', 'text'], ['email', 'Email liên hệ', 'email'], ['dia_chi', 'Địa chỉ trụ sở', 'text']].map(([k, nhan, kieu, bb]) => (
              <label key={k} className={k === 'dia_chi' ? 'block sm:col-span-2' : 'block'}><span className="nhan-truong">{nhan}{bb && <span className="text-red-600"> *</span>}</span>
                <input type={kieu} required={bb} value={f[k]} onChange={doi(k)} className="o-nhap disabled:bg-slate-50" /></label>
            ))}
          </fieldset>
          <div className="mt-4 space-y-3"><BaoLoi>{loi}</BaoLoi>{tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}</div>
          {sua && <div className="mt-5 flex justify-end"><button disabled={dangGui} className="nut nut-chinh">{dangGui ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu cấu hình</button></div>}
        </form>
        <div className="space-y-6">
        <TheAI ct={ct} sua={sua} taiLai={taiLai} />
        <aside className="the h-fit p-6">
          <h2 className="mb-4 flex items-center gap-2 font-semibold"><Globe2 className="size-5 text-accent-600" aria-hidden />Hệ sinh thái</h2>
          <dl className="divide-y divide-slate-100 text-[13px]">
            {[['Tên', hst?.ten], ['Mã workspace', hst?.ma], ['Quy mô', hst?.quy_mo], ['Ngành nghề', hst?.nganh_nghe],
              ['Phân hệ đã bật', hst?.phan_he?.length ? hst.phan_he.map((p) => ({ hrm: 'Nhân sự', rbac: 'Phân quyền' }[p] || p)).join(', ') : null],
              ['Số công ty', cay.cong_ty.filter((c) => c.he_sinh_thai_id === hst?.id).length]].map(([k, v]) => (
              <div key={k} className="flex justify-between gap-4 py-2.5"><dt className="text-slate-500">{k}</dt><dd className="text-right font-semibold">{v || '—'}</dd></div>
            ))}
          </dl>
        </aside>
        </div>
      </div>
    </div>
  );
}
