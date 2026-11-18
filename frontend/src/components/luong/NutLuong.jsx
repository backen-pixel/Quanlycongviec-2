import { createContext, useContext } from 'react';
import clsx from 'clsx';
import { Handle, Position } from '@xyflow/react';
import { AlertTriangle, Mail } from 'lucide-react';
import { CHAM_BUOC, DON_VI_CHO, GIAY_NOTE, MAU, NUT_LOGIC, UU_TIEN_LUONG, iconModule, moTaDieuKien, nhanhMoi } from './mau';

/** Canvas đưa xuống: danh mục module, lỗi theo nút, vai trò, hàm sửa cấu hình, chế độ chỉ đọc. */
export const LuongCtx = createContext(null);

function Vo({ chon, loi, vien, children, rong = 'w-64' }) {
  return (
    <div className={clsx('rounded-2xl border-2 bg-white shadow-[0_4px_14px_-4px_rgba(15,23,42,.18)] transition-shadow', rong,
      loi?.length ? 'border-rose-400 ring-4 ring-rose-100' : chon ? clsx(vien, 'ring-4 ring-accent-100') : 'border-white hover:border-slate-200')}>
      {children}
      {!!loi?.length && (
        <div className="flex gap-1.5 rounded-b-2xl border-t border-rose-100 bg-rose-50 px-3 py-2 text-[11px] text-rose-700">
          <AlertTriangle className="mt-px size-3.5 shrink-0" aria-hidden /><span>{loi.join(' · ')}</span>
        </div>
      )}
    </div>
  );
}

function Dau({ Icon, mau, ten, phu }) {
  return (
    <div className="flex items-center gap-2.5 px-3 pb-2 pt-3">
      <span className={clsx('flex size-7 shrink-0 items-center justify-center rounded-lg text-white', mau)}><Icon className="size-4" aria-hidden /></span>
      <div className="min-w-0"><div className="truncate text-[13px] font-semibold text-navy-900">{ten}</div>
        {phu && <div className="truncate text-[10.5px] font-semibold uppercase tracking-wide text-slate-400">{phu}</div>}</div>
    </div>
  );
}

const CongVao = () => <Handle type="target" position={Position.Left} className="cong" style={{ top: 26 }} />;
const CongRa = ({ id, mau }) => <Handle type="source" position={Position.Right} id={id} className="cong" style={mau ? { background: mau } : undefined} />;

function NutModule({ id, data, selected }) {
  const { modules, loi } = useContext(LuongCtx);
  const m = modules[data.module_id];
  const mau = MAU[m?.mau] || MAU.xam;
  const Icon = iconModule(m);
  return (
    <Vo chon={selected} loi={loi[id]} vien={mau.vien}>
      <CongVao />
      <Dau Icon={Icon} mau={mau.dam} ten={m?.ten || 'Module không còn dùng'} phu={m ? (m.co_san ? 'Module' : 'Module tự tạo') : 'Chọn lại module'} />
      <ul className="space-y-1 px-2 pb-2.5">
        {(m?.buoc || []).map((b) => (
          <li key={b.id} className={clsx('relative flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-[12px]', mau.nhat, b.loai === 'huy' && 'opacity-60')}>
            <span className={clsx('size-1.5 shrink-0 rounded-full', CHAM_BUOC[b.loai])} aria-hidden />
            <span className="truncate text-slate-700">{b.ten}</span>
            <CongRa id={b.id} mau={mau.hex} />
          </li>
        ))}
      </ul>
    </Vo>
  );
}

function NutReNhanh({ id, data, selected }) {
  const { loi } = useContext(LuongCtx);
  const k = NUT_LOGIC.re_nhanh;
  return (
    <Vo chon={selected} loi={loi[id]} vien={k.vien} rong="w-64">
      <CongVao />
      <Dau Icon={k.icon} mau={k.mau} ten={k.ten} phu="Logic" />
      <ul className="space-y-1 px-2 pb-2.5 text-[12px]">
        {(data.cau_hinh?.nhanh || []).map(nhanhMoi).map((b, i) => (
          <li key={b.id} className="relative rounded-lg bg-amber-50 px-2.5 py-1.5 text-slate-700">
            <b className="text-amber-700">{i ? 'Hoặc nếu' : 'Nếu'}</b>{' '}
            {b.dieu_kien.map((d, j) => (
              <span key={j}>{j > 0 && <b className="text-amber-700"> {b.ket_hop === 'hoac' ? 'hoặc' : 'và'} </b>}
                {moTaDieuKien(d)}</span>))}
            <CongRa id={b.id} mau="#f59e0b" />
          </li>
        ))}
        <li className="relative rounded-lg bg-slate-50 px-2.5 py-1.5 text-slate-500">Còn lại<CongRa id="con_lai" /></li>
      </ul>
    </Vo>
  );
}

