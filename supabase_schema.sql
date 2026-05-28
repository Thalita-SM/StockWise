-- ============================================================
-- StockWise - Schema do Banco de Dados (Supabase / PostgreSQL)
-- Execute este script no SQL Editor do Supabase
-- ============================================================

-- ─────────────────────────── TABELA: profiles ───────────────────────────
-- Armazena dados adicionais do usuário, vinculados ao auth.users

CREATE TABLE IF NOT EXISTS public.profiles (
  id          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email       TEXT NOT NULL,
  full_name   TEXT,
  avatar_url  TEXT,
  created_at  TIMESTAMPTZ DEFAULT now(),
  updated_at  TIMESTAMPTZ DEFAULT now()
);

-- RLS: cada usuário acessa apenas seu próprio perfil
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Usuário lê o próprio perfil"
  ON public.profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Usuário atualiza o próprio perfil"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Usuário insere o próprio perfil"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);


-- ─────────────────────────── TABELA: products ───────────────────────────
-- Produtos do estoque — cada produto pertence a um usuário

CREATE TABLE IF NOT EXISTS public.products (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name        TEXT NOT NULL,
  description TEXT,
  category    TEXT NOT NULL DEFAULT 'Geral',
  price       NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
  quantity    INTEGER NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  min_stock   INTEGER NOT NULL DEFAULT 5 CHECK (min_stock >= 0),
  image_url   TEXT,
  created_at  TIMESTAMPTZ DEFAULT now(),
  updated_at  TIMESTAMPTZ DEFAULT now()
);

-- Índices para performance
CREATE INDEX IF NOT EXISTS products_user_id_idx   ON public.products(user_id);
CREATE INDEX IF NOT EXISTS products_category_idx  ON public.products(category);
CREATE INDEX IF NOT EXISTS products_quantity_idx  ON public.products(quantity);

-- RLS: cada usuário acessa apenas seus próprios produtos
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Usuário lê os próprios produtos"
  ON public.products FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Usuário cria os próprios produtos"
  ON public.products FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Usuário atualiza os próprios produtos"
  ON public.products FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Usuário exclui os próprios produtos"
  ON public.products FOR DELETE
  USING (auth.uid() = user_id);


-- ─────────────── TRIGGER: atualizar updated_at automaticamente ───────────
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER products_updated_at
  BEFORE UPDATE ON public.products
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


-- ─────────────── FUNÇÃO: criar perfil automaticamente no signup ──────────
-- Trigger para criar o perfil logo após o cadastro do usuário
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name)
  VALUES (
    NEW.id,
    NEW.email,
    NEW.raw_user_meta_data->>'full_name'
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
