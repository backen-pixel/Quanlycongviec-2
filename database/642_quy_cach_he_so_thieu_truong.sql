-- 642: MẪU QUY CÁCH — CHẶN HỆ SỐ m dài / m² THIẾU TRƯỜNG A, B (đặc tả docs/modules/quy-cach-san-pham.md mục 7.1 LỆCH-3, tiêu chí QC-X2;
--   soát docs/soat/quy-cach-563.md N1). Ở 563, `(h ->> 'a') = any(v_so)` ra NULL khi thiếu a / b, mà CHECK coi NULL là đạt:
--   mẫu lưu được nhưng không bao giờ tính hệ số, không ai được báo.
--   quy_cach_mau_hop_le = thân 563 nguyên văn, chỉ bọc coalesce(…, false) cho hai nhánh m_dai và m2. Không hàm nào khác định nghĩa lại hàm này.
--   Quyền chạy giữ như 564 (create or replace không đổi quyền). Không nới, không siết quyền. Không đụng 5 hàm chung.
--   Mẫu sai đã lưu từ trước KHÔNG bị kiểm lại (CHECK chỉ chạy khi ghi): lần sửa mẫu tới sẽ bị đòi chọn đủ trường.
--   Hoàn tác: 642_quy_cach_he_so_thieu_truong_rollback.sql.
begin;

create or replace function public.quy_cach_mau_hop_le(p jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare t jsonb; v_ma text[] := '{}'; v_so text[] := '{}'; h jsonb;
begin
  if jsonb_typeof(p) <> 'object' or jsonb_typeof(p -> 'truong') <> 'array'
     or jsonb_array_length(p -> 'truong') not between 1 and 20 then return false; end if;
  for t in select * from jsonb_array_elements(p -> 'truong') loop
    if jsonb_typeof(t) <> 'object' or coalesce(t ->> 'ma', '') !~ '^[a-z0-9_]{1,30}$' or (t ->> 'ma') = any(v_ma)
       or length(trim(coalesce(t ->> 'nhan', ''))) not between 1 and 50
       or coalesce(t ->> 'kieu', '') not in ('so', 'chon', 'chu')
       or (t ? 'don_vi' and jsonb_typeof(t -> 'don_vi') not in ('string', 'null'))
       or length(t ->> 'don_vi') > 20
       or (t ? 'bat_buoc' and jsonb_typeof(t -> 'bat_buoc') not in ('boolean', 'null'))
       or (t ? 'cho_go_khac' and jsonb_typeof(t -> 'cho_go_khac') not in ('boolean', 'null')) then return false; end if;
    if t ? 'lua_chon' and jsonb_typeof(t -> 'lua_chon') <> 'null' then
      if jsonb_typeof(t -> 'lua_chon') <> 'array' or jsonb_array_length(t -> 'lua_chon') > 50
         or exists (select 1 from jsonb_array_elements(t -> 'lua_chon') l
                    where jsonb_typeof(l) <> 'string' or length(trim(l #>> '{}')) not between 1 and 100) then return false; end if;
    end if;
    if t ->> 'kieu' = 'chon' and coalesce(jsonb_array_length(case when jsonb_typeof(t -> 'lua_chon') = 'array' then t -> 'lua_chon' end), 0) = 0 then
      return false;
    end if;
    v_ma := v_ma || (t ->> 'ma');
    if t ->> 'kieu' = 'so' then v_so := v_so || (t ->> 'ma'); end if;
  end loop;
  h := coalesce(p -> 'he_so', '{"kieu": "cai"}');
  if jsonb_typeof(h) <> 'object' then return false; end if;
  return case coalesce(h ->> 'kieu', 'cai')
    when 'cai' then true
    when 'm_dai' then coalesce((h ->> 'a') = any(v_so), false)
    when 'm2' then coalesce((h ->> 'a') = any(v_so) and (h ->> 'b') = any(v_so) and (h ->> 'a') <> (h ->> 'b'), false)
    else false end;
end $$;

insert into public.schema_migrations (ten) values ('642_quy_cach_he_so_thieu_truong');
commit;
