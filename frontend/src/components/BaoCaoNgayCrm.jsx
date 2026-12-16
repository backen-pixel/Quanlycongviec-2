import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowRightLeft, CheckCircle2, ClipboardList, FilePlus2, MessageCircle, MessageSquare, Pencil, Send, Trash2, UserCheck } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { gioCuaLuc, ngayVN } from '../lib/dinhDang';
import { BaoLoi, HopThoai, Nhan } from './HuyHieu';

/** Báo cáo ngày — phần CRM (migration 150): số liệu trên phiếu, ma trận người × ngày, dòng thời gian việc trong ngày. */
const CHI_SO = [
  ['lead_moi', 'Lead mới nhận'], ['chuyen_giai_doan', 'Thẻ chuyển giai đoạn'], ['chuyen_deal', 'Chuyển Deal'], ['chot', 'Chốt'],
  ['viec_xong', 'Việc đã xong'], ['viec_qua_han', 'Việc quá hạn'], ['tin_tra_loi', 'Khách đã trả lời'],
];
const NHOM = { lead: 'Lead', deal: 'Deal', khach: 'Khách' };
const linkThe = (x) => `/modules/${x.module_ma}?record=${x.id}`;
const cong = (ngay, n) => { const d = new Date(`${ngay}T00:00:00`); d.setDate(d.getDate() + n); return d.toLocaleDateString('sv-SE'); };

function DaChot({ tamTinh }) {
  return <span className={clsx('rounded px-1.5 py-0.5 text-[10.5px] font-semibold', tamTinh ? 'bg-amber-50 text-amber-700' : 'bg-emerald-50 text-emerald-700')}>
    {tamTinh ? 'tạm tính' : 'đã chốt'}</span>;
}

function LuoiSo({ so }) {
  return (
    <dl className="grid grid-cols-2 gap-2 sm:grid-cols-4 xl:grid-cols-7">
      {CHI_SO.map(([k, t]) => (
        <div key={k} className="rounded-xl bg-slate-50 px-3 py-2">
          <dt className="text-[11.5px] text-slate-500">{t}</dt>
          <dd className={clsx('so text-[20px] font-bold', k === 'viec_qua_han' && so[k] > 0 ? 'text-rose-600' : 'text-navy-900')}>{so[k] ?? 0}</dd>
        </div>))}
    </dl>
  );
}

/** Khối "Số liệu CRM" trên phiếu: hệ thống tự đếm, tạm tính tới lúc nộp. */
export function SoLieuCrm({ crm }) {
  return (
    <section className="the overflow-hidden">
      <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1 border-b border-slate-100 px-4 py-3">
        <h3 className="font-semibold">Số liệu CRM trong ngày</h3><DaChot tamTinh={crm.tam_tinh} />
        <span className="text-[12px] text-slate-500">{crm.tam_tinh ? 'Hệ thống tự đếm tới lúc xem — chốt vào báo cáo khi bạn nộp' : 'Đã chốt (nộp lại thì tính lại)'}</span>
      </div>
      <div className="space-y-3 p-4">
        <LuoiSo so={crm} />
        <details className="group rounded-xl border border-slate-200">
          <summary className="cursor-pointer px-3 py-2 text-[13px] font-semibold text-navy-900">Thẻ đã đụng tới trong ngày ({crm.so_the ?? 0})</summary>
          {crm.the?.length ? (
            <ul className="divide-y divide-slate-100 border-t border-slate-100">{crm.the.map((x) => (
              <li key={x.id} className="flex flex-wrap items-center gap-2 px-3 py-2 text-[13px]">
                <Link to={linkThe(x)} className="min-w-0 flex-1 truncate font-medium text-accent-700 hover:underline">#{x.so} {x.tieu_de}</Link>
                {x.nhom && <Nhan mau="lam">{NHOM[x.nhom]}</Nhan>}
                <span className="text-[12px] text-slate-500">{x.giai_doan}</span>
                <span className="so text-[12px] text-slate-500">{x.so_thao_tac} thao tác · {gioCuaLuc(x.cuoi)}</span>
              </li>))}</ul>
          ) : <p className="border-t border-slate-100 px-3 py-3 text-[12.5px] text-slate-500">Chưa đụng thẻ CRM nào trong ngày.</p>}
        </details>
      </div>
    </section>
  );
}

