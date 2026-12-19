# Mazaya admin

The web portal for running Mazaya, a program that gives a company's employees and their families discounts at local shops.
Administrators use it to decide who joins, which shops and offers appear, and to follow how the program is used.

Built with Flutter Web. Arabic first (right to left), with English. The API it talks to is the
[Mazaya backend](https://github.com/MohammadMousa/mazaya).

[![Watch the Mazaya demo](https://img.youtube.com/vi/8s-oXrlK_X8/hqdefault.jpg)](https://youtu.be/8s-oXrlK_X8)

Video demo of Mazaya, including this portal.

## Features

- **Dashboard:** key figures compared with the previous period, daily or weekly use, most used offers, top shops and use by
  tab, for any date range. Export all data to Excel.
- **Approvals:** new employees, family members to add or remove, phone number changes, shop registrations, and new or
  edited offers, with changed fields highlighted. Filter by type, approve or reject with a reason, review past decisions.
- **Employees and families:** search, add, edit, suspend, view family members, and import from Excel or CSV.
- **Tabs:** the categories offers are listed under, with subcategories, ordering, hiding and seasonal dates.
- **Merchants:** shop details, branches and cashiers; pause or resume a shop's offers.
- **Offers:** every offer with its discount, tabs, end date and state.
- **Reports:** complaints about shops, filtered by status; mark handled, reopen, or pause the shop's offers.
- **Settings:** country, currency, time zone and program limits, each with an explanation.
- **Admins and audit:** admin accounts and a readable log of who did what.

Sign-in takes a username, a password and a code from an authenticator app.

## Screenshots

![Dashboard with key figures, daily use and top offers](docs/screenshots/01-dashboard.png)

Dashboard

![Pending requests as cards with filters by type](docs/screenshots/02-approvals.png)

Approvals

![Reports on shops with their status](docs/screenshots/03-reports.png)

Reports

![Employee list with family counts and status](docs/screenshots/04-employees.png)

Employees and families

## Run

You need the Flutter SDK (Dart 3.12 or later), Docker, and the
[backend](https://github.com/MohammadMousa/mazaya) running on port 8085.

    ./build.sh && docker compose up -d      # http://localhost:7001

The first administrator is created by the backend from `MAZAYA_ADMIN_USERNAME` and `MAZAYA_ADMIN_PASSWORD` in its
`.env`. On the first sign-in, scan the QR code with an authenticator app.

To point the portal at another API address:

    API_BASE_URL=https://api.example.com ./build.sh

The backend only accepts browser requests from the origins in `MAZAYA_CORS_ORIGINS`
(`http://localhost:7001` and `:7002` by default). To host the portal elsewhere, set that variable on the backend;
its `docker-compose.yml` does not pass it through yet, so add it under the service's `environment` too.

## Development

    flutter run -d chrome --web-port 7001
    flutter analyze

`lib/screens/` holds the screens, `lib/api.dart` the API client, and `lib/ui.dart` the shared widgets.
