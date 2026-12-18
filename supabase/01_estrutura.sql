-- WCD Lavras 2027 · estrutura do banco
-- Cole no Supabase: SQL Editor -> New query -> Run

-- 1) Todos os dados do app (tarefas, parceiros, financeiro, ideias, agenda, prazos, time e config)
create table if not exists public.itens (
  colecao text not null,
  id text not null,
  dados jsonb not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now(),
  atualizado_por text default auth.email(),
  primary key (colecao, id)
);

-- 2) Quem do time pode entrar no app (e-mails em minúsculas)
create table if not exists public.equipe (
  email text primary key,
  nome text,
  criado_em timestamptz not null default now()
);

-- Atualiza data e autor a cada mudança
create or replace function public.tocar_item() returns trigger
language plpgsql as $$
begin
  new.atualizado_em := now();
  new.atualizado_por := auth.email();
  return new;
end $$;
drop trigger if exists itens_tocar on public.itens;
create trigger itens_tocar before insert or update on public.itens
for each row execute function public.tocar_item();

-- Está na equipe?
create or replace function public.na_equipe() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.equipe where email = lower(auth.email()));
$$;

-- 3) Segurança: só quem está na equipe lê e altera
alter table public.itens enable row level security;
alter table public.equipe enable row level security;

drop policy if exists "equipe le" on public.itens;
drop policy if exists "equipe cria" on public.itens;
drop policy if exists "equipe altera" on public.itens;
drop policy if exists "equipe apaga" on public.itens;
create policy "equipe le" on public.itens for select to authenticated using (public.na_equipe());
create policy "equipe cria" on public.itens for insert to authenticated with check (public.na_equipe());
create policy "equipe altera" on public.itens for update to authenticated using (public.na_equipe()) with check (public.na_equipe());
create policy "equipe apaga" on public.itens for delete to authenticated using (public.na_equipe());

drop policy if exists "equipe ve equipe" on public.equipe;
create policy "equipe ve equipe" on public.equipe for select to authenticated using (public.na_equipe());
-- Adicionar ou remover pessoas da equipe: pelo painel (Table Editor -> equipe) ou pelo SQL abaixo.

-- 4) Atualização ao vivo entre as pessoas
do $$ begin
  alter publication supabase_realtime add table public.itens;
exception when duplicate_object then null; end $$;

-- 5) Coloque aqui o seu e-mail e o de quem vai usar o app
insert into public.equipe (email, nome) values
  ('SEU-EMAIL@exemplo.com', 'Quel')
on conflict (email) do nothing;
