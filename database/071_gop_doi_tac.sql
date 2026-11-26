-- 071: GỘP KHÁCH TRÙNG SĐT (docs/14 #4). Chọn một bản giữ; các bản bỏ chuyển hết sang bản giữ rồi bị XOÁ.
--   Điều kiện: cùng công ty, cùng 9 số cuối SĐT (sdt9, 070), tối đa 20 bản bỏ một lần.
--   Quyền: sửa được mọi khách liên quan (sua_duoc_doi_tac) VÀ sửa được mọi thẻ, mọi hội thoại của các bản bỏ —
--     không chuyển thẻ / hội thoại của người khác mà mình không sửa được (nhờ quản lý / quản trị HST gộp).
--   Chuyển: thẻ (ban_ghi.doi_tac_id), định danh kênh (doi_tac_kenh), hội thoại (cùng Trang với bản giữ → dồn tin vào hội thoại
--     của bản giữ, bỏ tin trùng mã; khác Trang → đổi chủ), nhật ký tự động. Ô trống của bản giữ (email, địa chỉ) lấy từ bản bỏ
--     mới nhất; ghi chú nối lại. Nhật ký: một dòng 'GOP' trên bản giữ (chỉ id, không ghi SĐT) + dòng DELETE của từng bản bỏ.
--   KHÔNG HOÀN TÁC ĐƯỢC DỮ LIỆU đã gộp. 071_gop_doi_tac_rollback.sql chỉ bỏ hàm.
begin;

create function public.gop_doi_tac(p_giu uuid, p_bo uuid[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g public.doi_tac; r record; v_bo uuid[]; v_dich uuid; v_the int; v_ht int := 0; v_tin int := 0; n int;
begin
  v_bo := array(select distinct x from unnest(p_bo) x where x is not null and x <> p_giu);
  if cardinality(v_bo) = 0 then raise exception 'Chọn ít nhất một khách để gộp vào khách được giữ'; end if;
  if cardinality(v_bo) > 20 then raise exception 'Mỗi lần gộp tối đa 20 khách'; end if;
  perform 1 from public.doi_tac where id = p_giu or id = any(v_bo) order by id for update;   -- khoá theo thứ tự: hai lần gộp chéo không treo
  select * into g from public.doi_tac where id = p_giu;
  if not found or (select count(*) from public.doi_tac where id = any(v_bo)) <> cardinality(v_bo) then
    raise exception 'Không tìm thấy khách (có thể vừa bị gộp hoặc xoá)';
  end if;
  if not public.sua_duoc_doi_tac(p_giu) then raise exception 'Không có quyền sửa khách được giữ' using errcode = '42501'; end if;
  if public.sdt9(g.sdt) is null then raise exception 'Khách được giữ chưa có số điện thoại'; end if;
  for r in select d.id, d.ten, d.cong_ty_id, d.sdt from public.doi_tac d where d.id = any(v_bo) loop
    if r.cong_ty_id <> g.cong_ty_id then raise exception 'Chỉ gộp khách cùng công ty'; end if;
    if public.sdt9(r.sdt) is distinct from public.sdt9(g.sdt) then raise exception 'Khách "%" khác số điện thoại — chỉ gộp khách trùng SĐT', r.ten; end if;
    if not public.sua_duoc_doi_tac(r.id) then raise exception 'Không có quyền sửa khách "%"', r.ten using errcode = '42501'; end if;
    if exists (select 1 from public.ban_ghi b where b.doi_tac_id = r.id and not public.co_quyen_ban_ghi(b.id, 'sua')) then
      raise exception 'Khách "%" có thẻ bạn không được sửa — nhờ quản lý gộp', r.ten using errcode = '42501';
    end if;
    if exists (select 1 from public.kh_hoi_thoai h where h.doi_tac_id = r.id and not public.quyen_hoi_thoai(h.id, 'sua')) then
      raise exception 'Khách "%" có hội thoại bạn không được sửa — nhờ quản lý gộp', r.ten using errcode = '42501';
    end if;
  end loop;

  update public.doi_tac set
    email = coalesce(email, (select x.email from public.doi_tac x where x.id = any(v_bo) and x.email is not null order by x.cap_nhat_luc desc limit 1)),
    dia_chi = coalesce(dia_chi, (select x.dia_chi from public.doi_tac x where x.id = any(v_bo) and x.dia_chi is not null order by x.cap_nhat_luc desc limit 1)),
    ghi_chu = left(nullif(concat_ws(E'\n', ghi_chu,
      (select string_agg(x.ghi_chu, E'\n' order by x.tao_luc) from public.doi_tac x where x.id = any(v_bo) and x.ghi_chu is not null)), ''), 2000),
    cap_nhat_luc = now()
  where id = p_giu;
  update public.doi_tac_kenh set doi_tac_id = p_giu where doi_tac_id = any(v_bo);

  -- từng hội thoại một: bản giữ đã có hội thoại ở Trang đó (kể cả vừa nhận từ bản bỏ trước) thì dồn tin, chưa có thì đổi chủ
  for r in select h.* from public.kh_hoi_thoai h where h.doi_tac_id = any(v_bo) order by h.tao_luc loop
    select id into v_dich from public.kh_hoi_thoai where ket_noi_id = r.ket_noi_id and doi_tac_id = p_giu;
    if v_dich is null then
      update public.kh_hoi_thoai set doi_tac_id = p_giu where id = r.id;
    else
      delete from public.kh_tin_nhan t where t.hoi_thoai_id = r.id
        and exists (select 1 from public.kh_tin_nhan u where u.hoi_thoai_id = v_dich and u.ma_tin = t.ma_tin);
      update public.kh_tin_nhan set hoi_thoai_id = v_dich where hoi_thoai_id = r.id;
      get diagnostics n = row_count; v_tin := v_tin + n;
      update public.tu_dong_nhat_ky set hoi_thoai_id = v_dich where hoi_thoai_id = r.id;
      update public.kh_hoi_thoai set ban_ghi_id = coalesce(ban_ghi_id, r.ban_ghi_id),
        tin_cuoi_luc = greatest(tin_cuoi_luc, r.tin_cuoi_luc), tin_cuoi_khach = greatest(tin_cuoi_khach, r.tin_cuoi_khach)
      where id = v_dich;
      delete from public.kh_hoi_thoai where id = r.id;
    end if;
    v_ht := v_ht + 1;
  end loop;

  update public.ban_ghi set doi_tac_id = p_giu where doi_tac_id = any(v_bo);
  get diagnostics v_the = row_count;
  update public.tu_dong_nhat_ky set doi_tac_id = p_giu where doi_tac_id = any(v_bo);
  delete from public.doi_tac where id = any(v_bo);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id)
  values (auth.uid(), 'doi_tac', p_giu::text, 'GOP', jsonb_build_object('gop_tu', to_jsonb(v_bo), 'the', v_the, 'hoi_thoai', v_ht), g.cong_ty_id);
  return jsonb_build_object('khach', cardinality(v_bo), 'the', v_the, 'hoi_thoai', v_ht, 'tin', v_tin);
end $$;

revoke execute on function public.gop_doi_tac(uuid, uuid[]) from public, anon;
grant execute on function public.gop_doi_tac(uuid, uuid[]) to authenticated;

insert into public.schema_migrations (ten) values ('071_gop_doi_tac');
commit;
