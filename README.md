# Gestão WCD Lavras 2027

App interno de gestão do World Creativity Day Lavras 2027: evento, tarefas, parceiros, financeiro, ideias, agenda e time.

- Site estático (um `index.html`), sem build.
- Banco e login: Supabase (link mágico por e-mail, só para quem está na tabela `equipe`).
- Hospedagem: Vercel.

## Colocar no ar

### 1. Supabase
1. Em https://supabase.com crie um projeto (região South America – São Paulo).
2. SQL Editor → New query: cole `supabase/01_estrutura.sql`, troque `SEU-EMAIL@exemplo.com` pelo seu e-mail e clique Run.
3. Os dados iniciais do evento são carregados à parte e não ficam neste repositório.
4. Project Settings → API: copie a **Project URL** e a **anon public key** e coloque em `config.js`.

### 2. Vercel
1. Em https://vercel.com → Add New → Project → importe este repositório → Deploy (sem configuração extra).
2. Copie o endereço gerado (ex.: `https://wcd-gestao.vercel.app`).

### 3. Login
No Supabase: Authentication → URL Configuration
- **Site URL**: o endereço da Vercel.
- **Redirect URLs**: o mesmo endereço e `http://localhost:*`.

## Dar acesso ao time
Table Editor → `equipe` → Insert row → e-mail da pessoa (em minúsculas). Ela entra pelo app com esse e-mail e recebe um link de acesso.

Ou pelo SQL Editor:
```sql
insert into public.equipe (email, nome) values ('pessoa@exemplo.com', 'Nome');
```

## Observações
- O plano grátis do Supabase pausa o projeto depois de 7 dias sem nenhum acesso. É só reativar no painel.
- O e-mail de login padrão do Supabase tem limite baixo de envios por hora. Se o time for grande, configure um SMTP próprio em Authentication → Emails.

## Financeiro só para administradores
A aba Financeiro só aparece (e o banco só libera) para quem tem `admin = true` na tabela `equipe`.
Para tornar alguém admin: `update public.equipe set admin = true where email = 'pessoa@exemplo.com';`
