# Environment configuration

The app reads its Supabase settings at build time from a JSON file passed with
`--dart-define-from-file`. Real files are git-ignored; only `example.json` is
committed.

| File | Use |
|---|---|
| `env/local.json` | Local Supabase from `supabase start` (`APP_ENV: local`, http allowed) |
| `env/dev.json` | Development Supabase project (`APP_ENV: development`) |
| `env/prod.json` | Production Supabase project (`APP_ENV: production`) |

Create one by copying the example:

```bash
cp env/example.json env/dev.json   # then fill in your values
flutter run --dart-define-from-file=env/dev.json
flutter build appbundle --dart-define-from-file=env/prod.json
```

Keys:

- `APP_ENV`: `local`, `development` or `production`.
- `SUPABASE_URL`: the project URL from Supabase → Project Settings → API.
- `SUPABASE_PUBLISHABLE_KEY`: the **publishable** (or legacy `anon`) key.

Never use the `service_role` / secret key. The app refuses to start if the key
looks like one, and it must never be committed or logged anywhere.

If a value is missing, the app shows a configuration error screen instead of
starting.

Note: values passed with `--dart-define` are compiled into the app binary.
That is expected for the publishable key, which is designed to be public and is
protected by Row Level Security.
