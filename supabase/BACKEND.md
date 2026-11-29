# Moments Salon – Backend (Supabase)

Project: **salon app** · URL `https://noxsuvvxgmfvwahaugnc.supabase.co` · region ap-northeast-1 (Free plan).
Only the *publishable* key is in the app (`lib/core/config/supabase_config.dart`). Never put a service-role key in the app.

## What is set up
| Part | What it does |
|---|---|
| **Auth** | Email + password. A database trigger creates a `profiles` row for every sign-up and **always** gives it the role `customer`. |
| **Tables** | `profiles`, `salon_settings` (1 row), `services`, `offers`, `appointments`, `appointment_services`, `appointment_status_history`, `messages`, `reviews`, `notifications`, `blocked_slots` |
| **Row Level Security** | On every table. A customer sees only their own profile, bookings, chat, reviews and notifications. The owner sees everything and is the only one who can edit services, offers, settings and decide bookings. |
| **Checked functions (RPC)** | `available_slots`, `create_appointment`, `set_appointment_status`, `mark_paid`, `request_cancellation`, `request_reschedule`, `owner_conversations`, `mark_messages_read`, `review_stats`. Bookings are never written directly by the app. |
| **Storage** | Public-read bucket `salon-media` (JPG/PNG/WebP/MP4, max 20 MB). Only the owner can upload, replace or delete. |
| **Realtime** | Live updates for `messages`, `notifications` and `appointments`. |
| **Starter data** | 6 services and 2 offers (the owner edits them in the app). Address, phone and WhatsApp are empty until the owner fills them in Salon settings. |

## Added for the university project proposal (migrations 07-08)
| Proposal feature | How it works |
|---|---|
| **Staff panel** | New role `staff`. The owner adds a person who has *registered in the app* (More > Staff > Add by email); they get the Staff panel. Staff see **only** the appointments assigned to them, their daily schedule and booking details, and can mark a **confirmed** appointment *Completed* or *No-show*. Nothing else. |
| **Manage staff and assigned appointments** | Owner: More > Staff (add / remove), and on any appointment: *Assigned staff > Assign / Change*. The staff member gets a notification. Customers never choose staff. |
| **Beauty & Wellness Corner** | `wellness_tips` table (skincare / haircare / hygiene). Home shows a daily tip per category; "All tips" lists everything. The owner manages tips in More > Wellness tips. 9 starter tips are included. |
| **Deals: pictures, description, validity dates, templates** | Offers now have a description, start / end dates, a picture and an on/off switch. Ready-made templates (Bridal package, Festival special, Weekday hair, First visit) pre-fill title, description, discount and duration. The owner can edit, hide / publish and delete any offer. Offer tabs: Active / Scheduled / Expired-hidden. |
| **Salon pictures** | `gallery_images`. The owner adds / deletes photos (More > Gallery); customers see them on Home. |
| **Working hours and holidays** | Opening / closing time and closed weekdays in Salon settings, plus More > Holidays & blocked time (whole days or hours) which removes those times from booking. |
| **About the salon** | A description field in Salon settings, shown on Home. |

To make someone staff: they register in the app first, then the owner adds their email under More > Staff.

## Deals you can book, voice notes and push (migrations 10-13)
| Feature | How it works |
|---|---|
| **Book this deal** (10) | A deal is linked to services (`service_ids`). "Book this deal" fills the booking with those services; `create_appointment(..., p_offer_id)` checks on the server that the deal is live and the services match exactly, then charges the **deal price** and stores the deal title and discount on the booking. If the owner has hidden one of the deal's services, the deal cannot be booked (the app says so). |
| **Voice notes in chat** (11) | `messages.audio_path` + `audio_seconds` (max 5 min; the app caps recordings at 2 min). Files go to the **private** bucket `chat-audio` under `<customer id>/<time>.m4a`. Only that customer and the owner can upload or hear them; the app plays them through 1-hour signed links. Notifications and the owner inbox show "Voice message". |
| **Push notifications** (12-13) | The app saves each phone's Firebase token in `device_tokens` (`register_device_token`). A trigger on `notifications` calls the Edge Function **`send-push`**, which sends the push through Firebase Cloud Messaging and marks the row `pushed_at` so it is sent only once. It needs the secret **`FCM_SERVICE_ACCOUNT`** (Firebase service-account JSON) set in Dashboard > Edge Functions > Secrets. Until then nothing is sent, and the app works normally with in-app live notifications. |
| **Staff leave** (15) | Staff apply for leave (Account > My leave); the owner approves or rejects in More > Staff leave. Approval unassigns that person's pending/confirmed appointments on those days, and `assign_staff` refuses staff on approved leave. Tables/functions: `leave_requests`, `request_leave`, `cancel_leave`, `decide_leave`. |

| **Chat: reply, seen, clear** (17-18) | `messages.reply_to / reply_preview / reply_role` (a reply must point at a message of the same conversation, checked by `reply_target_ok`). Ticks: one tick = sent, two light-blue ticks = seen (`read_at`, set by `mark_messages_read`). **Clear chat** (`clear_chat`, table `chat_clears`) hides the messages for ONE person only; the other person keeps them. The app applies live events one by one (insert / seen / delete) instead of reloading the whole chat. |

