/**
 * Dải "Tình trạng" đầu trang dự án (docs/29): bốn câu trả lời ngay — đang ở đâu, việc tiếp theo, ai đang giữ, có trễ không.
 * Số tính ở lib/dieuKhienDuAn.js trên dữ liệu đã có quyền. Thẻ đang giữ chỉ có tóm tắt → không đoán việc, ghi "cần quyền ở …".
 */
import { CHANG7, phanTramHoanThanh } from '../../../lib/duAn';
import { chang7ChiTiet } from '../../../lib/duAnChiTiet';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { ngayLapHienTai, quaHanViec, tinhTrang } from '../../../lib/dieuKhienDuAn';
import { Nhan } from '../../HuyHieu';
import { hanChu, NhanDuBao } from '../TheDuAn';

// bản vẽ Stitch (chi-tiet-du-an-trung-tam-dieu-khien): 4 thẻ rời; thẻ đầu có thanh % hoàn thành
function O({ nhan, chinh, phu, them, thanh }) {
  return (
    <div className="the min-w-0 px-4 py-3 sm:px-5 sm:py-4">
      <div className="nhan-nho">{nhan}</div>
      <div className="mt-1 flex flex-wrap items-center gap-2 text-[15px] font-semibold text-navy-900"><span className="min-w-0 truncate">{chinh}</span>{them}</div>
      {phu && <div className="mt-0.5 truncate text-xs text-slate-500">{phu}</div>}
      {thanh != null && <div className="mt-2 h-1.5 rounded-full bg-slate-100" aria-hidden><div className="h-full rounded-full bg-accent-600" style={{ width: `${thanh}%` }} /></div>}
    </div>
  );
}

export default function TinhTrang({ d }) {
  const hom = homNay();
  const { db, giu, viec } = tinhTrang(d, hom);
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  const c7 = chang7ChiTiet(d);
  const vThe = viec && the.get(viec.ban_ghi_id);
  const nl = ngayLapHienTai(d);   // một ngày để báo khách: ngày muộn nhất còn phải lắp
  return (
    <section aria-label="Tình trạng dự án" className="mb-4 grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
      <O nhan="Đang ở đâu" chinh={CHANG7.find(([m]) => m === c7)[1]}
        them={<span className="so text-xs font-normal text-slate-500">{phanTramHoanThanh(c7)}%</span>} thanh={phanTramHoanThanh(c7)}
        phu={d.deal.don_cho && c7 === 'cho_xuong_nhan' ? `Đơn ở CRM ${d.deal.don_cho.cong_ty}, chờ tạo lệnh`   // 648
          : giu ? [giu.cong_ty, giu.buoc && `cột ${giu.buoc}`].filter(Boolean).join(' · ') : null} />
      <O nhan="Việc tiếp theo"
        chinh={viec ? viec.tieu_de : giu && !giu.mo_duoc ? 'Chưa xem được' : 'Không còn việc mở'}
        them={viec?.dang_chan ? <Nhan mau="do">Đang chặn</Nhan> : viec && quaHanViec(viec, hom) ? <Nhan mau="vang">Quá hạn</Nhan> : null}
        phu={viec ? [viec.nguoi_lam || 'Chưa giao', viec.han && `hạn ${ngayVN(viec.han)}`, vThe && `${vThe.module} #${vThe.so}`].filter(Boolean).join(' · ')
          : giu && !giu.mo_duoc ? `Cần quyền ở ${giu.cong_ty}` : ''} />
      <O nhan="Ai đang giữ" chinh={giu ? giu.phu_trach || 'Chưa giao phụ trách' : 'Dự án đã xong'}
        phu={giu && `Phụ trách ${giu.module} #${giu.so}`} />
      <O nhan="Có trễ không" chinh={<NhanDuBao p={db} />}
        phu={db.chang === 'xong' ? 'Đã xong' : nl ? `Ngày lắp hiện tại ${ngayVN(nl.ngay)}${nl.so_lan > 1 ? ` (${nl.so_lan} lần lắp)` : ''}${db.han_dang_chay ? ` · ${hanChu(db)}` : ''}`
          : db.han_dang_chay ? hanChu(db) : 'Chưa có ngày lắp'} />
    </section>
  );
}
