-- 225: BÌNH LUẬN LÀ HOẠT ĐỘNG CÓ LOẠI + KẾT QUẢ + TỆP; SỬA / XOÁ BÌNH LUẬN CỦA MÌNH; @TẤT CẢ (docs/17 gói D).
--   · ban_ghi_binh_luan thêm: loai (ghi_chu | goi_dien | gap_mat | email | zalo | bao_gia, mặc định ghi_chu), ket_qua (≤ 500 ký tự),
--     sua_luc (null = chưa sửa), tep uuid[] (id dòng ban_ghi_tep của CHÍNH thẻ đó).
--   · binh_luan_ban_ghi dựng lại từ thân đang chạy (bản 188) — GIỮ lọc @nhắc + gửi thông báo; thêm p_loai, p_ket_qua, p_tep, p_tat_ca
--     (đều có mặc định nên cách gọi 2 / 3 tham số cũ vẫn chạy). Tệp: chỉ giữ id thuộc thẻ này, tối đa 10; tệp vẫn tải qua
--     them_tep_ban_ghi (cần quyền sửa thẻ) — hàm này không cấp thêm quyền tải tệp. Kết quả chỉ lưu khi loại khác ghi_chu.
--     p_tat_ca (@Tất cả): nhắc thêm người phụ trách + mọi người tham gia (vai 'tham_gia', không gồm 'theo_doi') của thẻ,
--     trừ người viết, vẫn qua nv_xem_ban_ghi.
--   · sua_binh_luan_ban_ghi(p_id, p_noi_dung, p_ket_qua) / xoa_binh_luan_ban_ghi(p_id): CHỈ người viết, và còn xem được thẻ.
--     Ghi nhat_ky (bang 'ban_ghi_binh_luan', ban_ghi_id = id bình luận, truoc / sau nguyên dòng). Sửa không gửi lại thông báo nhắc.
--     Xoá bình luận KHÔNG xoá tệp đính kèm — tệp vẫn nằm ở khối Tệp của thẻ.
--   Hoàn tác: 225_binh_luan_hoat_dong_rollback.sql (chạy rollback 226 trước).
begin;

alter table public.ban_ghi_binh_luan
  add column loai text not null default 'ghi_chu' check (loai in ('ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia')),
  add column ket_qua text check (length(ket_qua) <= 500),
  add column sua_luc timestamptz,
  add column tep uuid[] not null default '{}';

drop function public.binh_luan_ban_ghi(uuid, text, uuid[]);
create function public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_nhac uuid[] default '{}', p_loai text default 'ghi_chu',
  p_ket_qua text default null, p_tep uuid[] default '{}', p_tat_ca boolean default false) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_nhac uuid[]; v_nv uuid; b public.ban_ghi; v_loai text := coalesce(p_loai, 'ghi_chu'); v_tep uuid[];
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  if v_loai not in ('ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia') then raise exception 'Loại hoạt động không hợp lệ'; end if;
  select * into b from public.ban_ghi where id = p_id;
  select coalesce(array_agg(x), '{}') into v_nhac from (
    select x from (
      select distinct x from unnest(coalesce(p_nhac, '{}')) x
      where x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id) limit 20) s
    union
    select x from (select b.phu_trach_id union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.vai = 'tham_gia') a(x)
    where coalesce(p_tat_ca, false) and x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id)) u;
  select coalesce(array_agg(t.id), '{}') into v_tep from (
    select id from public.ban_ghi_tep where ban_ghi_id = p_id and id = any(coalesce(p_tep, '{}')) order by tao_luc, id limit 10) t;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung, nhac_ten, loai, ket_qua, tep)
  values (p_id, public.toi(), trim(p_noi_dung), v_nhac, v_loai,
    case when v_loai <> 'ghi_chu' then nullif(trim(left(p_ket_qua, 500)), '') end, v_tep) returning id into v_id;
  if cardinality(v_nhac) > 0 then
    foreach v_nv in array v_nhac loop
      perform public.gui_thong_bao(b.he_sinh_thai_id, v_nv,
        (select ho_ten from public.nhan_vien where id = public.toi()) || ' nhắc bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
    end loop;
  end if;
  return v_id;
end $$;

-- p_ket_qua null / rỗng = bỏ kết quả. Không đổi gì thì không đánh dấu "đã sửa".
create function public.sua_binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_ket_qua text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.ban_ghi_binh_luan; m public.ban_ghi_binh_luan; b public.ban_ghi; v_kq text;
begin
  select * into c from public.ban_ghi_binh_luan where id = p_id for update;
  if not found or public.toi() is null or c.nguoi_id <> public.toi() or not public.co_quyen_ban_ghi(c.ban_ghi_id, 'xem') then
    raise exception 'Chỉ người viết mới sửa được bình luận' using errcode = '42501';
  end if;
  v_kq := case when c.loai <> 'ghi_chu' then nullif(trim(left(p_ket_qua, 500)), '') end;
  if trim(p_noi_dung) = c.noi_dung and v_kq is not distinct from c.ket_qua then return; end if;
  update public.ban_ghi_binh_luan set noi_dung = trim(p_noi_dung), ket_qua = v_kq, sua_luc = now() where id = p_id returning * into m;
  select * into b from public.ban_ghi where id = c.ban_ghi_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_binh_luan', p_id::text, 'UPDATE', to_jsonb(c), to_jsonb(m), b.cong_ty_id, b.he_sinh_thai_id);
end $$;

create function public.xoa_binh_luan_ban_ghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.ban_ghi_binh_luan; b public.ban_ghi;
begin
  select * into c from public.ban_ghi_binh_luan where id = p_id for update;
  if not found or public.toi() is null or c.nguoi_id <> public.toi() or not public.co_quyen_ban_ghi(c.ban_ghi_id, 'xem') then
    raise exception 'Chỉ người viết mới xoá được bình luận' using errcode = '42501';
  end if;
  delete from public.ban_ghi_binh_luan where id = p_id;
  select * into b from public.ban_ghi where id = c.ban_ghi_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_binh_luan', p_id::text, 'DELETE', to_jsonb(c), b.cong_ty_id, b.he_sinh_thai_id);
end $$;

revoke execute on function public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean),
  public.sua_binh_luan_ban_ghi(uuid, text, text), public.xoa_binh_luan_ban_ghi(uuid) from public, anon;
grant execute on function public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean),
  public.sua_binh_luan_ban_ghi(uuid, text, text), public.xoa_binh_luan_ban_ghi(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('225_binh_luan_hoat_dong');
commit;
