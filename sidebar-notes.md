flutter clean
flutter pub get
flutter build web --release
firebase deploy --only hosting

TODO AND FUNCTIONS TO ADD

Hold Orders (Suspend / Resume)
What: Allow the cashier to "hold" the current cart and retrieve it later (e.g., if a customer needs to leave and come back).

Why: Reduces frustration and prevents losing a large order.

Implementation: Save the cart state (items, discounts, tax) to a local database or Supabase with a unique token. Provide a "Hold Orders" list on the dashboard.

