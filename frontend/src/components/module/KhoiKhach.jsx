/** Khối Khách và khối Hội thoại của thẻ (029, 030) — hiện khi module bật "doi_tac" / "hoi_thoai". */
import { useEffect, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { ExternalLink, Facebook, Link2, Loader2, MessagesSquare, Paperclip, Plus, Search, Send, Unlink, UserRound } from 'lucide-react';
import clsx from 'clsx';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { useAuth } from '../../lib/auth';
import { BaoLoi, HopThoai, Nhan } from '../HuyHieu';
import { kenhCua } from '../mxh/kenh';

export const NGUON = { facebook: 'Facebook', zalo: 'Zalo', nhap_tay: 'Nhập tay' };
import { DongXem, NUT_CHU, OBieuTuong, roiO, TIEU_DE_KHOI, TIEU_DE_NHO as tieuDe } from './Khoi';
// Khung trả lời của nền tảng, giờ (033: Facebook 24 giờ, Zalo 7 ngày). Hiện cho người dùng biết trước;
// chặn thật vẫn là han_tra_loi trong DB lúc gửi.
const KHUNG_GIO = { facebook: 24, zalo: 168 };
/** 5400000 → "1 giờ 30 phút"; dưới 1 phút → "dưới 1 phút". */
function lau(ms) {
  const p = Math.floor(ms / 60000);
  if (p < 1) return 'dưới 1 phút';
  if (p < 60) return `${p} phút`;
  const gio = Math.floor(p / 60);
  if (gio < 24) return `${gio} giờ`;
  return `${Math.floor(gio / 24)} ngày`;
}

/** Khách của thẻ (mục ở cột thông tin, không khung): xem dạng chữ; bấm Sửa mới thành ô nhập (lưu khi rời ô) nếu có quyền sửa thẻ.
 *  moduleId: lấy danh mục Cài đặt → Nguồn để chọn nguồn của khách (210). onKhach: báo khách vừa tải (null = chưa gắn) cho chi tiết thẻ. */
export function KhoiKhach({ id, moduleId, duocSua, lanTai, onKhach }) {
  const [k, setK] = useState(undefined); // undefined = đang tải, null = chưa gắn khách
  const [loi, setLoi] = useState('');
  const tai = () => api.get(`/ban-ghi/${id}/khach`).then((r) => { setK(r.data); onKhach?.(r.data); }).catch((e) => { setK(null); setLoi(loiCua(e)); });
  useEffect(() => { setLoi(''); tai(); }, [id, lanTai]); // eslint-disable-line react-hooks/exhaustive-deps
  const [nguonDs, setNguonDs] = useState([]);
  useEffect(() => { if (moduleId) api.get('/cai-dat-module/nguon', { params: { module_id: moduleId } }).then((r) => setNguonDs(r.data)).catch(() => {}); }, [moduleId]);
  const tenNguon = (ma) => nguonDs.find((n) => n.ma === ma)?.ten || NGUON[ma] || ma;
  const nguonChon = nguonDs.filter((n) => n.dang_dung);

  async function luu(truong, giaTri) {
    const v = giaTri.trim() || null;
    if (v === (k[truong] ?? null) || (truong === 'ten' && !v)) return;
    setLoi('');
    try { await api.patch(`/ban-ghi/${id}/khach`, { [truong]: v }); await tai(); } catch (e) { setLoi(loiCua(e)); }
  }

  const { ma } = useParams();
  const [doiMo, setDoi] = useState(false);   // đang chọn khách khác để gắn
  const [hoiGo, setHoiGo] = useState(false);
  const [suaMo, setSua] = useState(false);   // false = xem dạng chữ
  const [sua, doi] = [suaMo && duocSua, doiMo && duocSua];   // mất quyền sửa giữa chừng → về dạng xem, không kẹt ở ô nhập / nút Đổi, Gỡ
  async function go() {
    setHoiGo(false); setSua(false); setLoi('');
    try { await api.put('/khach-hang/gan', { ban_ghi_id: id, doi_tac_id: null }); await tai(); } catch (e) { setLoi(loiCua(e)); }
  }
  const chip = k && (
    <div className="flex flex-wrap items-center gap-1.5">
      {k.nguon && <Nhan mau="lam">{tenNguon(k.nguon)}</Nhan>}
      {k.kenh?.map((c) => <Nhan key={c.kenh} mau="xam">{NGUON[c.kenh] || c.kenh}{c.ten_hien_thi && `: ${c.ten_hien_thi}`}</Nhan>)}
    </div>
  );

  return (
    <div className="space-y-2">
      <div className="flex items-center justify-between gap-2">
        <h3 className={tieuDe}><OBieuTuong Icon={UserRound} mau="ngoc" />Khách hàng</h3>
        <div className="flex items-center">
          {k && <Link to={`/modules/${ma}/customers/${k.id}`} className={NUT_CHU}>Hồ sơ</Link>}
          {k && duocSua && !doi && <button type="button" onClick={(e) => { roiO(e); setSua(!sua); }} className={NUT_CHU}>{sua ? 'Xong' : 'Sửa'}</button>}
          {doi && <button type="button" onClick={() => setDoi(false)} className={NUT_CHU}>Thôi</button>}
        </div>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {k === undefined ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" />
        : doi ? <ChonKhach banGhiId={id} nguonDs={nguonChon} xong={() => { setDoi(false); setSua(false); tai(); }} />
        : !k ? (
          <p className="flex items-center justify-between gap-2 text-[13px] text-slate-500">Chưa gắn khách
            {duocSua && <button type="button" onClick={() => setDoi(true)} className="nut nut-phu !h-9 !px-3 text-[13px]"><Plus className="size-4" aria-hidden />Gắn khách</button>}</p>
        ) : sua ? (
          <>
            {chip}
            <fieldset disabled={!duocSua} key={k.id + k.ten + k.sdt} className="grid gap-3">
              {[['ten', 'Tên khách *', 'text', 200], ['sdt', 'Số điện thoại', 'tel', 30], ['email', 'Email', 'email', 200], ['dia_chi', 'Địa chỉ', 'text', 500],
                ['ten_cong_ty', 'Tên công ty (xuất hoá đơn)', 'text', 200], ['ma_so_thue', 'Mã số thuế', 'text', 14]].map(([f, nhan, kieu, max]) => (
                <label key={f} className="block"><span className="nhan-truong">{nhan}</span>
                  <input type={kieu} defaultValue={k[f] || ''} maxLength={max} onBlur={(e) => luu(f, e.target.value)} className="o-nhap disabled:bg-slate-50" /></label>
              ))}
              {/* nguồn đang ghi mà danh mục đã tắt / xoá vẫn hiện để không tự đổi khi mở ô chọn */}
              <label className="block"><span className="nhan-truong">Nguồn</span>
                <select value={k.nguon || ''} onChange={(e) => luu('nguon', e.target.value)} className="o-nhap disabled:bg-slate-50">
                  <option value="">— Chưa rõ —</option>
                  {k.nguon && !nguonChon.some((n) => n.ma === k.nguon) && <option value={k.nguon}>{tenNguon(k.nguon)}</option>}
                  {nguonChon.map((n) => <option key={n.ma} value={n.ma}>{n.ten}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Ghi chú về khách</span>
                <textarea rows={2} defaultValue={k.ghi_chu || ''} maxLength={2000} onBlur={(e) => luu('ghi_chu', e.target.value)} className="o-nhap !h-auto py-2 disabled:bg-slate-50" /></label>
            </fieldset>
            <div className="flex gap-1">
              <button type="button" onClick={() => setDoi(true)} className={NUT_CHU}>Đổi khách</button>
              <button type="button" onClick={() => setHoiGo(true)} className={clsx(NUT_CHU, '!text-rose-700 hover:!bg-rose-50')}><Unlink className="mr-1 size-4" aria-hidden />Gỡ khách</button>
            </div>
          </>
        ) : (
          <>
            <p className="text-sm font-semibold text-slate-900">{k.ten}</p>
            {chip}
            <dl>
              <DongXem nhan="SĐT">{k.sdt && <a href={`tel:${k.sdt}`} className="so text-accent-700 hover:underline">{k.sdt}</a>}</DongXem>
              <DongXem nhan="Email">{k.email && <a href={`mailto:${k.email}`} className="text-accent-700 hover:underline">{k.email}</a>}</DongXem>
              <DongXem nhan="Địa chỉ">{k.dia_chi}</DongXem>
              <DongXem nhan="Công ty">{k.ten_cong_ty}</DongXem>
              <DongXem nhan="MST">{k.ma_so_thue && <span className="so">{k.ma_so_thue}</span>}</DongXem>
              <DongXem nhan="Ghi chú">{k.ghi_chu && <span className="whitespace-pre-wrap font-normal">{k.ghi_chu}</span>}</DongXem>
            </dl>
          </>
        )}
      {hoiGo && (
        <HopThoai tieuDe="Gỡ khách khỏi thẻ" moTa={`Thẻ không còn gắn “${k.ten}”. Hồ sơ khách vẫn giữ, gắn lại được.`} dong={() => setHoiGo(false)}
          chan={<><button onClick={() => setHoiGo(false)} className="nut nut-phu">Huỷ</button>
            <button onClick={go} className="nut nut-huy"><Unlink className="size-4" aria-hidden />Gỡ khách</button></>} />
      )}
    </div>
  );
}

/** Tìm khách có sẵn của công ty (tên / SĐT) để gắn vào thẻ; không thấy thì tạo khách mới và gắn luôn. */
function ChonKhach({ banGhiId, nguonDs, xong }) {
  const { congTy } = useAuth();
  const [q, setQ] = useState('');
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState('');   // id đang gắn / 'moi'
  const [moi, setMoi] = useState(null);   // { ten, sdt } khi đang tạo khách mới
  useEffect(() => {
    let bo = false;
    const h = setTimeout(() => api.get('/khach-hang/tim', { params: { cong_ty_id: congTy.id, q: q.trim() } })
      .then((r) => { if (!bo) setDs(r.data); }).catch((e) => { if (!bo) { setDs([]); setLoi(loiCua(e)); } }), 250);
    return () => { bo = true; clearTimeout(h); };
  }, [q, congTy.id]);
  async function gan(doiTacId) {
    setDang(doiTacId); setLoi('');
    try { await api.put('/khach-hang/gan', { ban_ghi_id: banGhiId, doi_tac_id: doiTacId }); xong(); } catch (e) { setLoi(loiCua(e)); setDang(''); }
  }
  async function tao(e) {
    e.preventDefault();
    setDang('moi'); setLoi('');
    try {
      await api.post('/khach-hang', { cong_ty_id: congTy.id, ban_ghi_id: banGhiId, ten: moi.ten.trim(), ...(moi.sdt.trim() && { sdt: moi.sdt.trim() }),
        ...(moi.nguon && { nguon: moi.nguon }) });   // không chọn nguồn → máy chủ ghi "nhap_tay"
      xong();
    } catch (err) { setLoi(loiCua(err)); setDang(''); }
  }
  const laSo = /^[\d\s.+()-]+$/.test(q.trim());
  return (
    <div className="space-y-2">
      <label className="relative block"><span className="sr-only">Tìm khách có sẵn</span>
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Tìm khách có sẵn theo tên hoặc SĐT…" className="o-nhap !h-9 pl-9" /></label>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : (
        <ul className="max-h-56 space-y-1 overflow-y-auto">
          {!ds.length && <li className="py-2 text-center text-[13px] text-slate-500">{q.trim() ? 'Không có khách khớp.' : 'Công ty chưa có khách nào bạn xem được.'}</li>}
          {ds.map((x) => (
            <li key={x.id} className="flex items-center gap-2 rounded-lg px-2 py-1.5 text-[13px] hover:bg-slate-50">
              <span className="min-w-0 flex-1 truncate"><b>{x.ten}</b> <span className="so text-slate-500">{x.sdt || ''}</span></span>
              <button onClick={() => gan(x.id)} disabled={!!dang} className="nut nut-phu !h-8 px-2 text-xs">
                {dang === x.id ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <Link2 className="size-3.5" aria-hidden />}Gắn</button>
            </li>))}
        </ul>
      )}
      {!moi ? (
        <button onClick={() => setMoi({ ten: laSo ? '' : q.trim(), sdt: laSo ? q.trim() : '', nguon: '' })} className="flex items-center gap-1.5 text-[13px] font-semibold text-accent-700 hover:underline">
          <Plus className="size-4" aria-hidden />Tạo khách mới</button>
      ) : (
        <form onSubmit={tao} className="grid gap-2 rounded-lg bg-slate-50 p-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Tên khách *</span>
            <input value={moi.ten} onChange={(e) => setMoi({ ...moi, ten: e.target.value })} maxLength={200} className="o-nhap !h-9" autoFocus /></label>
          <label className="block"><span className="nhan-truong">Số điện thoại</span>
            <input type="tel" value={moi.sdt} onChange={(e) => setMoi({ ...moi, sdt: e.target.value })} maxLength={30} className="o-nhap !h-9" /></label>
          {nguonDs.length > 0 && <label className="block sm:col-span-2"><span className="nhan-truong">Nguồn</span>
            <select value={moi.nguon} onChange={(e) => setMoi({ ...moi, nguon: e.target.value })} className="o-nhap !h-9">
              <option value="">Nhập tay</option>
              {nguonDs.filter((n) => n.ma !== 'nhap_tay').map((n) => <option key={n.ma} value={n.ma}>{n.ten}</option>)}</select></label>}
          <div className="flex justify-end gap-2 sm:col-span-2">
            <button type="button" onClick={() => setMoi(null)} className="nut nut-phu !h-9">Huỷ</button>
            <button disabled={!moi.ten.trim() || !!dang} className="nut nut-chinh !h-9">{dang === 'moi' && <Loader2 className="size-4 animate-spin" aria-hidden />}Tạo và gắn</button>
          </div>
        </form>
      )}
    </div>
  );
}

/** Thẻ Marketing chung: chia lead cho CRM của một công ty (031). Thẻ chuyển sang "thắng", công ty nhận thấy khách + hội thoại. */
export function ChiaLead({ id, xong }) {
  const [ds, setDs] = useState(null);
  const [chon, setChon] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  // công ty sở hữu Trang mà lead đến từ đó (034) được chọn sẵn
  useEffect(() => { api.get(`/ban-ghi/${id}/cong-ty-nhan-lead`).then((r) => { setDs(r.data); setChon(r.data.find((c) => c.so_huu)?.id || ''); }).catch((e) => { setDs([]); setLoi(loiCua(e)); }); }, [id]);
  async function chuyen() {
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${id}/chuyen-cong-ty`, { cong_ty_id: chon }); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <div className="the space-y-4 p-5">
      <h3 className={TIEU_DE_KHOI}><Send aria-hidden />Chia lead cho công ty</h3>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-10 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="text-[13px] text-slate-500">Chưa có công ty nào thuộc khối có CRM để nhận lead.</p>
      ) : (
        <div className="flex flex-wrap gap-2">
          <label className="min-w-0 flex-1"><span className="sr-only">Công ty nhận</span>
            <select value={chon} onChange={(e) => setChon(e.target.value)} className="o-nhap">
              <option value="">— Chọn công ty nhận —</option>
              {ds.map((c) => <option key={c.id} value={c.id}>{c.ten}{c.so_huu ? ' (sở hữu Trang)' : ''}</option>)}</select></label>
          <button onClick={chuyen} disabled={!chon || dang} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Chuyển cho công ty</button>
        </div>
      )}
    </div>
  );
}

/** Tin nhắn với khách (cũ → mới), trả lời ngay trên thẻ khi hội thoại đang gắn thẻ; link "Mở hộp thư" tới đúng hội thoại.
 *  onSo: báo số tin đã tải cho chi tiết thẻ (thẻ chưa có tin và khách chưa nối kênh thì ẩn tab Hội thoại). */
export function KhoiHoiThoai({ id, lanTai, onSo }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [chu, setChu] = useState('');
  const [dang, setDang] = useState(false);
  const [lan, setLan] = useState(0);
  useEffect(() => {
    setLoi('');
    api.get(`/ban-ghi/${id}/hoi-thoai`).then((r) => { setDs(r.data); onSo?.(r.data.length); }).catch((e) => { setDs((x) => x || false); setLoi(loiCua(e)); });   // false = chưa tải được: không ghi "Chưa có tin nhắn"
  }, [id, lanTai, lan]); // eslint-disable-line react-hooks/exhaustive-deps
  // hội thoại đang gắn với thẻ này (037: lead chuyển sang CRM mang theo hội thoại) → trả lời khách ngay trên thẻ
  const mang = ds || [];   // ds = false khi tải lỗi: không gọi hàm mảng trên false (sập cả trang)
  const htId = mang.findLast((t) => t.cua_the)?.hoi_thoai_id;
  useEffect(() => {   // realtime (035): tin mới của hội thoại này → tải lại
    const xuLy = (e) => { if (mang.some((t) => t.hoi_thoai_id === e.detail?.hoi_thoai_id)) setLan((x) => x + 1); };
    window.addEventListener('hop-thu-doi', xuLy);
    return () => window.removeEventListener('hop-thu-doi', xuLy);
  }, [ds]);
  async function gui(e) {
    e.preventDefault();
    if (!chu.trim()) return;
    setDang(true); setLoi('');
    try { await api.post(`/hop-thu/${htId}/gui`, { noi_dung: chu.trim() }); setChu(''); setLan((x) => x + 1); } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }

  // Hội thoại đang gắn thẻ: Trang / OA khách nhắn vào, lần khách nhắn cuối, khung trả lời còn lại
  const cuaThe = mang.filter((t) => t.cua_the);
  const vaoCuoi = cuaThe.findLast((t) => t.chieu === 'vao');
  const dau = cuaThe.at(-1) || vaoCuoi;
  const conLai = vaoCuoi && KHUNG_GIO[vaoCuoi.kenh]
    ? new Date(vaoCuoi.luc).getTime() + KHUNG_GIO[vaoCuoi.kenh] * 3600e3 - Date.now() : null;
  const KenhIcon = dau ? kenhCua(dau.kenh).Icon : null;
  const moHt = cuaThe.at(-1) || mang.at(-1);   // hội thoại mở ở Hộp thư: của thẻ này, không có thì hội thoại có tin mới nhất của khách

  return (
    <div className="the p-5">
      <div className="mb-4 flex items-center justify-between gap-2">
        <h3 className={TIEU_DE_KHOI}><MessagesSquare aria-hidden />Hội thoại với khách{mang.length > 0 && ` (${mang.length})`}</h3>
        {moHt && <Link to={`/modules/marketing/social?channel=${moHt.kenh}&tab=inbox&conversation=${moHt.hoi_thoai_id}`} className={NUT_CHU}>
          Mở hộp thư<ExternalLink className="ml-1 size-3.5" aria-hidden /></Link>}
      </div>
      {dau && (
        <div className="mb-3 flex flex-wrap items-center gap-x-3 gap-y-1.5 rounded-lg bg-slate-50 px-3 py-2 text-[12.5px] text-slate-600">
          <span className="flex min-w-0 items-center gap-1.5 font-semibold text-slate-700">
            {KenhIcon && <KenhIcon className="size-3.5 shrink-0 text-slate-400" aria-hidden />}
            <span className="truncate" title={`${kenhCua(dau.kenh).ten} · ${dau.trang}`}>{dau.trang}</span></span>
          {vaoCuoi && <span className="so">Khách nhắn {lau(Date.now() - new Date(vaoCuoi.luc))} trước</span>}
          {conLai != null && (conLai > 0
            ? <span className={clsx('so rounded-md px-1.5 py-0.5 font-semibold',
                conLai < 4 * 3600e3 ? 'bg-amber-50 text-amber-700' : 'bg-slate-100 text-slate-600')}
                title={`Khung trả lời ${kenhCua(vaoCuoi.kenh).han} của ${kenhCua(vaoCuoi.kenh).ten}`}>Còn {lau(conLai)} để trả lời</span>
            : <span className="rounded-md bg-rose-50 px-1.5 py-0.5 font-semibold text-rose-700"
                title={`Quá khung trả lời ${kenhCua(vaoCuoi.kenh).han} của ${kenhCua(vaoCuoi.kenh).ten}`}>Hết khung trả lời</span>)}
        </div>
      )}
      <BaoLoi thuLai={ds === false ? () => setLan((x) => x + 1) : undefined}>{loi}</BaoLoi>
      {ds === null ? <div className="h-32 animate-pulse rounded-lg bg-slate-100" /> : ds === false ? null : !ds.length ? (
        <p className="py-6 text-center text-[13px] text-slate-500">Chưa có tin nhắn.</p>
      ) : (
        <ol className="max-h-[420px] space-y-2 overflow-y-auto pr-1">
          {ds.map((t) => (
            <li key={t.id} className={clsx('flex', t.chieu === 'ra' && 'justify-end')}>
              <div className={clsx('max-w-[85%] rounded-2xl px-3 py-2 text-[13px]', t.chieu === 'ra' ? 'rounded-br-md bg-accent-50 text-navy-900' : 'rounded-bl-md bg-slate-100')}>
                {t.noi_dung && <p className="whitespace-pre-wrap break-words">{t.noi_dung}</p>}
                {t.tep?.map((f, i) => f.url ? (
                  <a key={i} href={f.url} target="_blank" rel="noopener noreferrer nofollow" className="mt-1 flex items-center gap-1 text-[12px] font-semibold text-accent-700 hover:underline">
                    <Paperclip className="size-3.5" aria-hidden />Tệp {f.loai || ''}<ExternalLink className="size-3" aria-hidden /></a>
                ) : <span key={i} className="mt-1 flex items-center gap-1 text-[12px] text-slate-500"><Paperclip className="size-3.5" aria-hidden />Tệp {f.loai || ''}</span>)}
                <div className="mt-1 flex items-center gap-1 text-xs text-slate-500">
                  {t.kenh === 'facebook' && <Facebook className="size-3" aria-hidden />}
                  {t.chieu === 'ra' ? (t.nguoi_gui || t.trang) : 'Khách'} · {gioNgayVN(t.luc)}
                </div>
              </div>
            </li>
          ))}
        </ol>
      )}
      {htId && (
        <form onSubmit={gui} className="mt-3 flex items-end gap-2 border-t border-slate-200 pt-3">
          <label className="min-w-0 flex-1"><span className="sr-only">Tin nhắn trả lời</span>
            <textarea rows={2} value={chu} onChange={(e) => setChu(e.target.value)} maxLength={2000} placeholder="Nhập tin trả lời khách…"
              onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); if (!dang) e.currentTarget.form.requestSubmit(); } }}
              className="o-nhap !h-auto resize-none py-2" /></label>
          <button disabled={dang || !chu.trim()} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Gửi</button>
        </form>
      )}
    </div>
  );
}
