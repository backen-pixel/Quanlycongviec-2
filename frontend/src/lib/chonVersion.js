// Chọn version nào gửi lên cho từng loại lệnh ghi (K13 lát 1). Tách khỏi màn để test được: đây là chỗ dễ nhầm nhất.
//   tính / chốt / mở chốt kỳ lương → version của KỲ; sửa phiếu → version của PHIẾU; ma trận, vai, quyền riêng → version ma trận HST.
// Không có thì trả null (backend báo lỗi rõ), KHÔNG mượn version của thứ khác.

/** Version của kỳ lương (`ky` của GET /bang-luong); kỳ chưa có → null. */
export const versionKy = (ky) => ky?.version ?? null;

/** Version của PHIẾU trong danh sách đang hiển thị (không phải version kỳ). */
export const versionCuaPhieu = (dsPhieu, id) => (dsPhieu || []).find((p) => p.id === id)?.version ?? null;

/** Version ma trận quyền của HST (`d` của GET /phan-quyen). */
export const versionMaTran = (d) => d?.version ?? null;
