/**
 * Đơn phát sinh / Đặt xưởng khác (274, theo QLCV1 ProductionDetail) — mở từ nút Thao tác của thẻ Sản xuất.
 *   phat_sinh: thẻ Sản xuất mới cùng xưởng, giữ khách + ngày lắp, không tạo deal; xưởng tự thêm vật tư / hạng mục.
 *   xuong_khac: thẻ Sản xuất ở xưởng khác, chép hạng mục đã tích (mặc định tất cả), khách ghi vào mô tả (không SĐT).
 * Tạo xong mở luôn thẻ mới. Quyền do hàm SQL quyết (sửa thẻ Sản xuất).
 */
import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Factory, FilePlus2, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, HopThoai } from '../../HuyHieu';

export default function HopSxCon({ the, kieu, dong, oLai }) {   // oLai: mở từ deal (296) — tạo xong ở lại deal
  const ps = kieu === 'phat_sinh';
  const di = useNavigate();
  const [ds, setDs] = useState(null);   // xuong_khac: { cong_ty, hang_muc }
  const [ct, setCt] = useState('');
  const [chon, setChon] = useState(new Set());
  const [ten, setTen] = useState(ps ? `Phát sinh — ${the.tieu_de}` : the.tieu_de);
  const [ghi, setGhi] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    if (ps) return;
    api.get(`/ban-ghi/${the.id}/xuong-khac`).then((r) => { setDs(r.data); setCt(r.data.cong_ty[0]?.id || ''); setChon(new Set(r.data.hang_muc.map((h) => h.id))); })
      .catch((e) => setLoi(loiCua(e)));
  }, [ps, the.id]);
  const tat = !ps && ds && chon.size === ds.hang_muc.length;
  const doi = (id) => setChon((s) => { const x = new Set(s); if (x.has(id)) x.delete(id); else x.add(id); return x; });

  async function gui() {
    setDang(true); setLoi('');
    try {
      const r = await api.post(`/ban-ghi/${the.id}/sx-con`, { kieu, tieu_de: ten.trim() || null, ghi_chu: ghi.trim() || null,
        ...(!ps && { cong_ty_id: ct, dong_ids: tat ? [] : [...chon] }) });
      dong();
      if (!oLai) di(`/modules/san_xuat?record=${r.data.id}`);
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }

  const san = ps || (ds && ct && (chon.size > 0 || !ds.hang_muc.length));
  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={ps ? 'Tạo đơn phát sinh' : 'Đặt xưởng khác'} dong={dong} rong="max-w-xl"
        moTa={ps ? <>Thẻ Sản xuất mới ở xưởng này, giữ khách và ngày lắp của <b>{the.tieu_de}</b>, không tạo deal CRM. Thêm vật tư / hạng mục ở thẻ mới.</>
          : <>Tách một phần đơn <b>{the.tieu_de}</b> sang xưởng khác: xưởng đó nhận thẻ Sản xuất mới kèm hạng mục đã chọn (không giá), ngày lắp theo deal.</>}
        chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
          <button onClick={gui} disabled={!san || dang || !ten.trim()} data-huong-dan="tao-sx-con" className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : ps ? <FilePlus2 className="size-4" aria-hidden /> : <Factory className="size-4" aria-hidden />}
            {ps ? 'Tạo đơn phát sinh' : 'Đặt xưởng'}</button></>}>
        <div className="space-y-3">
          {!ps && !ds && !loi && <div className="h-32 animate-pulse rounded-xl bg-slate-100" />}
          {!ps && ds && (ds.cong_ty.length ? <>
            <label className="block"><span className="nhan-truong">Xưởng nhận <span className="text-rose-600">*</span></span>
              <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">{ds.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
            {ds.hang_muc.length > 0 && (
              <fieldset><legend className="nhan-truong flex w-full items-center justify-between">Hạng mục chuyển sang
                <button type="button" onClick={() => setChon(tat ? new Set() : new Set(ds.hang_muc.map((h) => h.id)))} className="text-xs font-semibold text-accent-700 hover:underline">
                  {tat ? 'Bỏ chọn hết' : 'Chọn tất cả'}</button></legend>
                <ul className="max-h-56 space-y-1 overflow-y-auto rounded-lg border border-slate-200 p-2">
                  {ds.hang_muc.map((h) => (
                    <li key={h.id}><label className="flex items-start gap-2 text-[13px]">
                      <input type="checkbox" checked={chon.has(h.id)} onChange={() => doi(h.id)} className="mt-0.5 size-4" />
                      <span className="min-w-0 flex-1">{h.nhom && <span className="text-xs text-slate-400">{h.nhom} · </span>}<span className="font-medium">{h.ten}</span>
                        {h.quy_cach && <span className="block text-xs text-slate-500">{h.quy_cach}</span>}</span>
                      <span className="so shrink-0 text-slate-600">{Number(h.so_luong).toLocaleString('vi-VN')} {h.don_vi}</span></label></li>))}
                </ul></fieldset>)}
          </> : <BaoLoi>Không có xưởng nào khác trong hệ sinh thái dùng module Sản xuất.</BaoLoi>)}
          <label className="block"><span className="nhan-truong">Tên thẻ mới <span className="text-rose-600">*</span></span>
            <input value={ten} onChange={(e) => setTen(e.target.value)} maxLength={300} className="o-nhap" /></label>
          <label className="block"><span className="nhan-truong">Ghi chú cho xưởng</span>
            <textarea rows={2} value={ghi} onChange={(e) => setGhi(e.target.value)} maxLength={1000} className="o-nhap !h-auto py-2"
              placeholder={ps ? 'vd. Thêm kệ gia vị, khách đổi màu cánh' : 'vd. Gỗ sồi, giao chung với tủ bếp'} /></label>
          <BaoLoi>{loi}</BaoLoi>
        </div>
      </HopThoai>
    </div>
  );
}
