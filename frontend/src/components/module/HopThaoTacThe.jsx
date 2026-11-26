/**
 * Hộp thoại thao tác thẻ (244, theo QLCV1 LeadDetail) mở từ nút "Thao tác" của ChiTietBanGhi:
 * HopSangDeal (chuyển Lead sang Deal: yêu cầu, tên Deal, khu vực, phụ trách), HopChuyenCongTy (chuyển thẻ sang công ty khác), HopXoaThe (xoá kèm lý do, chặn SĐT).
 * Quyền do hàm SQL quyết; ở đây chỉ dẫn người dùng.
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { ArrowRight, Building2, CheckCircle2, CircleAlert, Loader2, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';

// Esc chỉ đóng hộp, không đóng ngăn chi tiết thẻ phía sau
const ChanEsc = ({ dong, children }) => <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>{children}</div>;

// tên khách lấy từ hồ sơ khách, không có thì từ tiêu đề thẻ bỏ đuôi " — SĐT" (lead tạo nhanh)
const tenTuTieuDe = (t) => (t || '').split(/\s+[—-]\s+/)[0].trim();

/** Chuyển Lead sang Deal (QLCV1 ConvertToDeadModal): kiểm yêu cầu, sửa SĐT / địa chỉ khách, tên Deal theo mẫu
 *  "Tên khách - Địa chỉ - SĐT" (sửa tay được), khu vực, người phụ trách sau khi chuyển. Lưu các ô đã đổi rồi mới chuyển giai đoạn.
 *  batBuoc: điều kiện Cài đặt CRM bắt (module.dieu_kien_deal) — thiếu thì khoá nút; các mục khác chỉ nhắc. */
