/**
 * Sửa giai đoạn của module chia pipeline (CRM, 056): ba nhóm Lead / Deal / Khách hàng, mỗi nhóm là một bộ cột Kanban riêng.
 * Cờ "Tới cột này → sang Deal / Khách" đặt trên cột: thẻ tới cột đó tự sang cột đầu của pipeline đích.
 * Luật (DB kiểm lại trong luu_buoc_pipeline): bắt đầu chỉ ở Lead; Khách chỉ gồm cột Hoàn thành / Huỷ; cờ chỉ đi tiếp, không đặt ở cột huỷ.
 * 110: sửa giai đoạn của MỘT pipeline (mặc định hoặc theo công ty / khu vực). Mã chuẩn nối giai đoạn giữa các pipeline
 * (đổi khu vực của thẻ, luồng, KPI): giai đoạn mới tự lấy mã từ tên, sửa được.
 * 241: cờ giai đoạn dưới mỗi dòng — Bắt đặt hạn, Tự mở lịch hẹn, Cho trả về (Deal / Khách), Tính doanh thu (Deal / Khách).
 */
import { useState } from 'react';
import clsx from 'clsx';
import { AlarmClock, ArrowDown, ArrowRight, ArrowUp, CalendarPlus, ChevronRight, Factory, GripVertical, Loader2, Plus, RotateCcw, Trash2 } from 'lucide-react';
import { MAU_GD, mauGd } from '../../../lib/mauGiaiDoan';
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
// cờ bật / tắt của giai đoạn (241): [khoá, nhãn, biểu tượng, gợi ý, chỉ Deal / Khách]
const CO_BUOC = [
  ['bat_han', 'Bắt hạn', AlarmClock, 'Thẻ phải có hạn chót mới vào được giai đoạn này (chuyển vào sẽ hỏi hạn)', false],
  ['tao_lich_hen', 'Tự mở lịch hẹn', CalendarPlus, 'Vào giai đoạn này thì tự mở form tạo lịch hẹn của thẻ', false],
  ['cho_tra_ve', 'Cho trả về', RotateCcw, 'Từ giai đoạn này được trả thẻ về pipeline trước (Deal → Lead, Khách → Deal)', true],
  // 260: chỉ giai đoạn Deal — deal vào cột này phải bàn giao cho xưởng (chọn xưởng, phân loại, ngày lắp)
  ['tao_san_xuat', 'Bàn giao Sản xuất', Factory, 'Deal vào cột này phải bàn giao cho xưởng: chọn công ty xưởng, phân loại, ngày lắp — tạo thẻ Sản xuất kèm hạng mục (không giá)', 'deal'],
];
export const DOANH_THU = { du_kien: 'Dự kiến', da_ky: 'Đã ký', hoan_thanh: 'Hoàn thành' };

const maTu = (ten) => ten.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase()
  .replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '').slice(0, 40);

