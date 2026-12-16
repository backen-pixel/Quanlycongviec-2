/**
 * Dải "ô" dưới mỗi phiếu phát sinh (538, docs/modules/phat-sinh-lien-vai.md): mỗi ô là một việc của một vai. Máy chủ tự tạo / tự đóng ô;
 * giao diện chỉ hiển thị + ba nút: "Đã xem" (tự gọi), "Không cần làm" (hỏi lý do), "+ Thêm ô". Không có số tiền.
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { Plus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { VAI_O, TRANG_THAI_O, oMo, quaHan, sapO, vaiConThem } from '../../../lib/oPhatSinh';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { useHoiLyDo } from '../HopLyDo';

/** Ô của mọi phát sinh của thẻ: { [id phát sinh]: Ô[] }. tai() tải lại (gọi cùng lúc với danh sách phát sinh). */
export function useOPhatSinh(theId) {
  const [o, setO] = useState({});
  const tai = useCallback(() => api.get(`/hanh-trinh/${theId}/phat-sinh-o`)
    .then((r) => setO(Object.fromEntries(r.data.map((x) => [x.phat_sinh_id, x.o])))).catch(() => setO({})), [theId]);
  return [o, tai];
}

export default function OPhatSinh({ psId, ds = [], theId, suaDuoc, chiXem, tai }) {
  const [loi, setLoi] = useState('');
  const [menu, setMenu] = useState(false);
  const [moThem, setMoThem] = useState(null);   // 542: { vai, the, ghi } — hộp "Thêm ô" chọn thẻ + lời ghi
  const [dsThe, setDsThe] = useState(null);
  const [hoi, hopHoi] = useHoiLyDo(null);
  const daXem = useRef(new Set());
  const hom = homNay();

  useEffect(() => {   // ô của mình chưa xem → báo đã xem một lần
    if (chiXem) return;
    ds.filter((o) => o.la_toi && o.trang_thai === 'chua_xem' && !daXem.current.has(o.id)).forEach((o) => {
      daXem.current.add(o.id);
      api.post(`/hanh-trinh/phat-sinh/o/${o.id}/xem`).then(() => tai?.()).catch(() => {});
    });
  }, [ds, chiXem, tai]);

  async function chay(fn) { setLoi(''); try { await fn(); await tai?.(); } catch (e) { setLoi(loiCua(e)); } }
  async function dong(o) {
    const ly = await hoi(`Đóng ô "${VAI_O[o.vai] || o.vai}" — không cần làm?`, true, { toiThieu: 10, nut: 'Đóng ô', moTa: 'Ghi rõ vì sao ô này không cần làm (ít nhất 10 ký tự). Lý do được lưu trên ô.' });
    if (ly) chay(() => api.post(`/hanh-trinh/phat-sinh/o/${o.id}/dong`, { ly_do: ly }));
  }
  // ô Xưởng / Lịch lắp: chọn thẻ Sản xuất / Lắp đặt cụ thể + lời ghi cho người giữ ô (không có thì người giữ chỉ thấy tên loại phát sinh)
  const MA_THE = { xuong: 'san_xuat', lich_lap: 'ldvc' };
  const them = (vai) => {
    setMenu(false);
    setMoThem({ vai, the: '', ghi: '' });
    if (MA_THE[vai] && dsThe === null) api.get(`/hanh-trinh/${theId}/the-du-an`).then((r) => setDsThe(r.data)).catch(() => setDsThe([]));
  };
  const theChon = moThem && MA_THE[moThem.vai] ? (dsThe || []).filter((x) => x.ma === MA_THE[moThem.vai] && x.con_mo) : [];
  const guiThem = () => {
    const { vai, the, ghi } = moThem;
    setMoThem(null);
    chay(() => api.post(`/hanh-trinh/phat-sinh/${psId}/o`, { vai, the: the || null, ghi: ghi.trim() || null }));
  };
  const con = vaiConThem(ds);

  return (
    <div className="mt-1.5 space-y-1 border-l-2 border-slate-200 pl-3" data-huong-dan="o-phat-sinh">
      {sapO(ds, hom).map((o) => {
        const [tt, mau] = TRANG_THAI_O[o.trang_thai] || [o.trang_thai, 'xam'];
        const tre = quaHan(o, hom);
        const khac = o.the && o.the.id !== theId;
        return (
          <div key={o.id} className={oMo(o) ? 'text-[12.5px]' : 'text-[12.5px] opacity-60'}>
            <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
              <span className="font-semibold text-navy-900">{o.tieu_de || VAI_O[o.vai] || o.vai}</span>
              <span className={o.nguoi_giu ? 'text-slate-600' : 'text-slate-400'}>{o.la_toi ? 'Bạn' : o.nguoi_giu || 'Chưa có người giữ'}</span>
              <Nhan mau={mau}>{tt}</Nhan>
              {o.han && <span className={tre ? 'font-semibold text-rose-600' : 'text-slate-500'}>Hạn {ngayVN(o.han)}{tre && ' · quá hạn'}</span>}
              {khac && (chiXem || !o.the.module ? <span className="text-slate-500">Thẻ #{o.the.so}</span>
                : <Link to={`/modules/${o.the.module}?record=${o.the.id}`} className="text-accent-700 hover:underline">Thẻ #{o.the.so}</Link>)}
              {!chiXem && oMo(o) && (o.la_toi || suaDuoc) && <button type="button" onClick={() => dong(o)} className="ml-auto text-xs font-semibold text-slate-500 hover:text-rose-600 hover:underline">Không cần làm</button>}
            </div>
            {o.trang_thai === 'khong_can' && o.dong_ly_do && <p className="text-xs text-slate-500">Lý do: {o.dong_ly_do}</p>}
          </div>);
      })}
      {!chiXem && suaDuoc && con.length > 0 && (
        <div className="relative">
          <button type="button" onClick={() => setMenu(!menu)} aria-expanded={menu} className="flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline"><Plus className="size-3.5" aria-hidden />Thêm ô</button>
          {menu && <ul className="absolute left-0 z-10 mt-1 min-w-44 rounded-lg border border-slate-200 bg-white p-1 shadow-lg">
            {con.map((v) => <li key={v}><button type="button" onClick={() => them(v)} className="block w-full rounded px-2.5 py-1.5 text-left text-[13px] hover:bg-slate-50">{VAI_O[v]}</button></li>)}</ul>}
        </div>)}
      <BaoLoi>{loi}</BaoLoi>
      {hopHoi}
      {moThem && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setMoThem(null); } }}>
          <HopThoai tieuDe={`Thêm ô "${VAI_O[moThem.vai] || moThem.vai}"`} moTa="Người giữ ô được báo và thấy lời ghi dưới đây." dong={() => setMoThem(null)}
            chan={<><button type="button" onClick={() => setMoThem(null)} className="nut nut-phu">Huỷ</button>
              <button type="button" onClick={guiThem} className="nut nut-chinh">Thêm ô</button></>}>
            <div className="space-y-3">
              {MA_THE[moThem.vai] && (
                <label className="block"><span className="nhan-truong">Thẻ nhận ô</span>
                  <select value={moThem.the} onChange={(e) => setMoThem({ ...moThem, the: e.target.value })} className="o-nhap">
                    <option value="">{dsThe === null ? 'Đang tải…' : '— Máy tự chọn —'}</option>
                    {theChon.map((x) => <option key={x.id} value={x.id}>{x.nhan}</option>)}</select></label>)}
              <label className="block"><span className="nhan-truong">Ghi cho người giữ ô</span>
                <textarea value={moThem.ghi} onChange={(e) => setMoThem({ ...moThem, ghi: e.target.value })} rows={3} maxLength={2000} className="o-nhap !h-auto py-2"
                  placeholder="Ví dụ: khách đổi màu cánh tủ dưới sang trắng mờ, 2 tấm đã cắt bỏ" /></label>
              <p className="text-xs text-slate-500">Không ghi số tiền hay số điện thoại khách: người giữ ô có thể không được xem các thông tin đó.</p>
            </div>
          </HopThoai>
        </div>)}
    </div>
  );
}
