-- 230: TẠO SỰ KIỆN / LỊCH HẸN TỪ THẺ (docs/17 "Đầu thẻ — Tạo sự kiện / lịch hẹn gắn thẻ", gói E)
--   tao_su_kien_tu_the(thẻ nguồn, dữ liệu) — theo mẫu tao_viec_giao_cheo (170, thân đang chạy trên DB dev 25/11/2026):
--     tạo thẻ ở module su_kien của CÙNG công ty + ban_ghi_lien_ket (nguồn → sự kiện, tóm tắt) + thông báo cho người phụ trách.
--     Quyền: xem được thẻ nguồn + quyền su_kien.tao ở vị trí người phụ trách (tao_ban_ghi kiểm; nhân viên mặc định chỉ tạo cho mình).
--     Ngày diễn ra (han_chot) bắt buộc — sự kiện không ngày thì không lên lịch được.
--   ds_su_kien_the(thẻ nguồn) — phần TRƯỜNG (loại, giờ, địa điểm…) của các sự kiện đã tạo từ thẻ, để khối trên chi tiết thẻ hiện
--     "loại" cạnh ngày / trạng thái mà chi_tiet_ban_ghi.lien_ket không có. Dòng nào hiện thì theo luật của lien_ket (xem được thẻ nguồn,
--     liên kết cho xem tóm tắt hoặc mở được sự kiện); TRƯỜNG thì chỉ trả khi mở được sự kiện hoặc sự kiện do tao_su_kien_tu_the tạo
--     (cùng công ty với thẻ nguồn) — sự kiện do luồng liên module bàn giao sang công ty khác chỉ có tóm tắt như lien_ket.
--     Không trả trường kiểu tiền.
--   Không sửa tao_viec_giao_cheo, chi_tiet_ban_ghi.
--   Hoàn tác: 230_su_kien_tu_the_rollback.sql.
begin;

create function public.tao_su_kien_tu_the(p_nguon uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_m uuid; v_id uuid; s public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_nguon;
  if not found or not public.co_quyen_ban_ghi(p_nguon, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) = 'su_kien' then raise exception 'Thẻ này đã là sự kiện'; end if;
  select m.id into v_m from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'su_kien' and m.dang_hoat_dong;
  if v_m is null then raise exception 'Công ty chưa dùng module Sự kiện'; end if;
  if (p_du_lieu ->> 'han_chot') is null then raise exception 'Chọn ngày diễn ra sự kiện'; end if;
  -- chỉ nhận các cột của thẻ mới; tao_ban_ghi kiểm quyền tạo ở vị trí người phụ trách, trường, hạn
  v_id := public.tao_ban_ghi(b.cong_ty_id, v_m, p_du_lieu - array['gia_tri', 'buoc_id', 'he_sinh_thai_id', 'cong_ty_id', 'module_id']);
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
  values (p_nguon, v_id, 'tay:su_kien:' || v_id, null, 'tom_tat');
  select * into s from public.ban_ghi where id = v_id;
  if s.phu_trach_id is distinct from public.toi() and s.phu_trach_id is not null then
    perform public.gui_thong_bao(b.he_sinh_thai_id, s.phu_trach_id,
      'Bạn có lịch hẹn ' || to_char(s.han_chot, 'DD/MM/YYYY') || ': ' || public.nhan_ban_ghi(s) || ' — từ ' || public.nhan_ban_ghi(b), v_id);
  end if;
  return v_id;
end $$;
revoke execute on function public.tao_su_kien_tu_the(uuid, jsonb) from public, anon;
grant execute on function public.tao_su_kien_tu_the(uuid, jsonb) to authenticated;

create function public.ds_su_kien_the(p_nguon uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_nguon, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object('id', d.id,
        'truong', (select coalesce(jsonb_agg(jsonb_build_object('ten', f.ten, 'kieu', f.kieu, 'gia_tri', d.truong -> f.id::text) order by f.thu_tu, f.ten), '[]')
                   from public.module_truong f
                   where f.module_id = d.module_id and f.kieu <> 'tien' and (d.truong ->> f.id::text) is not null
                     and (starts_with(lk.canh_id, 'tay:su_kien:') or public.co_quyen_ban_ghi(d.id, 'xem'))))), '[]')
    from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id
    join public.module m on m.id = d.module_id and m.ma = 'su_kien'
    where lk.nguon_id = p_nguon and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(d.id, 'xem')));
end $$;
revoke execute on function public.ds_su_kien_the(uuid) from public, anon;
grant execute on function public.ds_su_kien_the(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('230_su_kien_tu_the');
commit;
