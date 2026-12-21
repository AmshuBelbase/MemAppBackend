# Welcome to Katch

## What is Katch?
Katch is your ultimate personal assistant and "second brain" that fits right in your pocket. Designed for people on the move, it allows you to capture fleeting thoughts, track your expenses, and set reminders instantly using just your voice. 

Instead of fumbling through complex menus, typing out long notes, or using three different apps for your calendar, finances, and to-do lists, you simply speak naturally. Katch listens, understands what you need, and organizes your life for you AUTOMATICALLY !!

## Magic Features
- **Unmatched Ease of Use:** Forget complex menus or endless typing. Just tap the microphone and speak your mind—or type if you prefer. Katch's AI instantly parses your input, understands the context, and automatically organizes everything into tasks, budgets, and memories without any manual data entry.
- **Ask Your Memory Vault:** Never forget a detail again. You can chat with your memories like you would a real person. Ask, *"What book did John recommend to me last month?"* and Katch will instantly find the answer from your past notes.
- **Advanced Smart Reminders:** 
  - Say, *"Remind me to call the dentist tomorrow at 3 PM"* and it auto-schedules. 
  - Need repetition? Tell it to *"remind me to take pills every day at 8 AM"* and it sets a **recurring reminder**.
  - **Offline Alarms:** Katch uses native device alarms. Even if you are entirely offline, on an airplane, or the app is closed, your phone will ring to remind you.
- **Stay on Track:** Beyond offline alarms, Katch proactively taps you on the shoulder with online push notifications and a helpful email digest so nothing slips through the cracks.
- **Comprehensive Finance Tracking:**
  - **Personal Budgeting:** Say, *"I spent Rs 45 on groceries."* Katch extracts the expense, maps it to a customizable category (like 'Groceries'), and updates your dynamic Pie/Bar charts and net balance KPIs.
  - **Splitwise Integration:** Going out with friends? Say, *"Split a 200 Rs taxi with Sarah & John."* Katch detects the split, automatically calculates who owes whom, and perfectly tracks your debts & credits in a dedicated Split section.
- **Bank-Level Security:** Secure your data with robust Google OAuth or standard email OTP. Only you can access your personal vault, backed by Row-Level Security in the cloud.

## Who is this App For?
- **Busy Professionals & Creatives:** Perfect for when you get your best ideas while driving, walking the dog, or simply away from a keyboard.
- **Freelancers & Roommates:** Effortlessly track daily expenses, manage receipts, or split bills on the fly without navigating clunky accounting apps.
- **Productivity Enthusiasts:** Anyone looking for a frictionless personal assistant that actually remembers everything you tell it—and proactively reminds you when it matters most.

