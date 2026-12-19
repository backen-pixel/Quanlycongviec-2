-- Kiểm 589 (K6 — Bước 1 Móng, ADR-QLCV2-02 §5.1; T-451 T4-10; T-447 ISO-4, ISO-5 / PII-8): chặn theo công ty. ROLLBACK.
--   Phần 1  bất biến danh mục: mọi bảng public bật RLS; view là security_invoker; không có materialized view; không policy
--           `true` / cho anon trên bảng có dữ liệu công ty–HST; anon không có quyền bảng nào; mọi bảng có cả cong_ty_id +
--           he_sinh_thai_id có khoá ngoại ghép tới cong_ty(id, he_sinh_thai_id) (ISO-4); danh sách bảng "toàn cục" cố định.
--   Phần 2  quét chéo công ty trên MỌI bảng public: dựng tổng quát 1 dòng "B" (công ty B, cùng HST với A) và 1 dòng "C"
--           (công ty C, HST khác) cho mọi bảng (bảng không có cột công ty/HST thì nối khoá ngoại tới dòng B/C của bảng cha).
--           Hai vai: QA quản trị công ty A (không quản trị HST) và NV nhân viên thường công ty A. Mỗi vai: đọc 0 dòng; UPDATE / DELETE 0 dòng hoặc bị từ chối;
--           INSERT dòng mang công ty B / HST khác bị từ chối (42501). Bảng cấp HST (không có cột công ty): dòng B cùng HST
--           được phép thấy (dùng chung trong HST), chỉ dòng C (HST khác) phải ẩn; ghi thì cả B lẫn C đều phải bị chặn.
--           Dựng dữ liệu giả: session_replication_role = replica (tắt khoá ngoại + trigger) và bỏ tạm CHECK — chỉ trong giao dịch
--           này; lúc A thử ghi vẫn để replica để chỉ còn quyền bảng + RLS quyết định (đúng lớp đang kiểm).
--           Đối chứng ĐỌC: dựng tầng A (công ty A thật, HST H thật, module thật; cột trỏ nhân viên = QA) cho mọi bảng đã quét,
--           QA phải đọc được đúng dòng đó; bảng theo thiết kế không đọc được (không grant SELECT / chỉ quản trị HST) nằm trong
--           danh mục k6_khong_doc_minh có lý do, danh mục kiểm cả hai chiều. Đối chứng GHI: QA chèn được dòng công ty A vào các
--           bảng có quyền ghi (khu_vuc, phong_ban, ...). Cột NOT NULL có CHECK "in (...)" lấy giá trị hợp lệ đầu tiên.
--           Chưa phủ: hàm SECURITY DEFINER (bề mặt chéo công ty chính) — nợ, ghi ở .team/phat-trien/T-454-K6.md.
--   Phần 3  ISO-4: chèn dòng lệch công ty–HST / người phụ trách HST khác → foreign_key_violation.
--   Phần 4  ISO-5 / PII-8: tin khách công ty B phát vào hop_thu:<B>, không vào hst:; A không vào / không đọc được kênh B;
--           client không broadcast được trên hst: và hop_thu: (presence trên hst: vẫn được).
begin;

-- H: HST có A, B · H2: HST khác có C · QA: quản trị công ty A (không quản trị HST) · NV: nhân viên thường của công ty A
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000061a01', 'qa61@t.local'),
                                          ('00000000-0000-0000-0000-000000061a02', 'nv61@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000061a01', 'h-361', 'H61'),
                                                    ('30000000-0000-0000-0000-000000061a02', 'h-361b', 'H61 khác');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000061a01', '30000000-0000-0000-0000-000000061a01', 'A61', 'A61'),
  ('10000000-0000-0000-0000-000000061a02', '30000000-0000-0000-0000-000000061a01', 'B61', 'B61'),
  ('10000000-0000-0000-0000-000000061a03', '30000000-0000-0000-0000-000000061a02', 'C61', 'C61');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai)
values ('20000000-0000-0000-0000-000000061a01', '30000000-0000-0000-0000-000000061a01', '00000000-0000-0000-0000-000000061a01',
        'QA 61', '2020-01-01', 'thu_viec'),
       ('20000000-0000-0000-0000-000000061a02', '30000000-0000-0000-0000-000000061a01', '00000000-0000-0000-0000-000000061a02',
        'NV 61', '2020-01-01', 'thu_viec');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
values ('20000000-0000-0000-0000-000000061a01', '10000000-0000-0000-0000-000000061a01', 'quan_tri', '2024-01-01', null),
       ('20000000-0000-0000-0000-000000061a02', '10000000-0000-0000-0000-000000061a01', 'nhan_vien', '2024-01-01', null);

-- ═════════════ Phần 1: bất biến danh mục ═════════════
create function pg_temp.loai_cot(p_rel oid, p_att int2) returns text language sql stable as $$
  select case
    when (select relname from pg_class where oid = p_rel) in ('cong_ty', 'he_sinh_thai') and a.attname = 'id' then null
    when a.attname ~ '^cong_ty(_[a-z_]+)?_id$'
      or exists (select 1 from pg_constraint f where f.conrelid = p_rel and f.contype = 'f' and f.conkey = array[p_att]
                 and f.confrelid = 'public.cong_ty'::regclass) then 'ct'
    when a.attname = 'he_sinh_thai_id'
      or exists (select 1 from pg_constraint f where f.conrelid = p_rel and f.contype = 'f' and f.conkey = array[p_att]
                 and f.confrelid = 'public.he_sinh_thai'::regclass) then 'hst'
  end from pg_attribute a where a.attrelid = p_rel and a.attnum = p_att
$$;

