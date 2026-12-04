/** 416 (3.7): xem trước ảnh hưởng khi dời ngày lắp của deal — hạn cột, ngày hoàn thành của từng thẻ Sản xuất / Lắp đặt sẽ đổi ra sao,
 *  ngày lấy hàng (không tự đổi). Lỗi sẽ gặp (ngày đã qua / trước ngày lấy hàng) báo qua coLoi để khoá nút lưu.
 *  HopDoiNgayLap: hộp dời ngày lắp đã hẹn — xem trước + bên gây trễ + lý do (gợi ý từ hạn chốt của khách). */
import { useEffect, useState } from 'react';
import { ArrowRight } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { ngayVN } from '../../lib/dinhDang';
import { canhBaoDoi } from '../../lib/lapDat';
import { BaoLoi } from '../HuyHieu';
import HopGiaHan from './HopGiaHan';
import { useGoiYKhach } from './khoi/HanChotKhach';

function Doi({ nhan, cu, moi }) {
  if (!cu && !moi) return null;
  return <span>{nhan}: <span className="so">{ngayVN(cu) || '—'}</span>{cu !== moi && <><ArrowRight className="mx-0.5 inline size-3" aria-hidden /><b className="so">{ngayVN(moi) || '—'}</b></>}</span>;
}

export function XemTruocNgayLap({ deal, moi, coLoi, gioLap }) {
  const [x, setX] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    let bo = false;
    setX(null); setLoi('');
    api.get(`/ban-ghi/${deal}/ngay-lap/xem-truoc`, { params: { ngay: moi || '' } })
      .then((r) => { if (!bo) { setX(r.data); coLoi?.(!!r.data.loi); } })
      .catch((e) => { if (!bo) { setLoi(loiCua(e)); coLoi?.(true); } });
    return () => { bo = true; };
  }, [deal, moi, coLoi]);
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!x) return <div className="h-16 animate-pulse rounded-lg bg-slate-100" />;
  return (
    <div className="space-y-2 rounded-lg border border-slate-200 bg-slate-50 p-3 text-[13px]" data-huong-dan="xem-truoc-ngay-lap">
      <p className="font-semibold">Sẽ thay đổi</p>
      <BaoLoi>{x.loi}</BaoLoi>
      {x.duoi_7_ngay && !x.loi && <p className="text-amber-800">Dưới 7 ngày từ hôm nay — xưởng không đủ thời gian theo quy định, hỏi xưởng trước.</p>}
      {x.the.some((t) => t.som_hon_xuong) && <p role="alert" className="rounded bg-rose-50 px-2.5 py-1.5 font-medium text-rose-700 ring-1 ring-rose-200">
        Ngày lắp mới sớm hơn ngày xưởng hoàn thiện (cần thêm 2 ngày giao hàng) hoặc trước hạn xưởng đang giữ — hỏi xưởng trước khi lưu.</p>}
      {!x.the.length ? <p className="text-slate-500">Deal chưa có thẻ Sản xuất / Lắp đặt — chỉ đổi ngày lắp và lịch hẹn.</p> : (
        <ul className="space-y-1.5">
          {x.the.map((t) => (
            <li key={t.id} className={`rounded bg-white px-2.5 py-1.5 ring-1 ${t.som_hon_xuong ? 'ring-rose-300 text-rose-800' : 'ring-slate-200'}`}>
              <span className="font-medium">{t.module} <span className="so">#{t.so}</span></span> <span className="text-slate-500">· {t.cong_ty}{t.phu_trach && ` · ${t.phu_trach}`}</span>
              <span className="mt-0.5 flex flex-wrap gap-x-3 text-slate-700">
                <Doi nhan="Hạn cột" cu={t.han_cu} moi={t.han_moi} />
                {t.module_ma === 'san_xuat' && <Doi nhan="Hoàn thiện" cu={t.ngay_xong_cu} moi={t.ngay_xong_moi} />}
                {t.ngay_giao && <span>Lấy hàng: <span className="so">{ngayVN(t.ngay_giao)}</span> (không tự đổi)</span>}
              </span>
            </li>))}
        </ul>)}
      {/* 496: lịch đội lắp ngày mới — chỉ số đơn, không tên khách; điều phối vẫn quyết đội */}
      {(x.doi_lap || []).map((d) => { const c = canhBaoDoi(d, gioLap); return c && (
        <p key={d.so} className={c.vang ? 'rounded bg-amber-50 px-2.5 py-1.5 font-medium text-amber-800 ring-1 ring-amber-200' : 'text-slate-700'}>
          Lắp đặt #{d.so}: {c.chu}{c.vang && ' — nên hỏi điều phối trước'}</p>); })}
      <p className="text-xs text-slate-500">Phụ trách và người tham gia các thẻ trên được báo kèm lý do.</p>
    </div>
  );
}

export default function HopDoiNgayLap({ deal, cu, moi, dong, luu, gioLap }) {
  const [khoa, setKhoa] = useState(false);
  const goiY = useGoiYKhach(deal);
  return (
    <HopGiaHan cu={cu} moi={moi} dong={dong} luu={luu} goiY={goiY} chan={khoa}
      tieuDe={!moi ? 'Bỏ ngày lắp' : moi < cu ? 'Lắp sớm hơn' : 'Dời ngày lắp'} nut="Đổi ngày lắp">
      <XemTruocNgayLap deal={deal} moi={moi} coLoi={setKhoa} gioLap={gioLap} />
    </HopGiaHan>
  );
}
