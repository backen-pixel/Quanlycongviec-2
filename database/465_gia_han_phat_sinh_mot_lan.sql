-- 465: GIA HẠN THEO PHÁT SINH — MỖI PHÁT SINH MỘT LẦN, BÊN GÂY TRỄ DO NGƯỜI GIA HẠN CHỌN
--   (báo cáo thử bốn vai 03/12/2026, mục 4 #9: K8, N15).
--   Trước: hộp "Gia hạn theo phát sinh" (425) gọi sua_ban_ghi từng thẻ với bên gây trễ luôn = khách; bấm lại thì cộng thêm lần nữa.
--   Sự cố của xưởng bị đếm là "Khách" ở trang Hạn, không có đường sửa.
--   Nay: gia_han_theo_phat_sinh(phát sinh, bên gây trễ, thẻ[]) — bắt chọn bên (khách / nội bộ / bên thứ ba; phát sinh chưa có ô
--   "bên gây ra" — ô đó thuộc việc #7 TRÌNH anh Hùng), hạn mới = hạn cũ + số ngày của phát sinh (máy chủ tính, không nhận ngày từ giao diện),
--   chỉ thẻ trong chuỗi của phát sinh (deal gốc + thẻ đi ra từ nó, như hanh_trinh_ban_ghi). Mỗi thẻ đi qua sua_ban_ghi (405: quyền sửa
--   từng thẻ, lý do, nhật ký) — thẻ lỗi không chặn thẻ khác. Có ít nhất một thẻ gia hạn được → phát sinh ghi gia_han_luc + gia_han_ben,
--   gọi lại thì từ chối.
--   Không sửa ghi_phat_sinh, ds_phat_sinh_ban_ghi, sua_ban_ghi. SIẾT (không ai thấy hay làm thêm gì: quyền vẫn là quyền sửa từng thẻ).
--   Hoàn tác: 465_gia_han_phat_sinh_mot_lan_rollback.sql.
begin;

alter table public.ban_ghi_phat_sinh
  add column gia_han_luc timestamptz,
  add column gia_han_ben text check (gia_han_ben in ('khach', 'noi_bo', 'ben_thu_ba'));

-- Trả { id thẻ: 'ok' | câu lỗi }.
create function public.gia_han_theo_phat_sinh(p_phat_sinh uuid, p_ben_tre text, p_the uuid[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; v_goc uuid; v_chuoi uuid[]; v_ly text; x public.ban_ghi; v_kq jsonb := '{}'; v_ok boolean := false;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_phat_sinh for update;
  if not found or not public.co_quyen_ban_ghi(p.ban_ghi_id, 'sua') then
    raise exception 'Cần quyền sửa thẻ của phát sinh để gia hạn' using errcode = '42501';
  end if;
  if p.so_ngay_han is null then raise exception 'Phát sinh này không ghi ảnh hưởng hạn'; end if;
  if p.gia_han_luc is not null then
    raise exception 'Phát sinh này đã gia hạn lúc % — mỗi phát sinh chỉ gia hạn một lần',
      to_char(p.gia_han_luc at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY');
  end if;
  if p_ben_tre is null or p_ben_tre not in ('khach', 'noi_bo', 'ben_thu_ba') then raise exception 'Chọn bên gây trễ'; end if;
  if coalesce(cardinality(p_the), 0) not between 1 and 50 then raise exception 'Chọn từ 1 đến 50 thẻ để gia hạn'; end if;

  v_ly := left('Phát sinh: ' || p.loai_ten || coalesce(' — ' || p.ghi_chu, '') || ' (+' || p.so_ngay_han || ' ngày)', 500);
  v_goc := coalesce(public.the_deal_goc(p.ban_ghi_id), p.ban_ghi_id);
  with recursive c(id, sau) as (
    select v_goc, 0
    union all
    select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
  select array_agg(distinct id) into v_chuoi from c;

  for x in select b.* from public.ban_ghi b where b.id = any(p_the) order by b.id loop
    if not x.id = any(v_chuoi) then
      v_kq := v_kq || jsonb_build_object(x.id, 'Thẻ không thuộc chuỗi của phát sinh này'); continue;
    end if;
    if not public.co_quyen_ban_ghi(x.id, 'sua') then   -- không lộ tình trạng hạn của thẻ người gọi không sửa được
      v_kq := v_kq || jsonb_build_object(x.id, 'Không có quyền sửa thẻ này'); continue;
    end if;
    if x.han_chot is null or x.ket_thuc_luc is not null or x.da_xoa_luc is not null then
      v_kq := v_kq || jsonb_build_object(x.id, 'Thẻ chưa có hạn hoặc đã kết thúc'); continue;
    end if;
    begin
      perform public.sua_ban_ghi(x.id, jsonb_build_object('han_chot', x.han_chot + p.so_ngay_han, 'ly_do', v_ly, 'ben_tre', p_ben_tre));
      v_kq := v_kq || jsonb_build_object(x.id, 'ok');
      v_ok := true;
    exception when others then
      v_kq := v_kq || jsonb_build_object(x.id, sqlerrm);
    end;
  end loop;

  if v_ok then
    update public.ban_ghi_phat_sinh set gia_han_luc = now(), gia_han_ben = p_ben_tre where id = p.id;
  end if;
  return v_kq;
end $$;
revoke execute on function public.gia_han_theo_phat_sinh(uuid, text, uuid[]) from public, anon;
grant execute on function public.gia_han_theo_phat_sinh(uuid, text, uuid[]) to authenticated;

commit;
