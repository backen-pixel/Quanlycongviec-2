/**
 * Sửa giai đoạn của module chia pipeline (CRM, 056): ba nhóm Lead / Deal / Khách hàng, mỗi nhóm là một bộ cột Kanban riêng.
 * Cờ "Tới cột này → sang Deal / Khách" đặt trên cột: thẻ tới cột đó tự sang cột đầu của pipeline đích.
 * Luật (DB kiểm lại trong luu_buoc_pipeline): bắt đầu chỉ ở Lead; Khách chỉ gồm cột Hoàn thành / Huỷ; cờ chỉ đi tiếp, không đặt ở cột huỷ.
 * 110: sửa giai đoạn của MỘT pipeline (mặc định hoặc theo công ty / khu vực). Mã chuẩn nối giai đoạn giữa các pipeline
 * (đổi khu vực của thẻ, luồng, KPI): giai đoạn mới tự lấy mã từ tên, sửa được.
 */
import { useState } from 'react';
import clsx from 'clsx';
import { ArrowDown, ArrowRight, ArrowUp, ChevronRight, Loader2, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { PIPELINE, TEN_PIPELINE } from '../../../lib/module';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { LOAI_BUOC } from '../../luong/mau';

const LOAI_CUA = { lead: ['bat_dau', 'thuong', 'thang', 'huy'], deal: ['thuong', 'thang', 'huy'], khach: ['thang', 'huy'] };
const CO_CUA = { lead: ['deal', 'khach'], deal: ['khach'], khach: [] };
// cùng màu chấm với danh sách giai đoạn ở TabCaiDat
const CHAM_LOAI = { bat_dau: 'bg-accent-600', thuong: 'bg-amber-500', thang: 'bg-emerald-500', huy: 'bg-slate-500' };
const MO_TA = {
  lead: 'Khách mới vào. Đặt cờ ở cột "Chuyển Deal" để thẻ tới đó tự sang Deal.',
  deal: 'Đang báo giá, thương lượng. Cờ ở cột chốt để thẻ thắng tự thành Khách hàng.',
  khach: 'Khách đã chốt. Chỉ gồm cột Hoàn thành hoặc Huỷ; đi giữa các cột vẫn giữ ngày chốt.',
};

// "Chốt hợp đồng" → "chot_hop_dong"
const maTu = (ten) => ten.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase()
  .replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '').slice(0, 40);

