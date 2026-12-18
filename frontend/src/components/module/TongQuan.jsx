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
import { BaoLoi, ChuCai, Nhan, TheSo } from '../HuyHieu';
import { Khoi, TH } from './Khoi';
import { CotNgang } from '../BieuDoCot';
import { tienGon } from '../../lib/module';
import { tenNguon } from './baoCao/BangNhom';
import { chuCaiDau, gioNgayVN, ngayVN } from '../../lib/dinhDang';

/** Gộp giai đoạn trùng tên (mỗi pipeline / khu vực có bộ cột riêng) — cùng loại + cùng tên thì cộng số, tiền. shortcut: gộp theo tên vì máy chủ chưa trả mã chuẩn (ma_chuan); đổi khi có. */
function gopBuoc(ds) {
  const m = new Map();
  for (const b of ds) {
    const k = `${b.loai}|${(b.ten || '').trim().toLowerCase()}`; const x = m.get(k);
    if (!x) m.set(k, { ...b }); else { x.so += b.so; if (b.gia_tri != null) x.gia_tri = (x.gia_tri ?? 0) + b.gia_tri; }
  }
  return [...m.values()];
}

/** Một dòng thanh ngang theo bản vẽ 04: chấm + nhãn, tỉ lệ % và số bên phải, thanh dày bên dưới. */
function Thanh({ nhan, so, toiDa, tong, phu, mau = 'bg-accent-600', dam }) {
  const pt = toiDa ? Math.max(so ? 3 : 0, Math.round((100 * so) / toiDa)) : 0;
  const phanTram = tong ? Math.round((100 * so) / tong) : null;
  return (
    <div>
      <div className="mb-1.5 flex items-baseline justify-between gap-3 text-[13px]">
        <span className={clsx('flex min-w-0 items-center gap-2', dam && 'font-semibold')}>
          <span className={clsx('size-2 shrink-0 rounded-full', mau)} aria-hidden /><span className="truncate">{nhan}</span>
        </span>
        <span className="so shrink-0 text-slate-500">{phanTram != null && <span className="mr-3">{phanTram}%</span>}
          <b className="text-navy-900">{so}</b>{phu ? ` · ${phu}` : ''}</span>
      </div>
      <div className="h-3 rounded-md bg-slate-100"><div className={clsx('moc-ngang h-3 rounded-md', mau)} style={{ width: `${pt}%` }} /></div>
    </div>
  );
}

