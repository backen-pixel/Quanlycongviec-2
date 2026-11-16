import { useEffect, useState } from 'react';
import { Building2, Globe2, Loader2, Lock, Save } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { BaoLoi, DauTrang } from '../components/HuyHieu';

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
      <DauTrang duong={['Bảo mật & hệ thống', 'Cấu hình công ty']} tieuDe="Cấu hình công ty" moTa="Thông tin pháp lý và liên hệ của công ty đang chọn." />
      <div className="grid gap-6 xl:grid-cols-[1fr_380px]">
        <form onSubmit={luu} className="the p-6">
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
  );
}
