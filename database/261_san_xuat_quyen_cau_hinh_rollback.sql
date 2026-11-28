-- Hoàn tác 261: bỏ hai vai trò xưởng (chỉ khi chưa ai giữ vai trò đó), tắt khối đã bật, bỏ trường Phân loại.
begin;

do $$ begin
  if exists (select 1 from public.thanh_vien where vai_tro in ('quan_doc_xuong', 'tho_xuong')) then
    raise exception 'Còn người giữ vai trò Quản đốc xưởng / Thợ xưởng — đổi vai trò trước khi hoàn tác';
  end if;
end $$;
delete from public.vai_tro_quyen where vai_tro in ('quan_doc_xuong', 'tho_xuong');
delete from public.vai_tro where ma in ('quan_doc_xuong', 'tho_xuong');
delete from public.vai_tro_quyen_mau where vai_tro in ('quan_doc_xuong', 'tho_xuong');
delete from public.vai_tro_mau where ma in ('quan_doc_xuong', 'tho_xuong');

update public.module set chuc_nang = chuc_nang - 'tep' - 'viec' - 'phat_sinh' - 'hanh_trinh' where ma = 'san_xuat';
update public.module_mau set chuc_nang = chuc_nang - 'tep' - 'viec' - 'phat_sinh' - 'hanh_trinh' where ma = 'san_xuat';

update public.module_mau set truong = (select coalesce(jsonb_agg(x), '[]') from jsonb_array_elements(truong) x where x ->> 'ten' <> 'Phân loại')
where ma = 'san_xuat';
delete from public.module_truong t using public.module m where m.id = t.module_id and m.ma = 'san_xuat' and t.ten = 'Phân loại';

CREATE OR REPLACE FUNCTION public.chep_module_mau(p_hst uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang, cho_tra_ve, doanh_thu)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu, b.nhom, b.chuyen_sang,
      coalesce(b.nhom in ('deal', 'khach'), false),
      case when b.nhom = 'deal' and b.loai = 'thuong' then 'du_kien' when b.nhom in ('deal', 'khach') and b.loai = 'thang' then 'da_ky' end
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
  insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, thu_tu)
    select m.id, p_hst, f.x ->> 'ten', f.x ->> 'kieu', coalesce(f.x -> 'lua_chon', '[]'), f.i::int
    from public.module_mau mm join public.module m on m.he_sinh_thai_id = p_hst and m.ma = mm.ma
    cross join lateral jsonb_array_elements(mm.truong) with ordinality f(x, i)
    where not exists (select 1 from public.module_truong t where t.module_id = m.id);
$function$;

commit;