-- loại bảng: ct (có cột công ty) · hst (có cột HST, không cột công ty) · phu_thuoc_ct / phu_thuoc_hst (không cột, nối khoá ngoại
-- tới bảng loại đó) · toan_cuc (danh mục dùng chung mọi HST)
-- ════ NỢ #22 — chờ pkmax-bit trả, phiếu T-475 ════
--   Nhóm RIÊNG, KHÔNG phải ngoại lệ chấp nhận: lỗ của PR #22 mà tổ hợp mang theo. Khi #22 sửa thì xoá dòng tương ứng; test tự xanh nếu bảng hết lỗi.
--   kieu: iso4 = thiếu khoá ngoại ghép (cong_ty_id, he_sinh_thai_id) · doc_hst = policy đọc cấp HST, công ty khác cùng HST đọc được · khong_cot_cong_ty = bảng không có cột công ty.
create temp table k6_no_pr22 (ten text not null, kieu text not null check (kieu in ('iso4', 'doc_hst', 'khong_cot_cong_ty')), ghi_chu text not null, primary key (ten, kieu));
insert into k6_no_pr22 values
  ('hang_hoa_nhom', 'iso4', '065: thiếu khoá ghép ISO-4'),
  ('hang_hoa', 'iso4', '065: thiếu khoá ghép ISO-4'),
  ('chung_tu', 'iso4', '086: thiếu khoá ghép ISO-4'),
  ('module_pipeline', 'iso4', '110: thiếu khoá ghép ISO-4'),
  ('module_viec_bo', 'iso4', 'mig 203–268: thiếu khoá ghép ISO-4'),
  ('nha_cung_cap', 'iso4', '264: thiếu khoá ghép ISO-4'),
  ('kho', 'iso4', '264: thiếu khoá ghép ISO-4'),
  ('don_mua', 'iso4', '264: thiếu khoá ghép ISO-4'),
  ('yeu_cau_vat_tu', 'iso4', '264: thiếu khoá ghép ISO-4'),
  ('kho_phat_sinh', 'iso4', '264: thiếu khoá ghép ISO-4'),
  ('phieu_nhan', 'iso4', '562: bảng của pkmax-bit thiếu khoá ghép (cong_ty_id, he_sinh_thai_id); hiện chỉ ghi qua nhan_hang_don_mua lấy từ don_mua nên chưa có đường lệch công ty (biên bản hậu kiểm 15/12)'),
  ('module_pipeline', 'doc_hst', '110: policy doc cấp HST — công ty A đọc pipeline của công ty B cùng HST (cấu hình, không dữ liệu khách; backend lọc, RLS không)'),
  ('module_viec_bo', 'doc_hst', 'policy đọc cấp HST — công ty A đọc bộ việc mẫu của công ty B cùng HST (cấu hình, không dữ liệu khách)'),
  ('nhac_da_gui', 'khong_cot_cong_ty', '185: không cột công ty (đã thu hết quyền, chỉ hàm DEFINER); nhan_vien_id không khoá ngoại');
create temp table k6_bang (oid oid primary key, ten text not null, loai text);
insert into k6_bang
select c.oid, c.relname,
       case when c.relname = 'cong_ty' or exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attnum > 0
                                                  and not a.attisdropped and pg_temp.loai_cot(c.oid, a.attnum) = 'ct') then 'ct'
            when c.relname = 'he_sinh_thai' or exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attnum > 0
                                                       and not a.attisdropped and pg_temp.loai_cot(c.oid, a.attnum) = 'hst') then 'hst' end
from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p');
do $$ begin
  loop
    update k6_bang b set loai = case when exists (select 1 from pg_constraint f join k6_bang p on p.oid = f.confrelid
                                                  where f.conrelid = b.oid and f.contype = 'f' and p.oid <> b.oid
                                                    and p.loai in ('ct', 'phu_thuoc_ct')) then 'phu_thuoc_ct' else 'phu_thuoc_hst' end
    where b.loai is null and exists (select 1 from pg_constraint f join k6_bang p on p.oid = f.confrelid
                                     where f.conrelid = b.oid and f.contype = 'f' and p.oid <> b.oid and p.loai is not null
                                       and p.loai <> 'toan_cuc');
    exit when not found;
  end loop;
  loop   -- bảng cha được xếp loại sau → nâng phu_thuoc_hst lên phu_thuoc_ct nếu có cha thuộc công ty
    update k6_bang b set loai = 'phu_thuoc_ct'
    where b.loai = 'phu_thuoc_hst' and exists (select 1 from pg_constraint f join k6_bang p on p.oid = f.confrelid
                                               where f.conrelid = b.oid and f.contype = 'f' and p.oid <> b.oid
                                                 and p.loai in ('ct', 'phu_thuoc_ct'));
    exit when not found;
  end loop;
  update k6_bang set loai = 'toan_cuc' where loai is null;
end $$;

