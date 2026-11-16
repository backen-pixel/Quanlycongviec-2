import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Eye, History, IdCard, Lock, Mail, SquareArrowOutUpRight } from 'lucide-react';
import { chuCaiDau, ngayVN, thamNien } from '../../lib/dinhDang';
import { ChuCai, HuyHieuTrangThai, HuyHieuVaiTro } from '../HuyHieu';

/** Che email / SĐT như màn Stitch 6fce — bấm "Xem" mới hiện. */
const cheEmail = (e) => (e ? e.replace(/^(.{3}).*(@).*(\..+)$/, '$1•••$2•••$3') : '—');
const cheSdt = (s) => (s ? `${s.slice(0, 4)} ••• ${s.slice(-2)}` : '—');

export default function XemNhanh({ nv }) {
  const [hien, setHien] = useState(false);
  useEffect(() => setHien(false), [nv?.id]);
  if (!nv) {
    return (
      <aside className="the flex h-fit flex-col items-center p-8 text-center text-[13px] text-slate-500">
        <IdCard className="mb-3 size-8 text-slate-300" aria-hidden />Chọn một dòng để xem nhanh hồ sơ
      </aside>
    );
  }
  return (
    <aside className="the h-fit overflow-hidden" aria-label="Xem nhanh hồ sơ">
      <div className="flex items-center justify-between px-5 pt-5">
        <h2 className="flex items-center gap-2 font-semibold"><IdCard className="size-5 text-accent-600" aria-hidden />Xem nhanh hồ sơ</h2>
        <HuyHieuTrangThai trangThai={nv.trang_thai} />
      </div>
      <div className="m-5 flex flex-col items-center rounded-lg bg-accent-50 px-4 py-6 text-center">
        <ChuCai chu={chuCaiDau(nv.ho_ten)} co="vua" toi />
        <div className="mt-3 text-lg font-semibold">{nv.ho_ten}</div>
        <div className="text-[13px] font-medium text-accent-600">{nv.chuc_danh || 'Chưa có chức danh'}</div>
        <div className="mt-2"><HuyHieuVaiTro vaiTro={nv.vai_tro} /></div>
      </div>
      <dl className="mx-5 divide-y divide-slate-100 text-[13px]">
        {[['Mã nhân viên', <span className="so font-mono font-semibold">{nv.ma_nv}</span>], ['Phòng ban', nv.phong_ban], ['Khu vực', nv.khu_vuc],
          ['Quản lý trực tiếp', nv.quan_ly], ['Ngày vào', `${ngayVN(nv.ngay_vao)} (${thamNien(nv.ngay_vao, nv.ngay_nghi)})`],
          ['Tài khoản', nv.tai_khoan_bi_khoa ? 'Bị khoá' : nv.co_tai_khoan ? 'Đã cấp' : 'Chưa có']].map(([k, v]) => (
          <div key={k} className="flex justify-between gap-4 py-2.5"><dt className="text-slate-500">{k}:</dt><dd className="text-right font-semibold">{v || '—'}</dd></div>
        ))}
      </dl>
      <div className="m-5 rounded-lg border border-slate-200 bg-slate-50 p-4 text-[13px]">
        <div className="mb-2 flex items-center justify-between text-slate-500"><span>Thông tin liên hệ</span><Lock className="size-4" aria-hidden /></div>
        <div className="flex justify-between py-1"><span className="text-slate-500">Email:</span><span className="font-mono">{hien ? nv.email || '—' : cheEmail(nv.email)}</span></div>
        <div className="flex justify-between py-1"><span className="text-slate-500">Điện thoại:</span><span className="font-mono">{hien ? nv.so_dien_thoai || '—' : cheSdt(nv.so_dien_thoai)}</span></div>
        {!hien && <button onClick={() => setHien(true)} className="nut nut-phu mt-2 w-full !h-8"><Eye className="size-4" aria-hidden /> Xem email và điện thoại</button>}
      </div>
      <div className="space-y-2 px-5 pb-5">
        <Link to={`/nhan-vien/${nv.id}`} className="nut nut-nhan w-full"><SquareArrowOutUpRight className="size-4" aria-hidden /> Mở toàn bộ hồ sơ 360°</Link>
        <div className="grid grid-cols-2 gap-2">
          {nv.email ? <a href={`mailto:${nv.email}`} className="nut nut-phu !h-9"><Mail className="size-4" aria-hidden /> Gửi email</a>
            : <span className="nut nut-phu !h-9 cursor-not-allowed opacity-50"><Mail className="size-4" aria-hidden /> Gửi email</span>}
          <Link to={`/nhan-vien/${nv.id}#nhat-ky`} className="nut nut-phu !h-9"><History className="size-4" aria-hidden /> Nhật ký</Link>
        </div>
      </div>
    </aside>
  );
}
