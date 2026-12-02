# Rode um servidor da Portgiga em casa (nó + Electrum)

Obrigado por ajudar! Com o seu servidor, a rede da Portgiga deixa de depender de uma máquina só, e as
carteiras (Electrum, Komodo) passam a ter mais de um lugar para consultar saldo e enviar transações.

**O seu servidor não guarda moeda de ninguém** (nem carteira tem). Ele só guarda uma cópia da corrente de blocos
e responde às carteiras.

## Do que você precisa

- Um computador ou servidor ligado 24 horas com **Linux** (Ubuntu 22.04/24.04 ou Debian 12). Serve PC velho,
  mini PC ou um servidor alugado barato.
- 2 GB de RAM, 10 GB livres no disco, internet de casa comum.
- Um **endereço público**, de um destes jeitos:
  - IP fixo (servidor alugado já tem); ou
  - um nome grátis do [DuckDNS](https://www.duckdns.org) apontando para a sua casa (ex.: `meunome.duckdns.org`).
- Se for em casa: liberar no roteador as portas **9777, 50701 e 50702** para esse computador
  (no roteador isso se chama "redirecionamento de portas" ou "port forwarding").

## Os 3 comandos

Abra o terminal no computador e rode, um de cada vez:

```bash
curl -fsSLO https://raw.githubusercontent.com/shamah10/portgiga-core/main/contrib/listagem/instalar-servidor-electrum.sh
less instalar-servidor-electrum.sh      # (opcional, mas recomendado) leia o que ele faz; aperte q para sair
bash instalar-servidor-electrum.sh meunome.duckdns.org
```

Troque `meunome.duckdns.org` pelo seu endereço público. O script pede a senha do `sudo` uma vez.

Demora uns **30 a 40 minutos** (a maior parte é compilar o programa). No fim ele mostra:

```
Pronto. Bloco atual: 4350 · conexões: 1 · electrumx: active
Mande para o dono da Portgiga:  meunome.duckdns.org  portas 50701 (tcp) e 50702 (ssl)
```

Mande essa última linha para a Portgiga (Discord, Canal do WhatsApp ou contato pelo site).

## Depois de instalado

- Liga sozinho quando o computador reinicia. Não precisa fazer nada.
- Ver se está tudo bem:

  ```bash
  systemctl status portgiga-no electrumx
  sudo -u portgiga /opt/portgiga/bin/portgiga-cli -datadir=/var/lib/portgiga/.portgiga getblockcount
  ```

- Atualizar para uma versão nova: rode de novo o `bash instalar-servidor-electrum.sh meunome.duckdns.org`
  (antes, `cd ~/portgiga-core && git pull`).
- Desinstalar: `sudo systemctl disable --now electrumx portgiga-no` e apague `/opt/portgiga`, `/opt/electrumx`,
  `/var/lib/portgiga` e `/var/lib/electrumx`.

## Perguntas comuns

**Gasta muita internet ou luz?** Pouco. A rede faz 1 bloco por minuto e os blocos são pequenos.
Um PC velho ou mini PC gasta menos que uma lâmpada.

**Alguém consegue entrar no meu computador por essas portas?** As portas abertas são só do nó (9777) e do
Electrum (50701/50702). O acesso de administração ao nó (RPC) fica preso dentro da própria máquina, e o Electrum
usa um usuário próprio que só lê blocos e repassa transações.

**Eu ganho PTG por isso?** O servidor não minera. Para minerar, use uma placa ESP32 ou a aba Minerar do site:
https://portgiga.com.br

PTG é moeda de valor próprio, de troca de pessoa pra pessoa.