export default function SuaPipeline({ pipeline, module: m, buoc, dong, xong }) {
  const [ds, setDs] = useState(() => buoc.map(({ id, ten, loai, nhom, chuyen_sang, ma_chuan }) => ({ id, ten, loai, nhom: nhom || 'lead', chuyen_sang: chuyen_sang || null, ma_chuan: ma_chuan || '' })));
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const [tab, setTab] = useState('lead');
  const [hienMa, setHienMa] = useState(false);   // mã chuẩn là phần nâng cao: tự lấy từ tên, ít khi cần sửa
  const nhomCua = (n) => ds.filter((b) => b.nhom === n);
  // giữ ds luôn xếp Lead → Deal → Khách (DB yêu cầu); thao tác trong một nhóm rồi ghép lại
  const datNhom = (n, moi) => setDs(PIPELINE.flatMap(([k]) => (k === n ? moi : nhomCua(k))));
  const doi = (n, i, k, v) => datNhom(n, nhomCua(n).map((b, j) => (j === i ? { ...b, [k]: v, ...(k === 'loai' && v === 'huy' && { chuyen_sang: null }) } : b)));
  const doiCho = (n, i, j) => { const s = [...nhomCua(n)]; if (j < 0 || j >= s.length) return; [s[i], s[j]] = [s[j], s[i]]; datNhom(n, s); };

  async function luu() {
    setDangGui(true); setLoi('');
    try {
      await api.put(`/cai-dat-module/pipeline/${pipeline.id}`, {
        buoc: ds.map(({ id, ten, loai, nhom, chuyen_sang, ma_chuan }) => ({ ...(id && { id }), ten: ten.trim(), loai, nhom, chuyen_sang,
          ...((ma_chuan || maTu(ten)) && { ma_chuan: ma_chuan || maTu(ten) }) })) });
      xong();
    } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }

  return (
    <HopThoai tieuDe={`Sửa pipeline ${m.ten}${pipeline.cong_ty_id ? ` · ${pipeline.ten}` : ''}`} rong="max-w-3xl" dong={dong}
      moTa="Một thẻ đi suốt ba pipeline. Bỏ một giai đoạn là ngừng dùng — thẻ cũ và luồng đang trỏ tới vẫn giữ."
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dangGui || ds.some((b) => !b.ten.trim() || (b.ma_chuan && !/^[a-z0-9_]{1,40}$/.test(b.ma_chuan)))} className="nut nut-chinh">
          {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu pipeline</button></>}>
      <div className="space-y-4">
        {/* luồng ba pipeline: bấm để sửa từng pipeline, mũi tên = có cột cờ chuyển sang pipeline kế */}
        <div className="flex flex-wrap items-center gap-1.5" role="tablist" aria-label="Pipeline">
          {PIPELINE.map(([n, ten], k) => (
            <span key={n} className="flex items-center gap-1.5">
              {k > 0 && <ChevronRight className={clsx('size-4', ds.some((b) => b.chuyen_sang === n) ? 'text-accent-600' : 'text-slate-300')} aria-hidden />}
              <button type="button" role="tab" aria-selected={tab === n} onClick={() => setTab(n)}
                className={clsx('flex h-10 items-center gap-2 rounded-xl border px-4 text-[13px] font-semibold transition',
                  tab === n ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:border-slate-300')}>
                {ten}<span className="so rounded-full bg-white/80 px-1.5 text-xs font-medium text-slate-500">{nhomCua(n).length}</span></button>
            </span>))}
        </div>
        {PIPELINE.filter(([n]) => n === tab).map(([n, ten]) => {
          const dsN = nhomCua(n);
          return (
            <section key={n} aria-label={`Pipeline ${ten}`} className="rounded-xl border border-slate-200">
              <p className="border-b border-slate-100 px-4 py-2.5 text-[13px] text-slate-500">{MO_TA[n]}</p>
              <ol className="divide-y divide-slate-100">
                {dsN.map((b, i) => (
                  <li key={b.id || `moi-${n}-${i}`} className="px-3 py-2.5">
                    <div className="flex flex-wrap items-center gap-2 sm:flex-nowrap">
                      <span className="so w-5 shrink-0 text-center text-xs text-slate-400">{i + 1}</span>
                      <span className={clsx('size-2.5 shrink-0 rounded-full', CHAM_LOAI[b.loai])} aria-hidden />
                      <input value={b.ten} onChange={(e) => doi(n, i, 'ten', e.target.value)} maxLength={120} placeholder="Tên giai đoạn"
                        className={clsx('o-nhap !h-9 min-w-0 flex-1 basis-40 text-[13px]', !b.ten.trim() && 'border-rose-300')} aria-label={`Tên giai đoạn ${i + 1} của ${ten}`} />
                      <select value={b.loai} onChange={(e) => doi(n, i, 'loai', e.target.value)} className="o-nhap !h-9 !w-32 text-[13px]" aria-label={`Loại giai đoạn ${i + 1}`}>
                        {LOAI_CUA[n].map((k) => <option key={k} value={k}>{LOAI_BUOC[k]}</option>)}</select>
                      {/* cờ chuyển: một nút bật / tắt cho mỗi pipeline đích (Lead có thể → Deal hoặc → Khách) */}
                      {CO_CUA[n].filter((k) => n !== 'lead' || k === 'deal' || b.chuyen_sang === k).map((k) => (
                        <button key={k} type="button" disabled={b.loai === 'huy'} aria-pressed={b.chuyen_sang === k}
                          onClick={() => doi(n, i, 'chuyen_sang', b.chuyen_sang === k ? null : k)}
                          title={b.loai === 'huy' ? 'Cột huỷ không đặt cờ chuyển' : `Thẻ tới cột này tự sang cột đầu pipeline ${TEN_PIPELINE[k]}`}
                          className={clsx('flex h-9 shrink-0 items-center gap-1 rounded-lg border px-2.5 text-xs font-semibold transition disabled:opacity-30',
                            b.chuyen_sang === k ? 'border-accent-600 bg-accent-600 text-white' : 'border-dashed border-slate-300 text-slate-500 hover:border-accent-600 hover:text-accent-700')}>
                          <ArrowRight className="size-3.5" aria-hidden />{TEN_PIPELINE[k]}</button>))}
                      <span className="ml-auto flex shrink-0">
                        <button type="button" onClick={() => doiCho(n, i, i - 1)} disabled={i === 0} className="rounded p-2 text-slate-500 hover:bg-slate-100 disabled:opacity-30" aria-label="Lên" title="Lên"><ArrowUp className="size-4" /></button>
                        <button type="button" onClick={() => doiCho(n, i, i + 1)} disabled={i === dsN.length - 1} className="rounded p-2 text-slate-500 hover:bg-slate-100 disabled:opacity-30" aria-label="Xuống" title="Xuống"><ArrowDown className="size-4" /></button>
                        <button type="button" onClick={() => datNhom(n, dsN.filter((_, j) => j !== i))} disabled={b.loai === 'bat_dau'}
                          className="rounded p-2 text-slate-500 hover:bg-rose-50 hover:text-rose-600 disabled:opacity-30" aria-label="Bỏ giai đoạn"
                          title={b.loai === 'bat_dau' ? 'Không bỏ được cột bắt đầu' : 'Bỏ giai đoạn (ngừng dùng)'}><Trash2 className="size-4" /></button>
                      </span>
                    </div>
                    {hienMa && (
                      <label className="ml-[3.25rem] mt-1.5 flex items-center gap-2 text-xs text-slate-500">Mã chuẩn
                        <input value={b.ma_chuan} onChange={(e) => doi(n, i, 'ma_chuan', e.target.value.toLowerCase())} maxLength={40}
                          placeholder={maTu(b.ten) || 'ma_chuan'} title="a–z, số, _. Giai đoạn cùng mã ở pipeline khác được coi là một"
                          className={clsx('o-nhap !h-8 !w-48 font-mono text-xs', b.ma_chuan && !/^[a-z0-9_]{1,40}$/.test(b.ma_chuan) && 'border-rose-400')}
                          aria-label={`Mã chuẩn giai đoạn ${i + 1} của ${ten}`} /></label>)}
                  </li>
                ))}
                {!dsN.length && <li className="px-4 py-6 text-center text-[13px] text-slate-500">Chưa có giai đoạn. Bấm "Thêm giai đoạn" bên dưới.</li>}
              </ol>
              {ds.length < 30 && (
                <div className="border-t border-slate-100 px-3 py-2.5">
                  <button type="button" onClick={() => datNhom(n, [...dsN, { ten: '', loai: n === 'khach' ? 'thang' : 'thuong', nhom: n, chuyen_sang: null, ma_chuan: '' }])}
                    className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Thêm giai đoạn {ten}</button>
                </div>)}
            </section>
          );
        })}
        <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-500">
          {['bat_dau', 'thuong', 'thang', 'huy'].map((k) => (
            <span key={k} className="flex items-center gap-1.5"><span className={clsx('size-2 rounded-full', CHAM_LOAI[k])} aria-hidden />{LOAI_BUOC[k]}</span>))}
          <label className="ml-auto flex items-center gap-2"><input type="checkbox" checked={hienMa} onChange={(e) => setHienMa(e.target.checked)} className="size-4 accent-accent-600" />
            Hiện mã chuẩn (nâng cao)</label>
        </div>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}
