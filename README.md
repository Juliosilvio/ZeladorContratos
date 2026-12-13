# Zelador de Vencimento de Contratos (MQL5 Service)

**PT** · Service para MetaTrader 5 que mantém na Observação do Mercado só os contratos futuros vivos das raízes que você escolher. Contrato vivo entra, contrato vencido sai, uma vez por dia, sem você precisar trocar nada na mão.

**EN** · MetaTrader 5 service that keeps only the live futures contracts of the roots you choose in Market Watch. Live contracts are added and expired ones are removed once a day, so you never have to roll them by hand.

## Como funciona / How it works

- Lê as raízes do parâmetro `InpRaizes` (ex.: `DI1,WDO,WIN`).
- Reconhece contratos no formato RAIZ + mês (F..Z) + ano com 2 dígitos, ex.: `WINZ26`, `DI1F27`.
- Usa a data de expiração do símbolo; se não houver, usa o mês e o ano do próprio código.
- Séries contínuas (`WIN$`, `WDO$`) não são tocadas.
- Faz uma varredura por dia no horário `InpHora` (horário do servidor) e registra no log o que entrou e o que saiu.

| Parâmetro | Padrão | Descrição |
|---|---|---|
| `InpRaizes` | `DI1,OC1,FRC,WDO,WIN` | Raízes separadas por vírgula / comma-separated roots |
| `InpHora` | `9` | Hora da varredura diária / daily scan hour (server time) |

## Instalação / Install

1. Copie `ZeladorContratos.mq5` para `MQL5/Services/` e compile no MetaEditor.
2. No MT5, em **Navegador → Serviços**, clique com o botão direito em ZeladorContratos → **Adicionar serviço** e inicie.

## Autor / Author

Julio Cesar Silvio Campanhola · Python & MQL5 Developer · [macromarket.com.br](https://macromarket.com.br)

Licença / License: todos os direitos reservados / all rights reserved (ver LICENSE)
