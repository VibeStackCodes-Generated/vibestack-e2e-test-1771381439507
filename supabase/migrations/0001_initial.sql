CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TABLE IF NOT EXISTS reading_list (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY UNIQUE,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT ''::text,
  position INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_reading_list_user_id ON reading_list (user_id);

CREATE TRIGGER trg_reading_list_updated_at BEFORE UPDATE ON reading_list FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS book (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY UNIQUE,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL DEFAULT ''::text,
  author TEXT NOT NULL DEFAULT ''::text,
  genre TEXT DEFAULT null,
  rating INTEGER DEFAULT null,
  started_at TIMESTAMPTZ DEFAULT null,
  finished_at TIMESTAMPTZ DEFAULT null,
  review TEXT DEFAULT null,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_book_user_id ON book (user_id);

CREATE TRIGGER trg_book_updated_at BEFORE UPDATE ON book FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS book_reading_list (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY UNIQUE,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  book_id UUID NOT NULL DEFAULT null REFERENCES book(id) ON DELETE CASCADE,
  reading_list_id UUID NOT NULL DEFAULT null REFERENCES reading_list(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_book_reading_list_user_id ON book_reading_list (user_id);

CREATE INDEX idx_book_reading_list_book_id ON book_reading_list (book_id);

CREATE INDEX idx_book_reading_list_reading_list_id ON book_reading_list (reading_list_id);

CREATE TRIGGER trg_book_reading_list_updated_at BEFORE UPDATE ON book_reading_list FOR EACH ROW EXECUTE FUNCTION update_updated_at();

ALTER TABLE reading_list ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own reading lists" ON reading_list FOR ALL TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

ALTER TABLE book ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own books" ON book FOR ALL TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

ALTER TABLE book_reading_list ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own list assignments" ON book_reading_list FOR ALL TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));



-- Stats function for book

CREATE OR REPLACE FUNCTION get_book_stats()
RETURNS TABLE(total_count bigint, avg_rating numeric)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    count(*)::bigint,
    avg(rating)::numeric
  FROM public.book;
$$;