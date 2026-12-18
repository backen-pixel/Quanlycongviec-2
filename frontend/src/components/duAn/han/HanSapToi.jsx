/** Tab "Sắp tới" của trang Hạn (445): bảng theo CỘT THỜI GIAN — Quá hạn · Hôm nay · từng ngày (kỳ 7 ngày) / từng tuần (kỳ 30 ngày).
 *  Lọc bằng locMoc (phần, của tôi, loại mốc, người phụ trách, ô tìm). Bấm tên mở thẻ.
 *  KÉO thẻ sang cột khác để đổi ngày (không thả vào Quá hạn; cột tuần = ngày đầu tuần, sửa được trong hộp):
 *    Hạn thẻ → hộp Gia hạn (lý do + bên gây trễ, PATCH thẻ như nút Gia hạn) · Ngày hoàn thiện → lý do, xep_ngay_xong (615).
 *  Mốc khác (ngày lắp, lấy hàng, khách chốt, đợt thanh toán) có luồng riêng (báo khách, đề nghị…) nên đổi trong thẻ. Quyền do máy chủ quyết. */
import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClock, Factory, Package, UserCheck, Wallet, Wrench } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { LOAI_MOC, PHAN, cotThoiGian, locMoc, mocXuong, soNgay } from '../../../lib/hanDuAn';
import { congNgay } from '../../../lib/lichLap';
import { BaoLoi } from '../../HuyHieu';
import HopChonNgay from '../../HopChonNgay';
import MuiTenCuon from '../../MuiTenCuon';
import HopGiaHan from '../../module/HopGiaHan';
import { useHoiLyDo } from '../../module/HopLyDo';
import ONgay from '../../ONgay';
import { NhanPhan } from '../DangO';

const ICON = { han_the: AlarmClock, hoan_thien: Factory, lay_hang: Package, ngay_lap: Wrench, han_khach: UserCheck, dot_tt: Wallet };
const TEN_PHAN = Object.fromEntries(PHAN);
const KEO_DUOC = ['han_the', 'hoan_thien'];   // mốc đổi ngày bằng kéo thả

