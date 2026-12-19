/**
 * Bảng điều phối đội lắp (5.9) — /modules/ldvc/dispatch: mỗi đội (người phụ trách thẻ Lắp đặt) một hàng × 7 ngày từ thứ Hai, thẻ nằm theo
 * ngày lấy hàng / ngày lắp (cùng dữ liệu Lịch lắp tuần: GET /ban-ghi/lich-lap). Ô có ≥ 2 thẻ lắp hoặc ≥ 2 thẻ lấy hàng cùng giờ: cảnh báo trùng lịch.
 * Người có quyền ldvc.sua kéo thả (hoặc bấm "Đổi" — dùng được bằng bàn phím) để đổi ngày lấy hàng (dat_ngay_giao), giờ lấy hàng (dat_gio_giao),
 * đội (sửa phụ trách). Hàm SQL kiểm quyền sửa từng thẻ. Ngày lắp đặt ở deal — không đổi ở đây. Logic: lib/dieuPhoiLap.js.
 * 470: kéo sang ngày khác không lưu ngay — mở hộp Đổi đã điền sẵn, đổi lịch đã hẹn ghi lý do rồi bấm Lưu (một lệnh lich-giao, một tin mỗi người).
 * Màn hẹp (điện thoại, kéo thả không chạy): danh sách theo ngày, mỗi thẻ nút "Chuyển sang…" mở cùng hộp.
 * 496: kéo thẻ "Lắp" sang ngày khác mở thẳng hộp xin Sale dời ngày lắp (415); hộp Đổi có giờ lắp của đội (chia sáng / chiều);
 *   trùng lịch lắp xét buổi; đổi đội thì máy chủ gỡ đội cũ và báo cả hai.
 */
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { AlertTriangle, CalendarDays, ChevronLeft, ChevronRight, Pencil } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { useModules } from '../lib/module';
import { CHUA_BAT_LDVC, congNgay, dauTuan, lichTuan } from '../lib/lichLap';
import { canLyDoGiao, daDoiGiao, thanLichGiao } from '../lib/lapDat';
import { bangDieuPhoi, CHUA_GIAO, idDoi, keoTha } from '../lib/dieuPhoiLap';
import { BaoLoi, DauTrang, HopThoai, Nhan } from '../components/HuyHieu';
import ONgay from '../components/ONgay';
import OGio24 from '../components/OGio24';
import { HopDeNghiHan } from '../components/module/DeNghiHan';
import { NhanCanhBao } from '../components/module/NhanCanhBao';
import MuiTenCuon from '../components/MuiTenCuon';

const THU = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

