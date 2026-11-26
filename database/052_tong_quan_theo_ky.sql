-- 052: TỔNG QUAN MODULE THEO KỲ (nối tiếp 047, 051) — cho trang Tổng quan CRM (/modules/crm/dashboard)
--   tong_quan_module(p_cong_ty, p_module, p_tu, p_den): kỳ [p_tu, p_den] (ngày Việt Nam, gồm cả hai đầu). Trả thêm:
--     'ky'         : số của kỳ — mới (tạo trong kỳ), chốt, thua, chot_gia_tri, ti_le_chot (thắng / kết thúc trong kỳ)
--     'ky_truoc'   : cùng số đó của kỳ liền trước (kỳ tròn tháng → lùi đúng số tháng; kỳ khác → lùi đúng số ngày), kèm tu / den
--     'theo_khu_vuc': đang mở / chốt trong kỳ / giá trị theo ban_ghi.khu_vuc_id, dòng "Chưa gán khu vực" cho thẻ không có khu vực
--     'so_khu_vuc' : số khu vực đang hoạt động của công ty — giao diện chỉ hiện khối khu vực khi ≥ 2
--     'hoat_dong_gan_day': 10 dòng mới nhất — tạo thẻ, đổi giai đoạn (nhat_ky bảng ban_ghi), bình luận — chỉ thẻ người xem thấy, không có tiền
--   Phễu: giai đoạn kết thúc đếm thẻ kết thúc TRONG KỲ (thay vì tháng này) — kỳ mặc định là tháng này nên hàm 2 tham số ra số như cũ.
--   Hàm 2 tham số giữ lại, gọi sang bản 4 tham số với kỳ = tháng này (kiểu xem Tổng quan trong trang module vẫn chạy).
--   Quyền / tiền / nhật ký XEM giữ nguyên luật 047. Hoàn tác: 052_tong_quan_theo_ky_rollback.sql.
begin;

