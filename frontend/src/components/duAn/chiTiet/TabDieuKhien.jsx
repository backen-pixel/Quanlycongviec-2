/**
 * Tab Điều khiển của trang dự án (docs/29): mọi con số và mốc của MỘT dự án trên một màn, mỗi khối có nút Xem sang tab chi tiết.
 * Nguồn — chỉ API đã có quyền, không mở thêm dữ liệu:
 *   d (chi_tiet_du_an 285): việc, phát sinh, nhật ký, lịch sử đổi hạn — của thẻ mình xem đủ · /giai-doan (403) · /dieu-khien (450):
 *   đề nghị đổi hạn đang chờ + phát sinh ảnh hưởng hạn · /han/khach (417, chỉ người xem deal) · vật tư từng thẻ Sản xuất mở được (264) ·
 *   /tien (286: không có quyền xem tiền → 403 → KHÔNG hiện khối Tiền) · /so (422, chỉ người xem deal).
 */
import { useEffect, useState } from 'react';
import api, { loiCua } from '../../../lib/api';
import { homNay, tienVN } from '../../../lib/dinhDang';
import { mocHan, phatSinhSo, vatTuSo, viecTheoThe } from '../../../lib/dieuKhienDuAn';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { BangGiaiDoan, BangViec, DeNghiCho, GiaHan, Khoi, MocHan, NhatKyGan, OSo, ThieuQuyen } from './KhoiDieuKhien';
import PhatSinhDangMo from './PhatSinhDangMo';
import { DeNghiHanCho } from '../../module/DeNghiHan';

/** GET url (null = không gọi) → { data } | { loi, ma } | {} khi đang tải. lan đổi → tải lại. */
function useLay(url, lan) {
  const [s, setS] = useState({});
  useEffect(() => {
    let con = true; setS({});
    if (url) api.get(url).then((r) => con && setS({ data: r.data })).catch((e) => con && setS({ loi: loiCua(e), ma: e.response?.status }));
    return () => { con = false; };
  }, [url, lan]);
  return s;
}

const CHO = <div className="h-16 animate-pulse rounded-lg bg-slate-100" />;
const LOAI_SO = { quyet_dinh: ['Quyết định', 'lam'], rui_ro: ['Rủi ro', 'vang'], hop: ['Biên bản họp', 'xam'] };

