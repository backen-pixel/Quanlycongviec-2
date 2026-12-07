/** Khối "Phân công phát sinh" (245) — đầu tab Phát sinh của thẻ, như QLCV1 (LeadMemberAssignmentsPanel).
 *  Mỗi phân công LÀ một việc của thẻ có ps_nguon (cùng API /ban-ghi/:id/viec với khối Việc): người làm = chịu trách nhiệm chính,
 *  người cùng làm = người thực hiện, giám sát, hạn giờ, tệp theo việc, Việc của tôi, thông báo, nhắc hạn dùng lại của việc.
 *  Trạng thái: xong → Xong; bat_dau_luc → Đang làm; còn lại Chờ. Tạo / sửa / xoá theo quyền sửa thẻ; đổi trạng thái thêm người làm / cùng làm
 *  (luu_viec_ban_ghi 245 cho họ gửi riêng bat_dau / xong). Xong đi luồng xong việc sẵn có: thiếu minh chứng / form thì máy chủ báo lỗi. */
import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { Check, Circle, Clock, Flag, Loader2, Paperclip, Pencil, Plus, Trash2, Wrench, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { chuCaiDau, homNay, ngayVN } from '../../../lib/dinhDang';
import { ymd } from '../../../lib/lich';
import { danhMucCua, useCay } from '../../../lib/useCay';
import ONgay from '../../ONgay';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../../HuyHieu';
import { TIEU_DE_KHOI } from '../Khoi';
import { TepViec } from './KhoiViec';

const KHOI = [['crm', 'CRM'], ['san_xuat', 'Xưởng'], ['lap_dat', 'Lắp đặt']];
const TEN_KHOI = Object.fromEntries(KHOI);
// mỗi khối một màu, luôn kèm tên khối (không để màu tự nói)
const MAU_KHOI = { crm: 'border-blue-200 bg-accent-50 text-accent-700', san_xuat: 'border-amber-200 bg-amber-50 text-amber-800', lap_dat: 'border-teal-200 bg-teal-50 text-teal-800' };
const TRANG = { cho: ['Chờ', 'xam', Circle], dang: ['Đang làm', 'lam', Clock], xong: ['Xong', 'xanh', Check] };
const trangThai = (v) => (v.xong ? 'xong' : v.bat_dau_luc ? 'dang' : 'cho');
// bấm xoay Chờ → Đang làm → Xong → Chờ
const KE = { cho: 'dang', dang: 'xong', xong: 'cho' };
const GUI = { cho: { bat_dau: true }, dang: { xong: true }, xong: { xong: false, bat_dau: false } };
const UU_TIEN = [['thap', 'Thấp'], ['thuong', 'Thường'], ['cao', 'Cao']];
const gioNay = () => { const d = new Date(); return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`; };
const quaHan = (v) => !v.xong && !!v.han && (v.han < homNay() || (v.han === homNay() && !!v.han_gio && v.han_gio < gioNay()));
const sauNgay = (n) => { const d = new Date(); d.setDate(d.getDate() + n); return ymd(d); };

function NhanKhoi({ k }) {
  return <span className={clsx('inline-flex items-center whitespace-nowrap rounded-md border px-2 py-0.5 text-[11px] font-semibold', MAU_KHOI[k])}>{TEN_KHOI[k]}</span>;
}

function NutTrang({ v, duoc, dang, bam }) {
  const k = trangThai(v);
  const [ten, mau, Icon] = TRANG[k];
  const tiep = TRANG[KE[k]][0];
  return (
    <button type="button" onClick={bam} disabled={!duoc || dang} className="flex h-9 shrink-0 items-center rounded-lg enabled:hover:opacity-80 disabled:cursor-default"
      title={duoc ? `Bấm để chuyển sang "${tiep}"` : 'Chỉ người làm, người thực hiện hoặc người sửa được thẻ đổi trạng thái'}
      aria-label={`Trạng thái ${ten}${duoc ? `, bấm để chuyển sang ${tiep}` : ''}: ${v.tieu_de}`}>
      <Nhan mau={mau}>{dang ? <Loader2 className="size-3 animate-spin" aria-hidden /> : <Icon className="size-3" aria-hidden />}{ten}</Nhan>
    </button>
  );
}

function Nguoi({ v }) {
  const ds = [v.nguoi_lam_id && [v.nguoi_lam_id, v.nguoi_lam, 'chính'], ...v.nguoi_cung.map((n) => [n.id, n.ho_ten, 'thực hiện']),
    v.giam_sat_id && [v.giam_sat_id, v.giam_sat, 'giám sát']].filter(Boolean);
  if (!ds.length) return <p className="mt-1.5 text-xs text-slate-500">Chưa giao người</p>;
  return (
    <ul className="mt-1.5 flex flex-wrap gap-x-3 gap-y-1" aria-label="Người được phân công">
      {ds.map(([id, ten, vai]) => (
        <li key={`${vai}-${id}`} className="flex min-w-0 items-center gap-1.5 text-xs text-slate-700">
          <ChuCai chu={chuCaiDau(ten || '?')} co="ti" /><span className="max-w-[160px] truncate">{ten || 'Người khác'}</span>
          <span className="text-slate-500">· {vai}</span></li>))}
    </ul>
  );
}

/** Hộp tạo / sửa phân công. Sửa: có tệp theo việc (tải / dán ảnh). macDinh: ô điền sẵn khi tạo (lệnh /task ở bình luận, 246). */
export function HopPhanCong({ the, module, nguoiDs, v, vuaTao, dong, daLuu, taiLai, macDinh }) {
  const [f, setF] = useState(() => (v ? {
    tieu_de: v.tieu_de, mo_ta: v.mo_ta || '', ps_nguon: v.ps_nguon, ps_khoi: v.ps_khoi, ps_khoi_loi: v.ps_khoi_loi || '', ps_loai_id: v.ps_loai_id || '',
    phong_ban_id: v.phong_ban_id || '', uu_tien: v.uu_tien || 'thuong', han: v.han || '', han_gio: v.han_gio || '',
    nguoi_lam_id: v.nguoi_lam_id || '', nguoi_cung: v.nguoi_cung.map((n) => n.id), giam_sat_id: v.giam_sat_id || '',
  } : { tieu_de: '', mo_ta: '', ps_nguon: 'khach', ps_khoi: '', ps_khoi_loi: '', ps_loai_id: '', phong_ban_id: '', uu_tien: 'thuong', han: '', han_gio: '',
    nguoi_lam_id: '', nguoi_cung: [], giam_sat_id: '', ...macDinh }));
  const [loai, setLoai] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const nhanDan = useRef(null);
  const { cay } = useCay();
  useEffect(() => {
    api.get('/cai-dat-module/phat-sinh-loai', { params: { module_id: module.id } }).then((r) => {
      setLoai(r.data);
      // loại điền sẵn từ /task: hạn theo loại như khi chọn tay
      const l = !v && macDinh?.ps_loai_id && r.data.find((x) => x.id === macDinh.ps_loai_id);
      if (l?.han_ngay != null) setF((c) => (c.han ? c : { ...c, han: sauNgay(l.han_ngay) }));
    }).catch(() => setLoai([]));
  }, [module.id]); // eslint-disable-line react-hooks/exhaustive-deps
  // 539: người trong chuỗi dự án (deal + thẻ nối) cùng công ty, kèm khối họ có mặt và bộ phận. Lỗi tải: về danh sách cả công ty như trước.
  const [tv, setTv] = useState([]);
  const [tvLoi, setTvLoi] = useState(false);
  const [themDa, setThemDa] = useState('');   // id người đang được thêm vào dự án
  const [tbTv, setTbTv] = useState('');
  const [xacNhan, setXacNhan] = useState('');   // id người chờ xác nhận thêm vào dự án (thêm = cho họ xem thẻ)
  const taiTv = () => api.get(`/hanh-trinh/${the.id}/thanh-vien-du-an`).then((r) => { setTv(r.data || []); setTvLoi(false); }).catch(() => setTvLoi(true));
  useEffect(() => { taiTv(); }, [the.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const doi = (x) => setF((c) => ({ ...c, ...x }));
  // loại ngừng dùng / phòng ban ngừng hoạt động: chỉ giữ khi đang được chọn
  const dsLoai = loai.filter((l) => l.dang_dung || l.id === v?.ps_loai_id);
  // bộ phận theo khối phân công: bộ phận của thành viên dự án ở khối đó; khối chưa có ai thì mọi bộ phận công ty
  const pbCua = (k) => new Set(tv.filter((n) => n.khoi?.includes(k)).map((n) => n.phong_ban_id).filter(Boolean));
  const pbKhoi = pbCua(f.ps_khoi);
  const dsPb = danhMucCua(cay, the.cong_ty_id).phongBan.filter((p) => !pbKhoi.size || pbKhoi.has(p.id));
  const chonKhoi = (k) => { const pb = pbCua(k); doi({ ps_khoi: k, ...((!k || (pb.size && !pb.has(f.phong_ban_id))) && { phong_ban_id: '' }) }); };
  const chonLoai = (id) => { const l = loai.find((x) => x.id === id); doi({ ps_loai_id: id, ...(l?.han_ngay != null && { han: sauNgay(l.han_ngay) }) }); };
  const ten = Object.fromEntries([...(v ? [[v.nguoi_lam_id, v.nguoi_lam], [v.giam_sat_id, v.giam_sat], ...v.nguoi_cung.map((n) => [n.id, n.ho_ten])] : []),
    ...tv.map((n) => [n.id, n.ho_ten]), ...nguoiDs.map((n) => [n.id, n.ho_ten])]);
  // chỉ giao cho thành viên dự án (lọc theo bộ phận đã chọn, người ở khối phân công lên đầu); người ngoài phải "Thêm vào dự án" trước
  const hopPb = (n) => !f.phong_ban_id || n.phong_ban_id === f.phong_ban_id;
  const dsChon = (tvLoi ? nguoiDs : [...tv].sort((a, b) => !a.khoi?.includes(f.ps_khoi) - !b.khoi?.includes(f.ps_khoi))).filter(hopPb);
  // không lọc theo bộ phận đã chọn: lỗi của Sale có thể cần kế toán / xưởng (vòng 7 S3)
  const ngoai = tvLoi ? [] : nguoiDs.filter((n) => !tv.some((x) => x.id === n.id));
  const mot = (n) => <option key={n.id} value={n.id}>{n.ho_ten}{n.phong_ban ? ` · ${n.phong_ban}` : ''}</option>;
  const chonNguoi = (k, nhan, batBuoc) => (
    <label className="block"><span className="nhan-truong">{nhan}{batBuoc && ' *'}</span>
      <select value={f[k]} onChange={(e) => doi({ [k]: e.target.value })} required={batBuoc} className="o-nhap">
        <option value="">{dsChon.length ? '— Chưa giao —' : '— Chưa có thành viên phù hợp —'}</option>
        {f[k] && !dsChon.some((n) => n.id === f[k]) && <option value={f[k]}>{ten[f[k]] || 'Người khác'}</option>}
        {dsChon.map(mot)}</select></label>
  );
  // thêm người ngoài vào dự án = thêm họ làm người tham gia thẻ đang mở (cùng API "Thêm thành viên" của thẻ, 249)
  async function themVaoDuAn(id) {
    if (!id) return;
    setThemDa(id); setLoi(''); setTbTv('');
    try {
      await api.put(`/ban-ghi/${the.id}/thanh-vien`, { them: [{ nhan_vien_id: id, vai: 'tham_gia' }] });
      await taiTv(); setTbTv(`Đã thêm ${ten[id] || 'người này'} vào dự án (tham gia thẻ này). Giờ chọn được họ ở các ô người.`);
    } catch (e) { setLoi(loiCua(e)); } finally { setThemDa(''); }
  }

  async function luu(e) {
    e.preventDefault(); setLoi('');
    if (!f.ps_khoi) { setLoi('Chọn khối phân công.'); return; }
    if (f.ps_nguon === 'loi_nv' && !f.ps_khoi_loi) { setLoi('Chọn khối gây lỗi.'); return; }
    if (!f.nguoi_lam_id) { setLoi('Chọn người chịu trách nhiệm chính.'); return; }
    const body = { tieu_de: f.tieu_de.trim(), mo_ta: f.mo_ta.trim() || null, ps_nguon: f.ps_nguon, ps_khoi: f.ps_khoi,
      ps_khoi_loi: f.ps_nguon === 'loi_nv' ? f.ps_khoi_loi : null, ps_loai_id: f.ps_loai_id || null, phong_ban_id: f.phong_ban_id || null,
      uu_tien: f.uu_tien, han: f.han || null, han_gio: f.han && f.han_gio ? f.han_gio : null, nguoi_lam_id: f.nguoi_lam_id,
      nguoi_cung: f.nguoi_cung.filter((x) => x !== f.nguoi_lam_id), giam_sat_id: f.giam_sat_id || null };
    setDang(true);
    try {
      if (v) { await api.patch(`/ban-ghi/${the.id}/viec/${v.id}`, body); await daLuu(v.id, false); }
      else { const r = await api.post(`/ban-ghi/${the.id}/viec`, body); await daLuu(r.data.id, true); }
    } catch (e2) { setLoi(loiCua(e2)); } finally { setDang(false); }
  }

  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={v ? 'Sửa phân công phát sinh' : 'Thêm phân công phát sinh'} rong="max-w-2xl" dong={dong}
        moTa="Phân công là một việc của thẻ: người được giao thấy ở Giao việc (Của tôi), được nhắc hạn."
        chan={<>
          <button type="button" onClick={dong} className="nut nut-phu">{vuaTao ? 'Đóng' : 'Huỷ'}</button>
          <button type="submit" form="hop-phan-cong" disabled={dang} className="nut nut-chinh">
            {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}{v ? 'Lưu phân công' : 'Tạo phân công'}</button></>}>
        {vuaTao && <p role="status" className="mb-4 rounded-lg bg-accent-50 px-3 py-2 text-[13px] text-accent-700">Đã tạo phân công. Tải ảnh / tệp ở cuối hộp nếu cần.</p>}
        <form id="hop-phan-cong" onSubmit={luu} className="grid gap-3 sm:grid-cols-2">
          <label className="block sm:col-span-2"><span className="nhan-truong">Tiêu đề *</span>
            <input value={f.tieu_de} onChange={(e) => doi({ tieu_de: e.target.value })} required maxLength={300} className="o-nhap" /></label>
          <label className="block sm:col-span-2"><span className="nhan-truong">Mô tả</span>
            <textarea value={f.mo_ta} onChange={(e) => doi({ mo_ta: e.target.value })} maxLength={2000} rows={2} className="o-nhap !h-auto py-2" /></label>
          <fieldset className="sm:col-span-2">
            <legend className="nhan-truong">Nguồn *</legend>
            <div className="inline-flex max-w-full flex-wrap rounded-xl bg-slate-100 p-1" role="group" aria-label="Nguồn phát sinh">
              {[['khach', 'Phát sinh từ khách'], ['loi_nv', 'Lỗi từ nhân viên']].map(([k, t]) => (
                <button key={k} type="button" onClick={() => doi({ ps_nguon: k })} aria-pressed={f.ps_nguon === k}
                  className={clsx('h-9 rounded-lg px-3 text-[13px] font-semibold transition', f.ps_nguon === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
            </div>
          </fieldset>
          {f.ps_nguon === 'loi_nv' && (
            <label className="block"><span className="nhan-truong">Khối gây lỗi *</span>
              <select value={f.ps_khoi_loi} onChange={(e) => doi({ ps_khoi_loi: e.target.value })} required className="o-nhap">
                <option value="">— Chọn khối —</option>
                {KHOI.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>)}
          <label className="block"><span className="nhan-truong">Khối phân công *</span>
            <select value={f.ps_khoi} onChange={(e) => chonKhoi(e.target.value)} required className="o-nhap">
              <option value="">— Chọn khối —</option>
              {KHOI.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
          {/* 404: việc phân công nằm trên deal — người làm chỉ chọn được trong công ty của deal; xưởng / đội lắp công ty khác không thấy */}
          {module.ma === 'crm' && ['san_xuat', 'lap_dat'].includes(f.ps_khoi) && (
            <p role="note" className="rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-800">
              Việc này nằm trên deal: người làm chọn trong công ty của deal. Nếu {f.ps_khoi === 'san_xuat' ? 'xưởng' : 'đội lắp'} ở công ty khác, họ sẽ không thấy việc này —
              {f.ps_khoi === 'san_xuat' ? ' dùng "Đơn phát sinh" của deal để xưởng nhận lệnh,' : ''} hoặc bấm Nhắc ở trang Dự án (tab Tổng quan → Hành trình theo giai đoạn).</p>)}
          <label className="block"><span className="nhan-truong">Loại phát sinh</span>
            <select value={f.ps_loai_id} onChange={(e) => chonLoai(e.target.value)} className="o-nhap">
              <option value="">{dsLoai.length ? '— Không chọn —' : 'Chưa có loại — thêm ở Cài đặt → Phát sinh'}</option>
              {dsLoai.map((l) => <option key={l.id} value={l.id}>{l.ten}{l.han_ngay != null ? ` (hạn ${l.han_ngay} ngày)` : ''}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Bộ phận</span>
            <select value={f.phong_ban_id} onChange={(e) => doi({ phong_ban_id: e.target.value })} disabled={!f.ps_khoi} className="o-nhap"
              title={f.ps_khoi ? undefined : 'Chọn khối phân công trước'}>
              <option value="">{f.ps_khoi ? '— Không chọn —' : '— Chọn khối phân công trước —'}</option>
              {f.phong_ban_id && !dsPb.some((p) => p.id === f.phong_ban_id) && <option value={f.phong_ban_id}>{v?.phong_ban || 'Bộ phận khác'}</option>}
              {dsPb.map((p) => <option key={p.id} value={p.id}>{p.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Ưu tiên</span>
            <select value={f.uu_tien} onChange={(e) => doi({ uu_tien: e.target.value })} className="o-nhap">
              {UU_TIEN.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
          <div className="block">
            <span className="nhan-truong">Hạn (ngày, giờ)</span>
            <div className="flex gap-2">
              <span className="min-w-0 flex-1"><ONgay value={f.han} onChange={(e) => doi({ han: e.target.value })} className="o-nhap" aria-label="Ngày hạn" /></span>
              <input type="time" value={f.han_gio} onChange={(e) => doi({ han_gio: e.target.value })} disabled={!f.han} className="o-nhap so !w-28"
                aria-label="Giờ hạn (không bắt buộc)" title={f.han ? 'Bỏ trống = cả ngày' : 'Đặt ngày hạn trước'} />
            </div>
          </div>
          {chonNguoi('nguoi_lam_id', 'Người chịu trách nhiệm chính', true)}
          {chonNguoi('giam_sat_id', 'Người giám sát', false)}
          <div className="sm:col-span-2">
            <span className="nhan-truong">Người thực hiện</span>
            <div className="flex flex-wrap items-center gap-1.5">
              {f.nguoi_cung.map((id) => (
                <span key={id} className="flex h-8 items-center gap-1 rounded-full border border-slate-200 bg-white pl-3 pr-1 text-[13px]">{ten[id] || 'Người khác'}
                  <button type="button" onClick={() => doi({ nguoi_cung: f.nguoi_cung.filter((x) => x !== id) })} className="rounded-full p-1 text-slate-500 hover:text-rose-600"
                    aria-label={`Bỏ ${ten[id] || 'người này'} khỏi người thực hiện`} title="Bỏ"><X className="size-3.5" aria-hidden /></button></span>))}
              {f.nguoi_cung.length < 20 && (
                <select value="" onChange={(e) => e.target.value && doi({ nguoi_cung: [...f.nguoi_cung, e.target.value] })} aria-label="Thêm người thực hiện" className="o-nhap !h-8 !w-auto text-[13px]">
                  <option value="">+ Thêm người…</option>
                  {dsChon.filter((n) => n.id !== f.nguoi_lam_id && !f.nguoi_cung.includes(n.id)).map(mot)}</select>)}
            </div>
          </div>
          {ngoai.length > 0 && (
            <div className="rounded-lg border border-dashed border-slate-300 p-3 sm:col-span-2">
              <label className="block"><span className="nhan-truong">Người chưa ở trong dự án? Thêm vào dự án trước</span>
                <span className="flex items-center gap-2">
                  <select value={xacNhan} onChange={(e) => setXacNhan(e.target.value)} disabled={!!themDa} className="o-nhap !h-9 text-[13px]">
                    <option value="">{themDa ? 'Đang thêm…' : '+ Thêm người vào dự án…'}</option>
                    {ngoai.map(mot)}</select>
                  {themDa && <Loader2 className="size-4 shrink-0 animate-spin text-slate-500" aria-hidden />}</span></label>
              <p className="mt-1.5 text-xs text-slate-500">Người được thêm thành người tham gia thẻ này: họ thấy thẻ, rồi mới giao phân công được.</p>
              {xacNhan && (
                <div role="group" aria-label="Xác nhận thêm vào dự án" className="mt-2 flex flex-wrap items-center gap-2 rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-900">
                  <span className="min-w-0 flex-1">Thêm <b>{ten[xacNhan] || 'người này'}</b> vào dự án? Họ sẽ thấy thẻ này và được nhận việc của thẻ.</span>
                  <button type="button" onClick={() => setXacNhan('')} className="nut nut-phu !h-8 text-[13px]">Huỷ</button>
                  <button type="button" onClick={() => { const id = xacNhan; setXacNhan(''); themVaoDuAn(id); }} className="nut nut-chinh !h-8 text-[13px]">Thêm vào dự án</button>
                </div>)}
              {tbTv && <p role="status" className="mt-1.5 text-xs font-medium text-accent-700">{tbTv}</p>}
            </div>)}
          {!v && <p className="text-xs text-slate-500 sm:col-span-2">Tạo xong là tải được ảnh / tệp cho phân công này.</p>}
        </form>
        {/* tệp ngoài form: hộp xoá tệp của TepViec có nút không đặt type */}
        {v && (
          // tabIndex -1: bấm vào vùng tệp rồi dán ảnh (Ctrl+V) như dòng việc
          <div tabIndex={-1} className="mt-3 rounded-lg bg-slate-50 p-3 focus:outline-none focus-visible:ring-2 focus-visible:ring-accent-600"
            onPaste={(e) => { const t = [...(e.clipboardData?.files || [])]; if (t.length && nhanDan.current) { e.preventDefault(); nhanDan.current(t); } }}>
            <TepViec id={the.id} v={v} duocSua taiLai={taiLai} nhanDan={nhanDan} />
          </div>)}
        <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
      </HopThoai>
    </div>
  );
}

export default function KhoiPhanCong({ the, module, nguoiDs, duocSua, hien, daDoi }) {
  const { toi } = useAuth();
  const toiId = toi?.nhan_vien?.id;
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [loc, setLoc] = useState('');
  const [hop, setHop] = useState(null);   // { id: 'moi' | id việc, vuaTao? }
  const [xoa, setXoa] = useState(null);
  const [dang, setDang] = useState('');   // id việc đang đổi trạng thái / đang xoá
  const tai = () => api.get(`/ban-ghi/${the.id}/viec`).then((r) => setDs(r.data.filter((v) => v.ps_nguon)))
    .catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
  useEffect(() => { setDs(null); setLoc(''); setHop(null); setTb(''); }, [the.id]);
  // panel ẩn vẫn gắn: tải khi tab hiện — lấy luôn thay đổi làm ở khối Việc
  useEffect(() => {
    if (!hien) return;
    setLoi(''); tai();
    api.post(`/hanh-trinh/${the.id}/phat-sinh-o/xem`).catch(() => {});   // 542: mở tab Phát sinh = đã xem các ô phát sinh mình giữ ở thẻ này
  }, [the.id, hien]); // eslint-disable-line react-hooks/exhaustive-deps

  const xongDoi = async () => { await tai(); daDoi?.(); };
  async function doiTrang(v) {
    setDang(v.id); setLoi(''); setTb('');
    try { await api.patch(`/ban-ghi/${the.id}/viec/${v.id}`, GUI[trangThai(v)]); await xongDoi(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(''); }
  }
  async function xoaViec() {
    setDang(xoa.id); setLoi('');
    try { await api.delete(`/ban-ghi/${the.id}/viec/${xoa.id}`); setXoa(null); setTb('Đã xoá phân công.'); await xongDoi(); }
    catch (e) { setLoi(loiCua(e)); setXoa(null); } finally { setDang(''); }
  }
  const daLuu = async (id, moi) => {
    await xongDoi();
    if (moi) setHop({ id, vuaTao: true }); else { setHop(null); setTb('Đã lưu phân công.'); }
  };
  const doiDuoc = (v) => duocSua || (!!toiId && (v.nguoi_lam_id === toiId || v.nguoi_cung.some((n) => n.id === toiId)));
  const dem = (k) => ds?.filter((v) => !k || v.ps_khoi === k).length || 0;
  const soNguoi = new Set((ds || []).flatMap((v) => [v.nguoi_lam_id, v.giam_sat_id, ...v.nguoi_cung.map((n) => n.id)]).filter(Boolean)).size;
  const hienDs = (ds || []).filter((v) => !loc || v.ps_khoi === loc);
  const vSua = hop && hop.id !== 'moi' ? ds?.find((v) => v.id === hop.id) : null;

  return (
    <div className="the space-y-4 p-5">
      <div className="flex flex-wrap items-center gap-2">
        <h3 className={clsx(TIEU_DE_KHOI, 'min-w-0 flex-1')}><Wrench className="size-3.5" aria-hidden />
          Phân công phát sinh{ds?.length ? ` (${ds.length} việc · ${soNguoi} người)` : ''}</h3>
        {duocSua && <button type="button" onClick={() => { setTb(''); setHop({ id: 'moi' }); }} className="nut nut-phu !h-9 text-[13px]">
          <Plus className="size-4" aria-hidden />Thêm phân công</button>}
      </div>
      {tb && <p role="status" className="rounded-lg bg-accent-50 px-3 py-2 text-[13px] text-accent-700">{tb}</p>}
      <BaoLoi>{loi}</BaoLoi>
      {ds?.length > 0 && (
        <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="group" aria-label="Lọc theo khối">
          {[['', 'Tất cả'], ...KHOI].map(([k, t]) => (
            <button key={k || 'tat_ca'} type="button" onClick={() => setLoc(k)} aria-pressed={loc === k}
              className={clsx('h-9 shrink-0 whitespace-nowrap rounded-lg px-3 text-[13px] font-semibold transition', loc === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
              {t} <span className="so text-xs text-slate-500">{dem(k)}</span></button>))}
        </div>)}
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" />
        : !ds.length ? <p className="py-6 text-center text-[13px] text-slate-500">Chưa có phân công phát sinh nào.{duocSua && ' Bấm "Thêm phân công" để giao việc phát sinh từ khách hoặc lỗi nhân viên.'}</p>
          : !hienDs.length ? <p className="py-6 text-center text-[13px] text-slate-500">Khối {TEN_KHOI[loc]} chưa có phân công nào.</p> : (
            <ul className="space-y-2">
              {hienDs.map((v) => {
                const qua = quaHan(v);
                return (
                  <li key={v.id} className="rounded-lg border border-slate-200 p-3">
                    <div className="flex items-start gap-2">
                      <NutTrang v={v} duoc={doiDuoc(v)} dang={dang === v.id} bam={() => doiTrang(v)} />
                      <div className="min-w-0 flex-1 pt-2">
                        <p className={clsx('text-[13px] font-semibold text-navy-900', v.xong && 'text-slate-500 line-through')}>{v.tieu_de}</p>
                        {v.mo_ta && <p className="mt-0.5 line-clamp-2 text-[13px] text-slate-600">{v.mo_ta}</p>}
                        <div className="mt-1.5 flex flex-wrap items-center gap-1.5 text-xs text-slate-500">
                          <NhanKhoi k={v.ps_khoi} />
                          {v.ps_nguon === 'khach' ? <Nhan mau="xam">Từ khách</Nhan> : <Nhan mau="vang">Lỗi NV · {TEN_KHOI[v.ps_khoi_loi]}</Nhan>}
                          {v.ps_loai && <span>{v.ps_loai}</span>}
                          {v.phong_ban && <span>· {v.phong_ban}</span>}
                          {v.uu_tien === 'cao' && !v.xong && <Nhan mau="do"><Flag className="size-3" aria-hidden />Ưu tiên cao</Nhan>}
                          {v.han && <span className={clsx('so', qua && 'font-semibold text-rose-600')}>{qua ? 'Quá hạn' : 'Hạn'} {ngayVN(v.han)}{v.han_gio && ` ${v.han_gio}`}</span>}
                          {v.so_tep > 0 && <span className="flex items-center gap-1"><Paperclip className="size-3.5" aria-hidden /><span className="so">{v.so_tep}</span> tệp</span>}
                        </div>
                        <Nguoi v={v} />
                      </div>
                      {duocSua && (
                        <span className="flex shrink-0 items-center">
                          <button type="button" onClick={() => { setTb(''); setHop({ id: v.id }); }} aria-label={`Sửa phân công ${v.tieu_de}`} title="Sửa"
                            className="flex size-9 items-center justify-center rounded-lg text-slate-500 hover:bg-accent-50 hover:text-accent-700"><Pencil className="size-4" aria-hidden /></button>
                          <button type="button" onClick={() => setXoa(v)} aria-label={`Xoá phân công ${v.tieu_de}`} title="Xoá"
                            className="flex size-9 items-center justify-center rounded-lg text-slate-500 hover:bg-rose-50 hover:text-rose-600"><Trash2 className="size-4" aria-hidden /></button>
                        </span>)}
                    </div>
                  </li>);
              })}
            </ul>)}
      {hop && (hop.id === 'moi' || vSua) && (
        <HopPhanCong key={hop.id} the={the} module={module} nguoiDs={nguoiDs} v={vSua} vuaTao={hop.vuaTao} dong={() => setHop(null)} daLuu={daLuu} taiLai={tai} />)}
      {xoa && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setXoa(null); } }}>
          <HopThoai tieuDe="Xoá phân công?" moTa={xoa.tieu_de} dong={() => setXoa(null)}
            chan={<><button type="button" onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
              <button type="button" onClick={xoaViec} disabled={!!dang} className="nut nut-huy">
                {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Trash2 className="size-4" aria-hidden />}Xoá phân công</button></>}>
            <p className="text-[13px] text-slate-600">Phân công (việc của thẻ) bị xoá, không khôi phục được.{xoa.so_tep > 0 && ' Tệp đã tải vẫn ở tab Tài liệu.'}</p>
          </HopThoai>
        </div>)}
    </div>
  );
}
