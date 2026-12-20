#!/usr/bin/env bash
# Starts MongoDB and NodeGoat in one container (used for the Render staging/production demo).
# The database is reset with the demo users on every start.
set -euo pipefail

mkdir -p /data/db
mongod --dbpath /data/db --bind_ip 127.0.0.1 --wiredTigerCacheSizeGB 0.25 \
    --fork --logpath /tmp/mongod.log

node artifacts/db-reset.js
exec node server.js