export default function TabDieuKhien({ d, mo }) {
  const hom = homNay();
  const deal = d.deal;
  const gd = useLay(`/du-an/${deal.id}/giai-doan`);
  const [lanDn, setLanDn] = useState(0);   // N14: duyệt / từ chối đề nghị ngay ở đây → tải lại hai danh sách + chuông
  const dk = useLay(`/du-an/${deal.id}/dieu-khien`, lanDn);
  const choToi = useLay('/han/de-nghi', lanDn).data || [];   // đề nghị chờ CHÍNH MÌNH duyệt (415); máy chủ vẫn tự kiểm quyền duyệt
  const hck = useLay(deal.xem ? `/han/khach/${deal.id}` : null);
  const tien = useLay(deal.xem ? `/du-an/${deal.id}/tien` : null);
  const so = useLay(deal.xem ? `/du-an/${deal.id}/so` : null);
  const sx = d.the.filter((x) => x.module_ma === 'san_xuat');
  const vt = useVatTu(sx.filter((x) => x.mo_duoc).map((x) => x.id).join(','));
  const the = new Map([deal, ...d.the].map((x) => [x.id, x]));
  const ps = phatSinhSo(d.phat_sinh, dk.data?.ps_han);
  const idDn = new Set((dk.data?.de_nghi || []).map((r) => r.id));
  const dnToi = choToi.filter((r) => idDn.has(r.id));
  const dnKhac = dk.data?.de_nghi?.filter((r) => !dnToi.some((x) => x.id === r.id));
  const taiDn = () => { setLanDn((x) => x + 1); window.dispatchEvent(new Event('thong-bao-moi')); };
  const coTien = tien.data || (tien.loi && tien.ma !== 403);   // 403 = không có quyền xem tiền → ẩn hẳn khối

  return (
    <div className="space-y-4" data-huong-dan="dieu-khien-du-an">
      <Khoi tieuDe="5 giai đoạn × từng phần" xem={() => mo('tong_quan')}>
        {gd.loi ? <BaoLoi>{gd.loi}</BaoLoi> : gd.data ? <BangGiaiDoan d={d} gd={gd.data} /> : CHO}
      </Khoi>

      <div className="grid gap-4 lg:grid-cols-2">
        <Khoi tieuDe="Mốc hạn" xem={() => mo('tien_do')}>
          {deal.xem && !hck.data && !hck.loi ? CHO : <MocHan moc={mocHan(d, hck.data || null)} hom={hom} />}
        </Khoi>
        <Khoi tieuDe="Việc theo từng thẻ" xem={() => mo('cong_viec')}><BangViec ds={viecTheoThe(d, hom)} /></Khoi>
      </div>

      <div className={`grid gap-4 ${coTien ? 'md:grid-cols-3' : 'md:grid-cols-2'}`}>
        <Khoi tieuDe="Phát sinh" xem={() => mo('cong_viec')}>
          <div className="grid grid-cols-3 gap-2">
            <OSo nhan="Đang mở" so={ps.mo} mau={ps.mo ? 'text-amber-700' : undefined} />
            <OSo nhan="Có phí" so={ps.co_phi} />
            <OSo nhan="Ảnh hưởng hạn" so={dk.data ? ps.anh_huong_han : '…'} phu={ps.so_ngay ? `+${ps.so_ngay} ngày` : undefined} />
          </div>
          {dk.loi && <p className="mt-2 text-xs text-slate-500">Chưa đọc được số ảnh hưởng hạn: {dk.loi}</p>}
          <ThieuQuyen d={d} />
        </Khoi>
        <Khoi tieuDe="Vật tư" xem={() => mo('vat_tu')}>
          {!sx.length ? <p className="py-3 text-[13px] text-slate-500">Chưa có thẻ Sản xuất.</p>
            : !sx.some((x) => x.mo_duoc) ? null : vt.loi ? <BaoLoi>{vt.loi}</BaoLoi> : !vt.data ? CHO : (() => { const v = vatTuSo(vt.data); return (
              <div className="grid grid-cols-3 gap-2">
                <OSo nhan="Chờ mua" so={v.cho_mua} mau={v.cho_mua ? 'text-amber-700' : undefined} /><OSo nhan="Đã đặt" so={v.da_dat} /><OSo nhan="Đã về" so={v.da_ve} mau="text-emerald-700" />
              </div>); })()}
          <ThieuQuyen d={d} chi="san_xuat" />
        </Khoi>
        {coTien && (
          <Khoi tieuDe="Tiền" xem={() => mo('vat_tu')}>
            {tien.loi ? <BaoLoi>{tien.loi}</BaoLoi> : (
              <div className="grid grid-cols-3 gap-2">
                <OSo nhan="Doanh thu" so={tien.data.doanh_thu == null ? '—' : tienVN(tien.data.doanh_thu)} phu={tien.data.doanh_thu == null ? 'Chưa lập hoá đơn' : undefined} />
                <OSo nhan="Đã thu" so={tien.data.doanh_thu == null ? '—' : tienVN(tien.data.da_thu)} mau="text-emerald-700" />
                <OSo nhan="Còn phải thu" so={tien.data.con_phai_thu == null ? '—' : tienVN(tien.data.con_phai_thu)} mau={tien.data.con_phai_thu > 0 ? 'text-amber-700' : undefined} />
              </div>)}
          </Khoi>)}
      </div>

      <PhatSinhDangMo dealId={deal.id} />

      <div className="grid gap-4 lg:grid-cols-2">
        <Khoi tieuDe="Đề nghị đổi hạn đang chờ">{dk.loi ? <BaoLoi>{dk.loi}</BaoLoi> : <>
          {dnToi.length > 0 && <div className="mb-2 overflow-hidden rounded-lg border border-amber-200"><DeNghiHanCho ds={dnToi} tai={taiDn} /></div>}
          {(!dnToi.length || dnKhac.length > 0) && <DeNghiCho ds={dnKhac} the={the} />}</>}</Khoi>
        <Khoi tieuDe="Lịch sử đổi hạn" xem={() => mo('ho_so')}><GiaHan d={d} the={the} /><ThieuQuyen d={d} /></Khoi>
      </div>

      <div className={`grid gap-4 ${deal.xem ? 'lg:grid-cols-2' : ''}`}>
        {deal.xem && (
          <Khoi tieuDe="Sổ quyết định – rủi ro" xem={() => mo('ho_so')}>
            {so.loi ? <BaoLoi>{so.loi}</BaoLoi> : !so.data ? CHO : !so.data.length ? <p className="py-3 text-[13px] text-slate-500">Sổ còn trống.</p> : (
              <ul className="divide-y divide-slate-100">
                {so.data.slice(0, 3).map((x) => { const [ten, mau] = LOAI_SO[x.loai] || [x.loai, 'xam']; return (
                  <li key={x.id} className="py-2 text-[13px]"><div className="mb-0.5 flex items-center gap-2 text-xs text-slate-500"><Nhan mau={mau}>{ten}</Nhan>{x.nguoi}</div>
                    <p className="line-clamp-2 text-slate-800">{x.noi_dung}</p></li>); })}
              </ul>)}
          </Khoi>)}
        <Khoi tieuDe="Nhật ký gần đây" xem={() => mo('ho_so')}><NhatKyGan d={d} the={the} /></Khoi>
      </div>
    </div>
  );
}

/** Vật tư của các thẻ Sản xuất mở được (ids nối bằng dấu phẩy để effect so sánh được) → { data: mọi yêu cầu } | { loi }. */
function useVatTu(ids) {
  const [s, setS] = useState({});
  useEffect(() => {
    let con = true; setS({});
    Promise.all(ids ? ids.split(',').map((id) => api.get(`/ban-ghi/${id}/vat-tu`).then((r) => r.data)) : [])
      .then((ds) => con && setS({ data: ds.flat() })).catch((e) => con && setS({ loi: loiCua(e) }));
    return () => { con = false; };
  }, [ids]);
  return s;
}
