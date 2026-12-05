/**
 * Đơn phát sinh / Đặt xưởng khác (274, theo QLCV1 ProductionDetail) — mở từ nút Thao tác của thẻ Sản xuất.
 *   phat_sinh: thẻ Sản xuất mới cùng xưởng, giữ khách, không tạo deal. 491: cũng là đơn làm lại — chọn hạng mục của thẻ gốc (mở từ thẻ
 *     Sản xuất), thêm dòng hạng mục mới (không giá, có màu / mã vật liệu), ngày lắp lần 2 + hạn xưởng xong riêng (trống = theo deal / tự tính).
 *   xuong_khac: thẻ Sản xuất ở xưởng khác, chép hạng mục đã tích (mặc định tất cả), khách ghi vào mô tả (không SĐT).
 * Tạo xong mở luôn thẻ mới. Quyền do hàm SQL quyết (sửa thẻ Sản xuất).
 */
import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Factory, FilePlus2, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { homNay, ngayVN } from '../../../lib/dinhDang';

export default function HopSxCon({ the, kieu, dong, oLai }) {   // oLai: mở từ deal (296) — tạo xong ở lại deal
  const ps = kieu === 'phat_sinh';
  const di = useNavigate();
  const [ds, setDs] = useState(null);   // xuong_khac: { cong_ty, hang_muc }
  const [ct, setCt] = useState('');
  const [chon, setChon] = useState(new Set());
  const [ten, setTen] = useState(ps ? `Phát sinh — ${the.tieu_de}` : the.tieu_de);
  const [ghi, setGhi] = useState('');
  const [moi, setMoi] = useState([]);   // 491: dòng hạng mục mới { ten, so_luong, don_vi, quy_cach, mau_vat_lieu }
  const [ngay, setNgay] = useState({ lap: '', han: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [phieu, setPhieu] = useState([]);   // 538: phiếu phát sinh đang mở của dự án (máy chủ tự tìm deal gốc từ thẻ đang mở)
  const [noi, setNoi] = useState('');
  useEffect(() => {
    if (ps) api.get(`/hanh-trinh/${the.id}/phat-sinh-dang-mo`).then((r) => setPhieu(r.data)).catch(() => setPhieu([]));
  }, [ps, oLai, the.id]);
  useEffect(() => {
    if (ps) {   // 491: hạng mục thẻ gốc để chọn (mở từ deal thì không có — chỉ thêm dòng mới)
      if (!oLai) api.get(`/ban-ghi/${the.id}/hang-muc`).then((r) => setDs({ hang_muc: r.data.filter((h) => h.id) })).catch(() => setDs({ hang_muc: [] }));
      return;
    }
    api.get(`/ban-ghi/${the.id}/xuong-khac`).then((r) => { setDs(r.data); setCt(r.data.cong_ty[0]?.id || ''); setChon(new Set(r.data.hang_muc.map((h) => h.id))); })
      .catch((e) => setLoi(loiCua(e)));
  }, [ps, oLai, the.id]);
  const tat = !ps && ds && chon.size === ds.hang_muc.length;
  const doi = (id) => setChon((s) => { const x = new Set(s); if (x.has(id)) x.delete(id); else x.add(id); return x; });

  async function gui() {
    setDang(true); setLoi('');
    try {
      const r = await api.post(`/ban-ghi/${the.id}/sx-con`, { kieu, tieu_de: ten.trim() || null, ghi_chu: ghi.trim() || null,
        ...(!ps && { cong_ty_id: ct, dong_ids: tat ? [] : [...chon] }),
        ...(ps && { dong_ids: [...chon], dong: moi.filter((l) => l.ten.trim()).map((l) => ({ ten: l.ten.trim(), so_luong: Number(l.so_luong) || 1,
          ...Object.fromEntries(['don_vi', 'quy_cach', 'mau_vat_lieu'].filter((k) => l[k]?.trim()).map((k) => [k, l[k].trim()])) })),
          ngay_lap: ngay.lap || null, han_chot: ngay.han || null }) });
      if (noi) {   // 538: nối với phiếu — lỗi nối không làm hỏng việc đã tạo đơn
        try { await api.post(`/hanh-trinh/${r.data.id}/noi-phat-sinh`, { phat_sinh_id: noi }); }
        catch (e2) { window.alert(`Đã tạo đơn, nhưng chưa nối được với phiếu phát sinh: ${loiCua(e2)}`); }
      }
      dong();
      if (!oLai) di(`/modules/san_xuat?record=${r.data.id}`);
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }

  const san = ps || (ds && ct && (chon.size > 0 || !ds.hang_muc.length));
  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={ps ? 'Tạo đơn phát sinh' : 'Đặt xưởng khác'} dong={dong} rong="max-w-xl"
        moTa={ps ? <>Thẻ Sản xuất mới ở xưởng này (cũng dùng cho đơn làm lại), giữ khách của <b>{the.tieu_de}</b>, không tạo deal CRM. Chọn / thêm hạng mục (không giá); ngày lắp lần 2 để trống thì theo deal.</>
          : <>Tách một phần đơn <b>{the.tieu_de}</b> sang xưởng khác: xưởng đó nhận thẻ Sản xuất mới kèm hạng mục đã chọn (không giá), ngày lắp theo deal.</>}
        chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
          <button onClick={gui} disabled={!san || dang || !ten.trim()} data-huong-dan="tao-sx-con" className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : ps ? <FilePlus2 className="size-4" aria-hidden /> : <Factory className="size-4" aria-hidden />}
            {ps ? 'Tạo đơn phát sinh' : 'Đặt xưởng'}</button></>}>
        <div className="space-y-3">
          {!ps && !ds && !loi && <div className="h-32 animate-pulse rounded-xl bg-slate-100" />}
          {ps && <>
            {ds?.hang_muc.length > 0 && <fieldset><legend className="nhan-truong">Hạng mục của thẻ gốc cần làm (không bắt buộc)</legend>
              <ul className="max-h-40 space-y-1 overflow-y-auto rounded-lg border border-slate-200 p-2">{ds.hang_muc.map((h) => (
                <li key={h.id}><label className="flex items-start gap-2 text-[13px]"><input type="checkbox" checked={chon.has(h.id)} onChange={() => doi(h.id)} className="mt-0.5 size-4" />
                  <span className="min-w-0 flex-1 font-medium">{h.ten}{h.quy_cach && <span className="block text-xs font-normal text-slate-500">{h.quy_cach}</span>}</span>
                  <span className="so shrink-0 text-slate-600">{Number(h.so_luong).toLocaleString('vi-VN')} {h.don_vi}</span></label></li>))}</ul></fieldset>}
            <fieldset data-huong-dan="hang-muc-don-con"><legend className="nhan-truong">Hạng mục mới (không giá)</legend>
              {moi.map((l, i) => (
                <div key={i} className="mb-1.5 grid grid-cols-[minmax(0,1fr)_4.5rem_4rem] gap-1.5">
                  {[['ten', 'Tên hạng mục', 255], ['so_luong', 'SL', 12], ['don_vi', 'ĐVT', 30], ['quy_cach', 'Quy cách / số đo', 200], ['mau_vat_lieu', 'Màu / mã vật liệu', 100]].map(([k, nhan, max]) => (
                    <input key={k} value={l[k] || ''} onChange={(e) => setMoi(moi.map((x, j) => (j === i ? { ...x, [k]: e.target.value } : x)))} maxLength={max} placeholder={nhan}
                      inputMode={k === 'so_luong' ? 'decimal' : undefined} aria-label={`${nhan} dòng ${i + 1}`}
                      className={'o-nhap !h-8 text-[12.5px]' + (k === 'quy_cach' ? ' col-span-2' : '')} />))}
                </div>))}
              <button type="button" onClick={() => setMoi([...moi, { ten: '', so_luong: '1' }])} className="text-xs font-semibold text-accent-700 hover:underline">+ Dòng hạng mục</button>
            </fieldset>
            <div className="grid grid-cols-2 gap-2">
              <label className="block"><span className="nhan-truong">Ngày lắp lần 2</span>
                <ONgay value={ngay.lap} onChange={(e) => setNgay({ ...ngay, lap: e.target.value || '' })} min={homNay()} className="o-nhap" aria-label="Ngày lắp lần 2" /></label>
              <label className="block"><span className="nhan-truong">Hạn xưởng xong</span>
                <ONgay value={ngay.han} onChange={(e) => setNgay({ ...ngay, han: e.target.value || '' })} min={homNay()} className="o-nhap" aria-label="Hạn xưởng xong" /></label>
            </div>
            {/* 520: đơn có ngày lắp riêng (nhập ở đây, hoặc thẻ gốc đã có ngày riêng) không dời theo deal */}
            <p className="text-xs text-slate-500">Hạn trống: lắp − 2 ngày (lùi ngày nghỉ). {ngay.lap || the.lap_rieng
              ? 'Đơn này có ngày lắp riêng: Sale đổi ngày lắp deal thì đơn này không dời theo. Muốn đổi thì bấm "Đổi ngày lắp lần 2" trên thẻ.'
              : 'Chưa nhập ngày lắp lần 2: đơn theo ngày lắp deal, Sale đổi thì đơn này dời theo.'}</p>
          </>}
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
          </> : <BaoLoi>Không có xưởng nào khác trong hệ sinh thái dùng mục Sản xuất.</BaoLoi>)}
          {ps && phieu.length > 0 && <label className="block"><span className="nhan-truong">Nối với phát sinh (không bắt buộc)</span>
            <select value={noi} onChange={(e) => setNoi(e.target.value)} className="o-nhap">
              <option value="">— Không nối —</option>
              {phieu.map((p) => <option key={p.id} value={p.id}>{p.loai} · {ngayVN(p.ngay)}{p.the ? ` · ${p.the.ten_module} #${p.the.so}` : ''}</option>)}</select></label>}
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
