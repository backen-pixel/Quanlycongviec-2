/**
 * Tab "Bàn giao & đồng bộ" (262) — Cài đặt module Sản xuất / Lắp đặt: cờ từng giai đoạn
 *   · Bàn giao Lắp đặt (Sản xuất): thẻ vào cột phải có thẻ Lắp đặt — hộp chọn đơn vị lắp đặt + ngày giao.
 *   · Cổng giao hàng (Lắp đặt): các đợt thanh toán đã tới hạn của deal phải thu đủ; người có quyền "Ghi đè cổng giao hàng" ghi đè kèm lý do.
 *   · Đóng hết việc: thẻ vào cột thì mọi việc còn mở được đánh dấu xong.
 *   · Deal sang giai đoạn: thẻ vào cột thì deal gốc tự tới giai đoạn CRM cùng mã (chỉ đi tiếp).
 * Chỉ quản trị HST sửa (dat_co_buoc_erp kiểm).
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { Factory, ListChecks, Loader2, ShieldCheck, Truck } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { DaLuu, useDs } from './TabCaiDat';
import { LOAI_BUOC } from '../../luong/mau';

export function TabErp({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/han', module.id);
  const [crm, setCrm] = useState([]);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => { api.get('/cai-dat-module/giai-doan-crm', { params: { module_id: module.id } }).then((r) => setCrm(r.data)).catch(() => {}); }, [module.id]);
  const sx = module.ma === 'san_xuat';
  const doi = (i, k, v) => setDs((x) => x.map((b, j) => (j === i ? { ...b, [k]: v } : b)));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/co-erp', { module_id: module.id, ds: ds.map((b) => ({ buoc_id: b.id, dong_het_viec: !!b.dong_het_viec,
        dong_bo_crm: b.dong_bo_crm || null, ...(sx ? { tao_ldvc: !!b.tao_ldvc } : { cong_giao_hang: !!b.cong_giao_hang }) })) });
      setTb('Đã lưu cờ bàn giao & đồng bộ.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <div className="h-48 animate-pulse rounded-xl bg-slate-100" />;
  const co = (b, i, k, nhan, Icon, goiY) => (
    <button type="button" disabled={!sua} aria-pressed={!!b[k]} onClick={() => doi(i, k, !b[k])} title={goiY}
      className={clsx('flex h-9 items-center gap-1 rounded-lg border px-2.5 text-xs font-semibold transition disabled:cursor-default',
        b[k] ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-dashed border-slate-300 text-slate-500 enabled:hover:border-accent-600 enabled:hover:text-accent-700')}>
      <Icon className="size-3.5" aria-hidden />{nhan}</button>);
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Bàn giao & đồng bộ</h2>
        <p className="text-[13px] text-slate-500">
          {sx ? 'Cột có cờ "Bàn giao Lắp đặt": thẻ vào cột phải bàn giao cho đơn vị lắp đặt (chọn đơn vị + ngày giao).'
            : 'Cột có "Cổng giao hàng": các đợt thanh toán đã tới hạn của deal phải thu đủ mới vào được; người có quyền "Ghi đè cổng giao hàng" ghi đè kèm lý do (lưu nhật ký).'}
          {' '}"Deal sang" kéo deal gốc tới giai đoạn CRM đó khi thẻ vào cột (chỉ đi tiếp, không kéo lùi).</p></div>
      <ul className="divide-y divide-slate-100">
        {ds.map((b, i) => b.loai !== 'huy' && (
          <li key={b.id} className="flex flex-wrap items-center gap-2 px-5 py-3 text-[13px]">
            <span className="min-w-[10rem] flex-1 font-semibold">{b.ten}</span>
            {b.loai !== 'thuong' && <Nhan mau={b.loai === 'thang' ? 'xanh' : 'lam'}>{LOAI_BUOC[b.loai]}</Nhan>}
            {sx ? co(b, i, 'tao_ldvc', 'Bàn giao Lắp đặt', Truck, 'Thẻ vào cột này phải bàn giao cho đơn vị lắp đặt')
              : co(b, i, 'cong_giao_hang', 'Cổng giao hàng', ShieldCheck, 'Chỉ vào được khi các đợt thanh toán đã tới hạn thu đủ')}
            {co(b, i, 'dong_het_viec', 'Đóng hết việc', ListChecks, 'Thẻ vào cột thì mọi việc còn mở được đánh dấu xong')}
            <label className="flex items-center gap-1.5"><Factory className="size-3.5 text-slate-400" aria-hidden /><span className="text-xs text-slate-500">Deal sang</span>
              <select value={b.dong_bo_crm || ''} disabled={!sua} onChange={(e) => doi(i, 'dong_bo_crm', e.target.value || null)}
                aria-label={`Deal sang giai đoạn khi thẻ vào ${b.ten}`} className="o-nhap !h-9 !w-auto text-xs">
                <option value="">— không —</option>
                {b.dong_bo_crm && !crm.some((c) => c.ma === b.dong_bo_crm) && <option value={b.dong_bo_crm}>{b.dong_bo_crm}</option>}
                {crm.map((c) => <option key={c.ma} value={c.ma}>{c.nhom === 'khach' ? 'Khách: ' : 'Deal: '}{c.ten}</option>)}</select></label>
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex justify-end">
            <button onClick={luu} disabled={dangGui} data-huong-dan="luu-co-erp" className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button>
          </div>
        </div>)}
    </div>
  );
}
