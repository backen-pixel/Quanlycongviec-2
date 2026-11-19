-- 044: HỘP THƯ — LỌC THEO TRANG / CÔNG TY / LEAD + THÔNG SỐ
--   Lọc thêm: Trang / OA (ket_noi), công ty nhận lead (thẻ đã chuyển sang công ty nào; chưa có thẻ thì công ty sở hữu của Trang),
--   trạng thái lead (đã có thẻ / chưa có thẻ — đang chờ đủ tên + SĐT).
--   Thông số (chỉ hội thoại người xem được): tổng, chưa đọc, có lead, chưa có lead, có tên, có SĐT, khách nhắn hôm nay;
--   theo từng Trang và từng công ty (cũng là danh sách để chọn lọc — người không quản lý kết nối vẫn có).
--   Hoàn tác: drop hop_thu_thong_so, hop_thu (bản mới), hop_thu_loc rồi tạo lại hop_thu bản 043 (4 tham số).
--   shortcut: hop_thu_loc tính quyền + SĐT mọi hội thoại của đơn vị rồi mới lọc / cắt 100 — đủ nhanh vài nghìn hội thoại; nhiều hơn thì đưa lọc vào trong.
begin;

-- Hội thoại xem được của đơn vị theo bộ lọc + các cột tính sẵn (dùng chung cho danh sách và thông số)
create function public.hop_thu_loc(p_cong_ty uuid, p_kenh text, p_ket_noi uuid, p_cong_ty_nhan uuid)
returns table (hoi_thoai_id uuid, ket_noi_id uuid, cong_ty_nhan_id uuid, co_lead boolean, chua_doc boolean,
               co_ten boolean, co_sdt boolean, khach_luc timestamptz)
language sql stable security definer set search_path = '' as $$
  select h.id, k.id, x.ct,
         h.ban_ghi_id is not null,
         h.tin_cuoi_khach is not null and h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity'),
         coalesce(trim(dk.ten_hien_thi), '') <> '',
         d.sdt is not null or public.sdt_ban_chep(d.id) is not null,
         h.tin_cuoi_khach
  from public.kh_hoi_thoai h
  join public.ket_noi_kenh k on k.id = h.ket_noi_id
  join public.doi_tac d on d.id = h.doi_tac_id
  left join public.doi_tac_kenh dk on dk.doi_tac_id = h.doi_tac_id and dk.kenh = k.kenh and dk.tai_khoan = k.tai_khoan
  left join public.ban_ghi b on b.id = h.ban_ghi_id
  -- công ty nhận lead: thẻ đã chuyển sang công ty khác → công ty đó; còn ở đơn vị nhận lead / chưa có thẻ → công ty sở hữu của Trang
  cross join lateral (select coalesce(case when b.cong_ty_id <> h.cong_ty_id then b.cong_ty_id end, k.cong_ty_so_huu_id) ct) x
  where h.cong_ty_id = p_cong_ty and (p_kenh is null or k.kenh = p_kenh) and (p_ket_noi is null or k.id = p_ket_noi)
    and (p_cong_ty_nhan is null or x.ct = p_cong_ty_nhan)
    and public.quyen_hoi_thoai(h.id, 'xem')
$$;

