-- 592 — Chặn dữ liệu cá nhân ở cửa ghi + danh mục cột cá nhân.
-- Bước 1 — Móng — ADR-QLCV2-02 §5.1, K10 (T-454; luật T4 "sổ không chứa PII" của T-452; đặc tả K7 mục 5.4).
--
-- 1. danh_muc_cot_ca_nhan(bang, cot, loai, che_trong_nhat_ky): bảng khai báo cột cá nhân. Chỉ migration sửa (client không có quyền,
--    RLS bật không policy). loai: sdt | email | cccd | ten | dia_chi | tai_khoan | khac (khac: ngày sinh, giới tính, dân tộc, quốc tịch, ghi chú…).
-- 2. chua_du_lieu_ca_nhan(text) returns text[]: nhận dạng SĐT VN (0xxxxxxxxx / 84xxxxxxxxx / +84…, cho phép cách / chấm / gạch / ngoặc giữa các số),
--    email, CCCD (12 số bắt đầu 0). Trả {} nếu không có; không trả giá trị tìm được.
-- 3. Trigger BEFORE INSERT / UPDATE trên ô tự do mà nhân viên gõ và KHÔNG được chứa SĐT / email / CCCD → lỗi P0001 (không lặp lại giá trị).
--    CHỈ kiểm khi giá trị MỚI / ĐỔI (dòng cũ có sẵn không làm UPDATE khác bị chặn). Danh sách cột chặn / không chặn: xem T-454-K10.md.
-- 4. ghi_nhat_ky (bản 584 + một bước): giá trị của cột có che_trong_nhat_ky bị thay bằng "[đã che]" trong nhat_ky.truoc / sau.
--    579 (5 cột nhan_vien tách sang nhat_ky_ca_nhan; nhan_vien_rieng_tu / nguoi_phu_thuoc chỉ ghi tên cột) và 584 (ban_ghi tieu_de / mo_ta) giữ nguyên.
begin;

-- ═════════════ 1. Danh mục cột cá nhân ═════════════
create table public.danh_muc_cot_ca_nhan (
  bang text not null,
  cot text not null,
  loai text not null check (loai in ('sdt', 'email', 'cccd', 'ten', 'dia_chi', 'tai_khoan', 'khac')),
  che_trong_nhat_ky boolean not null default true,
  primary key (bang, cot)
);
alter table public.danh_muc_cot_ca_nhan enable row level security;   -- không policy: client không đọc / ghi; migration và hàm DEFINER thì được
revoke all on public.danh_muc_cot_ca_nhan from anon, authenticated;

insert into public.danh_muc_cot_ca_nhan (bang, cot, loai, che_trong_nhat_ky) values
  -- nhân viên (579: 5 cột cá nhân đã tách khỏi nhat_ky; còn lại che ở đây). Họ tên nhân viên giữ trong nhật ký (cần biết ai bị đổi gì)
  ('nhan_vien', 'ho_ten', 'ten', false),
  ('nhan_vien', 'email', 'email', true),
  ('nhan_vien', 'so_dien_thoai', 'sdt', true),
  ('nhan_vien', 'email_ca_nhan', 'email', true),
  ('nhan_vien', 'ngay_sinh', 'khac', true),
  ('nhan_vien', 'gioi_tinh', 'khac', true),
  ('nhan_vien', 'quoc_tich', 'khac', true),
  ('nhan_vien', 'dan_toc', 'khac', true),
  ('nhan_vien_rieng_tu', 'dia_chi', 'dia_chi', true),
  ('nhan_vien_rieng_tu', 'lien_he_khan_cap', 'sdt', true),
  ('nhan_vien_rieng_tu', 'cccd', 'cccd', true),
  ('nhan_vien_rieng_tu', 'noi_cap_cccd', 'dia_chi', true),
  ('nhan_vien_rieng_tu', 'ma_so_thue', 'cccd', true),
  ('nhan_vien_rieng_tu', 'so_so_bhxh', 'khac', true),
  ('nhan_vien_rieng_tu', 'ngan_hang', 'tai_khoan', true),
  ('nhan_vien_rieng_tu', 'so_tai_khoan', 'tai_khoan', true),
  ('nguoi_phu_thuoc', 'ho_ten', 'ten', true),
  ('nguoi_phu_thuoc', 'so_dinh_danh', 'cccd', true),
  ('nguoi_phu_thuoc', 'ngay_sinh', 'khac', true),
  -- khách / đối tác
  ('doi_tac', 'ten', 'ten', true),
  ('doi_tac', 'sdt', 'sdt', true),
  ('doi_tac', 'email', 'email', true),
  ('doi_tac', 'dia_chi', 'dia_chi', true),
  ('doi_tac', 'ghi_chu', 'khac', true),
  ('doi_tac_kenh', 'ma', 'tai_khoan', true),
  ('doi_tac_kenh', 'ten_hien_thi', 'ten', true);

