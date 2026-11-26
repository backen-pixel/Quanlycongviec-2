/**
 * Trường tự thêm (075) + nhãn (076) của thẻ. OTruong là ô nhập một trường theo kiểu, dùng ở hộp Tạo mới và ở khối trong chi tiết thẻ.
 * Kiểu do máy chủ kiểm lại (chuan_truong); ở đây chỉ đưa giá trị về đúng dạng (số, mảng, null khi trống).
 */
import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { Check, Tag } from 'lucide-react';
import api from '../../lib/api';
import { ngayVN } from '../../lib/dinhDang';
import { tien } from '../../lib/module';
import { Nhan } from '../HuyHieu';
import ONgay from '../ONgay';
import { DongXem, NUT_CHU, OBieuTuong, roiO, TIEU_DE_NHO } from './Khoi';

export const KIEU_TRUONG = { chu: 'Chữ', so: 'Số', tien: 'Tiền (đ)', ngay: 'Ngày', chon_mot: 'Chọn một', chon_nhieu: 'Chọn nhiều' };
export const MAU_NHAN = { xanh: 'Xanh lá', lam: 'Xanh dương', vang: 'Vàng', do: 'Đỏ', xam: 'Xám', den: 'Đen' };
const so = (s) => (s === '' ? null : Number(s));

/** Ô nhập một trường. onDoi(giá trị chuẩn); onXong gọi khi rời ô chữ / số (chi tiết thẻ lưu lúc đó). */
export function OTruong({ f, value, onDoi, onXong, nho }) {
  const cls = clsx('o-nhap', nho && '!h-9 text-[13px]');
  if (f.kieu === 'chon_mot') return (
    <select value={value ?? ''} onChange={(e) => onDoi(e.target.value || null)} className={cls} aria-label={f.ten}>
      <option value="">{f.lua_chon.length ? '— Chưa chọn —' : '— Chưa có lựa chọn (thêm ở Cài đặt) —'}</option>
      {/* giá trị cũ đã bị bỏ khỏi danh sách vẫn hiện để không mất */}
      {value && !f.lua_chon.includes(value) && <option value={value}>{value}</option>}
      {f.lua_chon.map((x) => <option key={x} value={x}>{x}</option>)}</select>);
  if (f.kieu === 'chon_nhieu') {
    const ds = value || [];
    return (
      <div className="flex flex-wrap gap-1.5" role="group" aria-label={f.ten}>
        {f.lua_chon.map((x) => {
          const co = ds.includes(x);
          return <button key={x} type="button" aria-pressed={co} onClick={() => { const m = co ? ds.filter((y) => y !== x) : [...ds, x]; onDoi(m.length ? m : null); }}
            className={clsx('flex items-center gap-1 rounded px-2.5 py-1 text-[12.5px] font-semibold disabled:opacity-60',
              co ? 'bg-accent-600 text-white' : 'bg-slate-100 text-slate-600 enabled:hover:bg-slate-200')}>{co && <Check className="size-3.5" aria-hidden />}{x}</button>;
        })}
        {!f.lua_chon.length && <span className="text-[12.5px] text-slate-400">Chưa có lựa chọn — thêm ở Cài đặt</span>}
      </div>);
  }
  if (f.kieu === 'ngay') return <ONgay value={value || ''} onChange={(e) => onDoi(e.target.value || null)} className={cls} aria-label={f.ten} />;
  if (f.kieu === 'so' || f.kieu === 'tien') return (
    <input type="number" step={f.kieu === 'tien' ? 1000 : 'any'} min={f.kieu === 'tien' ? 0 : undefined} value={value ?? ''} aria-label={f.ten}
      onChange={(e) => onDoi(so(e.target.value))} onBlur={onXong} className={clsx(cls, 'so')} />);
  return <input value={value ?? ''} maxLength={1000} onChange={(e) => onDoi(e.target.value || null)} onBlur={onXong} className={cls} aria-label={f.ten} />;
}

/** Danh sách trường của module (cho hộp Tạo mới). */
export function useTruong(moduleId) {
  const [ds, setDs] = useState([]);
  useEffect(() => {
    let bo = false;
    if (!moduleId) return undefined;
    api.get('/cai-dat-module/truong', { params: { module_id: moduleId } }).then((r) => { if (!bo) setDs(r.data); }).catch(() => {});
    return () => { bo = true; };
  }, [moduleId]);
  return ds;
}

/**
 * Mục ở cột thông tin chi tiết thẻ (không khung): nhãn (bấm để gắn / gỡ) + các trường dạng chữ, bấm Sửa mới thành ô nhập.
 * Dạng xem chỉ hiện trường đã điền và trường bắt buộc còn trống. Module chưa có trường lẫn nhãn thì không hiện.
 */
