/**
 * Marketing › Mạng xã hội (docs/11, 12): KÊNH (Facebook / Zalo) × MỤC (Nhắn tin, Danh bạ, Tự động, Cài đặt) — như QLCV1.
 * Lead từ kênh về đơn vị Marketing chung. Nối / gỡ kênh: quyền "Quản lý kết nối kênh" hoặc quản trị HST; đọc / trả lời tin: theo thẻ lead.
 * URL: ?kenh=facebook|zalo&muc=nhan_tin|danh_ba|tu_dong|cai_dat (đăng nhập xong quay về kèm ?fb= / ?fb_loi= hoặc ?kenh=zalo&zl= / ?zl_loi= → mở Cài đặt).
 */
import { useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { BookUser, MessagesSquare, Settings, Zap } from 'lucide-react';
import { useAuth } from '../lib/auth';
import { useModules } from '../lib/module';
import { BaoLoi, DauTrang } from '../components/HuyHieu';
import TheKetNoiKenh from '../components/TheKetNoiKenh';
import HopThu from '../components/mxh/HopThu';
import DanhBa from '../components/mxh/DanhBa';
import TuDong from '../components/mxh/TuDong';
import CauHinhApp from '../components/mxh/CauHinhApp';
import { KENH as KC } from '../components/mxh/kenh';

const KENH = Object.entries(KC).map(([k, c]) => [k, c.ten, c.Icon]);
const MUC = [['nhan_tin', 'Nhắn tin', MessagesSquare], ['danh_ba', 'Danh bạ', BookUser], ['tu_dong', 'Tự động', Zap], ['cai_dat', 'Cài đặt', Settings]];

function Tab({ ds, chon, doi, nhan }) {
  return (
    <div className="inline-flex max-w-full overflow-x-auto rounded-lg border border-slate-200 bg-white p-0.5" role="tablist" aria-label={nhan}>
      {ds.map(([k, t, Icon]) => (
        <button key={k} role="tab" aria-selected={chon === k} onClick={() => doi(k)}
          className={clsx('flex shrink-0 items-center gap-1.5 rounded-md px-3 py-2 text-[13px] font-semibold', chon === k ? 'bg-accent-600 text-white' : 'text-slate-600 hover:bg-slate-50')}>
          <Icon className="size-4" aria-hidden />{t}</button>))}
    </div>
  );
}

export default function MangXaHoi() {
  const { congTy, coQuyen, laQuanTriHst } = useAuth();
  const [tham, setTham] = useSearchParams();
  const kenh = tham.get('kenh') === 'zalo' ? 'zalo' : 'facebook';
  const [qTam, qLoi] = kenh === 'zalo' ? ['zl', 'zl_loi'] : ['fb', 'fb_loi'];   // tham số máy chủ đặt khi đăng nhập kênh xong
  const tuFb = tham.has(qTam) || tham.has(qLoi);
  const muc = tuFb ? 'cai_dat' : (MUC.some(([k]) => k === tham.get('muc')) ? tham.get('muc') : 'nhan_tin');
  const mods = useModules(congTy?.id);
  const mkt = mods?.find((m) => m.ma === 'marketing');
  const coKenh = laQuanTriHst(congTy?.he_sinh_thai_id) || coQuyen('ket_noi_kenh.quan_ly');
  const dat = (k, v) => setTham((t) => { const x = new URLSearchParams(t); x.set(k, v); return x; }, { replace: true });
  const moHoiThoai = (id) => setTham((t) => { const x = new URLSearchParams(t); x.set('muc', 'nhan_tin'); x.set('ht', id); return x; }, { replace: true });
  const boThamFb = () => setTham((t) => { const x = new URLSearchParams(t); x.delete(qTam); x.delete(qLoi); x.set('muc', 'cai_dat'); return x; }, { replace: true });

  let noiDung;
  const kc = KC[kenh];
  if (muc === 'nhan_tin') noiDung = <HopThu key={kenh} congTyId={congTy?.id} kenh={kenh} moBanDau={tham.get('ht')} />;
  else if (muc === 'danh_ba') noiDung = <DanhBa congTyId={congTy?.id} kenh={kenh} moHoiThoai={moHoiThoai} />;
  else if (muc === 'tu_dong') noiDung = <TuDong congTyId={congTy?.id} kenh={kenh} duocSua={coKenh} />;
  else {
    noiDung = (
      <section className="the max-w-3xl p-6">
        <h2 className="mb-1 flex items-center gap-2 font-semibold"><kc.Icon className="size-5 text-accent-600" aria-hidden />{kenh === 'zalo' ? 'Zalo Official Account' : 'Trang Facebook'}</h2>
        <p className="mb-4 text-[13px] text-slate-600">Tin nhắn khách gửi tới {kc.donVi} đã nối thành thẻ lead trong Marketing, kèm hồ sơ khách và hội thoại.
          {kenh === 'zalo' && ' Chỉ trả lời được trong 7 ngày kể từ tin cuối của khách.'}</p>
        {coKenh
          ? <div className="space-y-4"><CauHinhApp kenh={kenh} /><TheKetNoiKenh key={kenh} kenh={kenh} congTyId={congTy?.id} moduleId={mkt?.id} tamId={tham.get(qTam)} maLoi={tham.get(qLoi)} xongTam={boThamFb} /></div>
          : <p className="rounded bg-slate-50 px-3 py-2 text-[13px] text-slate-600">Cần quyền "Quản lý kết nối kênh" để nối hoặc gỡ {kc.donVi}.</p>}
      </section>
    );
  }

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Marketing', 'Mạng xã hội']} tieuDe="Mạng xã hội"
        moTa="Nối Trang Facebook, Zalo OA để lấy lead về Marketing chung, trả lời khách, rồi chia lead cho công ty." />
      {mods === null ? <div className="h-40 animate-pulse rounded-2xl bg-slate-100" /> : !mkt ? (
        <BaoLoi>Đơn vị đang chọn không dùng Marketing. Chọn "Marketing chung" ở ô công ty để dùng mạng xã hội.</BaoLoi>
      ) : (
        <>
          <div className="mb-5 flex flex-wrap items-center gap-3">
            <Tab ds={KENH} chon={kenh} doi={(k) => dat('kenh', k)} nhan="Kênh" />
            <Tab ds={MUC} chon={muc} doi={(k) => dat('muc', k)} nhan="Mục" />
          </div>
          {noiDung}
        </>
      )}
    </div>
  );
}