const TRUONG = { tieu_de: 'tiêu đề', mo_ta: 'mô tả', han_chot: 'hạn chót', uu_tien: 'ưu tiên', truong: 'thông tin thêm', doi_tac_id: 'khách',
  ket_thuc_luc: 'trạng thái kết thúc', phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực' };
const SU_KIEN = {
  tao: [FilePlus2, () => 'Tạo thẻ'],
  xoa: [Trash2, () => 'Xoá thẻ'],
  chuyen: [ArrowRightLeft, (c) => `Chuyển giai đoạn: ${c.tu || '—'} → ${c.den || '—'}`],
  giao: [UserCheck, (c) => `Giao phụ trách cho ${c.phu_trach || '—'}`],
  sua: [Pencil, (c) => { const t = (c.truong || []).map((k) => TRUONG[k]).filter(Boolean); return t.length ? `Sửa ${t.join(', ')}` : 'Cập nhật thẻ'; }],
  binh_luan: [MessageSquare, (c) => `Bình luận: “${c.noi_dung}”`],
  viec_xong: [CheckCircle2, (c) => `Xong việc: ${c.viec}`],
  viec_giao: [ClipboardList, (c) => `Giao việc: ${c.viec}${c.nguoi_lam ? ` → ${c.nguoi_lam}` : ''}`],
  tin_ra: [Send, () => 'Trả lời khách qua hội thoại'],
};

/** Dòng thời gian việc trong ngày của một người (thao tác trên thẻ, bình luận, việc, tin gửi khách). */
function LichSuNgay({ congTyId, nv, ngay, so, dong, moPhieu }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    api.get('/bao-cao-ngay/crm/lich-su', { params: { cong_ty_id: congTyId, nhan_vien_id: nv.nhan_vien_id, ngay } })
      .then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [congTyId, nv.nhan_vien_id, ngay]);
  return (
    <HopThoai tieuDe={`${nv.ho_ten} · ${ngayVN(ngay)}`} moTa="Việc trong ngày, theo thời gian" dong={dong} rong="max-w-3xl"
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        {d?.bcn_id && <button onClick={() => moPhieu(d.bcn_id)} className="nut nut-chinh">Xem báo cáo</button>}</>}>
      <div className="space-y-4">
        {so && <LuoiSo so={so} />}
        <BaoLoi>{loi}</BaoLoi>
        {!d && !loi ? <div className="h-40 animate-pulse rounded-xl bg-slate-100" />
          : d && !d.su_kien.length ? <p className="py-10 text-center text-[13px] text-slate-500">Không có thao tác nào trên thẻ trong ngày này.</p>
            : d && (
              <ol className="relative space-y-3 border-l border-slate-200 pl-5">{d.su_kien.map((x, i) => {
                const [Icon, moTa] = SU_KIEN[x.loai] || [Pencil, () => x.loai];
                return (
                  <li key={i} className="relative text-[13px]">
                    <span className="absolute -left-[29px] top-0.5 flex size-[17px] items-center justify-center rounded-full bg-white ring-1 ring-slate-200"><Icon className="size-3 text-accent-700" aria-hidden /></span>
                    <div className="flex flex-wrap items-baseline gap-x-2">
                      <span className="so text-[12px] font-semibold text-slate-500">{gioCuaLuc(x.luc)}</span>
                      <span className="text-navy-900">{moTa(x.ct || {})}</span>
                    </div>
                    {(x.so || x.tieu_de) && (x.con && x.module_ma
                      ? <Link to={linkThe({ id: x.ban_ghi_id, module_ma: x.module_ma })} className="text-[12px] text-accent-700 hover:underline">{x.module} · #{x.so} {x.tieu_de}</Link>
                      : <span className="text-[12px] text-slate-500">{x.module} · #{x.so} {x.tieu_de}{!x.con && ' (đã xoá)'}</span>)}
                  </li>);
              })}</ol>)}
      </div>
    </HopThoai>
  );
}

const TT = { da_nop: ['Đã nộp', 'xanh'], nhap: ['Nháp', 'vang'], chua_co: ['Chưa nộp', 'do'] };

/** Ma trận CRM: người (trong phạm vi xem) × 7 ngày tới ngày đang chọn — đã nộp chưa và số chính. Bấm ô xem việc trong ngày.
 *  nhanVienId (267): chỉ một người — khối "7 ngày qua" trên phiếu của tôi. */
export function MaTranCrm({ congTyId, ngay, moPhieu, nhanVienId }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [mo, setMo] = useState(null);
  const tu = cong(ngay, -6);
  const [lan, setLan] = useState(0);
  useEffect(() => {
    setDs(null); setLoi('');
    api.get('/bao-cao-ngay/crm/ma-tran', { params: { cong_ty_id: congTyId, tu, den: ngay, ...(nhanVienId && { nhan_vien_id: nhanVienId }) } })
      .then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [congTyId, tu, ngay, nhanVienId, lan]);
  if (loi) return <BaoLoi thuLai={() => setLan((x) => x + 1)}>{loi}</BaoLoi>;
  if (!ds) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  if (nhanVienId && !ds.length) return null;
  const cot = ds[0]?.ngay.map((o) => o.ngay) || [];
  return (
    <div className="space-y-3">
      <p className="text-[13px] text-slate-600">{nhanVienId ? `7 ngày qua của bạn tới ${ngayVN(ngay)}.` : `Nhân viên làm CRM trong phạm vi bạn xem, 7 ngày tới ${ngayVN(ngay)}.`} Mỗi ô: lead mới · chuyển Deal · chốt · khách đã trả lời. Bấm ô để xem việc trong ngày.</p>
      <div className="the overflow-x-auto">
        <table className="w-full min-w-[960px] text-[12.5px]">
          <thead className="bg-slate-50 text-left text-[11.5px] font-semibold uppercase tracking-wide text-slate-500">
            <tr><th className="sticky left-0 bg-slate-50 px-4 py-2">Nhân viên</th>{cot.map((d) => <th key={d} className="px-2 py-2 text-center">{ngayVN(d)}</th>)}</tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {ds.map((nv) => (
              <tr key={nv.nhan_vien_id}>
                <td className="sticky left-0 bg-white px-4 py-2"><div className="font-semibold text-navy-900">{nv.ho_ten}</div>
                  <div className="text-[11.5px] text-slate-500">{nv.phong_ban || '—'}</div></td>
                {nv.ngay.map((o) => {
                  const [tt, mau] = !o.phai_bao_cao && !o.bcn_id ? ['Nghỉ', 'xam'] : TT[o.trang_thai] || TT.chua_co;
                  const s = o.so || {};
                  return (
                    <td key={o.ngay} className="p-1">
                      <button onClick={() => setMo({ nv, o })} className="w-full rounded-lg px-2 py-1.5 text-center hover:bg-accent-50"
                        aria-label={`${nv.ho_ten} ngày ${ngayVN(o.ngay)}: ${tt}, ${s.lead_moi ?? 0} lead mới, ${s.chuyen_deal ?? 0} chuyển Deal, ${s.chot ?? 0} chốt, ${s.tin_tra_loi ?? 0} khách đã trả lời`}>
                        <Nhan mau={mau} tron>{tt}</Nhan>
                        <div className="so mt-1 text-[12px] text-slate-700" title="Lead mới · Chuyển Deal · Chốt · Khách đã trả lời">
                          {s.lead_moi ?? 0} · {s.chuyen_deal ?? 0} · <b className={clsx(s.chot > 0 && 'text-emerald-700')}>{s.chot ?? 0}</b> · {s.tin_tra_loi ?? 0}
                        </div>
                      </button>
                    </td>);
                })}
              </tr>))}
            {!ds.length && <tr><td colSpan={8} className="px-4 py-10 text-center text-slate-500">Không có nhân viên làm CRM trong phạm vi bạn xem (người có mẫu báo cáo gắn CRM hoặc đang phụ trách thẻ CRM).</td></tr>}
          </tbody>
        </table>
      </div>
      {mo && <LichSuNgay congTyId={congTyId} nv={mo.nv} ngay={mo.o.ngay} so={mo.o.so} dong={() => setMo(null)}
        moPhieu={(id) => { setMo(null); moPhieu(id); }} />}
    </div>
  );
}
