-- 294: BÀN GIAO LẠI SAU KHI XOÁ THẺ NHẦM — cách sửa "bàn giao nhầm xưởng / nhầm đơn vị lắp" là xoá thẻ con (xoá mềm, 244) rồi bàn giao lại.
--   Trước 294 cả hai đường đều kẹt (chạy thử 01/12, docs/24):
--     · the_sx_cua_deal (130) vẫn trả thẻ Sản xuất ĐÃ XOÁ → tao_the_san_xuat báo "Deal này đã có thẻ Sản xuất", không bàn giao lại được;
--     · hanh_trinh_ban_ghi (279) vẫn liệt kê thẻ con đã xoá → hộp Kế hoạch SX & VC/LĐ hiện thẻ đã xoá, không có ô bàn giao;
--     · ban_ghi_lien_ket khoá (nguon_id, canh_id): liên kết cũ "tay:san_xuat" / "tay:ldvc" còn đó → bàn giao lại báo lỗi khoá trùng.
--   Sửa: hai hàm đọc bỏ qua thẻ đã xoá; trigger trước khi ghi liên kết "tay:…" gỡ liên kết cũ cùng (nguồn, cạnh) đang trỏ tới thẻ ĐÃ XOÁ
--   (thẻ đang sống thì giữ nguyên — vẫn báo khoá trùng như cũ). Không xoá thẻ, việc, tệp nào.
--   Giới hạn: khôi phục thẻ cũ SAU khi đã bàn giao lại thì thẻ cũ không còn nối với deal / thẻ SX (đứng riêng); khôi phục TRƯỚC thì vẫn nối như cũ.
--   Không sửa tao_the_san_xuat / tao_the_ldvc / ke_hoach_ldvc / xoa_the. Hoàn tác: 294_ban_giao_lai_sau_xoa_rollback.sql.
begin;

create or replace function public.the_sx_cua_deal(p_deal uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select d.id from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module m on m.id = d.module_id
  where lk.nguon_id = p_deal and m.ma = 'san_xuat' and d.da_xoa_luc is null order by lk.tao_luc limit 1
$$;

-- thân 279 + bỏ thẻ con đã xoá (và nhánh dưới nó) khỏi hành trình
CREATE OR REPLACE FUNCTION public.hanh_trinh_ban_ghi(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_goc uuid;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  -- 262: thẻ Sản xuất / Lắp đặt xem hành trình từ deal gốc (tóm tắt, không tiền) — như deal thấy xưởng
  v_goc := coalesce(public.the_deal_goc(p_id), p_id);
  return jsonb_build_object(
    'goc', public.tom_tat_the(v_goc),
    'the', (with recursive c(id, cha, sau, duong, tao_luc) as (
        select lk.dich_id, lk.nguon_id, 1, array[v_goc, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        join public.ban_ghi d on d.id = lk.dich_id and d.da_xoa_luc is null   -- 294
        where lk.nguon_id = v_goc and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, lk.nguon_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        join public.ban_ghi d on d.id = lk.dich_id and d.da_xoa_luc is null   -- 294
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')))
      select coalesce(jsonb_agg(public.tom_tat_the(x.id) || jsonb_build_object('cha_id', x.cha, 'sau', x.sau) order by x.sau, x.tao_luc), '[]')
      from (select distinct on (id) * from c order by id, sau) x),
    'tao_sx', v_ma = 'crm' and public.the_sx_cua_deal(p_id) is null and public.co_quyen_ban_ghi(p_id, 'ban_giao') and public.da_chot_de_ban_giao(p_id)
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy')
      and exists (select 1 from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
                  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong),
    -- 262: thẻ Sản xuất chưa bàn giao Lắp đặt, người hỏi sửa được → nút Bàn giao Lắp đặt
    'tao_ld', v_ma = 'san_xuat' and public.the_ldvc_cua(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy'));
end $function$;

-- bàn giao lại: liên kết "tay:…" cũ cùng (nguồn, cạnh) trỏ tới thẻ đã xoá → gỡ để ghi liên kết mới
create function public.lien_ket_bo_the_da_xoa() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.canh_id like 'tay:%' then
    delete from public.ban_ghi_lien_ket lk using public.ban_ghi d
    where lk.nguon_id = new.nguon_id and lk.canh_id = new.canh_id and d.id = lk.dich_id and d.da_xoa_luc is not null;
  end if;
  return new;
end $$;
revoke all on function public.lien_ket_bo_the_da_xoa() from public, anon, authenticated;
create trigger bo_the_da_xoa before insert on public.ban_ghi_lien_ket for each row execute function public.lien_ket_bo_the_da_xoa();

commit;