drop function public.hop_thu(uuid, text, boolean, text);
create function public.hop_thu(p_cong_ty uuid, p_tim text default null, p_chua_doc boolean default false, p_kenh text default null,
                               p_ket_noi uuid default null, p_cong_ty_nhan uuid default null, p_lead text default null) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x order by x ->> 'luc' desc nulls last), '[]') from (
    select jsonb_build_object(
      'id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ket_noi_id', k.id, 'luc', h.tin_cuoi_luc,
      'khach', jsonb_build_object('id', d.id, 'ten', d.ten, 'sdt', coalesce(d.sdt, public.sdt_ban_chep(d.id))),
      'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'ket_thuc', b.ket_thuc_luc is not null,
                                'module_ma', (select m.ma from public.module m where m.id = b.module_id)),   -- đường dẫn mở thẻ
      'cong_ty', (select jsonb_build_object('id', c.id, 'ten', c.ten) from public.cong_ty c where c.id = l.cong_ty_nhan_id),
      'chua_doc', l.chua_doc,
      'het_han_tra_loi', public.han_tra_loi(k.kenh, h.tin_cuoi_khach),
      'tin_cuoi', (select jsonb_build_object('chieu', t.chieu, 'noi_dung', t.noi_dung, 'co_tep', jsonb_array_length(t.tep) > 0, 'trang_thai', t.trang_thai)
                   from public.kh_tin_nhan t where t.hoi_thoai_id = h.id order by t.luc desc limit 1)) x
    from public.hop_thu_loc(p_cong_ty, p_kenh, p_ket_noi, p_cong_ty_nhan) l
    join public.kh_hoi_thoai h on h.id = l.hoi_thoai_id
    join public.ket_noi_kenh k on k.id = h.ket_noi_id
    join public.doi_tac d on d.id = h.doi_tac_id
    left join public.ban_ghi b on b.id = h.ban_ghi_id
    where (coalesce(trim(p_tim), '') = '' or d.ten ilike '%' || trim(p_tim) || '%'
           or coalesce(d.sdt, public.sdt_ban_chep(d.id)) like '%' || public.chuan_sdt(p_tim) || '%')   -- tìm đúng số đang hiện
      and (not coalesce(p_chua_doc, false) or l.chua_doc)
      and (p_lead is null or (p_lead = 'co') = l.co_lead)
    order by h.tin_cuoi_luc desc nulls last limit 100) s
$$;

-- Thông số hộp thư. Tổng theo đủ bộ lọc; bảng theo Trang / công ty chỉ theo kênh (để làm danh sách chọn lọc).
create function public.hop_thu_thong_so(p_cong_ty uuid, p_kenh text default null, p_ket_noi uuid default null, p_cong_ty_nhan uuid default null)
returns jsonb language sql stable security definer set search_path = '' as $$
  with tat_ca as (select * from public.hop_thu_loc(p_cong_ty, p_kenh, null, null)),
       loc as (select * from tat_ca where (p_ket_noi is null or ket_noi_id = p_ket_noi) and (p_cong_ty_nhan is null or cong_ty_nhan_id = p_cong_ty_nhan))
  select jsonb_build_object(
    'tong', (select count(*) from loc),
    'chua_doc', (select count(*) from loc where chua_doc),
    'co_lead', (select count(*) from loc where co_lead),
    'chua_lead', (select count(*) from loc where not co_lead),
    'co_ten', (select count(*) from loc where co_ten),
    'co_sdt', (select count(*) from loc where co_sdt),
    'hom_nay', (select count(*) from loc where khach_luc >= date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh'),
    'theo_trang', (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'ten', k.ten, 'kenh', k.kenh, 'tong', s.tong, 'co_lead', s.co_lead,
                                                                'chua_lead', s.tong - s.co_lead, 'co_sdt', s.co_sdt) order by k.ten), '[]')
                   from (select ket_noi_id, count(*) tong, count(*) filter (where co_lead) co_lead, count(*) filter (where co_sdt) co_sdt
                         from tat_ca group by ket_noi_id) s join public.ket_noi_kenh k on k.id = s.ket_noi_id),
    'theo_cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', coalesce(c.ten, 'Chưa gắn công ty'), 'tong', s.tong,
                                                                  'co_lead', s.co_lead, 'chua_lead', s.tong - s.co_lead) order by c.ten nulls last), '[]')
                     from (select cong_ty_nhan_id, count(*) tong, count(*) filter (where co_lead) co_lead from tat_ca group by cong_ty_nhan_id) s
                     left join public.cong_ty c on c.id = s.cong_ty_nhan_id))
$$;

revoke execute on function public.hop_thu_loc(uuid, text, uuid, uuid) from public, anon, authenticated;
revoke execute on function public.hop_thu(uuid, text, boolean, text, uuid, uuid, text), public.hop_thu_thong_so(uuid, text, uuid, uuid) from public, anon;
grant execute on function public.hop_thu(uuid, text, boolean, text, uuid, uuid, text), public.hop_thu_thong_so(uuid, text, uuid, uuid) to authenticated;

commit;