export function HopSangDeal({ the, khach, dich, tenDich, khuVucDs = [], nguoiDs = [], batBuoc = [], dong, xong }) {
  const [sdt, setSdt] = useState(khach?.sdt || '');
  const [diaChi, setDiaChi] = useState(khach?.dia_chi || '');
  const [khuVuc, setKhuVuc] = useState(the.khu_vuc_id || '');
  const [phuTrach, setPhuTrach] = useState(the.phu_trach_id || '');
  const tenKhach = khach?.ten || tenTuTieuDe(the.tieu_de);
  const goiY = [tenKhach, diaChi.trim(), sdt.trim()].filter(Boolean).join(' - ');
  const [tieu, setTieu] = useState(null);   // null = theo mẫu
  const tieuDe = tieu ?? goiY;
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const dk = [
    ['khach', 'Khách hàng', khach ? tenKhach : null],
    ['sdt', 'Số điện thoại', sdt.trim() || null],
    ['dia_chi', 'Địa chỉ', diaChi.trim() || null],
    khuVucDs.length > 0 && ['khu_vuc', 'Khu vực', khuVucDs.find((k) => k.id === khuVuc)?.ten || null],
    ['phu_trach', 'Người phụ trách', nguoiDs.find((n) => n.id === phuTrach)?.ho_ten || (phuTrach && phuTrach === the.phu_trach_id ? the.phu_trach : null)],
  ].filter(Boolean);
  const thieu = dk.filter(([k, , v]) => !v && batBuoc.includes(k)).map(([, t]) => t);
  const chuyen = async () => {
    setDang(true); setLoi('');
    try {
      const doiKhach = {};
      if (khach && sdt.trim() !== (khach.sdt || '')) doiKhach.sdt = sdt.trim() || null;
      if (khach && diaChi.trim() !== (khach.dia_chi || '')) doiKhach.dia_chi = diaChi.trim() || null;
      if (Object.keys(doiKhach).length) await api.patch(`/ban-ghi/${the.id}/khach`, doiKhach);
      const doiThe = {};
      if (tieuDe.trim() && tieuDe.trim() !== the.tieu_de) doiThe.tieu_de = tieuDe.trim();
      if ((khuVuc || null) !== (the.khu_vuc_id || null)) doiThe.khu_vuc_id = khuVuc || null;
      if ((phuTrach || null) !== (the.phu_trach_id || null)) doiThe.phu_trach_id = phuTrach || null;
      if (Object.keys(doiThe).length) await api.patch(`/ban-ghi/${the.id}`, doiThe);
      await xong();
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  };
  return (
    <ChanEsc dong={dong}>
      <HopThoai tieuDe={`Chuyển Lead sang ${tenDich}`} dong={dong} rong="max-w-xl"
        moTa={`Thẻ sang giai đoạn "${dich.ten}". Kiểm và bổ sung thông tin trước khi chuyển; ô nào đổi sẽ được lưu vào thẻ / hồ sơ khách.`}
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={chuyen} disabled={dang || thieu.length > 0 || !tieuDe.trim()} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <ArrowRight className="size-4" aria-hidden />}Chuyển sang {tenDich}</button></>}>
        <div className="space-y-4">
          <BaoLoi>{loi}</BaoLoi>
          <ul className="grid gap-1.5 rounded-xl bg-slate-50 p-3 text-[13px] sm:grid-cols-2" aria-label="Yêu cầu trước khi chuyển">
            {dk.map(([k, t, v]) => (
              <li key={k} className={clsx('flex items-center gap-2', v ? 'text-emerald-700' : batBuoc.includes(k) ? 'text-rose-600' : 'text-slate-500')}>
                {v ? <CheckCircle2 className="size-4 shrink-0" aria-hidden /> : <CircleAlert className="size-4 shrink-0" aria-hidden />}
                <span className="min-w-0 truncate"><b className="font-semibold">{t}:</b> {v || (batBuoc.includes(k) ? 'Chưa có (bắt buộc)' : 'Chưa có')}</span>
              </li>))}
          </ul>
          {!khach && <p className="text-[13px] text-slate-600">Thẻ chưa gắn khách — gắn hoặc tạo khách ở mục Khách hàng (cột Thông tin) để lưu SĐT, địa chỉ.</p>}
          {khach && (
            <div className="grid gap-3 sm:grid-cols-2">
              <label className="block"><span className="nhan-truong">Số điện thoại</span>
                <input value={sdt} onChange={(e) => setSdt(e.target.value)} inputMode="tel" maxLength={20} placeholder="09xxxxxxxx" className="o-nhap so" /></label>
              <label className="block sm:col-span-2"><span className="nhan-truong">Địa chỉ khách hàng</span>
                <input value={diaChi} onChange={(e) => setDiaChi(e.target.value)} maxLength={300} placeholder="Số nhà, đường, phường, quận…" className="o-nhap" /></label>
            </div>)}
          <label className="block">
            <span className="nhan-truong flex items-center justify-between gap-2">Tên Deal
              {tieu !== null && <button type="button" onClick={() => setTieu(null)} className="text-xs font-semibold text-accent-700 hover:underline">Dựng lại theo mẫu</button>}</span>
            <input value={tieuDe} onChange={(e) => setTieu(e.target.value)} maxLength={300} className="o-nhap" />
            <span className="mt-1 block text-xs text-slate-500">Mẫu: Tên khách - Địa chỉ - Số điện thoại</span>
          </label>
          <div className="grid gap-3 sm:grid-cols-2">
            {khuVucDs.length > 0 && <label className="block"><span className="nhan-truong">Khu vực</span>
              <select value={khuVuc} onChange={(e) => setKhuVuc(e.target.value)} className="o-nhap">
                <option value="">— Chưa gán —</option>
                {khuVucDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>}
            <label className={clsx('block', !khuVucDs.length && 'sm:col-span-2')}><span className="nhan-truong">Người phụ trách sau khi chuyển</span>
              <select value={phuTrach} onChange={(e) => setPhuTrach(e.target.value)} className="o-nhap">
                <option value="">— Chưa giao —</option>
                {the.phu_trach_id && !nguoiDs.some((n) => n.id === the.phu_trach_id) && <option value={the.phu_trach_id}>{the.phu_trach}</option>}
                {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>
              {the.phu_trach && <span className="mt-1 block text-xs text-slate-500">Đang phụ trách: {the.phu_trach}</span>}</label>
          </div>
        </div>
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
