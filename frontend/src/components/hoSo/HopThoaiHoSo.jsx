import { useEffect, useMemo, useState } from 'react';
import { Check, Copy, Loader2, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { useAuth } from '../../lib/auth';
import { useCay, danhMucCua } from '../../lib/useCay';
import { homNay } from '../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../HuyHieu';
import ONgay from '../ONgay';

export function ChoNghiViec({ nv, hienTai, dong, xong }) {
  const [ngay, setNgay] = useState(homNay());
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  async function xacNhan() {
    setDangGui(true);
    try { await api.post(`/nhan-vien/${nv.id}/nghi-viec`, { ngay, cong_ty_id: hienTai?.cong_ty_id }); xong(); } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }
  return (
    <HopThoai tieuDe={`Cho ${nv.ho_ten} nghỉ việc?`} moTa={`Nghỉ tại ${hienTai?.cong_ty?.ten || 'công ty hiện tại'}. Hồ sơ và lịch sử vẫn giữ nguyên; còn vị trí ở công ty khác thì vẫn đang làm ở đó.`} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button onClick={xacNhan} disabled={dangGui} className="nut nut-huy">Xác nhận cho nghỉ việc</button></>}>
      <label className="block"><span className="nhan-truong">Ngày nghỉ</span>
        <ONgay value={ngay} min={nv.ngay_vao} max={homNay()} onChange={(e) => setNgay(e.target.value)} className="o-nhap" /></label>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}

/** Chuyển phòng ban / chức danh / khu vực / quản lý / vai trò — đóng vị trí cũ, mở vị trí mới, ghi lý do. */
export function ChuyenCongTac({ nv, hienTai, dong, xong }) {
  const { coQuyen, dsVaiTro } = useAuth();
  const { cay } = useCay();
  const ct = hienTai?.cong_ty_id;
  const dm = useMemo(() => danhMucCua(cay, ct), [cay, ct]);
  const [f, setF] = useState({ ngay: homNay(), phong_ban_id: hienTai?.phong_ban_id || '', khu_vuc_id: hienTai?.khu_vuc_id || '',
    chuc_danh_id: hienTai?.chuc_danh_id || '', quan_ly_id: hienTai?.quan_ly_id || '', vai_tro: hienTai?.vai_tro || 'nhan_vien', ly_do: '' });
  const [dsQl, setDsQl] = useState([]);
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => {
    api.get('/nhan-vien', { params: { cong_ty_id: ct, so_dong: 100 } }).then((r) => setDsQl(r.data.du_lieu.filter((x) => x.id !== nv.id))).catch(() => {});
  }, [ct, nv.id]);
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  async function luu() {
    setDangGui(true); setLoi('');
    try { await api.post(`/nhan-vien/${nv.id}/chuyen-cong-tac`, { ...f, cong_ty_id: ct }); xong(); } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }
  const chon = (k, nhan, ds, tenCot = 'ten') => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={f[k]} onChange={doi(k)} className="o-nhap"><option value="">— Không —</option>{ds.map((x) => <option key={x.id || x.ma} value={x.id || x.ma}>{x[tenCot]}</option>)}</select></label>
  );
  return (
    <HopThoai tieuDe="Chuyển phòng ban / vị trí" moTa={`${nv.ho_ten} · ${hienTai?.cong_ty?.ten || ''}. Vị trí cũ kết thúc hôm trước ngày hiệu lực.`} dong={dong} rong="max-w-2xl"
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button onClick={luu} disabled={dangGui} className="nut nut-chinh">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu điều chuyển</button></>}>
      <div className="grid gap-4 sm:grid-cols-2">
        <label className="block"><span className="nhan-truong">Ngày hiệu lực *</span><ONgay value={f.ngay} onChange={doi('ngay')} className="o-nhap" /></label>
        {chon('chuc_danh_id', 'Chức danh', dm.chucDanh)}
        {chon('phong_ban_id', 'Phòng ban', dm.phongBan)}
        {chon('khu_vuc_id', 'Khu vực', dm.khuVuc)}
        {chon('quan_ly_id', 'Quản lý trực tiếp', dsQl, 'ho_ten')}
        <label className="block"><span className="nhan-truong">Vai trò hệ thống</span>
          <select value={f.vai_tro} onChange={doi('vai_tro')} className="o-nhap">
            {dsVaiTro.filter((v) => v.ma !== 'quan_tri' || coQuyen('to_chuc.sua', ct)).map((v) => <option key={v.ma} value={v.ma}>{v.ten}</option>)}
          </select></label>
        <label className="block sm:col-span-2"><span className="nhan-truong">Lý do / căn cứ (ghi vào nhật ký)</span>
          <textarea rows={2} value={f.ly_do} onChange={doi('ly_do')} placeholder="Ví dụ: Quyết định số 12/QĐ-NS ngày …" className="o-nhap !h-auto py-2" /></label>
      </div>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}

