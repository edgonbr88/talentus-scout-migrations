-- migrate:up
CREATE TABLE IF NOT EXISTS public.payment_invitation_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v7(),
    athlete_id UUID NOT NULL REFERENCES public.athletes(id) ON DELETE CASCADE,
    recipient_user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    recipient_email VARCHAR(255) NOT NULL,
    sent_by_admin_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    discount_code_id UUID REFERENCES public.discount_codes(id) ON DELETE SET NULL,
    discount_code_snapshot VARCHAR(50),
    sent_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_payment_invitations_athlete_sent
    ON public.payment_invitation_logs (athlete_id, sent_at DESC);

-- migrate:down
DROP INDEX IF EXISTS public.idx_payment_invitations_athlete_sent;
DROP TABLE IF EXISTS public.payment_invitation_logs;