-- ═════════════ 2. Nhận dạng dữ liệu cá nhân trong chữ ═════════════
-- Không đụng dữ liệu → SECURITY INVOKER; chỉ dùng toán tử pg_catalog nên search_path rỗng vẫn chạy.
-- Ranh giới số: phải đứng sau ký tự không phải số và không dính số liền sau (ngày giờ "2026-11-20 10:30", số tiền dài không dính).
create function public.chua_du_lieu_ca_nhan(p text) returns text[]
language sql immutable set search_path = '' as $$
  select array_remove(array[
    case when p ~ '(^|[^0-9])(\+?84|0)([ .()\-]{0,2}[0-9]){9}([^0-9]|$)' then 'sdt' end,
    case when p ~ '[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}' then 'email' end,
    case when p ~ '(^|[^0-9])0([ .\-]{0,2}[0-9]){11}([^0-9]|$)' then 'cccd' end
  ], null)
$$;
revoke execute on function public.chua_du_lieu_ca_nhan(text) from public, anon, authenticated;

-- ═════════════ 3. Trigger chặn ô tự do ═════════════
create function public.chan_du_lieu_ca_nhan_o_tu_do() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_moi jsonb := to_jsonb(new); v_cu jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) end; k text; v_loai text[];
begin
  foreach k in array tg_argv loop
    if (v_moi ->> k) is not null and (v_cu is null or (v_moi -> k) is distinct from (v_cu -> k)) then
      v_loai := public.chua_du_lieu_ca_nhan(v_moi ->> k);
      if cardinality(v_loai) > 0 then
        raise exception 'Không ghi dữ liệu cá nhân (%) vào ô "%.%" — ghi vào chỗ dành riêng cho nó',
          replace(replace(array_to_string(v_loai, ', '), 'sdt', 'số điện thoại'), 'cccd', 'số CCCD'), tg_table_name, k
          using errcode = 'P0001';
      end if;
    end if;
  end loop;
  return new;
end $$;
revoke execute on function public.chan_du_lieu_ca_nhan_o_tu_do() from public, anon, authenticated;

create trigger chan_ca_nhan before insert or update on public.nhat_ky              for each row when (new.ly_do is not null) execute function public.chan_du_lieu_ca_nhan_o_tu_do('ly_do');
create trigger chan_ca_nhan before insert or update on public.don_nghi             for each row when (new.ly_do is not null) execute function public.chan_du_lieu_ca_nhan_o_tu_do('ly_do');
create trigger chan_ca_nhan before insert or update on public.luong_cho_duyet      for each row when (new.ly_do is not null) execute function public.chan_du_lieu_ca_nhan_o_tu_do('ly_do');
-- ô lý do của đề nghị khoá / mở khoá tài khoản (591, K12): người đề nghị gõ, nằm trong nhat_ky.ly_do khi duyệt → chặn từ lúc nhập
create trigger chan_ca_nhan before insert or update on public.de_nghi_khoa_tai_khoan for each row when (new.ly_do is not null) execute function public.chan_du_lieu_ca_nhan_o_tu_do('ly_do');
create trigger chan_ca_nhan before insert or update on public.vai_tro              for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten', 'mo_ta');
create trigger chan_ca_nhan before insert or update on public.vai_tro_mau          for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten', 'mo_ta');
create trigger chan_ca_nhan before insert or update on public.module               for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten', 'mo_ta');
create trigger chan_ca_nhan before insert or update on public.module_buoc          for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten');
create trigger chan_ca_nhan before insert or update on public.luong               for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten', 'mo_ta');
create trigger chan_ca_nhan before insert or update on public.phong_ban            for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten');
create trigger chan_ca_nhan before insert or update on public.chuc_danh            for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ten');

