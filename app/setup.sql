-- ==========================================
-- 보조금 예산집행 시스템 - Supabase 초기 설정
-- Supabase SQL Editor에서 실행하세요
-- ==========================================

-- 1. 단체 프로필 테이블
CREATE TABLE IF NOT EXISTS public.org_profiles (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  org_code TEXT UNIQUE NOT NULL,
  org_name TEXT NOT NULL DEFAULT '',
  proj_name TEXT DEFAULT '',
  period TEXT DEFAULT '',
  agency TEXT DEFAULT '안양시공익활동지원센터',
  rep_name TEXT DEFAULT '',
  manager TEXT DEFAULT '',
  total_budget BIGINT DEFAULT 0,
  budget JSONB DEFAULT '{}',
  drafter JSONB DEFAULT '{"pos":"담당자","name":""}',
  reviewer JSONB DEFAULT '{"pos":"","name":""}',
  approver JSONB DEFAULT '{"pos":"대표","name":""}',
  settings_password TEXT DEFAULT '',
  sig_drafter TEXT DEFAULT '',
  sig_approver TEXT DEFAULT '',
  sig_seal TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. 지출결의서 테이블
CREATE TABLE IF NOT EXISTS public.resolutions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  org_code TEXT NOT NULL,
  res_no TEXT NOT NULL,
  plan_date TEXT DEFAULT '',
  pay_date TEXT DEFAULT '',
  items JSONB DEFAULT '[]',
  attachment_names JSONB DEFAULT '[]',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(org_code, res_no)
);

-- 3. 첨부파일 테이블
CREATE TABLE IF NOT EXISTS public.attachments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  org_code TEXT NOT NULL,
  res_no TEXT NOT NULL,
  file_name TEXT NOT NULL,
  file_type TEXT DEFAULT '',
  file_data TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(org_code, res_no, file_name)
);

-- RLS 활성화
ALTER TABLE public.org_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resolutions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attachments ENABLE ROW LEVEL SECURITY;

-- 헬퍼 함수
CREATE OR REPLACE FUNCTION public.get_my_org_code()
RETURNS TEXT LANGUAGE sql SECURITY DEFINER STABLE AS $$
  SELECT COALESCE(raw_user_meta_data->>'org_code', '')
  FROM auth.users WHERE id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER STABLE AS $$
  SELECT COALESCE((raw_user_meta_data->>'role') = 'admin', false)
  FROM auth.users WHERE id = auth.uid();
$$;

-- org_profiles 정책
DROP POLICY IF EXISTS "org_profiles_select" ON public.org_profiles;
DROP POLICY IF EXISTS "org_profiles_insert" ON public.org_profiles;
DROP POLICY IF EXISTS "org_profiles_update" ON public.org_profiles;

CREATE POLICY "org_profiles_select" ON public.org_profiles FOR SELECT
  USING (org_code = get_my_org_code() OR is_admin());
CREATE POLICY "org_profiles_insert" ON public.org_profiles FOR INSERT
  WITH CHECK (org_code = get_my_org_code() OR is_admin());
CREATE POLICY "org_profiles_update" ON public.org_profiles FOR UPDATE
  USING (org_code = get_my_org_code() OR is_admin());

-- resolutions 정책
DROP POLICY IF EXISTS "resolutions_select" ON public.resolutions;
DROP POLICY IF EXISTS "resolutions_insert" ON public.resolutions;
DROP POLICY IF EXISTS "resolutions_update" ON public.resolutions;
DROP POLICY IF EXISTS "resolutions_delete" ON public.resolutions;

CREATE POLICY "resolutions_select" ON public.resolutions FOR SELECT
  USING (org_code = get_my_org_code() OR is_admin());
CREATE POLICY "resolutions_insert" ON public.resolutions FOR INSERT
  WITH CHECK (org_code = get_my_org_code());
CREATE POLICY "resolutions_update" ON public.resolutions FOR UPDATE
  USING (org_code = get_my_org_code());
CREATE POLICY "resolutions_delete" ON public.resolutions FOR DELETE
  USING (org_code = get_my_org_code());

-- attachments 정책
DROP POLICY IF EXISTS "attachments_select" ON public.attachments;
DROP POLICY IF EXISTS "attachments_insert" ON public.attachments;
DROP POLICY IF EXISTS "attachments_delete" ON public.attachments;

CREATE POLICY "attachments_select" ON public.attachments FOR SELECT
  USING (org_code = get_my_org_code() OR is_admin());
CREATE POLICY "attachments_insert" ON public.attachments FOR INSERT
  WITH CHECK (org_code = get_my_org_code());
CREATE POLICY "attachments_delete" ON public.attachments FOR DELETE
  USING (org_code = get_my_org_code());

-- 업데이트 시 updated_at 자동 갱신
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$;

DROP TRIGGER IF EXISTS trg_org_profiles_updated ON public.org_profiles;
CREATE TRIGGER trg_org_profiles_updated
  BEFORE UPDATE ON public.org_profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

DROP TRIGGER IF EXISTS trg_resolutions_updated ON public.resolutions;
CREATE TRIGGER trg_resolutions_updated
  BEFORE UPDATE ON public.resolutions
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
