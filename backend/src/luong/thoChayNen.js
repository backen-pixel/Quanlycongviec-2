/**
 * Thợ chạy nền của quy trình (migration 025). Mỗi ~15 giây gọi luong_chay_den_han():
 *   • việc "chờ" tới hạn → DB tự chạy tiếp luồng ngay trong hàm đó
 *   • việc "email" → trả về đây, gửi qua SMTP rồi báo lại luong_xong_email() (lỗi thì DB hẹn thử lại, quá 3 lần ghi lỗi)
 * Không có người dùng đứng sau nên phải dùng khoá service — chỉ để gọi đúng 2 hàm trên, route API vẫn không dùng khoá này.
 * Chạy nhiều máy chủ cùng lúc vẫn an toàn: DB nhặt việc bằng FOR UPDATE SKIP LOCKED.
 */
const nodemailer = require('nodemailer');
const { xuLyTinVao, boSungTenKhach } = require('./tinVao');
const { kiemTokenKenh } = require('./kiemKenh');
const { guiTinRa } = require('./tinRa');

/** Hàm gửi email từ SMTP_URL (vd smtps://user:pass@smtp.gmail.com:465); chưa cấu hình → null. */
function taoGuiEmail(env = process.env) {
  if (!env.SMTP_URL) return null;
  const may = nodemailer.createTransport(env.SMTP_URL);
  const tu = env.SMTP_FROM || 'QLCV2 <no-reply@localhost>';
  // BCC: người nhận không thấy email của nhau
  return (den, tieuDe, noiDung) => may.sendMail({ from: tu, to: tu, bcc: den, subject: tieuDe, text: noiDung });
}

