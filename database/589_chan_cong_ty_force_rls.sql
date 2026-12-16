-- 361 — Bước 1 — Móng — ADR-QLCV2-02 §5.1, K6 (T-454 K6; T-451 T4-10; T-447 ISO-4, ISO-5 / PII-8): chặn theo công ty chặt hơn.
--
-- KHÔNG bật FORCE ROW LEVEL SECURITY (tên tệp giữ theo phiếu). Lý do (chi tiết: .team/phat-trien/T-454-K6.md):
--   mọi bảng public và 223 hàm SECURITY DEFINER đều thuộc role chạy migration (postgres). FORCE chỉ có tác dụng với chủ bảng
--   KHÔNG có BYPASSRLS: khi đó hàm DEFINER (chạy bằng quyền chủ bảng) bị policy dựa trên auth.uid() / toi() của người gọi lọc,
--   gọi bằng khoá service hoặc thợ chạy nền (auth.uid() null) sẽ thấy 0 dòng mà không báo lỗi (đã thử trong PGlite: 2 dòng → 0).
--   Nếu chủ bảng CÓ BYPASSRLS thì FORCE không đổi gì. Thêm policy "chủ bảng thấy hết" để bật FORCE an toàn thì cũng bằng không FORCE.
--   → Thay bằng test quét 361_chan_cong_ty (mọi bảng bật RLS, view security_invoker, không policy `true` trên bảng có công ty,
--     khoá ngoại ghép công ty–HST, người công ty A không đọc / ghi được dòng công ty B và HST khác trên MỌI bảng).
--
-- Làm trong tệp này:
--   ISO-4  Khoá ngoại ghép để dòng không trỏ được sang công ty / HST khác (chặn ở CSDL, không chỉ dựa vào thân hàm):
--          • mọi bảng có cả cong_ty_id + he_sinh_thai_id: (cong_ty_id, he_sinh_thai_id) → cong_ty(id, he_sinh_thai_id)
--          • ket_noi_kenh: (cong_ty_so_huu_id, he_sinh_thai_id) → cong_ty; (phu_trach_id, he_sinh_thai_id) → nhan_vien
--          • kh_hoi_thoai: (ket_noi_id, cong_ty_id) → ket_noi_kenh(id, cong_ty_id)
--          • tu_dong_nhat_ky: (ket_noi_id, cong_ty_id) → ket_noi_kenh; (hoi_thoai_id, cong_ty_id) → kh_hoi_thoai
--          Thêm NOT VALID rồi VALIDATE: dữ liệu cũ lệch thì migration dừng cả khối (không áp nửa chừng); câu kiểm trước ở ghi chú.
--          Hành động khi xoá dòng cha giữ như khoá ngoại đơn sẵn có (cascade / set null đúng cột).
--   ISO-5  Hộp thư realtime: thôi phát mã hội thoại khách vào kênh hst:<HST> (mọi thành viên HST nghe được, ai cũng phát giả được).
--          • phát vào kênh "hop_thu:<cong_ty_id>" của công ty giữ hộp thư (kh_hoi_thoai.cong_ty_id) và công ty đang giữ thẻ (nếu khác)
--          • vào kênh hop_thu:<id>: chỉ người thấy công ty đó (cong_ty_cua_toi: đang làm ở đó / quản trị HST)
--          • client KHÔNG được phát vào hop_thu:; trên hst: client chỉ được presence (online), không broadcast
--          Giao diện đang nghe "hop_thu" trên hst: → đổi sang hop_thu:<công ty> là việc T-448 (frontend). Trước khi T-448 xong,
--          màn Nhắn tin còn tự tải lại mỗi 60 giây; khối khách trên thẻ không tự tải lại → nên phát hành cùng T-448.
-- Không sửa 001–358. Bản sau cùng của duoc_vao_kenh (028) và hop_thu_bao_doi (035) chép nguyên, chỉ thêm phần nêu trên.
begin;

-- ═════════════ ISO-4: khoá ngoại ghép ═════════════
alter table public.ket_noi_kenh add constraint ket_noi_kenh_id_cong_ty_key unique (id, cong_ty_id);
alter table public.kh_hoi_thoai add constraint kh_hoi_thoai_id_cong_ty_key unique (id, cong_ty_id);

alter table public.ai_su_dung add constraint ai_su_dung_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.ban_ghi add constraint ban_ghi_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.bcn add constraint bcn_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.bcn_mau add constraint bcn_mau_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.doi_tac add constraint doi_tac_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.hoi_thoai add constraint hoi_thoai_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.kh_hoi_thoai add constraint kh_hoi_thoai_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.ket_noi_kenh add constraint ket_noi_kenh_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.luong_cho_duyet add constraint luong_cho_duyet_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.nhat_ky add constraint nhat_ky_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.nhat_ky_tien add constraint nhat_ky_tien_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) not valid;
alter table public.tu_dong_nhat_ky add constraint tu_dong_nhat_ky_ct_cung_hst
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id) on delete cascade not valid;

alter table public.ket_noi_kenh add constraint ket_noi_kenh_ct_so_huu_cung_hst
  foreign key (cong_ty_so_huu_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id)
  on delete set null (cong_ty_so_huu_id) not valid;
alter table public.ket_noi_kenh add constraint ket_noi_kenh_phu_trach_cung_hst
  foreign key (phu_trach_id, he_sinh_thai_id) references public.nhan_vien (id, he_sinh_thai_id)
  on delete set null (phu_trach_id) not valid;
alter table public.kh_hoi_thoai add constraint kh_hoi_thoai_ket_noi_cung_ct
  foreign key (ket_noi_id, cong_ty_id) references public.ket_noi_kenh (id, cong_ty_id) not valid;