export default function KhoiTruong({ id, module, giaTri, duocSua, goi }) {
  const [truong, setTruong] = useState(null);
  const [boNhan, setBoNhan] = useState([]);
  const [nhan, setNhan] = useState([]);
  const [nhap, setNhap] = useState({});
  const [suaNhan, setSuaNhan] = useState(false);
  const [sua, setSua] = useState(false);
  useEffect(() => { setSua(false); setSuaNhan(false); }, [id]);   // ngăn không gắn lại khi đổi thẻ
  useEffect(() => {
    const p = { params: { module_id: module.id } };
    Promise.all([api.get('/cai-dat-module/truong', p), api.get('/cai-dat-module/nhan', p)])
      .then(([a, b]) => { setTruong(a.data); setBoNhan(b.data); }).catch(() => setTruong([]));
  }, [module.id]);
  const taiNhan = useCallback(() => api.get(`/ban-ghi/${id}/nhan`).then((r) => setNhan(r.data)).catch(() => {}), [id]);
  useEffect(() => { taiNhan(); }, [taiNhan]);
  useEffect(() => { setNhap(giaTri || {}); }, [giaTri]);
  if (!truong || (!truong.length && !boNhan.length)) return null;

  const luu = (fid, v) => { if (JSON.stringify(v ?? null) !== JSON.stringify(giaTri?.[fid] ?? null)) goi(() => api.put(`/ban-ghi/${id}/truong`, { truong: { [fid]: v } })).then((ok) => { if (!ok) setNhap(giaTri || {}); }); };
  const doiNhan = async (nid) => {
    const moi = nhan.includes(nid) ? nhan.filter((x) => x !== nid) : [...nhan, nid];
    if (await goi(() => api.put(`/ban-ghi/${id}/nhan`, { nhan: moi }))) taiNhan();
  };
  const dangGan = boNhan.filter((n) => nhan.includes(n.id));
  const hien = (f, v) => (v == null || v.length === 0 ? null : f.kieu === 'chon_nhieu' ? [].concat(v).join(', ') : f.kieu === 'ngay' ? ngayVN(v) : f.kieu === 'tien' ? tien(v) : String(v));
  const dongXem = truong.filter((f) => hien(f, nhap[f.id]) != null || f.bat_buoc);
  return (
    <div className="space-y-3">
      {boNhan.length > 0 && (
        <div>
          <div className="mb-1.5 flex items-center gap-2">
            <h3 className={clsx(TIEU_DE_NHO, 'flex-1')}><Tag className="size-4" aria-hidden />Nhãn</h3>
            {/* "|| suaNhan": duocSua tắt trong lúc đang lưu, nút không được biến mất làm nhảy hàng */}
            {(duocSua || suaNhan) && <button type="button" onClick={() => setSuaNhan(!suaNhan)} className={NUT_CHU}>{suaNhan ? 'Xong' : 'Gắn nhãn'}</button>}
          </div>
          {suaNhan ? (
            <div className="flex flex-wrap gap-1.5" role="group" aria-label="Chọn nhãn cho thẻ">
              {boNhan.map((n) => {
                const co = nhan.includes(n.id);
                return <button key={n.id} type="button" aria-pressed={co} onClick={() => doiNhan(n.id)}
                  className={clsx('rounded-md ring-offset-1', co ? 'ring-2 ring-accent-600' : 'opacity-60 hover:opacity-100')}>
                  <Nhan mau={n.mau}>{co && <Check className="mr-0.5 inline size-3" aria-hidden />}{n.ten}</Nhan></button>;
              })}
            </div>
          ) : (
            <div className="flex flex-wrap gap-1.5">
              {dangGan.map((n) => <Nhan key={n.id} mau={n.mau}>{n.ten}</Nhan>)}
              {!dangGan.length && <span className="text-[13px] text-slate-500">Chưa gắn nhãn</span>}
            </div>
          )}
        </div>
      )}
      {truong.length > 0 && (
        <div className={clsx(boNhan.length > 0 && 'border-t border-slate-100 pt-3')}>
          <div className="flex items-center justify-between gap-2">
            <h3 className={TIEU_DE_NHO}><OBieuTuong Icon={Tag} mau="dao" />Thông tin thêm</h3>
            {(duocSua || sua) && <button type="button" onClick={(e) => { roiO(e); setSua(!sua); }} className={NUT_CHU}>{sua ? 'Xong' : 'Sửa'}</button>}
          </div>
          {sua ? (
            <fieldset disabled={!duocSua} className="mt-2 grid gap-3">
              <legend className="sr-only">Trường thông tin</legend>
              {truong.map((f) => (
                <div key={f.id} className="block">
                  <span className="nhan-truong">{f.ten}{f.bat_buoc && ' *'}</span>
                  <OTruong f={f} value={nhap[f.id]} onXong={() => luu(f.id, nhap[f.id] ?? null)}
                    onDoi={(v) => { setNhap((x) => ({ ...x, [f.id]: v })); if (!['chu', 'so', 'tien'].includes(f.kieu)) luu(f.id, v); }} />
                </div>))}
            </fieldset>
          ) : dongXem.length ? (
            <dl className="mt-1">{dongXem.map((f) => <DongXem key={f.id} nhan={f.ten + (f.bat_buoc ? ' *' : '')}>{hien(f, nhap[f.id]) ?? <span className="font-normal text-rose-700">Chưa điền</span>}</DongXem>)}</dl>
          ) : <p className="mt-1 text-[13px] text-slate-500">Chưa điền trường nào.</p>}
        </div>
      )}
    </div>
  );
}
