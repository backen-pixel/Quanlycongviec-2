import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { CheckCircle2, Loader2, MapPin, Pencil, Plus, Target, Trophy, Users } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { danhMucCua, useCay } from '../../../lib/useCay';
import { BaoLoi, ChuCai, HopThoai, TheSo } from '../../HuyHieu';
import { chuCaiDau } from '../../../lib/dinhDang';
import { useAuth } from '../../../lib/auth';
import HopLoc from '../../HopLoc';
import { soDiem } from './kpi';
import { NutCsv, xuatCsv } from '../baoCao/BangNhom';

/** Thanh tiến độ điểm / mục tiêu. Màu kèm số phần trăm (không để màu tự nói). */
export function TienDo({ tiLe }) {
  if (tiLe == null) return <span className="text-slate-400">—</span>;
  return (
    <span className="flex items-center justify-end gap-2">
      <span className="hidden h-1.5 w-20 overflow-hidden rounded-full bg-slate-100 sm:block" aria-hidden>
        <span className={clsx('block h-full rounded-full', tiLe >= 100 ? 'bg-emerald-500' : 'bg-accent-600')} style={{ width: `${Math.min(100, Math.max(0, tiLe))}%` }} /></span>
      <span className={clsx('so font-semibold', tiLe >= 100 && 'text-emerald-700')}>{tiLe}%</span>
    </span>
  );
}

