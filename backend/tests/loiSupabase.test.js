const test = require('node:test');
const assert = require('node:assert');
const { doiLoi, LOI_CHUNG } = require('../src/helpers/loiSupabase');

test('42501 từ hàm của mình giữ câu tiếng Việt', () => {
  assert.deepStrictEqual(doiLoi({ code: '42501', message: 'Không có quyền thêm nhân viên ở công ty này' }),
    { status: 403, loi: 'Không có quyền thêm nhân viên ở công ty này', ma: 'KHONG_QUYEN' });
});

test('42501 của Postgres (tiếng Anh, lộ tên bảng) đổi sang câu chung', () => {
  assert.deepStrictEqual(doiLoi({ code: '42501', message: 'permission denied for table nhan_vien_rieng_tu' }),
    { status: 403, loi: 'Bạn không có quyền làm việc này', ma: 'KHONG_QUYEN' });
});

test('trùng → 409, khoá ngoại sai → 400, không rõ → 500 không lộ chi tiết', () => {
  assert.strictEqual(doiLoi({ code: '23505' }).status, 409);
  assert.strictEqual(doiLoi({ code: '23503' }).status, 400);
  assert.deepStrictEqual(doiLoi({ code: 'XX000', message: 'chi tiết nội bộ' }), { status: 500, loi: LOI_CHUNG, ma: 'LOI_MAY_CHU' });
});

test('57014 (quá thời gian truy vấn) → 503, câu bảo thử lại', () => {
  const r = doiLoi({ code: '57014', message: 'canceling statement due to statement timeout' });
  assert.strictEqual(r.status, 503);
  assert.match(r.loi, /Thử lại/);
});

test('P0001 (raise trong hàm SQL) giữ câu tiếng Việt, mã 400', () => {
  assert.deepStrictEqual(doiLoi({ code: 'P0001', message: 'Vai trò mặc định không xoá được' }),
    { status: 400, loi: 'Vai trò mặc định không xoá được', ma: 'KHONG_HOP_LE' });
});

test('rongThanhNull đổi chuỗi rỗng thành null, giữ giá trị khác', () => {
  const { rongThanhNull } = require('../src/helpers/loiSupabase');
  assert.deepStrictEqual(rongThanhNull({ a: '', b: 'x', c: 0 }), { a: null, b: 'x', c: 0 });
});

test('MatKhauManh: đủ hoa / thường / số / ký hiệu, 10–72 ký tự', () => {
  const { MatKhauManh } = require('../src/helpers/matKhau');
  assert.ok(MatKhauManh.safeParse('Abcdefgh1!').success);
  for (const sai of ['abcdefgh1!', 'ABCDEFGH1!', 'Abcdefghi!', 'Abcdefgh12', 'Ab1!', `Aa1!${'x'.repeat(70)}`]) {
    assert.ok(!MatKhauManh.safeParse(sai).success, `phải từ chối: ${sai.slice(0, 12)}`);
  }
  const { matKhauTam } = require('../src/helpers/matKhau');
  for (let i = 0; i < 50; i++) assert.ok(MatKhauManh.safeParse(matKhauTam()).success, 'mật khẩu tạm luôn đạt luật');
});

test('tường lửa Cloudflare chặn chuỗi giống tấn công (HTML 403, không mã) → 400 câu rõ, không phải 500', () => {
  const r = doiLoi({ message: '<!DOCTYPE html>\n<html><head><title>Attention Required! | Cloudflare</title></head></html>' });
  assert.strictEqual(r.status, 400);
  assert.strictEqual(r.ma, 'KHONG_HOP_LE');
  assert.match(r.loi, /bị chặn/);
  assert.strictEqual(doiLoi({ message: '<html>Bad gateway</html>' }).status, 500, 'HTML khác vẫn là lỗi máy chủ');
});
