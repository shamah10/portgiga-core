#!/usr/bin/env bash
# Instala um nó da Portgiga + um servidor Electrum público numa máquina Linux (Ubuntu 22.04/24.04 ou Debian 12).
# Rode como um usuário comum que tenha sudo:
#
#   curl -fsSLO https://raw.githubusercontent.com/shamah10/portgiga-core/main/contrib/listagem/instalar-servidor-electrum.sh
#   less instalar-servidor-electrum.sh          # leia antes de rodar
#   bash instalar-servidor-electrum.sh  SEU-ENDERECO-PUBLICO   (ex.: meunome.duckdns.org ou o IP fixo)
#
# O que ele faz: compila o portgiga-core (uns 30 min), cria os usuários 'portgiga' e 'electrumx', liga o nó à rede,
# instala o ElectrumX com a classe da Portgiga e abre as portas 9777 (nó), 50701 (tcp) e 50702 (ssl).
# Nenhuma carteira é criada: o servidor não guarda moeda de ninguém.
set -euo pipefail
PUBLICO="${1:?diga o endereço público desta máquina (domínio ou IP), ex.: bash $0 meunome.duckdns.org}"
REPO=https://github.com/shamah10/portgiga-core.git
SEMENTE=pool.portgiga.com.br:9777

echo "== 1/6 pacotes"
sudo apt-get update -q
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q build-essential cmake pkgconf python3 python3-venv \
  libevent-dev libboost-dev libsqlite3-dev git openssl ufw

echo "== 2/6 compilando o portgiga-core (demora)"
SRC="$HOME/portgiga-core"
[ -d "$SRC/.git" ] || git clone --depth 1 "$REPO" "$SRC"
cmake -S "$SRC" -B "$SRC/build" -DBUILD_GUI=OFF -DENABLE_IPC=OFF -DBUILD_TESTS=OFF -DBUILD_BENCH=OFF >/dev/null
# os alvos internos têm o nome do Bitcoin Core; portgigad/portgiga-cli são atalhos criados ao final da compilação
cmake --build "$SRC/build" -j"$(nproc)" --target bitcoind bitcoin-cli >/dev/null
sudo install -d /opt/portgiga/bin
sudo install -s -m 755 "$SRC/build/bin/portgigad" "$SRC/build/bin/portgiga-cli" /opt/portgiga/bin/   # -s: tira os símbolos de depuração (285 MB -> ~12 MB)

echo "== 3/6 nó da Portgiga"
id portgiga >/dev/null 2>&1 || sudo useradd --system --create-home --home-dir /var/lib/portgiga --shell /usr/sbin/nologin portgiga
SAL=$(openssl rand -hex 16); SENHA=$(openssl rand -hex 24)
HASH=$(python3 -c "import hmac,hashlib,sys;print(hmac.new(sys.argv[1].encode(),sys.argv[2].encode(),hashlib.sha256).hexdigest())" "$SAL" "$SENHA")
sudo -u portgiga mkdir -p /var/lib/portgiga/.portgiga
sudo -u portgiga tee /var/lib/portgiga/.portgiga/bitcoin.conf >/dev/null <<EOF
server=1
txindex=1
listen=1
port=9777
rpcport=9787
rpcbind=127.0.0.1
rpcallowip=127.0.0.1
maxtipage=315360000
dbcache=300
disablewallet=1
addnode=$SEMENTE
rpcauth=electrum:$SAL\$$HASH
rpcwhitelist=electrum:getblock,getblockcount,getblockhash,getblockheader,getblockchaininfo,getindexinfo,getmempoolinfo,getnetworkinfo,getrawmempool,getrawtransaction,gettxspendingprevout,sendrawtransaction,estimatefee,estimatesmartfee,help
EOF
sudo chmod 600 /var/lib/portgiga/.portgiga/bitcoin.conf
sudo tee /etc/systemd/system/portgiga-no.service >/dev/null <<EOF
[Unit]
Description=No da Portgiga
After=network-online.target
Wants=network-online.target
[Service]
User=portgiga
ExecStart=/opt/portgiga/bin/portgigad -datadir=/var/lib/portgiga/.portgiga -printtoconsole=0
Restart=on-failure
TimeoutStopSec=120
NoNewPrivileges=yes
[Install]
WantedBy=multi-user.target
EOF

