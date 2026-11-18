import { useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Briefcase, Building2, Crown, Globe2, MapPin, Plus, UserCog, Users, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay } from '../lib/useCay';
import { DauTrang } from '../components/HuyHieu';

/** Ô thêm nhanh một dòng (tên) vào phòng ban / khu vực / chức danh / công ty. */
function ThemNhanh({ nhan, guiDi }) {
  const [mo, setMo] = useState(false);
  const [ten, setTen] = useState('');
  const [loi, setLoi] = useState('');
  if (!mo) {
    return (
      <button onClick={() => setMo(true)} className="flex items-center gap-1 text-[13px] font-semibold text-accent-600 hover:underline">
        <Plus className="size-3.5" aria-hidden /> {nhan}
      </button>
    );
  }
  async function gui(e) {
    e.preventDefault(); setLoi('');
    try { await guiDi(ten.trim()); setTen(''); setMo(false); } catch (err) { setLoi(loiCua(err)); }
  }
  return (
    <form onSubmit={gui} className="flex flex-wrap items-center gap-2">
      <input autoFocus value={ten} onChange={(e) => setTen(e.target.value)} placeholder={nhan} aria-label={nhan} required className="o-nhap min-w-0 flex-1 !h-8" />
      <button className="nut nut-chinh !h-8 !px-3">Thêm</button>
      <button type="button" onClick={() => { setMo(false); setLoi(''); }} className="text-[13px] text-slate-500">Huỷ</button>
      {loi && <p role="alert" className="w-full text-[13px] text-red-700">{loi}</p>}
    </form>
  );
}

function Nhanh({ icon: Icon, tieuDe, ds, soNguoi, coSua, them }) {
  return (
    <div>
      <h4 className="nhan-nho mb-2 flex items-center gap-1.5"><Icon className="size-3.5" aria-hidden /> {tieuDe} <span className="font-normal">({ds.length})</span></h4>
      <ul className="mb-2 divide-y divide-slate-100 rounded border border-slate-200">
        {ds.map((x) => (
          <li key={x.id} className={clsx('flex items-center justify-between gap-2 px-3 py-2', !x.dang_hoat_dong && 'text-slate-400 line-through')}>
            <span className="min-w-0 truncate">{x.ten}{x.dia_chi && <span className="ml-1 text-xs text-slate-400">· {x.dia_chi}</span>}</span>
            {soNguoi && <span className="so flex shrink-0 items-center gap-1 text-xs text-slate-500"><Users className="size-3" aria-hidden />{soNguoi[x.id] || 0}</span>}
          </li>
        ))}
        {ds.length === 0 && <li className="px-3 py-2 text-[13px] text-slate-400">Chưa có</li>}
      </ul>
      {coSua && <ThemNhanh nhan={`Thêm ${tieuDe.toLowerCase()}`} guiDi={them} />}
    </div>
  );
}

// Tên người (link hồ sơ) của một cấp quản lý; trống thì báo "chưa có" để thấy chỗ hổng.
function Nguoi({ ds, trong = 'Chưa có' }) {
  if (!ds.length) return <span className="text-amber-700">{trong}</span>;
  return ds.map((n, i) => (
    <span key={n.id}>{i > 0 && ', '}<Link to={`/employees/${n.id}`} className="font-semibold text-navy-900 hover:text-accent-700 hover:underline">{n.ho_ten}</Link></span>
  ));
}

function Cap({ nhan, mau, children }) {
  return (
    <div className="flex flex-wrap items-baseline gap-x-2 gap-y-1 text-[13px]">
      <span className={clsx('shrink-0 rounded px-1.5 py-0.5 text-[11px] font-bold uppercase tracking-wide', mau)}>{nhan}</span>
      <span className="min-w-0">{children}</span>
    </div>
  );
}

