-- 素材项目测算器 · 团队共享存储
-- 在 Supabase 后台 → SQL Editor 里整段粘贴运行一次即可

create table if not exists public.calc_store (
  key        text primary key,
  data       jsonb not null,
  updated_at timestamptz not null default now()
);

-- 开启行级安全且不建任何策略：匿名用户无法直接读写整张表
alter table public.calc_store enable row level security;
revoke all on public.calc_store from anon, authenticated;

-- 只能凭团队口令（链接里的 #k=...）读取对应那一份数据
create or replace function public.get_store(p_key text)
returns table(data jsonb, updated_at timestamptz)
language sql security definer set search_path = public as $$
  select data, updated_at from public.calc_store where key = p_key;
$$;

-- 凭团队口令保存（口令至少 16 位，防止被猜）
create or replace function public.save_store(p_key text, p_data jsonb)
returns timestamptz
language plpgsql security definer set search_path = public as $$
declare t timestamptz := now();
begin
  if p_key is null or length(p_key) < 16 then
    raise exception 'invalid key';
  end if;
  insert into public.calc_store(key, data, updated_at) values (p_key, p_data, t)
  on conflict (key) do update set data = excluded.data, updated_at = t;
  return t;
end $$;

revoke all on function public.get_store(text) from public;
revoke all on function public.save_store(text, jsonb) from public;
grant execute on function public.get_store(text) to anon;
grant execute on function public.save_store(text, jsonb) to anon;