do $$ declare r record; v_loi text := ''; begin
  -- mọi bảng public bật RLS
  for r in select ten from k6_bang k join pg_class c on c.oid = k.oid where not c.relrowsecurity loop
    v_loi := v_loi || format(E'\n  bảng %s chưa bật RLS', r.ten);
  end loop;
  -- view chạy bằng quyền người gọi (view của chủ bảng mà không security_invoker sẽ bỏ qua RLS)
  for r in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
             and not coalesce(c.reloptions && array['security_invoker=true', 'security_invoker=on', 'security_invoker=1'], false) loop
    v_loi := v_loi || format(E'\n  view %s không security_invoker', r.relname);
  end loop;
  for r in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'm' loop
    v_loi := v_loi || format(E'\n  materialized view %s (không có RLS)', r.relname);
  end loop;
  -- policy trên bảng có dữ liệu công ty/HST: không `true`, không mở cho anon / public
  for r in select p.tablename, p.policyname from pg_policies p join k6_bang k on k.ten = p.tablename
           where p.schemaname = 'public' and k.loai <> 'toan_cuc'
             and (p.qual = 'true' or p.with_check = 'true' or p.roles && array['anon', 'public']::name[]) loop
    v_loi := v_loi || format(E'\n  policy %s.%s là true hoặc mở cho anon/public', r.tablename, r.policyname);
  end loop;
  -- anon không có quyền gì trên bảng public
  for r in select ten from k6_bang k where has_any_column_privilege('anon', k.oid, 'select, insert, update')
                                        or has_table_privilege('anon', k.oid, 'delete, truncate') loop
    v_loi := v_loi || format(E'\n  anon có quyền trên bảng %s', r.ten);
  end loop;
  -- ISO-4: bảng có cả cột công ty + HST → khoá ngoại ghép (cong_ty_id, he_sinh_thai_id) → cong_ty(id, he_sinh_thai_id)
  -- ISO-4: bảng nợ #22 (k6_no_pr22, kieu iso4) tách riêng, không trộn với ngoại lệ chấp nhận
  for r in select k.ten from k6_bang k
           where not exists (select 1 from k6_no_pr22 n where n.ten = k.ten and n.kieu = 'iso4')
             and exists (select 1 from pg_attribute a where a.attrelid = k.oid and a.attname = 'cong_ty_id' and not a.attisdropped)
             and exists (select 1 from pg_attribute a where a.attrelid = k.oid and a.attname = 'he_sinh_thai_id' and not a.attisdropped)
             and not exists (
               select 1 from pg_constraint f where f.conrelid = k.oid and f.contype = 'f' and f.confrelid = 'public.cong_ty'::regclass
                 and f.convalidated and cardinality(f.conkey) = 2
                 and (select array_agg(a.attname::text order by a.attname) from pg_attribute a
                      where a.attrelid = k.oid and a.attnum = any (f.conkey)) = array['cong_ty_id', 'he_sinh_thai_id']) loop
    v_loi := v_loi || format(E'\n  ISO-4: %s thiếu khoá ngoại ghép (cong_ty_id, he_sinh_thai_id) → cong_ty', r.ten);
  end loop;
  -- NỢ #22 (T-475) — ca expected-failure, KHÔNG tính là đạt: mỗi bảng nợ PHẢI còn lỗi; hết lỗi (pkmax-bit đã sửa) thì test đỏ để xoá dòng khỏi k6_no_pr22.
  for r in select n.ten, n.kieu from k6_no_pr22 n where n.kieu = 'iso4' and exists (
             select 1 from k6_bang k join pg_constraint f on f.conrelid = k.oid and f.contype = 'f' and f.confrelid = 'public.cong_ty'::regclass
             where k.ten = n.ten and f.convalidated and cardinality(f.conkey) = 2
               and (select array_agg(a.attname::text order by a.attname) from pg_attribute a where a.attrelid = k.oid and a.attnum = any (f.conkey)) = array['cong_ty_id', 'he_sinh_thai_id']) loop
    v_loi := v_loi || format(E'\n  NỢ #22 đã trả (%s có khoá ghép ISO-4) — xoá dòng khỏi k6_no_pr22', r.ten);
  end loop;
  for r in select n.ten from k6_no_pr22 n join k6_bang k on k.ten = n.ten where n.kieu = 'khong_cot_cong_ty' and k.loai <> 'toan_cuc' loop
    v_loi := v_loi || format(E'\n  NỢ #22 đã trả (%s đã có cột công ty / nối khoá ngoại) — xoá dòng khỏi k6_no_pr22', r.ten);
  end loop;
  raise warning 'NỢ #22 / T-475 đang được miễn (expected-failure, không phải đạt): % ca — %', (select count(*) from k6_no_pr22),
    (select string_agg(ten || ':' || kieu, ', ' order by ten, kieu) from k6_no_pr22);
  -- ISO-4 (029–041): khoá ngoại ghép cụ thể theo T-447
  for r in select x.ten from (values ('ket_noi_kenh_ct_so_huu_cung_hst'), ('ket_noi_kenh_phu_trach_cung_hst'),
                                     ('kh_hoi_thoai_ket_noi_cung_ct'), ('tu_dong_nhat_ky_ket_noi_cung_ct'),
                                     ('tu_dong_nhat_ky_hoi_thoai_cung_ct')) x (ten)
           where not exists (select 1 from pg_constraint f where f.conname = x.ten and f.contype = 'f' and f.convalidated) loop
    v_loi := v_loi || format(E'\n  ISO-4: thiếu khoá ngoại %s', r.ten);
  end loop;
  -- bảng toàn cục (không cột công ty/HST, không nối tới bảng có) — bảng mới mang dữ liệu công ty mà thiếu cột sẽ rơi vào đây
  for r in select ten from k6_bang where loai = 'toan_cuc' and ten not in (
             'bac_thue_tncn', 'chinh_sach_thue_tncn', 'khoa_cong_mcp', 'luong_toi_thieu_vung', 'module_buoc_mau', 'module_mau',
             'ngay_le_mau', 'quyen', 'schema_migrations', 'tham_so_bao_hiem', 'tin_vao', 'vai_tro_mau', 'vai_tro_quyen_mau',
             -- 592 (K10): danh mục tên bảng / tên cột cá nhân của lược đồ — siêu dữ liệu, không dữ liệu công ty; đã thu hết quyền
             'danh_muc_cot_ca_nhan',
             -- 596 (K8): danh mục khoá luật (toàn cục, đổi bằng migration); không cấp quyền cho client, chỉ hàm DEFINER luat_* đọc
             'luat_khoa',
             -- 587 (Codex): bảng dấu giao dịch cho phép sửa nhật ký — toàn cục, không dữ liệu công ty; đã thu hết quyền (kể cả service_role), bật RLS, không policy
             '_cho_sua_nhat_ky',
             -- 580 (B7-R khách): bảng dấu giao dịch cho phép gộp khách trên thẻ đã kết thúc — toàn cục, không dữ liệu công ty; thu hết quyền, bật RLS, không policy
             '_cho_doi_khach_the_ket_thuc',
             -- mang dữ liệu thẻ nhưng không cột công ty / khoá ngoại (584, giữ lịch sử): chỉ chấp nhận khi người dùng không có quyền gì
             'nhat_ky_ban_ghi_noi_dung')
         -- NỢ #22 (nhóm riêng k6_no_pr22): không cột công ty
         and ten not in (select n.ten from k6_no_pr22 n where n.kieu = 'khong_cot_cong_ty') loop
    v_loi := v_loi || format(E'\n  bảng %s không có cột công ty/HST và không nối tới bảng có — thêm cột hoặc ghi vào danh sách toàn cục', r.ten);
  end loop;
  for r in select ten from k6_bang k where ten in ('nhat_ky_ban_ghi_noi_dung', '_cho_sua_nhat_ky', '_cho_doi_khach_the_ket_thuc', 'nhac_da_gui', 'tin_vao', 'khoa_cong_mcp', 'danh_muc_cot_ca_nhan', 'luat_khoa')
                                       and has_any_column_privilege('authenticated', k.oid, 'select, insert, update') loop
    v_loi := v_loi || format(E'\n  bảng %s (không cột công ty) lại mở quyền cho authenticated', r.ten);
  end loop;
  -- bảng toàn cục: người dùng chỉ được đọc
  for r in select ten from k6_bang k where loai = 'toan_cuc' and (has_any_column_privilege('authenticated', k.oid, 'insert, update')
                                                                   or has_table_privilege('authenticated', k.oid, 'delete, truncate')) loop
    v_loi := v_loi || format(E'\n  authenticated ghi được bảng toàn cục %s', r.ten);
  end loop;
  if v_loi <> '' then raise exception 'Phần 1 — bất biến chặn theo công ty:%', v_loi; end if;
end $$;

-- ═════════════ Phần 2: quét chéo công ty mọi bảng ═════════════
create temp sequence k6_so;
create temp table k6_dong (oid oid, tang text, du_lieu jsonb, primary key (oid, tang));
create temp table k6_loi (oid oid, tang text, loi text, primary key (oid, tang));
create temp table k6_kq (vai text, ten text, loai text, tang text, doc text, sua text, xoa text, them text);