create function public.tong_quan_module(p_cong_ty uuid, p_module uuid, p_tu date, p_den date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_ma text; kq jsonb; v_tien boolean;
        v_nay timestamptz := date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
        v_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
        v_homnay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
        -- kỳ liền trước: tròn tháng (1/x → cuối tháng y) thì lùi đúng số tháng, còn lại lùi đúng số ngày
        v_tron_thang boolean := p_tu = date_trunc('month', p_tu)::date and p_den = (date_trunc('month', p_den) + interval '1 month - 1 day')::date;
        v_tu_truoc date; v_den_truoc date;
        v_tu timestamptz; v_den timestamptz; v_tu2 timestamptz; v_den2 timestamptz;
begin
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 730 then raise exception 'Kỳ không hợp lệ (tối đa 2 năm)' using errcode = '22023'; end if;
  -- module phải thuộc HST của công ty (không đọc cấu hình giai đoạn của HST khác)
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;

  if v_tron_thang then
    v_tu_truoc := (p_tu - ((date_part('year', p_den) - date_part('year', p_tu)) * 12 + date_part('month', p_den) - date_part('month', p_tu) + 1)::int * interval '1 month')::date;
    v_den_truoc := p_tu - 1;
  else
    v_tu_truoc := p_tu - (p_den - p_tu + 1); v_den_truoc := p_tu - 1;
  end if;
  v_tu := p_tu::timestamp at time zone 'Asia/Ho_Chi_Minh';   v_den := (p_den + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh';
  v_tu2 := v_tu_truoc::timestamp at time zone 'Asia/Ho_Chi_Minh'; v_den2 := v_tu;

  with tq_the as materialized (
    select x.*, case when x.duoc_tien then nc.gia_tri end gia_tri
    from (
      select b.id, b.so, b.tieu_de, b.buoc_id, mb.loai, b.phu_trach_id, b.khu_vuc_id, b.han_chot, b.tao_luc, b.ket_thuc_luc, d.nguon,
             (select coalesce(jsonb_agg(distinct k.ten), '[]') from public.kh_hoi_thoai h
                join public.ket_noi_kenh k on k.id = h.ket_noi_id where h.ban_ghi_id = b.id) trang,
             public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
      from public.ban_ghi b
      join public.module_buoc mb on mb.id = b.buoc_id
      left join public.doi_tac d on d.id = b.doi_tac_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module
        -- chỉ thẻ có thể vào một chỉ số (đang mở / kết thúc hoặc tạo từ mốc sớm nhất: tháng này, 90 ngày, đầu kỳ trước) — bỏ lịch sử cũ trước khi kiểm phạm vi
        and (b.ket_thuc_luc is null or b.ket_thuc_luc >= least(v_thang, v_nay - interval '89 days', v_tu2) or b.tao_luc >= least(v_nay - interval '29 days', v_tu2))
        and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id),
  -- cùng một cách tính cho kỳ này và kỳ trước
  ky as (select k.ten, k.tu, k.den,
                (select count(*) from tq_the where tao_luc >= k.tu and tao_luc < k.den) moi,
                (select count(*) from tq_the where loai = 'thang' and ket_thuc_luc >= k.tu and ket_thuc_luc < k.den) chot,
                (select sum(gia_tri) from tq_the where loai = 'thang' and ket_thuc_luc >= k.tu and ket_thuc_luc < k.den) chot_gia_tri,
                (select count(*) from tq_the where loai = 'huy' and ket_thuc_luc >= k.tu and ket_thuc_luc < k.den) thua
         from (values ('ky', v_tu, v_den), ('ky_truoc', v_tu2, v_den2)) k(ten, tu, den))
  select jsonb_build_object(
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from tq_the),
    -- thấy tiền chỉ một phần thẻ (vd quản lý: thấy thẻ cấp dưới, tiền chỉ của mình) → giao diện ghi "một phần"
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from tq_the),
    'mo', (select count(*) from tq_the where ket_thuc_luc is null),
    'mo_gia_tri', (select sum(gia_tri) from tq_the where ket_thuc_luc is null),
    'moi_7_ngay', (select count(*) from tq_the where tao_luc >= v_nay - interval '6 days'),
    'chot_thang_nay', (select count(*) from tq_the where loai = 'thang' and ket_thuc_luc >= v_thang),
    'chot_thang_nay_gia_tri', (select sum(gia_tri) from tq_the where loai = 'thang' and ket_thuc_luc >= v_thang),
    'thua_thang_nay', (select count(*) from tq_the where loai = 'huy' and ket_thuc_luc >= v_thang),
    -- tỉ lệ chốt 90 ngày: thắng / (thắng + thua) trong các thẻ kết thúc 90 ngày qua
    'ti_le_chot_90', (select round(100.0 * count(*) filter (where loai = 'thang') / nullif(count(*), 0)) from tq_the
                      where loai in ('thang', 'huy') and ket_thuc_luc >= v_nay - interval '89 days'),
    'qua_han', (select count(*) from tq_the where ket_thuc_luc is null and han_chot < v_homnay),
    'hom_nay', (select count(*) from tq_the where ket_thuc_luc is null and han_chot = v_homnay),
    'ky', (select jsonb_build_object('tu', p_tu, 'den', p_den, 'moi', moi, 'chot', chot, 'chot_gia_tri', chot_gia_tri, 'thua', thua,
                                     'ti_le_chot', round(100.0 * chot / nullif(chot + thua, 0))) from ky where ten = 'ky'),
    'ky_truoc', (select jsonb_build_object('tu', v_tu_truoc, 'den', v_den_truoc, 'moi', moi, 'chot', chot, 'chot_gia_tri', chot_gia_tri, 'thua', thua,
                                           'ti_le_chot', round(100.0 * chot / nullif(chot + thua, 0))) from ky where ten = 'ky_truoc'),
    'theo_buoc', (select coalesce(jsonb_agg(jsonb_build_object('id', mb.id, 'ten', mb.ten, 'loai', mb.loai, 'so', s.so, 'gia_tri', s.gia_tri)
                                            order by mb.thu_tu), '[]')
                  from public.module_buoc mb
                  -- giai đoạn đang chạy: thẻ đang mở; giai đoạn kết thúc: thẻ kết thúc trong kỳ
                  cross join lateral (select count(t.id) so, sum(t.gia_tri) gia_tri from tq_the t where t.buoc_id = mb.id
                    and case when mb.loai in ('thang', 'huy') then t.ket_thuc_luc >= v_tu and t.ket_thuc_luc < v_den else t.ket_thuc_luc is null end) s
                  where mb.module_id = p_module and mb.dang_hoat_dong),
    'theo_nguon', (select coalesce(jsonb_agg(jsonb_build_object('nguon', nguon, 'so', so) order by so desc), '[]') from (
                     select coalesce(nullif(nguon, ''), 'khac') nguon, count(*) so from tq_the where tao_luc >= v_nay - interval '29 days' group by 1) s),
    -- lead theo Trang / OA 30 ngày: thẻ nhắn vào nhiều Trang thì tính cho từng Trang
    'theo_trang', (select coalesce(jsonb_agg(jsonb_build_object('trang', trang, 'so', so) order by so desc), '[]') from (
                     select t.trang, count(*) so from tq_the x, lateral jsonb_array_elements_text(x.trang) t(trang)
                     where x.tao_luc >= v_nay - interval '29 days' group by 1) s),
    'theo_nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', s.phu_trach_id, 'ho_ten', coalesce(nv.ho_ten, 'Chưa giao'),
                                                               'mo', s.mo, 'qua_han', s.qua_han, 'gia_tri', s.gia_tri) order by s.mo desc), '[]')
                   from (select phu_trach_id, count(*) mo, count(*) filter (where han_chot < v_homnay) qua_han, sum(gia_tri) gia_tri
                         from tq_the where ket_thuc_luc is null group by phu_trach_id) s
                   left join public.nhan_vien nv on nv.id = s.phu_trach_id),
    'so_khu_vuc', (select count(*) from public.khu_vuc where cong_ty_id = p_cong_ty and dang_hoat_dong),
    'theo_khu_vuc', (select coalesce(jsonb_agg(jsonb_build_object('id', s.khu_vuc_id, 'ten', coalesce(kv.ten, 'Chưa gán khu vực'),
                                                                 'mo', s.mo, 'chot', s.chot, 'gia_tri', s.gia_tri) order by s.mo desc, s.chot desc), '[]')
                     from (select khu_vuc_id, count(*) filter (where ket_thuc_luc is null) mo,
                                  count(*) filter (where loai = 'thang' and ket_thuc_luc >= v_tu and ket_thuc_luc < v_den) chot,
                                  sum(gia_tri) filter (where loai = 'thang' and ket_thuc_luc >= v_tu and ket_thuc_luc < v_den) gia_tri
                           from tq_the where ket_thuc_luc is null or (ket_thuc_luc >= v_tu and ket_thuc_luc < v_den) group by khu_vuc_id) s
                     left join public.khu_vuc kv on kv.id = s.khu_vuc_id),
    'qua_han_ds', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'so', t.so, 'tieu_de', t.tieu_de, 'han_chot', t.han_chot,
                                                               'phu_trach', nv.ho_ten) order by t.han_chot), '[]')
                   from (select * from tq_the where ket_thuc_luc is null and han_chot < v_homnay order by han_chot limit 8) t
                   left join public.nhan_vien nv on nv.id = t.phu_trach_id),
    -- shortcut: chỉ hoạt động trên thẻ trong tq_the (đã lọc phạm vi + mốc thời gian), bình luận trên thẻ đã đóng lâu không vào đây
    'hoat_dong_gan_day', (select coalesce(jsonb_agg(x order by x ->> 'luc' desc), '[]') from (select x from (
        (select jsonb_build_object('loai', 'binh_luan', 'luc', bl.tao_luc, 'nguoi', nv.ho_ten, 'ban_ghi_id', t.id, 'so', t.so, 'tieu_de', t.tieu_de,
                                   'noi_dung', left(bl.noi_dung, 120)) x
         from public.ban_ghi_binh_luan bl join tq_the t on t.id = bl.ban_ghi_id left join public.nhan_vien nv on nv.id = bl.nguoi_id
         order by bl.tao_luc desc limit 10)
        union all
        (select jsonb_build_object('loai', case when k.hanh_dong = 'INSERT' then 'tao' else 'buoc' end, 'luc', k.luc, 'nguoi', nv.ho_ten,
                                   'ban_ghi_id', t.id, 'so', t.so, 'tieu_de', t.tieu_de,
                                   'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid)) x
         from public.nhat_ky k join tq_the t on t.id::text = k.ban_ghi_id left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
         where k.cong_ty_id = p_cong_ty and k.bang = 'ban_ghi'
           and (k.hanh_dong = 'INSERT' or (k.hanh_dong = 'UPDATE' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')))
         order by k.luc desc limit 10)) u
        order by x ->> 'luc' desc limit 10) s)
  ) into kq;
  v_tien := (kq ->> 'xem_tien')::boolean;

  if v_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma || ':tong_quan', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return kq;
end $$;

-- bản 2 tham số: kỳ = tháng này (giờ Việt Nam)
create or replace function public.tong_quan_module(p_cong_ty uuid, p_module uuid) returns jsonb
language sql security definer set search_path = '' as $$
  select public.tong_quan_module(p_cong_ty, p_module,
    date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')::date,
    (date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') + interval '1 month - 1 day')::date);
$$;

revoke execute on function public.tong_quan_module(uuid, uuid, date, date) from public, anon;
grant execute on function public.tong_quan_module(uuid, uuid, date, date) to authenticated;

insert into public.schema_migrations (ten) values ('052_tong_quan_theo_ky');
commit;
