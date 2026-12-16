-- 598: Trục chính dự án (docs/36 A1) — cột của bảng Deal (CRM) gắn với một chặng TRƯỚC bàn giao xưởng.
--   · module_buoc.chang_truc: 'coc' | 'thiet_ke' | 'dam_phan' | 'hop_dong' | 'chot_ban_ve'. Trống = cột chưa vào trục chính.
--   · luu_chang_truc(module, [{buoc_id, chang}]): chỉ quản trị HST (như luu_giai_doan_tt 403); chỉ module CRM; không gắn cột huỷ.
--   · dem_chang_truc(công ty) → {chặng: {so, tre}}: deal CRM còn mở, mình xem được, đang ở cột có cờ và CHƯA vào ds_du_an
--     (chưa có thẻ liên kết, chưa chốt để bàn giao) — nên không đếm trùng với dải 7 chặng. Không trả tiền.
--   ds_du_an (287) và du_an_can_xu_ly KHÔNG đổi: danh sách dự án vẫn là deal đã chốt; các chặng trước đó chỉ có số trên dải.
--   shortcut: "Sao chép pipeline" chưa chép cờ này sang pipeline mới — đặt lại ở Cài đặt CRM › 5 giai đoạn; nâng cấp khi có công ty dùng nhiều pipeline.
alter table public.module_buoc add column chang_truc text
  constraint module_buoc_chang_truc_check check (chang_truc in ('coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve'));

create function public.luu_chang_truc(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path to '' as $function$
declare m public.module; v_b jsonb; v_c text; g public.module_buoc;
begin
  select * into m from public.module where id = p_module;
  if not found then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(m.he_sinh_thai_id);
  if m.ma <> 'crm' then raise exception 'Chặng trục chính chỉ đặt cho cột của CRM'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 200 then raise exception 'Danh sách không hợp lệ'; end if;
  for v_b in select * from jsonb_array_elements(p_ds) loop
    select * into g from public.module_buoc where id = (v_b ->> 'buoc_id')::uuid and module_id = p_module;
    if not found then raise exception 'Cột không thuộc module này'; end if;
    v_c := nullif(v_b ->> 'chang', '');
    if v_c is not null and v_c not in ('coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve') then raise exception 'Không có chặng "%"', v_c; end if;
    if v_c is not null and g.loai = 'huy' then raise exception 'Cột huỷ không thuộc chặng nào'; end if;
    update public.module_buoc set chang_truc = v_c where id = g.id;
  end loop;
end $function$;
revoke execute on function public.luu_chang_truc(uuid, jsonb) from public, anon;
grant execute on function public.luu_chang_truc(uuid, jsonb) to authenticated;

create function public.dem_chang_truc(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_object_agg(x.c, jsonb_build_object('so', x.so, 'tre', x.tre)), '{}') from (
    select g.chang_truc as c, count(*) as so,
           count(*) filter (where b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date) as tre
    from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
    join public.module_buoc g on g.id = b.buoc_id and g.chang_truc is not null
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and b.ket_thuc_luc is null
      and not exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id) and not public.da_chot_de_ban_giao(b.id)
      and public.co_quyen_ban_ghi(b.id, 'xem')
    group by g.chang_truc) x);
end $function$;
revoke execute on function public.dem_chang_truc(uuid) from public, anon;
grant execute on function public.dem_chang_truc(uuid) to authenticated;