-- ═════════════ 4. Che cột cá nhân trong nhật ký ═════════════
create function public.che_cot_ca_nhan(p_bang text, p_dong jsonb) returns jsonb
language sql stable security definer set search_path = '' as $$
  select case when p_dong is null or jsonb_typeof(p_dong) <> 'object' then p_dong else (
    select coalesce(jsonb_object_agg(e.key, case when e.value <> 'null'::jsonb and exists (
                                                        select 1 from public.danh_muc_cot_ca_nhan d
                                                        where d.bang = p_bang and d.cot = e.key and d.che_trong_nhat_ky)
                                                  then '"[đã che]"'::jsonb else e.value end), '{}'::jsonb)
    from jsonb_each(p_dong) e) end
$$;
revoke execute on function public.che_cot_ca_nhan(text, jsonb) from public, anon, authenticated;

-- ghi_nhat_ky: thân hàm bản 584 + bước che 592
create or replace function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
  -- 579 (PII-2, nhật ký)
  k_ca text[] := array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'];
  v_nk bigint; v_ca_moi jsonb; v_ca_cu jsonb; v_cot jsonb := '[]'::jsonb; v_ghi boolean := false;
  -- 584 (PII-3): nội dung thẻ do khách / nhân viên gõ
  k_nd text[] := array['tieu_de', 'mo_ta'];
  v_nd_moi jsonb; v_nd_cu jsonb; v_cot_nd jsonb := '[]'::jsonb; v_ghi_nd boolean := false;
  v_cot_che jsonb;
