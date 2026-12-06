# CCG backend

Node.js + Express + MongoDB API for the CCG app (cleaned copy of the old `card_centring` backend).

- Copy `.env.example` to `.env` and fill it in.
- `FIREBASE_SERVICE_ACCOUNT_JSON` must hold the Firebase service-account JSON (one line). It is no longer in the code.
- `npm install` then `npm start`.

New in CCG:
- `GET /api/v1/card-detect/stats` — card count, favourites, grade mix, estimated value.
- `GET /api/v1/card-detect/usage` — scans saved this month.
