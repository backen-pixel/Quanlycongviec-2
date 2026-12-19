/**
 * Kế hoạch sản xuất (272) — lịch xưởng của công ty đang chọn: 14 ngày từ thứ Hai, mỗi ngày các đơn xưởng dự kiến làm xong.
 * Kéo đơn từ cột "Chưa xếp lịch" (hoặc ngày khác) thả vào ngày để xếp; thả lại cột trái để bỏ xếp. Ngày quá "sức làm" báo đỏ (không chặn).
 * Không xếp được sau ngày lấy hàng / ngày lắp (hàm SQL chặn; khi kéo, các ngày đó mờ đi). Quyền: xem như Kanban, xếp = sửa thẻ,
 * sức làm = "Chốt / thắng" Sản xuất cả công ty.
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { CalendarRange, ChevronLeft, ChevronRight, Inbox } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { useModules } from '../lib/module';
import { congNgay, dauTuan } from '../lib/lichLap';
import { hanXuong, lichXuong } from '../lib/keHoachXuong';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import { useHoiLyDo } from '../components/module/HopLyDo';
import HopChonNgay from '../components/HopChonNgay';
import MuiTenCuon from '../components/MuiTenCuon';

const THU = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const SO_NGAY = 14;

function TheDon({ b, keo, mo }) {
  const han = hanXuong(b);
  const sua = b.sua && !b.ket_thuc;
  return (
    <div draggable={sua} onDragStart={(e) => { e.dataTransfer.setData('text/plain', b.id); keo(b); }} onDragEnd={() => keo(null)}
      className={clsx('rounded-lg border bg-white px-2.5 py-2 text-[12.5px]', sua ? 'cursor-grab active:cursor-grabbing' : '',
        b.sauHan ? 'border-rose-300' : 'border-slate-200')}>
      {/* kéo từ tên cũng được: dragstart của link nổi lên khung, khung ghi id đè lên URL */}
      <Link to={`/modules/san_xuat?record=${b.id}`} className="block hover:underline">
        <span className="so text-[11px] text-slate-400">#{b.so}</span> <span className="font-medium text-slate-800">{b.tieu_de}</span></Link>
      <p className="mt-0.5 truncate text-[11.5px] text-slate-500">{[b.phan_loai, b.giai_doan, b.phu_trach].filter(Boolean).join(' · ')}</p>
      <p className="mt-1 flex flex-wrap items-center gap-1">
        {han && <span className={clsx('so text-[11px]', b.sauHan ? 'font-semibold text-rose-600' : 'text-slate-600')}>{b.ngay_giao ? 'Lấy hàng' : 'Lắp'} {ngayVN(han).slice(0, 5)}</span>}
        {b.ket_thuc && <Nhan mau="xanh">Xong</Nhan>}
        {b.treKh && <Nhan mau="do">Trễ kế hoạch {ngayVN(b.ngay_xong_kh).slice(0, 5)}</Nhan>}
        {!b.ket_thuc && !b.da_tiep_nhan && <Nhan mau="vang">Chờ tiếp nhận</Nhan>}
        {b.tre && <Nhan mau="do">Trễ hạn cột</Nhan>}
      </p>
      {/* cảm ứng: kéo thả không chạy → nút chọn ngày, gọi cùng hàm xếp như khi thả */}
      {sua && <div className="mt-2 hidden pointer-coarse:block">
        <button type="button" onClick={() => mo(b)} className="nut nut-phu w-full text-[13px]" aria-label={`Xếp ngày xong #${b.so}`}>
          {b.ngay_xong_kh ? 'Đổi ngày…' : 'Xếp ngày…'}</button></div>}
    </div>
  );
}

