/**
 * Sửa giai đoạn của module chia pipeline (CRM, 056): ba nhóm Lead / Deal / Khách hàng, mỗi nhóm là một bộ cột Kanban riêng.
 * Cờ "Tới cột này → sang Deal / Khách" đặt trên cột: thẻ tới cột đó tự sang cột đầu của pipeline đích.
 * Luật (DB kiểm lại trong luu_buoc_pipeline): bắt đầu chỉ ở Lead; Khách chỉ gồm cột Hoàn thành / Huỷ; cờ chỉ đi tiếp, không đặt ở cột huỷ.
 * 110: sửa giai đoạn của MỘT pipeline (mặc định hoặc theo công ty / khu vực). Mã chuẩn nối giai đoạn giữa các pipeline
 * (đổi khu vực của thẻ, luồng, KPI): giai đoạn mới tự lấy mã từ tên, sửa được.
 */
import { useState } from 'react';
import clsx from 'clsx';
import { ArrowDown, ArrowUp, Loader2, Plus, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { PIPELINE, TEN_PIPELINE } from '../../../lib/module';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { LOAI_BUOC } from '../../luong/mau';

const LOAI_CUA = { lead: ['bat_dau', 'thuong', 'thang', 'huy'], deal: ['thuong', 'thang', 'huy'], khach: ['thang', 'huy'] };
const CO_CUA = { lead: ['deal', 'khach'], deal: ['khach'], khach: [] };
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
    <HopThoai tieuDe={`Sửa pipeline ${m.ten}${pipeline.cong_ty_id ? ` · ${pipeline.ten}` : ''}`} rong="max-w-4xl" dong={dong}
      moTa="Một thẻ đi suốt ba pipeline. Bỏ một giai đoạn là ngừng dùng, thẻ cũ và luồng đang trỏ tới vẫn giữ. Luồng và KPI nhận giai đoạn theo mã chuẩn."
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dangGui || ds.some((b) => !b.ten.trim() || (b.ma_chuan && !/^[a-z0-9_]{1,40}$/.test(b.ma_chuan)))} className="nut nut-chinh">
          {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu pipeline</button></>}>
      <div className="space-y-6">
        {PIPELINE.map(([n, ten]) => {
          const dsN = nhomCua(n);
          return (
            <section key={n} aria-label={`Pipeline ${ten}`}>
              <h3 className="font-semibold">Pipeline {ten}</h3>
              <p className="mb-2 text-[13px] text-slate-500">{MO_TA[n]}</p>
              <ol className="space-y-2">
                {dsN.map((b, i) => (
                  <li key={b.id || `moi-${n}-${i}`} className="flex flex-wrap items-center gap-2 sm:flex-nowrap">
                    <input value={b.ten} onChange={(e) => doi(n, i, 'ten', e.target.value)} maxLength={120}
                      className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" aria-label={`Tên giai đoạn ${i + 1} của ${ten}`} />
                    <input value={b.ma_chuan} onChange={(e) => doi(n, i, 'ma_chuan', e.target.value.toLowerCase())} maxLength={40}
                      placeholder={maTu(b.ten) || 'ma_chuan'} title="Mã chuẩn: a–z, số, _. Giai đoạn cùng mã ở pipeline khác được coi là một"
                      className="o-nhap !h-9 !w-36 font-mono text-[12px]" aria-label={`Mã chuẩn giai đoạn ${i + 1} của ${ten}`} />
                    <select value={b.loai} onChange={(e) => doi(n, i, 'loai', e.target.value)} className="o-nhap !h-9 !w-32 text-[13px]" aria-label="Loại giai đoạn">
                      {LOAI_CUA[n].map((k) => <option key={k} value={k}>{LOAI_BUOC[k]}</option>)}</select>
                    <select value={b.chuyen_sang || ''} onChange={(e) => doi(n, i, 'chuyen_sang', e.target.value || null)}
                      disabled={!CO_CUA[n].length || b.loai === 'huy'} title="Thẻ tới cột này thì tự sang cột đầu của pipeline đích"
                      className={clsx('o-nhap !h-9 !w-40 text-[13px]', b.chuyen_sang && 'border-accent-600 text-accent-700')} aria-label="Cờ chuyển đổi">
                      <option value="">Không chuyển</option>
                      {CO_CUA[n].map((k) => <option key={k} value={k}>Tới đây → {TEN_PIPELINE[k]}</option>)}</select>
                    <span className="flex">
                      <button type="button" onClick={() => doiCho(n, i, i - 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Lên"><ArrowUp className="size-4" /></button>
                      <button type="button" onClick={() => doiCho(n, i, i + 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Xuống"><ArrowDown className="size-4" /></button>
                      <button type="button" onClick={() => datNhom(n, dsN.filter((_, j) => j !== i))} disabled={b.loai === 'bat_dau'}
                        className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600 disabled:opacity-30" aria-label="Bỏ giai đoạn"><X className="size-4" /></button>
                    </span>
                  </li>
                ))}
                {!dsN.length && <li className="rounded-lg border border-dashed border-slate-300 px-3 py-3 text-[13px] text-slate-500">Chưa có giai đoạn.</li>}
              </ol>
              {ds.length < 30 && <button type="button" onClick={() => datNhom(n, [...dsN, { ten: '', loai: n === 'khach' ? 'thang' : 'thuong', nhom: n, chuyen_sang: null, ma_chuan: '' }])}
                className="nut nut-phu mt-2 !h-9"><Plus className="size-4" aria-hidden />Thêm giai đoạn {ten}</button>}
            </section>
          );
        })}
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}
