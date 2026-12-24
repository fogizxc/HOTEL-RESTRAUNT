# db
Migrations are `docs/build/schema/*.sql` (single source; applied with psql by `make db-reset` / the deploy job as `hos_owner`). New migrations are added next to them as `NN_<phase>_<change>.sql` (never edit shipped files). `db/seed/` holds synthetic seed scripts (see `docs/build/SEED_DATA.md`).
