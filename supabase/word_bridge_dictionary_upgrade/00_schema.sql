-- Additive migration. No table/data deletion. Existing games preserved.
ALTER TABLE public.wb_puzzles ADD COLUMN IF NOT EXISTS enabled boolean NOT NULL DEFAULT true;
CREATE INDEX IF NOT EXISTS wb_puzzles_enabled_difficulty ON public.wb_puzzles(enabled,difficulty);
