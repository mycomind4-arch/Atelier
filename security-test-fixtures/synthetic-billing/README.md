# Synthetic billing credential fixtures

These files contain fabricated, nonfunctional strings for testing the repository secret scanner. They are not credentials and must never be used with payment services.

The `.env.billing` fixture exercises assignment-based detection for Stripe secret/restricted/webhook fields, PayPal client secrets, Plaid secrets, Shopify Admin API/shared-secret fields, and Paddle API keys. Each value is intentionally prefixed `SBX_TEST_ONLY_` so GitHub push protection does not mistake it for a real provider token.

The `.env.example` file is a negative control. Placeholder values and runtime environment references should not be reported as confirmed credentials.

Provider-specific token-shape matching is also covered by local unit tests using fabricated values that are never committed to GitHub. GitHub push protection correctly blocks real-looking Stripe test-key prefixes, even when those values are fake.