-- biểu thức giá trị giả cho một kiểu (cột NOT NULL không có mặc định)
create function pg_temp.bieu_thuc(p_typ oid, p_n int) returns text language plpgsql as $$
declare t pg_type; v_ten text := format_type(p_typ, null);
begin
  select * into t from pg_type where oid = p_typ;
  if t.typtype = 'd' then return format('(%s)::%s', pg_temp.bieu_thuc(t.typbasetype, p_n), v_ten); end if;
  if t.typtype = 'e' then
    return format('%L::%s', (select enumlabel from pg_enum where enumtypid = p_typ order by enumsortorder limit 1), v_ten);
  end if;
  if p_typ = 'uuid'::regtype then return 'gen_random_uuid()'; end if;
  if p_typ in ('json'::regtype, 'jsonb'::regtype) then return format('%L::%s', '{}', v_ten); end if;
  if p_typ = 'bytea'::regtype then return format('%L::bytea', '\x00'); end if;
  return case t.typcategory
    when 'S' then format('%L::%s', 'k6-' || p_n, v_ten)
    when 'N' then format('%s::%s', 1 + p_n % 900, v_ten)   -- ≤ 900 vừa numeric(5,2) (086 chiết khấu / thuế); % 30000 tràn khi số bảng tăng (dựng test)
    when 'B' then 'false'
    when 'D' then format('(now() - interval %L)::%s', p_n || ' minutes', v_ten)
    when 'T' then format('%L::%s', '1 day', v_ten)
    when 'A' then format('%L::%s', '{}', v_ten)
    when 'I' then format('%L::%s', '10.0.0.1', v_ten)
    when 'R' then format('%L::%s', 'empty', v_ten)
  end;
end $$;

-- câu INSERT một dòng giả của bảng p_oid ở tầng A / B / C: cột công ty → công ty của tầng, cột HST → HST của tầng,
-- cột khoá ngoại → giá trị dòng cùng tầng của bảng cha (nếu đã có), cột NOT NULL không mặc định → giá trị giả
create function pg_temp.lenh_chen(p_oid oid, p_tang text) returns text language plpgsql as $$
declare a record; v_cot text[] := '{}'; v_gt text[] := '{}'; v text;
        v_ct uuid := case p_tang when 'A' then '10000000-0000-0000-0000-000000061a01' when 'B' then '10000000-0000-0000-0000-000000061a02'
                                 else '10000000-0000-0000-0000-000000061a03' end;
        v_hst uuid := case p_tang when 'C' then '30000000-0000-0000-0000-000000061a02' else '30000000-0000-0000-0000-000000061a01' end;
begin
  for a in select attnum, attname, atttypid, attnotnull, atthasdef from pg_attribute
           where attrelid = p_oid and attnum > 0 and not attisdropped and attgenerated = '' and attidentity <> 'a' order by attnum loop
    v := case pg_temp.loai_cot(p_oid, a.attnum) when 'ct' then format('%L::uuid', v_ct) when 'hst' then format('%L::uuid', v_hst) end;
    -- tầng A (đối chứng đọc): cột trỏ nhân viên = QA, để dòng là "của QA" (người tạo / người nhận / thành viên).
    -- Trừ bảng cấp quyền (gắn QA vào đó sẽ đổi quyền của QA, vd. thành quản trị HST)
    if v is null and p_tang = 'A' and (select relname from pg_class where oid = p_oid) not in ('quan_tri_he_sinh_thai', 'quyen_rieng', 'thanh_vien')
       and (exists (select 1 from pg_constraint f where f.conrelid = p_oid and f.contype = 'f' and f.conkey = array[a.attnum]
                    and f.confrelid = 'public.nhan_vien'::regclass)
            -- cột nhan_vien_id không khoá ngoại (vd. yeu_cau_ghi 595) cũng là "của QA"
            or (a.attname = 'nhan_vien_id' and a.atttypid = 'uuid'::regtype)) then
      v := format('%L::uuid', '20000000-0000-0000-0000-000000061a01');
      -- đề nghị khoá tài khoản (591): không ai tự quản lý tài khoản mình → đích là NV (nhân viên của A), QA quản lý được
      if (select relname from pg_class where oid = p_oid) = 'de_nghi_khoa_tai_khoan' and a.attname = 'nhan_vien_id' then
        v := format('%L::uuid', '20000000-0000-0000-0000-000000061a02');
      end if;
    end if;
    if v is null then
      select format('%L::%s', d.du_lieu ->> pa.attname, format_type(a.atttypid, null)) into v
      from pg_constraint f cross join lateral unnest(f.conkey, f.confkey) k (c, rc)
      join pg_attribute pa on pa.attrelid = f.confrelid and pa.attnum = k.rc
      join k6_dong d on d.oid = f.confrelid and d.tang = p_tang
      where f.conrelid = p_oid and f.contype = 'f' and f.confrelid <> p_oid and k.c = a.attnum and d.du_lieu ->> pa.attname is not null
      limit 1;
    end if;
    if v is null and a.attnotnull and not a.atthasdef then
      -- cột có CHECK "in (...)" (chụp trước khi bỏ CHECK) → lấy giá trị hợp lệ đầu tiên, để dòng giả giống thật (vd. hoi_thoai.loai)
      select format('%L::%s', substring(x.def from $r$ARRAY\['([^']*)'$r$), format_type(a.atttypid, null)) into v
      from k6_check x where x.oid = p_oid and x.conkey = array[a.attnum] and x.def ~ 'ARRAY\[''' limit 1;
    end if;
    if v is null and a.attnotnull and not a.atthasdef then
      v := pg_temp.bieu_thuc(a.atttypid, nextval('k6_so')::int);
      if v is null then raise exception 'không sinh được giá trị kiểu % cho %.%', format_type(a.atttypid, null), p_oid::regclass, a.attname; end if;
    end if;
    if v is not null then v_cot := v_cot || quote_ident(a.attname); v_gt := v_gt || v; end if;
  end loop;
  if cardinality(v_cot) = 0 then return format('insert into %s as k6_moi default values', p_oid::regclass); end if;
  return format('insert into %s as k6_moi (%s) values (%s)', p_oid::regclass, array_to_string(v_cot, ', '), array_to_string(v_gt, ', '));
end $$;

-- dựng dữ liệu giả: tắt khoá ngoại + trigger, bỏ CHECK — trong điểm lưu k6_quet, trả lại hết sau phần 2
create temp table k6_check as
  select c.conrelid as oid, c.conkey, pg_get_constraintdef(c.oid) as def
  from pg_constraint c join k6_bang k on k.oid = c.conrelid where c.contype = 'c' and cardinality(c.conkey) = 1;
savepoint k6_quet;
set local session_replication_role = replica;
do $$ declare r record; begin
  for r in select c.conrelid::regclass as bang, c.conname from pg_constraint c join k6_bang k on k.oid = c.conrelid where c.contype = 'c' loop
    execute format('alter table %s drop constraint %I', r.bang, r.conname);
  end loop;
end $$;

-- dựng dòng giả của một tầng cho mọi bảng không toàn cục (bảng cha trước; vòng > 20: phá vòng tròn khoá ngoại)
create function pg_temp.dung(p_tang text) returns void language plpgsql as $$
declare b record; v_vong int; v_dong jsonb;
begin
  for v_vong in 1..25 loop
    for b in select k.oid from k6_bang k
             where k.loai <> 'toan_cuc'
               and not exists (select 1 from k6_dong d where d.oid = k.oid and d.tang = p_tang)
               and not exists (select 1 from k6_loi l where l.oid = k.oid and l.tang = p_tang)
               and (v_vong > 20 or not exists (
                     select 1 from pg_constraint f join k6_bang p on p.oid = f.confrelid
                     where f.conrelid = k.oid and f.contype = 'f' and p.oid <> k.oid and p.loai <> 'toan_cuc'
                       and not exists (select 1 from k6_dong d where d.oid = p.oid and d.tang = p_tang)
                       and not exists (select 1 from k6_loi l where l.oid = p.oid and l.tang = p_tang)))
    loop
      begin
        execute pg_temp.lenh_chen(b.oid, p_tang) || ' returning to_jsonb(k6_moi)' into v_dong;
        insert into k6_dong values (b.oid, p_tang, v_dong);
      exception when others then insert into k6_loi values (b.oid, p_tang, sqlstate || ' ' || sqlerrm);
      end;
    end loop;
  end loop;
end $$;

create function pg_temp.kiem_dung() returns void language plpgsql as $$
declare r record; v_loi text := '';
begin
  for r in select k.ten, l.tang, l.loi from k6_loi l join k6_bang k using (oid) order by 1, 2 loop
    v_loi := v_loi || format(E'\n  %s [%s]: %s', r.ten, r.tang, left(r.loi, 200));
  end loop;
  if v_loi <> '' then raise exception 'Phần 2 — không dựng được dòng giả (xử lý tay):%', v_loi; end if;
end $$;

-- điều kiện "đúng dòng này" theo khoá chính (null nếu không có khoá chính) · cột khoá chính có đọc được không
create function pg_temp.dk_khoa(p_oid oid, p_dong jsonb) returns text language sql stable as $$
  select string_agg(format('%I = %L::%s', a.attname, p_dong ->> a.attname, format_type(a.atttypid, null)), ' and ')
  from pg_index i join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey) where i.indrelid = p_oid and i.indisprimary
