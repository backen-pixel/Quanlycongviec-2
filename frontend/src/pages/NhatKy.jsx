import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Eye, History, KeyRound, ShieldAlert, ShieldCheck, FilePen } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { moTaNhatKy, loaiNhatKy } from '../lib/nhatKy';
import { BaoLoi, DauTrang } from '../components/HuyHieu';
import PhanTrang from '../components/PhanTrang';
import { gioNgayVN } from '../lib/dinhDang';

const LOAI = [['', 'Tất cả'], ['dang_nhap', 'Đăng nhập'], ['dang_nhap_sai', 'Đăng nhập sai'], ['xem', 'Xem thông tin riêng'], ['thay_doi', 'Thay đổi dữ liệu']];
const ICON = { dang_nhap: [KeyRound, 'bg-accent-50 text-accent-700'], rieng_tu: [Eye, 'bg-[#fffbeb] text-[#92400e]'],
  quyen: [ShieldCheck, 'bg-violet-50 text-violet-700'], thay_doi: [FilePen, 'bg-slate-100 text-slate-600'], canh_bao: [ShieldAlert, 'bg-rose-50 text-rose-700'] };

export default function NhatKy() {
  const [loai, setLoai] = useState('');
  const [trang, setTrang] = useState(1);
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => { setTrang(1); }, [loai]);
  const [lan, setLan] = useState(0);
  useEffect(() => {
    let bo = false;
    setKq(null); setLoi('');
    api.get('/nhat-ky', { params: { loai: loai || undefined, trang } })
      .then((r) => { if (!bo) setKq(r.data); }).catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };   // đổi tab nhanh: kết quả của tab cũ về sau không ghi đè
  }, [loai, trang, lan]);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Hệ thống', 'Nhật ký truy cập']} tieuDe="Nhật ký kiểm toán & truy cập" />
      <div className="mb-4 flex flex-wrap gap-1 rounded bg-white p-1 ring-1 ring-slate-200" role="tablist">
        {LOAI.map(([k, t]) => (
          <button key={k} role="tab" aria-selected={loai === k} onClick={() => setLoai(k)} className={clsx('rounded px-3 py-1.5 text-[13px] font-semibold', loai === k ? 'bg-accent-600 text-white' : 'text-slate-600')}>{t}</button>
        ))}
      </div>
      <BaoLoi thuLai={() => setLan((x) => x + 1)}>{loi}</BaoLoi>
      <div className="the overflow-hidden">
        <div className="overflow-x-auto">
          <table className="bang-dinh w-full text-left text-[13px]">
            <thead className="border-b border-slate-200 bg-slate-50/80"><tr>{['Thời điểm', 'Hành động', 'Người thực hiện', 'Đối tượng', 'Lý do / chi tiết'].map((c) => <th key={c} className="nhan-nho px-4 py-3">{c}</th>)}</tr></thead>
            <tbody className="divide-y divide-slate-200">
              {!kq && !loi && <tr><td colSpan={5} className="p-4"><div className="h-40 animate-pulse rounded bg-slate-100" /></td></tr>}
              {kq?.du_lieu.map((r) => {
                const [Icon, mau] = ICON[loaiNhatKy(r)];
                return (
                  <tr key={r.id} className="hover:bg-slate-50">
                    <td className="so whitespace-nowrap px-4 py-3 text-slate-500">{gioNgayVN(r.luc)}</td>
                    <td className="px-4 py-3"><span className="flex items-center gap-2"><span className={clsx('flex size-7 shrink-0 items-center justify-center rounded', mau)}><Icon className="size-3.5" aria-hidden /></span><span className="font-medium">{moTaNhatKy(r)}</span></span></td>
                    <td className="px-4 py-3 font-semibold">{r.nguoi}</td>
                    <td className="px-4 py-3">{r.nhan_vien_id && r.doi_tuong ? <Link to={`/employees/${r.nhan_vien_id}`} className="text-accent-600 hover:underline">{r.doi_tuong}</Link> : '—'}</td>
                    <td className="px-4 py-3 text-slate-500">{r.ly_do || (/^DANG_NHAP/.test(r.hanh_dong) ? [r.sau?.ip, r.sau?.thiet_bi?.slice(0, 40)].filter(Boolean).join(' · ') : '') || '—'}</td>
                  </tr>
                );
              })}
              {kq && kq.du_lieu.length === 0 && <tr><td colSpan={5} className="px-4 py-12 text-center text-slate-500"><History className="mx-auto mb-2 size-6 text-slate-300" aria-hidden />Chưa có bản ghi</td></tr>}
            </tbody>
          </table>
        </div>
        {kq && kq.tong > 0 && <PhanTrang trang={trang} tong={kq.tong} soDong={kq.so_dong} doiTrang={setTrang} nhan="bản ghi (số ước tính)" />}
      </div>
    </div>
  );
}