begin
  -- 579: bảng nhan_vien — 5 khoá cá nhân KHÔNG vào nhat_ky.truoc/sau (người có nhat_ky.xem đọc được) mà sang nhat_ky_ca_nhan (chỉ quản trị HST);
  -- nhat_ky giữ phần còn lại và (khi UPDATE đổi chúng) khoá cot_doi_ca_nhan = tên các cột đã đổi.
  if tg_table_name = 'nhan_vien' then
    v_ca_moi := (select coalesce(jsonb_object_agg(k, v_moi -> k), '{}'::jsonb) from unnest(k_ca) k where v_moi ? k);
    v_ca_cu  := (select coalesce(jsonb_object_agg(k, v_cu -> k), '{}'::jsonb) from unnest(k_ca) k where v_cu ? k);
    if tg_op = 'UPDATE' then
      v_cot := (select coalesce(jsonb_agg(k), '[]'::jsonb) from unnest(k_ca) k where (v_moi -> k) is distinct from (v_cu -> k));
    end if;
    v_moi := v_moi - k_ca;
    v_cu := v_cu - k_ca;
    if jsonb_array_length(v_cot) > 0 then v_moi := v_moi || jsonb_build_object('cot_doi_ca_nhan', v_cot); end if;
    v_ghi := tg_op <> 'UPDATE' or jsonb_array_length(v_cot) > 0;
  end if;
  -- 584: bảng ban_ghi — tieu_de / mo_ta (tên khách, SĐT… trong tiêu đề thẻ) KHÔNG vào nhat_ky.truoc/sau (ai có nhat_ky.xem đọc được) mà sang
  -- nhat_ky_ban_ghi_noi_dung (chỉ đọc qua lich_su_ban_ghi, đòi quyền xem thẻ); nhat_ky giữ phần còn lại + cot_doi_noi_dung = tên cột đã đổi.
  if tg_table_name = 'ban_ghi' then
    v_nd_moi := (select coalesce(jsonb_object_agg(k, v_moi -> k), '{}'::jsonb) from unnest(k_nd) k where v_moi ? k);
    v_nd_cu  := (select coalesce(jsonb_object_agg(k, v_cu -> k), '{}'::jsonb) from unnest(k_nd) k where v_cu ? k);
    v_cot_nd := (select coalesce(jsonb_agg(k), '[]'::jsonb) from unnest(k_nd) k
                 where case when tg_op = 'UPDATE' then (v_moi -> k) is distinct from (v_cu -> k) else (v_moi ->> k) is not null end);
    v_moi := v_moi - k_nd;
    v_cu := v_cu - k_nd;
    if jsonb_array_length(v_cot_nd) > 0 then v_moi := v_moi || jsonb_build_object('cot_doi_noi_dung', v_cot_nd); end if;
    v_ghi_nd := jsonb_array_length(v_cot_nd) > 0;
  end if;
  if tg_table_name in ('nhan_vien_rieng_tu', 'nguoi_phu_thuoc') then
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where k not in ('id', 'nhan_vien_id', 'he_sinh_thai_id', 'tao_luc')
        and (v_moi -> k) is distinct from coalesce(v_cu -> k, 'null'::jsonb)));
    v_cu := null;
  end if;
  -- 592 (K10): cột khai trong danh_muc_cot_ca_nhan (che_trong_nhat_ky) mà 579 / 584 chưa tách ra bảng hẹp thì bị che trong truoc / sau
  -- (K10-1) giá trị bị che thì truoc = sau = "[đã che]" — người đọc không biết cột nào đổi → ghi tên cột đã đổi vào cot_doi_ca_nhan (gộp với 579)
  if tg_op = 'UPDATE' then
    v_cot_che := (select coalesce(jsonb_agg(d.cot order by d.cot), '[]'::jsonb) from public.danh_muc_cot_ca_nhan d
                  where d.bang = tg_table_name and d.che_trong_nhat_ky and (v_moi -> d.cot) is distinct from (v_cu -> d.cot));
    if jsonb_array_length(v_cot_che) > 0 then
      v_moi := v_moi || jsonb_build_object('cot_doi_ca_nhan', coalesce(v_moi -> 'cot_doi_ca_nhan', '[]'::jsonb) || v_cot_che);
    end if;
  end if;
  v_moi := public.che_cot_ca_nhan(tg_table_name, v_moi);
  v_cu := public.che_cot_ca_nhan(tg_table_name, v_cu);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (
    auth.uid(), tg_table_name,
    coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id', (v_dong ->> 'vai_tro') || ':' || (v_dong ->> 'quyen'), v_dong ->> 'ma', ''),
    tg_op, v_cu, v_moi,
    case when tg_table_name = 'cong_ty' then (v_dong ->> 'id')::uuid else (v_dong ->> 'cong_ty_id')::uuid end,
    case when tg_table_name = 'nhan_vien' then (v_dong ->> 'id')::uuid else (v_dong ->> 'nhan_vien_id')::uuid end,
    coalesce((v_dong ->> 'he_sinh_thai_id')::uuid,
             (select c.he_sinh_thai_id from public.cong_ty c where c.id = (v_dong ->> 'cong_ty_id')::uuid)),
    nullif(current_setting('app.ly_do', true), '')
  ) returning id into v_nk;
  if v_ghi then
    insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, truoc, sau)
    values (v_nk, (v_dong ->> 'id')::uuid, (v_dong ->> 'he_sinh_thai_id')::uuid, nullif(v_ca_cu, '{}'::jsonb), nullif(v_ca_moi, '{}'::jsonb));
  end if;
  if v_ghi_nd then
    insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, doi_tac_id, luc, truoc, sau)
    values (v_nk, (v_dong ->> 'id')::uuid, (v_dong ->> 'doi_tac_id')::uuid, now(), nullif(v_nd_cu, '{}'::jsonb), nullif(v_nd_moi, '{}'::jsonb));
  end if;
  return null;
end $$;

-- create or replace giữ nguyên quyền cũ của ghi_nhat_ky (hàm trigger; 049 đã thu EXECUTE)

insert into public.schema_migrations (ten) values ('592_chan_du_lieu_ca_nhan');
commit;
