// Chạy: node --test frontend/src/lib/duong.test.js — link tiếng Việt cũ tự chuyển sang đường tiếng Anh
import test from 'node:test';
import assert from 'node:assert/strict';
import { doiDuongCu } from './duong.js';

test('trang Dự án, Thùng rác, Thu mua – Kho: đường cũ → mới, giữ phần sau', () => {
  assert.equal(doiDuongCu('/du-an'), '/projects');
  assert.equal(doiDuongCu('/du-an/abc-123'), '/projects/abc-123');
  assert.equal(doiDuongCu('/du-an/phat-sinh'), '/projects/changes');
  assert.equal(doiDuongCu('/du-an/viec', '?vai=toi_giao'), '/projects/tasks?role=toi_giao');
  assert.equal(doiDuongCu('/du-an/han'), '/projects/deadlines');
  assert.equal(doiDuongCu('/du-an', '?cua_toi=1'), '/projects?mine=1');
  assert.equal(doiDuongCu('/thung-rac'), '/trash');
  assert.equal(doiDuongCu('/mua-hang'), '/purchasing');
  assert.equal(doiDuongCu('/kho'), '/inventory');
  assert.equal(doiDuongCu('/khong-co'), null);
});

test('trang con của phân hệ: đổi đoạn sau mã phân hệ, mã giữ nguyên; tham số cũ đổi tên', () => {
  assert.equal(doiDuongCu('/modules/crm/phat-sinh'), '/modules/crm/changes');
  assert.equal(doiDuongCu('/modules/san_xuat/giao-viec', '?cua_toi=1'), '/modules/san_xuat/tasks?mine=1');
  assert.equal(doiDuongCu('/modules/crm/lich-hen'), '/modules/crm/events');
  assert.equal(doiDuongCu('/modules/crm/khong-nguoi-giu'), '/modules/crm/unassigned');
  assert.equal(doiDuongCu('/modules/ldvc/lich-lap'), '/modules/ldvc/schedule');
  assert.equal(doiDuongCu('/modules/ldvc/dieu-phoi'), '/modules/ldvc/dispatch');
  assert.equal(doiDuongCu('/modules/san_xuat/ke-hoach'), '/modules/san_xuat/plan');
  assert.equal(doiDuongCu('/modules/ke_hoach/tuan'), '/modules/ke_hoach/week');
  assert.equal(doiDuongCu('/modules/crm/khong-co'), null);
});
