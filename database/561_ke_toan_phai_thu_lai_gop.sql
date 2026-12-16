-- 561: KẾ TOÁN LÔ 1 — PHẢI THU THEO TUỔI NỢ, LÃI GỘP DỰ ÁN (docs/35 Lô 1; đặc tả modules/tai-chinh-ke-toan.md KT4, KT13).
--   Hai hàm CHỈ ĐỌC cho trang Kế toán (/ke-toan). Không bảng mới, không quyền mới, KHÔNG NỚI:
--   mỗi deal chỉ hiện khi người gọi có "Xem giá trị tiền" của deal (co_quyen_ban_ghi 'xem_nhay_cam') — đúng điều kiện tien_du_an,
--   tien_cac_du_an (290), ds_deal_chua_hoa_don (533). Ai đang thấy Công nợ / Tiền dự án thì thấy trang này, không ai thấy thêm.
--   Câu 2.3 (kế toán xem tiền cả công ty) và vai mẫu Kế toán (C-01) vẫn chờ anh Hùng: trang này không cần chúng.
--   · ke_toan_phai_thu(công ty): mỗi deal CRM còn nợ (hoá đơn chưa huỷ − thu, dòng đảo 560 cộng âm). Tuổi nợ theo ĐỢT thanh toán:
--     thu trừ dần theo hạn (như 290, 482, 533); phần thiếu từng đợt có hạn chia 5 khoảng: chưa tới hạn, 1–30, 31–60, 61–90, > 90 ngày.
--     Chỉ tính tới số còn nợ thật, lấy từ đợt cũ nhất (đợt chưa lập hoá đơn chưa là nợ). Phần nợ không thuộc đợt có hạn → "chưa có hạn".
--   · ke_toan_lai_gop(công ty): tien_du_an (thân 299) của từng deal có hoá đơn chưa huỷ, tối đa 300 deal, cờ "cat" khi nhiều hơn (Móng K11).
--   Mỗi lần đọc ghi nhật ký XEM (như ds_chung_tu). Không sửa 5 hàm chung, không sửa tien_du_an.
--   Hoàn tác: 561_ke_toan_phai_thu_lai_gop_rollback.sql.
begin;

create function public.ke_toan_phai_thu(p_cong_ty uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  with d as (
    select b.id, b.so, b.tieu_de, b.doi_tac_id, b.phu_trach_id, t.dt, t.thu, t.dt - t.thu con_no
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'crm'
    cross join lateral (
      select sum(c.tong_tien) dt, coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0) thu
      from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy') t
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and t.dt is not null and t.dt <> t.thu
      and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam')
  ), dot as (   -- phần còn thiếu của đợt có hạn: tổng thu của deal trừ dần theo hạn
    select x.ban_ghi_id deal_id, x.han, x.thu_tu,
           least(x.so_tien, greatest(sum(x.so_tien) over (partition by x.ban_ghi_id order by x.han, x.thu_tu) - d.thu, 0)) thieu
    from d join public.ban_ghi_dot_tt x on x.ban_ghi_id = d.id where x.han is not null
  ), lay as (   -- chỉ tới số còn nợ thật, đợt cũ trước
    select dot.deal_id, dot.han,
           greatest(least(dot.thieu, d.con_no - (sum(dot.thieu) over (partition by dot.deal_id order by dot.han, dot.thu_tu) - dot.thieu)), 0) so
    from dot join d on d.id = dot.deal_id where d.con_no > 0
  ), tuoi as (
    select deal_id,
      coalesce(sum(so) filter (where han >= v_nay), 0) chua_toi_han,
      coalesce(sum(so) filter (where v_nay - han between 1 and 30), 0) d1_30,
      coalesce(sum(so) filter (where v_nay - han between 31 and 60), 0) d31_60,
      coalesce(sum(so) filter (where v_nay - han between 61 and 90), 0) d61_90,
      coalesce(sum(so) filter (where v_nay - han > 90), 0) tren_90,
      coalesce(sum(so), 0) co_han,
      min(han) filter (where han < v_nay and so > 0) han_qua_cu
    from lay group by deal_id
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'so', d.so, 'tieu_de', d.tieu_de, 'khach_id', d.doi_tac_id, 'khach', dt.ten,
           'phu_trach', nv.ho_ten, 'tong_hoa_don', d.dt, 'da_thu', d.thu, 'con_no', d.con_no,
           'chua_toi_han', coalesce(t.chua_toi_han, 0), 'd1_30', coalesce(t.d1_30, 0), 'd31_60', coalesce(t.d31_60, 0),
           'd61_90', coalesce(t.d61_90, 0), 'tren_90', coalesce(t.tren_90, 0),
           'chua_co_han', greatest(d.con_no - coalesce(t.co_han, 0), 0),
           'han_qua_cu', t.han_qua_cu, 'so_ngay_qua', v_nay - t.han_qua_cu)
         order by d.con_no desc, d.so), '[]')
    into v
  from (select * from d order by con_no desc limit 1000) d
  left join tuoi t on t.deal_id = d.id
  left join public.doi_tac dt on dt.id = d.doi_tac_id
  left join public.nhan_vien nv on nv.id = d.phu_trach_id;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ke_toan:phai_thu', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

create function public.ke_toan_lai_gop(p_cong_ty uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_tong int;
begin
  select count(*) into v_tong
  from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
  where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null
    and exists (select 1 from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy')
    and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam');
  select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'so', s.so, 'tieu_de', s.tieu_de, 'khach', dt.ten, 'phu_trach', nv.ho_ten,
           'ngay_hoa_don', s.ngay_hd, 'doanh_thu_truoc_thue', s.t -> 'doanh_thu_truoc_thue', 'chi_phi', s.t -> 'chi_phi',
           'tong_chi_phi', s.t -> 'tong_chi_phi', 'lai_gop', s.t -> 'lai_gop', 'thieu_nguon', s.t -> 'thieu_nguon')
         order by s.ngay_hd desc nulls last, s.so desc), '[]')
    into v
  from (select x.*, public.tien_du_an(x.id) t from (
          select b.id, b.so, b.tieu_de, b.phu_trach_id, b.doi_tac_id,
                 (select max(c.ngay) from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy') ngay_hd
          from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
          where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null
            and exists (select 1 from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy')
            and public.co_quyen_ban_ghi(b.id, 'xem_nhay_cam')
          order by ngay_hd desc nulls last, b.so desc limit 300) x) s
  left join public.doi_tac dt on dt.id = s.doi_tac_id
  left join public.nhan_vien nv on nv.id = s.phu_trach_id;
  if v_tong > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ke_toan:lai_gop', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return jsonb_build_object('ds', v, 'tong', v_tong, 'cat', v_tong > 300);
end $$;

revoke execute on function public.ke_toan_phai_thu(uuid), public.ke_toan_lai_gop(uuid) from public, anon;
grant execute on function public.ke_toan_phai_thu(uuid), public.ke_toan_lai_gop(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('561_ke_toan_phai_thu_lai_gop');
commit;
