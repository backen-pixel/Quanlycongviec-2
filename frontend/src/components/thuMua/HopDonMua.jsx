/**
 * Hộp Đơn mua (264): lập / sửa đơn nháp (thu_mua.tao), gửi NCC + huỷ (thu_mua.duyet), ghi NCC xác nhận (thu_mua.tao),
 * nhận hàng vào kho (kho.nhap_xuat — thủ kho không thấy giá), in phiếu.
 * 562 (bản vẽ Stitch TM3, TM4): phiếu nhận có ngày nhận, số phiếu giao của NCC, số đạt / số lỗi (lỗi không vào kho); cột Thiếu;
 * lịch sử nhận hàng; Đóng đơn còn thiếu (thu_mua.duyet) — phần chưa về trở lại Chờ mua. Quyền thật do hàm SQL kiểm; nút chỉ ẩn / hiện theo coQuyen.
 * Mở mới với `yeuCau` = các yêu cầu vật tư chờ mua đã chọn → dòng đơn có sẵn (giữ yeu_cau_id để đơn gửi / hàng về báo người yêu cầu).
 */
import { useEffect, useRef, useState } from 'react';
import { Loader2, PackageCheck, Plus, Printer, Send, Trash2, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { useAuth } from '../../lib/auth';
import { gioCuaLuc, homNay, ngayCuaLuc, ngayVN } from '../../lib/dinhDang';
import { tien } from '../../lib/module';
import { inPhieu } from '../../lib/inPhieu';
import { BaoLoi, HopThoai, Nhan } from '../HuyHieu';
import ONgay from '../ONgay';

export const TT_DON = { nhap: ['Nháp', 'xam'], da_gui: ['Đã gửi NCC', 'lam'], ncc_xac_nhan: ['NCC xác nhận', 'lam'], ve_mot_phan: ['Về một phần', 'vang'], da_ve: ['Đã về đủ', 'xanh'], dong: ['Đã đóng (thiếu)', 'xam'], huy: ['Huỷ', 'do'] };
const so = (v) => Number(v || 0).toLocaleString('vi-VN');

export default function HopDonMua({ id, yeuCau = [], dong, xong }) {
  const { congTy, coQuyen } = useAuth();
  const [d, setD] = useState(null);
  const [ncc, setNcc] = useState([]);
  const [kho, setKho] = useState([]);
  const [hang, setHang] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [nhan, setNhan] = useState(null);   // { kho_id, sl, loi: { dong_id: số }, ngay_nhan, so_chung_tu, ghi_chu } khi đang nhận hàng (562)
  const [dongLy, setDongLy] = useState(null);   // 562: lý do đóng đơn còn thiếu đang gõ
  const [huy, setHuy] = useState(null);     // lý do huỷ đang gõ
  const [hen, setHen] = useState(null);     // 492: { ngay, ly } đổi ngày hẹn giao đơn đã gửi
  const ct = congTy?.id;
  const refLoi = useRef(null);
  useEffect(() => { if (loi) refLoi.current?.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); }, [loi]);   // câu báo ở cuối hộp: cuộn tới để thấy ngay cạnh nút vừa bấm
  const xemGia = coQuyen('thu_mua.xem');
  useEffect(() => {
    const p = { params: { cong_ty_id: ct } };
    if (xemGia) api.get('/thu-mua/ncc', p).then((r) => setNcc(r.data.filter((x) => x.dang_dung))).catch(() => {});
    api.get('/thu-mua/kho', p).then((r) => setKho(r.data.filter((x) => x.dang_dung))).catch(() => {});
    api.get('/hang-hoa', { params: { he_sinh_thai_id: congTy.he_sinh_thai_id, cong_ty_id: ct } }).then((r) => setHang(r.data.filter((x) => x.dang_dung))).catch(() => {});
    if (id) api.get(`/thu-mua/don/${id}`).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
    else setD({ trang_thai: 'nhap', moi: true, xem_gia: true, dong: yeuCau.map((y) => ({ hang_hoa_id: y.hang_hoa_id, ten: y.ten, don_vi: y.don_vi, so_luong: Number(y.so_luong), don_gia: 0, yeu_cau_id: y.id, the: `#${y.the_so} ${y.the}` })) });
  }, [id]); // eslint-disable-line react-hooks/exhaustive-deps
  const sua = d && d.trang_thai === 'nhap' && coQuyen('thu_mua.tao');
  const doiDong = (i, k, v) => setD((x) => ({ ...x, dong: x.dong.map((l, j) => (j === i ? { ...l, [k]: v } : l)) }));
  const tong = (d?.dong || []).reduce((a, l) => a + Number(l.so_luong || 0) * Number(l.don_gia || 0), 0);
  async function lam(goi, dongSau = true) {
    setDang(true); setLoi('');
    try { const r = await goi(); if (dongSau) xong(); return r; } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
    return null;
  }
  const luu = () => lam(() => {
    const body = { cong_ty_id: ct, ncc_id: d.ncc_id || null, kho_id: d.kho_id || null, ngay_hen_giao: d.ngay_hen_giao || null, ghi_chu: d.ghi_chu || null,
      dong: d.dong.map((l) => ({ hang_hoa_id: l.hang_hoa_id || null, ten: l.ten, don_vi: l.don_vi || null, so_luong: Number(l.so_luong), don_gia: Number(l.don_gia || 0), yeu_cau_id: l.yeu_cau_id || null })) };
    return d.moi ? api.post('/thu-mua/don', body) : api.put(`/thu-mua/don/${id}`, body);
  });
  const doiTt = (trang_thai, ly_do) => lam(() => api.post(`/thu-mua/don/${id}/trang-thai`, { trang_thai, ly_do }));
  const coLoi = nhan && Object.values(nhan.loi).some((v) => Number(v) > 0);
  const nhanHang = () => lam(() => api.post(`/thu-mua/don/${id}/nhan`, { kho_id: nhan.kho_id || null, ngay_nhan: nhan.ngay_nhan || null,
    so_chung_tu: nhan.so_chung_tu.trim() || null, ghi_chu: nhan.ghi_chu.trim() || null,
    ds: d.dong.map((l) => ({ dong_id: l.id, so_luong: Number(nhan.sl[l.id] || 0), so_loi: Number(nhan.loi[l.id] || 0) })).filter((x) => x.so_luong > 0 || x.so_loi > 0) }));
  const inDon = () => inPhieu({ tieuDe: `Đơn mua ${d.ma}`, congTy: d.cong_ty,
    dau: [['Nhà cung cấp', d.ncc ? [d.ncc.ten, d.ncc.sdt, d.ncc.dia_chi].filter(Boolean).join(' · ') : '—'], ['Ngày', ngayVN(d.ngay)],
      ['Hẹn giao', d.ngay_hen_giao ? ngayVN(d.ngay_hen_giao) : '—'], ['Kho nhận', d.kho || '—'], ['Ghi chú', d.ghi_chu || '']],
    cot: ['#', 'Hàng', 'ĐVT', 'SL', ...(d.xem_gia ? ['Đơn giá', 'Thành tiền'] : []), 'Đã nhận'],
    dong: d.dong.map((l, i) => [i + 1, l.ten, l.don_vi || '', Number(l.so_luong), ...(d.xem_gia ? [Number(l.don_gia), Number(l.so_luong) * Number(l.don_gia)] : []), Number(l.da_nhan || 0)]),
    cuoi: d.xem_gia ? `Tổng: ${tien(d.tong)}` : '' });

  if (!d) return <HopThoai tieuDe="Đơn mua" dong={dong}>{loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-40 animate-pulse rounded-xl bg-slate-100" />}</HopThoai>;
  const [ttTen, ttMau] = TT_DON[d.trang_thai];
  const nhanDuoc = ['da_gui', 'ncc_xac_nhan', 've_mot_phan'].includes(d.trang_thai) && coQuyen('kho.nhap_xuat');
  return (
    <HopThoai tieuDe={d.moi ? 'Đơn mua mới' : `Đơn mua ${d.ma}`} rong="max-w-4xl" dong={dong}
      moTa={!d.moi && <span className="flex flex-wrap items-center gap-2"><Nhan mau={ttMau}>{ttTen}</Nhan>{d.nguoi_tao && <>Lập bởi {d.nguoi_tao} · {ngayVN(d.ngay)}</>}
        {d.ly_do_huy && <span className="text-rose-700">· Lý do huỷ: {d.ly_do_huy}</span>}
        {d.ly_do_dong && <span className="text-slate-600">· Đóng còn thiếu{d.dong_luc && ` lúc ${gioCuaLuc(d.dong_luc)} ${ngayCuaLuc(d.dong_luc)}`}: {d.ly_do_dong}</span>}</span>}
      chan={<>
        {!d.moi && <button onClick={inDon} className="nut nut-phu mr-auto"><Printer className="size-4" aria-hidden />In</button>}
        <button onClick={dong} className="nut nut-phu">Đóng</button>
        {sua && <button onClick={luu} disabled={dang || !d.dong.length || d.dong.some((l) => !l.ten?.trim() || !(Number(l.so_luong) > 0))} className="nut nut-phu">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu nháp</button>}
        {!d.moi && d.trang_thai === 'nhap' && coQuyen('thu_mua.duyet') && <button onClick={() => doiTt('da_gui')} disabled={dang || !d.ncc_id} data-huong-dan="gui-don-mua"
          title={d.ncc_id ? 'Gửi đơn cho nhà cung cấp' : 'Chọn nhà cung cấp và lưu trước'} className="nut nut-chinh"><Send className="size-4" aria-hidden />Gửi NCC</button>}
        {d.trang_thai === 'da_gui' && coQuyen('thu_mua.tao') && <button onClick={() => doiTt('ncc_xac_nhan')} disabled={dang} className="nut nut-phu">NCC đã xác nhận</button>}
        {nhanDuoc && !nhan && <button onClick={() => setNhan({ kho_id: d.kho_id || kho[0]?.id || '', sl: Object.fromEntries(d.dong.map((l) => [l.id, Number(l.so_luong) - Number(l.da_nhan)])),
          loi: {}, ngay_nhan: homNay(), so_chung_tu: '', ghi_chu: '' })}
          data-huong-dan="nhan-hang-don-mua" className="nut nut-chinh"><PackageCheck className="size-4" aria-hidden />Nhận hàng</button>}
        {nhan && <button onClick={nhanHang} disabled={dang || (coLoi && nhan.ghi_chu.trim().length < 3)} title={coLoi && nhan.ghi_chu.trim().length < 3 ? 'Có hàng lỗi — ghi tình trạng ở ô Ghi chú' : undefined}
          className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu phiếu nhận</button>}
      </>}>
      <div className="space-y-4">
        <div className="grid gap-3 sm:grid-cols-3">
          <label className="block"><span className="nhan-truong">Nhà cung cấp</span>
            {sua ? <select value={d.ncc_id || ''} onChange={(e) => setD({ ...d, ncc_id: e.target.value })} className="o-nhap">
                <option value="">— Chọn —</option>{ncc.map((n) => <option key={n.id} value={n.id}>{n.ten}</option>)}</select>
              : <p className="pt-2 text-[14px] font-medium">{d.ncc?.ten || '—'}</p>}</label>
          <label className="block"><span className="nhan-truong">Kho nhận</span>
            {sua ? <select value={d.kho_id || ''} onChange={(e) => setD({ ...d, kho_id: e.target.value })} className="o-nhap">
                <option value="">— Chọn khi nhận —</option>{kho.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select>
              : <p className="pt-2 text-[14px]">{d.kho || '—'}</p>}</label>
          <label className="block"><span className="nhan-truong">Hẹn giao</span>
            {sua ? <ONgay value={d.ngay_hen_giao || ''} onChange={(e) => setD({ ...d, ngay_hen_giao: e.target.value || null })} className="o-nhap" aria-label="Ngày hẹn giao" />
              : <p className="so pt-2 text-[14px]">{d.ngay_hen_giao ? ngayVN(d.ngay_hen_giao) : '—'}
                {['da_gui', 'ncc_xac_nhan', 've_mot_phan'].includes(d.trang_thai) && coQuyen('thu_mua.tao') && hen === null &&
                  <button type="button" onClick={() => setHen({ ngay: d.ngay_hen_giao || '', ly: '' })} data-huong-dan="doi-ngay-hen-giao" className="cham-rong relative ml-2 text-[12px] font-semibold text-accent-700 hover:underline">Đổi</button>}</p>}</label>
        </div>
        {hen && <div className="flex flex-wrap items-center gap-2 rounded-lg bg-slate-50 p-2">
          <ONgay value={hen.ngay} onChange={(e) => setHen({ ...hen, ngay: e.target.value || '' })} className="o-nhap !h-9 !w-auto" aria-label="Ngày hẹn giao mới" />
          <input value={hen.ly} onChange={(e) => setHen({ ...hen, ly: e.target.value })} maxLength={500} placeholder="Lý do (NCC hẹn lại, đổi hàng…)" className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" aria-label="Lý do đổi ngày hẹn giao" />
          <button disabled={!hen.ngay || hen.ly.trim().length < 3 || dang} onClick={async () => { if (await lam(() => api.put(`/thu-mua/don/${id}/ngay-hen`, { ngay_hen_giao: hen.ngay, ly_do: hen.ly.trim() }), false)) {
            setD({ ...d, ngay_hen_giao: hen.ngay }); setHen(null); } }} className="nut nut-chinh !h-9 text-[13px]">Lưu ngày hẹn</button>
          <button onClick={() => setHen(null)} className="cham-rong relative rounded p-2 text-slate-500 hover:bg-white" aria-label="Thôi"><X className="size-4" /></button>
          <span className="w-full text-[11.5px] text-slate-500">Xưởng (phụ trách thẻ) và người yêu cầu vật tư được báo.</span></div>}
        {nhan && (
          <div className="grid gap-3 rounded-lg bg-slate-50 p-3 sm:grid-cols-4">
            <label className="block"><span className="nhan-truong">Ngày nhận</span>
              <ONgay value={nhan.ngay_nhan} onChange={(e) => setNhan({ ...nhan, ngay_nhan: e.target.value || homNay() })} className="o-nhap" aria-label="Ngày nhận" /></label>
            <label className="block"><span className="nhan-truong">Số phiếu giao của NCC</span>
              <input value={nhan.so_chung_tu} onChange={(e) => setNhan({ ...nhan, so_chung_tu: e.target.value })} maxLength={100} placeholder="Số phiếu giao / hoá đơn" className="o-nhap" /></label>
            <label className="block"><span className="nhan-truong">Nhận vào kho</span>
              <select value={nhan.kho_id} onChange={(e) => setNhan({ ...nhan, kho_id: e.target.value })} className="o-nhap">
                <option value="">— Chọn kho —</option>{kho.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
            <label className="block"><span className="nhan-truong">Ghi chú{coLoi && ' *'}</span>
              <input value={nhan.ghi_chu} onChange={(e) => setNhan({ ...nhan, ghi_chu: e.target.value })} maxLength={500} placeholder={coLoi ? 'Tình trạng hàng lỗi' : ''} className="o-nhap" /></label>
            <span className="text-xs text-slate-500 sm:col-span-4">Số đạt vào kho (dòng có mã hàng). Số lỗi ghi riêng, không vào kho, không tính đã nhận — NCC giao bù sau.</span>
            {!nhan.kho_id && <span className="text-xs font-medium text-amber-700 sm:col-span-4">Chưa chọn kho: dòng có mã hàng sẽ không lưu được.</span>}
            {d.dong.some((l) => !l.hang_hoa_id) && <span className="text-xs font-medium text-amber-700 sm:col-span-4">
              {d.dong.filter((l) => !l.hang_hoa_id).length} dòng ngoài danh mục (không có mã hàng): ghi là đã nhận nhưng không vào kho.</span>}</div>)}
        <div className="overflow-x-auto rounded-xl border border-slate-200">
          <table className="w-full min-w-[640px] text-[13px]">
            <thead className="bg-slate-50 text-left text-[12px] text-slate-500"><tr>
              <th className="px-3 py-2">Hàng</th><th className="px-3 py-2">ĐVT</th><th className="px-3 py-2 text-right">SL</th>
              {d.xem_gia !== false && <><th className="px-3 py-2 text-right">Đơn giá</th><th className="px-3 py-2 text-right">Thành tiền</th></>}
              {!d.moi && <><th className="px-3 py-2 text-right">Đã nhận</th><th className="px-3 py-2 text-right">Thiếu</th></>}
              {nhan && <><th className="px-3 py-2 text-right">Số đạt</th><th className="px-3 py-2 text-right" title="Hàng lỗi không vào kho">Số lỗi</th></>}{sua && <th />}
            </tr></thead>
            <tbody className="divide-y divide-slate-100">
              {d.dong.map((l, i) => (
                <tr key={l.id || i}>
                  <td className="px-3 py-2">{sua ? <input value={l.ten} onChange={(e) => doiDong(i, 'ten', e.target.value)} maxLength={300} className="o-nhap !h-8 text-[13px]" aria-label={`Tên hàng dòng ${i + 1}`} />
                    : <span className="font-medium">{l.ten}</span>}
                    {l.the && <span className="block text-[11px] text-slate-500">Cho {l.the}</span>}</td>
                  <td className="px-3 py-2">{sua ? <input value={l.don_vi || ''} onChange={(e) => doiDong(i, 'don_vi', e.target.value)} maxLength={30} className="o-nhap !h-8 !w-20 text-[13px]" aria-label={`Đơn vị dòng ${i + 1}`} /> : l.don_vi}</td>
                  <td className="so px-3 py-2 text-right">{sua ? <input type="number" min="0" step="any" value={l.so_luong} onChange={(e) => doiDong(i, 'so_luong', e.target.value)} className="o-nhap so !h-8 !w-24 text-right text-[13px]" aria-label={`Số lượng dòng ${i + 1}`} /> : so(l.so_luong)}</td>
                  {d.xem_gia !== false && <><td className="so px-3 py-2 text-right">{sua ? <input type="number" min="0" step="1000" value={l.don_gia} onChange={(e) => doiDong(i, 'don_gia', e.target.value)} className="o-nhap so !h-8 !w-28 text-right text-[13px]" aria-label={`Đơn giá dòng ${i + 1}`} /> : so(l.don_gia)}</td>
                    <td className="so px-3 py-2 text-right">{so(Number(l.so_luong) * Number(l.don_gia || 0))}</td></>}
                  {!d.moi && <><td className="so px-3 py-2 text-right text-emerald-700">{so(l.da_nhan)}</td>
                    <td className={`so px-3 py-2 text-right ${Number(l.da_nhan) >= Number(l.so_luong) ? 'text-slate-400' : Number(l.da_nhan) ? 'text-amber-600' : 'text-rose-600'}`}>{so(Number(l.so_luong) - Number(l.da_nhan))}</td></>}
                  {nhan && <td className="px-3 py-2 text-right"><input type="number" min="0" max={Number(l.so_luong) - Number(l.da_nhan)} step="any" value={nhan.sl[l.id] ?? 0}
                    onChange={(e) => setNhan({ ...nhan, sl: { ...nhan.sl, [l.id]: e.target.value } })} className="o-nhap so !h-8 !w-24 text-right text-[13px]" aria-label={`Số đạt dòng ${i + 1}`} /></td>}
                  {nhan && <td className="px-3 py-2 text-right"><input type="number" min="0" step="any" value={nhan.loi[l.id] ?? 0}
                    onChange={(e) => setNhan({ ...nhan, loi: { ...nhan.loi, [l.id]: e.target.value } })} className="o-nhap so !h-8 !w-20 text-right text-[13px]" aria-label={`Số lỗi dòng ${i + 1}`} /></td>}
                  {sua && <td className="px-2"><button type="button" onClick={() => setD({ ...d, dong: d.dong.filter((_, j) => j !== i) })} className="rounded p-1.5 pointer-coarse:p-3 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label="Bỏ dòng"><Trash2 className="size-4" /></button></td>}
                </tr>))}
            </tbody>
          </table>
        </div>
        {sua && (
          <div className="flex flex-wrap items-center gap-2">
            <select value="" onChange={(e) => { const h = hang.find((x) => x.id === e.target.value); if (h) setD({ ...d, dong: [...d.dong, { hang_hoa_id: h.id, ten: h.ten, don_vi: h.don_vi, so_luong: 1, don_gia: Number(h.gia_von || 0) }] }); }}
              className="o-nhap !h-9 !w-auto max-w-full text-[13px]" aria-label="Thêm hàng từ danh mục">
              <option value="">+ Thêm hàng từ danh mục…</option>{hang.map((h) => <option key={h.id} value={h.id}>{h.ma ? `${h.ma} · ` : ''}{h.ten}</option>)}</select>
            <button type="button" onClick={() => setD({ ...d, dong: [...d.dong, { ten: '', so_luong: 1, don_gia: 0 }] })} className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Dòng ngoài danh mục</button>
          </div>)}
        {d.xem_gia !== false && <p className="text-right text-[14px]">Tổng: <b className="so">{tien(d.moi || sua ? tong : d.tong)}</b>
          {d.trang_thai === 'dong' && <span className="block text-[13px] text-slate-600">Giá trị thực nhận: <b className="so">{tien(d.dong.reduce((a, l) => a + Number(l.da_nhan || 0) * Number(l.don_gia || 0), 0))}</b> (phần thiếu đã đóng)</span>}</p>}
        {sua && <label className="block"><span className="nhan-truong">Ghi chú</span>
          <textarea rows={2} value={d.ghi_chu || ''} onChange={(e) => setD({ ...d, ghi_chu: e.target.value })} maxLength={2000} className="o-nhap !h-auto py-2" /></label>}
        {d.phieu_nhan?.length > 0 && (
          <section><h3 className="nhan-nho mb-2">Lịch sử nhận hàng</h3>
            <ol className="space-y-2 border-l-2 border-slate-200 pl-4 text-[13px]">{d.phieu_nhan.map((p, i) => (
              <li key={p.id}><b>Nhận lần {i + 1}</b> <span className="so text-slate-500">· {ngayVN(p.ngay_nhan)}{p.nguoi && ` · ${p.nguoi}`}{p.kho && ` · ${p.kho}`}{p.so_chung_tu && ` · phiếu NCC ${p.so_chung_tu}`}</span>
                <span className="block text-slate-600">{(p.dong || []).map((x) => `${x.ten}: đạt ${so(x.so_luong)}${Number(x.so_loi) ? `, lỗi ${so(x.so_loi)}` : ''}`).join(' · ')}</span>
                {p.ghi_chu && <span className="block text-[12px] text-slate-500">{p.ghi_chu}</span>}</li>))}</ol></section>)}
        {d.trang_thai === 've_mot_phan' && coQuyen('thu_mua.duyet') && !nhan && (dongLy === null
          ? <button type="button" onClick={() => setDongLy('')} data-huong-dan="dong-don-mua" className="cham-rong relative mr-4 text-[13px] font-semibold text-slate-700 hover:underline">Đóng đơn còn thiếu…</button>
          : <div className="flex flex-wrap items-center gap-2 rounded-lg bg-slate-50 p-2">
              <input autoFocus value={dongLy} onChange={(e) => setDongLy(e.target.value)} maxLength={500} placeholder="Lý do (NCC hết hàng, giao thiếu…)" className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" aria-label="Lý do đóng đơn" />
              <button onClick={() => lam(() => api.post(`/thu-mua/don/${id}/dong`, { ly_do: dongLy.trim() }))} disabled={dongLy.trim().length < 3 || dang} className="nut nut-chinh !h-9 text-[13px]">Đóng đơn</button>
              <button onClick={() => setDongLy(null)} className="cham-rong relative rounded p-2 text-slate-500 hover:bg-white" aria-label="Thôi"><X className="size-4" /></button>
              <span className="w-full text-[11.5px] text-slate-500">Phần chưa về của từng vật tư trở lại Chờ mua; xưởng và người yêu cầu được báo.</span></div>)}
        {!d.moi && ['nhap', 'da_gui', 'ncc_xac_nhan'].includes(d.trang_thai) && coQuyen('thu_mua.duyet') && (huy === null
          ? <button type="button" onClick={() => setHuy('')} className="cham-rong relative text-[13px] font-semibold text-rose-600 hover:underline">Huỷ đơn mua…</button>
          : <div className="flex flex-wrap items-center gap-2 rounded-lg bg-rose-50 p-2">
              <input autoFocus value={huy} onChange={(e) => setHuy(e.target.value)} maxLength={500} placeholder="Lý do huỷ" className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" aria-label="Lý do huỷ đơn" />
              <button onClick={() => doiTt('huy', huy.trim())} disabled={huy.trim().length < 3 || dang} className="nut nut-huy !h-9 text-[13px]">Huỷ đơn</button>
              <button onClick={() => setHuy(null)} className="cham-rong relative rounded p-2 text-slate-500 hover:bg-white" aria-label="Thôi"><X className="size-4" /></button></div>)}
        <div ref={refLoi}><BaoLoi>{loi}</BaoLoi></div>
      </div>
    </HopThoai>
  );
}