export default function DieuPhoiLap() {
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === 'ldvc');
  const [dau, setDau] = useState(() => dauTuan(homNay()));
  const [ds, setDs] = useState(null);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [keo, setKeo] = useState(null);   // { v, ngay } đang kéo
  const [hop, setHop] = useState(null);   // { b, sua? } thẻ đang mở hộp Đổi (sua = giá trị điền sẵn khi kéo)
  const [dang, setDang] = useState(false);
  const [xinDoi, setXinDoi] = useState(null);   // { b, ngay } kéo thẻ Lắp sang ngày khác → xin Sale dời ngày lắp
  const cuonRef = useRef(null);
  const sua = !!congTy && coQuyen('ldvc.sua');
  const tai = useCallback(() => {
    if (!module || !congTy) return;
    api.get('/ban-ghi/lich-lap', { params: { tu: dau, den: congNgay(dau, 6) } })
      .then((r) => setDs(r.data.filter((b) => b.cong_ty_id === congTy.id))).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [module, congTy, dau]);
  useEffect(() => { setDs(null); setLoi(''); tai(); }, [tai]);
  useEffect(() => { if (congTy) api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy]);
  const bang = useMemo(() => bangDieuPhoi(ds, dau), [ds, dau]);
  const hom = homNay();

  // Lịch (ngày + giờ + lý do, 470) rồi đội; lỗi quyền / dữ liệu do hàm SQL trả về.
  const ghi = async (b, { lich, phu_trach_id, gio_lap }) => {
    setDang(true); setLoi(''); setTb('');
    try {
      if (lich) await api.put(`/ban-ghi/${b.id}/lich-giao`, lich);
      if (gio_lap !== undefined) await api.put(`/ban-ghi/${b.id}/gio-lap`, { gio_lap });
      if (phu_trach_id !== undefined) await api.patch(`/ban-ghi/${b.id}`, { phu_trach_id });
      setTb(`Đã cập nhật #${b.so}`);
      return true;
    } catch (e) { setLoi(`#${b.so}: ${loiCua(e)}`); return false; } finally { setDang(false); tai(); }
  };
  const tha = (denDoi, denNgay) => {
    if (!keo) return;
    const { v, ngay } = keo;
    setKeo(null);
    const k = keoTha(v, ngay, denDoi, denNgay);
    if (!k) return;
    if (k.loi) { setLoi(`#${v.b.so}: ${k.loi}`); return; }
    if (k.de_nghi_lap) { setXinDoi({ b: v.b, ngay: k.de_nghi_lap }); return; }
    const id = k.doi !== undefined ? idDoi(nguoiDs, k.doi) : null;
    if (id?.loi) { setLoi(`#${v.b.so}: ${id.loi}`); return; }
    // đổi ngày: mở hộp (lý do khi lịch đã hẹn; cảnh báo sau ngày lắp hiện trong hộp); chỉ đổi đội: lưu luôn
    if (k.ngay_giao) setHop({ b: v.b, sua: { ngay: k.ngay_giao, ...(id && { doi: id.id || '' }) } });
    else ghi(v.b, { phu_trach_id: id.id });
  };

  if (!dsModule) return <div className="p-4 md:p-8"><div className="h-72 animate-pulse rounded-xl bg-slate-100" /></div>;
  if (!module) return <div className="p-4 md:p-8"><BaoLoi>{CHUA_BAT_LDVC}</BaoLoi></div>;
  const soTrung = Object.keys(bang.trung).length;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module?.ten || 'Lắp đặt', 'Bảng điều phối đội']} tieuDe="Bảng điều phối đội"
        phu={<span className="text-[13px] text-slate-500">{congTy?.ten}{sua ? ' · kéo thẻ để đổi ngày lấy hàng hoặc đội' : ' · chỉ xem'}</span>}>
        <Link to="/modules/ldvc/schedule" className="nut nut-phu"><CalendarDays className="size-4" aria-hidden />Lịch lắp tuần</Link>
      </DauTrang>
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <div className="flex items-center gap-1">
          <button onClick={() => setDau(congNgay(dau, -7))} className="nut nut-phu !h-10 !px-3" aria-label="Tuần trước"><ChevronLeft className="size-4" aria-hidden /></button>
          <button onClick={() => setDau(dauTuan(hom))} className="nut nut-phu !h-10">Tuần này</button>
          <button onClick={() => setDau(congNgay(dau, 7))} className="nut nut-phu !h-10 !px-3" aria-label="Tuần sau"><ChevronRight className="size-4" aria-hidden /></button>
        </div>
        <span className="so text-[14px] font-semibold">{ngayVN(dau)} – {ngayVN(congNgay(dau, 6))}</span>
        {soTrung > 0 && <span className="flex items-center gap-1 text-[13px] font-semibold text-amber-700"><AlertTriangle className="size-4" aria-hidden />{soTrung} ô trùng lịch</span>}
      </div>
      {tb && <p role="status" className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      <div className="mb-3"><BaoLoi>{loi}</BaoLoi></div>
      {!ds ? <div className="h-72 animate-pulse rounded-xl bg-slate-100" /> : (
        <>{bang.doi.length <= 1 && <p role="status" className="mb-3 rounded-lg bg-slate-50 px-3 py-2 text-[13px] text-slate-700">
          Chưa có đội lắp nào. Đội lắp là người được giao phụ trách thẻ Lắp đặt (chọn ở nút bút chì "Đổi" trên thẻ hoặc ở chi tiết thẻ); hệ thống chưa có màn tạo đội riêng. Cần thêm người vào danh sách chọn thì nhờ quản trị thêm thành viên.</p>}
        <DanhSachNgay ds={ds} dau={dau} hom={hom} sua={sua} mo={(b) => setHop({ b })} />
        <div className="relative max-md:hidden"><MuiTenCuon cuonRef={cuonRef} buoc={160} />
        <div ref={cuonRef} className="the overflow-x-auto p-0">
          <table className={clsx('w-full min-w-[60rem] table-fixed border-collapse text-[13px]', dang && 'opacity-60')}>
            <caption className="sr-only">Đội lắp theo ngày, tuần {ngayVN(dau)}</caption>
            <thead><tr className="bg-slate-50 text-left text-[12px] text-slate-600">
              <th scope="col" className="w-40 px-3 py-2">Đội</th>
              {bang.ngay.map((n, i) => <th key={n} scope="col" className={clsx('px-2 py-2', n === hom && 'text-accent-700')}>{THU[i]} <span className="so font-normal">{ngayVN(n).slice(0, 5)}</span></th>)}
            </tr></thead>
            <tbody>
              {bang.doi.map((doi) => (
                <tr key={doi || 'chua'} className="border-t border-slate-200 align-top">
                  <th scope="row" className="px-3 py-2 text-left font-semibold text-slate-800">{doi || <span className="font-normal text-slate-500">Chưa giao đội</span>}</th>
                  {bang.ngay.map((n) => {
                    const k = `${doi}|${n}`;
                    return (
                      <td key={n} onDragOver={(e) => { if (keo) e.preventDefault(); }} onDrop={(e) => { e.preventDefault(); tha(doi, n); }}
                        className={clsx('h-20 space-y-1 border-l border-slate-100 p-1.5', n === hom && 'bg-accent-50/40', bang.trung[k] && 'bg-amber-50 ring-2 ring-inset ring-amber-400')}>
                        {bang.trung[k] && <p className="flex items-center gap-1 text-[11px] font-semibold text-amber-800"><AlertTriangle className="size-3.5" aria-hidden />Trùng: {bang.trung[k]}</p>}
                        {(bang.o[k] || []).map((v) => (
                          <div key={`${v.loai}-${v.b.id}-${v.thu || 0}`} draggable={sua && !dang} onDragStart={() => setKeo({ v, ngay: n })} onDragEnd={() => setKeo(null)}
                            className={clsx('rounded-lg border bg-white px-2 py-1.5', sua && 'cursor-grab active:cursor-grabbing', v.b.ket_thuc ? 'border-slate-200 opacity-60' : 'border-slate-300')}>
                            <span className="flex items-center gap-1"><Nhan mau={v.loai === 'giao' ? 'lam' : 'xanh'}>{v.loai === 'giao' ? 'Lấy' : 'Lắp'}</Nhan>
                              <span className="so text-[11px] text-slate-500">{(v.loai === 'giao' ? v.b.gio_giao : v.b.gio_lap) || ''}{v.tong ? ` ${v.thu}/${v.tong}` : ''}</span>
                              <NhanCanhBao x={v.b.canh_bao} />
                              {sua && !v.b.ket_thuc && <button type="button" onClick={() => setHop({ b: v.b })} className="ml-auto grid place-items-center rounded p-0.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700 pointer-coarse:size-11"
                                aria-label={`Đổi ngày lấy hàng hoặc đội của #${v.b.so}`}><Pencil className="size-3.5" aria-hidden /></button>}</span>
                            <Link to={`/modules/ldvc?record=${v.b.id}`} className="mt-0.5 block truncate font-medium hover:text-accent-700 hover:underline" title={v.b.tieu_de}>
                              <span className="so text-slate-400">#{v.b.so}</span> {v.b.tieu_de}</Link>
                            {v.b.dia_chi_lap && <span className="block truncate text-[11px] text-slate-500" title={`Địa chỉ lắp: ${v.b.dia_chi_lap}`}>{v.b.dia_chi_lap}</span>}
                          </div>))}
                      </td>);
                  })}
                </tr>))}
            </tbody>
          </table>
        </div></div></>)}
      {xinDoi && <HopDeNghiHan id={xinDoi.b.id} ten={`Lắp đặt #${xinDoi.b.so}`} cu={xinDoi.b.ngay_lap} ngayLap moiDau={xinDoi.ngay}
        dong={() => setXinDoi(null)} xong={() => { setTb(`Đã gửi Sale đề nghị dời ngày lắp #${xinDoi.b.so}`); setXinDoi(null); }} />}
      {hop && <HopDoi b={hop.b} sua={hop.sua} nguoiDs={nguoiDs} dong={() => setHop(null)} luu={async (body) => { if (await ghi(hop.b, body)) setHop(null); }} dang={dang} />}
    </div>
  );
}