echo "== 4/6 ElectrumX"
id electrumx >/dev/null 2>&1 || sudo useradd --system --create-home --home-dir /var/lib/electrumx --shell /usr/sbin/nologin electrumx
sudo mkdir -p /opt/electrumx
[ -x /opt/electrumx/venv/bin/python ] || sudo python3 -m venv /opt/electrumx/venv
sudo /opt/electrumx/venv/bin/pip install -q "e-x==2.0.1" plyvel
sudo install -m 644 "$SRC/contrib/listagem/electrumx/portgiga_coin.py" "$SRC/contrib/listagem/electrumx/electrumx_portgiga.py" /opt/electrumx/
sudo -u electrumx mkdir -p /var/lib/electrumx/db /var/lib/electrumx/ssl
[ -f /var/lib/electrumx/ssl/cert.pem ] || sudo -u electrumx openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -subj "/CN=$PUBLICO" -keyout /var/lib/electrumx/ssl/key.pem -out /var/lib/electrumx/ssl/cert.pem 2>/dev/null
sudo tee /etc/electrumx.env >/dev/null <<EOF
COIN=Portgiga
NET=mainnet
DB_ENGINE=leveldb
DB_DIRECTORY=/var/lib/electrumx/db
DAEMON_URL=http://electrum:$SENHA@127.0.0.1:9787/
SERVICES=tcp://:50701,ssl://:50702,rpc://127.0.0.1:8000
REPORT_SERVICES=tcp://$PUBLICO:50701,ssl://$PUBLICO:50702
SSL_CERTFILE=/var/lib/electrumx/ssl/cert.pem
SSL_KEYFILE=/var/lib/electrumx/ssl/key.pem
COST_SOFT_LIMIT=1000
COST_HARD_LIMIT=10000
MAX_SESSIONS=500
PEER_DISCOVERY=self
EOF
sudo chown root:electrumx /etc/electrumx.env && sudo chmod 640 /etc/electrumx.env
sudo tee /etc/systemd/system/electrumx.service >/dev/null <<EOF
[Unit]
Description=ElectrumX da Portgiga
After=portgiga-no.service
Wants=portgiga-no.service
[Service]
User=electrumx
EnvironmentFile=/etc/electrumx.env
ExecStart=/opt/electrumx/venv/bin/python /opt/electrumx/electrumx_portgiga.py
Restart=on-failure
RestartSec=20
LimitNOFILE=8192
NoNewPrivileges=yes
ProtectSystem=strict
ReadWritePaths=/var/lib/electrumx
ProtectHome=yes
PrivateTmp=yes
KillSignal=SIGINT
TimeoutStopSec=60
[Install]
WantedBy=multi-user.target
EOF

echo "== 5/6 portas"
sudo ufw allow OpenSSH >/dev/null
sudo ufw allow 9777/tcp comment "portgiga no" >/dev/null
sudo ufw allow 50701/tcp comment "electrumx tcp" >/dev/null
sudo ufw allow 50702/tcp comment "electrumx ssl" >/dev/null
sudo ufw --force enable >/dev/null

echo "== 6/6 ligando"
sudo systemctl daemon-reload
sudo systemctl enable --now portgiga-no >/dev/null 2>&1
echo -n "esperando o nó baixar os blocos"
CLI="sudo -u portgiga /opt/portgiga/bin/portgiga-cli -datadir=/var/lib/portgiga/.portgiga"
for _ in $(seq 120); do
  sleep 5; echo -n "."
  info=$($CLI getblockchaininfo 2>/dev/null) || continue
  python3 -c "import json,sys;d=json.loads(sys.argv[1]);sys.exit(0 if d['blocks']>0 and d['blocks']==d['headers'] and not d['initialblockdownload'] else 1)" "$info" && break
done
echo
sudo systemctl enable --now electrumx >/dev/null 2>&1
sleep 20
echo
echo "Pronto. Bloco atual: $($CLI getblockcount) · conexões: $($CLI getconnectioncount) · electrumx: $(systemctl is-active electrumx)"
echo "Mande para o dono da Portgiga:  $PUBLICO  portas 50701 (tcp) e 50702 (ssl)"
echo "Se a máquina fica atrás de um roteador, libere no roteador as portas 9777, 50701 e 50702 para este computador."