/** Cấu trúc quản lý 6 cấp của một công ty, dựng từ vị trí + vai trò của người đang làm (020). */
function CoCauQuanLy({ nguoi, phongBan, khuVuc }) {
  const tenKv = Object.fromEntries(khuVuc.map((k) => [k.id, k.ten]));
  const ngoaiPb = nguoi.filter((n) => !n.phong_ban_id);
  const kvKhongPb = ngoaiPb.filter((n) => n.vai_tro === 'quan_ly_khu_vuc');
  return (
    <div className="space-y-3">
      <Cap nhan="Quản lý công ty" mau="bg-navy-900 text-white"><Nguoi ds={nguoi.filter((n) => n.vai_tro === 'quan_tri')} /></Cap>
      {kvKhongPb.length > 0 && (
        <Cap nhan="Quản lý khu vực (cả khu vực)" mau="bg-teal-50 text-teal-800">
          {kvKhongPb.map((n, i) => <span key={n.id}>{i > 0 && ' · '}<Nguoi ds={[n]} /> <span className="text-slate-500">({tenKv[n.khu_vuc_id] || '?'})</span></span>)}
        </Cap>
      )}
      <ul className="grid gap-3 lg:grid-cols-2">
        {phongBan.filter((p) => p.dang_hoat_dong).map((p) => {
          const trongPb = nguoi.filter((n) => n.phong_ban_id === p.id);
          const kvIds = [...new Set(trongPb.map((n) => n.khu_vuc_id).filter(Boolean))];
          const dsNhom = trongPb.filter((n) => n.vai_tro === 'quan_ly_nhom').map((n) => ({ ...n, so: nguoi.filter((x) => x.quan_ly_id === n.id).length }));
          return (
            <li key={p.id} className="rounded-xl border border-slate-200 p-4">
              <div className="mb-2 flex items-center gap-2 font-semibold"><Briefcase className="size-4 text-slate-400" aria-hidden />{p.ten}
                <span className="so ml-auto flex items-center gap-1 text-xs font-normal text-slate-500"><Users className="size-3" aria-hidden />{trongPb.length}</span></div>
              <Cap nhan="QL phòng ban" mau="bg-accent-50 text-accent-700"><Nguoi ds={trongPb.filter((n) => n.vai_tro === 'quan_ly_phong_ban')} /></Cap>
              {(kvIds.length > 0 || dsNhom.length > 0) && (
                <ul className="mt-3 space-y-2 border-l-2 border-slate-100 pl-3">
                  {kvIds.map((kv) => {
                    const o = trongPb.filter((n) => n.khu_vuc_id === kv);
                    return (
                      <li key={kv}><Cap nhan={`${tenKv[kv] || 'Khu vực'} · ${o.length}`} mau="bg-teal-50 text-teal-800">
                        <span className="text-slate-500">QL khu vực: </span><Nguoi ds={o.filter((n) => n.vai_tro === 'quan_ly_khu_vuc')} /></Cap></li>
                    );
                  })}
                  {dsNhom.map((n) => (
                    <li key={n.id}><Cap nhan={`Nhóm · ${n.so}`} mau="bg-violet-50 text-violet-700">
                      <span className="text-slate-500">QL nhóm: </span><Nguoi ds={[n]} />
                      {!n.so && <span className="text-amber-700"> — chưa ai nhận làm quản lý trực tiếp</span>}</Cap></li>
                  ))}
                </ul>
              )}
            </li>
          );
        })}
      </ul>
      {ngoaiPb.length > kvKhongPb.length && <p className="text-[12px] text-slate-500">{ngoaiPb.length - kvKhongPb.length} người chưa xếp phòng ban.</p>}
    </div>
  );
}

