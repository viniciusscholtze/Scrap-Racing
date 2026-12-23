# Scrap Racing

Leia `docs/DOCUMENTO_MESTRE.md` (o que o jogo deve ser) e `docs/PENDENCIAS.md` antes de mudar funcionalidades. Responda em português do Brasil, sem presumir experiência com Luau.

## Versão: obrigatório em toda entrega

A cada atualização entregue, acrescente uma linha em `src/shared/Config/Version.luau`:

- **Atualização:** soma 1 ao segundo número (0.3 -> 0.4; depois de 0.9 vem 0.10).
- **Módulo concluído:** soma 1 ao primeiro e zera o segundo (0.7 -> 1.0). Um módulo só está concluído depois que o usuário o testar e aprovar.

O número aparece no canto da tela do jogo. Informe a versão ao usuário ao terminar.

## Testes manuais: obrigatório ao final de toda atualização

1. Acrescente os testes que o usuário deve fazer na seção da versão em `docs/TESTES.md`, com a situação "Pendente".
2. Liste-os também na mensagem final, numerados, com o que fazer e o que deve acontecer.
3. O usuário responde quais foram feitos. Só então mude a situação para "Feito" ou "Falhou". Nunca marque por conta própria, nem porque o teste automático passou.
