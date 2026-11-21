/**
 * Kiểu xem "Tổng quan" của trang module (047, 052): số liệu theo kỳ + chênh lệch kỳ trước, việc cần chú ý, phễu theo giai đoạn,
 * nguồn lead, theo khu vực (khi công ty có ≥ 2 khu vực), hoạt động gần đây, người phụ trách, quá hạn.
 * Chỉ thẻ người xem thấy; giá trị tiền chỉ hiện khi có quyền xem tiền. CRM một thẻ đi suốt: phễu = giai đoạn đang mở + chốt / thua trong kỳ.
 * Không truyền tu / den → kỳ = tháng này (kiểu xem Tổng quan trong trang module).
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { AlarmClockOff, CalendarClock, CheckCircle2, Clock, MessageSquare, Minus, Percent, PlusCircle, ArrowRightCircle,
  TrendingDown, TrendingUp, UserPlus, UserRoundX, XCircle } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, TheSo } from '../HuyHieu';
import { CotNgang } from '../BieuDoCot';
import { tienGon } from '../../lib/module';
import { gioNgayVN, ngayVN } from '../../lib/dinhDang';

const NGUON = { facebook: 'Facebook', zalo: 'Zalo', khac: 'Nhập tay / khác' };

/** Một dòng thanh ngang: nhãn, số (+ giá trị), thanh tỉ lệ. */
function Thanh({ nhan, so, toiDa, phu, mau = 'bg-accent-600', dam }) {
  const pt = toiDa ? Math.max(so ? 3 : 0, Math.round((100 * so) / toiDa)) : 0;
  return (
    <div>
      <div className="mb-1 flex items-baseline justify-between gap-3 text-[13px]">
        <span className={clsx('truncate', dam && 'font-semibold')}>{nhan}</span>
        <span className="shrink-0 tabular-nums text-slate-600"><b className="text-navy-900">{so}</b>{phu ? ` · ${phu}` : ''}</span>
      </div>
      <div className="h-2.5 rounded-full bg-slate-100"><div className={clsx('h-2.5 rounded-full', mau)} style={{ width: `${pt}%` }} /></div>
    </div>
  );
}

/** Chênh lệch so với kỳ trước: chữ + mũi tên (không chỉ màu). `nguoc`: giảm là tốt (thua). `dinhDang`: cách hiện số chênh. */
function lech(nay, truoc, { nguoc, dinhDang = String, donVi = '' } = {}) {
  if (nay == null || truoc == null) return [null, ''];
  const d = Number(nay) - Number(truoc);
  if (!d) return [<span key="b" className="inline-flex items-center gap-1"><Minus className="size-3.5" aria-hidden />bằng kỳ trước</span>, 'text-slate-500'];
  const tot = nguoc ? d < 0 : d > 0;
  const Icon = d > 0 ? TrendingUp : TrendingDown;
  return [<span key="l" className="inline-flex items-center gap-1"><Icon className="size-3.5" aria-hidden />{d > 0 ? '+' : '−'}{dinhDang(Math.abs(d))}{donVi} so với kỳ trước</span>,
    tot ? 'text-emerald-600' : 'text-rose-600'];
}

const HD = {
  tao: [PlusCircle, 'tạo thẻ'], buoc: [ArrowRightCircle, 'chuyển giai đoạn'], binh_luan: [MessageSquare, 'bình luận'],
};