/** Quản lý HST: chỉ quản trị HST thấy và đổi được; luôn còn ít nhất một người (DB chặn). */
function QuanLyHst({ hst, ds, ungVien, taiLai }) {
  const [chon, setChon] = useState('');
  const [loi, setLoi] = useState('');
  const lam = async (f) => { setLoi(''); try { await f(); await taiLai(); setChon(''); } catch (e) { setLoi(loiCua(e)); } };
  const bo = (d) => window.confirm(`Bỏ quyền quản lý hệ sinh thái của ${d.ho_ten}?`) && lam(() => api.delete(`/to-chuc/quan-tri-hst/${hst}/${d.nhan_vien_id}`));
  const con = ungVien.filter((n) => !ds.some((d) => d.nhan_vien_id === n.id));
  return (
    <div className="mb-4 rounded-xl border border-amber-200 bg-amber-50/50 p-3">
      <div className="flex flex-wrap items-center gap-2 text-[13px]">
        <span className="flex items-center gap-1.5 font-semibold text-amber-900"><Crown className="size-4" aria-hidden />Quản lý hệ sinh thái</span>
        {ds.map((d) => (
          <span key={d.nhan_vien_id} className="flex items-center gap-1 rounded-full bg-white px-2.5 py-1 font-medium ring-1 ring-amber-200">{d.ho_ten}
            {ds.length > 1 && <button onClick={() => bo(d)} className="rounded-full p-0.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Bỏ ${d.ho_ten}`}><X className="size-3.5" /></button>}
          </span>
        ))}
        <span className="ml-auto flex items-center gap-2">
          <select value={chon} onChange={(e) => setChon(e.target.value)} className="o-nhap !h-8 !w-48 text-[13px]" aria-label="Chọn người thêm làm quản lý hệ sinh thái">
            <option value="">Thêm người…</option>{con.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}
          </select>
          <button disabled={!chon} onClick={() => lam(() => api.post('/to-chuc/quan-tri-hst', { he_sinh_thai_id: hst, nhan_vien_id: chon }))} className="nut nut-chinh !h-8 !px-3">Thêm</button>
        </span>
      </div>
      <p className="mt-1.5 text-[12px] text-amber-900/70">Toàn quyền mọi công ty trong hệ sinh thái: mở công ty, sửa ma trận quyền, chọn công ty dùng module.</p>
      {loi && <p role="alert" className="mt-1 text-[13px] text-red-700">{loi}</p>}
    </div>
  );
}

export default function ToChuc() {
  const { coQuyen, laQuanTriHst, taiToi } = useAuth();
  const { cay, loi, taiLai } = useCay();

  if (loi) return <p role="alert" className="m-8 rounded border border-[#fecaca] bg-[#fef2f2] p-4 text-[#991b1b]">{loi}</p>;
  if (!cay) return <div className="m-8 h-60 animate-pulse rounded-lg bg-slate-100" />;

  const themVao = (loai, congTyId) => async (ten) => { await api.post(`/to-chuc/${loai}`, { cong_ty_id: congTyId, ten }); await taiLai(); };
  const themCongTy = (hstId) => async (ten) => {
    // mã công ty: viết tắt không dấu từ tên — đổi được sau
    const ma = ten.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'D').split(/\s+/).map((w) => w[0]).join('').toUpperCase().slice(0, 10);
    await api.post('/to-chuc/cong-ty', { he_sinh_thai_id: hstId, ma: ma || 'CT', ten });
    await Promise.all([taiLai(), taiToi()]);
  };

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Sơ đồ tổ chức']} tieuDe="Sơ đồ tổ chức"
        moTa="Quản lý hệ sinh thái → công ty → phòng ban → khu vực trong phòng ban → nhóm → nhân viên. Người quản lý lấy theo vai trò và vị trí hiện tại; gán ở hồ sơ (Chuyển phòng ban)." />
      <div className="space-y-8">
        {cay.he_sinh_thai.map((h) => {
          const dsCongTy = cay.cong_ty.filter((c) => c.he_sinh_thai_id === h.id);
          return (
            <section key={h.id}>
              <h2 className="mb-3 flex items-center gap-2 text-lg font-semibold tracking-[-0.02em]">
                <span className="flex size-8 items-center justify-center rounded bg-navy-900 text-white"><Globe2 className="size-4" aria-hidden /></span>
                {h.ten}<span className="text-sm font-normal text-slate-500">· {dsCongTy.length} công ty</span>
              </h2>
              {laQuanTriHst(h.id) && (
                <QuanLyHst hst={h.id} ds={cay.quan_tri_hst.filter((q) => q.he_sinh_thai_id === h.id)} taiLai={taiLai}
                  ungVien={[...new Map(cay.nguoi.filter((n) => dsCongTy.some((c) => c.id === n.cong_ty_id)).map((n) => [n.id, n])).values()]} />
              )}
              <div className="space-y-4 border-l-2 border-slate-200 pl-4 md:ml-4 md:pl-6">
                {dsCongTy.map((c) => {
                  const cua = (ds) => ds.filter((x) => x.cong_ty_id === c.id);
                  const coSua = coQuyen('to_chuc.sua', c.id);
                  return (
                    <article key={c.id} className="the p-5">
                      <h3 className="mb-4 flex flex-wrap items-center gap-2 font-semibold">
                        <Building2 className="size-4 text-slate-500" aria-hidden /> {c.ten}
                        <span className="rounded bg-slate-100 px-1.5 py-0.5 font-mono text-xs font-semibold">{c.ma}</span>
                        <span className="so ml-auto rounded-full bg-accent-50 px-2.5 py-0.5 text-xs font-semibold text-accent-700">{cay.so_nguoi[c.id] || 0} nhân sự</span>
                      </h3>
                      <h4 className="nhan-nho mb-2 flex items-center gap-1.5"><UserCog className="size-3.5" aria-hidden /> Cơ cấu quản lý</h4>
                      <CoCauQuanLy nguoi={cay.nguoi.filter((n) => n.cong_ty_id === c.id)} phongBan={cua(cay.phong_ban)} khuVuc={cua(cay.khu_vuc)} />
                      <h4 className="nhan-nho mb-2 mt-6 border-t border-slate-100 pt-4">Danh mục</h4>
                      <div className="grid gap-6 md:grid-cols-3">
                        <Nhanh icon={Briefcase} tieuDe="Phòng ban" ds={cua(cay.phong_ban)} soNguoi={cay.so_nguoi} coSua={coSua} them={themVao('phong-ban', c.id)} />
                        <Nhanh icon={MapPin} tieuDe="Khu vực" ds={cua(cay.khu_vuc)} soNguoi={cay.so_nguoi} coSua={coSua} them={themVao('khu-vuc', c.id)} />
                        <Nhanh icon={Users} tieuDe="Chức danh" ds={cua(cay.chuc_danh)} coSua={coSua} them={themVao('chuc-danh', c.id)} />
                      </div>
                    </article>
                  );
                })}
                {laQuanTriHst(h.id) && <ThemNhanh nhan="Thêm công ty" guiDi={themCongTy(h.id)} />}
              </div>
            </section>
          );
        })}
      </div>
    </div>
  );
}