/** Hộp Đổi (thay cho kéo thả, dùng được bằng bàn phím / điện thoại): ngày + giờ lấy hàng (lý do khi đổi lịch đã hẹn), đội. Chỉ gửi phần đã đổi. */
function HopDoi({ b, sua, nguoiDs, dong, luu, dang }) {
  const hienTai = idDoi(nguoiDs, b.phu_trach || CHUA_GIAO);
  const dau = { ngay: b.ngay_giao || '', gio: b.gio_giao?.slice(0, 5) || '', doi: hienTai.loi ? '?' : hienTai.id || '', gioLap: b.gio_lap?.slice(0, 5) || '' };   // '?' = trùng tên / đã rời: giữ nguyên
  const [f, setF] = useState({ ...dau, ...sua });
  const [ly, setLy] = useState('');
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const doiLich = !!f.ngay && daDoiGiao(b, f);
  const canLy = doiLich && canLyDoGiao(b, f);
  const gui = () => luu({
    ...(doiLich && { lich: thanLichGiao(f, canLy ? ly : '') }),
    ...(f.doi !== dau.doi && { phu_trach_id: f.doi || null }),
    ...(f.gioLap !== dau.gioLap && { gio_lap: f.gioLap || null }),
  });
  const sau = f.ngay && b.ngay_lap && f.ngay > b.ngay_lap;
  return (
    <HopThoai tieuDe={`Đổi lịch #${b.so}`} moTa={`${b.tieu_de} · ngày lắp ${ngayVN(b.ngay_lap)} (đổi ở deal)`} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button onClick={gui} disabled={dang || (canLy && ly.trim().length < 3)} className="nut nut-chinh">Lưu</button></>}>
      <div className="grid gap-3 sm:grid-cols-2">
        <label className="text-[13px] font-medium">Ngày lấy hàng<ONgay value={f.ngay} onChange={doi('ngay')} className="o-nhap mt-1" /></label>
        <label className="text-[13px] font-medium">Giờ lấy hàng<OGio24 choRong value={f.gio} onChange={(v) => setF({ ...f, gio: v })} className="o-nhap mt-1" /></label>
        <label className="text-[13px] font-medium sm:col-span-2">Đội (phụ trách)
          <select value={f.doi} onChange={doi('doi')} className="o-nhap mt-1">
            <option value="">Chưa giao đội</option>
            {dau.doi === '?' && <option value="?" disabled>{b.phu_trach} (giữ nguyên)</option>}
            {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>
          {f.doi !== dau.doi && dau.doi && <span className="mt-1 block text-xs font-normal text-slate-500">Đổi đội: người tham gia của đội cũ được gỡ khỏi thẻ, đội cũ và đội mới đều được báo.</span>}</label>
        {!b.ket_thuc && b.ngay_lap && <label className="text-[13px] font-medium" data-huong-dan="gio-lap-doi">Giờ lắp (chia sáng / chiều)
          <OGio24 choRong value={f.gioLap} onChange={(v) => setF({ ...f, gioLap: v })} className="o-nhap mt-1" /></label>}
      </div>
      {canLy && <label className="mt-3 block text-[13px] font-medium">Lý do đổi lịch đã hẹn *
        <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} className="o-nhap mt-1" placeholder="Xe bận, xưởng xong trễ…" /></label>}
      {sau && <p className="mt-3 flex items-center gap-1 text-[13px] font-semibold text-amber-700"><AlertTriangle className="size-4" aria-hidden />Ngày lấy hàng sau ngày lắp</p>}
    </HopThoai>
  );
}

