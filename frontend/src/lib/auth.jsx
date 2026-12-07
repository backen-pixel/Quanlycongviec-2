import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import api, { coPhien, luuPhien, xoaPhien } from './api';
import { VAI_TRO } from './dinhDang';

const AuthCtx = createContext(null);

function docCongTyDaChon() {
  try { return localStorage.getItem('cong_ty_id'); } catch { return null; }
}

export function AuthProvider({ children }) {
  const [toi, setToi] = useState(null);       // { nhan_vien, cong_ty[], quyen{cong_ty_id: []}, vai_tro{}, quan_tri_he_sinh_thai[] }
  const [dangTai, setDangTai] = useState(true);
  const [congTyId, setCongTyId] = useState(docCongTyDaChon);
  const [dsVaiTro, setDsVaiTro] = useState([]); // vai trò của HST đang chọn (có thể có vai tự tạo)
  const [dsQuyen, setDsQuyen] = useState([]);   // danh mục quyền (mã → tên)

  const taiToi = useCallback(async () => {
    const { data } = await api.get('/auth/toi');
    setToi(data);
    // công ty đã chọn không còn thấy được (đổi tài khoản / bị gỡ) → chọn công ty đầu tiên
    setCongTyId((cu) => (data.cong_ty.some((c) => c.id === cu) ? cu : data.cong_ty[0]?.id ?? null));
    return data;
  }, []);

  useEffect(() => {
    if (!coPhien()) { setDangTai(false); return; }
    let huy = false;
    // Chỉ bỏ phiên khi máy chủ nói rõ không dùng được (401 phiên hết hạn, 403 chưa có hồ sơ / bị khoá / nghỉ việc).
    // Máy chủ chậm, hết giờ chạy lệnh, mất mạng: thử lại 3 lần, vẫn hỏng thì giữ phiên (tải lại trang là vào lại được).
    const thu = async (lan) => {
      try { await taiToi(); } catch (e) {
        const st = e.response?.status;
        if (st === 401 || st === 403) { xoaPhien(); return; }
        if (lan >= 3 || huy) return;
        await new Promise((r) => setTimeout(r, 1500 * (lan + 1)));
        if (!huy) await thu(lan + 1);
      }
    };
    thu(0).finally(() => { if (!huy) setDangTai(false); });
    return () => { huy = true; };
  }, [taiToi]);

  useEffect(() => { if (congTyId) localStorage.setItem('cong_ty_id', congTyId); }, [congTyId]);

  const { pathname } = useLocation();
  const navigate = useNavigate();
  const congTyChon = toi?.cong_ty.find((c) => c.id === congTyId) || null;   // công ty người dùng chọn (nhớ trong trình duyệt)
  // Marketing là khối chung (031): trang /m/marketing… luôn làm việc trong đơn vị Marketing chung cùng HST, không đổi công ty đã chọn
  const congTyChung = toi?.cong_ty.find((c) => c.loai === 'chung' && c.he_sinh_thai_id === congTyChon?.he_sinh_thai_id) || null;
  const trongMkt = pathname === '/modules/marketing' || pathname.startsWith('/modules/marketing/');
  const congTy = (trongMkt && congTyChung) || congTyChon;
  const ctId = congTy?.id ?? null;
  const hstId = congTy?.he_sinh_thai_id;
  // chọn công ty khác khi đang ở Marketing → về Tổng quan (Marketing chỉ chạy ở đơn vị chung)
  const chonCongTy = useCallback((id) => {
    setCongTyId(id);
    if (trongMkt && congTyChung && id !== congTyChung.id) navigate('/dashboard');
  }, [trongMkt, congTyChung, navigate]);
  const taiVaiTro = useCallback(() => {
    if (!hstId) return Promise.resolve();
    return api.get('/phan-quyen', { params: { he_sinh_thai_id: hstId } }).then((r) => { setDsVaiTro(r.data.vai_tro); setDsQuyen(r.data.quyen); }).catch(() => setDsVaiTro([]));
  }, [hstId]);
  useEffect(() => { taiVaiTro(); }, [taiVaiTro]);

  const dangNhap = useCallback(async (email, password, ghiNho = true) => {
    const { data } = await api.post('/auth/dang-nhap', { email, password });
    luuPhien(data, ghiNho);
    try {
      return await taiToi();
    } catch (e) {
      xoaPhien(); // đăng nhập đúng nhưng chưa có hồ sơ / bị khoá → không giữ phiên
      throw e;
    }
  }, [taiToi]);

  const dangXuat = useCallback(() => {
    api.post('/auth/dang-xuat').catch(() => {}); // ghi nhật ký + thu hồi phiên; không chờ
    xoaPhien();
    localStorage.removeItem('cong_ty_id');
    setToi(null);
  }, []);

  const gt = useMemo(() => ({
    toi, dangTai, dangNhap, dangXuat, taiToi,
    congTy, congTyChon, congTyChung, chonCongTy, dsVaiTro, taiVaiTro,
    /** Quyền ở công ty đang làm việc (hoặc công ty chỉ định). Chỉ để ẩn/hiện — backend + DB vẫn chặn lại. */
    coQuyen: (quyen, id = ctId) => !!toi?.quyen?.[id]?.includes(quyen),
    laQuanTriHst: (id = hstId) => !!toi?.quan_tri_he_sinh_thai?.includes(id),
    tenQuyen: (ma) => dsQuyen.find((q) => q.ma === ma)?.ten || ma,
    tenVaiTro: (ma) => dsVaiTro.find((v) => v.ma === ma)?.ten || VAI_TRO[ma]?.nhan || ma,
  }), [toi, dangTai, dangNhap, dangXuat, taiToi, congTy, congTyChon, congTyChung, chonCongTy, ctId, dsVaiTro, dsQuyen, taiVaiTro, hstId]);

  return <AuthCtx.Provider value={gt}>{children}</AuthCtx.Provider>;
}

export const useAuth = () => useContext(AuthCtx);