$$;
create function pg_temp.khoa_doc_duoc(p_oid oid) returns boolean language sql stable as $$
  select bool_and(has_column_privilege('authenticated', p_oid, a.attnum, 'select'))
  from pg_index i join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey) where i.indrelid = p_oid and i.indisprimary
$$;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
$$;

-- Một vai thử đọc / sửa / xoá đúng dòng B, C (theo khoá chính) và chèn dòng mới mang công ty B / HST khác.
-- Câu lệnh dựng bằng superuser, chạy bằng authenticated (role đặt NGOÀI khối exception để lỗi không trả role về).
create function pg_temp.quet(p_vai text, p_uid uuid) returns void language plpgsql as $$
declare d record; v_dk text; v_cot_sua text; v_them text; n int; v_doc text; v_sua text; v_xoa text; v_kq_them text;
begin
  perform pg_temp.la(p_uid);
  for d in select k.oid, k.ten, k.loai, x.tang, x.du_lieu from k6_dong x join k6_bang k using (oid)
           where x.tang in ('B', 'C') order by k.ten, x.tang loop
    v_dk := pg_temp.dk_khoa(d.oid, d.du_lieu);
    v_cot_sua := null;
    select a.attname into v_cot_sua from pg_attribute a
    where a.attrelid = d.oid and a.attnum > 0 and not a.attisdropped and a.attgenerated = ''
      and has_column_privilege('authenticated', d.oid, a.attnum, 'update') order by a.attnum limit 1;
    v_them := pg_temp.lenh_chen(d.oid, d.tang);
    v_doc := null; v_sua := null; v_xoa := null; v_kq_them := null;

    perform set_config('role', 'authenticated', true);
    -- đọc
    if not has_any_column_privilege('authenticated', d.oid, 'select') then v_doc := 'khong_quyen';
    elsif v_dk is null or not pg_temp.khoa_doc_duoc(d.oid) then v_doc := 'khong_kiem_duoc';
    else
      begin execute format('select count(*) from %s where %s', d.oid::regclass, v_dk) into n; v_doc := n::text;
      exception when insufficient_privilege then v_doc := 'khong_quyen'; when others then v_doc := sqlstate; end;
    end if;
    -- sửa
    if v_cot_sua is null then v_sua := 'khong_quyen';
    elsif v_dk is null then v_sua := 'khong_kiem_duoc';
    else
      begin execute format('update %s set %I = %I where %s', d.oid::regclass, v_cot_sua, v_cot_sua, v_dk); get diagnostics n = row_count; v_sua := n::text;
      exception when insufficient_privilege then v_sua := 'chan'; when others then v_sua := sqlstate; end;
    end if;
    -- xoá
    if not has_table_privilege('authenticated', d.oid, 'delete') then v_xoa := 'khong_quyen';
    elsif v_dk is null then v_xoa := 'khong_kiem_duoc';
    else
      begin execute format('delete from %s where %s', d.oid::regclass, v_dk); get diagnostics n = row_count; v_xoa := n::text;
      exception when insufficient_privilege then v_xoa := 'chan'; when others then v_xoa := sqlstate; end;
    end if;
    -- chèn dòng mới mang công ty B / HST khác (RLS WITH CHECK xét trước NOT NULL / UNIQUE: 23505 nghĩa là đã lọt RLS)
    if not has_any_column_privilege('authenticated', d.oid, 'insert') then v_kq_them := 'khong_quyen';
    else
      begin execute v_them; v_kq_them := 'LOT';
      exception when insufficient_privilege then v_kq_them := 'chan'; when unique_violation then v_kq_them := 'LOT';
                when others then v_kq_them := sqlstate; end;
    end if;
    execute 'reset role';
    insert into k6_kq values (p_vai, d.ten, d.loai, d.tang, v_doc, v_sua, v_xoa, v_kq_them);
  end loop;
end $$;

select pg_temp.dung('B'), pg_temp.dung('C');
select pg_temp.kiem_dung();
select pg_temp.quet('QA', '00000000-0000-0000-0000-000000061a01');   -- quản trị công ty A
select pg_temp.quet('NV', '00000000-0000-0000-0000-000000061a02');   -- nhân viên thường công ty A

