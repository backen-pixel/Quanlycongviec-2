import { useState } from 'react';
import { FileDown, Loader2, Upload } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { MAU_CSV, csvThanhNhanVien } from '../../lib/csv';
import { BaoLoi, HopThoai } from '../HuyHieu';

/** Nhập nhiều nhân viên từ CSV (Excel → Lưu thành CSV UTF-8). Tên phòng ban / khu vực / chức danh phải có sẵn trong công ty. */
export default function NhapCsv({ congTy, dong, xong }) {
  const [dongDl, setDongDl] = useState(null);
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);

  async function chonFile(e) {
    setLoi(''); setKq(null);
    const f = e.target.files?.[0];
    if (!f) return;
    const ds = csvThanhNhanVien(await f.text());
    if (!ds.length || !('ho_ten' in ds[0])) { setLoi('Không đọc được — cần cột "Họ và tên" ở dòng đầu (xem file mẫu)'); setDongDl(null); return; }
    setDongDl(ds);
  }
  async function nhap() {
    setDangGui(true); setLoi('');
    try { const { data } = await api.post('/nhan-vien/nhap', { cong_ty_id: congTy.id, dong: dongDl }); setKq(data); if (data.thanh_cong) xong(); } catch (e) { setLoi(loiCua(e)); }
    setDangGui(false);
  }
  function taiMau() {
    const url = URL.createObjectURL(new Blob([MAU_CSV], { type: 'text/csv' }));
    Object.assign(document.createElement('a'), { href: url, download: 'mau-nhap-nhan-vien.csv' }).click();
    URL.revokeObjectURL(url);
  }

  return (
    <HopThoai tieuDe="Nhập nhân viên từ Excel / CSV" moTa={`Vào công ty ${congTy.ten}. Tối đa 500 dòng mỗi lần.`} dong={dong}
      chan={<>
        <button onClick={dong} className="nut nut-phu">Đóng</button>
        {dongDl && !kq && <button onClick={nhap} disabled={dangGui} className="nut nut-chinh">{dangGui ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Upload className="size-4" aria-hidden />} Nhập {dongDl.length} dòng</button>}
      </>}>
      <div className="space-y-4 text-[13px]">
        <p className="text-slate-600">Trong Excel chọn <b>Lưu thành → CSV UTF-8</b>. Cột bắt buộc: Họ và tên. Cột tuỳ chọn: Email, Số điện thoại, Ngày vào (dd/mm/yyyy), Phòng ban, Khu vực, Chức danh — ghi đúng tên đang có trong công ty.</p>
        <button onClick={taiMau} className="flex items-center gap-1.5 font-semibold text-accent-600"><FileDown className="size-4" aria-hidden /> Tải file mẫu</button>
        <input type="file" accept=".csv,text/csv" onChange={chonFile} className="block w-full rounded border border-dashed border-slate-300 p-4" aria-label="Chọn file CSV" />
        <BaoLoi>{loi}</BaoLoi>
        {dongDl && !kq && (
          <div className="max-h-48 overflow-auto rounded border border-slate-200">
            <table className="w-full text-left text-xs">
              <thead className="bg-slate-100"><tr>{['Họ tên', 'Email', 'Phòng ban', 'Chức danh'].map((c) => <th key={c} className="px-2 py-1.5">{c}</th>)}</tr></thead>
              <tbody>{dongDl.slice(0, 20).map((r, i) => <tr key={i} className="border-t border-slate-100"><td className="px-2 py-1">{r.ho_ten}</td><td className="px-2 py-1">{r.email}</td><td className="px-2 py-1">{r.phong_ban}</td><td className="px-2 py-1">{r.chuc_danh}</td></tr>)}</tbody>
            </table>
            {dongDl.length > 20 && <p className="px-2 py-1 text-slate-500">… và {dongDl.length - 20} dòng nữa</p>}
          </div>
        )}
        {kq && (
          <div className="space-y-2">
            <p className="rounded bg-[#ecfdf5] px-3 py-2 font-semibold text-[#065f46]">Đã nhập {kq.thanh_cong} nhân viên.</p>
            {kq.loi.length > 0 && (
              <div className="rounded border border-[#fecaca] bg-[#fef2f2] px-3 py-2 text-[#991b1b]">
                <b>{kq.loi.length} dòng lỗi:</b>
                <ul className="mt-1 max-h-32 list-disc overflow-auto pl-5">{kq.loi.map((r) => <li key={r.dong}>Dòng {r.dong}: {r.loi}</li>)}</ul>
              </div>
            )}
          </div>
        )}
      </div>
    </HopThoai>
  );
}
