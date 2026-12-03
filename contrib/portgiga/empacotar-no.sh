#!/usr/bin/env bash
# Compila e empacota o nó da Portgiga para baixar (Linux x86_64 e Windows x64).
# Usa o sistema depends (binários que rodam sem instalar bibliotecas).
#
# Uso: contrib/portgiga/empacotar-no.sh [linux|windows|todos]   (padrão: todos)
# Saída: distribuir-no/portgiga-no-linux-x86_64.tar.gz, portgiga-no-windows-x64.zip, SHA256SUMS
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
SAIDA="$RAIZ/distribuir-no"
ALVO="${1:-todos}"
J="${J:-$(nproc)}"
mkdir -p "$SAIDA"

leia_me() {
  cat <<'TXT'
NÓ DA PORTGIGA (PTG)
====================

Um nó guarda uma cópia da rede Portgiga inteira e confere cada bloco sozinho.
Ele acha a rede sem configurar nada (nós fixos + seed.portgiga.com.br).

Ligar:      Linux:   ./portgigad -daemon        Windows: ligar-no.bat
Conferir:   Linux:   ./portgiga-cli getblockcount   Windows: conferir.bat
Desligar:   Linux:   ./portgiga-cli stop        Windows: feche a janela

Dados:      Linux ~/.portgiga     Windows %LOCALAPPDATA%\Portgiga
Porta P2P:  9777 (abra no roteador para outros nós se conectarem em você)

Código aberto (MIT): https://github.com/shamah10/portgiga-core
Guia: https://portgiga.pages.dev/no/
PTG é uma moeda de valor próprio.
TXT
}

compilar() {  # $1 = host do depends, $2 = pasta de build
  local host="$1" build="$2"
  make -C "$RAIZ/depends" -j"$J" HOST="$host" NO_QT=1 NO_QR=1 NO_USDT=1 NO_ZMQ=1
  cmake -S "$RAIZ" -B "$build" --toolchain "$RAIZ/depends/$host/toolchain.cmake" \
    -DBUILD_TESTS=OFF -DBUILD_BENCH=OFF -DBUILD_FUZZ_BINARY=OFF -DBUILD_GUI=OFF \
    -DBUILD_UTIL=OFF -DBUILD_TX=OFF -DBUILD_WALLET_TOOL=OFF -DENABLE_WALLET=ON \
    -DCMAKE_BUILD_TYPE=Release
  cmake --build "$build" -j"$J" --target bitcoind bitcoin-cli
}

if [[ "$ALVO" == linux || "$ALVO" == todos ]]; then
  B="$RAIZ/build-linux-rel"; compilar x86_64-pc-linux-gnu "$B"
  T="$(mktemp -d)"; P="$T/portgiga-no"; mkdir -p "$P"
  install -m755 "$B/bin/bitcoind" "$P/portgigad"; install -m755 "$B/bin/bitcoin-cli" "$P/portgiga-cli"
  strip "$P/portgigad" "$P/portgiga-cli"
  leia_me > "$P/LEIA-ME.txt"; cp "$RAIZ/COPYING" "$P/LICENCA.txt"
  tar -C "$T" --owner=0 --group=0 -czf "$SAIDA/portgiga-no-linux-x86_64.tar.gz" portgiga-no
  rm -rf "$T"
fi

if [[ "$ALVO" == windows || "$ALVO" == todos ]]; then
  B="$RAIZ/build-win64-rel"; compilar x86_64-w64-mingw32 "$B"
  T="$(mktemp -d)"; P="$T/portgiga-no"; mkdir -p "$P"
  cp "$B/bin/bitcoind.exe" "$P/portgigad.exe"; cp "$B/bin/bitcoin-cli.exe" "$P/portgiga-cli.exe"
  x86_64-w64-mingw32-strip "$P/portgigad.exe" "$P/portgiga-cli.exe"
  printf '@echo off\r\ntitle No da Portgiga (feche esta janela para desligar)\r\ncd /d "%%~dp0"\r\necho Ligando o no da Portgiga... ele acha a rede sozinho em cerca de 1 minuto.\r\necho Para conferir, de dois cliques em conferir.bat\r\nportgigad.exe -printtoconsole\r\npause\r\n' > "$P/ligar-no.bat"
  printf '@echo off\r\ncd /d "%%~dp0"\r\necho Blocos no seu no:\r\nportgiga-cli.exe getblockcount\r\necho.\r\necho Conexoes com outros nos:\r\nportgiga-cli.exe getconnectioncount\r\necho.\r\necho Compare com o numero de blocos em https://portgiga.pages.dev/no/\r\npause\r\n' > "$P/conferir.bat"
  leia_me | sed 's/$/\r/' > "$P/LEIA-ME.txt"; sed 's/$/\r/' "$RAIZ/COPYING" > "$P/LICENCA.txt"
  rm -f "$SAIDA/portgiga-no-windows-x64.zip"
  (cd "$T" && zip -qr -X "$SAIDA/portgiga-no-windows-x64.zip" portgiga-no)
  rm -rf "$T"
fi

(cd "$SAIDA" && shopt -s nullglob && sha256sum portgiga-no-*.tar.gz portgiga-no-*.zip > SHA256SUMS && cat SHA256SUMS)
