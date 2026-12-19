import { useEffect, useState } from 'react';
import { Building2, FileText, Globe2, ImagePlus, Loader2, Lock, Save, Sparkles, Trash2 } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { BaoLoi, DauTrang } from '../components/HuyHieu';
import PhanHoiAi from '../components/PhanHoiAi';

const so = (n) => Number(n || 0).toLocaleString('vi-VN');

// 251: ảnh logo → thu về ≤ 480px cạnh dài, PNG (giữ nền trong) nếu ≤ 300KB, không thì JPEG — lưu nhúng trong cong_ty.mau_in
function docLogo(file) {
  return new Promise((ok, loi) => {
    if (!/^image\/(png|jpeg|webp)$/.test(file.type)) { loi(new Error('Chọn ảnh PNG / JPG / WebP')); return; }
    const anh = new Image();
    anh.onload = () => {
      const tl = Math.min(1, 480 / Math.max(anh.width, anh.height));
      const c = document.createElement('canvas'); c.width = Math.round(anh.width * tl); c.height = Math.round(anh.height * tl);
      c.getContext('2d').drawImage(anh, 0, 0, c.width, c.height);
      URL.revokeObjectURL(anh.src);
      let url = c.toDataURL('image/png');
      if (url.length > 300_000) url = c.toDataURL('image/jpeg', 0.85);
      if (url.length > 400_000) loi(new Error('Logo quá lớn sau khi thu nhỏ — chọn ảnh đơn giản hơn')); else ok(url);
    };
    anh.onerror = () => loi(new Error('Không đọc được ảnh'));
    anh.src = URL.createObjectURL(file);
  });
}
const O_MAU_IN = [
  ['hotline', 'Hotline', 100], ['website', 'Website', 200],
  ['tieu_de_bao_gia', 'Tiêu đề báo giá', 120, 'BÁO GIÁ'], ['tieu_de_don_hang', 'Tiêu đề đơn hàng', 120, 'ĐƠN HÀNG'],
  ['tieu_de_hoa_don', 'Tiêu đề hoá đơn', 120, 'HOÁ ĐƠN BÁN HÀNG'],
  ['ky_trai', 'Nhãn ô ký trái', 60, 'Khách hàng'], ['ky_phai', 'Nhãn ô ký phải', 60, 'Người lập'],
];
const VUNG_MAU_IN = [
  ['loi_chao', 'Lời chào (đầu báo giá)', 1000, 'Công ty xin trân trọng gửi Quý khách báo giá như sau:'],
  ['ngan_hang', 'Tài khoản ngân hàng', 500, 'STK 0123456789 — Vietcombank CN …, chủ TK: Công ty …'],
  ['bao_hanh', 'Bảo hành', 1000, 'Bảo hành 24 tháng phần cánh, thùng; 12 tháng phụ kiện…'],
];

/** Mẫu in báo giá / đơn / hoá đơn của công ty (như QLCV1 Cài đặt PDF): logo, hotline, website, STK, lời chào, bảo hành, tiêu đề, nhãn ký. */
function TheMauIn({ ct, sua }) {
  const [f, setF] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { setF(null); api.get(`/to-chuc/cong-ty/${ct.id}/mau-in`).then((r) => setF(r.data || {})).catch((e) => { setF({}); setLoi(loiCua(e)); }); }, [ct.id]);
  if (!f) return <div className="the h-40 animate-pulse" />;
  const dat = (k, v) => { setF((x) => ({ ...x, [k]: v })); setTb(''); };
  async function chonLogo(e) {
    const file = e.target.files?.[0]; e.target.value = '';
    if (!file) return;
    setLoi('');
    try { dat('logo', await docLogo(file)); } catch (er) { setLoi(er.message); }
  }
  async function luu(e) {
    e.preventDefault(); setDang(true); setLoi(''); setTb('');
    try { await api.patch(`/to-chuc/cong-ty/${ct.id}`, { mau_in: f }); setTb('Đã lưu mẫu in — mở lại tờ báo giá / hoá đơn để thấy.'); } catch (er) { setLoi(loiCua(er)); }
    setDang(false);
  }
  return (
    <form onSubmit={luu} className="the p-6">
      <h2 className="mb-1 flex items-center gap-2 text-lg font-semibold"><FileText className="size-5 text-accent-600" aria-hidden />Mẫu in báo giá / hoá đơn</h2>
      <p className="mb-4 text-[13px] text-slate-500">Hiện trên tờ in báo giá, đơn hàng, hoá đơn của công ty này. Bỏ trống ô nào thì tờ in không có mục đó.</p>
      <fieldset disabled={!sua || dang} className="space-y-4">
        <div className="flex flex-wrap items-center gap-4">
          <div className="flex size-24 items-center justify-center overflow-hidden rounded-xl border border-dashed border-slate-300 bg-slate-50">
            {f.logo ? <img src={f.logo} alt="Logo công ty" className="max-h-full max-w-full object-contain" /> : <ImagePlus className="size-7 text-slate-300" aria-hidden />}</div>
          <div className="space-y-2">
            <label className="nut nut-phu cursor-pointer"><ImagePlus className="size-4" aria-hidden />{f.logo ? 'Đổi logo' : 'Tải logo'}
              <input type="file" accept="image/png,image/jpeg,image/webp" hidden onChange={chonLogo} /></label>
            {f.logo && <button type="button" onClick={() => dat('logo', null)} className="nut nut-phu ml-2 text-rose-700"><Trash2 className="size-4" aria-hidden />Bỏ logo</button>}
            <p className="text-[12px] text-slate-500">PNG / JPG / WebP, tự thu nhỏ còn ≤ 480px.</p>
          </div>
        </div>
        <div className="grid gap-3 sm:grid-cols-2">
          {O_MAU_IN.map(([k, nhan, max, goiY]) => (
            <label key={k} className="block"><span className="nhan-truong">{nhan}</span>
              <input value={f[k] || ''} onChange={(e) => dat(k, e.target.value)} maxLength={max} placeholder={goiY} className="o-nhap disabled:bg-slate-50" /></label>))}
        </div>
        {VUNG_MAU_IN.map(([k, nhan, max, goiY]) => (
          <label key={k} className="block"><span className="nhan-truong">{nhan}</span>
            <textarea value={f[k] || ''} onChange={(e) => dat(k, e.target.value)} maxLength={max} rows={2} placeholder={goiY} className="o-nhap !h-auto py-2 disabled:bg-slate-50" /></label>))}
      </fieldset>
      <div className="mt-4 space-y-3"><BaoLoi>{loi}</BaoLoi>{tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}</div>
      {sua && <div className="mt-5 flex justify-end"><button disabled={dang} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu mẫu in</button></div>}
    </form>
  );
}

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
      <PhanHoiAi congTyId={ct.id} />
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
      <DauTrang duong={['Hệ thống', 'Cấu hình công ty']} tieuDe="Cấu hình công ty" />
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
        <TheMauIn ct={ct} sua={sua} />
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