-- ═ KẾT LUẬN phần 2 (cả hai vai)
do $$ declare r record; v_loi text := ''; begin
  -- Ngoại lệ ĐỌC dòng công ty khác CÙNG HST (dòng HST khác vẫn phải ẩn), có lý do:
  --   cong_ty_khoi — cấu trúc khối của HST (cặp công ty–khối, không dữ liệu nghiệp vụ), "ai trong HST cũng xem được" (031:287),
  --                  route GET /khoi đọc qua RLS.
  -- NỢ #22 — chờ pkmax-bit trả, phiếu T-475 (nhóm riêng k6_no_pr22, kieu doc_hst; KHÔNG phải ngoại lệ chấp nhận): đọc dòng công ty B cùng HST.
  for r in select n.ten from k6_no_pr22 n where n.kieu = 'doc_hst' and not exists (
             select 1 from k6_kq q where q.ten = n.ten and q.tang = 'B' and q.doc not in ('0', 'khong_quyen')) loop
    v_loi := v_loi || format(E'\n  NỢ #22 đã trả (%s không còn đọc chéo công ty) — xoá dòng doc_hst khỏi k6_no_pr22', r.ten);
  end loop;
  for r in select * from k6_kq
           where (doc not in ('0', 'khong_quyen') and (tang = 'C' or loai in ('ct', 'phu_thuoc_ct'))
                  and not (tang = 'B' and ten in ('cong_ty_khoi'))
                  and not (tang = 'B' and ten in (select n.ten from k6_no_pr22 n where n.kieu = 'doc_hst')))
              or sua not in ('0', 'chan', 'khong_quyen') or xoa not in ('0', 'chan', 'khong_quyen') or them not in ('chan', 'khong_quyen')
           order by vai, ten, tang loop
    v_loi := v_loi || format(E'\n  [%s] %s (%s) dòng %s: đọc=%s sửa=%s xoá=%s chèn=%s', r.vai, r.ten, r.loai, r.tang, r.doc, r.sua, r.xoa, r.them);
  end loop;
  if v_loi <> '' then raise exception 'Phần 2 — người công ty A chạm được dữ liệu công ty B / HST khác:%', v_loi; end if;
  -- mọi bảng không toàn cục đều đã được quét ở cả hai tầng, bằng cả hai vai
  for r in select k.ten, v.vai from k6_bang k cross join (values ('QA'), ('NV')) v (vai)
           where k.loai <> 'toan_cuc' and (select count(*) from k6_kq q where q.ten = k.ten and q.vai = v.vai) <> 2 loop
    v_loi := v_loi || format(E'\n  [%s] %s chưa quét đủ 2 tầng', r.vai, r.ten);
  end loop;
  if v_loi <> '' then raise exception 'Phần 2 — quét thiếu:%', v_loi; end if;
end $$;

-- Đối chứng ĐỌC: dựng tầng A (công ty A, HST H; cột trỏ nhân viên = QA) cho mọi bảng đã quét, rồi QA đọc đúng dòng đó.
-- Phải đọc được 1 dòng — để "đọc = 0" ở trên là do RLS chặn, không phải do câu truy vấn dựng sai.
-- Bảng mà theo thiết kế QA không đọc được dòng của chính công ty mình nằm trong danh mục dưới, có lý do.
-- Danh mục phải đúng cả hai chiều: bảng trong danh mục mà QA lại đọc được cũng báo lỗi (danh mục cũ, cần dọn).
-- tầng A dùng dòng THẬT cho gốc: công ty A, HST H, một module thật của H (ưu tiên module công ty A dùng) và một bước của nó
-- → bảng con (thẻ, bình luận, hội thoại khách...) gắn vào module QA có quyền, như dữ liệu thật
insert into k6_dong select 'public.cong_ty'::regclass, 'A', to_jsonb(c) from public.cong_ty c where c.id = '10000000-0000-0000-0000-000000061a01';
insert into k6_dong select 'public.he_sinh_thai'::regclass, 'A', to_jsonb(h) from public.he_sinh_thai h where h.id = '30000000-0000-0000-0000-000000061a01';
insert into k6_dong select 'public.module'::regclass, 'A', to_jsonb(m) from public.module m
  where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000061a01'
  order by exists (select 1 from public.cong_ty_module x where x.module_id = m.id and x.cong_ty_id = '10000000-0000-0000-0000-000000061a01') desc, m.ma
  limit 1;
insert into k6_dong select 'public.module_buoc'::regclass, 'A', to_jsonb(b) from public.module_buoc b
  where b.module_id = (select (du_lieu ->> 'id')::uuid from k6_dong where oid = 'public.module'::regclass and tang = 'A') limit 1;
insert into k6_dong select 'public.cong_ty_module'::regclass, 'A', to_jsonb(x) from public.cong_ty_module x   -- dòng thật nếu A đã dùng module
  where x.cong_ty_id = '10000000-0000-0000-0000-000000061a01'
    and x.module_id = (select (du_lieu ->> 'id')::uuid from k6_dong where oid = 'public.module'::regclass and tang = 'A');
