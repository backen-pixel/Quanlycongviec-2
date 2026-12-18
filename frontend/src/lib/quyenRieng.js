/**
 * K7b: đọc TUẦN TỰ — ma trận quyền (kèm `version`) XONG rồi mới đọc hồ sơ nhân viên (quyen_rieng).
 * Nếu đọc song song hoặc đọc hồ sơ trước, quyền riêng có thể mới hơn version đang gửi → lưu đè lặng lẽ.
 * Đọc ma trận lỗi thì không đọc hồ sơ (ném lỗi lên cho người gọi báo).
 */
export async function napTuanTu(layMaTran, layHoSo) {
  const mt = await layMaTran();
  const hs = await layHoSo();
  return { mt, hs };
}
