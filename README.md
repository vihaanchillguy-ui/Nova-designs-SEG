# Studio Link | SEG × Nova Designs

A GitHub Pages collaboration front end for SEG and Nova Designs, using Supabase for authentication, shared real-time chat, member profiles and file storage.

## 1. Create the Supabase project
1. Create a Supabase project at https://supabase.com.
2. Open **SQL Editor**, paste all of `supabase-schema.sql`, and run it.
3. In **Project Settings → API**, copy the Project URL and anon/public key.
4. In `app.js`, replace `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_ANON_KEY`. The anon key is intended for browser use; never use a service-role key here.
5. In **Authentication → URL Configuration**, add your GitHub Pages URL to Site URL and Redirect URLs, for example `https://vihaanchillguy-ui.github.io/Nova-designs-SEG/`.

## 2. Publish with GitHub Pages
1. Open this repository's **Settings → Pages**.
2. Under Build and deployment, choose **Deploy from a branch**.
3. Select `main` and `/ (root)`, then Save.
4. Wait for the Pages deployment. The site URL is shown on the Pages settings screen.

## 3. Create the two operations leads
1. Each operations lead creates their own account on the website and chooses their organisation when signing up.
2. In Supabase **Authentication → Users**, find each person's user UUID.
3. In SQL Editor, run the matching promotion statement at the bottom of `supabase-schema.sql`, replacing the placeholder with that person's UUID. One lead must be assigned to SEG and the other to Nova Designs.
4. Each admin can then edit usernames and ranks for members of their own organisation only. Do not share one admin login between people.

## Included
- SEG / Nova Designs workspace selector, with a switch in Settings.
- Email/password registration and login.
- Shared real-time chat for both organisations.
- Multiple image and file attachments, with a 20 MB per-file limit.
- Shared file library view.
- Organisation-scoped operations admin member management.
- Responsive desktop and mobile layout.

## Security and limitations
- Supabase Row Level Security protects profile and message operations.
- GitHub Pages hosts the static website; Supabase provides the live backend.
- The browser uses only the Supabase anon/public key. Never commit a service-role key, passwords or private credentials.
- The file bucket is private. For production, replace public URL display in the front end with signed URLs and add stricter file-type validation and moderation.
- Workspace switching changes the active display context, not the user's organisation or permissions. Admins cannot manage the other organisation.
