-- 051: TỔNG QUAN MODULE BIẾT TRANG / OA (nối tiếp 047, 050)
--   tong_quan_module trả thêm 'theo_trang': số lead 30 ngày qua theo tên Trang / OA của hội thoại gắn thẻ.
--   CRM dùng để biết Trang nào mang lead về; khối này nằm cạnh khối "Nguồn lead" đã có.
--   Thẻ có hội thoại ở nhiều Trang thì tính cho từng Trang, nên tổng theo_trang có thể lớn hơn số thẻ.
--   Quyền: vẫn chỉ thẻ người xem thấy (tq_the đã lọc pham_vi_ban_ghi), không mở thêm gì.
--   Phần còn lại của hàm giữ nguyên như 047. Hoàn tác: 051_tong_quan_theo_trang_rollback.sql.
begin;


create or replace function public.tong_quan_module(p_cong_ty uuid, p_module uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_ma text; kq jsonb; v_tien boolean;
        v_nay timestamptz := date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
        v_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
        v_homnay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  -- module phải thuộc HST của công ty (không đọc cấu hình giai đoạn của HST khác)
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;

  with tq_the as materialized (
    select x.*, case when x.duoc_tien then nc.gia_tri end gia_tri
    from (
      select b.id, b.so, b.tieu_de, b.buoc_id, mb.loai, b.phu_trach_id, b.han_chot, b.tao_luc, b.ket_thuc_luc, d.nguon,
             (select coalesce(jsonb_agg(distinct k.ten), '[]') from public.kh_hoi_thoai h
                join public.ket_noi_kenh k on k.id = h.ket_noi_id where h.ban_ghi_id = b.id) trang,
             public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
      from public.ban_ghi b
      join public.module_buoc mb on mb.id = b.buoc_id
      left join public.doi_tac d on d.id = b.doi_tac_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module
        -- chỉ thẻ có thể vào một chỉ số (đang mở / kết thúc từ mốc sớm nhất / tạo 30 ngày) — bỏ lịch sử cũ trước khi kiểm phạm vi
        and (b.ket_thuc_luc is null or b.ket_thuc_luc >= least(v_thang, v_nay - interval '89 days') or b.tao_luc >= v_nay - interval '29 days')
        and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id)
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
    'theo_buoc', (select coalesce(jsonb_agg(jsonb_build_object('id', mb.id, 'ten', mb.ten, 'loai', mb.loai, 'so', s.so, 'gia_tri', s.gia_tri)
                                            order by mb.thu_tu), '[]')
                  from public.module_buoc mb
                  -- giai đoạn đang chạy: thẻ đang mở; giai đoạn kết thúc: thẻ kết thúc tháng này
                  cross join lateral (select count(t.id) so, sum(t.gia_tri) gia_tri from tq_the t where t.buoc_id = mb.id
                    and case when mb.loai in ('thang', 'huy') then t.ket_thuc_luc >= v_thang else t.ket_thuc_luc is null end) s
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
    'qua_han_ds', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'so', t.so, 'tieu_de', t.tieu_de, 'han_chot', t.han_chot,
                                                               'phu_trach', nv.ho_ten) order by t.han_chot), '[]')
                   from (select * from tq_the where ket_thuc_luc is null and han_chot < v_homnay order by han_chot limit 8) t
                   left join public.nhan_vien nv on nv.id = t.phu_trach_id)
  ) into kq;
  v_tien := (kq ->> 'xem_tien')::boolean;

  if v_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma || ':tong_quan', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return kq;
end $$;

insert into public.schema_migrations (ten) values ('051_tong_quan_theo_trang');
commit;
