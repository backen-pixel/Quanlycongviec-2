-- 401: SỬA BA LỖI THẬT do bộ test SQL bắt (chạy 01/12, các test đỏ từ trước 291):
--   1. (049 DEF-4) Hai hàm SECURITY DEFINER còn để mặc định ai cũng gọi được:
--      · thay_hang_hoa(hst, công ty) (065, dùng trong RLS hàng hoá): bỏ quyền của anon / public, giữ authenticated.
--      · kpi_nhat_ky_moi() (100, hàm trigger): client không gọi trực tiếp.
--   2. (243) "Trùng hàm": 273 viết lại ds_tep_ban_ghi từ thân TRƯỚC 243 → mất giai_doan / giai_doan_thu của tệp gắn việc
--      (tab Tài liệu xem theo giai đoạn). Gộp thân: 243 + chia_se_xuong (273).
--   3. (262) Hệ sinh thái tạo SAU 263 / 274 không có loại phát sinh "Sự cố" (Lắp đặt) / "Sự cố xưởng" (Sản xuất): 263, 274 chỉ thêm
--      cho module đang có. Trigger sau khi thêm module ldvc / san_xuat thêm loại đó; bổ sung cho module đang thiếu.
--   Không đổi luật, không đổi ma trận quyền. Hoàn tác: 401_sua_loi_test_do_rollback.sql.
begin;

-- ── 1 ──
revoke execute on function public.thay_hang_hoa(uuid, uuid) from public, anon;
grant execute on function public.thay_hang_hoa(uuid, uuid) to authenticated;
revoke execute on function public.kpi_nhat_ky_moi() from public, anon, authenticated;

-- ── 2: thân 243 + chia_se_xuong (273) ──
CREATE OR REPLACE FUNCTION public.ds_tep_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare h public.module_buoc;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select mb.* into h from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id where b.id = p_ban_ghi;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc, 'viec_id', t.viec_id, 'viec', v.tieu_de,
      'giai_doan', gd.ten, 'giai_doan_thu', gd.thu,
      'chia_se_xuong', t.chia_se_xuong) order by t.tao_luc desc), '[]')   -- 273
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi left join public.ban_ghi_viec v on v.id = t.viec_id
    -- 243: việc không mã giai đoạn thuộc giai đoạn hiện tại (như khối Việc); cùng mã thì ưu tiên pipeline thẻ đang đi, sau đó pipeline khác
    left join lateral (select mb.ten, case when mb.pipeline_id = h.pipeline_id then mb.thu_tu else 1000 + mb.thu_tu end thu
                       from public.module_buoc mb where v.id is not null and mb.module_id = h.module_id and mb.ma_chuan = coalesce(v.ma_chuan, h.ma_chuan)
                       order by mb.pipeline_id = h.pipeline_id desc, mb.dang_hoat_dong desc, mb.thu_tu limit 1) gd on true
    where t.ban_ghi_id = p_ban_ghi);
end $function$;

-- ── 3: loại "Sự cố" cho module Lắp đặt / Sản xuất mới ──
create function public.module_them_loai_su_co() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare v_ten text := case new.ma when 'ldvc' then 'Sự cố' when 'san_xuat' then 'Sự cố xưởng' end;
begin
  if v_ten is not null then
    insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, thu_tu, dang_dung)
    select new.id, new.he_sinh_thai_id, v_ten, false,
           coalesce((select max(l.thu_tu) from public.module_phat_sinh_loai l where l.module_id = new.id), 0) + 1, true
    where not exists (select 1 from public.module_phat_sinh_loai l where l.module_id = new.id and lower(l.ten) = lower(v_ten));
  end if;
  return null;
end $function$;
revoke execute on function public.module_them_loai_su_co() from public, anon, authenticated;
create trigger them_loai_su_co after insert on public.module for each row execute function public.module_them_loai_su_co();

insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, thu_tu, dang_dung)
select m.id, m.he_sinh_thai_id, x.ten, false,
       coalesce((select max(l.thu_tu) from public.module_phat_sinh_loai l where l.module_id = m.id), 0) + 1, true
from public.module m cross join lateral (select case m.ma when 'ldvc' then 'Sự cố' when 'san_xuat' then 'Sự cố xưởng' end ten) x
where x.ten is not null and not exists (select 1 from public.module_phat_sinh_loai l where l.module_id = m.id and lower(l.ten) = lower(x.ten));

commit;
