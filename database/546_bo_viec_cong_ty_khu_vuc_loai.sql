-- 546: BỘ NHIỆM VỤ + PIPELINE CHỌN THEO CÔNG TY → KHU VỰC → LOẠI (pkmax-bit chốt 08/12/2026, sau khi so với QLCV1).
--   QLCV1: công ty là tầng đầu; phân loại (Tủ bếp, Cửa…) thuộc công ty; khu vực chỉ lọc (625); bộ chung toàn hệ thống là dự phòng.
--   QLCV2 291 / 292 xếp "đúng loại > mọi loại" lên đầu → bộ "dùng chung + loại" thắng cả bộ riêng của công ty thẻ. Sửa:
--   1. bo_tu_dong (thân 291) và pipeline_cua_loai (thân 292): xếp bộ / pipeline của công ty trước dùng chung, rồi khu vực, rồi loại.
--      Bộ gắn khu vực khác thẻ vẫn bị loại như cũ (lọc); thẻ có phân loại mà công ty chưa có bộ loại đó → bộ mọi loại của công ty.
--   2. Bộ dùng chung không được gắn phân loại (giống module_pipeline_loai_cong_ty của 292): ràng buộc + câu báo trong luu_viec_bo (thân 291).
--   Dữ liệu dev 08/12: 2 bộ (CRM Phúc Đạt, không phân loại) — không bộ nào vi phạm, bộ đang gắn trên thẻ không đổi.
--   bo_hop_the (gắn tay) giữ nguyên. Hoàn tác: 546_bo_viec_cong_ty_khu_vuc_loai_rollback.sql.
begin;

alter table public.module_viec_bo add constraint module_viec_bo_loai_cong_ty check (phan_loai is null or cong_ty_id is not null);

create or replace function public.bo_tu_dong(p_ban_ghi uuid, p_loai text) returns uuid
language sql stable security definer set search_path = '' as $$
  select x.id from public.module_viec_bo x join public.ban_ghi b on b.module_id = x.module_id
  where b.id = p_ban_ghi and x.loai = p_loai and x.mac_dinh
    and (x.cong_ty_id is null or (x.cong_ty_id = b.cong_ty_id and (x.khu_vuc_id is null or x.khu_vuc_id = b.khu_vuc_id)))
    and (x.phan_loai is null or x.phan_loai = public.phan_loai_the(b.id))
  order by x.cong_ty_id is null, x.khu_vuc_id is null, x.phan_loai is null
  limit 1;
$$;

create or replace function public.pipeline_cua_loai(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid, p_phan_loai text) returns uuid
language sql stable set search_path = '' as $$
  select id from public.module_pipeline
  where module_id = p_module and dang_hoat_dong and (phan_loai is null or phan_loai = p_phan_loai)
    and (cong_ty_id is null or (cong_ty_id = p_cong_ty and (khu_vuc_id is null or khu_vuc_id = p_khu_vuc)))
  order by cong_ty_id is null, khu_vuc_id is null, phan_loai is null
  limit 1
$$;

-- Lưu bộ (thân 291) + 546: bộ dùng chung không gắn phân loại
create or replace function public.luu_viec_bo(p_module uuid, p_id uuid, p_du_lieu jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; d jsonb := coalesce(p_du_lieu, '{}'); v_ten text := trim(d ->> 'ten'); v_loai text; v_id uuid := p_id;
  v_md boolean := coalesce((d ->> 'mac_dinh')::boolean, false); v_ct uuid; v_kv uuid; v_pl text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if coalesce(v_ten, '') = '' then raise exception 'Nhập tên bộ'; end if;
  if length(v_ten) > 120 then raise exception 'Tên bộ tối đa 120 ký tự'; end if;
  if p_id is null then
    v_loai := d ->> 'loai';
    if v_loai is null or v_loai not in ('lead', 'deal', 'chung') then raise exception 'Loại bộ không hợp lệ'; end if;
    if (select count(*) from public.module_viec_bo where module_id = p_module) >= 200 then raise exception 'Mỗi module tối đa 200 bộ mẫu'; end if;
    v_ct := (d ->> 'cong_ty_id')::uuid; v_kv := (d ->> 'khu_vuc_id')::uuid; v_pl := nullif(trim(d ->> 'phan_loai'), '');
    if v_ct is not null and not exists (select 1 from public.cong_ty where id = v_ct and he_sinh_thai_id = v_hst) then
      raise exception 'Công ty không thuộc hệ sinh thái này';
    end if;
    if v_kv is not null and not exists (select 1 from public.khu_vuc where id = v_kv and cong_ty_id = v_ct) then
      raise exception 'Khu vực không thuộc công ty đã chọn';
    end if;
    if v_pl is not null and not exists (select 1 from public.module_truong t where t.module_id = p_module and t.ten = 'Phân loại' and t.lua_chon ? v_pl) then
      raise exception 'Phân loại không có trong trường "Phân loại"';
    end if;
    if v_pl is not null and v_ct is null then raise exception 'Bộ dùng chung không gắn phân loại — chọn công ty trước'; end if;
  else
    select loai, cong_ty_id, khu_vuc_id, phan_loai into v_loai, v_ct, v_kv, v_pl from public.module_viec_bo where id = p_id and module_id = p_module;
    if v_loai is null then raise exception 'Không có bộ mẫu này'; end if;
  end if;
  if v_md then
    update public.module_viec_bo set mac_dinh = false
    where module_id = p_module and loai = v_loai and mac_dinh and id is distinct from p_id
      and cong_ty_id is not distinct from v_ct and khu_vuc_id is not distinct from v_kv and phan_loai is not distinct from v_pl;
  end if;
  if p_id is null then
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh, thu_tu, cong_ty_id, khu_vuc_id, tuan_tu, phan_loai)
    values (p_module, v_hst, v_loai, v_ten, v_md, (select coalesce(max(thu_tu), 0) + 1 from public.module_viec_bo where module_id = p_module and loai = v_loai), v_ct, v_kv,
      coalesce((d ->> 'tuan_tu')::boolean, false), v_pl)
    returning id into v_id;
  else
    update public.module_viec_bo set ten = v_ten, mac_dinh = v_md,
      tuan_tu = case when d ? 'tuan_tu' then coalesce((d ->> 'tuan_tu')::boolean, false) else tuan_tu end
    where id = p_id;
    -- tắt tuần tự: việc đang chờ lượt của bộ này mở ngay (tính hạn, báo người làm) — không đợi lần tích xong kế tiếp
    if d ? 'tuan_tu' and not coalesce((d ->> 'tuan_tu')::boolean, false) then
      perform public.mo_luot_viec(g.ban_ghi_id) from (select distinct v.ban_ghi_id from public.ban_ghi_viec v
        join public.module_viec_mau m on m.id = v.mau_id where m.bo_id = p_id and v.cho_luot) g;
    end if;
  end if;
  return v_id;
end $$;

commit;
