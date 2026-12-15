# BillShield web app

The repository root builds both the landing site at `/` and the Flutter app at `/app/`. The `website/` directory contains the landing site.

## Connect Supabase

Apply the files in `supabase/migrations/` in order. For an existing database that already has the initial schema, apply only the later estimate snapshot migration. The existing owner-only policy on `electricity_bills` applies to estimate snapshots as well.

Use the project URL and public publishable or legacy anon key for `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. Never put a service-role or secret key in a Flutter build. Set the deployed origin as the Supabase Auth Site URL and allow any localhost or preview origins used for email confirmation.

## Build on Vercel

In the BillShield Vercel project, leave Root Directory blank and set both Supabase variables for the deployment environments you use. The root `vercel.json` runs `scripts/build-web.sh` and serves `build/vercel`.

For a local preview without cloud sync:

```sh
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080
```

To test against Supabase locally, add the two values with `--dart-define` flags. Verify sign-up and confirmation, sign-in, an estimate saved to History, and the same estimate opening with its itemized breakdown in a second signed-in browser. Sign out to confirm account estimates are hidden.

## Residential estimate coverage

The app uses the A-1 schedule in S.R.O. 279(I)/2026 for issue dates from 12 February through 31 December 2026. The estimate accepts bill amounts for fuel charges, GST, and other charges or credits. For the notified September and December quarterly adjustment windows, it can calculate the standard charge automatically, with an override for the amount printed on the bill. The calculator covers ordinary residential bills, including lifeline, protected, unprotected, and time-of-use service. Prepaid, solar settlement and special-purpose tariffs follow separate rules.

- [IESCO residential tariff guide](https://www.iesco.com.pk/tariff-guide)
- [S.R.O. 279(I)/2026](https://nepra.org.pk/tariff/Tariff/Notifications/2026/02%20Feb/S.R.O.%20279%281%292026%20dated%2012-02-2026.pdf)
- [September quarterly adjustment](https://nepra.org.pk/tariff/Tariff/Notifications/2026/09%20Sep/SRO%201501%28I%29-2026%20Dated%2007-09-2026.pdf)
- [December quarterly adjustment](https://nepra.org.pk/tariff/Tariff/Notifications/2026/12%20Dec/SRO%202356%28I%29-2026%20Dated%2009-12-2026.pdf)
