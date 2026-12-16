// Chạy: node --test frontend/src/lib/cuaGhi.test.js   (T-448/T-454 K13 lát 1: cửa ghi chuẩn phía giao diện)
import test from 'node:test';
import assert from 'node:assert/strict';
import { CAU_BAN, CAU_LECH, LOI_KIEM_QUYEN, cauLoiGhi, laLoiTamThoi, loaiLoiGhi, maCua, taoBoGhi, taoRequestId, xuLyLoiTaiToi } from './cuaGhi.js';
import { napTuanTu } from './quyenRieng.js';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
const loi = (status, ma, loiText) => Object.assign(new Error('x'), { response: status ? { status, data: { loi: loiText || 'x', ma } } : undefined, request: {} });

test('request_id là uuid v4, mỗi lần một mã khác', () => {
  const a = taoRequestId(); const b = taoRequestId();
  assert.match(a, UUID); assert.match(b, UUID); assert.notEqual(a, b);
});

test('K7: cùng một ý định, bấm lại sau lỗi mạng / 503 thì GIỮ request_id; thành công rồi bấm lại thì mã mới', async () => {
  const ghi = taoBoGhi(); const thay = [];
  const lan = async (e) => { try { return await ghi('chot:ky1:v3', async (rid) => { thay.push(rid); if (e) throw e; return 'ok'; }); } catch (x) { return x; } };
  await lan(loi(0));                               // mất mạng
  await lan(loi(503, 'THU_LAI_SAU'));              // máy chủ bận
  await lan(loi(503));                             // 503 của middleware xác thực (không có mã)
  await lan(loi(504));                             // proxy hết giờ
  assert.equal(new Set(thay).size, 1, 'cả 4 lần thử lại dùng đúng một mã');
  assert.equal(await lan(null), 'ok');
  assert.equal(thay.length, 5); assert.equal(new Set(thay).size, 1, 'lần thành công vẫn là mã cũ (máy chủ nhận ra bản lặp)');
  await lan(null);
  assert.notEqual(thay[5], thay[0], 'sau khi xong, ý định mới → mã mới');
});

test('K7: lỗi dữ liệu (400, 403, 409 lệch phiên bản) thì bỏ mã — lần sau là ý định mới', async () => {
  for (const [st, ma] of [[400, 'KHONG_HOP_LE'], [403, 'KHONG_QUYEN'], [409, 'LECH_PHIEN_BAN']]) {
    const ghi = taoBoGhi(); const thay = [];
    for (let i = 0; i < 2; i++) await ghi('k', async (rid) => { thay.push(rid); throw loi(st, ma); }).catch(() => {});
    assert.notEqual(thay[0], thay[1], `${st} ${ma}`);
  }
});

test('K7: hai ý định khác nhau (khoá khác) không dùng chung mã', async () => {
  const ghi = taoBoGhi(); const thay = [];
  await ghi('a', async (rid) => { thay.push(rid); throw loi(0); }).catch(() => {});
  await ghi('b', async (rid) => { thay.push(rid); }).catch(() => {});
  assert.notEqual(thay[0], thay[1]);
});

test('phân loại lỗi ghi: 409 LECH_PHIEN_BAN → lech; 503/502/504/408/mất mạng → tam; còn lại → khac', () => {
  assert.equal(maCua(loi(409, 'LECH_PHIEN_BAN')), 'LECH_PHIEN_BAN');
  assert.equal(loaiLoiGhi(loi(409, 'LECH_PHIEN_BAN')), 'lech');
  assert.equal(loaiLoiGhi(loi(409, 'TRUNG')), 'khac', '409 vì trùng mã vai trò không phải lệch phiên bản');
  for (const s of [503, 502, 504, 408]) assert.equal(loaiLoiGhi(loi(s)), 'tam', String(s));
  assert.equal(loaiLoiGhi(loi(0)), 'tam');
  for (const s of [400, 401, 403, 404, 500]) assert.equal(loaiLoiGhi(loi(s)), 'khac', String(s));
});

test('K3: 503 và mất mạng là lỗi tạm (giữ phiên); 401 / 403 không phải', () => {
  assert.equal(laLoiTamThoi(loi(503)), true);
  assert.equal(laLoiTamThoi(loi(0)), true);
  assert.equal(laLoiTamThoi(loi(401)), false);
  assert.equal(laLoiTamThoi(loi(403)), false);
  assert.equal(laLoiTamThoi(new Error('lỗi lập trình, không có request')), false);
});

test('câu báo: 503 → "máy chủ bận, thử lại" (không phải câu của máy chủ); lỗi khác giữ câu của máy chủ', () => {
  const loiCua = (e) => e?.response?.data?.loi || 'Không kết nối được máy chủ';
  assert.equal(cauLoiGhi(loi(503, 'THU_LAI_SAU', 'Máy chủ dữ liệu bận'), loiCua), CAU_BAN);
  assert.match(CAU_BAN, /bận/); assert.match(CAU_BAN, /thử lại/);
  assert.equal(cauLoiGhi(loi(400, 'KHONG_HOP_LE', 'Nhập lý do đổi (từ 5 ký tự)'), loiCua), 'Nhập lý do đổi (từ 5 ký tự)');
  assert.equal(cauLoiGhi(loi(409, 'LECH_PHIEN_BAN'), loiCua), CAU_LECH);
  assert.match(CAU_LECH, /tải lại/);
});

test('K7b: đọc ma trận (version) XONG rồi mới đọc quyền riêng; ma trận lỗi thì không đọc quyền riêng', async () => {
  const nhat = [];
  const cho = (ms) => new Promise((r) => setTimeout(r, ms));
  const kq = await napTuanTu(
    async () => { nhat.push('mt:bat-dau'); await cho(20); nhat.push('mt:xong'); return { version: 7 }; },
    async () => { nhat.push('hs:bat-dau'); return { quyen_rieng: [{ quyen: 'a', pham_vi: 'cong_ty' }] }; });
  assert.deepEqual(nhat, ['mt:bat-dau', 'mt:xong', 'hs:bat-dau']);
  assert.equal(kq.mt.version, 7); assert.equal(kq.hs.quyen_rieng.length, 1);
  let docHoSo = false;
  await assert.rejects(napTuanTu(async () => { throw loi(503); }, async () => { docHoSo = true; return {}; }));
  assert.equal(docHoSo, false);
});

test('K3: mở app mà /auth/toi lỗi — 401 / 403 bỏ phiên; 503 / mất mạng / lỗi khác thử lại 3 lần rồi BÁO "thử lại" (giữ phiên, không đăng xuất)', () => {
  assert.equal(xuLyLoiTaiToi(loi(401), 0), 'bo_phien');
  assert.equal(xuLyLoiTaiToi(loi(403), 2), 'bo_phien');
  for (const e of [loi(503, 'THU_LAI_SAU'), loi(0), loi(502), loi(500)]) {
    assert.equal(xuLyLoiTaiToi(e, 0), 'thu_lai'); assert.equal(xuLyLoiTaiToi(e, 2), 'thu_lai');
    assert.equal(xuLyLoiTaiToi(e, 3), 'bao_loi');
  }
  assert.match(LOI_KIEM_QUYEN, /thử lại/);
});
