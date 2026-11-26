/**
 * Hộp thoại thao tác thẻ (244, theo QLCV1 LeadDetail) mở từ nút "Thao tác" của ChiTietBanGhi:
 * HopThieuDeal (chưa đủ điều kiện sang Deal + cách sửa), HopChuyenCongTy (chuyển thẻ sang công ty khác), HopXoaThe (xoá kèm lý do, chặn SĐT).
 * Quyền do hàm SQL quyết; ở đây chỉ dẫn người dùng.
 */
import { useEffect, useState } from 'react';
import { Building2, Loader2, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';

// Esc chỉ đóng hộp, không đóng ngăn chi tiết thẻ phía sau
const ChanEsc = ({ dong, children }) => <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>{children}</div>;

const CACH_SUA = {
  khach: ['Chưa gắn khách', 'Gắn hoặc tạo khách ở mục Khách (cột Thông tin).', 'khach'],
  sdt: ['Khách chưa có SĐT', 'Bấm Sửa ở mục Khách để nhập số điện thoại.', 'khach'],
  dia_chi: ['Khách chưa có địa chỉ', 'Bấm Sửa ở mục Khách để nhập địa chỉ.', 'khach'],
  khu_vuc: ['Thẻ chưa có khu vực', 'Chọn khu vực trong hộp "Đổi phụ trách".', 'giao'],
  phu_trach: ['Thẻ chưa có người phụ trách', 'Giao người phụ trách trong hộp "Đổi phụ trách".', 'giao'],
};

/** thieu: mã điều kiện còn thiếu (kiem_dieu_kien_deal). moKhach: mở mục Khách; moGiao: mở hộp Đổi phụ trách. */
export function HopThieuDeal({ thieu, dong, moKhach, moGiao }) {
  return (
    <ChanEsc dong={dong}>
      <HopThoai tieuDe="Chưa đủ điều kiện sang Deal" dong={dong}
        moTa="Cài đặt CRM bắt thẻ đủ các điều kiện dưới đây trước khi thành Deal. Bổ sung xong rồi bấm lại."
        chan={<button type="button" autoFocus onClick={dong} className="nut nut-phu">Đóng</button>}>
        <ul className="space-y-2">
          {thieu.map((k) => {
            const [ten, cach, mo] = CACH_SUA[k] || [k, '', null];
            return (
              <li key={k} className="flex flex-wrap items-center gap-x-3 gap-y-1 rounded-lg border border-amber-200 bg-amber-50 px-3 py-2 text-[13px]">
                <span className="min-w-0 flex-1"><b className="text-amber-800">{ten}</b><span className="block text-slate-600">{cach}</span></span>
                <button type="button" onClick={() => { dong(); (mo === 'giao' ? moGiao : moKhach)(); }} className="nut nut-phu !h-9 text-[13px]">
                  {mo === 'giao' ? 'Đổi phụ trách' : 'Mở mục Khách'}</button>
              </li>
            );
          })}
        </ul>
      </HopThoai>
    </ChanEsc>
  );
}

/** Chuyển thẻ sang công ty khác: chỉ công ty đã dùng module mà mình có quyền sửa thẻ ở đó (cong_ty_nhan_the). */
export function HopChuyenCongTy({ id, dong, xong }) {
  const [ctDs, setCtDs] = useState(null);
  const [f, setF] = useState({ cong_ty_id: '', khu_vuc_id: '', phu_trach_id: '', ly_do: '' });
  const [kvDs, setKvDs] = useState([]);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get(`/ban-ghi/${id}/cong-ty-nhan`).then((r) => setCtDs(r.data)).catch((e) => { setCtDs([]); setLoi(loiCua(e)); }); }, [id]);
  useEffect(() => {
    setKvDs([]); setNguoiDs([]);
    if (!f.cong_ty_id) return;
    const p = { params: { cong_ty_id: f.cong_ty_id } };
    api.get('/ban-ghi/khu-vuc', p).then((r) => setKvDs(r.data)).catch(() => {});
    api.get('/ban-ghi/nguoi', p).then((r) => setNguoiDs(r.data)).catch(() => {});
  }, [f.cong_ty_id]);
  const dat = (k, v) => setF((x) => ({ ...x, [k]: v }));
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try {
      const r = await api.post(`/ban-ghi/${id}/chuyen-cong-ty-the`, { cong_ty_id: f.cong_ty_id, khu_vuc_id: f.khu_vuc_id || null,
        phu_trach_id: f.phu_trach_id || null, ly_do: f.ly_do.trim() });
      xong({ ...r.data, cong_ty: ctDs.find((c) => c.id === f.cong_ty_id)?.ten });
    } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <ChanEsc dong={dong}>
      <HopThoai tieuDe="Chuyển thẻ sang công ty khác" dong={dong}
        moTa="Thẻ sang pipeline của công ty nhận, ở giai đoạn tương ứng. Việc, tệp, bình luận, hội thoại đi theo thẻ."
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="submit" form="hop-chuyen-ct" disabled={dang || !f.cong_ty_id || f.ly_do.trim().length < 3} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Building2 className="size-4" aria-hidden />}Chuyển công ty</button></>}>
        {ctDs === null ? <div className="h-32 animate-pulse rounded-lg bg-slate-100" /> : (
          <form id="hop-chuyen-ct" onSubmit={gui} className="space-y-3">
            <BaoLoi>{loi}</BaoLoi>
            {!ctDs.length ? <p className="py-6 text-center text-[13px] text-slate-500">
              Không có công ty nào nhận được thẻ này. Cần công ty đã dùng module và bạn có quyền sửa thẻ ở công ty đó.</p> : <>
              <label className="block"><span className="nhan-truong">Công ty nhận *</span>
                <select value={f.cong_ty_id} onChange={(e) => setF((x) => ({ ...x, cong_ty_id: e.target.value, khu_vuc_id: '', phu_trach_id: '' }))} autoFocus className="o-nhap">
                  <option value="">— Chọn công ty —</option>{ctDs.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
              <div className="grid gap-3 sm:grid-cols-2">
                <label className="block"><span className="nhan-truong">Khu vực</span>
                  <select value={f.khu_vuc_id} onChange={(e) => dat('khu_vuc_id', e.target.value)} disabled={!f.cong_ty_id} className="o-nhap">
                    <option value="">Theo người phụ trách</option>{kvDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
                <label className="block"><span className="nhan-truong">Người phụ trách</span>
                  <select value={f.phu_trach_id} onChange={(e) => dat('phu_trach_id', e.target.value)} disabled={!f.cong_ty_id} className="o-nhap">
                    <option value="">— Chưa giao (báo quản lý công ty nhận) —</option>{nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
              </div>
              <label className="block"><span className="nhan-truong">Lý do *</span>
                <textarea value={f.ly_do} onChange={(e) => dat('ly_do', e.target.value)} rows={2} maxLength={500} className="o-nhap !h-auto py-2" /></label>
              <p className="text-xs text-slate-500">Khách: công ty nhận đã có khách cùng SĐT thì gắn khách đó, chưa có thì chép tên / SĐT / email / địa chỉ (không chép ghi chú).
                Khách cũ ở lại công ty cũ. Thẻ đã có báo giá / đơn / hoá đơn không chuyển được.</p>
            </>}
          </form>)}
      </HopThoai>
    </ChanEsc>
  );
}

/** Xoá thẻ (không xoá cứng): bắt lý do, tuỳ chọn chặn SĐT của khách để không nhận lead nữa. sdt: SĐT khách của thẻ (nếu có). */
export function HopXoaThe({ id, sdt, dong, xong }) {
  const [lyDo, setLyDo] = useState('');
  const [chan, setChan] = useState(false);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try { await api.post(`/ban-ghi/${id}/xoa`, { ly_do: lyDo.trim(), chan_sdt: chan }); xong(); } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <ChanEsc dong={dong}>
      <HopThoai tieuDe="Xoá thẻ" dong={dong}
        moTa="Thẻ bị ẩn khỏi Kanban, danh sách, tìm kiếm và báo cáo; dữ liệu vẫn giữ. Quản trị hệ sinh thái mở lại bằng link và khôi phục được."
        chan={<><button type="button" autoFocus onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="submit" form="hop-xoa-the" disabled={dang || lyDo.trim().length < 3} className="nut nut-huy">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Trash2 className="size-4" aria-hidden />}Xoá thẻ</button></>}>
        <form id="hop-xoa-the" onSubmit={gui} className="space-y-3">
          <BaoLoi>{loi}</BaoLoi>
          <label className="block"><span className="nhan-truong">Lý do xoá *</span>
            <textarea value={lyDo} onChange={(e) => setLyDo(e.target.value)} rows={3} maxLength={500} className="o-nhap !h-auto py-2" /></label>
          <label className="flex items-start gap-2 text-[13px]">
            <input type="checkbox" checked={chan} onChange={(e) => setChan(e.target.checked)} disabled={!sdt} className="mt-0.5 size-4" />
            <span>{sdt ? <>Chặn SĐT <b className="so">{sdt}</b> — không nhận lead tự động từ số này nữa</> : 'Chặn SĐT (khách của thẻ chưa có SĐT)'}
              <span className="block text-xs text-slate-500">Bỏ chặn ở Cài đặt CRM › Số chặn.</span></span></label>
        </form>
      </HopThoai>
    </ChanEsc>
  );
}