alter table public.tu_dong_nhat_ky add constraint tu_dong_nhat_ky_ket_noi_cung_ct
  foreign key (ket_noi_id, cong_ty_id) references public.ket_noi_kenh (id, cong_ty_id) on delete cascade not valid;
alter table public.tu_dong_nhat_ky add constraint tu_dong_nhat_ky_hoi_thoai_cung_ct
  foreign key (hoi_thoai_id, cong_ty_id) references public.kh_hoi_thoai (id, cong_ty_id) on delete cascade not valid;

alter table public.ai_su_dung validate constraint ai_su_dung_ct_cung_hst;
alter table public.ban_ghi validate constraint ban_ghi_ct_cung_hst;
alter table public.bcn validate constraint bcn_ct_cung_hst;
alter table public.bcn_mau validate constraint bcn_mau_ct_cung_hst;
alter table public.doi_tac validate constraint doi_tac_ct_cung_hst;
alter table public.hoi_thoai validate constraint hoi_thoai_ct_cung_hst;
alter table public.kh_hoi_thoai validate constraint kh_hoi_thoai_ct_cung_hst;
alter table public.ket_noi_kenh validate constraint ket_noi_kenh_ct_cung_hst;
alter table public.luong_cho_duyet validate constraint luong_cho_duyet_ct_cung_hst;
alter table public.nhat_ky validate constraint nhat_ky_ct_cung_hst;
alter table public.nhat_ky_tien validate constraint nhat_ky_tien_ct_cung_hst;
alter table public.tu_dong_nhat_ky validate constraint tu_dong_nhat_ky_ct_cung_hst;
alter table public.ket_noi_kenh validate constraint ket_noi_kenh_ct_so_huu_cung_hst;
alter table public.ket_noi_kenh validate constraint ket_noi_kenh_phu_trach_cung_hst;
alter table public.kh_hoi_thoai validate constraint kh_hoi_thoai_ket_noi_cung_ct;
alter table public.tu_dong_nhat_ky validate constraint tu_dong_nhat_ky_ket_noi_cung_ct;
alter table public.tu_dong_nhat_ky validate constraint tu_dong_nhat_ky_hoi_thoai_cung_ct;

-- ═════════════ ISO-5 / PII-8: hộp thư realtime theo công ty ═════════════
-- KHÔNG viết lại duoc_vao_kenh (bản 246 của pkmax-bit, nhánh 'the'): nhánh hop_thu:<cong_ty_id> làm bằng hàm riêng + policy PERMISSIVE riêng của đội AI trên realtime.messages
-- (policy permissive OR với qlcv_chat_doc của 017 → chỉ THÊM quyền đọc hộp thư cho người thấy công ty đó; client vẫn không phát vào hop_thu: nhờ qlcv_chat_gui bên dưới).
create function public.duoc_vao_hop_thu(p_topic text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare v_id uuid;
begin
  if split_part(p_topic, ':', 1) <> 'hop_thu' then return false; end if;
  if (auth.jwt() ->> 'client_id') is not null then return false; end if; -- ứng dụng kết nối chỉ dùng cổng MCP (chỉ đọc)
  begin v_id := split_part(p_topic, ':', 2)::uuid; exception when others then return false; end;
  return v_id in (select public.cong_ty_cua_toi());
end $$;
revoke execute on function public.duoc_vao_hop_thu(text) from public, anon;
grant execute on function public.duoc_vao_hop_thu(text) to authenticated;
create policy qlcv_hop_thu_doc on realtime.messages for select to authenticated using (public.duoc_vao_hop_thu(topic));

-- Bản 035, đổi kênh: hop_thu:<công ty giữ hộp thư> và hop_thu:<công ty đang giữ thẻ> nếu khác. Vẫn chỉ phát MÃ hội thoại.
create or replace function public.hop_thu_bao_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_ct uuid;
begin
  for v_ct in
    select distinct x.ct from public.kh_hoi_thoai h
    left join public.ban_ghi b on b.id = h.ban_ghi_id
    cross join lateral (values (h.cong_ty_id), (b.cong_ty_id)) x (ct)
    where h.id = new.hoi_thoai_id and x.ct is not null
  loop
    begin
      perform realtime.send(jsonb_build_object('hoi_thoai_id', new.hoi_thoai_id), 'hop_thu', 'hop_thu:' || v_ct, true);
    exception when others then null;   -- Realtime trục trặc không chặn ghi tin
    end;
  end loop;
  return null;
end $$;
revoke execute on function public.hop_thu_bao_doi() from public, anon, authenticated;

-- Client chỉ tự phát: hoi_thoai:<id> (đang gõ, presence) và presence trên hst:<id> (online). Không phát vào nv:, hop_thu:,
-- không broadcast trên hst: (trước đây phát giả được 'hop_thu' làm cả HST tải lại).
-- T-454 ghép PR #29: KHÔNG drop / tạo lại qlcv_chat_gui (chính sách của pkmax-bit: 017, 283 thêm nhánh presence ở bang:<công ty>:<module>) —
-- bản drop + create trước đây xoá nhánh 'bang' của 283 (test 283 'thành viên phát presence được' đỏ). Thu hẹp bằng chính sách RESTRICTIVE riêng:
-- ở hst:<id> chỉ cho presence (không broadcast); các kênh khác để chính sách của pkmax-bit quyết. Chính sách PERMISSIVE cũ vẫn phải cho phép trước.
create policy qlcv_chat_gui_han_che on realtime.messages as restrictive for insert to authenticated
  with check (split_part(topic, ':', 1) <> 'hst' or extension = 'presence');

insert into public.schema_migrations (ten) values ('361_chan_cong_ty_force_rls');
commit;
