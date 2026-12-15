-- migrate:up
CREATE TABLE IF NOT EXISTS public.sports (
    code VARCHAR(30) PRIMARY KEY,
    name VARCHAR(80) NOT NULL,
    laterality_label VARCHAR(40) NOT NULL,
    display_order INT NOT NULL DEFAULT 1,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS public.sport_positions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v7(),
    sport_code VARCHAR(30) NOT NULL REFERENCES public.sports(code) ON DELETE CASCADE,
    name VARCHAR(80) NOT NULL,
    display_order INT NOT NULL DEFAULT 1,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_sport_positions_sport_name UNIQUE (sport_code, name)
);

CREATE INDEX IF NOT EXISTS idx_sport_positions_sport_order
    ON public.sport_positions (sport_code, display_order);

-- Seed de los 6 deportes iniciales
INSERT INTO public.sports (code, name, laterality_label, display_order, is_active) VALUES
    ('FOOTBALL',   'Fútbol',     'Pierna hábil', 1, TRUE),
    ('FUTSAL',     'Futsal',     'Pierna hábil', 2, TRUE),
    ('VOLLEYBALL', 'Voleibol',   'Perfil hábil', 3, TRUE),
    ('BASKETBALL', 'Básquetbol', 'Perfil hábil', 4, TRUE),
    ('BASEBALL',   'Béisbol',    'Perfil hábil', 5, TRUE),
    ('WATER_POLO', 'Waterpolo',  'Perfil hábil', 6, TRUE)
ON CONFLICT (code) DO NOTHING;

-- Seed de las 42 posiciones oficiales por deporte
INSERT INTO public.sport_positions (sport_code, name, display_order, is_active) VALUES
    -- Fútbol (10)
    ('FOOTBALL', 'Portero', 1, TRUE),
    ('FOOTBALL', 'Defensa Central', 2, TRUE),
    ('FOOTBALL', 'Lateral Derecho', 3, TRUE),
    ('FOOTBALL', 'Lateral Izquierdo', 4, TRUE),
    ('FOOTBALL', 'Mediocampista Defensivo', 5, TRUE),
    ('FOOTBALL', 'Mediocampista Central', 6, TRUE),
    ('FOOTBALL', 'Mediocampista Ofensivo', 7, TRUE),
    ('FOOTBALL', 'Extremo Derecho', 8, TRUE),
    ('FOOTBALL', 'Extremo Izquierdo', 9, TRUE),
    ('FOOTBALL', 'Delantero Centro', 10, TRUE),
    -- Futsal (6)
    ('FUTSAL', 'Portero', 1, TRUE),
    ('FUTSAL', 'Cierre (Fijo)', 2, TRUE),
    ('FUTSAL', 'Ala Derecho', 3, TRUE),
    ('FUTSAL', 'Ala Izquierdo', 4, TRUE),
    ('FUTSAL', 'Pívot', 5, TRUE),
    ('FUTSAL', 'Universal', 6, TRUE),
    -- Voleibol (5)
    ('VOLLEYBALL', 'Levantador (Armador)', 1, TRUE),
    ('VOLLEYBALL', 'Opuesto', 2, TRUE),
    ('VOLLEYBALL', 'Punta Receptor (Atacante Exterior)', 3, TRUE),
    ('VOLLEYBALL', 'Central (Bloqueador Central)', 4, TRUE),
    ('VOLLEYBALL', 'Líbero', 5, TRUE),
    -- Básquetbol (5)
    ('BASKETBALL', 'Base (Armador)', 1, TRUE),
    ('BASKETBALL', 'Escolta', 2, TRUE),
    ('BASKETBALL', 'Alero', 3, TRUE),
    ('BASKETBALL', 'Ala-Pívot', 4, TRUE),
    ('BASKETBALL', 'Pívot (Centro)', 5, TRUE),
    -- Béisbol (10)
    ('BASEBALL', 'Lanzador (Pitcher)', 1, TRUE),
    ('BASEBALL', 'Receptor (Catcher)', 2, TRUE),
    ('BASEBALL', 'Primera Base (1B)', 3, TRUE),
    ('BASEBALL', 'Segunda Base (2B)', 4, TRUE),
    ('BASEBALL', 'Tercera Base (3B)', 5, TRUE),
    ('BASEBALL', 'Campocorto (Shortstop)', 6, TRUE),
    ('BASEBALL', 'Jardinero Izquierdo (LF)', 7, TRUE),
    ('BASEBALL', 'Jardinero Central (CF)', 8, TRUE),
    ('BASEBALL', 'Jardinero Derecho (RF)', 9, TRUE),
    ('BASEBALL', 'Bateador Designado / Utility', 10, TRUE),
    -- Waterpolo (6)
    ('WATER_POLO', 'Portero', 1, TRUE),
    ('WATER_POLO', 'Boya (Centro Atacante)', 2, TRUE),
    ('WATER_POLO', 'Defensa de Boya (Marcador Central)', 3, TRUE),
    ('WATER_POLO', 'Extremo Derecho', 4, TRUE),
    ('WATER_POLO', 'Extremo Izquierdo', 5, TRUE),
    ('WATER_POLO', 'Lateral / Armador', 6, TRUE)
