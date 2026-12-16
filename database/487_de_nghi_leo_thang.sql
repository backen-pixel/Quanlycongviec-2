-- 487: ĐỀ NGHỊ ĐỔI HẠN CHỜ LÂU THÌ BÁO QUẢN LÝ + DANH SÁCH DEAL KHÔNG NGƯỜI GIỮ (bai-hoc.md 5.1 #10, ca 3; lỗ H4).
--   Ca 3: Sale nghỉ, đề nghị dời ngày lắp của xưởng treo ở người đã nghỉ, không ai biết deal "mồ côi".
--   · nhac_de_nghi_cho() (thợ chạy nền, service_role — hàm riêng, KHÔNG đụng nhac_han_crm): đề nghị đổi hạn (415) còn chờ quá 24 giờ →
--     báo quản lý (thanh_vien.quan_ly_id, như 410) của người duyệt = phụ trách thẻ đích. Lấy dòng thành viên gần nhất của người duyệt ở công ty
--     chủ thẻ (kể cả đã nghỉ — đúng ca 3), quản lý phải đang làm ở CÙNG công ty đó (không báo chéo công ty). Mỗi đề nghị báo một lần.
--     Không có quản lý → không báo (quản trị thấy ở "Deal không người giữ"). Tin không số tiền. Quản lý KHÔNG được thêm quyền duyệt.
--   · deal_khong_nguoi_giu(công ty): deal / khách đang chạy (pipeline Deal hoặc Khách, chưa huỷ, chưa tới cột cuối) không có phụ trách,
--     hoặc phụ trách đã nghỉ việc / không còn là thành viên công ty. Chỉ quản trị hệ sinh thái (đã thấy mọi thẻ) — không nới quyền.
--   Hoàn tác: 487_de_nghi_leo_thang_rollback.sql.
begin;

alter table public.de_nghi_doi_han add column leo_thang_luc timestamptz;

create function public.nhac_de_nghi_cho() returns int
language plpgsql security definer set search_path to '' as $function$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record;
begin
  for r in
    select x.id, x.he_sinh_thai_id, x.loai, x.han_cu, x.han_moi, b.id as the, public.nhan_ban_ghi(b) as ten, nv.ho_ten as nguoi_duyet, ql.id as ql
    from public.de_nghi_doi_han x join public.ban_ghi b on b.id = x.ban_ghi_id
    join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select tv.quan_ly_id as id from public.thanh_vien tv
      where tv.nhan_vien_id = b.phu_trach_id and tv.cong_ty_id = b.cong_ty_id and tv.quan_ly_id is not null and tv.quan_ly_id <> b.phu_trach_id
        and exists (select 1 from public.thanh_vien q where q.nhan_vien_id = tv.quan_ly_id and q.cong_ty_id = b.cong_ty_id
                    and q.tu_ngay <= v_hom and (q.den_ngay is null or q.den_ngay >= v_hom))
      order by tv.tu_ngay desc limit 1) ql
    where x.trang_thai = 'cho' and x.leo_thang_luc is null and x.tao_luc <= now() - interval '24 hours' and b.da_xoa_luc is null
    for update of x skip locked
  loop
    update public.de_nghi_doi_han set leo_thang_luc = now() where id = r.id;
    perform public.gui_thong_bao(r.he_sinh_thai_id, r.ql, left('Báo quản lý: đề nghị ' || case r.loai when 'ngay_lap' then 'dời ngày lắp ' else 'đổi hạn ' end
      || r.ten || ' (' || coalesce(to_char(r.han_cu, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(r.han_moi, 'DD/MM/YYYY') || ') chờ '
      || r.nguoi_duyet || ' duyệt quá 24 giờ. Nhắc người duyệt hoặc đổi phụ trách thẻ.', 500), r.the);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;

create function public.deal_khong_nguoi_giu(p_cong_ty uuid) returns table (id uuid, so int, tieu_de text, buoc text, nhom text,
  phu_trach text, ly_do text, de_nghi_cho int, cap_nhat_luc timestamptz)
language plpgsql stable security definer set search_path to '' as $function$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  perform public.kiem_quan_tri_hst((select he_sinh_thai_id from public.cong_ty where cong_ty.id = p_cong_ty));
  return query
  select b.id, b.so, b.tieu_de, g.ten, g.nhom, nv.ho_ten,
    case when b.phu_trach_id is null then 'chua_giao' when nv.trang_thai = 'nghi_viec' then 'nghi_viec' else 'roi_cong_ty' end,
    (select count(*)::int from public.de_nghi_doi_han r where r.ban_ghi_id = b.id and r.trang_thai = 'cho'), b.cap_nhat_luc
  from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
  join public.module_buoc g on g.id = b.buoc_id and g.nhom in ('deal', 'khach') and g.loai <> 'huy'
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null
    and g.thu_tu < (select max(x.thu_tu) from public.module_buoc x where x.pipeline_id = g.pipeline_id and x.dang_hoat_dong and x.loai <> 'huy')
    and (b.phu_trach_id is null or nv.trang_thai = 'nghi_viec' or not exists (select 1 from public.thanh_vien tv
      where tv.nhan_vien_id = b.phu_trach_id and tv.cong_ty_id = b.cong_ty_id and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)))
  order by b.cap_nhat_luc
  limit 500;
end $function$;

revoke execute on function public.nhac_de_nghi_cho() from public, anon, authenticated;
grant execute on function public.nhac_de_nghi_cho() to service_role;
revoke execute on function public.deal_khong_nguoi_giu(uuid) from public, anon;
grant execute on function public.deal_khong_nguoi_giu(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('487_de_nghi_leo_thang');

commit;
