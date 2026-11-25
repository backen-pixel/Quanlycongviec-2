/**
 * Phần dùng chung của báo cáo quản trị (160): bảng chỉ số Lead → Deal → Khách (theo người / theo công ty), bảng thẻ mở được,
 * hộp danh sách thẻ của một ô (drill).
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import api, { loiCua } from '../../../lib/api';
import { tienGon } from '../../../lib/module';
import { chuCaiDau, ngayCuaLuc } from '../../../lib/dinhDang';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../../HuyHieu';
import { TH } from '../Khoi';

export const moThe = (ma, id) => `/modules/${ma}?view=list&record=${id}`;
const phanTram = (v) => (v == null ? '—' : `${v}%`);

/** Cột chỉ số: [khoá, nhãn, bấm mở danh sách được không]. Tỉ lệ theo lứa lead nhận trong kỳ. */
export const COT_CHI_SO = [
  ['lead_nhan', 'Lead nhận', true], ['chuyen_deal', 'Chuyển Deal', true], ['chuyen_khach', 'Lên Khách', true],
  ['chot', 'Chốt', true], ['thua', 'Thua', true], ['gia_tri', 'Giá trị chốt', false],
  ['ti_le_deal', 'Lead → Deal', false], ['ti_le_khach', 'Deal → Khách', false], ['dang_mo', 'Đang mở', true],
];

/**
 * Bảng chỉ số theo dòng (người hoặc công ty). `onO(dong, khoa)` có thì ô số bấm được (dong = null là dòng tổng).
 * Giá trị chỉ hiện khi được xem tiền; thấy một phần thì ghi rõ.
 */
export function BangChiSo({ nhanDau, ds, tong, xemTien, tienMotPhan, onO, onDong, avatar }) {
  const cot = COT_CHI_SO.filter(([k]) => k !== 'gia_tri' || xemTien);
  if (!ds.length) return <p className="py-10 text-center text-[13px] text-slate-500">Chưa có thẻ nào trong kỳ này. Đổi kỳ ở góc trên để xem kỳ khác.</p>;
  const o = (dong, k, bam) => {
    const v = (dong || tong)[k];
    const hien = k === 'gia_tri' ? (v ? tienGon(v) : '—') : k.startsWith('ti_le') ? phanTram(v) : v ?? 0;
    if (!bam || !onO || !v) return <span className={clsx(k === 'gia_tri' && v && 'font-semibold text-emerald-700')}>{hien}</span>;
    return <button type="button" onClick={() => onO(dong, k)} className="rounded px-1 font-semibold text-accent-700 hover:bg-accent-50 hover:underline"
      aria-label={`Xem ${v} thẻ ${COT_CHI_SO.find(([x]) => x === k)[1].toLowerCase()}${dong ? ` của ${dong.ten}` : ''}`}>{hien}</button>;
  };
  return (
    <div className="overflow-x-auto">
      <table className="w-full min-w-[760px] text-[13px]">
        <thead>
          <tr className="text-left">
            <th className={clsx(TH, 'pr-3')}>{nhanDau}</th>
            {cot.map(([k, t]) => <th key={k} className={clsx(TH, 'px-3 text-right')}>{t}{k === 'gia_tri' && tienMotPhan ? ' (một phần)' : ''}</th>)}
          </tr>
        </thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((d) => (
            <tr key={d.id ?? 'trong'} className="hover:bg-accent-50/40">
              <td className={clsx('py-3 pr-3 font-medium', d.id == null && 'text-amber-700')}>
                {onDong && d.id != null
                  ? <button type="button" onClick={() => onDong(d)} className="text-left font-semibold text-accent-700 hover:underline">{d.ten}</button>
                  : <span className="flex items-center gap-2.5">{avatar && d.id != null && <ChuCai chu={chuCaiDau(d.ten)} co="ti" />}{d.ten}</span>}</td>
              {cot.map(([k, , bam]) => <td key={k} className="so px-3 py-3 text-right">{o(d, k, bam)}</td>)}
            </tr>
          ))}
        </tbody>
        <tfoot>
          <tr className="bg-slate-50 font-semibold">
            <td className="rounded-l-lg px-3 py-3">Tổng cộng</td>
            {cot.map(([k, , bam], i) => <td key={k} className={clsx('so px-3 py-3 text-right', i === cot.length - 1 && 'rounded-r-lg')}>{o(null, k, bam)}</td>)}
          </tr>
        </tfoot>
      </table>
    </div>
  );
}

/** Bảng thẻ: tên thẻ mở được (#số · khu vực), giai đoạn, phụ trách + cột thêm `them` = [[nhãn, (thẻ) => nội dung]]. */
export function BangThe({ ma, ds, them = [], onMo, trong = 'Không có thẻ nào.' }) {
  if (!ds.length) return <p className="py-6 text-center text-[13px] text-slate-500">{trong}</p>;
  return (
    <div className="overflow-x-auto">
      <table className="w-full min-w-[600px] text-[13px]">
        <thead className="text-left">
          <tr><th className={clsx(TH, 'pr-3')}>Thẻ</th><th className={clsx(TH, 'px-3')}>Giai đoạn</th><th className={clsx(TH, 'px-3')}>Phụ trách</th>
            {them.map(([t]) => <th key={t} className={clsx(TH, 'px-3 text-right')}>{t}</th>)}</tr>
        </thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((b) => (
            <tr key={b.id} className="hover:bg-accent-50/40">
              <td className="py-3 pr-3"><Link to={moThe(ma, b.id)} onClick={onMo} className="font-semibold text-slate-900 hover:text-accent-700 hover:underline">{b.tieu_de}</Link>
                <span className="so block text-xs text-slate-500">#{b.so}{b.khu_vuc && ` · ${b.khu_vuc}`}</span></td>
              <td className="whitespace-nowrap px-3 py-3"><Nhan mau="xam">{b.buoc}</Nhan></td>
              <td className="whitespace-nowrap px-3 py-3">{b.phu_trach
                ? <span className="flex items-center gap-2"><ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" />{b.phu_trach}</span>
                : <span className="text-amber-700">Chưa giao</span>}</td>
              {them.map(([t, f]) => <td key={t} className="so whitespace-nowrap px-3 py-3 text-right">{f(b)}</td>)}
            </tr>))}
        </tbody>
      </table>
    </div>
  );
}

/** Hộp danh sách thẻ của một ô báo cáo (GET /bao-cao-module/the). `thamSo` giữ trong state của trang (không đổi giữa các lần vẽ). */
export function DrillThe({ ma, thamSo, tieuDe, dong, onMo }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    let bo = false;
    api.get('/bao-cao-module/the', { params: thamSo }).then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [thamSo]);
  const them = [['Tạo ngày', (b) => ngayCuaLuc(b.tao_luc)], ...(d?.xem_tien ? [['Giá trị', (b) => (b.gia_tri ? `${tienGon(b.gia_tri)} đ` : '—')]] : [])];
  return (
    <HopThoai tieuDe={tieuDe} rong="max-w-3xl" dong={dong}
      moTa={d ? `${d.so_the} thẻ${d.so_the > d.the.length ? ` — hiện ${d.the.length} thẻ mới nhất` : ''}` : 'Đang tải…'}
      chan={<button type="button" onClick={dong} className="nut nut-phu">Đóng</button>}>
      {d === false && <BaoLoi>{loi}</BaoLoi>}
      {d === null && <div className="h-40 animate-pulse rounded-lg bg-slate-100" />}
      {d && <BangThe ma={ma} ds={d.the} them={them} onMo={onMo} trong="Không có thẻ nào bạn được xem." />}
    </HopThoai>
  );
}