export default function SuaPipeline({ pipeline, module: m, buoc, dong, xong }) {
  const [ds, setDs] = useState(() => buoc.map(({ id, ten, loai, nhom, chuyen_sang, ma_chuan, bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat }) => ({ id, ten, loai, nhom: nhom || 'lead',
    chuyen_sang: chuyen_sang || null, ma_chuan: ma_chuan || '', bat_han: !!bat_han, tao_lich_hen: !!tao_lich_hen, cho_tra_ve: !!cho_tra_ve, doanh_thu: doanh_thu || null, mau: mau || null,
    tao_san_xuat: !!tao_san_xuat })));
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const [tab, setTab] = useState('lead');
  const [hienMa, setHienMa] = useState(false);   // mã chuẩn là phần nâng cao: tự lấy từ tên, ít khi cần sửa
  const nhomCua = (n) => ds.filter((b) => b.nhom === n);
  // giữ ds luôn xếp Lead → Deal → Khách (DB yêu cầu); thao tác trong một nhóm rồi ghép lại
  const datNhom = (n, moi) => setDs(PIPELINE.flatMap(([k]) => (k === n ? moi : nhomCua(k))));
  const doi = (n, i, k, v) => datNhom(n, nhomCua(n).map((b, j) => (j === i ? { ...b, [k]: v, ...(k === 'loai' && v === 'huy' && { chuyen_sang: null }) } : b)));
  const doiCho = (n, i, j) => { const s = [...nhomCua(n)]; if (j < 0 || j >= s.length) return; [s[i], s[j]] = [s[j], s[i]]; datNhom(n, s); };
  // kéo thả (chuột): dời giai đoạn i tới chỗ j trong cùng pipeline; thả lên nút pipeline khác = chuyển sang cuối pipeline đó
  const [keo, setKeo] = useState(null);   // { n, i } đang kéo
  const [toi, setToi] = useState(null);   // { n, i } chỗ sẽ thả (i = null: nút pipeline)
  const doi_ = (n, i, j) => { const s = [...nhomCua(n)]; const [x] = s.splice(i, 1); s.splice(j > i ? j - 1 : j, 0, x); datNhom(n, s); };
  const sangNhom = (tu, i, den) => {
    const b = nhomCua(tu)[i];
    if (!b || tu === den || b.loai === 'bat_dau') return;
    // loại / cờ phải hợp pipeline đích (Khách chỉ Hoàn thành / Huỷ; cờ chỉ đi tiếp)
    const loai = LOAI_CUA[den].includes(b.loai) ? b.loai : LOAI_CUA[den][0];
    const cs = CO_CUA[den].includes(b.chuyen_sang) && loai !== 'huy' ? b.chuyen_sang : null;
    setDs(PIPELINE.flatMap(([k]) => (k === tu ? nhomCua(k).filter((_, j) => j !== i) : k === den ? [...nhomCua(k), { ...b, nhom: den, loai, chuyen_sang: cs }] : nhomCua(k))));
  };
  const keoXong = () => { setKeo(null); setToi(null); };

  async function luu() {
    setDangGui(true); setLoi('');
    try {
      await api.put(`/cai-dat-module/pipeline/${pipeline.id}`, {
        // cờ Cho trả về / Doanh thu chỉ có nghĩa ở Deal / Khách: giai đoạn bị dời sang Lead thì gửi tắt
        buoc: ds.map(({ id, ten, loai, nhom, chuyen_sang, ma_chuan, bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat }) => ({ ...(id && { id }), ten: ten.trim(), loai, nhom, chuyen_sang,
          mau, bat_han, tao_lich_hen, tao_san_xuat: nhom === 'deal' && loai !== 'huy' && !!tao_san_xuat, cho_tra_ve: nhom !== 'lead' && cho_tra_ve, doanh_thu: nhom !== 'lead' ? doanh_thu : null,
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
                onDragOver={(e) => { if (keo && keo.n !== n) { e.preventDefault(); setToi({ n, i: null }); } }}
                onDragLeave={() => setToi((x) => (x?.n === n && x.i === null ? null : x))}
                onDrop={(e) => { e.preventDefault(); if (keo) { sangNhom(keo.n, keo.i, n); setTab(n); } keoXong(); }}
                title={keo && keo.n !== n ? `Thả vào đây để chuyển sang pipeline ${ten}` : undefined}
                className={clsx('flex h-10 items-center gap-2 rounded-xl border px-4 text-[13px] font-semibold transition',
                  toi?.n === n && toi.i === null ? 'border-accent-600 bg-accent-100 text-accent-700 ring-2 ring-accent-600/30'
                    : tab === n ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:border-slate-300')}>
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
                  <li key={b.id || `moi-${n}-${i}`}
                    onDragOver={(e) => { if (keo?.n === n) { e.preventDefault(); const r = e.currentTarget.getBoundingClientRect(); setToi({ n, i: e.clientY > r.top + r.height / 2 ? i + 1 : i }); } }}
                    onDrop={(e) => { e.preventDefault(); if (keo?.n === n && toi?.n === n && toi.i !== null) doi_(n, keo.i, toi.i); keoXong(); }}
                    className={clsx('relative px-3 py-2.5 transition-colors', keo?.n === n && keo.i === i && 'bg-accent-50/60 opacity-60',
                      toi?.n === n && toi.i === i && keo?.i !== i && 'before:absolute before:inset-x-3 before:-top-px before:h-0.5 before:rounded-full before:bg-accent-600',
                      toi?.n === n && toi.i === i + 1 && i === dsN.length - 1 && 'after:absolute after:inset-x-3 after:-bottom-px after:h-0.5 after:rounded-full after:bg-accent-600')}>
                    <div className="flex flex-wrap items-center gap-2 sm:flex-nowrap">
                      {/* tay nắm kéo: chỉ chuột; bàn phím / cảm ứng dùng nút Lên / Xuống */}
                      <span draggable={b.loai !== 'bat_dau' || n === 'lead'} onDragStart={(e) => { e.dataTransfer.effectAllowed = 'move'; e.dataTransfer.setData('text/plain', b.ten || ''); setKeo({ n, i }); }}
                        onDragEnd={keoXong} title="Kéo để đổi thứ tự (thả lên nút pipeline khác để chuyển pipeline)"
                        className="flex size-7 shrink-0 cursor-grab items-center justify-center rounded text-slate-400 hover:bg-slate-100 hover:text-slate-600 active:cursor-grabbing max-sm:hidden" aria-hidden>
                        <GripVertical className="size-4" /></span>
                      <span className="so w-5 shrink-0 text-center text-xs text-slate-400">{i + 1}</span>
                      <span className={clsx('size-2.5 shrink-0 rounded-full', !mauGd(b) && CHAM_LOAI[b.loai])} style={mauGd(b) ? { backgroundColor: mauGd(b) } : undefined} aria-hidden />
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
                    {/* 241: cờ giai đoạn — nút bật / tắt nhỏ; Cho trả về và Doanh thu chỉ ở Deal / Khách */}
                    <div className="ml-[3.25rem] mt-1.5 flex flex-wrap items-center gap-1.5 sm:ml-[5.25rem]">
                      {CO_BUOC.filter(([k, , , , chiSau]) => (!chiSau || (chiSau === 'deal' ? n === 'deal' : n !== 'lead')) && !(k === 'tao_san_xuat' && b.loai === 'huy')).map(([k, nhan, Icon, goiY]) => (
                        <button key={k} type="button" aria-pressed={b[k]} onClick={() => doi(n, i, k, !b[k])} title={goiY}
                          className={clsx('flex h-9 items-center gap-1 rounded-lg border px-2.5 text-xs font-semibold transition',
                            b[k] ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-dashed border-slate-300 text-slate-500 hover:border-accent-600 hover:text-accent-700')}>
                          <Icon className="size-3.5" aria-hidden />{nhan}</button>))}
                      {n !== 'lead' && (
                        <select value={b.doanh_thu || ''} onChange={(e) => doi(n, i, 'doanh_thu', e.target.value || null)} title="Thẻ ở giai đoạn này tính vào doanh thu nào của báo cáo"
                          aria-label={`Tính doanh thu của giai đoạn ${i + 1}`} className="o-nhap !h-9 !w-auto text-xs">
                          <option value="">Doanh thu: —</option>
                          {Object.entries(DOANH_THU).map(([k, t]) => <option key={k} value={k}>Doanh thu: {t}</option>)}</select>)}
                      {/* 259: màu cột trên Kanban — bỏ chọn = theo loại giai đoạn */}
                      <span className="ml-1 flex items-center gap-1" role="group" aria-label={`Màu giai đoạn ${i + 1}`}>
                        <span className="text-xs text-slate-500">Màu</span>
                        {MAU_GD.map(([k, t, hex]) => (
                          <button key={k} type="button" aria-pressed={b.mau === k} onClick={() => doi(n, i, 'mau', b.mau === k ? null : k)} title={b.mau === k ? `${t} — bấm để bỏ` : t}
                            aria-label={`Màu ${t}`} className={clsx('size-5 rounded-full border-2 transition hover:scale-110', b.mau === k ? 'border-slate-900 ring-2 ring-white' : 'border-white shadow-sm')}
                            style={{ backgroundColor: hex }} />))}
                      </span>
                    </div>
                    {hienMa && (
                      <label className="ml-[3.25rem] mt-1.5 flex items-center gap-2 text-xs text-slate-500 sm:ml-[5.25rem]">Mã chuẩn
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
                  <button type="button" onClick={() => datNhom(n, [...dsN, { ten: '', loai: n === 'khach' ? 'thang' : 'thuong', nhom: n, chuyen_sang: null, ma_chuan: '', bat_han: false, tao_lich_hen: false, cho_tra_ve: false, doanh_thu: null }])}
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
