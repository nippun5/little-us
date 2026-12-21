-- Checks row counts and available puzzle difficulty levels. No changes.
SELECT length(word) AS letters, count(*) AS accepted_words
FROM public.wb_words GROUP BY length(word) ORDER BY letters;
SELECT difficulty, count(*) FILTER (WHERE enabled) AS active_puzzles,
count(*) FILTER (WHERE NOT enabled) AS retired_puzzles
FROM public.wb_puzzles GROUP BY difficulty ORDER BY difficulty;
SELECT count(*) AS existing_match_histories FROM public.wb_games;