/** Chênh lệch so với kỳ trước: chữ + mũi tên (không chỉ màu). `nguoc`: giảm là tốt (thua). `dinhDang`: cách hiện số chênh. */
export function lech(nay, truoc, { nguoc, dinhDang = String, donVi = '' } = {}) {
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
  const buocGop = gopBuoc(d.theo_buoc || []);
  const dangChay = buocGop.filter((b) => b.loai !== 'thang' && b.loai !== 'huy' && b.so > 0);   // bước 0 thẻ ẩn
  const ketThuc = buocGop.filter((b) => b.loai === 'thang' || b.loai === 'huy');
  const toiDaBuoc = Math.max(1, ...buocGop.map((b) => b.so));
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

  const tongDangChay = dangChay.reduce((a, b) => a + b.so, 0);
  const tongNguon = (d.theo_nguon || []).reduce((a, x) => a + x.so, 0);
  const tongTrang = (d.theo_trang || []).reduce((a, x) => a + x.so, 0);
  const tongNguoi = (d.theo_nguoi || []).reduce((a, x) => ({ mo: a.mo + x.mo, qua_han: a.qua_han + (x.qua_han || 0) }), { mo: 0, qua_han: 0 });
  const homNayIso = new Date(Date.now() + 7 * 3600e3).toISOString().slice(0, 10); // ngày theo giờ Việt Nam
  const soNgayQua = (han) => Math.round((Date.parse(homNayIso) - Date.parse(String(han).slice(0, 10))) / 864e5);

  return (
    <div className="space-y-6">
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
        <p className="-mt-3 text-xs text-slate-500">Kỳ {kyChu}, so với kỳ trước {ngayVN(kt.tu)} – {ngayVN(kt.den)}.
          {lTien && <> Giá trị chốt trong kỳ: <b className="text-navy-900">{tien(k.chot_gia_tri ?? 0)}</b> <span className={clsx('font-semibold', mTien)}>{lTien}</span></>}</p>
      )}

      <div className="grid gap-3 sm:grid-cols-3">
        {chuY.map(([Icon, nhan, so, mau]) => (
          <div key={nhan} className="the flex items-center gap-3 px-4 py-3 text-[13px]">
            <Icon className={clsx('size-4 shrink-0', mau || 'text-slate-400')} aria-hidden />
            <span className="flex-1 font-semibold">{nhan}</span>
            <b className={clsx('so', mau)}>{so}</b>
          </div>
        ))}
      </div>

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
        <Khoi tieuDe="Phễu theo giai đoạn" phu={laCrm ? 'Thẻ đang mở theo giai đoạn' : 'Thẻ đang xử lý'}
          chan={<span>Tổng đang xử lý: <b className="so text-navy-900">{tongDangChay}</b> thẻ</span>}>
          <div className="space-y-4">
            {dangChay.length ? dangChay.map((b) => <Thanh key={`${b.loai}|${b.ten}`} nhan={b.ten} so={b.so} toiDa={toiDaBuoc} tong={tongDangChay} phu={tien(b.gia_tri)} />)
              : <p className="py-6 text-center text-[13px] text-slate-500">Chưa có thẻ đang xử lý.</p>}
          </div>
          {ketThuc.length > 0 && (
            <div className="mt-5 space-y-4 border-t border-slate-100 pt-4">
              <h3 className="nhan-nho">{k ? 'Kết thúc trong kỳ' : 'Kết thúc trong tháng'}</h3>
              {ketThuc.map((b) => <Thanh key={`${b.loai}|${b.ten}`} nhan={b.ten} so={b.so} toiDa={toiDaBuoc} phu={tien(b.gia_tri)} dam
                mau={b.loai === 'thang' ? 'bg-emerald-500' : 'bg-rose-400'} />)}
            </div>
          )}
        </Khoi>

        <Khoi tieuDe={laCrm ? 'Theo nguồn' : 'Nguồn'} phu="30 ngày gần nhất"
          chan={tongNguon > 0 && <span>Tổng cộng: <b className="so text-navy-900">{tongNguon}</b> {laCrm ? 'lead' : 'thẻ'}</span>}>
          {(d.theo_nguon || []).length ? (
            <table className="w-full text-[13px]">
              <thead><tr className="text-left"><th className={TH}>Nguồn</th><th className={clsx(TH, 'text-right')}>{laCrm ? 'Lead' : 'Thẻ'}</th>
                <th className={clsx(TH, 'text-right')}>Tỉ lệ</th></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {d.theo_nguon.map((x) => (
                  <tr key={x.nguon}><td className="py-2.5"><span className="flex items-center gap-2"><span className="size-2 rounded-full bg-accent-600" aria-hidden />{tenNguon(x.nguon)}</span></td>
                    <td className="so py-2.5 text-right font-medium">{x.so}</td>
                    <td className="so py-2.5 text-right text-slate-500">{Math.round((100 * x.so) / (tongNguon || 1))}%</td></tr>
                ))}
              </tbody>
            </table>
          ) : <p className="py-6 text-center text-[13px] text-slate-500">Chưa có thẻ mới trong 30 ngày.</p>}
          {(d.theo_trang || []).length > 0 && (
            <div className="mt-5 space-y-4 border-t border-slate-100 pt-4">
              <h3 className="nhan-nho">Lead theo Trang / OA</h3>
              {d.theo_trang.map((x) => (
                <Thanh key={x.trang} nhan={x.trang} so={x.so} toiDa={Math.max(1, ...d.theo_trang.map((y) => y.so))} tong={tongTrang} />
              ))}
            </div>
          )}
        </Khoi>
      </div>

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]">
        <Khoi tieuDe="Theo người phụ trách" phu={`${(d.theo_nguoi || []).filter((x) => x.id).length} người`}
          chan={<span>Tổng cộng: <b className="so text-navy-900">{tongNguoi.mo}</b> đang xử lý · <b className="so text-navy-900">{tongNguoi.qua_han}</b> quá hạn</span>}>
          <div className="overflow-x-auto">
            <table className="w-full min-w-[420px] text-[13px]">
              <thead><tr className="text-left"><th className={TH}>Người phụ trách</th>
                <th className={clsx(TH, 'pl-3 text-right')}>Đang xử lý</th><th className={clsx(TH, 'pl-3 text-right')}>Quá hạn</th>
                {d.xem_tien && <th className={clsx(TH, 'pl-3 text-right')}>Giá trị</th>}</tr></thead>
              <tbody className="divide-y divide-slate-100">
                {(d.theo_nguoi || []).map((x) => (
                  <tr key={x.id || 'chua'}>
                    <td className="py-2.5"><span className="flex items-center gap-2.5">
                      {x.id ? <ChuCai chu={chuCaiDau(x.ho_ten)} co="ti" /> : <UserRoundX className="size-4 text-amber-600" aria-hidden />}
                      <span className={clsx('font-medium', !x.id && 'text-amber-700')}>{x.ho_ten}</span></span></td>
                    <td className="so py-2.5 pl-3 text-right">{x.mo}</td>
                    <td className={clsx('so py-2.5 pl-3 text-right', x.qua_han ? 'font-semibold text-rose-600' : 'text-slate-500')}>{x.qua_han}</td>
                    {d.xem_tien && <td className="so py-2.5 pl-3 text-right">{x.gia_tri != null ? tienGon(x.gia_tri) : '—'}</td>}</tr>
                ))}
              </tbody>
            </table>
          </div>
        </Khoi>

        <Khoi tieuDe={<>Cần xử lý ngay {(d.qua_han_ds || []).length > 0 && <Nhan mau="do">{d.qua_han_ds.length} quá hạn</Nhan>}</>} phu="Thẻ quá hạn">
          {(d.qua_han_ds || []).length ? (
            <ul className="space-y-2.5">
              {d.qua_han_ds.map((x) => {
                const n = soNgayQua(x.han_chot);
                return (
                  <li key={x.id}>
                    <button onClick={() => onMo?.(x.id)} className="the-noi flex w-full items-center gap-3 rounded-lg border border-rose-200 bg-rose-50/50 px-4 py-3 text-left text-[13px]">
                      <span className="min-w-0 flex-1"><span className="block truncate font-semibold">{x.tieu_de}</span>
                        <span className="text-xs text-slate-500">Phụ trách: <b className="font-semibold text-slate-700">{x.phu_trach || 'Chưa giao'}</b></span></span>
                      <span className="shrink-0 text-right text-xs">
                        <span className="flex items-center justify-end gap-1 font-semibold text-rose-600"><AlarmClockOff className="size-3.5" aria-hidden />{n > 0 ? `Quá ${n} ngày` : 'Quá hạn'}</span>
                        <span className="so text-slate-500">{ngayVN(x.han_chot)}</span></span>
                    </button>
                  </li>
                );
              })}
            </ul>
          ) : <p className="py-6 text-center text-[13px] text-slate-500">Không có thẻ quá hạn. Việc đang theo đúng hạn.</p>}
        </Khoi>
      </div>

      {(d.so_khu_vuc >= 2 || d.hoat_dong_gan_day) && (
        <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
          {d.so_khu_vuc >= 2 && (
            <Khoi tieuDe="Theo khu vực" phu="Thẻ đang xử lý">
              {(d.theo_khu_vuc || []).length ? (
                <div className="space-y-4">
                  <CotNgang ds={d.theo_khu_vuc.map((x) => ({ ten: x.ten, so: x.mo }))} donVi="Đang xử lý" tieuDe="Thẻ đang xử lý theo khu vực" />
                  <table className="w-full text-[13px]">
                    <thead><tr className="text-left"><th className={TH}>Khu vực</th>
                      <th className={clsx(TH, 'pl-3 text-right')}>{laCrm ? 'Chốt trong kỳ' : 'Xong trong kỳ'}</th>
                      {d.xem_tien && <th className={clsx(TH, 'pl-3 text-right')}>Giá trị chốt</th>}</tr></thead>
                    <tbody className="divide-y divide-slate-100">
                      {d.theo_khu_vuc.map((x) => (
                        <tr key={x.id || 'chua'}><td className={clsx('py-2.5', !x.id && 'text-amber-700')}>{x.ten}</td>
                          <td className="so py-2.5 pl-3 text-right">{x.chot}</td>
                          {d.xem_tien && <td className="so py-2.5 pl-3 text-right">{x.gia_tri != null ? tienGon(x.gia_tri) : '—'}</td>}</tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              ) : <p className="py-6 text-center text-[13px] text-slate-500">Chưa có thẻ đang xử lý hay chốt trong kỳ.</p>}
            </Khoi>
          )}

          {d.hoat_dong_gan_day && (
            <Khoi tieuDe="Hoạt động gần đây">
              {d.hoat_dong_gan_day.length ? (
                <ul className="divide-y divide-slate-100">
                  {d.hoat_dong_gan_day.map((x, i) => {
                    const [Icon, viec] = HD[x.loai] || HD.tao;
                    return (
                      <li key={i}>
                        <button onClick={() => onMo?.(x.ban_ghi_id)} className="flex w-full items-start gap-3 rounded py-2.5 text-left text-[13px] hover:bg-slate-50">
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
              ) : <p className="py-6 text-center text-[13px] text-slate-500">Chưa có hoạt động nào trên các thẻ bạn thấy.</p>}
            </Khoi>
          )}
        </div>
      )}
    </div>
  );
}
