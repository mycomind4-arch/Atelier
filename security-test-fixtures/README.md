# Synthetic GitHub secret-scanning test fixtures

This directory exists solely to validate the sbxfind GitHub scanner against files hosted by GitHub.

Every credential-looking value below is fabricated, nonfunctional test data. No real service tokens, passwords, private keys, or account identifiers are present. Do not use these values. Keep this branch isolated and delete it after the test.

Expected behavior:
- Flag high-entropy values assigned to secret-like variable names in the fixture files.
- Do not flag environment-variable references or obvious placeholders in the negative-control file.
- Report repository paths and finding metadata without exposing raw values.