### Push notifications do not arrive? Checklist
1. **Secret:** Dashboard > Edge Functions > Secrets > `FCM_SERVICE_ACCOUNT` = the full JSON of a Firebase service-account key (Firebase console > Project settings > Service accounts > Generate new private key). Without it the function answers "FCM_SERVICE_ACCOUNT secret is missing" and nothing is sent. Check with: `select status_code, content from net._http_response order by created desc limit 5;`
2. **Token:** `select count(*) from public.device_tokens;` must be at least the number of phones (the app saves it after login).
3. **Phone:** Android 13+ must have notifications allowed for the app (the app asks once). The app shows a pop-up itself while it is open; when it is closed Android shows it (channel `moments_default`, high priority).
4. Only notifications created AFTER the secret was added are pushed.

**Lesson:** Supabase `.order('col')` sorts **descending** by default. Always write `ascending: true` for oldest-first lists (chat, services).

## Booking rules enforced by the database
* A request starts as **Pending**; only the owner can **Confirm** it.
* The price and duration are calculated from the `services` table on the server and saved as a snapshot, so later price edits never change old bookings.
* Free times come from `available_slots` (Pakistan time): opening hours, closed weekdays, blocked periods, minimum notice, booking window and confirmed appointments.
* Approving checks availability **again** under a lock, so two requests for the same time cannot both be confirmed.
* Cancel / reschedule requests follow the owner's `cancel_hours` / `reschedule_hours` (default 12 h).
* A customer can have at most 5 pending requests.
* A review is allowed only for your own **Completed** appointment, once.

## Create the owner account (private – there is no public owner sign-up)
1. Supabase Dashboard → **Authentication → Users → Add user → Create new user**. Enter the owner's email and a strong password and tick **Auto Confirm User**.
2. Dashboard → **SQL Editor**, run (replace the email):
   ```sql
   update public.profiles set role = 'owner' where email = 'OWNER_EMAIL_HERE';
   ```
3. Sign in to the app with that email: the Owner area opens.

## Easier testing: turn off email confirmation (development only)
Dashboard → **Authentication → Providers → Email → Confirm email → OFF**.
With it ON, a new customer must click the link in their email before signing in.

## Test checklist
1. Register a customer → Home shows services, deals and the salon details.
2. Services → pick 2 services → Continue → choose a date and time → Submit. You get a **Pending** booking.
3. Sign out, sign in as the owner → Dashboard shows 1 pending request → **Approve**.
4. Back as the customer: the booking is **Confirmed** and a notification appears (no refresh needed).
5. Chat: customer sends a message → the owner's Messages inbox shows it live → reply.
6. Owner: Mark completed → Mark paid. Customer: Profile → Write a review.
7. Owner: Services → edit a price, upload a photo; customers see it. Old bookings keep their old price.
8. Customer: request a cancellation inside / outside the 12-hour limit (the second is refused).
9. Two customers request the same time: approve one, the other approval is refused with a conflict message.

## Good to know
* Security advisor notes about `SECURITY DEFINER` functions are expected: those functions are the checked entry points and each one verifies who is calling.
* Free plan: projects can pause after inactivity; compress photos before upload; check Storage and bandwidth in the dashboard regularly.
* Push notifications are built (see above) but stay silent until `FCM_SERVICE_ACCOUNT` is added. Test them on a real phone with the app **fully restarted** (`flutter run`).
* Turn on **Leaked password protection** (Dashboard > Authentication > Passwords) and change the weak owner password before real use.
* The Pir Mahal address, phone and WhatsApp are still empty: the owner enters them in More > Salon settings (the Call button needs the phone).
* Test voice notes: send one from the customer, then play it as the owner; check a customer cannot open another customer's audio.
* Test deals: Home > a deal > Book this deal > pick a time; the price must equal the deal price.

## Update: reminders, review photos with owner reply, Google sign-in (migration 19)
* **Reminders**: the function send_appointment_reminders() runs every 5 minutes through pg_cron. It notifies the customer one hour before a confirmed appointment and, from 6 PM Pakistan time, the evening before. Each reminder is sent once (table ppointment_reminders). The notification becomes a push through the existing trigger.
* **Photo reviews and owner reply**: eviews.photo_path (private bucket eview-photos, a customer uploads into their own folder and the trigger checks the path), eviews.owner_reply, function eply_to_review (owner only). Owner: More > Customer reviews. The customer sees the reply on the appointment.
* **Google sign-in**: the button shows only after the Web client ID is put in lib/core/config/google_config.dart. Setup: Google Cloud Console > OAuth consent screen, then an **Android** OAuth client (package com.example.moments_salon plus the SHA-1 of the signing key) and a **Web application** client. Supabase > Authentication > Providers > Google: enable, paste the Web client ID and secret, switch on **Skip nonce check**. New Google users become customers; booking asks for a phone number first.

## Push fix: service_role grants
If pushes never arrive and the `send-push` response is always "skipped", the Edge Function (role `service_role`) has no table permissions. Run once:
```sql
grant usage on schema public to service_role;
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
alter default privileges in schema public grant select, insert, update, delete on tables to service_role;
```
(Applied to the live project as migration `grant_service_role_for_push`.)