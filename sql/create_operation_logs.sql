-- Migration: Create public.operation_logs for backend reliability,
-- success/failure tracking, fallback monitoring, and latency metrics.
-- Run this once in the Supabase SQL Editor.

CREATE TABLE IF NOT EXISTS public.operation_logs (
    id BIGSERIAL PRIMARY KEY,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    user_id UUID NULL REFERENCES auth.users(id) ON DELETE SET NULL,
    operation TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('success', 'failed', 'fallback')),
    duration_ms INTEGER NULL,
    error_type TEXT NULL,
    error_message TEXT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb
);

-- Indexes for fast admin health dashboard & error explorer queries
CREATE INDEX IF NOT EXISTS idx_operation_logs_timestamp
    ON public.operation_logs (timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_operation_logs_op_status_ts
    ON public.operation_logs (operation, status, timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_operation_logs_status_ts
    ON public.operation_logs (status, timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_operation_logs_user_ts
    ON public.operation_logs (user_id, timestamp DESC);

-- Enable RLS with no public policies so only the backend service_role
-- (supabase_admin) can insert or query operation logs.
ALTER TABLE public.operation_logs ENABLE ROW LEVEL SECURITY;

-- Optional maintenance query (run periodically if the table grows large):
-- DELETE FROM public.operation_logs WHERE timestamp < NOW() - INTERVAL '90 days';
