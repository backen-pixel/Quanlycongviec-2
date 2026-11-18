/** Danh bạ khách theo kênh (033): khách đã nhắn Trang / OA mà mình xem được — tìm, sửa thông tin, mở hội thoại, mở thẻ lead. */
import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ChevronLeft, ChevronRight, ExternalLink, Loader2, MessagesSquare, Pencil, Search } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { BaoLoi, HopThoai, Nhan } from '../HuyHieu';

function SuaKhach({ k, congTyId, dong, xong }) {
  const [f, setF] = useState({ ten: k.ten || '', sdt: k.sdt || '', email: k.email || '', ghi_chu: k.ghi_chu || '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const doi = (x) => (e) => setF({ ...f, [x]: e.target.value });
  async function luu() {
    setDang(true); setLoi('');
    try {
      await api.patch(`/hop-thu/khach/${k.id}`, { cong_ty_id: congTyId, ten: f.ten, sdt: f.sdt.trim() || null, email: f.email.trim() || null, ghi_chu: f.ghi_chu.trim() || null });
      xong();
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe={`Sửa khách ${k.ten}`} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dang || !f.ten.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu khách</button></>}>
      <div className="grid gap-3 sm:grid-cols-2">
        <label className="block sm:col-span-2"><span className="nhan-truong">Tên khách *</span><input value={f.ten} onChange={doi('ten')} maxLength={200} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Số điện thoại</span><input type="tel" value={f.sdt} onChange={doi('sdt')} maxLength={30} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Email</span><input type="email" value={f.email} onChange={doi('email')} maxLength={200} className="o-nhap" /></label>
        <label className="block sm:col-span-2"><span className="nhan-truong">Ghi chú</span><textarea rows={3} value={f.ghi_chu} onChange={doi('ghi_chu')} maxLength={2000} className="o-nhap !h-auto py-2" /></label>
      </div>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}

export default function DanhBa({ congTyId, kenh, moHoiThoai }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [boQua, setBoQua] = useState(0);
  const [sua, setSua] = useState(null);
  const tai = useCallback(() => api.get('/hop-thu/danh-ba', { params: { cong_ty_id: congTyId, kenh, tim: tim.trim() || undefined, bo_qua: boQua } })
    .then((r) => { setD(r.data); setLoi(''); }).catch((e) => { setD(false); setLoi(loiCua(e)); }), [congTyId, kenh, tim, boQua]);
  useEffect(() => { tai(); }, [tai]);

  return (
    <section className="the overflow-hidden">
      <div className="border-b border-slate-200 p-3">
        <label className="relative block max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input type="search" value={tim} onChange={(e) => { setTim(e.target.value); setBoQua(0); }} placeholder="Tìm tên, số điện thoại" aria-label="Tìm khách" className="o-nhap !h-9 pl-9 text-[13px]" />
        </label>
      </div>
      <div className="p-3"><BaoLoi>{loi}</BaoLoi></div>
      {d === null ? <div className="mx-3 mb-3 h-40 animate-pulse rounded-lg bg-slate-100" /> : d && (!d.ds.length ? (
        <p className="py-10 text-center text-[13px] text-slate-500">{tim ? 'Không có khách khớp.' : 'Chưa có khách nào nhắn qua kênh này.'}</p>
      ) : (
        <>
          <ul className="divide-y divide-slate-100">
            {d.ds.map((k) => (
              <li key={k.id} className="flex flex-wrap items-center gap-3 px-4 py-3 text-[13px]">
                <div className="min-w-0 flex-1 basis-56">
                  <div className="truncate font-semibold">{k.ten}{k.ten_hien_thi && k.ten_hien_thi !== k.ten && <span className="ml-1 font-normal text-slate-500">({k.ten_hien_thi})</span>}</div>
                  <div className="text-xs text-slate-500">{k.sdt || 'Chưa có SĐT'} · {k.trang}{k.tin_cuoi_khach && ` · nhắn ${gioNgayVN(k.tin_cuoi_khach)}`}</div>
                </div>
                {k.the_id && <Link to={`/modules/marketing?record=${k.the_id}`} className="flex items-center gap-1 text-[12px] font-semibold text-accent-700 hover:underline">
                  #{k.the_so}<ExternalLink className="size-3" aria-hidden /></Link>}
                {k.the_ket_thuc && <Nhan mau="xam">Đã chia / kết thúc</Nhan>}
                <div className="flex gap-1.5">
                  {k.hoi_thoai_id && <button onClick={() => moHoiThoai(k.hoi_thoai_id)} className="nut nut-phu !h-9" aria-label={`Nhắn tin ${k.ten}`}><MessagesSquare className="size-4" aria-hidden /><span className="max-sm:sr-only">Nhắn tin</span></button>}
                  <button onClick={() => setSua(k)} className="nut nut-phu !h-9" aria-label={`Sửa ${k.ten}`}><Pencil className="size-4" aria-hidden /><span className="max-sm:sr-only">Sửa</span></button>
                </div>
              </li>
            ))}
          </ul>
          {(boQua > 0 || d.co_them) && (
            <div className="flex items-center justify-end gap-2 border-t border-slate-200 p-3 text-[13px]">
              <button disabled={!boQua} onClick={() => setBoQua(Math.max(0, boQua - 50))} className="nut nut-phu !h-9" aria-label="Trang trước"><ChevronLeft className="size-4" /></button>
              <span className="text-slate-500">{boQua + 1}–{boQua + d.ds.length}</span>
              <button disabled={!d.co_them} onClick={() => setBoQua(boQua + 50)} className="nut nut-phu !h-9" aria-label="Trang sau"><ChevronRight className="size-4" /></button>
            </div>
          )}
        </>
      ))}
      {sua && <SuaKhach k={sua} congTyId={congTyId} dong={() => setSua(null)} xong={() => { setSua(null); tai(); }} />}
    </section>
  );
}
