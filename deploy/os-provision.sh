#!/bin/bash
# The installer runs this after the migrations (maludb-os.json: database.provision). Idempotent.
# It seeds what SQL cannot: the methodology from methodology/ and the installation's key (bin/seed.php).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p storage/attachments storage/transfers
php bin/seed.php
