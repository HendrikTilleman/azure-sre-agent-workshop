#!/bin/bash
set -euo pipefail
useradd --system --user-group --no-create-home --shell /usr/sbin/nologin sreworker
install -d -o sreworker -g sreworker -m 0750 /var/lib/sre-orders
install -d -o sreworker -g sreworker -m 0750 /var/lib/sre-orders/receipts

cat > /usr/local/bin/sre-orders <<'WORKER'
#!/bin/bash
set -euo pipefail
while true; do
    received=$(cat received)
    done_count=$(cat receipts/completed)
    received=$((received + 1))
    echo "$received" > received.new
    mv received.new received
    next=$((done_count + 4))
    if ((next > received)); then next=$received; fi
    if echo "$next" > receipts/completed.new && mv receipts/completed.new receipts/completed; then
        done_count=$next
    else
        echo "Receipt commit failed; will retry" >&2
    fi
    echo "received=$received completed=$done_count pending=$((received - done_count))"
    sleep 10
done
WORKER
chmod 0755 /usr/local/bin/sre-orders
cd /var/lib/sre-orders
echo 0 > received
echo 0 > receipts/completed
chown sreworker:sreworker received receipts/completed

cat > /etc/systemd/system/sre-orders.service <<'UNIT'
[Unit]
Description=Workshop order processor
[Service]
User=sreworker
WorkingDirectory=/var/lib/sre-orders
ExecStart=/usr/local/bin/sre-orders
Restart=on-failure
RestartSec=10
NoNewPrivileges=true
[Install]
WantedBy=multi-user.target
UNIT

cat > /usr/local/sbin/sre-lab <<'OPERATOR'
#!/bin/bash
set -euo pipefail
cd /var/lib/sre-orders
date -u
case "${1:-}" in
    release) chmod 0550 receipts ;;
    restore) chmod 0750 receipts ;;
    status) ;;
    evidence)
        systemctl show sre-orders -p User -p ActiveState -p NRestarts -p ActiveEnterTimestamp
        df -h .
        stat -c '%n %U:%G %a changed=%z' . receipts receipts/completed
        journalctl --utc -u sre-orders --no-pager -n 12 -o short-iso
        ;;
    *) echo 'Expected status, evidence, release or restore' >&2; exit 2 ;;
esac
echo "received=$(cat received) completed=$(cat receipts/completed)"
systemctl is-active sre-orders
OPERATOR
chmod 0755 /usr/local/sbin/sre-lab
systemctl daemon-reload
systemctl enable --now sre-orders.service