/** Bảng xếp hạng tháng: người / khu vực, điểm so với mục tiêu. Quản lý đặt mục tiêu ngay trên dòng. */
export default function XepHang({ congTy, module, thang, lan, quanLy, xemNguoi, doiMucTieu }) {
  const [kv, setKv] = useState('');
  const [nhom, setNhom] = useState('nguoi');
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [sua, setSua] = useState(null);       // { nhan_vien_id | khu_vuc_id, ten, diem, so_chot } | { moi: true }
  const { cay } = useCay();
  const toiId = useAuth().toi?.nhan_vien?.id; // tô dòng của chính mình như bản vẽ 12
  const dsKv = danhMucCua(cay, congTy.id).khuVuc;

  useEffect(() => {
    let bo = false;
    setD(null); setLoi('');
    api.get('/kpi/xep-hang', { params: { cong_ty_id: congTy.id, module_id: module.id, thang, ...(kv && { khu_vuc_id: kv }) } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTy.id, module.id, thang, kv, lan]);

  const tenKv = dsKv.find((x) => x.id === kv)?.ten;
  const ds = d ? d[nhom] : [];
  const datDuoc = d ? d.nguoi.filter((x) => x.ti_le >= 100).length : 0;
  const coMucTieu = d ? d.nguoi.filter((x) => x.muc_tieu_diem != null).length : 0;

  return (
    <div className="space-y-4">
      <HopLoc khoa="kpi-xep-hang" tieuDe="Bộ lọc" onXoa={() => setKv('')}
        chip={kv ? [{ khoa: 'khu_vuc', nhan: `Khu vực: ${tenKv || '…'}`, bo: () => setKv('') }] : []}>
        <label className="block"><span className="nhan-truong">Khu vực của thẻ</span>
          <select className="o-nhap w-full" value={kv} onChange={(e) => setKv(e.target.value)}>
            <option value="">Tất cả khu vực</option>
            {dsKv.map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}
          </select></label>
        <p className="text-xs text-slate-500">Lọc theo khu vực của thẻ lúc ghi điểm. Công ty đổi ở thanh trên cùng.</p>
      </HopLoc>

      {d === false && <BaoLoi>{loi}</BaoLoi>}
      {d === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {d && (
        <>
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
            <TheSo nhan="Tổng điểm" so={Number(d.tong_diem)} icon={Trophy} tong="lam" />
            <TheSo nhan="Người có điểm" so={d.nguoi.filter((x) => Number(x.diem) !== 0).length} icon={Users} tong="tim" />
            <TheSo nhan="Số chốt" so={d.nguoi.reduce((a, x) => a + x.so_chot, 0)} icon={CheckCircle2} tong="xanh" />
            <TheSo nhan="Đạt mục tiêu" so={datDuoc} icon={Target} tong="vang" phu={coMucTieu ? `trên ${coMucTieu} người có mục tiêu` : 'Chưa đặt mục tiêu'} phuMau="text-slate-500" />
          </div>
          <section className="the p-5 sm:p-6">
            <h2 className="mb-4 text-lg font-semibold">Bảng xếp hạng tháng {thang.slice(5)}/{thang.slice(0, 4)}</h2>
            <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
              <div className="inline-flex rounded-lg border border-slate-200 bg-white p-0.5" role="tablist" aria-label="Xếp hạng theo">
                {[['nguoi', 'Theo người', Users], ['khu_vuc', 'Theo khu vực', MapPin]].map(([k, t, Icon]) => (
                  <button key={k} role="tab" aria-selected={nhom === k} onClick={() => setNhom(k)}
                    className={clsx('flex items-center gap-1.5 rounded-md px-3 py-1.5 text-[13px] font-semibold', nhom === k ? 'bg-accent-600 text-white' : 'text-slate-600 hover:bg-slate-50')}>
                    <Icon className="size-4" aria-hidden />{t}</button>))}
              </div>
              <span className="flex gap-2">
                <NutCsv disabled={!ds.length} onClick={() => xuatCsv({ tenFile: `kpi-${module.ma}-xep-hang-${nhom === 'nguoi' ? 'nguoi' : 'khu-vuc'}-${thang}.csv`,
                  nhanDau: nhom === 'nguoi' ? 'Nhân viên' : 'Khu vực', ds: ds.map((x, i) => ({ ...x, hang: i + 1 })),
                  cot: [['hang', 'Hạng'], ['diem', 'Điểm'], ['muc_tieu_diem', 'Mục tiêu điểm'], ['ti_le', 'Đạt (%)'], ['so_chot', 'Chốt'], ['muc_tieu_chot', 'Mục tiêu chốt'],
                    ...(nhom === 'nguoi' ? [['so_moi', 'Mới'], ['so_deal', 'Deal'], ['so_thua', 'Thua']] : [])] })} />
                {quanLy && <button className="nut nut-phu !h-9" onClick={() => setSua({ moi: true })}><Plus className="size-4" aria-hidden />Đặt mục tiêu</button>}
              </span>
            </div>
            {!ds.length ? <p className="py-10 text-center text-[13px] text-slate-500">Tháng này chưa có điểm hay mục tiêu nào{kv ? ' ở khu vực này' : ''}.</p> : (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[620px] text-[13px]">
                  <thead><tr className="bg-slate-50 text-left [&>th]:nhan-nho [&>th]:py-3">
                    <th className="w-14 rounded-l-lg pl-3">Hạng</th><th>{nhom === 'nguoi' ? 'Nhân viên' : 'Khu vực'}</th>
                    <th className="pl-3 text-right">Điểm</th><th className="pl-3 text-right">Mục tiêu</th>
                    <th className="pl-3 text-right">Đạt</th><th className="pl-3 text-right">Chốt</th>
                    {nhom === 'nguoi' && <><th className="pl-3 text-right">Mới</th><th className="pl-3 text-right">Deal</th>
                      <th className="pl-3 text-right">Thua</th></>}
                    {quanLy && <th className="w-10" />}
                  </tr></thead>
                  <tbody className="divide-y divide-slate-100">
                    {ds.map((x, i) => (
                      <tr key={x.id || 'chua_gan'} className={clsx('hover:bg-slate-50', nhom === 'nguoi' && x.id && x.id === toiId && 'bg-accent-50/60')}>
                        <td className={clsx('so border-l-4 border-transparent py-3 pl-3 text-base font-bold', nhom === 'nguoi' && x.id && x.id === toiId && '!border-accent-600', i < 3 ? 'text-accent-600' : 'text-slate-500')}>{i + 1}</td>
                        <td className="py-3 font-semibold">{nhom === 'nguoi'
                          ? <button className="flex items-center gap-2.5 text-left hover:text-accent-700 hover:underline" onClick={() => xemNguoi(x.id)}>
                            {x.id && <ChuCai chu={chuCaiDau(x.ten)} co="ti" toi={x.id === toiId} />}{x.ten}</button> : x.ten}</td>
                        <td className="so py-3 pl-3 text-right font-semibold">{soDiem(x.diem)}</td>
                        <td className="so py-3 pl-3 text-right text-slate-500">{x.muc_tieu_diem == null ? '—' : soDiem(x.muc_tieu_diem)}</td>
                        <td className="py-3 pl-3 text-right"><TienDo tiLe={x.ti_le} /></td>
                        <td className="so py-3 pl-3 text-right">{x.so_chot}{x.muc_tieu_chot != null && <span className="text-slate-400"> / {x.muc_tieu_chot}</span>}</td>
                        {nhom === 'nguoi' && <><td className="so py-3 pl-3 text-right">{x.so_moi}</td><td className="so py-3 pl-3 text-right">{x.so_deal}</td>
                          <td className="so py-3 pl-3 text-right">{x.so_thua}</td></>}
                        {quanLy && <td className="py-3 pl-2 text-right">{x.id && (
                          <button className="rounded p-1.5 text-slate-500 hover:bg-slate-200" aria-label={`Đặt mục tiêu cho ${x.ten}`}
                            onClick={() => setSua({ [nhom === 'nguoi' ? 'nhan_vien_id' : 'khu_vuc_id']: x.id, ten: x.ten, diem: x.muc_tieu_diem, so_chot: x.muc_tieu_chot })}>
                            <Pencil className="size-4" /></button>)}</td>}
                      </tr>))}
                  </tbody>
                </table>
              </div>)}
          </section>
        </>
      )}
      {sua && <HopMucTieu dau={sua} congTy={congTy} module={module} thang={thang} dsKv={dsKv} dong={() => setSua(null)}
        xong={() => { setSua(null); doiMucTieu(); }} />}
    </div>
  );
}

/** Đặt mục tiêu tháng cho một người hoặc một khu vực. Để trống cả hai số = xoá mục tiêu. */
function HopMucTieu({ dau, congTy, module, thang, dsKv, dong, xong }) {
  const [loai, setLoai] = useState(dau.khu_vuc_id ? 'khu_vuc' : 'nguoi');
  const [ai, setAi] = useState(dau.nhan_vien_id || dau.khu_vuc_id || '');
  const [diem, setDiem] = useState(dau.diem ?? '');
  const [soChot, setSoChot] = useState(dau.so_chot ?? '');
  const [nguoi, setNguoi] = useState([]);
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => { if (dau.moi) api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoi(r.data)).catch(() => {}); }, [dau.moi, congTy.id]);
  async function luu(e) {
    e.preventDefault();
    if (!ai) { setLoi(loai === 'nguoi' ? 'Chọn nhân viên' : 'Chọn khu vực'); return; }
    setDangGui(true); setLoi('');
    try {
      await api.put('/kpi/muc-tieu', { cong_ty_id: congTy.id, module_id: module.id, thang, [loai === 'nguoi' ? 'nhan_vien_id' : 'khu_vuc_id']: ai,
        diem: diem === '' ? null : Number(diem), so_chot: soChot === '' ? null : Number(soChot) });
      xong();
    } catch (er) { setLoi(loiCua(er)); setDangGui(false); }
  }
  return (
    <HopThoai tieuDe={dau.ten ? `Mục tiêu: ${dau.ten}` : 'Đặt mục tiêu'} moTa={`Tháng ${thang.slice(5)}/${thang.slice(0, 4)}. Để trống cả hai ô để xoá mục tiêu.`} dong={dong}
      chan={<><button type="button" className="nut nut-phu" onClick={dong}>Huỷ</button>
        <button type="submit" form="hop-muc-tieu" className="nut nut-chinh" disabled={dangGui}>{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu mục tiêu</button></>}>
      <form id="hop-muc-tieu" onSubmit={luu} className="space-y-3">
        {dau.moi && (
          <>
            <div className="flex gap-4 text-[13px]">
              {[['nguoi', 'Một người'], ['khu_vuc', 'Một khu vực']].map(([k, t]) => (
                <label key={k} className="flex items-center gap-1.5"><input type="radio" checked={loai === k} onChange={() => { setLoai(k); setAi(''); }} />{t}</label>))}
            </div>
            <label className="block"><span className="nhan-truong">{loai === 'nguoi' ? 'Nhân viên' : 'Khu vực'}</span>
              <select className="o-nhap w-full" value={ai} onChange={(e) => setAi(e.target.value)}>
                <option value="">— Chọn —</option>
                {(loai === 'nguoi' ? nguoi.map((n) => [n.id, n.ho_ten]) : dsKv.map((k) => [k.id, k.ten])).map(([id, t]) => <option key={id} value={id}>{t}</option>)}
              </select></label>
          </>)}
        <div className="grid grid-cols-2 gap-3">
          <label className="block"><span className="nhan-truong">Điểm mục tiêu</span>
            <input type="number" min={0} step="0.5" className="o-nhap so w-full" value={diem} onChange={(e) => setDiem(e.target.value)} /></label>
          <label className="block"><span className="nhan-truong">Số chốt mục tiêu</span>
            <input type="number" min={0} step="1" className="o-nhap so w-full" value={soChot} onChange={(e) => setSoChot(e.target.value)} /></label>
        </div>
        {loi && <BaoLoi>{loi}</BaoLoi>}
      </form>
    </HopThoai>
  );
}