/** Màn hẹp: thẻ theo ngày (cùng dữ liệu bảng), mỗi thẻ nút "Chuyển sang…" cao 44 px mở hộp Đổi — thay kéo thả không chạy trên cảm ứng. */
function DanhSachNgay({ ds, dau, hom, sua, mo }) {
  return (
    <ol className="space-y-3 md:hidden" aria-label="Thẻ theo ngày">
      {lichTuan(ds, dau).map((d, i) => (
        <li key={d.ngay} className="the p-3">
          <p className={clsx('mb-2 text-[13px] font-semibold', d.ngay === hom ? 'text-accent-700' : 'text-slate-600')}>{THU[i]} <span className="so">{ngayVN(d.ngay)}</span></p>
          {!d.viec.length ? <p className="text-[13px] text-slate-400">Không có thẻ</p> : (
            <ul className="divide-y divide-slate-100">
              {d.viec.map((v) => (
                <li key={`${v.loai}-${v.b.id}-${v.thu || 0}`} className={clsx('flex items-center gap-2 py-2', v.b.ket_thuc && 'opacity-60')}>
                  <div className="min-w-0 flex-1">
                    <span className="flex items-center gap-1"><Nhan mau={v.loai === 'giao' ? 'lam' : 'xanh'}>{v.loai === 'giao' ? 'Lấy' : 'Lắp'}</Nhan>
                      <span className="so text-[12px] text-slate-500">{(v.loai === 'giao' ? v.b.gio_giao : v.b.gio_lap)?.slice(0, 5) || ''}{v.tong ? ` ${v.thu}/${v.tong}` : ''}</span>
                      <span className="truncate text-[12px] text-slate-500">· {v.b.phu_trach || 'Chưa giao đội'}</span></span>
                    <Link to={`/modules/ldvc?record=${v.b.id}`} className="mt-0.5 block truncate text-[14px] font-medium hover:text-accent-700 hover:underline">
                      <span className="so text-slate-400">#{v.b.so}</span> {v.b.tieu_de}</Link>
                    {v.b.dia_chi_lap && <span className="block text-[12px] text-slate-600"><span className="sr-only">Địa chỉ lắp: </span>{v.b.dia_chi_lap}</span>}
                    {v.b.canh_bao && <span className="mt-1 flex flex-wrap gap-1"><NhanCanhBao x={v.b.canh_bao} /></span>}
                  </div>
                  {sua && !v.b.ket_thuc && <button type="button" onClick={() => mo(v.b)} data-huong-dan="chuyen-sang-dieu-phoi"
                    className="nut nut-phu !h-11 shrink-0 text-[13px]" aria-label={`Chuyển #${v.b.so} sang ngày hoặc đội khác`}>Chuyển sang…</button>}
                </li>))}
            </ul>)}
        </li>))}
    </ol>
  );
}