export default function KeHoachXuong() {
  const { congTy } = useAuth();
  const dsModule = useModules(congTy?.id);
  const coSx = dsModule?.some((m) => m.ma === 'san_xuat');
  const [dau, setDau] = useState(() => dauTuan(homNay()));
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [keo, setKeo] = useState(null);       // đơn đang kéo — làm mờ ngày sau hạn
  const [toi, setToi] = useState(null);       // ô đang rê vào khi kéo
  const [chon, setChon] = useState(null);     // đơn chờ chọn ngày (nút trên máy cảm ứng)
  const cuonRef = useRef(null);
  const [sl, setSl] = useState('');
  const [hoiLy, hopLy] = useHoiLyDo(null);    // 615: đổi ngày đã xếp phải có lý do, Sale được báo
  const tai = useCallback(() => {
    if (!congTy) return;
    api.get('/ban-ghi/ke-hoach-xuong', { params: { cong_ty_id: congTy.id, tu: dau, den: congNgay(dau, SO_NGAY - 1) } })
      .then((r) => { setD(r.data); setSl(r.data.suc_lam?.[congTy.id] ?? ''); }).catch((e) => setLoi(loiCua(e)));
  }, [congTy, dau]);
  useEffect(() => { setD(null); tai(); }, [tai]);

  const sucLam = d?.suc_lam?.[congTy?.id] ?? null;
  const l = lichXuong(d?.the, dau, SO_NGAY, sucLam);
  const hom = homNay();
  const xep = async (id, ngay) => {
    setToi(null); setKeo(null); setLoi('');
    const cu = d?.the?.find((x) => x.id === id)?.ngay_xong_kh ?? null;
    if (cu === (ngay ?? null)) return;
    const ly_do = cu ? await hoiLy('Lý do đổi ngày xưởng xong', true, { moTa: 'Ghi vào nhật ký của lệnh; Sale giữ đơn được báo kèm lý do này.', nut: 'Đổi ngày' }) : undefined;
    if (cu && !ly_do) return;
    try { await api.put(`/ban-ghi/${id}/ngay-xong`, { ngay, ...(ly_do && { ly_do }) }); } catch (e) { setLoi(loiCua(e)); }
    tai();
  };
  const tha = (ngay) => ({
    onDragOver: (e) => { e.preventDefault(); setToi(ngay ?? 'chua'); },
    onDragLeave: (e) => { if (!e.currentTarget.contains(e.relatedTarget)) setToi(null); },
    onDrop: (e) => { e.preventDefault(); const id = e.dataTransfer.getData('text/plain'); if (id) xep(id, ngay); },
  });
  const luuSl = async () => {
    const so = sl === '' ? null : Number(sl);
    if (so === sucLam) return;
    setLoi('');
    try { await api.put('/ban-ghi/suc-lam', { cong_ty_id: congTy.id, so }); tai(); } catch (e) { setLoi(loiCua(e)); setSl(sucLam ?? ''); }
  };

  if (dsModule && !coSx) return <div className="p-8"><BaoLoi>Công ty đang chọn chưa dùng mục Sản xuất.</BaoLoi></div>;
  const daXep = l.ngay.reduce((a, n) => a + n.the.length, 0);
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Sản xuất', 'Kế hoạch sản xuất']} tieuDe="Kế hoạch sản xuất" phu={<span className="text-[13px] text-slate-500">{congTy?.ten}</span>} />
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <div className="flex items-center gap-1">
          <button onClick={() => setDau(congNgay(dau, -7))} className="nut nut-phu !h-10 !px-3" aria-label="Tuần trước"><ChevronLeft className="size-4" aria-hidden /></button>
          <button onClick={() => setDau(dauTuan(hom))} className="nut nut-phu !h-10">Tuần này</button>
          <button onClick={() => setDau(congNgay(dau, 7))} className="nut nut-phu !h-10 !px-3" aria-label="Tuần sau"><ChevronRight className="size-4" aria-hidden /></button>
        </div>
        <span className="so text-[14px] font-semibold">{ngayVN(dau)} – {ngayVN(l.cuoi)}</span>
        <span className="text-[13px] text-slate-500">· {daXep} đơn đã xếp · {l.chuaXep.length} chưa xếp</span>
        <span className="flex-1" />
        <label className="flex items-center gap-2 text-[13px] text-slate-600">Sức làm
          <input type="number" min={1} max={999} value={sl} onChange={(e) => setSl(e.target.value)} onBlur={luuSl} onKeyDown={(e) => e.key === 'Enter' && e.currentTarget.blur()}
            disabled={!d?.sua_suc_lam} placeholder="—" data-huong-dan="suc-lam-xuong" className="o-nhap so !h-10 !w-20 text-center" aria-label="Sức làm (đơn / ngày)" />
          đơn / ngày</label>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {!d ? <div className="h-96 animate-pulse rounded-xl bg-slate-100" /> : (
        <div className="flex flex-col gap-3 lg:flex-row lg:items-start">
          <section {...tha(null)} aria-label="Chưa xếp lịch"
            className={clsx('the shrink-0 p-3 lg:sticky lg:top-4 lg:w-72', toi === 'chua' && 'ring-2 ring-accent-600/50')}>
            <h3 className="mb-2 flex items-center gap-1.5 text-[13px] font-semibold text-slate-900"><Inbox className="size-4 text-slate-400" aria-hidden />Chưa xếp lịch
              <span className="so ml-auto rounded-full bg-slate-100 px-2 text-[11px] text-slate-600">{l.chuaXep.length}</span></h3>
            <div className="space-y-1.5 lg:max-h-[70vh] lg:overflow-y-auto">
              {l.chuaXep.map((b) => <TheDon key={b.id} b={b} keo={setKeo} mo={setChon} />)}
              {!l.chuaXep.length && <p className="py-4 text-center text-[12px] text-slate-400">Đơn nào cũng đã có ngày xong.</p>}
            </div>
            <p className="mt-2 text-[11.5px] text-slate-500">Kéo đơn sang ngày xưởng dự kiến làm xong. Thả lại đây để bỏ xếp.</p>
          </section>
          {/* luôn 7 cột cho thẳng thứ trong tuần; mỗi ngày ≥ 9.5rem cho đủ chữ — hẹp thì cuộn ngang */}
          <div className="relative min-w-0 flex-1"><MuiTenCuon cuonRef={cuonRef} buoc={160} />
          <div ref={cuonRef} className="overflow-x-auto pb-1">
          <div className="grid min-w-[68rem] grid-cols-7 gap-2">
            {l.ngay.map((n, i) => {
              const quaHan = keo && hanXuong(keo) && n.ngay > hanXuong(keo);
              return (
                <section key={n.ngay} {...(quaHan ? {} : tha(n.ngay))} aria-label={`${THU[i % 7]} ${ngayVN(n.ngay)}`}
                  className={clsx('the min-h-[9rem] min-w-0 p-2', n.ngay === hom && 'ring-2 ring-accent-600/40', toi === n.ngay && 'ring-2 ring-accent-600',
                    n.quaTai && 'bg-rose-50/60', quaHan && 'opacity-40', i % 7 === 6 && 'bg-slate-50')}>
                  <h3 className="mb-1.5 flex items-baseline gap-1.5 text-[12.5px] font-semibold text-slate-900">{THU[i % 7]}
                    <span className="so font-normal text-slate-500">{ngayVN(n.ngay).slice(0, 5)}</span>
                    {(n.the.length > 0 || sucLam) && <span className={clsx('so ml-auto rounded-full px-1.5 text-[11px]', n.quaTai ? 'bg-rose-600 text-white' : 'bg-slate-100 text-slate-600')}
                      title={n.quaTai ? 'Quá sức làm' : undefined}>{n.the.length}{sucLam ? `/${sucLam}` : ''}</span>}</h3>
                  <div className="space-y-1.5">{n.the.map((b) => <TheDon key={b.id} b={b} keo={setKeo} mo={setChon} />)}</div>
                </section>);
            })}
          </div></div></div>
        </div>)}
      <p className="mt-3 flex items-center gap-1.5 text-[12px] text-slate-500"><CalendarRange className="size-3.5" aria-hidden />
        Ngày xong là kế hoạch của xưởng; ngày lắp hẹn khách do Sale giữ — muốn dời, bấm "Xin dời ngày lắp" trên thẻ Sản xuất. Đổi ngày đã xếp phải ghi lý do, Sale được báo.</p>
      {hopLy}
      {chon && <HopChonNgay tieuDe={`Ngày xưởng xong #${chon.so}`} ngay={chon.ngay_xong_kh} max={hanXuong(chon) || undefined}
        moTa={chon.ngay_xong_kh ? `Đang xếp ${ngayVN(chon.ngay_xong_kh)}. Đổi ngày phải ghi lý do, Sale được báo.` : 'Chưa xếp lịch.'}
        dong={() => setChon(null)} chon={(ngay) => { setChon(null); xep(chon.id, ngay); }}
        phu={chon.ngay_xong_kh && <button type="button" onClick={() => { setChon(null); xep(chon.id, null); }} className="nut nut-phu mr-auto">Bỏ xếp</button>} />}
    </div>
  );
}
