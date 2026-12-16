-- 480: KHÔNG XOÁ DEAL CÒN TIỀN / THẺ CON ĐANG MỞ (bai-hoc.md 5.1 #1; ca 2, ca 10 #10-8).
--   Trước: xoa_the (244) chỉ kiểm quyền Chốt + lý do. Xoá deal đã có hoá đơn, khoản thu, thẻ Sản xuất / Lắp đặt đang chạy thì hoá đơn và
--   khoản thu biến khỏi Công nợ (thẻ xoá ngoài phạm vi mọi người), không hỏi, không báo ai.
--   Nay (chỉ thẻ CRM): chặn khi thẻ còn hoá đơn chưa huỷ, còn khoản thu (trên bất kỳ hoá đơn nào của thẻ) hoặc còn thẻ con (liên kết đi ra,
--   chưa xoá, chưa kết thúc). Câu lỗi liệt kê số từng loại (không số tiền) và gợi ý chuyển deal sang cột Thua / huỷ: giữ chứng từ, thẻ con
--   cùng công ty tự khoá (468). Thẻ Sản xuất / Lắp đặt / phần khác: như cũ.
--   Thân xoa_the chép 244 (chỉ 244 định nghĩa) + đoạn kiểm. SIẾT, không ai thấy thêm gì. Không đụng 5 hàm chung.
--   Hoàn tác: 480_chan_xoa_deal_con_tien_rollback.sql.
begin;

create or replace function public.xoa_the(p_the uuid, p_ly_do text, p_chan_sdt boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); v_sdt text; v_chan boolean := false; v_hd int; v_thu int; v_con int;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- thẻ đã xoá cũng rơi vào đây (pham_vi_ban_ghi coi là ngoài phạm vi)
  if b.id is null or not public.co_quyen_ban_ghi(p_the, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để xoá thẻ này' using errcode = '42501';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do xoá thẻ'; end if;
  -- 480: deal còn tiền / thẻ con đang chạy thì không xoá — chuyển Thua / huỷ
  if (select ma from public.module where id = b.module_id) = 'crm' then
    select count(*) filter (where c.loai = 'hoa_don' and c.trang_thai <> 'huy'),
           coalesce(sum((select count(*) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
      into v_hd, v_thu from public.chung_tu c where c.ban_ghi_id = p_the;
    select count(*) into v_con from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.dich_id
    where lk.nguon_id = p_the and x.da_xoa_luc is null and x.ket_thuc_luc is null;
    if v_hd + v_thu + v_con > 0 then
      raise exception 'Không xoá được deal còn %. Muốn dừng deal: chuyển sang cột Thua / huỷ (giữ chứng từ, thẻ con cùng công ty tự khoá)',
        concat_ws(', ', case when v_hd > 0 then v_hd || ' hoá đơn chưa huỷ' end, case when v_thu > 0 then v_thu || ' khoản thu' end,
                  case when v_con > 0 then v_con || ' thẻ con đang mở' end);
    end if;
  end if;
  if coalesce(p_chan_sdt, false) then
    select public.chuan_sdt(x.sdt) into v_sdt from public.doi_tac x where x.id = b.doi_tac_id;
    if v_sdt is null or v_sdt !~ '^\+?[0-9]{8,15}$' or public.sdt9(v_sdt) is null then raise exception 'Khách của thẻ chưa có SĐT để chặn'; end if;
    -- như chan_sdt (072) nhưng người xoá thẻ không cần là quản trị HST; số đã chặn thì giữ ghi chú cũ
    insert into public.sdt_chan (he_sinh_thai_id, so9, sdt, ghi_chu, tao_boi)
    values (b.he_sinh_thai_id, public.sdt9(v_sdt), v_sdt, left('Xoá thẻ #' || b.so || ': ' || v_ly, 300), public.toi())
    on conflict (he_sinh_thai_id, so9) do nothing;
    v_chan := true;
  end if;
  perform set_config('app.ly_do', left('Xoá thẻ: ' || v_ly, 500), true);
  update public.ban_ghi set da_xoa_luc = now(), da_xoa_boi = public.toi(), ly_do_xoa = left(v_ly, 500), cap_nhat_luc = now() where id = p_the;
  -- tin sau của khách không đổ vào thẻ đã xoá (SĐT không bị chặn thì tạo lead mới như QLCV1)
  update public.kh_hoi_thoai set ban_ghi_id = null where ban_ghi_id = p_the;
  return jsonb_build_object('chan_sdt', v_chan);
end $$;
revoke execute on function public.xoa_the(uuid, text, boolean) from public, anon;
grant execute on function public.xoa_the(uuid, text, boolean) to authenticated;

insert into public.schema_migrations (ten) values ('480_chan_xoa_deal_con_tien');

commit;
