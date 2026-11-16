import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { Building2, Landmark, Lock, MapPin, Scale, ShieldCheck } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { ngayVN, tienVN } from '../lib/dinhDang';
import { VUNG } from '../lib/thue';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import TinhThuThue from '../components/thue/TinhThuThue';

const homNay = new Date().toISOString().slice(0, 10);

function ChonVung({ gt, sua, doi, nhan }) {
  return (
    <select value={gt ?? ''} disabled={!sua} onChange={(e) => doi(e.target.value ? Number(e.target.value) : null)} aria-label={`Vùng lương của ${nhan}`}
      className="o-nhap !h-9 !w-36 text-[13px] disabled:bg-slate-50">
      <option value="">— Chưa gán —</option>{Object.entries(VUNG).map(([k, t]) => <option key={k} value={k}>{t}</option>)}
    </select>
  );
}

export default function ThueVung() {
  const { congTy, coQuyen } = useAuth();
  const { cay, taiLai } = useCay();
  const [ts, setTs] = useState(null);
  const [loi, setLoi] = useState('');
  const sua = coQuyen('to_chuc.sua');
  useEffect(() => { api.get('/thue').then((r) => setTs(r.data)).catch((e) => setLoi(loiCua(e))); }, []);

  const ct = cay?.cong_ty.find((c) => c.id === congTy?.id);
  const dsKv = (cay?.khu_vuc || []).filter((k) => k.cong_ty_id === congTy?.id && k.dang_hoat_dong);
  async function doiVung(duong, body) {
    setLoi('');
    try { await api.patch(duong, body); await taiLai(); } catch (e) { setLoi(loiCua(e)); }
  }
  // mốc đang hiệu lực = mốc mới nhất đã tới ngày
  const csHienTai = ts?.chinh_sach.find((c) => c.tu_ngay <= homNay);
  const mocLtt = [...new Set((ts?.luong_toi_thieu || []).map((r) => r.tu_ngay))];
  const lttHienTai = mocLtt.find((d) => d <= homNay);
  const bhHienTai = ts?.bao_hiem.find((b) => b.tu_ngay <= homNay);

  if (!ts || !cay) return <div className="p-8">{loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-64 animate-pulse rounded-lg bg-slate-100" />}</div>;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Quản trị nhân lực', 'Thuế, bảo hiểm & lương vùng']} tieuDe="Thuế, bảo hiểm & lương vùng"
        moTa="Biểu thuế, giảm trừ gia cảnh, tỷ lệ bảo hiểm, công đoàn và lương tối thiểu vùng theo ngày hiệu lực; gán vùng cho từng nơi làm việc." />
      <div className="mb-4"><BaoLoi>{loi}</BaoLoi></div>

      <div className="grid gap-6 xl:grid-cols-[1fr_400px]">
        <div className="min-w-0 space-y-6">
          <section className="the p-6">
            <h2 className="mb-1 flex items-center gap-2 text-lg font-semibold"><MapPin className="size-5 text-accent-600" aria-hidden />Vùng lương tối thiểu theo nơi làm việc</h2>
            <p className="mb-4 text-[13px] text-slate-500">Nhân viên lấy vùng của khu vực đang làm; không có khu vực thì lấy vùng của công ty. Vùng xác định theo địa bàn (phụ lục Nghị định lương tối thiểu).</p>
            {!sua && <p className="mb-4 flex items-center gap-2 rounded bg-slate-50 px-3 py-2 text-[13px] text-slate-600"><Lock className="size-4" aria-hidden />Cần quyền "Sửa cơ cấu tổ chức" để gán vùng.</p>}
            <ul className="divide-y divide-slate-100 rounded-lg border border-slate-200">
              <li className="flex items-center gap-3 px-4 py-3">
                <Building2 className="size-4 text-slate-400" aria-hidden />
                <div className="min-w-0 flex-1"><div className="font-semibold">{ct.ten}</div><div className="text-[12px] text-slate-500">Mặc định của công ty</div></div>
                <ChonVung gt={ct.vung_luong} sua={sua} nhan={ct.ten} doi={(v) => doiVung(`/to-chuc/cong-ty/${ct.id}`, { vung_luong: v })} />
              </li>
              {dsKv.map((k) => (
                <li key={k.id} className="flex items-center gap-3 px-4 py-3 pl-8">
                  <MapPin className="size-4 text-slate-400" aria-hidden />
                  <div className="min-w-0 flex-1"><div className="font-medium">{k.ten}</div><div className="truncate text-[12px] text-slate-500">{k.dia_chi || '—'}</div></div>
                  {!k.vung_luong && ct.vung_luong && <span className="hidden text-[12px] text-slate-400 sm:inline">theo công ty: {VUNG[ct.vung_luong]}</span>}
                  <ChonVung gt={k.vung_luong} sua={sua} nhan={k.ten} doi={(v) => doiVung(`/to-chuc/khu-vuc/${k.id}`, { vung_luong: v })} />
                </li>
              ))}
            </ul>
          </section>

          <section className="the p-6">
            <h2 className="mb-4 flex items-center gap-2 text-lg font-semibold"><Landmark className="size-5 text-accent-600" aria-hidden />Lương tối thiểu vùng</h2>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[520px] text-[13px]">
                <thead className="text-left text-[11px] uppercase tracking-wide text-slate-500"><tr><th className="py-2">Áp dụng từ</th>
                  {Object.values(VUNG).map((v) => <th key={v} className="py-2 text-right">{v}</th>)}</tr></thead>
                <tbody className="divide-y divide-slate-100">
                  {mocLtt.map((d) => {
                    const dong = ts.luong_toi_thieu.filter((r) => r.tu_ngay === d);
                    return (
                      <tr key={d} className={clsx(d !== lttHienTai && 'text-slate-400')}>
                        <td className="py-2.5"><div className="so font-medium">{ngayVN(d)} {d === lttHienTai && <Nhan mau="xanh">Đang áp dụng</Nhan>}{d > homNay && <Nhan mau="lam">Sắp áp dụng</Nhan>}</div>
                          <div className="text-[11.5px] text-slate-500">{dong[0]?.can_cu}</div></td>
                        {[1, 2, 3, 4].map((v) => { const r = dong.find((x) => x.vung === v);
                          return <td key={v} className="so py-2.5 text-right">{tienVN(r?.muc_thang)}<div className="text-[11px] text-slate-400">{r && `${Number(r.muc_gio).toLocaleString('vi-VN')} đ/giờ`}</div></td>; })}
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </section>

          <section className="the p-6">
            <h2 className="mb-1 flex items-center gap-2 text-lg font-semibold"><ShieldCheck className="size-5 text-accent-600" aria-hidden />Bảo hiểm bắt buộc & công đoàn</h2>
            <p className="mb-4 text-[13px] text-slate-500">% trên tiền lương tháng đóng BHXH. Trần BHXH, BHYT: 20 × lương cơ sở; BHTN: 20 × lương tối thiểu vùng. Lao động nước ngoài không đóng BHTN; đoàn phí chỉ trừ của đoàn viên.</p>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[640px] text-[13px]">
                <thead className="text-left text-[11px] uppercase tracking-wide text-slate-500"><tr><th className="py-2">Áp dụng từ</th><th className="py-2 text-right">Lương cơ sở</th>
                  <th className="py-2 text-right">Người lao động</th><th className="py-2 text-right">Doanh nghiệp</th></tr></thead>
                <tbody className="divide-y divide-slate-100">
                  {ts.bao_hiem.map((b) => {
                    const n = (v) => `${Number(v).toLocaleString('vi-VN')}%`;
                    return (
                      <tr key={b.tu_ngay} className={clsx('align-top', b !== bhHienTai && 'text-slate-400')}>
                        <td className="py-2.5"><div className="so font-medium">{ngayVN(b.tu_ngay)} {b === bhHienTai && <Nhan mau="xanh">Đang áp dụng</Nhan>}{b.tu_ngay > homNay && <Nhan mau="lam">Sắp áp dụng</Nhan>}</div>
                          <div className="max-w-sm text-[11.5px] text-slate-500">{b.can_cu}</div></td>
                        <td className="so py-2.5 text-right">{tienVN(b.luong_co_so)}<div className="text-[11px] text-slate-400">trần {tienVN(20 * b.luong_co_so)}</div></td>
                        <td className="so whitespace-nowrap py-2.5 pl-3 text-right text-[12.5px] leading-5">
                          <div>BHXH {n(b.nld_bhxh)}</div><div>BHYT {n(b.nld_bhyt)}</div><div>BHTN {n(b.nld_bhtn)}</div>
                          <div className="text-[11px] text-slate-400">đoàn phí {n(b.nld_doan_phi)} (≤ {tienVN(b.tran_doan_phi)})</div></td>
                        <td className="so whitespace-nowrap py-2.5 pl-3 text-right text-[12.5px] leading-5">
                          <div>BHXH {n(b.dn_bhxh)} · TNLĐ {n(b.dn_tnld)}</div><div>BHYT {n(b.dn_bhyt)}</div><div>BHTN {n(b.dn_bhtn)}</div><div>KPCĐ {n(b.dn_kpcd)}</div></td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
            <div className="mt-4 flex flex-wrap items-center gap-3 rounded-lg bg-slate-50 p-3 text-[13px]">
              <span className="flex-1">Mức đóng quỹ TNLĐ-BNN của <b>{ct.ten}</b> <span className="text-slate-500">(0,3% khi được cơ quan BHXH chấp thuận ngành nghề ít rủi ro)</span></span>
              <select value={ct.ty_le_tnld ?? ''} disabled={!sua} onChange={(e) => doiVung(`/to-chuc/cong-ty/${ct.id}`, { ty_le_tnld: e.target.value === '' ? null : Number(e.target.value) })}
                aria-label="Mức đóng TNLĐ-BNN" className="o-nhap !h-9 !w-52 text-[13px] disabled:bg-white">
                <option value="">Theo quy định ({bhHienTai ? Number(bhHienTai.dn_tnld).toLocaleString('vi-VN') : '0,5'}%)</option><option value="0.3">0,3% (được chấp thuận)</option><option value="0">0% (được miễn)</option>
              </select>
            </div>
          </section>

          <section className="the p-6">
            <h2 className="mb-4 flex items-center gap-2 text-lg font-semibold"><Scale className="size-5 text-accent-600" aria-hidden />Giảm trừ gia cảnh & biểu thuế lũy tiến</h2>
            <div className="grid gap-4 lg:grid-cols-2">
              {ts.chinh_sach.map((c) => (
                <div key={c.tu_ngay} className={clsx('rounded-xl border p-4', c === csHienTai ? 'border-accent-600/40 bg-accent-50/40' : 'border-slate-200 opacity-70')}>
                  <div className="mb-1 flex flex-wrap items-center gap-2 font-semibold">Từ {ngayVN(c.tu_ngay)}
                    {c === csHienTai && <Nhan mau="xanh">Đang áp dụng</Nhan>}{c.tu_ngay > homNay && <Nhan mau="lam">Sắp áp dụng</Nhan>}</div>
                  <p className="mb-3 text-[11.5px] text-slate-500">{c.can_cu}</p>
                  <dl className="mb-3 grid grid-cols-2 gap-2 text-[13px]">
                    <div className="rounded bg-white p-2"><dt className="text-[11px] text-slate-500">Bản thân / tháng</dt><dd className="so font-semibold">{tienVN(c.giam_tru_ban_than)}</dd></div>
                    <div className="rounded bg-white p-2"><dt className="text-[11px] text-slate-500">Mỗi người phụ thuộc</dt><dd className="so font-semibold">{tienVN(c.giam_tru_npt)}</dd></div>
                  </dl>
                  <table className="w-full text-[13px]"><tbody className="divide-y divide-slate-100">
                    {c.bac.map((b, i) => (
                      <tr key={b.bac}><td className="py-1.5 text-slate-500">Bậc {b.bac}</td>
                        <td className="so py-1.5">{b.den ? `${i ? 'Trên ' + Number(c.bac[i - 1].den / 1e6) + ' đến ' : 'Đến '}${Number(b.den / 1e6)} tr` : `Trên ${Number(c.bac[i - 1].den / 1e6)} tr`}</td>
                        <td className="so py-1.5 text-right font-semibold">{Number(b.thue_suat)}%</td></tr>
                    ))}
                  </tbody></table>
                  <p className="mt-2 text-[11.5px] text-slate-500">HĐ dưới 3 tháng: khấu trừ {Number(c.thue_suat_khau_tru)}% khi trả từ {tienVN(c.nguong_khau_tru)}/lần · Không cư trú: {Number(c.thue_suat_khong_cu_tru)}%
                    <br />Ăn giữa ca miễn thuế đến {tienVN(c.tran_an_giua_ca)}/tháng · Hưu trí tự nguyện trừ đến {tienVN(c.tran_huu_tri_tu_nguyen)}/tháng</p>
                </div>
              ))}
            </div>
            <p className="mt-3 text-[12px] text-slate-500">Các mức này là dữ liệu có ngày hiệu lực, cập nhật khi luật thay đổi — không sửa tay trên giao diện.</p>
          </section>
        </div>

        <aside className="h-fit xl:sticky xl:top-20"><div className="the p-5"><TinhThuThue /></div></aside>
      </div>
    </div>
  );
}