## How to Get the APP?
1. **Install App:** Download and Install from [link](https://github.com/AmshuBelbase/Katch/releases/latest) by clicking katch-v(latest_version).apk under Assets.
2. **Sign Up:** Create a free account securely using your email or Google account.
3. **Speak Your Mind:** Tap the microphone on the home screen and talk naturally. Try saying: *"I need to renew my passport before next Friday"* or *"Paid 12 rupees for a tea"*.
4. **Let the App Work:** Sit back and relax. Katch will instantly organize your note, extract the "Renew Passport" task, and quietly schedule your reminder.
5. **Chat & Search:** Need to find an old thought? Go to the Chat tab and just ask for it.
6. **Get Reminded:** When a deadline approaches, your phone will buzz to remind you. It’s that easy!


# Are you a developer like me?

### KATCH - Backend

This is the FastAPI backend for the Katch project. It acts as the core engine powering the voice transcriptions, AI processing, scheduling, and notifications.

## Features

- **Frictionless Ingestion**: Accepts raw audio or text. Users simply record voice and the AI handles the rest automatically. Streams audio to Groq's `whisper-large-v3` (with automatic HTTP `429` fallback to `whisper-large-v3-turbo`) for instant, high-accuracy text transcription.
- **AI Brain, Vector Search & Multi-Turn Chat**: Vectorizes raw text using Google's Gemini embeddings (`gemini-embedding-001`) and performs Cosine Similarity searches via Supabase's `pgvector`. `POST /api/chat` (5 chats/user/day, legacy `GET` kept for compatibility) supports complete recent session history up to 10,000 chars and uses a `qwen/qwen3.8-27b` intent router (zero hardcoded keywords) to isolate `personal_finance`, `splits`, `reminders`, and `notes` contexts—combining exact pre-computed DB totals/balances/pending reminders and compact itemized ledgers (only when needed) while dropping stale turns on topic switches. Final synthesis runs on `openai/gpt-oss-120b`.
- **Advanced LLM Extraction & Scheduling**: Reminder extraction (`qwen/qwen3.8-27b`) detects tasks, dates, and recurring CRON schedules, while transaction extraction (`openai/gpt-oss-120b`) classifies expenses, incomes, and splits.
- **Financial Categorization (Personal & Split)**: Intelligent classification of expenses, incomes, and split transactions. Multiple personal `expense` items sharing the same `(category, currency)` within a single note are deterministically grouped and summed into one row with combined item names (`income` and `split` rows stay separate). Monthly recategorization and `/api/finance/balance` name lookups run on `qwen/qwen3.8-27b`.
- **Automated Notifications, History & Offline Support**: Cron-triggered workers (`/api/internal/check-reminders` and `/api/internal/daily-drops`) dispatch push notifications (via FCM), morning Daily Drops, dynamic-window weekly feature spotlights (500-token multicast batches), and consolidated email digests (via Brevo API). Overdue non-recurring pushes fire once inside `[-60m, +15m]` and stop after 60 minutes overdue so on-device 6-hour alarms can take over. Every sent push is logged once per unique user to `notification_history` and served via `/api/notifications` endpoints (`GET`, `PUT /read-all`, `PUT /{id}/read`, `DELETE /{id}`, `DELETE`). Lightweight notification copy uses `openai/gpt-oss-20b` with persistent Supabase `ai_copy_cache` fallback (last AI copy → template), and `fcm_tokens` are checked before calling Groq.
- **Custom OTP Authentication**: Implements dynamic 6-digit OTP generation and verification endpoints, seamlessly integrating with Supabase Auth while utilizing custom Brevo email templates.

## Setup Instructions

1. Ensure you have Python 3.10+ installed.
2. Create and activate a virtual environment:
   ```bash
   python -m venv .venv
   source .venv/bin/activate  # On Windows use: .venv\Scripts\activate
   ```
3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
4. Configure your environment variables in `.env`:
   - `GROQ_API_KEY`
   - `GEMINI_API_KEY`
   - `SUPABASE_URL`
   - `SUPABASE_KEY`
   - `SUPABASE_SERVICE_ROLE_KEY`
   - `BREVO_API_KEY`
   - `BREVO_SENDER_EMAIL`
   - `CRON_SECRET`
5. Ensure the Supabase `ai_copy_cache` table exists with RLS enabled (accessed via `supabase_admin` / `SUPABASE_SERVICE_ROLE_KEY`):
   ```sql
   CREATE TABLE IF NOT EXISTS public.ai_copy_cache (
       cache_key TEXT PRIMARY KEY,
       title TEXT NOT NULL,
       body TEXT NOT NULL,
       updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
   );
   ```
6. Ensure the Supabase `notification_history` table exists with RLS enabled (stores per-user push notification history for reminders, Daily Drops, feature spotlights, and admin updates):
   ```sql
   CREATE TABLE IF NOT EXISTS public.notification_history (
       id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
       user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
       title TEXT NOT NULL,
       body TEXT NOT NULL,
       category TEXT NOT NULL DEFAULT 'general',
       target_screen TEXT,
       metadata JSONB DEFAULT '{}'::jsonb,
       is_read BOOLEAN NOT NULL DEFAULT FALSE,
       created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
   );

   CREATE INDEX IF NOT EXISTS idx_notification_history_user_created
       ON public.notification_history (user_id, created_at DESC);

   ALTER TABLE public.notification_history ENABLE ROW LEVEL SECURITY;

   CREATE POLICY "Users can view their own notifications"
       ON public.notification_history FOR SELECT
       USING (auth.uid() = user_id);

   CREATE POLICY "Users can update their own notifications"
       ON public.notification_history FOR UPDATE
       USING (auth.uid() = user_id);

   CREATE POLICY "Users can delete their own notifications"
       ON public.notification_history FOR DELETE
       USING (auth.uid() = user_id);
   ```
7. Place your Firebase Admin SDK configuration at `firebase-adminsdk.json`.
8. Run the server:
   ```bash
   uvicorn main:app --reload --host 0.0.0.1 --port 8000
   ```
