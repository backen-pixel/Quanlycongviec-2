/**
 * Tab Tài liệu (tách ảnh và tệp), Thành viên, Nhật ký của Chi tiết dự án (285). Chỉ đọc; chỉ có dữ liệu của thẻ mình xem được.
 * Link tệp ký bằng phiên của người dùng (kyLink) — kho tệp tự chặn lần nữa theo quyền thẻ.
 */
import { useEffect, useState } from 'react';
import { FileText } from 'lucide-react';
import { chuCaiDau, gioNgayVN, ngayCuaLuc, ngayVN } from '../../../lib/dinhDang';
import { ChuCai } from '../../HuyHieu';
import { kyLink } from '../../module/khoi/KhoiTep';
import { TenThe, TheoThe, TRONG } from './chung';

const co = (b) => (b >= 1048576 ? `${(b / 1048576).toFixed(1)} MB` : `${Math.max(1, Math.round(b / 1024))} KB`);

export function TabTaiLieu({ d }) {
  const [url, setUrl] = useState({});
  useEffect(() => { let con = true; kyLink(d.tep).then((u) => con && setUrl(u)).catch(() => {}); return () => { con = false; }; }, [d.tep]);
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  if (!d.tep.length) return <p className={TRONG}>Chưa có tài liệu nào trên các thẻ bạn xem được. Tải tệp lên ở tab Tài liệu của từng thẻ.</p>;
  const anh = d.tep.filter((t) => t.loai?.startsWith('image/'));
  const tep = d.tep.filter((t) => !t.loai?.startsWith('image/'));
  return (
    <div className="space-y-6">
      <section className="the p-4 sm:p-5">
        <h2 className="mb-3 text-lg font-semibold">Ảnh <span className="so text-[13px] font-normal text-slate-500">{anh.length}</span></h2>
        {!anh.length ? <p className="py-3 text-[13px] text-slate-500">Chưa có ảnh.</p> : (
          <ul className="grid grid-cols-2 gap-3 sm:grid-cols-4 xl:grid-cols-6">
            {anh.map((t) => (
              <li key={t.id} className="min-w-0">
                <a href={url[t.duong]} target="_blank" rel="noreferrer" className="block overflow-hidden rounded-lg border border-slate-200 bg-slate-50 hover:border-accent-600/50" title={`Mở ${t.ten}`}>
                  {url[t.duong] ? <img src={url[t.duong]} alt={t.ten} loading="lazy" className="h-28 w-full object-cover" /> : <span className="block h-28 animate-pulse bg-slate-100" />}</a>
                <span className="mt-1 block truncate text-xs text-slate-600">{t.ten}</span>
                <span className="block truncate text-xs text-slate-500">#{the.get(t.ban_ghi_id).so} {the.get(t.ban_ghi_id).module}</span>
              </li>))}
          </ul>)}
      </section>
      <section className="the p-4 sm:p-5">
        <h2 className="mb-3 text-lg font-semibold">Tệp <span className="so text-[13px] font-normal text-slate-500">{tep.length}</span></h2>
        {!tep.length ? <p className="py-3 text-[13px] text-slate-500">Chưa có tệp.</p> : (
          <ul className="divide-y divide-slate-100">
            {tep.map((t) => (
              <li key={t.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2 text-[13px]">
                <FileText className="size-4 shrink-0 text-slate-400" aria-hidden />
                <span className="min-w-0 flex-1 basis-48 truncate">{url[t.duong]
                  ? <a href={url[t.duong]} target="_blank" rel="noreferrer" className="font-medium text-accent-700 hover:underline">{t.ten}</a> : <span className="font-medium">{t.ten}</span>}</span>
                <span className="truncate text-xs text-slate-500"><TenThe x={the.get(t.ban_ghi_id)} /></span>
                <span className="text-slate-600">{t.nguoi_tao || '—'}</span>
                <span className="so text-xs text-slate-500">{ngayCuaLuc(t.tao_luc)} · {co(Number(t.co))}</span>
              </li>))}
          </ul>)}
      </section>
    </div>
  );
}

const VAI = { phu_trach: 'Phụ trách', chiu_trach_nhiem: 'Chịu trách nhiệm', tham_gia: 'Tham gia', giam_sat: 'Giám sát', theo_doi: 'Xem' };

export function TabThanhVien({ d }) {
  return (
    <TheoThe d={d} gi="thành viên">
      {(x) => {
        const ds = d.thanh_vien.filter((n) => n.ban_ghi_id === x.id);
        if (!ds.length) return <p className="py-3 text-[13px] text-slate-500">Thẻ này chưa giao cho ai. Mở thẻ, tab Thành viên để thêm người.</p>;
        return (
          <ul className="grid gap-2 sm:grid-cols-2 xl:grid-cols-3">
            {ds.map((n) => (
              <li key={`${n.id}-${n.vai}`} className="flex items-center gap-2.5 rounded-lg bg-slate-50 px-3 py-2 text-[13px]">
                <ChuCai chu={chuCaiDau(n.ho_ten)} />
                <span className="min-w-0"><span className="block truncate font-semibold">{n.ho_ten}</span><span className="block text-xs text-slate-500">{VAI[n.vai] || n.vai}</span></span>
              </li>))}
          </ul>);
      }}
    </TheoThe>
  );
}

export function noiDung(k) {
  if (k.loai === 'tao') return 'Tạo thẻ';
  if (k.loai === 'buoc') return `Chuyển cột: ${k.tu_buoc || '—'} → ${k.den_buoc || '—'}`;
  if (k.loai === 'nguoi') return 'Đổi thành viên của thẻ';
  if (k.phu_trach_moi) return `Giao phụ trách cho ${k.phu_trach_moi}`;
  if (k.han_moi || k.han_cu) return `Đổi hạn: ${ngayVN(k.han_cu)} → ${ngayVN(k.han_moi)}`;
  return 'Sửa thông tin thẻ';
}

export function TabNhatKy({ d }) {
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  if (!d.lich_su.length) return <p className={TRONG}>Chưa có thay đổi nào được ghi trên các thẻ bạn xem được.</p>;
  return (
    <section className="the p-4 sm:p-5">
      <ul className="divide-y divide-slate-100">
        {d.lich_su.map((k, i) => (
          <li key={i} className="flex flex-wrap items-baseline gap-x-3 gap-y-0.5 py-2 text-[13px]">
            <span className="so w-32 shrink-0 text-xs text-slate-500">{gioNgayVN(k.luc)}</span>
            <span className="min-w-0 flex-1 basis-56">{noiDung(k)}{k.ly_do && <span className="text-slate-500"> — {k.ly_do}</span>}</span>
            <span className="truncate text-xs text-slate-500"><TenThe x={the.get(k.ban_ghi_id)} /></span>
            <span className="text-slate-600">{k.nguoi || 'Hệ thống'}</span>
          </li>))}
      </ul>
      {d.lich_su.length >= 200 && <p className="pt-3 text-center text-xs text-slate-500">Hiện 200 thay đổi mới nhất. Xem đủ trong tab Lịch sử của từng thẻ.</p>}
    </section>
  );
}
