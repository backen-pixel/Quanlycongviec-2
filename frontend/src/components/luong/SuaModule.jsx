import { useState } from 'react';
import clsx from 'clsx';
import { ArrowDown, ArrowUp, Loader2, Plus, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';
import { LOAI_BUOC, MAU, TEN_MAU } from './mau';

/** Tạo / sửa module và giai đoạn. Công ty dùng module do KHỐI quyết (QuanLyKhoi, 031). Bỏ một giai đoạn = ngừng (DB giữ lại cho luồng cũ). */
export default function SuaModule({ hst, module: m, dong, xong }) {
  const [f, setF] = useState({ ten: m?.ten || '', mo_ta: m?.mo_ta || '', mau: m?.mau || 'tim' });
  const [buoc, setBuoc] = useState(m?.buoc.map(({ id, ten, loai }) => ({ id, ten, loai }))
    || [{ ten: 'Tiếp nhận', loai: 'bat_dau' }, { ten: 'Đang xử lý', loai: 'thuong' }, { ten: 'Hoàn thành', loai: 'thang' }]);
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doiBuoc = (i, k, v) => setBuoc(buoc.map((b, j) => (j === i ? { ...b, [k]: v } : b)));
  const doiCho = (i, j) => { if (j < 0 || j >= buoc.length) return; const s = [...buoc]; [s[i], s[j]] = [s[j], s[i]]; setBuoc(s); };

  async function luu() {
    setDangGui(true); setLoi('');
    try {
      const body = { he_sinh_thai_id: hst, ...f, mo_ta: f.mo_ta || null, buoc };
      if (m) await api.put(`/luong/module/${m.id}`, body); else await api.post('/luong/module', body);
      xong();
    } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }
  return (
    <HopThoai tieuDe={m ? `Sửa module ${m.ten}` : 'Tạo module tự tạo'} rong="max-w-2xl" dong={dong}
      moTa="Giai đoạn là các cột Kanban của module và là cổng ra để nối sang module khác trên canvas."
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dangGui || !f.ten.trim()} className="nut nut-chinh">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu module</button></>}>
      <div className="grid gap-4 sm:grid-cols-2">
        <label className="block"><span className="nhan-truong">Tên module *</span>
          <input autoFocus value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value })} placeholder="Bảo hành" className="o-nhap" /></label>
        <div><span className="nhan-truong">Màu</span>
          <div className="flex gap-2">{Object.keys(MAU).map((k) => (
            <button key={k} type="button" onClick={() => setF({ ...f, mau: k })} aria-label={TEN_MAU[k]} title={TEN_MAU[k]}
              className={clsx('size-9 rounded-lg ring-offset-2', MAU[k].dam, f.mau === k && 'ring-2 ring-navy-900')} />))}</div></div>
        <label className="block sm:col-span-2"><span className="nhan-truong">Mô tả</span>
          <input value={f.mo_ta} onChange={(e) => setF({ ...f, mo_ta: e.target.value })} className="o-nhap" /></label>
      </div>
      <div className="mt-5 nhan-truong">Giai đoạn (theo thứ tự)</div>
      <ol className="space-y-2">
        {buoc.map((b, i) => (
          <li key={b.id || i} className="flex items-center gap-2">
            <span className="so w-5 text-right text-[13px] text-slate-400">{i + 1}.</span>
            <input value={b.ten} onChange={(e) => doiBuoc(i, 'ten', e.target.value)} className="o-nhap !h-9 flex-1 text-[13px]" aria-label={`Tên giai đoạn ${i + 1}`} />
            <select value={b.loai} onChange={(e) => doiBuoc(i, 'loai', e.target.value)} className="o-nhap !h-9 !w-36 text-[13px]" aria-label={`Loại giai đoạn ${i + 1}`}>
              {Object.entries(LOAI_BUOC).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
            <button onClick={() => doiCho(i, i - 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Lên"><ArrowUp className="size-4" /></button>
            <button onClick={() => doiCho(i, i + 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Xuống"><ArrowDown className="size-4" /></button>
            <button onClick={() => setBuoc(buoc.filter((_, j) => j !== i))} disabled={buoc.length === 1} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label="Bỏ giai đoạn"><X className="size-4" /></button>
          </li>
        ))}
      </ol>
      {buoc.length < 30 && <button onClick={() => setBuoc([...buoc, { ten: '', loai: 'thuong' }])} className="nut nut-phu mt-3"><Plus className="size-4" aria-hidden />Thêm giai đoạn</button>}
      <p className="mt-3 text-[12px] text-slate-500">Cần đúng một giai đoạn <b>Bắt đầu</b>. Giai đoạn bỏ đi không mất hẳn — luồng đã phát hành vẫn chạy được.</p>
      <p className="mt-5 rounded bg-slate-50 px-3 py-2 text-[12px] text-slate-600">Công ty dùng module này là công ty thuộc khối có module — gán ở mục <b>Khối</b> của trang Quy trình.</p>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}