function NutDuyet({ id, data, selected }) {
  const { loi, tenVaiTro } = useContext(LuongCtx);
  const k = NUT_LOGIC.duyet;
  return (
    <Vo chon={selected} loi={loi[id]} vien={k.vien} rong="w-56">
      <CongVao />
      <Dau Icon={k.icon} mau={k.mau} ten={k.ten} phu={data.cau_hinh?.vai_tro ? tenVaiTro(data.cau_hinh.vai_tro) : 'Chưa chọn người duyệt'} />
      <ul className="space-y-1 px-2 pb-2.5 text-[12px]">
        <li className="relative rounded-lg bg-emerald-50 px-2.5 py-1.5 font-semibold text-emerald-700">Đồng ý<CongRa id="dong_y" mau="#10b981" /></li>
        <li className="relative rounded-lg bg-rose-50 px-2.5 py-1.5 font-semibold text-rose-700">Từ chối<CongRa id="tu_choi" mau="#f43f5e" /></li>
      </ul>
    </Vo>
  );
}

function NutThongBao({ id, data, selected }) {
  const { loi, tenVaiTro } = useContext(LuongCtx);
  const k = NUT_LOGIC.thong_bao;
  const g = data.cau_hinh?.gui_cho || '';
  const nguoiNhan = g === 'nguoi_phu_trach' ? 'Người phụ trách' : g.startsWith('vai_tro:') ? tenVaiTro(g.slice(8)) : 'Chưa chọn';
  return (
    <Vo chon={selected} loi={loi[id]} vien={k.vien} rong="w-56">
      <CongVao />
      <Dau Icon={k.icon} mau={k.mau} ten={k.ten} phu={`Gửi: ${nguoiNhan}`} />
      {data.cau_hinh?.kenh_email && <div className="mx-2 mb-1 flex items-center gap-1 text-[11px] font-semibold text-sky-700"><Mail className="size-3" aria-hidden />Kèm email</div>}
      <div className="relative mx-2 mb-2.5 line-clamp-2 rounded-lg bg-sky-50 px-2.5 py-1.5 text-[12px] text-slate-600">
        {data.cau_hinh?.noi_dung || 'Chưa có nội dung'}<CongRa id="ra" mau="#0ea5e9" />
      </div>
    </Vo>
  );
}

function NutCho({ id, data, selected }) {
  const { loi } = useContext(LuongCtx);
  const k = NUT_LOGIC.cho;
  const c = data.cau_hinh || {};
  const donVi = Object.fromEntries(DON_VI_CHO)[c.don_vi] || 'ngày';
  return (
    <Vo chon={selected} loi={loi[id]} vien={k.vien} rong="w-56">
      <CongVao />
      <Dau Icon={k.icon} mau={k.mau} ten={k.ten} phu={c.bo_neu_ket_thuc === false ? 'Chạy cả khi việc đã kết thúc' : 'Bỏ nếu việc đã kết thúc'} />
      <div className="relative mx-2 mb-2.5 rounded-lg bg-teal-50 px-2.5 py-1.5 text-[12px] font-semibold text-teal-800">
        {c.kieu === 'truoc_han' ? `${c.so || '…'} ngày trước hạn chót (8:00)` : `Chờ ${c.so || '…'} ${donVi}`}<CongRa id="ra" mau="#14b8a6" />
      </div>
    </Vo>
  );
}

function NutCapNhat({ id, data, selected }) {
  const { loi, tenVaiTro } = useContext(LuongCtx);
  const k = NUT_LOGIC.cap_nhat;
  const c = data.cau_hinh || {};
  const doi = [
    c.uu_tien && `Ưu tiên → ${Object.fromEntries(UU_TIEN_LUONG)[c.uu_tien]}`,
    c.han_chot_sau !== '' && c.han_chot_sau != null && `Hạn chót → hôm nay + ${c.han_chot_sau} ngày`,
    c.giao_cho?.startsWith('vai_tro:') && `Giao cho ${tenVaiTro(c.giao_cho.slice(8))}`,
  ].filter(Boolean);
  return (
    <Vo chon={selected} loi={loi[id]} vien={k.vien} rong="w-60">
      <CongVao />
      <Dau Icon={k.icon} mau={k.mau} ten={k.ten} phu="Thao tác" />
      <div className="relative mx-2 mb-2.5 space-y-0.5 rounded-lg bg-indigo-50 px-2.5 py-1.5 text-[12px] text-slate-700">
        {doi.length ? doi.map((x) => <div key={x}>{x}</div>) : <div className="text-slate-400">Chưa chọn cần đổi gì</div>}
        <CongRa id="ra" mau="#6366f1" />
      </div>
    </Vo>
  );
}

function NutGhiChu({ id, data, selected }) {
  const { suaCauHinh, chiDoc } = useContext(LuongCtx);
  const c = data.cau_hinh || {};
  return (
    <div className={clsx('w-56 rounded-xl border p-3 shadow-[0_6px_14px_-6px_rgba(15,23,42,.25)]', GIAY_NOTE[c.mau] || GIAY_NOTE.vang,
      selected && 'ring-4 ring-accent-100')}>
      <textarea value={c.noi_dung || ''} readOnly={chiDoc} rows={4} placeholder="Ghi chú…" aria-label="Nội dung ghi chú"
        onChange={(e) => suaCauHinh(id, { ...c, noi_dung: e.target.value })}
        className="nodrag nowheel block w-full resize-none bg-transparent text-[13px] leading-snug text-slate-800 outline-none placeholder:text-slate-400" />
    </div>
  );
}

export const LOAI_NUT = { module: NutModule, re_nhanh: NutReNhanh, duyet: NutDuyet, thong_bao: NutThongBao, cho: NutCho, cap_nhat: NutCapNhat, ghi_chu: NutGhiChu };
