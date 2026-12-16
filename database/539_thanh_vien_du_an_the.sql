-- 539: THÀNH VIÊN DỰ ÁN CHO HỘP PHÂN CÔNG PHÁT SINH ([pkmax-bit 05/12], yêu cầu trực tiếp của người dùng khi thử hộp "Thêm phân công phát sinh").
--   Trước: hộp chọn người liệt kê mọi nhân viên công ty; "Bộ phận" là mọi phòng ban, không theo khối phân công.
--   thanh_vien_du_an_the(thẻ): người phụ trách / tham gia các thẻ trong chuỗi dự án (deal gốc + thẻ nối 3 bước), CHỈ người đang làm ở
--   công ty của thẻ đang mở (đúng tập luu_viec_ban_ghi nhận làm người làm), kèm khối họ có mặt (crm / san_xuat / lap_dat) và bộ phận của họ
--   ở công ty đó — web lọc bộ phận theo khối phân công, lọc người theo bộ phận.
--   Không trả gì ngoài tên đồng nghiệp cùng công ty (đã thấy ở danh sách người), không tiền, không khách. Người gọi phải xem được thẻ.
--   Hàm đọc mới, không sửa hàm nào. Hoàn tác: 539_thanh_vien_du_an_the_rollback.sql.
begin;

create function public.thanh_vien_du_an_the(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ct uuid; v_deal uuid; v_nay date := current_date;
begin
  if not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select cong_ty_id into v_ct from public.ban_ghi where id = p_the;
  v_deal := coalesce(public.the_deal_goc(p_the), p_the);
  return (
    with the as (
      select x.id, case m.ma when 'crm' then 'crm' when 'san_xuat' then 'san_xuat' when 'ldvc' then 'lap_dat' end as khoi
      from public.ban_ghi x join public.module m on m.id = x.module_id
      where x.da_xoa_luc is null and x.id in (
        select v_deal union select p_the
        union select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = v_deal
        union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = v_deal
        union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
              join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = v_deal)
    ), nguoi as (
      select t.khoi, b.phu_trach_id as nv from the t join public.ban_ghi b on b.id = t.id where b.phu_trach_id is not null
      union select t.khoi, n.nhan_vien_id from the t join public.ban_ghi_nguoi n on n.ban_ghi_id = t.id
    )
    select coalesce(jsonb_agg(jsonb_build_object('id', nv.id, 'ho_ten', nv.ho_ten, 'khoi', k.khoi, 'phong_ban_id', tv.phong_ban_id,
             'phong_ban', pb.ten) order by nv.ho_ten), '[]')
    from (select nguoi.nv, array_agg(distinct nguoi.khoi) filter (where nguoi.khoi is not null) as khoi from nguoi group by nguoi.nv) k
    join public.nhan_vien nv on nv.id = k.nv
    cross join lateral (select t.phong_ban_id from public.thanh_vien t where t.nhan_vien_id = nv.id and t.cong_ty_id = v_ct
                          and t.tu_ngay <= v_nay and (t.den_ngay is null or t.den_ngay >= v_nay) order by t.tu_ngay desc limit 1) tv
    left join public.phong_ban pb on pb.id = tv.phong_ban_id
  );
end $$;
revoke execute on function public.thanh_vien_du_an_the(uuid) from public, anon;
grant execute on function public.thanh_vien_du_an_the(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('539_thanh_vien_du_an_the');
commit;