/** Mật khẩu tạm chỉ hiện MỘT lần — người cấp chuyển cho nhân viên, nhân viên đổi sau khi đăng nhập. */
export function MatKhauTam({ kq, dong }) {
  const [daChep, setDaChep] = useState(false);
  return (
    <HopThoai tieuDe="Mật khẩu tạm thời" moTa="Chỉ hiện một lần. Gửi cho nhân viên qua kênh riêng, không gửi kèm email đăng nhập." dong={dong}
      chan={<button onClick={dong} className="nut nut-chinh">Đã lưu, đóng</button>}>
      <dl className="space-y-3 text-[13px]">
        <div><dt className="nhan-nho">Email đăng nhập</dt><dd className="font-mono text-base">{kq.email}</dd></div>
        <div><dt className="nhan-nho">Mật khẩu tạm</dt>
          <dd className="mt-1 flex items-center gap-2">
            <code className="flex-1 rounded bg-slate-100 px-3 py-2 font-mono text-base">{kq.mat_khau_tam}</code>
            <button onClick={() => { navigator.clipboard?.writeText(kq.mat_khau_tam); setDaChep(true); }} className="nut nut-phu"><Copy className="size-4" aria-hidden />{daChep ? 'Đã chép' : 'Chép'}</button>
          </dd></div>
      </dl>
    </HopThoai>
  );
}

/** Ẩn danh hoá theo NĐ 13/2023 — không hoàn tác. Nói rõ xoá gì / giữ gì, bắt ghi căn cứ và gõ mã NV. */
export function AnDanhHoa({ nv, dong, xong }) {
  const [lyDo, setLyDo] = useState('');
  const [ma, setMa] = useState('');
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  async function xacNhan() {
    setDangGui(true); setLoi('');
    try { await api.post(`/nhan-vien/${nv.id}/an-danh`, { ly_do: lyDo, xac_nhan: ma }); xong(); } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }
  const dong_ = (ds, Icon, mau) => ds.map((x) => <li key={x} className="flex gap-2"><Icon className={`mt-0.5 size-4 shrink-0 ${mau}`} aria-hidden />{x}</li>);
  return (
    <HopThoai tieuDe={`Ẩn danh hoá hồ sơ ${nv.ma_nv}?`} moTa="Thực hiện yêu cầu xoá dữ liệu cá nhân theo Nghị định 13/2023. KHÔNG thể hoàn tác." dong={dong} rong="max-w-xl"
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={xacNhan} disabled={dangGui || ma !== nv.ma_nv || lyDo.trim().length < 5} className="nut nut-huy">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Ẩn danh hoá vĩnh viễn</button></>}>
      <div className="grid gap-4 text-[13px] sm:grid-cols-2">
        <div className="rounded-xl bg-rose-50 p-4"><div className="mb-2 font-semibold text-rose-800">Sẽ xoá vĩnh viễn</div>
          <ul className="space-y-1 text-rose-900">{dong_(['Họ tên, email, số điện thoại', 'Ngày sinh, giới tính, quốc tịch, dân tộc', 'CCCD, mã số thuế, số sổ BHXH', 'Ngân hàng, số tài khoản', 'Địa chỉ, người liên hệ khẩn cấp', 'Tài khoản đăng nhập', 'Tên / email / IP trong nhật ký cũ'], X, 'text-rose-600')}</ul></div>
        <div className="rounded-xl bg-emerald-50 p-4"><div className="mb-2 font-semibold text-emerald-800">Vẫn giữ (luật kế toán / lao động)</div>
          <ul className="space-y-1 text-emerald-900">{dong_(['Mã nhân viên', 'Ngày vào, ngày nghỉ', 'Lịch sử chức danh, phòng ban', 'Lương, loại hợp đồng, mức đóng BHXH', 'Dấu vết thao tác (không còn tên)'], Check, 'text-emerald-600')}</ul></div>
      </div>
      <label className="mt-4 block"><span className="nhan-truong">Căn cứ (ghi vào nhật ký) *</span>
        <textarea rows={2} value={lyDo} onChange={(e) => setLyDo(e.target.value)} placeholder="Ví dụ: Đơn yêu cầu xoá dữ liệu cá nhân ngày 15/11/2026" className="o-nhap !h-auto py-2" /></label>
      <label className="mt-3 block"><span className="nhan-truong">Gõ <b className="font-mono">{nv.ma_nv}</b> để xác nhận *</span>
        <input value={ma} onChange={(e) => setMa(e.target.value.trim())} className="o-nhap font-mono" /></label>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}
