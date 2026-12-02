Portgiga Core (PTG)
===================

Nó da rede **Portgiga (PTG)**: uma moeda digital brasileira de troca de pessoa pra pessoa, minerável por
plaquinhas ESP32 baratas e pelo celular. Este repositório é um fork do [Bitcoin Core](https://github.com/bitcoin/bitcoin)
v29.0, com rede, prova de trabalho, dificuldade e emissão próprias.

- Como compilar, rodar um nó e o que mudou em relação ao Bitcoin Core: **[PORTGIGA.md](PORTGIGA.md)**
- Projeto, carteira e painel da rede: https://github.com/shamah10/portgiga · https://portgiga.pages.dev
- Ferramentas: troca atômica HTLC (`contrib/troca-atomica/`), ElectrumX e Komodo (`contrib/listagem/`)

A rede nova ainda não foi lançada: o código está aberto para quem quiser conferir, testar na regtest e rodar um nó
quando ela entrar no ar.

**PTG é moeda de valor próprio**, de troca de pessoa pra pessoa. Ninguém promete preço, lucro ou valorização.

Créditos e licença
------------------

Baseado no Bitcoin Core, © The Bitcoin Core developers. Distribuído sob a licença MIT (ver [COPYING](COPYING)).
O histórico completo do Bitcoin Core até a v29.0 está em https://github.com/bitcoin/bitcoin (tag `v29.0`); aqui o
primeiro commit é a árvore da v29.0 e os seguintes são as mudanças da Portgiga.