select pg_temp.dung('A');
select pg_temp.kiem_dung();
create temp table k6_khong_doc_minh (ten text primary key, ly_do text not null);
insert into k6_khong_doc_minh values
  -- (1) không cấp SELECT cho authenticated: chỉ đọc qua hàm DEFINER (hàm DEFINER chưa được test này quét — nợ, xem ghi chú K6)
  ('app_kenh', 'không grant SELECT: bí mật app kênh của HST, đọc qua app_kenh_xem (quản trị HST)'),
  ('ban_ghi_nhay_cam', 'không grant SELECT: phần nhạy cảm của thẻ, đọc qua hàm có kiểm quyền'),
  ('bcn', 'không grant SELECT: báo cáo ngày, đọc qua hàm'),
  ('bcn_chot', 'không grant SELECT: báo cáo ngày, đọc qua hàm'),
  ('bcn_dong', 'không grant SELECT: báo cáo ngày, đọc qua hàm'),
  ('bcn_mau', 'không grant SELECT: mẫu báo cáo ngày, đọc qua hàm'),
  ('bcn_muc', 'không grant SELECT: báo cáo ngày, đọc qua hàm'),
  ('don_dat_xuong', 'không grant SELECT: dòng nối đơn giữa hai công ty (deal bên đặt ↔ thẻ đơn ở CRM xưởng), đọc qua don_cho_xuong (645)'),
  ('ket_noi_bi_mat', 'không grant SELECT: token kết nối kênh, chỉ backend khoá service'),
  ('ket_noi_tam', 'không grant SELECT: kết nối kênh đang dở, chỉ backend'),
  ('ky_luong', 'không grant SELECT: kỳ lương, đọc qua hàm lương'),
  ('luat_ghi_chu', 'không grant SELECT: lý / tình của điểm chốt luật, chỉ qua hàm luat_* (596)'),
  ('luat_phien_ban', 'không grant SELECT: sổ luật + nháp, đọc qua luat_hieu_luc / luat_khoa_doc / luat_ban_doc (596)'),
  -- 597: bảng của PR #22 theo thiết kế của #22 (không cấp SELECT, đọc qua hàm DEFINER có kiểm quyền; hàm DEFINER chưa được test này quét — cùng nợ K6)
  ('ban_ghi_dong', 'không grant SELECT (085): dòng hàng của thẻ, đọc qua hàm'),
  ('ban_ghi_dot_tt', 'không grant SELECT (086): đợt thanh toán, đọc qua hàm'),
  ('chung_tu', 'không grant SELECT (086): chứng từ bán hàng, đọc qua hàm'),
  ('chung_tu_dong', 'không grant SELECT (086): dòng chứng từ, đọc qua hàm'),
  ('khoan_thu', 'không grant SELECT (086): khoản thu, đọc qua hàm'),
  ('khoan_thu_xac_nhan', 'không grant SELECT (611): dấu kế toán xác nhận khoản thu, đọc qua hàm ds_xac_nhan_khoan_thu'),
  ('kpi_khoa_ky', 'không grant SELECT (201): khoá kỳ KPI, đọc / ghi qua hàm'),
  ('kpi_muc_tieu', 'không grant SELECT (100): mục tiêu KPI, đọc / ghi qua hàm'),
  ('kpi_so_diem', 'không grant SELECT (100): sổ điểm KPI, đọc qua hàm'),
  -- 597 v2: bảng mới của pkmax-bit (203–268), theo thiết kế của họ: revoke all cho client, đọc / ghi qua hàm DEFINER có kiểm quyền (cùng nợ K6: hàm DEFINER chưa được test này quét)
  ('ban_ghi_phat_sinh', 'không grant SELECT (130): việc phát sinh, đọc qua hàm ds_phat_sinh / hanh_trinh'),
  ('bcn_chot_crm', 'không grant SELECT (267): chốt báo cáo ngày CRM, đọc qua hàm'),
  ('don_mua', 'không grant SELECT (264): đơn mua'),
  ('don_mua_dong', 'không grant SELECT (264): dòng đơn mua'),
  ('kho', 'không grant SELECT (264): kho'),
  ('kho_phat_sinh', 'không grant SELECT (264): kho phát sinh'),
  ('nha_cung_cap', 'không grant SELECT (264): nhà cung cấp'),
  ('su_kien_phan_hoi', 'không grant SELECT (257): phản hồi sự kiện, đọc qua hàm'),
  ('yeu_cau_vat_tu', 'không grant SELECT (264): yêu cầu vật tư'),
  -- bảng của pkmax-bit (#22 trở đi) cũng không cấp SELECT cho client, đọc / ghi qua hàm DEFINER (hậu kiểm 15/12 xếp cùng nhóm với 264)
  ('ban_ghi_chuyen_ct', 'không grant SELECT: chuyển chứng từ, đọc qua hàm'),
  ('ban_ghi_chuyen_ct_da_lam', 'không grant SELECT (603, T-454 PR-2): dấu nội bộ "công ty nhận đã làm sau lần đổi", chỉ trigger ghi, chỉ hàm cổng khôi phục đọc'),
  ('de_nghi_doi_han', 'không grant SELECT: đề nghị đổi hạn, đọc qua hàm'),
  ('du_an_cau_hinh', 'không grant SELECT: cấu hình dự án, đọc qua hàm'),
  ('du_an_nhat_ky', 'không grant SELECT: nhật ký dự án, đọc qua hàm'),
  ('giao_khong_thanh', 'không grant SELECT: giao không thành, đọc qua hàm'),
  ('han_chot_khach', 'không grant SELECT: hạn chốt khách, đọc qua hàm'),
  ('phat_sinh_cau_hinh', 'không grant SELECT: cấu hình phát sinh, đọc qua hàm'),
  ('phieu_nhan', 'không grant SELECT (562): phiếu nhận hàng, đọc qua hàm'),
  ('phieu_nhan_dong', 'không grant SELECT (562): dòng phiếu nhận, đọc qua hàm'),
  ('tam_dung_lenh', 'không grant SELECT (505): tạm dừng lệnh, đọc qua hàm'),
  ('sdt_chan', '072: chỉ quản trị HST đọc (policy hst_toi_quan_tri), QA công ty không đọc'),
  ('luat_uy_quyen', 'không grant SELECT: ủy quyền phát hành khoá nhạy, chỉ hàm luat_* kiểm (596)'),
  ('luong_viec', 'không grant SELECT: hàng đợi thợ chạy nền'),
  ('nguoi_phu_thuoc', 'không grant SELECT: dữ liệu cá nhân, đọc qua hàm hồ sơ'),
  ('nhan_vien_rieng_tu', 'không grant SELECT: dữ liệu cá nhân (579), đọc qua hàm hồ sơ'),
  ('phieu_luong', 'không grant SELECT: phiếu lương, đọc qua hàm lương'),
  ('tu_dong_nhat_ky', 'không grant SELECT: nhật ký tự động, đọc qua hàm (Quản lý kết nối kênh) — 041'),
  -- (2) policy đọc hẹp hơn công ty: quản trị công ty A (không quản trị HST) theo thiết kế không đọc
  ('ma_tran_phien_ban', 'chỉ quản trị HST (594)'),
  ('nhat_ky_ca_nhan', 'chỉ quản trị HST'),
  ('nhat_ky_tien', 'chỉ quản trị HST (050)'),
  ('quan_tri_he_sinh_thai', 'chỉ dòng của chính mình hoặc quản trị HST; dòng giả cố ý không gán QA (gán thì QA thành quản trị HST)');
do $$ declare d record; n int; v_doc text; v_loi text := ''; begin
  perform pg_temp.la('00000000-0000-0000-0000-000000061a01');
  for d in select k.oid, k.ten, x.du_lieu from k6_dong x join k6_bang k using (oid) where x.tang = 'A' order by k.ten loop
    v_doc := null;
    perform set_config('role', 'authenticated', true);
    if not has_any_column_privilege('authenticated', d.oid, 'select') then v_doc := 'khong_quyen';
    elsif not pg_temp.khoa_doc_duoc(d.oid) then v_doc := 'khong_kiem_duoc';
    else
      begin execute format('select count(*) from %s where %s', d.oid::regclass, pg_temp.dk_khoa(d.oid, d.du_lieu)) into n; v_doc := n::text;
      exception when insufficient_privilege then v_doc := 'khong_quyen'; when others then v_doc := sqlstate; end;
    end if;
    execute 'reset role';
    if v_doc = '1' and exists (select 1 from k6_khong_doc_minh where ten = d.ten) then
      v_loi := v_loi || format(E'\n  %s: QA đọc được dòng công ty A nhưng bảng nằm trong danh mục "không đọc dòng của mình" — dọn danh mục', d.ten);
    elsif v_doc is distinct from '1' and not exists (select 1 from k6_khong_doc_minh where ten = d.ten) then
      v_loi := v_loi || format(E'\n  %s: QA không đọc được dòng công ty A (đọc=%s) — đối chứng hỏng, hoặc thêm vào danh mục có lý do', d.ten, v_doc);
    end if;
  end loop;
  if v_loi <> '' then raise exception 'Phần 2 — đối chứng đọc:%', v_loi; end if;
end $$;

-- Đối chứng GHI: cùng cách chạy, QA chèn được dòng công ty A vào các bảng QA có quyền ghi
select pg_temp.la('00000000-0000-0000-0000-000000061a01');
do $$ declare v_bang text; v_lenh text; v_kq text; begin
  foreach v_bang in array array['chuc_danh', 'khu_vuc', 'lich_lam_viec', 'ngay_le', 'phong_ban'] loop
    v_lenh := pg_temp.lenh_chen(('public.' || v_bang)::regclass, 'A');
    perform set_config('role', 'authenticated', true);
    begin execute v_lenh; v_kq := 'duoc';
    exception when unique_violation then v_kq := 'duoc';   -- đã qua RLS, chỉ trùng khoá
              when others then v_kq := sqlstate || ' ' || sqlerrm; end;
    execute 'reset role';
    assert v_kq = 'duoc', format('đối chứng: QA không chèn được %s của công ty A (%s) — bộ quét có thể rỗng', v_bang, v_kq);
  end loop;
end $$;

rollback to savepoint k6_quet;   -- trả lại CHECK, khoá ngoại, trigger, dữ liệu giả cho phần 3–4

-- ═════════════ Phần 3: ISO-4 — khoá ngoại ghép chặn dòng lệch công ty / HST ═════════════
create function pg_temp.loi_fk(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false; exception when foreign_key_violation then return true; end $$;
do $$ begin
  assert pg_temp.loi_fk($q$insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, ten, nguon)
                           values ('30000000-0000-0000-0000-000000061a02', '10000000-0000-0000-0000-000000061a01', 'Lệch', 'nhap_tay')$q$),
    'ISO-4: doi_tac công ty A gắn HST khác';
  assert pg_temp.loi_fk($q$insert into public.ket_noi_kenh (he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, phu_trach_id)
                           select '30000000-0000-0000-0000-000000061a02', '10000000-0000-0000-0000-000000061a03', 'facebook', '616101', 'T',
                                  m.id, '20000000-0000-0000-0000-000000061a01'
                           from public.module m where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000061a02' limit 1$q$),
    'ISO-4: Trang HST khác nhận người phụ trách của HST H';
end $$;

-- ═════════════ Phần 4: ISO-5 / PII-8 — hộp thư realtime theo công ty ═════════════
create temp table k6_t (k text primary key, v uuid);
grant all on k6_t to authenticated;
insert into k6_t select 'kn_b', gen_random_uuid();
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
select (select v from k6_t where k = 'kn_b'), '30000000-0000-0000-0000-000000061a01', '10000000-0000-0000-0000-000000061a02',
       'facebook', '616102', 'Trang B', m.id
from public.module m where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000061a01' and m.ma = 'marketing';
with d as (insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, ten, nguon)
           values ('30000000-0000-0000-0000-000000061a01', '10000000-0000-0000-0000-000000061a02', 'Khách B', 'facebook') returning id)
insert into k6_t select 'dt_b', id from d;
with h as (insert into public.kh_hoi_thoai (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id)
           select '30000000-0000-0000-0000-000000061a01', '10000000-0000-0000-0000-000000061a02',
                  (select v from k6_t where k = 'kn_b'), (select v from k6_t where k = 'dt_b') returning id)
insert into k6_t select 'ht_b', id from h;
delete from realtime.messages;
insert into public.kh_tin_nhan (hoi_thoai_id, chieu, ma_tin, noi_dung, luc, trang_thai)
values ((select v from k6_t where k = 'ht_b'), 'vao', 'k6.1', 'Tin khách B', now(), 'da_gui');
do $$ begin
  assert exists (select 1 from realtime.messages where topic = 'hop_thu:10000000-0000-0000-0000-000000061a02' and event = 'hop_thu'),
    'ISO-5: tin khách công ty B phát vào hop_thu:<B>';
  assert not exists (select 1 from realtime.messages where topic like 'hst:%'), 'ISO-5: không phát hộp thư vào kênh cả HST';
end $$;
-- một tin trên kênh của công ty A để đối chứng phía đọc
insert into realtime.messages (topic, extension, event, payload, private)
values ('hop_thu:10000000-0000-0000-0000-000000061a01', 'broadcast', 'hop_thu', '{}', true);

create function pg_temp.bi_chan(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false; exception when insufficient_privilege then return true; end $$;
grant execute on function pg_temp.bi_chan(text) to authenticated;
select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-000000061a01', 'role', 'authenticated')::text, true),
       set_config('role', 'authenticated', true);
do $$ begin
  -- 597 v2: quyền vào kênh = policy cũ (duoc_vao_kenh: nv / hoi_thoai / hst / the) HOẶC policy permissive riêng của 589 (duoc_vao_hop_thu: hop_thu:<công ty>); 589 không còn viết lại duoc_vao_kenh
  assert public.duoc_vao_hop_thu('hop_thu:10000000-0000-0000-0000-000000061a01'), 'QA vào kênh hộp thư công ty mình';
  assert public.duoc_vao_kenh('hst:30000000-0000-0000-0000-000000061a01') and not public.duoc_vao_kenh('hst:30000000-0000-0000-0000-000000061a02'), 'kênh hst: của HST mình được, HST khác không (kênh cũ giữ nguyên)';
  assert not public.duoc_vao_kenh('hop_thu:10000000-0000-0000-0000-000000061a01'), 'duoc_vao_kenh (246) không còn nhánh hop_thu — quyền hop_thu chỉ qua policy riêng';
  assert not public.duoc_vao_hop_thu('hop_thu:10000000-0000-0000-0000-000000061a02') and not public.duoc_vao_kenh('hop_thu:10000000-0000-0000-0000-000000061a02'), 'ISO-5: QA không vào kênh hộp thư công ty B';
  assert not public.duoc_vao_hop_thu('hop_thu:10000000-0000-0000-0000-000000061a03') and not public.duoc_vao_kenh('hop_thu:10000000-0000-0000-0000-000000061a03'), 'ISO-5: QA không vào kênh hộp thư HST khác';
  assert (select count(*) from realtime.messages where event = 'hop_thu' and topic like 'hop_thu:%') = 1, 'ISO-5: QA chỉ đọc được tin hộp thư công ty A';
  assert pg_temp.bi_chan($q$insert into realtime.messages (topic, extension, event, payload)
                            values ('hst:30000000-0000-0000-0000-000000061a01', 'broadcast', 'hop_thu', '{}')$q$),
    'ISO-5: thành viên không phát giả hop_thu trên hst:';
  assert pg_temp.bi_chan($q$insert into realtime.messages (topic, extension, event, payload)
                            values ('hop_thu:10000000-0000-0000-0000-000000061a01', 'broadcast', 'hop_thu', '{}')$q$),
    'ISO-5: client không tự phát vào hop_thu:';
  assert not pg_temp.bi_chan($q$insert into realtime.messages (topic, extension, event, payload)
                                values ('hst:30000000-0000-0000-0000-000000061a01', 'presence', null, '{}')$q$),
    'presence (online) trên hst: vẫn được';
end $$;
reset role;

rollback;
