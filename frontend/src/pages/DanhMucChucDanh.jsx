import { useMemo, useRef, useState } from 'react';
import clsx from 'clsx';
import { CircleCheck, CirclePause, Download, FilePen, Loader2, Pause, Pencil, Play, Plus, RotateCcw, Search, ShieldCheck, UserX, Users } from 'lucide-react';
import api, { loiCua, taiFile } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { BaoLoi, DauTrang, TheSo } from '../components/HuyHieu';

const MAU_NHOM = ['bg-accent-50 text-accent-700 border-blue-200', 'bg-violet-50 text-violet-700 border-violet-200', 'bg-[#fffbeb] text-[#92400e] border-[#fde68a]',
  'bg-[#ecfdf5] text-[#065f46] border-[#a7f3d0]', 'bg-rose-50 text-rose-700 border-rose-200', 'bg-slate-100 text-slate-600 border-slate-200'];
const mauNhom = (n) => MAU_NHOM[[...(n || '')].reduce((a, c) => a + c.charCodeAt(0), 0) % MAU_NHOM.length];
const RONG = { id: null, ten: '', nhom: '', ma: '', thu_tu: 100, dang_hoat_dong: true, ly_do: '' };

export default function DanhMucChucDanh() {
  const { congTy, coQuyen } = useAuth();
  const { cay, loi: loiCay, taiLai } = useCay();
  const [q, setQ] = useState('');
  const [nhom, setNhom] = useState('');
  const [tab, setTab] = useState('dung');
  const [f, setF] = useState(RONG);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const oTen = useRef(null);
  const sua = coQuyen('to_chuc.sua');

  const ds = useMemo(() => (cay?.chuc_danh || []).filter((c) => c.cong_ty_id === congTy?.id), [cay, congTy?.id]);
  const so = (id) => cay?.so_nguoi[id] || 0;
  const dsNhom = [...new Set(ds.map((c) => c.nhom).filter(Boolean))].sort();
  const hien = ds.filter((c) => (tab === 'dung' ? c.dang_hoat_dong : !c.dang_hoat_dong) && (!nhom || c.nhom === nhom)
    && (!q || `${c.ten} ${c.ma || ''}`.toLowerCase().includes(q.toLowerCase())));
  const dung = ds.filter((c) => c.dang_hoat_dong);
  const coNguoi = dung.filter((c) => so(c.id) > 0);
  const tongNguoi = coNguoi.reduce((a, c) => a + so(c.id), 0);

  if (loiCay) return <div className="p-8"><BaoLoi>{loiCay}</BaoLoi></div>;

  const doi = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value });
  const moi = () => { setF(RONG); setLoi(''); oTen.current?.focus(); };
  const chonSua = (c) => { setF({ id: c.id, ten: c.ten, nhom: c.nhom || '', ma: c.ma || '', thu_tu: c.thu_tu, dang_hoat_dong: c.dang_hoat_dong, ly_do: '' }); setLoi(''); oTen.current?.focus(); };
  async function luu(e, ghiDe) {
    e?.preventDefault();
    const d = { ...f, ...ghiDe };
    if (!d.ly_do?.trim()) { setLoi('Cần ghi lý do điều chỉnh / tạo mới (lưu vào nhật ký kiểm toán)'); return; }
    setDangGui(true); setLoi(''); setTb('');
    try {
      await api.post('/to-chuc/chuc-danh/luu', { ...d, cong_ty_id: congTy.id, thu_tu: Number(d.thu_tu) || 100 });
      setTb(d.id ? `Đã lưu "${d.ten}"` : `Đã thêm chức danh "${d.ten}"`); setF(RONG); await taiLai();
    } catch (err) { setLoi(loiCua(err)); }
    setDangGui(false);
  }
  const doiTrangThai = (c) => {
    const lyDo = window.prompt(`${c.dang_hoat_dong ? 'Ngừng' : 'Dùng lại'} chức danh "${c.ten}" — lý do:`);
    if (lyDo) luu(null, { id: c.id, ten: c.ten, nhom: c.nhom || '', ma: c.ma || '', thu_tu: c.thu_tu, dang_hoat_dong: !c.dang_hoat_dong, ly_do: lyDo });
  };

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Cơ cấu tổ chức', 'Danh mục chức danh']} tieuDe="Danh mục chức danh"
        phu={<span className="flex items-center gap-1.5 rounded border border-blue-200 bg-accent-50 px-2.5 py-1 text-[13px] font-bold uppercase text-accent-700"><span className="size-1.5 rounded-full bg-current" aria-hidden />{congTy?.ten}</span>}>
        <button onClick={() => taiFile('/to-chuc/chuc-danh/xuat', { cong_ty_id: congTy.id }, 'chuc-danh.csv')} className="nut nut-phu"><Download className="size-4" aria-hidden />Xuất Excel</button>
        {sua && <button onClick={moi} data-huong-dan="them-chuc-danh" className="nut nut-chinh"><Plus className="size-4" aria-hidden />Thêm chức danh</button>}
      </DauTrang>

      <div className="mb-6 grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        <TheSo nhan="Đang dùng" so={dung.length} donVi="chức danh" icon={CircleCheck} tong="xanh" phu={ds.length ? `${Math.round((dung.length / ds.length) * 100)}% trên tổng số` : null} phuMau="text-[#065f46]" />
        <TheSo nhan="Đã ngừng" so={ds.length - dung.length} donVi="chức danh" icon={CirclePause} tong="xam" phu="Không thể gán mới" />
        <TheSo nhan="Có người giữ" so={coNguoi.length} donVi="chức danh" icon={Users} phu={`${tongNguoi} nhân sự đang nắm`} phuMau="text-accent-600" />
        <TheSo nhan="Chưa ai dùng" so={dung.length - coNguoi.length} donVi="vị trí sẵn" icon={UserX} tong="vang" phu="Khung định biên dự phòng" phuMau="text-[#92400e]" />
      </div>
      {tb && <p role="status" className="mb-4 rounded border border-[#a7f3d0] bg-[#ecfdf5] px-4 py-2.5 text-[13px] text-[#065f46]">{tb}</p>}

      <div className="the grid overflow-hidden xl:grid-cols-[1fr_400px]">
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-3 border-b border-slate-200 p-4">
            <label className="relative min-w-56 flex-1"><span className="sr-only">Tìm chức danh</span>
              <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
              <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Tìm theo tên chức danh, mã chức vụ…" className="o-nhap !h-10 pl-9" /></label>
            <label className="flex items-center gap-2 text-[13px] font-semibold">Nhóm:
              <select value={nhom} onChange={(e) => setNhom(e.target.value)} className="o-nhap !h-10 !w-52"><option value="">Tất cả nhóm ({ds.length})</option>
                {dsNhom.map((n) => <option key={n} value={n}>{n} ({ds.filter((c) => c.nhom === n).length})</option>)}</select></label>
            {(q || nhom) && <button onClick={() => { setQ(''); setNhom(''); }} className="flex items-center gap-1 text-[13px] text-slate-500"><RotateCcw className="size-3.5" aria-hidden />Đặt lại bộ lọc</button>}
            <span className="so ml-auto font-mono text-xs text-slate-500">Hiển thị {hien.length} / {ds.length} mục</span>
            <div className="flex w-full gap-1" role="tablist">
              {[['dung', `Đang hoạt động (${dung.length})`], ['ngung', `Đã ngừng (${ds.length - dung.length})`]].map(([k, t]) => (
                <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTab(k)} className={clsx('rounded px-3 py-1.5 text-[13px] font-semibold', tab === k ? 'border border-blue-200 bg-accent-50 text-accent-700' : 'text-slate-600')}>{t}</button>
              ))}
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-left">
              <thead className="border-b border-slate-200 bg-slate-50/80"><tr>{['Tên chức danh', 'Nhóm phân loại', 'Người giữ', 'Trạng thái', 'Thao tác'].map((c) => <th key={c} className={clsx('nhan-nho px-4 py-3', c === 'Người giữ' && 'text-right')}>{c}</th>)}</tr></thead>
              <tbody className="divide-y divide-slate-200">
                {!cay && <tr><td colSpan={5} className="p-4"><div className="h-24 animate-pulse rounded bg-slate-100" /></td></tr>}
                {hien.map((c) => (
                  <tr key={c.id} className={clsx('hover:bg-slate-50', !c.dang_hoat_dong && 'text-slate-400', f.id === c.id && 'bg-accent-50/50')}>
                    <td className="px-4 py-3"><div className={clsx('font-semibold', !c.dang_hoat_dong && 'line-through')}>{c.ten}</div>
                      <div className="font-mono text-xs text-slate-500">CODE: {c.ma || '—'} · Thứ tự {c.thu_tu}</div></td>
                    <td className="px-4">{c.nhom ? <span className={clsx('rounded border px-2 py-0.5 text-xs font-semibold', mauNhom(c.nhom))}>{c.nhom}</span> : <span className="text-xs text-slate-400">Chưa phân nhóm</span>}</td>
                    <td className={clsx('so px-4 text-right font-semibold', !so(c.id) && 'italic text-slate-400')}>{so(c.id)} người</td>
                    <td className="px-4"><span className={clsx('inline-flex items-center gap-1.5 rounded border px-2 py-0.5 text-xs font-semibold', c.dang_hoat_dong ? 'border-[#a7f3d0] bg-[#ecfdf5] text-[#065f46]' : 'border-slate-200 bg-slate-100 text-slate-500')}>
                      <span className="size-1.5 rounded-full bg-current" aria-hidden />{c.dang_hoat_dong ? 'Đang dùng' : 'Đã ngừng'}</span></td>
                    <td className="px-4">
                      {sua && (
                        <div className="flex items-center gap-1">
                          <button onClick={() => chonSua(c)} className="rounded p-1.5 hover:bg-slate-100" aria-label={`Sửa ${c.ten}`}><Pencil className="size-4" /></button>
                          {c.dang_hoat_dong
                            ? <button onClick={() => doiTrangThai(c)} disabled={so(c.id) > 0} title={so(c.id) ? `Còn ${so(c.id)} người đang giữ` : 'Ngừng dùng'} className="rounded p-1.5 hover:bg-slate-100 disabled:opacity-30" aria-label={`Ngừng ${c.ten}`}><Pause className="size-4" /></button>
                            : <button onClick={() => doiTrangThai(c)} className="rounded p-1.5 hover:bg-slate-100" aria-label={`Dùng lại ${c.ten}`}><Play className="size-4" /></button>}
                          {c.dang_hoat_dong && so(c.id) > 0 && <span className="text-[11px] text-slate-400">còn {so(c.id)} người giữ</span>}
                        </div>
                      )}
                    </td>
                  </tr>
                ))}
                {cay && hien.length === 0 && <tr><td colSpan={5} className="px-4 py-12 text-center text-[13px] text-slate-500">Không có chức danh nào</td></tr>}
              </tbody>
            </table>
          </div>
        </div>

        <form onSubmit={luu} className="border-t border-slate-200 p-6 xl:border-l xl:border-t-0">
          <div className="mb-5 flex items-start justify-between gap-3 border-b border-slate-200 pb-4">
            <div className="flex gap-3"><span className="flex size-10 items-center justify-center rounded bg-accent-50 text-accent-700"><FilePen className="size-5" aria-hidden /></span>
              <div><h2 className="font-semibold">{f.id ? 'Sửa chức danh' : 'Thêm chức danh mới'}</h2><p className="text-xs text-slate-500">Khởi tạo chức danh và phân cấp vị trí chuẩn</p></div></div>
            <span className="rounded bg-slate-100 px-2 py-1 font-mono text-[11px] font-bold">MODE: {f.id ? 'EDIT' : 'CREATE'}</span>
          </div>
          {!sua ? <p className="text-[13px] text-slate-500"><ShieldCheck className="mb-1 inline size-4" aria-hidden /> Cần quyền "Sửa cơ cấu tổ chức" để thêm / sửa chức danh.</p> : (
            <div className="space-y-4">
              <label className="block"><span className="nhan-truong">Tên chức danh <span className="text-red-600">*</span></span>
                <input ref={oTen} required value={f.ten} onChange={doi('ten')} placeholder="Ví dụ: Kiến trúc sư trưởng" className="o-nhap" />
                <span className="mt-1 block text-xs text-slate-500">Tên chuẩn dùng trong hợp đồng lao động & quyết định bổ nhiệm</span></label>
              <label className="block"><span className="nhan-truong">Nhóm chức danh</span>
                <input list="ds-nhom" value={f.nhom} onChange={doi('nhom')} placeholder="Quản lý, Kinh doanh, Sản xuất…" className="o-nhap" />
                <datalist id="ds-nhom">{dsNhom.map((n) => <option key={n} value={n} />)}</datalist></label>
              <div className="grid grid-cols-2 gap-3">
                <label className="block"><span className="nhan-truong">Mã chức danh</span><input value={f.ma} onChange={doi('ma')} placeholder="TITLE-ENG-001" className="o-nhap font-mono" /></label>
                <label className="block"><span className="nhan-truong">Thứ tự hiển thị</span><input type="number" min="0" value={f.thu_tu} onChange={doi('thu_tu')} className="o-nhap so" /></label>
              </div>
              <p className="-mt-2 text-xs text-slate-500">Số càng nhỏ càng xếp trên trong danh sách chọn.</p>
              <label className="block"><span className="mb-1 flex justify-between"><span className="nhan-truong !mb-0">Lý do điều chỉnh / tạo mới <span className="text-red-600">*</span></span>
                <span className="rounded border border-[#fde68a] bg-[#fffbeb] px-1.5 text-[11px] font-semibold text-[#92400e]">Sổ kiểm toán</span></span>
                <textarea rows={3} value={f.ly_do} onChange={doi('ly_do')} placeholder="Ghi rõ căn cứ (ví dụ: Quyết định số 142/QĐ-HĐQT…)" className="o-nhap !h-auto py-2" />
                <span className="mt-1 block text-xs text-slate-500">Bắt buộc — lưu vào nhật ký kiểm toán.</span></label>
              <label className="flex items-center justify-between rounded bg-slate-50 px-3 py-2.5 text-[13px] font-semibold">Kích hoạt sử dụng ngay
                <input type="checkbox" checked={f.dang_hoat_dong} onChange={doi('dang_hoat_dong')} className="size-4 accent-accent-600" /></label>
              <BaoLoi>{loi}</BaoLoi>
              <div className="flex justify-end gap-2 border-t border-slate-200 pt-4">
                <button type="button" onClick={moi} className="nut nut-phu">Huỷ</button>
                <button disabled={dangGui} className="nut nut-chinh">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu chức danh</button>
              </div>
            </div>
          )}
        </form>
      </div>
    </div>
  );
}
