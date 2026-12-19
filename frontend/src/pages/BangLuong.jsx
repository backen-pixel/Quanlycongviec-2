import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { AlertTriangle, Building2, Calculator, FileDown, Landmark, Loader2, Lock, LockOpen, RotateCcw, ShieldPlus, Wallet } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { cauLoiGhi, loaiLoiGhi, CAU_LECH } from '../lib/cuaGhi';
import { versionCuaPhieu, versionKy } from '../lib/chonVersion';
import { guiGhi, lenhChotKy, lenhMoChotKy, lenhSuaPhieu, lenhTinhLuong, LY_DO_TOI_THIEU } from '../lib/lenhGhi';
import { useCuaGhi } from '../lib/useCuaGhi';
import { tienVN } from '../lib/dinhDang';
import { thangVN } from '../lib/thue';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import ONgay from '../components/ONgay';
import { useHoiLyDo } from '../components/module/HopLyDo';

const so = (v) => Number(v || 0).toLocaleString('vi-VN');
const thangNay = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`; };
const NHAP = [['phu_cap_chiu_thue', 'PC chịu thuế'], ['phu_cap_khong_chiu_thue', 'PC không chịu thuế'], ['tien_an_giua_ca', 'Ăn giữa ca'], ['thuong', 'Thưởng']];
const TRU = [['huu_tri_tu_nguyen', 'Hưu trí TN'], ['khau_tru_khac', 'Khấu trừ khác']];

/** Ô tiền sửa tại chỗ: lưu khi rời ô, DB tính lại cả phiếu. */
function OTien({ p, k, khoa, luu }) {
  const [v, setV] = useState(String(Number(p[k])));
  useEffect(() => setV(String(Number(p[k]))), [p, k]);
  if (khoa) return <span className="so">{so(p[k])}</span>;
  return <input type="number" min="0" step="100000" value={v} onChange={(e) => setV(e.target.value)} aria-label={`${k} ${p.ho_ten}`}
    onBlur={() => Number(v) !== Number(p[k]) && luu(p.id, { [k]: Number(v) || 0 })}
    className="so h-8 w-28 rounded border border-slate-200 px-2 text-right text-[13px] focus:border-accent-600 focus:outline-none" />;
}

function PhieuCuaToi() {
  const [ds, setDs] = useState(null);
  useEffect(() => { api.get('/bang-luong/cua-toi').then((r) => setDs(r.data)).catch(() => setDs([])); }, []);
  if (!ds) return null;
  return (
    <section className="the p-6">
      <h2 data-huong-dan="phieu-luong-cua-toi" className="mb-4 text-lg font-semibold">Phiếu lương của tôi</h2>
      {!ds.length ? <p className="text-[13px] text-slate-500">Chưa có kỳ lương nào được chốt.</p> : (
        <div className="space-y-3">{ds.map((p) => (
          <details key={p.id} className="rounded-lg border border-slate-200">
            <summary className="flex cursor-pointer items-center justify-between gap-3 px-4 py-3">
              <span className="font-semibold">Tháng {thangVN(p.thang)} · {p.cong_ty}</span><span className="so font-bold text-accent-700">{tienVN(p.thuc_linh)}</span></summary>
            <dl className="grid gap-x-6 gap-y-1.5 border-t border-slate-100 px-4 py-3 text-[13px] sm:grid-cols-2">
              {[['Lương thoả thuận', tienVN(p.luong_thoa_thuan)], ['Công hưởng lương', `${Number(p.cong_huong_luong)} / ${Number(p.cong_chuan)}`],
                ['Nghỉ có lương / không lương', `${Number(p.nghi_co_luong)} / ${Number(p.nghi_khong_luong)} ngày`], ['Lương theo công', tienVN(p.luong_theo_cong)],
                ['Phụ cấp chịu thuế', tienVN(p.phu_cap_chiu_thue)], ['Phụ cấp không chịu thuế', tienVN(p.phu_cap_khong_chiu_thue)], ['Tiền ăn giữa ca', tienVN(p.tien_an_giua_ca)], ['Thưởng', tienVN(p.thuong)],
                ['Bảo hiểm (BHXH, BHYT, BHTN)', `− ${tienVN(p.bh_nld)}`], ['Đoàn phí công đoàn', `− ${tienVN(p.doan_phi)}`], ['Hưu trí tự nguyện', `− ${tienVN(p.huu_tri_tu_nguyen)}`],
                ['Người phụ thuộc', p.so_npt], ['Thuế TNCN', `− ${tienVN(p.thue_tncn)}`],
                ['Khấu trừ khác', `− ${tienVN(p.khau_tru_khac)}`], ['Thực lĩnh', tienVN(p.thuc_linh)]].map(([k, v]) => (
                <div key={k} className="flex justify-between gap-3"><dt className="text-slate-500">{k}</dt><dd className="so font-medium">{v}</dd></div>))}
            </dl>
            {p.ghi_chu && <p className="px-4 pb-3 text-[12px] text-slate-500">Ghi chú: {p.ghi_chu}</p>}
          </details>
        ))}</div>
      )}
    </section>
  );
}

export default function BangLuong() {
  const { congTy, coQuyen, laQuanTriHst } = useAuth();
  const tinhDuoc = coQuyen('luong.tinh');
  const [thang, setThang] = useState(thangNay());
  const [du, setDu] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [hoiLyDo, hopLyDo] = useHoiLyDo();   // lý do gõ tay trong hộp thoại chung (thay window.prompt)

  const tai = useCallback(() => {
    if (!tinhDuoc || !congTy) return Promise.resolve();
    return api.get('/bang-luong', { params: { cong_ty_id: congTy.id, thang } }).then((r) => setDu(r.data)).catch((e) => setLoi(loiCua(e)));   // trả promise: nơi gọi chờ được
  }, [tinhDuoc, congTy, thang]);
  useEffect(() => { setDu(null); tai(); }, [tai]);

  // K7 cửa ghi chuẩn: mỗi ý định ghi một request_id (giữ khi bấm lại vì mạng / máy chủ bận), gửi version kỳ / phiếu đang xem.
  // 409 LECH_PHIEN_BAN → báo "tải lại", KHÔNG tự tải (ô đang sửa giữ nguyên tới khi người dùng bấm Tải lại); 503 → "máy chủ bận, thử lại".
  const ghi = useCuaGhi();
  const [lech, setLech] = useState(false);
  async function goi(build, tham) {
    setLoi(''); setLech(false); setDang(true);
    let xong = false;
    try { await guiGhi(ghi, api, build, tham); xong = true; } catch (e) { if (loaiLoiGhi(e) === 'lech') setLech(true); else setLoi(cauLoiGhi(e, loiCua)); }
    if (xong) await tai();   // chờ tải lại xong rồi mới mở khoá nút: bấm nhanh sau khi ghi sẽ không gửi version cũ → 409 giả
    setDang(false);
  }
  const ky = du?.ky; const ds = du?.phieu || []; const khoa = ky?.trang_thai === 'da_chot';
  const tinh = () => goi(lenhTinhLuong, { congTyId: congTy.id, thang, ky });
  const luu = (id, thayDoi) => goi(lenhSuaPhieu, { id, version: versionCuaPhieu(ds, id), thayDoi });
  const chot = () => goi(lenhChotKy, { id: ky.id, version: versionKy(ky) });
  const moChot = (lyDo) => goi(lenhMoChotKy, { id: ky.id, version: versionKy(ky), lyDo });
  const taiLaiSauLech = () => { setLech(false); setLoi(''); tai(); };
  const tong = (k) => ds.reduce((a, p) => a + Number(p[k] || 0), 0);
  const coCanhBao = ds.filter((p) => p.canh_bao.length).length;

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Bảng lương']} tieuDe="Bảng lương" />
      {lech && (
        <div role="alert" className="mb-4 flex flex-wrap items-center gap-3 rounded border border-amber-200 bg-amber-50 px-3 py-2.5 text-[13px] text-amber-900">
          <span className="min-w-0 flex-1">{CAU_LECH} Số bạn đang gõ vẫn còn trên màn hình tới khi bạn tải lại.</span>
          <button onClick={taiLaiSauLech} className="nut nut-phu !h-8 !px-3"><RotateCcw className="size-4" aria-hidden />Tải lại</button>
        </div>
      )}
      <div className="mb-4"><BaoLoi>{loi}</BaoLoi></div>

      {tinhDuoc && (
        <section className="the mb-6 overflow-hidden">
          <div className="flex flex-wrap items-center gap-3 border-b border-slate-200 p-4">
            <ONgay thang value={thang} onChange={(e) => setThang(e.target.value)} className="o-nhap !h-9 !w-44" aria-label="Tháng lương" />
            {ky && (khoa ? <Nhan mau="xanh" tron>Đã chốt{ky.nguoi_chot_ten && ` bởi ${ky.nguoi_chot_ten}`}</Nhan> : <Nhan mau="vang" tron>Nháp — chưa chốt</Nhan>)}
            {ky && <span className="text-[13px] text-slate-500">Công chuẩn <b className="so">{Number(ky.cong_chuan)}</b></span>}
            <div className="ml-auto flex flex-wrap gap-2">
              {!khoa && <button data-huong-dan="tinh-luong" disabled={dang} onClick={tinh} className="nut nut-chinh">
                {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Calculator className="size-4" aria-hidden />}{ky ? 'Tính lại' : `Tính lương tháng ${thangVN(thang)}`}</button>}
              {ky && <a href={`/api/bang-luong/xuat?cong_ty_id=${congTy.id}&thang=${thang}`} onClick={async (e) => {
                e.preventDefault();
                try { const r = await api.get('/bang-luong/xuat', { params: { cong_ty_id: congTy.id, thang }, responseType: 'blob' });
                  const a = document.createElement('a'); a.href = URL.createObjectURL(r.data); a.download = `bang-luong-${thang}.csv`; a.click(); URL.revokeObjectURL(a.href);
                } catch (err) { setLoi(loiCua(err)); } }} className="nut nut-phu"><FileDown className="size-4" aria-hidden />Xuất CSV</a>}
              {ky && !khoa && <button disabled={dang} onClick={() => window.confirm(`Chốt bảng lương tháng ${thangVN(ky.thang)}? Sau khi chốt không sửa được và nhân viên sẽ thấy phiếu lương.${coCanhBao ? `\n\nCòn ${coCanhBao} phiếu có cảnh báo.` : ''}`)
                && chot()} className="nut nut-phu"><Lock className="size-4" aria-hidden />Chốt kỳ</button>}
              {khoa && laQuanTriHst() && <button onClick={async () => { const ly = await hoiLyDo('Mở khoá kỳ lương', true, { moTa: 'Lý do được ghi nhật ký.', nut: 'Mở khoá', toiThieu: LY_DO_TOI_THIEU }); if (ly) moChot(ly); }}
                className="nut nut-huy"><LockOpen className="size-4" aria-hidden />Mở khoá</button>}
            </div>
          </div>

          {!du ? <div className="m-4 h-40 animate-pulse rounded bg-slate-100" /> : !ky ? (
            <p className="p-10 text-center text-[13px] text-slate-500">Chưa tính lương tháng {thangVN(`${thang}-01`)}.</p>
          ) : <>
            <div className="grid grid-cols-2 gap-3 p-4 md:grid-cols-4">
              {[['Tổng thực lĩnh', tong('thuc_linh'), Wallet, 'bg-accent-600'], ['Thuế TNCN khấu trừ', tong('thue_tncn'), Landmark, 'bg-violet-500'],
                ['BH người lao động', tong('bh_nld'), ShieldPlus, 'bg-emerald-500'], ['Chi phí doanh nghiệp', tong('chi_phi_dn'), Building2, 'bg-amber-500']].map(([k, v, Icon, mau], i) => (
                <div key={k} className={clsx('flex items-center gap-3 rounded-xl p-3 ring-1', i ? 'bg-slate-50/70 ring-slate-100' : 'bg-accent-50 ring-accent-100')}>
                  <span className={clsx('flex size-10 shrink-0 items-center justify-center rounded-lg text-white', mau)}><Icon className="size-5" aria-hidden /></span>
                  <div className="min-w-0"><div className="text-[12px] text-slate-500">{k}</div><div className={clsx('so truncate text-lg font-bold', !i && 'text-accent-700')}>{tienVN(v)}</div></div>
                </div>))}
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[1450px] text-[13px]">
                <thead className="bg-slate-50 text-left text-[11px] uppercase tracking-wide text-slate-500">
                  <tr><th className="sticky left-0 z-[1] bg-slate-50 px-3 py-2 shadow-[1px_0_0_#e2e8f0]">Nhân viên</th><th className="px-3 py-2 text-right">Lương TT</th><th className="px-3 py-2 text-right">Công</th>
                    <th className="px-3 py-2 text-right">Lương theo công</th>{NHAP.map(([k, t]) => <th key={k} className="px-3 py-2 text-right">{t}</th>)}
                    <th className="px-3 py-2 text-right">BH NLĐ</th><th className="px-3 py-2 text-right">Thuế TNCN</th>{TRU.map(([k, t]) => <th key={k} className="px-3 py-2 text-right">{t}</th>)}
                    <th className="bg-accent-50 px-3 py-2 text-right text-accent-700">Thực lĩnh</th></tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {ds.map((p) => (
                    <tr key={p.id} className="group align-top hover:bg-slate-50/70">
                      {/* cột tên dính bên trái: cuộn ngang 15 cột vẫn biết đang xem dòng của ai */}
                      <td className="sticky left-0 z-[1] min-w-52 bg-white px-3 py-2 shadow-[1px_0_0_#e2e8f0] group-hover:bg-slate-50">
                        <div className="whitespace-nowrap font-medium">{p.ho_ten}</div><div className="text-[11.5px] text-slate-500">{p.ma_nv}{p.so_npt > 0 && ` · ${p.so_npt} NPT`}</div>
                        {p.canh_bao.map((c) => <div key={c} className="mt-1 inline-flex items-center gap-1 whitespace-nowrap rounded-full bg-amber-50 px-2 py-0.5 text-[11px] font-medium text-[#92400e] ring-1 ring-amber-200"><AlertTriangle className="size-3" aria-hidden />{c}</div>)}</td>
                      <td className="so px-3 py-2 text-right">{so(p.luong_thoa_thuan)}</td>
                      <td className="so px-3 py-2 text-right" title={`Nghỉ có lương ${Number(p.nghi_co_luong)} · không lương ${Number(p.nghi_khong_luong)}`}>
                        {Number(p.cong_huong_luong)}{Number(p.nghi_khong_luong) > 0 && <div className="text-[11px] text-rose-600">−{Number(p.nghi_khong_luong)} KL</div>}</td>
                      <td className="so px-3 py-2 text-right">{so(p.luong_theo_cong)}</td>
                      {NHAP.map(([k]) => <td key={k} className="px-3 py-1.5 text-right"><OTien p={p} k={k} khoa={khoa || dang} luu={luu} /></td>)}
                      <td className="so px-3 py-2 text-right">{so(p.bh_nld)}{Number(p.doan_phi) > 0 && <div className="text-[11px] text-slate-400">+ {so(p.doan_phi)} đoàn phí</div>}</td>
                      <td className="so px-3 py-2 text-right">{so(p.thue_tncn)}</td>
                      {TRU.map(([k]) => <td key={k} className="px-3 py-1.5 text-right"><OTien p={p} k={k} khoa={khoa || dang} luu={luu} /></td>)}
                      <td className={clsx('so bg-accent-50/40 px-3 py-2 text-right font-bold', Number(p.thuc_linh) < 0 && 'text-rose-600')}>{so(p.thuc_linh)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <p className="border-t border-slate-100 p-4 text-[11.5px] text-slate-500">
              Chưa có chấm công: coi như đủ công, chỉ trừ ngày nghỉ <b>không hưởng lương</b> đã duyệt (không lương, ốm đau, thai sản). BH tính trên mức đóng BHXH trong hồ sơ,
              trần 20 × lương cơ sở (BHXH, BHYT) và 20 × lương tối thiểu vùng (BHTN). Tiền ăn giữa ca vượt trần miễn thuế và hưu trí tự nguyện (trừ thuế trong trần) theo NĐ 253/2026.
              Mỗi lần mở bảng này đều ghi nhật ký.</p>
          </>}
        </section>
      )}
      <PhieuCuaToi />
      {hopLyDo}
    </div>
  );
}
