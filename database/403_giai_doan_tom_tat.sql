-- 403: 5 GIAI ĐOẠN TÓM TẮT CHO MỖI MODULE (pkmax-bit 02/12: "mỗi module tóm tắt giai đoạn thành 5 pipeline, thêm cờ để xếp pipeline của
--   công ty / khu vực thuộc module vào pipeline của dự án để tóm tắt, có nút chi tiết cho từng giai đoạn qua module").
--   · module.ten_giai_doan_tt text[5]: tên 5 giai đoạn của module. Trống = tên mặc định theo loại module (ten_gd_tt).
--   · module_buoc.giai_doan_tt 1..5: cờ "cột này thuộc giai đoạn tóm tắt nào". Trống = tự đoán (gd_tt_pipeline):
--       CRM theo nhóm: lead bắt đầu → 1, lead khác → 2, deal → 3, deal thắng → 4, khách → 5;
--       module khác: bắt đầu → 1, thắng → 5, các cột giữa chia đều vào 2–4. Cột huỷ không thuộc giai đoạn nào.
--   · luu_giai_doan_tt(module, tên[5], [{buoc_id, gd}]): chỉ quản trị HST (như dat_co_buoc_erp 262).
--   · giai_doan_du_an(deal): mỗi thẻ của chuỗi (deal → Sản xuất → Lắp đặt) đang ở giai đoạn tóm tắt nào; các cột thật của từng giai đoạn
--     chỉ khi xem được thẻ. Quyền và chuỗi thẻ lấy nguyên từ chi_tiet_du_an (285) — KHÔNG thấy thêm thẻ hay dữ liệu nào.
--   Không đổi quyền ai. Không sửa 5 hàm chung. Hoàn tác: 403_giai_doan_tom_tat_rollback.sql.
begin;

alter table public.module add column ten_giai_doan_tt text[]
  constraint module_ten_giai_doan_tt_check check (ten_giai_doan_tt is null or (cardinality(ten_giai_doan_tt) = 5 and array_position(ten_giai_doan_tt, null) is null));
alter table public.module_buoc add column giai_doan_tt smallint
  constraint module_buoc_giai_doan_tt_check check (giai_doan_tt between 1 and 5);

-- tên 5 giai đoạn: đã đặt hoặc mặc định theo loại module (RLS của module áp cho người gọi)
create function public.ten_gd_tt(p_module uuid) returns text[]
language sql stable set search_path to '' as $function$
  select coalesce(m.ten_giai_doan_tt, case m.ma
    when 'crm' then array['Tiếp nhận', 'Tư vấn', 'Thiết kế – báo giá', 'Chốt – cọc', 'Khách']
    when 'san_xuat' then array['Tiếp nhận', 'Chuẩn bị', 'Gia công', 'Kiểm tra – đóng gói', 'Xong']
    when 'ldvc' then array['Tiếp nhận', 'Lên lịch', 'Vận chuyển', 'Lắp', 'Nghiệm thu']
    else array['Bắt đầu', 'Chuẩn bị', 'Đang làm', 'Hoàn thiện', 'Xong'] end)
  from public.module m where m.id = p_module
$function$;

-- giai đoạn hiệu lực của mọi cột một pipeline: cờ đã đặt, không thì tự đoán; co = cờ đã đặt (cho trang cài đặt).
-- shortcut: cột ngừng dùng vẫn tính vào phần chia đều, chỉ lệch khi pipeline có cột ngừng ở giữa — khi đó quản trị đặt cờ.
create function public.gd_tt_pipeline(p_pipeline uuid) returns table (buoc_id uuid, gd smallint, co smallint)
language sql stable set search_path to '' as $function$
  with b as (
    select g.id, g.loai, g.nhom, g.giai_doan_tt, m.ma,
           row_number() over (partition by g.loai = 'thuong' order by g.thu_tu, g.id) as rn,
           count(*) filter (where g.loai = 'thuong') over () as n_giua
    from public.module_buoc g join public.module m on m.id = g.module_id where g.pipeline_id = p_pipeline)
  select b.id, (case when b.loai = 'huy' then null else coalesce(b.giai_doan_tt, case
      when b.ma = 'crm' then case when b.nhom = 'khach' then 5 when b.nhom = 'deal' then case when b.loai = 'thang' then 4 else 3 end
                                  when b.loai = 'bat_dau' then 1 else 2 end
      when b.loai = 'bat_dau' then 1
      when b.loai = 'thang' then 5
      else 2 + least(2, (b.rn - 1) * 3 / greatest(b.n_giua, 1)) end) end)::smallint, b.giai_doan_tt
  from b
$function$;
revoke execute on function public.ten_gd_tt(uuid) from public, anon;
revoke execute on function public.gd_tt_pipeline(uuid) from public, anon;
grant execute on function public.ten_gd_tt(uuid), public.gd_tt_pipeline(uuid) to authenticated;

create function public.luu_giai_doan_tt(p_module uuid, p_ten text[], p_ds jsonb) returns void
language plpgsql security definer set search_path to '' as $function$
declare m public.module; v_b jsonb; v_ten text[]; v_gd int; g public.module_buoc;
begin
  select * into m from public.module where id = p_module;
  if not found then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(m.he_sinh_thai_id);
  if p_ten is not null then
    v_ten := array(select trim(coalesce(x, '')) from unnest(p_ten) x);
    if cardinality(v_ten) <> 5 then raise exception 'Cần đủ 5 tên giai đoạn'; end if;
    if exists (select 1 from unnest(v_ten) x where length(x) = 0 or length(x) > 60) then raise exception 'Tên giai đoạn 1–60 ký tự'; end if;
    update public.module set ten_giai_doan_tt = v_ten where id = p_module;
  end if;
  if p_ds is null then return; end if;
  if jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 200 then raise exception 'Danh sách không hợp lệ'; end if;
  for v_b in select * from jsonb_array_elements(p_ds) loop
    select * into g from public.module_buoc where id = (v_b ->> 'buoc_id')::uuid and module_id = p_module;
    if not found then raise exception 'Cột không thuộc module này'; end if;
    v_gd := nullif(v_b ->> 'gd', '')::int;
    if v_gd is not null and v_gd not between 1 and 5 then raise exception 'Giai đoạn 1–5'; end if;
    if v_gd is not null and g.loai = 'huy' then raise exception 'Cột huỷ không thuộc giai đoạn nào'; end if;
    update public.module_buoc set giai_doan_tt = v_gd where id = g.id;
  end loop;
end $function$;
revoke execute on function public.luu_giai_doan_tt(uuid, text[], jsonb) from public, anon;
grant execute on function public.luu_giai_doan_tt(uuid, text[], jsonb) to authenticated;

-- dải giai đoạn của một dự án: [{id, module_ma, ten[5], gd, cot[] | null}] theo thứ tự deal → các thẻ của chuỗi (trừ thẻ lịch hẹn).
-- Gọi chi_tiet_du_an để dùng đúng quyền + chuỗi của trang dự án (lỗi quyền giữ nguyên câu của nó).
create function public.giai_doan_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v jsonb := public.chi_tiet_du_an(p_deal);
begin
  return (
    select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'module_ma', x.e ->> 'module_ma', 'ten', public.ten_gd_tt(b.module_id),
        'gd', (select g.gd from public.gd_tt_pipeline(cur.pipeline_id) g where g.buoc_id = b.buoc_id),
        'ket_thuc', b.ket_thuc_luc is not null,
        'cot', case when coalesce((x.e ->> 'mo_duoc')::boolean, false) then
          (select coalesce(jsonb_agg(jsonb_build_object('ten', c.ten, 'loai', c.loai, 'gd', g.gd, 'dang', c.id = b.buoc_id) order by c.thu_tu), '[]')
           from public.module_buoc c join public.gd_tt_pipeline(cur.pipeline_id) g on g.buoc_id = c.id
           where c.pipeline_id = cur.pipeline_id and (c.dang_hoat_dong or c.id = b.buoc_id)) end) order by x.tt), '[]')
    from jsonb_array_elements(jsonb_build_array(v -> 'deal') || (v -> 'the')) with ordinality x(e, tt)
    join public.ban_ghi b on b.id = (x.e ->> 'id')::uuid
    left join public.module_buoc cur on cur.id = b.buoc_id
    where x.e ->> 'module_ma' <> 'su_kien');   -- lịch hẹn đi theo deal, không phải một chặng
end $function$;
revoke execute on function public.giai_doan_du_an(uuid) from public, anon;
grant execute on function public.giai_doan_du_an(uuid) to authenticated;

commit;
