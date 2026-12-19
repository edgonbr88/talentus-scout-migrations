-- migrate:up
-- 1. Registrar Tenis como 7a disciplina oficial con lateralidad 'Mano hábil'
INSERT INTO public.sports (code, name, laterality_label, display_order, is_active)
VALUES ('TENNIS', 'Tenis', 'Mano hábil', 7, TRUE)
ON CONFLICT (code) DO NOTHING;

-- 2. Registrar posición técnica por defecto 'Tennis' (oculta en UI, preserva athletes.primary_position NOT NULL)
INSERT INTO public.sport_positions (sport_code, name, display_order, is_active)
VALUES ('TENNIS', 'Tennis', 1, TRUE)
ON CONFLICT (sport_code, name) DO NOTHING;

-- 3. Columna extensible JSONB para atributos técnicos específicos por deporte (Tenis y futuros deportes individuales)
ALTER TABLE public.athletes
    ADD COLUMN IF NOT EXISTS sport_attributes JSONB NOT NULL DEFAULT '{}'::jsonb;

CREATE INDEX IF NOT EXISTS idx_athletes_sport_attributes_gin
    ON public.athletes USING GIN (sport_attributes);

-- migrate:down
DROP INDEX IF EXISTS public.idx_athletes_sport_attributes_gin;
ALTER TABLE public.athletes DROP COLUMN IF EXISTS sport_attributes;
DELETE FROM public.sport_positions WHERE sport_code = 'TENNIS';
DELETE FROM public.sports WHERE code = 'TENNIS';