ON CONFLICT (sport_code, name) DO NOTHING;

-- Columna sport_code en athletes (default FOOTBALL para retrocompatibilidad)
ALTER TABLE public.athletes
    ADD COLUMN IF NOT EXISTS sport_code VARCHAR(30) NOT NULL DEFAULT 'FOOTBALL'
        REFERENCES public.sports(code);

CREATE INDEX IF NOT EXISTS idx_athletes_sport_directory
    ON public.athletes (sport_code, birth_date, primary_position, current_club_id);

-- Relación N:M clubes polideportivos
CREATE TABLE IF NOT EXISTS public.club_organization_sports (
    club_id UUID NOT NULL REFERENCES public.clubs_organizations(id) ON DELETE CASCADE,
    sport_code VARCHAR(30) NOT NULL REFERENCES public.sports(code) ON DELETE RESTRICT,
    PRIMARY KEY (club_id, sport_code)
);

CREATE INDEX IF NOT EXISTS idx_club_organization_sports_sport
    ON public.club_organization_sports (sport_code);

INSERT INTO public.club_organization_sports (club_id, sport_code)
SELECT id, 'FOOTBALL' FROM public.clubs_organizations
ON CONFLICT DO NOTHING;

-- Relación N:M deportes de interés por scout
CREATE TABLE IF NOT EXISTS public.scout_profile_sports (
    scout_profile_id UUID NOT NULL REFERENCES public.scout_profiles(id) ON DELETE CASCADE,
    sport_code VARCHAR(30) NOT NULL REFERENCES public.sports(code) ON DELETE RESTRICT,
    PRIMARY KEY (scout_profile_id, sport_code)
);

CREATE INDEX IF NOT EXISTS idx_scout_profile_sports_sport
    ON public.scout_profile_sports (sport_code);

INSERT INTO public.scout_profile_sports (scout_profile_id, sport_code)
SELECT id, 'FOOTBALL' FROM public.scout_profiles
ON CONFLICT DO NOTHING;

-- migrate:down
DROP INDEX IF EXISTS public.idx_scout_profile_sports_sport;
DROP TABLE IF EXISTS public.scout_profile_sports;
DROP INDEX IF EXISTS public.idx_club_organization_sports_sport;
DROP TABLE IF EXISTS public.club_organization_sports;
DROP INDEX IF EXISTS public.idx_athletes_sport_directory;
ALTER TABLE public.athletes DROP COLUMN IF EXISTS sport_code;
DROP INDEX IF EXISTS public.idx_sport_positions_sport_order;
DROP TABLE IF EXISTS public.sport_positions;
DROP TABLE IF EXISTS public.sports;
