# DLC • Ecos Compartilhados (multiplayer)

Versão 0.2 · 14/12/2026. O jogo base é solo (capítulo 01). Todo o multiplayer passa a ser uma DLC vendida à parte, chamada aqui de **Ecos Compartilhados**. As regras de grupo, rede e convivência abaixo continuam válidas, agora como escopo da DLC. Como vender está no [capítulo 10](10-Loja.md).

**Decisão aprovada pelo criador (14/12/2026):** nome da DLC "Ecos Compartilhados".
- Alternativa: "Orla em Grupo".
- Alternativa: "Tripulação".

## O que entra na DLC

| Conteúdo | Resumo |
|---|---|
| Expedições em grupo | De 1 a 4 pessoas revisitando as ilhas da campanha como expedições curtas com relógio: Templo das Marés, Travessia do Farol (ponte, Cervo e sino), Forja Baixa e Garça de Cinza. Rota de 12 minutos do capítulo 05 |
| Porto público | Porto das Sete Velas compartilhado, com canais |
| Grupos e convites | Formação de grupo, fila, líder, reconexão (abaixo) |
| Convivência | Chat, pings, bloqueio e denúncia (abaixo) |
| Temporadas e passe | Trilha cosmética por temporada (capítulo 10) |
| Loja de cosméticos | Se o criador mantiver (capítulo 10) |
| Expansões condicionais | Arena 1×1 e o resto da lista abaixo |

**Relação com a história.** A DLC não continua nem muda a história. As expedições acontecem como ecos da campanha: o mesmo templo, a mesma ponte, sem as cenas e sem os finais. Nenhum capítulo, final, quadro de epílogo, fala ou personagem da campanha fica atrás da DLC. A DLC exige o jogo base instalado, mas não exige que a campanha esteja terminada. Quem terminou entra com o nível, as escolas e o despertar que já liberou.

## O que o jogo base precisa deixar pronto

O jogo base já foi construído com servidor autoritativo e um cliente local. Para a DLC não exigir reescrita, o jogo base mantém:

- **Servidor sem janela, mesmo no solo.** A campanha roda com servidor local e um cliente. A regra 1 do CONTRATOS continua.
- **Estado de objetivo para N participantes.** `ObjectiveState`, escopos `actor` e `all` das missões e o contador de altares distintos (teste T04) continuam funcionando com mais de uma pessoa.
- **Escala de chefes guardada nos dados.** `escala_grupo` nos JSON do bestiário (Cervo e Garça) fica no arquivo, sem uso no solo.
- **Travessia por parceiro.** O evento de ponte continua aceitando o método parceiro (`BRIDGE_METHODS`), embora a campanha só use o eco.
- **Progresso por conta.** Diário, finais vistos e itens ficam na conta. Nada da história depende de grupo.
- **Telas escondidas.** "Encontrar grupo", "Grupo pronto", chat e reconexão ficam no código, escondidos quando a DLC não está instalada (mudança no jogo 15 do capítulo 14).
- **Testes que já passam.** O que já existe de multiplayer continua funcionando e com testes passando, mas não cresce até a DLC entrar em produção (CONTRATOS, regra 9).
- **Licença da DLC.** Uma verificação de posse antes de mostrar qualquer tela de grupo. Sem ela, o jogo base nunca abre conexão externa.

## Capacidade • DLC

Porto público com meta inicial de 30 jogadores por canal. Costa das Conchas e Falésias do Sal com meta de 20 por área. Expedições privadas de 1 a 4. Confirmar capacidades sob carga. Grupos permanecem juntos na troca de canal. Se não houver vagas, criar ou selecionar outro canal para todos.

## Formação de grupo • DLC

Convite por nome ou lista de amigos. Líder escolhe atividade. O painel informa quem precisa concluir M02 ou M03. Um veterano pode voltar ao templo. Combinar região de conexão e atividade, sem exigir classe. Após 45 s de fila oferecer iniciar com presentes ou continuar aguardando. Confirmar em 20 s. Cancelamento devolve o grupo à preparação sem consumir entrada. Sem custo de entrada.

Congelar lista no início. Sem reposição no meio de uma partida. Votação de reinício exige maioria absoluta. Abandonar individualmente não encerra a instância dos demais. Ao sair o líder, assumir o membro conectado mais antigo. Não permitir expulsão durante o chefe.

## Derrota, reconexão e recompensas • DLC

Ao zerar PV, cair por 20 s. Aliado próximo pode segurar E por 3 s para restaurar 40% da vida. Sofrer dano interrompe a ajuda. Se todos caírem ou o solo cair, consumir uma única segunda chance do grupo e voltar ao começo da sala, com inimigos restaurados e o relógio ainda correndo. Na próxima derrota coletiva ou tempo esgotado, encerrar. Quem esgotou o tempo caído observa até a sala seguinte.

Na campanha do jogo base, cair só reinicia a sala, sem limite (capítulo 14).

Reservar vaga por 90 s. Avatar ausente não atua e não conta como sobrevivente. Se todos desconectarem, manter o relógio e aguardar a janela antes de encerrar. Ao voltar, receber estado atual e último ponto seguro. Entregar crédito de etapa a participantes presentes e a desconectados dentro da reserva que contribuíram nela. Contar combate, cura, placa ou objetivo. Guardar entregas offline. Não dividir o saque entre jogadores.

## Convivência • DLC

Chat local e de grupo com ping de objetivo, ajuda e perigo. Silenciar, bloquear, denunciar e ocultar convites de desconhecidos. Limitar envio repetido. Mostrar confirmação privada e identificador da denúncia. Moderador revisa contexto, registra decisão e admite recurso. Não publicar dados da denúncia no canal.

## Expansões condicionais • DLC

Arena 1×1 primeiro, com atributos normalizados, kits livres, efeitos padrão opcionais e sem eco até validar sincronização. Só depois avaliar 3×3, chefes de 20, raids de 8 e guerras de guildas. Medir espera e estabilidade antes de abrir novas filas.
