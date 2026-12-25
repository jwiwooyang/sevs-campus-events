#!/bin/bash
# Prepares SEVS on your computer: loads the database, creates its app account, and stores the
# connection string in .NET User Secrets (outside this folder, so it never reaches GitHub).
#   ./setup.sh          first-time setup; keeps your data if the database is already there
#   ./setup.sh --reset  also puts the original sample data back
set -euo pipefail
cd "$(dirname "$0")"

# Homebrew's mysql@8.4 and the official installer don't add themselves to PATH, so look there too.
export PATH="$PATH:/opt/homebrew/opt/mysql@8.4/bin:/opt/homebrew/bin:/usr/local/opt/mysql@8.4/bin:/usr/local/mysql/bin:/usr/local/share/dotnet"
command -v dotnet >/dev/null || { echo "The .NET 10 SDK is missing. Run: brew install --cask dotnet-sdk@10"; exit 1; }
command -v mysql  >/dev/null || { echo "MySQL is missing. Run: brew install mysql@8.4 && brew services start mysql@8.4"; exit 1; }
dotnet --list-sdks | grep -q '^10\.' || { echo "SEVS needs the .NET 10 SDK. Run: brew install --cask dotnet-sdk@10"; exit 1; }

read -rsp "MySQL root password (press Enter if you never set one): " MYSQL_PWD; echo
export MYSQL_PWD
root() { mysql -u root "$@"; }
root -e "SELECT 1" >/dev/null || { echo "Could not sign in to MySQL. Is it running, and is the password right?"; exit 1; }

if [[ "${1:-}" == "--reset" ]] || [[ -z "$(root -N -e "SHOW DATABASES LIKE 'campus_events'")" ]]; then
  echo "Loading campus_events.sql..."
  root < ../dba-final/campus_events.sql
else
  echo "The campus_events database is already there, so your data is kept. Use --reset to reload the sample data."
fi

# The app gets its own account with a random password, limited to this one database.
APP_PASSWORD="Sevs-$(openssl rand -hex 12)-A1"
for host in localhost 127.0.0.1; do
  root -e "CREATE USER IF NOT EXISTS 'sevs_api'@'$host';
           ALTER USER 'sevs_api'@'$host' IDENTIFIED BY '$APP_PASSWORD';
           GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE, SHOW VIEW ON campus_events.* TO 'sevs_api'@'$host';"
done
dotnet user-secrets set "ConnectionStrings:DefaultConnection" \
  "Server=localhost;Port=3306;Database=campus_events;User ID=sevs_api;Password=$APP_PASSWORD" >/dev/null

dotnet tool restore >/dev/null
dotnet build --nologo -v quiet
echo
echo "Ready. Start SEVS with:  dotnet run"
echo "Then open:               http://localhost:5080"