/** Một lượt: nhặt việc đến hạn, gửi email, báo kết quả. Trả số việc email đã xử lý. */
// DB (025) còn tạo link kiểu cũ /m/<module>?mo=<id> → đổi sang đường tiếng Anh trước khi gửi email
const duongMoi = (d) => String(d || '').replace(/^\/m\/([^?]*)\?mo=/, '/modules/$1?record=').replace(/^\/m\//, '/modules/');

const NHAC_MOI_MS = 5 * 60 * 1000;
const nhacLuc = new WeakMap(); // lần gọi nhắc hạn gần nhất, theo client DB

async function chayMotLuot({ db, guiEmail, appUrl }) {
  // Báo cáo hằng ngày (027): tới giờ chốt của mẫu thì điền số tự động — lỗi ở đây không chặn phần quy trình
  const bcn = await db.rpc('bcn_chot_den_han');
  if (bcn.error) console.error('Thợ chạy nền: chốt báo cáo ngày lỗi:', bcn.error.message);
  else if (bcn.data) console.log(`Thợ chạy nền: đã chốt ${bcn.data} phiếu báo cáo ngày`);
  // 267: nhắc người chưa nộp (15 phút sau giờ chốt kết quả), chốt số CRM của ngày đã qua — mỗi hàm tự chống chạy trùng
  for (const [ten, viec] of [['bcn_nhac_chua_nop', 'nhắc chưa nộp'], ['bcn_chot_crm_cuoi_ngay', 'chốt CRM cuối ngày']]) {
    const r = await db.rpc(ten);
    if (r.error) console.error(`Thợ chạy nền: ${viec} lỗi:`, r.error.message);
    else if (r.data) console.log(`Thợ chạy nền: ${viec} — ${r.data} phiếu`);
  }

  // Tự nhắc hạn thẻ CRM / việc / chăm sóc (185): hàm quét cả kho thẻ nên chỉ gọi 5 phút một lần; tự chống gửi trùng; lỗi không chặn phần sau
  if (Date.now() - (nhacLuc.get(db) || 0) >= NHAC_MOI_MS) {
    nhacLuc.set(db, Date.now());
    const nhac = await db.rpc('nhac_han_crm');
    if (nhac.error) console.error('Thợ chạy nền: nhắc hạn lỗi:', nhac.error.message);
    else if (nhac.data) console.log(`Thợ chạy nền: đã gửi ${nhac.data} lời nhắc hạn`);
    // 417: hạn chốt của khách quá hạn → báo phụ trách deal (hàm riêng, mỗi mốc một lần mỗi hạn)
    const khach = await db.rpc('nhac_han_chot_khach');
    if (khach.error) console.error('Thợ chạy nền: nhắc hạn chốt của khách lỗi:', khach.error.message);
    else if (khach.data) console.log(`Thợ chạy nền: đã gửi ${khach.data} lời nhắc hạn chốt của khách`);
    // 482: đợt thanh toán quá hạn chưa thu đủ → báo Sale; quá 7 ngày → người chốt tiền (tin không số tiền)
    const dot = await db.rpc('nhac_dot_qua_han');
    if (dot.error) console.error('Thợ chạy nền: nhắc đợt thanh toán quá hạn lỗi:', dot.error.message);
    else if (dot.data) console.log(`Thợ chạy nền: đã gửi ${dot.data} lời nhắc đợt thanh toán quá hạn`);
    // 538: ô phiếu phát sinh chưa xem sau N giờ → nhắc người giữ; gấp đôi → báo quản lý
    const psO = await db.rpc('nhac_phat_sinh');
    if (psO.error) console.error('Thợ chạy nền: nhắc ô phát sinh lỗi:', psO.error.message);
    else if (psO.data) console.log(`Thợ chạy nền: đã gửi ${psO.data} lời nhắc ô phát sinh`);
    // 543: thẻ Sản xuất / Lắp đặt chờ tiếp nhận mà người giữ không phải quản lý (vd Sale) → báo quản đốc / điều phối, mỗi thẻ một lần
    const tn = await db.rpc('nhac_tiep_nhan_quan_ly');
    if (tn.error) console.error('Thợ chạy nền: nhắc tiếp nhận cho quản lý lỗi:', tn.error.message);
    else if (tn.data) console.log(`Thợ chạy nền: đã nhắc quản lý ${tn.data} thẻ chờ tiếp nhận`);
    // 487: đề nghị đổi hạn chờ quá 24 giờ → báo quản lý của người duyệt (mỗi đề nghị một lần)
    const deNghi = await db.rpc('nhac_de_nghi_cho');
    if (deNghi.error) console.error('Thợ chạy nền: báo đề nghị chờ lâu lỗi:', deNghi.error.message);
    else if (deNghi.data) console.log(`Thợ chạy nền: đã báo quản lý ${deNghi.data} đề nghị chờ lâu`);
    // 547: dự án sắp trễ / trễ (hạn hoàn thiện ở xưởng, ngày lắp) → báo Sale phụ trách deal, mỗi hạn một lần
    const duAn = await db.rpc('nhac_du_an_tre');
    if (duAn.error) console.error('Thợ chạy nền: báo dự án trễ lỗi:', duAn.error.message);
    else if (duAn.data) console.log(`Thợ chạy nền: đã báo ${duAn.data} dự án sắp trễ / trễ`);
  }

  // Tin từ Facebook / Zalo (030) — lỗi ở đây cũng không chặn phần quy trình
  try { await xuLyTinVao({ db }); } catch (e) { console.error('Thợ chạy nền: tin vào lỗi:', e.message); }
  try { await guiTinRa({ db }); } catch (e) { console.error('Thợ chạy nền: gửi tin khách lỗi:', e.message); }
  try { await kiemTokenKenh({ db }); } catch (e) { console.error('Thợ chạy nền: kiểm token kênh lỗi:', e.message); }
  try { await boSungTenKhach({ db }); } catch (e) { console.error('Thợ chạy nền: bổ sung tên khách lỗi:', e.message); }

  const { data, error } = await db.rpc('luong_chay_den_han', { p_toi_da: 50 });
  if (error) throw new Error(error.message);
  for (const v of data || []) {
    let loi = null;
    if (!guiEmail) loi = 'Máy chủ chưa cấu hình gửi email (SMTP_URL)';
    else {
      try {
        await guiEmail(v.den.map((x) => x.email), `[QLCV2] ${String(v.noi_dung).slice(0, 120)}`,
          `${v.noi_dung}\n\nMở việc: ${appUrl}${duongMoi(v.duong_dan)}\n\n— Email tự động từ quy trình QLCV2, vui lòng không trả lời.`);
      } catch (e) { loi = e.message || String(e); }
    }
    const r = await db.rpc('luong_xong_email', { p_id: v.id, p_loi: loi, p_so_gui: loi ? null : v.den.length });
    if (r.error) console.error('Thợ luồng: báo kết quả email lỗi:', r.error.message);
  }
  return (data || []).length;
}

/**
 * Tin nhắn chạy ngay, không chờ lượt 15 giây: webhook vừa nhận tin / người dùng vừa bấm Gửi thì "kích".
 * Đang chạy mà có kích mới thì chạy thêm đúng một vòng sau đó (không chồng lượt). Thợ chưa bật (máy dev) thì bỏ qua —
 * lượt định kỳ vẫn là đường dự phòng. Chạy song song với lượt định kỳ an toàn: DB nhặt tin bằng FOR UPDATE SKIP LOCKED.
 */
let dbTinNhan = null;
let dangTinNhan = false;
let kichLai = false;
function kichTinNhan() {
  if (!dbTinNhan) return false;
  if (dangTinNhan) { kichLai = true; return true; }
  dangTinNhan = true;
  (async () => {
    do {
      kichLai = false;
      try { await xuLyTinVao({ db: dbTinNhan }); } catch (e) { console.error('Tin nhắn ngay: tin vào lỗi:', e.message); }
      try { await guiTinRa({ db: dbTinNhan }); } catch (e) { console.error('Tin nhắn ngay: gửi tin lỗi:', e.message); }
    } while (kichLai);
    dangTinNhan = false;
  })();
  return true;
}

/** Chạy định kỳ; lượt trước chưa xong thì bỏ lượt này. Trả hàm dừng. */
function batDau({ db, guiEmail, appUrl, moiMs = 15000 }) {
  dbTinNhan = db;
  let dang = false;
  const luot = async () => {
    if (dang) return;
    dang = true;
    try { await chayMotLuot({ db, guiEmail, appUrl }); } catch (e) { console.error('Thợ luồng:', e.message); } finally { dang = false; }
  };
  const h = setInterval(luot, moiMs);
  h.unref();
  luot();
  return () => clearInterval(h);
}

module.exports = { taoGuiEmail, chayMotLuot, batDau, kichTinNhan };
