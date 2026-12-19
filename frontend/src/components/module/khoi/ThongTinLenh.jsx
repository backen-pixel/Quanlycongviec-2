/**
 * Thông tin lệnh (274, theo QLCV1 ProductionDetail: "Ngày lấy hàng", "Đội ngũ — CRM", "Đơn gốc") — cột Thông tin của thẻ Sản xuất / Lắp đặt.
 *   Deal gốc + Sale phụ trách · đơn gốc (phát sinh / đặt xưởng khác) hoặc thẻ Sản xuất của thẻ Lắp đặt · thẻ Lắp đặt (đơn vị, cột,
 *   ngày lấy hàng: Trễ / Sắp tới) · ngày xưởng dự kiến xong (sửa được, như trang Kế hoạch sản xuất) · các đơn con. Không tiền, không SĐT.
 *   536: thẻ Sản xuất cùng công ty với deal có dòng "Cọc: Đã thu / Chưa thu" (chỉ cờ, không số tiền).
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { CalendarRange, CheckCircle2, Inbox } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { nhanLayHang } from '../../../lib/keHoachXuong';
import { BaoLoi, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { lyDoDung, useCanhBao } from '../NhanCanhBao';
import { useHoiLyDo } from '../HopLyDo';

const KIEU = { phat_sinh: 'Phát sinh', xuong_khac: 'Đặt xưởng khác', lap_dat: 'Thẻ Sản xuất' };

// một thẻ trong chuỗi: số + tên (link khi xem được), công ty, cột
function The({ x }) {
  const ten = <><span className="so text-accent-600">#{x.so}</span> {x.tieu_de}</>;
  return (
    <span className="min-w-0">
      {x.mo_duoc ? <Link to={`/modules/${x.module_ma}?record=${x.id}`} className="font-medium hover:underline">{ten}</Link> : <span className="font-medium">{ten}</span>}
      <span className="text-slate-500"> · {x.cong_ty}{x.buoc ? ` · ${x.buoc}` : ''}</span>
    </span>
  );
}

export default function ThongTinLenh({ the: d, module, duocSua, lan, xong }) {   // xong: tải lại thẻ (dải mốc hạn ở đầu thẻ dời theo ngày xưởng xong)
  const [tt, setTt] = useState(null);
  const dung = useCanhBao([d.id])[d.id]?.tam_dung;   // 505: deal tạm dừng lệnh (thẻ cùng công ty)
  const [loi, setLoi] = useState('');
  const sx = module.ma === 'san_xuat';
  const [coc, setCoc] = useState(null);   // 536: 'da_thu' | 'chua_thu' — chỉ thẻ Sản xuất cùng công ty với deal; khác công ty / lỗi: không hiện
  useEffect(() => { setCoc(null); if (sx) api.get(`/ban-ghi/${d.id}/coc`).then((r) => setCoc(r.data.coc)).catch(() => {}); }, [d.id, lan, sx]);
  const tai = () => api.get(`/ban-ghi/${d.id}/lenh`).then((r) => setTt(r.data)).catch((e) => setLoi(loiCua(e)));
  // 543: đơn phát sinh / làm lại chưa có Lắp đặt riêng → xem đơn gốc có thẻ Lắp đặt không (có thì đơn này đi theo thẻ đó)
  const [ldGoc, setLdGoc] = useState(undefined);
  const gocId = sx && tt && !tt.lap_dat && tt.goc?.kieu === 'phat_sinh' ? tt.goc.id : null;
  useEffect(() => { setLdGoc(undefined); if (gocId) api.get(`/ban-ghi/${gocId}/lenh`).then((r) => setLdGoc(r.data.lap_dat || null)).catch(() => setLdGoc(null)); }, [gocId]);
  useEffect(() => { tai(); }, [d.id, lan]); // eslint-disable-line react-hooks/exhaustive-deps
  const [hoiLy, hopLy] = useHoiLyDo(null);   // 615: đổi ngày đã xếp phải có lý do, Sale được báo
  const datXong = async (ngay) => {
    setLoi('');
    const ly_do = tt.ngay_xong_kh ? await hoiLy('Lý do đổi ngày xưởng xong', true, { moTa: 'Ghi vào nhật ký của lệnh; Sale giữ đơn được báo kèm lý do này.', nut: 'Đổi ngày' }) : undefined;
    if (tt.ngay_xong_kh && !ly_do) return;
    try { await api.put(`/ban-ghi/${d.id}/ngay-xong`, { ngay: ngay || null, ...(ly_do && { ly_do }) }); if (xong) xong(); else tai(); } catch (e) { setLoi(loiCua(e)); }
  };
  if (!tt) return loi ? <BaoLoi>{loi}</BaoLoi> : null;
  const ld = tt.lap_dat;
  const nhan = ld && nhanLayHang(ld.ngay_giao, !!ld.ket_thuc_luc, homNay());
  return (
    <div className="space-y-1.5 text-[13px] text-slate-700">
      {/* 279: thẻ Lắp đặt lập sẵn từ kế hoạch — khoá ở cột đầu tới khi xưởng bàn giao (như cột "Lắp đặt tạm" QLCV1) */}
      {tt.cho_xuong && <p className="rounded-lg bg-fuchsia-50 px-2.5 py-2 text-xs text-fuchsia-900"
        title='Sale đã lên kế hoạch, xưởng chưa bàn giao. Thẻ chưa chuyển cột được cho tới khi xưởng chuyển thẻ Sản xuất tới cột bàn giao Lắp đặt (thường là cột đóng gói).'>
        <b>Lắp đặt tạm</b> · chờ xưởng bàn giao</p>}
      {/* 298: deal gốc đã Thua / huỷ hoặc bị xoá — dừng làm, hỏi Sale (không tự huỷ thẻ) */}
      {tt.deal_dung && <p role="alert" className="rounded-lg bg-rose-50 px-2.5 py-2 text-xs text-rose-800">
        <b>Deal gốc {tt.deal_dung === 'xoa' ? 'đã bị xoá' : 'đã Thua / huỷ'}</b> · tạm dừng, hỏi Sale trước khi làm tiếp</p>}
      {dung && <p role="alert" className="rounded-lg bg-rose-50 px-2.5 py-2 text-xs text-rose-800">
        <b>Tạm dừng · {lyDoDung(dung)}</b> · không chuyển cột, không thêm vật tư — hỏi Sale mở lại lệnh</p>}
      {tt.deal && (
        <p><span className="text-slate-500">Đơn bán: </span>
          {tt.deal.mo_duoc ? <Link to={`/modules/crm?record=${tt.deal.id}`} className="font-medium hover:underline"><span className="so text-accent-600">#{tt.deal.so}</span> {tt.deal.tieu_de}</Link>
            : <span className="font-medium"><span className="so">#{tt.deal.so}</span> {tt.deal.tieu_de}</span>}
          <span className="text-slate-500"> · {tt.deal.cong_ty}</span>
          <span className="block">Sale phụ trách: <b className="font-semibold">{tt.deal.sale || 'Chưa giao'}</b></span></p>)}
      {coc && <p title="Cọc = đợt thanh toán đầu của đơn bán. Không hiện số tiền.">
        <span className="text-slate-500">Cọc: </span><Nhan mau={coc === 'da_thu' ? 'xanh' : 'vang'}>{coc === 'da_thu' ? 'Đã thu' : 'Chưa thu'}</Nhan></p>}
      {tt.goc && <p><span className="text-slate-500">{tt.goc.kieu === 'lap_dat' ? 'Thẻ Sản xuất: ' : `Đơn gốc (${KIEU[tt.goc.kieu] || 'liên kết'}): `}</span><The x={tt.goc} /></p>}
      {sx && (ld ? (
        <div className="rounded-lg bg-slate-50 px-2.5 py-2">
          <p><span className="text-slate-500">Lắp đặt: </span><The x={ld} /></p>
          <p className="mt-0.5 flex flex-wrap items-center gap-1.5">
            Lấy hàng: {ld.ngay_giao ? <b className="so">{ngayVN(ld.ngay_giao)}</b> : <span className="text-slate-400">chưa đặt</span>}
            {nhan && <Nhan mau={nhan[0]}>{nhan[1]}</Nhan>}
            {ld.tiep_nhan_luc ? <span className="flex items-center gap-1 text-emerald-700"><CheckCircle2 className="size-3.5" aria-hidden />đã nhận</span>
              : <span className="flex items-center gap-1 text-amber-700"><Inbox className="size-3.5" aria-hidden />chờ nhận</span>}</p>
        </div>) : gocId && ldGoc ? (
          // 543 (vòng 7): đơn phát sinh / làm lại đi theo thẻ Lắp đặt của đơn gốc, không cần bàn giao Lắp đặt riêng
          <p className="text-slate-600">Lắp đặt: đi theo <The x={ldGoc} /> của đơn gốc <span className="so">#{tt.goc.so}</span> — đội lắp thấy đơn này ở mục "Đơn làm lại đang chờ".</p>
        ) : <p className="text-slate-500">Chưa có đơn vị lắp đặt{gocId && ldGoc === null ? ` (đơn gốc #${tt.goc.so} cũng chưa có)` : ''}.</p>)}
      {sx && !d.ket_thuc_luc && (
        <label className="block" data-huong-dan="ngay-xong-xuong"><span className="nhan-truong flex items-center justify-between gap-2">Xưởng dự kiến xong
          <Link to="/modules/san_xuat/plan" className="flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline"><CalendarRange className="size-3.5" aria-hidden />Kế hoạch</Link></span>
          {duocSua ? <ONgay value={tt.ngay_xong_kh || ''} onChange={(e) => (e.target.value || null) !== tt.ngay_xong_kh && datXong(e.target.value)} className="o-nhap" aria-label="Ngày xưởng dự kiến xong" />
            : <span className="so">{tt.ngay_xong_kh ? ngayVN(tt.ngay_xong_kh) : <span className="text-slate-400">chưa xếp</span>}</span>}</label>)}
      {tt.con.length > 0 && (
        <div><p className="text-slate-500">Đơn con:</p>
          <ul className="mt-0.5 space-y-0.5">{tt.con.map((x) => <li key={x.id} className="flex flex-wrap gap-1"><Nhan mau="lam">{KIEU[x.kieu]}</Nhan><The x={x} /></li>)}</ul></div>)}
      <BaoLoi>{loi}</BaoLoi>
      {hopLy}
    </div>
  );
}