export default function HanSapToi({ congTy, sap, loc, lan, datNguoi }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [xuong, setXuong] = useState([]);   // G14: thẻ Sản xuất (ngày hoàn thiện, ngày lắp) — chỉ tải khi có quyền xem Sản xuất; lỗi thì bỏ qua, không chặn trang
  const xemSx = useAuth().coQuyen('san_xuat.xem', congTy);
  const [lai, setLai] = useState(0);        // tải lại sau khi đổi ngày
  const [toi, setToi] = useState(null);     // cột đang rê vào
  const [doi, setDoi] = useState(null);     // { m, moi } — hạn thẻ chờ hộp Gia hạn
  const [chon, setChon] = useState(null);   // mốc ngày xưởng xong chờ chọn ngày (nút "Đổi ngày…" trên máy cảm ứng)
  const [hoiLy, hopLy] = useHoiLyDo(null);
  const cuonRef = useRef(null);
  useEffect(() => {
    let bo = false;
    setDs(null); setLoi(''); setXuong([]);
    api.get('/han/sap-toi', { params: { cong_ty_id: congTy, sap } }).then((r) => { if (!bo) setDs(r.data || []); })
      .catch((e) => { if (!bo) { setDs([]); setLoi(loiCua(e)); } });
    if (xemSx) api.get('/ban-ghi/ke-hoach-xuong', { params: { cong_ty_id: congTy, tu: homNay(), den: congNgay(homNay(), sap) } })
      .then((r) => { if (!bo) setXuong(r.data?.the || []); }).catch(() => {});
    return () => { bo = true; };
  }, [congTy, sap, lan, xemSx, lai]);

  // danh sách người phụ trách cho ô lọc (trang cha giữ bộ lọc)
  const tatCa = ds ? [...ds, ...mocXuong(xuong, congNgay(homNay(), sap), ds)] : null;
  const nguoi = tatCa ? [...new Set(tatCa.map((m) => m.phu_trach).filter(Boolean))].sort((x, y) => x.localeCompare(y, 'vi')).join('|') : '';
  useEffect(() => { datNguoi?.(nguoi ? nguoi.split('|') : []); }, [nguoi, datNguoi]);

  if (ds === null) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  const nay = homNay();
  const tat = locMoc(tatCa, loc).sort((a, b) => (a.ngay < b.ngay ? -1 : a.ngay > b.ngay ? 1 : a.so - b.so));
  const cot = cotThoiGian(tat, nay, sap);
  const xong = (l) => { if (l) setLoi(l); else { setLoi(''); setLai((x) => x + 1); } };
  const tha = async (m, moi) => {
    setToi(null);
    if (!moi || moi === m.ngay) return;
    if (m.loai === 'han_the') { setDoi({ m, moi }); return; }
    const ly_do = await hoiLy(`Đổi ngày xưởng xong #${m.so}: ${ngayVN(m.ngay)} → ${ngayVN(moi)}`, true, { moTa: 'Ghi vào nhật ký của lệnh; Sale giữ đơn được báo kèm lý do này.', nut: 'Đổi ngày' });
    if (!ly_do) return;
    try { await api.put(`/ban-ghi/${m.ban_ghi_id}/ngay-xong`, { ngay: moi, ly_do }); xong(''); } catch (e) { xong(loiCua(e)); }
  };
  return <>
    <BaoLoi>{loi}</BaoLoi>
    {!loi && !tat.length && <p className="the mb-3 py-6 text-center text-[13px] text-slate-500">Không có mốc nào quá hạn hoặc tới hạn trong {sap} ngày tới{loc.tim || loc.loai || loc.phu_trach || loc.phan || loc.cua_toi ? ' khớp bộ lọc' : ''}.</p>}
    {/* bảng theo cột thời gian (trái → phải), cuộn ngang; cột trống vẫn hiện để thấy ngày rảnh */}
    <div className="relative"><MuiTenCuon cuonRef={cuonRef} buoc={268} />
    <div ref={cuonRef} className="overflow-x-auto pb-2" data-huong-dan="han-cot-thoi-gian">
      <div className="flex min-w-max items-start gap-3">
        {cot.map((c) => {
          const qua = c.khoa === 'qua_han'; const hom = c.khoa === nay;
          return (
            <section key={c.khoa} aria-label={c.ten} className={clsx('flex w-64 shrink-0 flex-col rounded-xl p-2', qua ? 'bg-rose-50' : hom ? 'bg-orange-50' : 'bg-slate-100/70', toi === c.khoa && 'ring-2 ring-accent-600')}
              {...(!qua && {
                onDragOver: (e) => { if (e.dataTransfer.types.includes('text/plain')) { e.preventDefault(); setToi(c.khoa); } },
                onDragLeave: (e) => { if (!e.currentTarget.contains(e.relatedTarget)) setToi(null); },
                onDrop: (e) => { e.preventDefault(); const k = e.dataTransfer.getData('text/plain'); const m = tat.find((x) => `${x.loai}-${x.ban_ghi_id}-${x.ngay}` === k); if (m) tha(m, c.khoa); },
              })}>
              <h2 className={clsx('mb-2 flex items-baseline gap-1.5 px-1 text-[12px] font-bold uppercase tracking-wide', qua ? 'text-rose-700' : hom ? 'text-orange-700' : 'text-slate-600')}>
                {c.ten}{c.phu && <span className="so font-normal normal-case text-slate-500">{c.phu}</span>}
                <span className="so ml-auto rounded-full bg-white px-1.5 text-[11px] font-semibold text-slate-600">{c.ds.length}</span></h2>
              <ul className="space-y-1.5">
                {c.ds.map((m) => {
                  const Icon = ICON[m.loai]; const keo = KEO_DUOC.includes(m.loai);
                  return (
                    <li key={`${m.loai}-${m.ban_ghi_id}-${m.noi_dung || ''}-${m.ngay}`} draggable={keo || undefined}
                      onDragStart={keo ? (e) => { e.dataTransfer.setData('text/plain', `${m.loai}-${m.ban_ghi_id}-${m.ngay}`); e.dataTransfer.effectAllowed = 'move'; } : undefined}
                      onDragEnd={() => setToi(null)} title={keo ? 'Kéo sang cột khác để đổi ngày' : undefined}
                      className={clsx('rounded-lg border border-slate-200 bg-white px-2.5 py-2', keo && 'cursor-grab active:cursor-grabbing')}>
                      <Link to={`/modules/${m.phan}?record=${m.ban_ghi_id}`} className="flex items-start gap-1.5 text-[13px] font-semibold text-navy-900 hover:text-accent-700 hover:underline">
                        <Icon className="mt-0.5 size-3.5 shrink-0 text-slate-500" aria-label={LOAI_MOC[m.loai]} />
                        <span className="line-clamp-2">{LOAI_MOC[m.loai]}{m.noi_dung && `: ${m.noi_dung}`}</span></Link>
                      <p className="so mt-0.5 truncate text-xs text-slate-500" title={m.ten}>#{m.so} {m.ten}</p>
                      <div className="mt-1.5 flex items-center gap-1.5">
                        <NhanPhan phan={m.phan} ten={TEN_PHAN[m.phan]} />
                        <span className="min-w-0 flex-1 truncate text-[11px] text-slate-500">{m.phu_trach}</span>
                        <span className={clsx('so shrink-0 text-[11px]', qua ? 'font-semibold text-rose-700' : 'text-slate-600')}>
                          {qua ? `Quá ${soNgay(m.ngay, nay)} ngày` : c.den || hom ? `${ngayVN(m.ngay).slice(0, 5)}${m.gio ? ` ${m.gio}` : ''}` : m.gio || ''}</span>
                      </div>
                      {/* cảm ứng: kéo thả không chạy → nút mở cùng hộp như khi thả sang cột khác */}
                      {keo && <div className="mt-2 hidden pointer-coarse:block">
                        <button type="button" onClick={() => (m.loai === 'han_the' ? setDoi({ m, moi: m.ngay }) : setChon(m))}
                          className="nut nut-phu w-full text-[13px]" aria-label={`Đổi ngày ${LOAI_MOC[m.loai]} #${m.so}`}>Đổi ngày…</button></div>}
                    </li>);
                })}
                {!c.ds.length && <li className="px-1 py-3 text-center text-[12px] text-slate-400">Trống</li>}
              </ul>
            </section>);
        })}
      </div>
    </div></div>
    {hopLy}
    {chon && <HopChonNgay tieuDe={`Đổi ngày xưởng xong #${chon.so}`} moTa={`Đang là ${ngayVN(chon.ngay)}.`} ngay={chon.ngay} min={nay}
      dong={() => setChon(null)} chon={(moi) => { const m = chon; setChon(null); tha(m, moi); }} />}
    {doi && (
      <HopGiaHan cu={doi.m.ngay} moi={doi.moi} tieuDe={`Đổi hạn thẻ #${doi.m.so}`} dong={() => setDoi(null)}
        luu={async (x) => { try { await api.patch(`/ban-ghi/${doi.m.ban_ghi_id}`, { han_chot: doi.moi, ...x }); setDoi(null); xong(''); return ''; } catch (e) { return loiCua(e); } }}>
        <label className="block"><span className="nhan-truong">Hạn mới</span>
          <ONgay value={doi.moi} onChange={(e) => e.target.value && setDoi((d) => ({ ...d, moi: e.target.value }))} className="o-nhap" /></label>
      </HopGiaHan>)}
  </>;
}