export default function TongQuan({ congTyId, moduleId, laCrm, onMo, tu, den }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    let bo = false;
    setD(null); setLoi('');
    api.get('/ban-ghi/tong-quan', { params: { cong_ty_id: congTyId, module_id: moduleId, ...(tu && den ? { tu, den } : {}) } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTyId, moduleId, tu, den]);

  if (d === null) return <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">{[1, 2, 3, 4].map((i) => <div key={i} className="h-28 animate-pulse rounded-2xl bg-slate-100" />)}</div>;
  if (d === false) return <BaoLoi>{loi}</BaoLoi>;

  // chỉ thấy tiền một phần thẻ (vd quản lý: tiền của mình, thẻ của cả nhóm) → ghi rõ, không để tưởng là tổng đủ
  const tien = (v) => (d.xem_tien && v != null ? `${tienGon(v)} đ${d.tien_mot_phan ? ' (một phần)' : ''}` : null);
  const chuaGiao = (d.theo_nguoi || []).find((x) => !x.id)?.mo || 0;
  const dangChay = (d.theo_buoc || []).filter((b) => b.loai !== 'thang' && b.loai !== 'huy');
  const ketThuc = (d.theo_buoc || []).filter((b) => b.loai === 'thang' || b.loai === 'huy');
  const toiDaBuoc = Math.max(1, ...(d.theo_buoc || []).map((b) => b.so));
  const toiDaNguon = Math.max(1, ...(d.theo_nguon || []).map((x) => x.so));
  const k = d.ky; const kt = d.ky_truoc || {};
  const chuY = [
    [AlarmClockOff, 'Quá hạn xử lý', d.qua_han, d.qua_han ? 'text-rose-600' : ''],
    [CalendarClock, 'Đến hạn hôm nay', d.hom_nay, d.hom_nay ? 'text-amber-600' : ''],
    [UserRoundX, 'Chưa giao phụ trách', chuaGiao, chuaGiao ? 'text-amber-600' : ''],
  ];
  const kyChu = k ? `${ngayVN(k.tu)} – ${ngayVN(k.den)}` : '';
  const [lMoi, mMoi] = lech(k?.moi, kt.moi);
  const [lChot, mChot] = lech(k?.chot, kt.chot);
  const [lThua, mThua] = lech(k?.thua, kt.thua, { nguoc: true });
  const [lTl, mTl] = lech(k?.ti_le_chot, kt.ti_le_chot, { donVi: ' điểm' });
  const [lTien, mTien] = d.xem_tien ? lech(k?.chot_gia_tri ?? 0, kt.chot_gia_tri ?? 0, { dinhDang: tienGon, donVi: ' đ' }) : [null, ''];

  return (
    <div className="space-y-4">
      {k ? (
        <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-5">
          <TheSo nhan="Mới trong kỳ" so={k.moi} icon={UserPlus} tong="lam" phu={lMoi} phuMau={mMoi} />
          <TheSo nhan="Đang xử lý" so={d.mo} icon={Clock} tong="vang" phu={tien(d.mo_gia_tri) || `${d.moi_7_ngay} mới 7 ngày`} />
          <TheSo nhan={laCrm ? 'Đã chốt trong kỳ' : 'Hoàn thành trong kỳ'} so={k.chot} icon={CheckCircle2} tong="xanh" phu={lChot} phuMau={mChot} />
          <TheSo nhan={laCrm ? 'Thua / huỷ trong kỳ' : 'Huỷ trong kỳ'} so={k.thua} icon={XCircle} tong="do" phu={lThua} phuMau={mThua} />
          <TheSo nhan={laCrm ? 'Tỉ lệ chốt trong kỳ' : 'Tỉ lệ hoàn thành'} so={k.ti_le_chot ?? '—'} donVi={k.ti_le_chot != null ? '%' : ''} icon={Percent} tong="tim" phu={lTl} phuMau={mTl} />
        </div>
      ) : (
        <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
          <TheSo nhan="Mới 7 ngày" so={d.moi_7_ngay} icon={UserPlus} tong="lam" />
          <TheSo nhan="Đang xử lý" so={d.mo} icon={Clock} tong="vang" phu={tien(d.mo_gia_tri)} />
          <TheSo nhan={laCrm ? 'Đã chốt tháng này' : 'Hoàn thành tháng này'} so={d.chot_thang_nay} icon={CheckCircle2} tong="xanh" phu={tien(d.chot_thang_nay_gia_tri) || `${d.thua_thang_nay} thua`} />
          <TheSo nhan={laCrm ? 'Tỉ lệ chốt 90 ngày' : 'Tỉ lệ hoàn thành 90 ngày'} so={d.ti_le_chot_90 ?? '—'} donVi={d.ti_le_chot_90 != null ? '%' : ''} icon={Percent} tong="tim" />
        </div>
      )}
      {k && (
        <p className="text-xs text-slate-500">Kỳ {kyChu}, so với kỳ trước {ngayVN(kt.tu)} – {ngayVN(kt.den)}.
          {lTien && <> Giá trị chốt trong kỳ: <b className="text-navy-900">{tien(k.chot_gia_tri ?? 0)}</b> <span className={clsx('font-semibold', mTien)}>{lTien}</span></>}</p>
      )}

      <div className="grid gap-3 sm:grid-cols-3">
        {chuY.map(([Icon, nhan, so, mau]) => (
          <div key={nhan} className="the flex items-center gap-3 px-4 py-3 text-[13px]">
            <Icon className={clsx('size-4 shrink-0', mau || 'text-slate-400')} aria-hidden />
            <span className="flex-1 font-semibold">{nhan}</span>
            <b className={clsx('tabular-nums', mau)}>{so}</b>
          </div>
        ))}
      </div>

      <div className="grid gap-4 xl:grid-cols-[minmax(0,1fr)_360px]">
        <div className="space-y-4">
          <section className="the space-y-4 p-5">
            <h3 className="font-semibold">Phễu theo giai đoạn</h3>
            <div className="space-y-3">
              {dangChay.map((b) => <Thanh key={b.id} nhan={b.ten} so={b.so} toiDa={toiDaBuoc} phu={tien(b.gia_tri)} />)}
            </div>
            {ketThuc.length > 0 && (
              <div className="space-y-3 border-t border-slate-100 pt-4">
                <h4 className="text-xs font-semibold text-slate-500">{k ? 'Kết thúc trong kỳ' : 'Kết thúc trong tháng'}</h4>
                {ketThuc.map((b) => <Thanh key={b.id} nhan={b.ten} so={b.so} toiDa={toiDaBuoc} phu={tien(b.gia_tri)} dam
                  mau={b.loai === 'thang' ? 'bg-emerald-500' : 'bg-rose-400'} />)}
              </div>
            )}
          </section>

          {d.so_khu_vuc >= 2 && (
            <section className="the space-y-4 p-5">
              <h3 className="font-semibold">Theo khu vực <span className="font-normal text-slate-500">đang xử lý</span></h3>
              {(d.theo_khu_vuc || []).length ? (
                <>
                  <CotNgang ds={d.theo_khu_vuc.map((x) => ({ ten: x.ten, so: x.mo }))} donVi="Đang xử lý" tieuDe="Thẻ đang xử lý theo khu vực" />
                  <table className="w-full text-[13px]">
                    <thead><tr className="text-left text-xs text-slate-500"><th className="py-1.5 font-medium">Khu vực</th>
                      <th className="py-1.5 pl-3 text-right font-medium">{laCrm ? 'Chốt trong kỳ' : 'Xong trong kỳ'}</th>
                      {d.xem_tien && <th className="py-1.5 pl-3 text-right font-medium">Giá trị chốt</th>}</tr></thead>
                    <tbody className="divide-y divide-slate-100">
                      {d.theo_khu_vuc.map((x) => (
                        <tr key={x.id || 'chua'}><td className={clsx('py-1.5', !x.id && 'text-amber-700')}>{x.ten}</td>
                          <td className="py-1.5 pl-3 text-right tabular-nums">{x.chot}</td>
                          {d.xem_tien && <td className="py-1.5 pl-3 text-right tabular-nums">{x.gia_tri != null ? tienGon(x.gia_tri) : '—'}</td>}</tr>
                      ))}
                    </tbody>
                  </table>
                </>
              ) : <p className="text-[13px] text-slate-500">Chưa có thẻ đang xử lý hay chốt trong kỳ.</p>}
            </section>
          )}
        </div>

        <div className="space-y-4">
          <section className="the space-y-3 p-5">
            <h3 className="font-semibold">{laCrm ? 'Nguồn lead' : 'Nguồn'} <span className="font-normal text-slate-500">30 ngày</span></h3>
            {(d.theo_nguon || []).length ? d.theo_nguon.map((x) => (
              <Thanh key={x.nguon} nhan={NGUON[x.nguon] || x.nguon} so={x.so} toiDa={toiDaNguon} />
            )) : <p className="text-[13px] text-slate-500">Chưa có thẻ mới.</p>}
          </section>

          {(d.theo_trang || []).length > 0 && (
            <section className="the space-y-3 p-5">
              <h3 className="font-semibold">Lead theo Trang / OA <span className="font-normal text-slate-500">30 ngày</span></h3>
              {d.theo_trang.map((x) => (
                <Thanh key={x.trang} nhan={x.trang} so={x.so} toiDa={Math.max(1, ...d.theo_trang.map((y) => y.so))} />
              ))}
            </section>
          )}

          <section className="the p-5">
            <h3 className="mb-2 font-semibold">Quá hạn</h3>
            {(d.qua_han_ds || []).length ? (
              <ul className="divide-y divide-slate-100">
                {d.qua_han_ds.map((x) => (
                  <li key={x.id}>
                    <button onClick={() => onMo?.(x.id)} className="flex w-full items-center gap-3 py-2 text-left text-[13px] hover:bg-slate-50">
                      <span className="min-w-0 flex-1"><span className="block truncate font-medium">{x.tieu_de}</span>
                        <span className="text-xs text-slate-500">{x.phu_trach || 'Chưa giao'}</span></span>
                      <span className="shrink-0 text-xs font-semibold text-rose-600">{ngayVN(x.han_chot)}</span>
                    </button>
                  </li>
                ))}
              </ul>
            ) : <p className="text-[13px] text-slate-500">Không có thẻ quá hạn.</p>}
          </section>

          {d.hoat_dong_gan_day && (
            <section className="the p-5">
              <h3 className="mb-2 font-semibold">Hoạt động gần đây</h3>
              {d.hoat_dong_gan_day.length ? (
                <ul className="divide-y divide-slate-100">
                  {d.hoat_dong_gan_day.map((x, i) => {
                    const [Icon, viec] = HD[x.loai] || HD.tao;
                    return (
                      <li key={i}>
                        <button onClick={() => onMo?.(x.ban_ghi_id)} className="flex w-full items-start gap-3 py-2 text-left text-[13px] hover:bg-slate-50">
                          <Icon className={clsx('mt-0.5 size-4 shrink-0', x.loai === 'binh_luan' ? 'text-accent-600' : 'text-slate-400')} aria-hidden />
                          <span className="min-w-0 flex-1">
                            <span className="block"><b>{x.nguoi || 'Hệ thống'}</b> {viec}{x.loai === 'buoc' && x.den_buoc ? ` → ${x.den_buoc}` : ''}</span>
                            <span className="block truncate text-slate-600">{x.tieu_de}{x.loai === 'binh_luan' && x.noi_dung ? `: ${x.noi_dung}` : ''}</span>
                            <span className="text-xs text-slate-500">{gioNgayVN(x.luc)}</span>
                          </span>
                        </button>
                      </li>
                    );
                  })}
                </ul>
              ) : <p className="text-[13px] text-slate-500">Chưa có hoạt động nào trên các thẻ bạn thấy.</p>}
            </section>
          )}
        </div>
      </div>

      <section className="the overflow-x-auto p-5">
        <h3 className="mb-2 font-semibold">Theo người phụ trách</h3>
        <table className="w-full min-w-[420px] text-[13px]">
          <thead><tr className="text-left text-xs text-slate-500"><th className="py-1.5 font-medium">Người phụ trách</th>
            <th className="py-1.5 pl-3 text-right font-medium">Đang xử lý</th><th className="py-1.5 pl-3 text-right font-medium">Quá hạn</th>
            {d.xem_tien && <th className="py-1.5 pl-3 text-right font-medium">Giá trị</th>}</tr></thead>
          <tbody className="divide-y divide-slate-100">
            {(d.theo_nguoi || []).map((x) => (
              <tr key={x.id || 'chua'}><td className={clsx('py-1.5', !x.id && 'text-amber-700')}>{x.ho_ten}</td>
                <td className="py-1.5 pl-3 text-right tabular-nums">{x.mo}</td>
                <td className={clsx('py-1.5 pl-3 text-right tabular-nums', x.qua_han && 'font-semibold text-rose-600')}>{x.qua_han}</td>
                {d.xem_tien && <td className="py-1.5 pl-3 text-right tabular-nums">{x.gia_tri != null ? tienGon(x.gia_tri) : '—'}</td>}</tr>
            ))}
          </tbody>
        </table>
      </section>
    </div>
  );
}
