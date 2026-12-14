# Plano de produção e critérios de aprovação

## Fases por resultado

| Marco | Conteúdo | Condição para avançar |
|---|---|---|
Revisado em 14/12/2026: o jogo base é uma campanha solo de 2 a 3 h e o multiplayer é DLC (capítulos 01, 09, 13 e 14).

| Marco | Conteúdo | Condição para avançar |
|---|---|---|
| P0 • prova | Uma sala cinza, placa, grade, avatar provisório e eco. Os dois clientes já feitos continuam com testes passando (CONTRATOS, regra 9) | Uma pessoa nova resolve a grade sozinha com o eco |
| P1 • Ato I | Prólogo e capítulos 1 a 5: cais, templo, desvio S01, ponte, Cervo, sino com Sálvia e farol. Diálogos com escolhas gravando marcas, narração de Anil, cartões de capítulo e relógio do eclipse com Relógio calmo | Cinco pessoas novas terminam o Ato I em 45 a 65 min sem ajuda. É a demonstração |
| P2 • Ato II | Capítulos 6 a 10: Costa das Conchas, Falésias, Forja Baixa com a escolha, Garça e Sino de Cinza. Placa dupla, conchas que falam, segunda escola e despertar pela história, S02 a S04 | Cada ramo da Forja e cada estado de Nilo chega ao fim do ato sem bloqueio |
| P3 • Ato III e finais | Capítulos 11 a 13 e epílogo: Ilhas Suspensas, manhã de Alba, Guardião do Eclipse, os dois finais, quadros do epílogo, créditos, seleção de capítulo | Campanha completa entre 120 e 180 min no teste. Os dois finais alcançáveis pelas regras do capítulo 13 |
| P4 • lançamento PC do jogo base | Polimento, acessibilidade, compra única e demonstração | Testar entrega, estorno, atualização e restauração de salvamento |
| D1 • DLC Ecos Compartilhados | Grupos de 1 a 4, porto público, expedições, reconexão, convivência, passe e loja (capítulos 09 e 10) | Reconexão e recompensas passam nos testes de repetição. Medir retenção e custo por sessão sem cobrança real |
| Depois | Arena, guildas, outras plataformas | Priorizar pelo uso e capacidade de manutenção |

O lançamento do jogo base cobre a campanha inteira, com os três sinos. As expedições Templo das Marés e Travessia do Farol, e a Garça como desvio, passam para a DLC. Mobile, mundo contínuo massivo e guerra territorial ficam fora do orçamento.

## Primeira sequência de trabalho

1. Construir piso de 24 × 16 m, placa de 2 m, grade a 12 m, trava e câmera vista de cima, com uma zona de câmera Cena na entrada. Testar percurso e a volta da câmera antes da arte.
2. (Base da DLC, já com testes; não cresce até D1.) Rodar dois clientes e servidor local. Replicar contato com a placa. Confirmar que um cliente não abre a grade sozinho por evento visual.
3. Registrar posição por 4 s, tocar eco, invalidar trechos bloqueados e exibir cargas.
4. Acrescentar aviso de perigo, esquiva, um alvo e o sino. Filmar tentativa solo e dupla.
5. Observar cinco participantes novos sem instruções externas. Meta experimental de quatro explicando a placa e completando em três tentativas. Se falhar, testar outra sinalização antes de ampliar o mapa.

## Matriz de homologação

| ID | Procedimento | Resultado esperado |
|---|---|---|
| T01 | Usar V antes de ter histórico | Nenhuma carga perdida |
| T02 | Pressionar placa por 4 s, usar V, atravessar | Grade aberta para todos |
| T03 | Usar V após tomar dano e gastar mana | Sem cura ou restituição indevida |
| T04 | Ativar o mesmo altar em dois clientes | Contador avança uma vez |
| T05 • DLC | Desconectar o líder e retornar em 60 s | Novo líder, mesmo progresso |
| T06 | Campanha: cair três vezes na mesma sala. DLC: derrubar todos duas vezes | Campanha: três reinícios da sala, sem tela de derrota. DLC: uma retomada e uma derrota |
| T07 | Completar sino no instante zero | Vitória apenas se conclusão anterior ao limite no servidor. Na campanha, tempo esgotado volta ao começo da ponte |
| T08 | Reenviar entrega da mesma etapa dez vezes | Um lançamento no saldo |
| T09 • DLC | Comprar passe após nível 20 e simular estorno | Recompensas premium revistas e gratuitas intactas |
| T10 | Cobrir o Cervo com quatro efeitos cosméticos | Faixa e áudio de perigo distinguíveis |
| T11 • DLC | Gerar 100 mapas e forçar uma semente inválida | Rotas válidas ou mapa reserva |
| T12 | Repetir sem salvar Nilo | Diário retém final anterior |
| T13 | Trocar a escola e terminar o templo solo | Nenhuma afinidade obrigatória |
| T14 | Jogar sem som e com UI a 150% | Objetivos, alertas e interações legíveis |
| T15 | Escolher uma opção de escuta com Sálvia, sair do jogo e voltar | A marca continua gravada na conta. Cancelar a conversa no meio não grava nada |
| T16 | Chegar ao jardim com 0, 1, 2 e 3 escutas | Convite aceito só com 2 ou 3. "Fique, se precisar" leva ao Final B em todos os casos |
| T17 | Terminar sem S01 e sem S04, depois repetir pela seleção de capítulo com S01 | Diário guarda os dois epílogos de Nilo |
| T18 | Deixar o relógio do eclipse acabar e repetir com Relógio calmo | Volta ao começo da ponte sem tela de derrota. Com Relógio calmo, o tempo nunca acaba |
| T19 | Jogar a campanha como Aria, Bram e Íris | Nenhuma fala de NPC com concordância de gênero errada. Fio pessoal correto de cada um |
| T20 | Iniciar o jogo base sem a DLC | Nenhuma tela de grupo visível e nenhuma conexão externa |

## Métricas e riscos

Medir conclusão do treino entre novos jogadores, uso de V com contato real em placa, tempo por capítulo contra a tabela do capítulo 14, abandono por capítulo, escolhas feitas, final alcançado e uso da seleção de capítulo depois dos créditos. Na DLC, comparar solo e grupos. Desempenho inicial desejado de 60 quadros/s em 1080p em máquina de referência ainda a definir. No servidor, observar percentil 95 abaixo de 33 ms por passo com quatro pessoas. Não divulgar capacidade sem medição.

Risco principal • o eco parecer apenas um botão de fuga. Testar a placa primeiro. Risco artístico • detalhes caros para a câmera, e a aquarela virar só um filtro por cima de um 3D comum. Aprovar uma esquina antes da cidade, com personagem, chão e parede pintados na mesma regra, e compará-la com a ficha de Ari. Risco narrativo • a campanha passar de 3 h ou a história ficar explicada demais. Cronometrar cada capítulo e cortar fala antes de cortar jogo. Risco comercial • produzir a DLC ou 50 níveis de cosméticos antes de medir a venda do jogo base. Testar uma trilha curta com conteúdo provisório só depois de D1 começar.

## Decisões ainda abertas

Confirmar as Decisões para o criador dos capítulos 09, 10 e 13, nome comercial, preço do jogo base e da DLC, orçamento, máquina mínima, região de hospedagem, tamanho da equipe, calendário e público etário. Registrar mudanças com data, motivo, documento afetado e evidência do teste. Nenhuma tarefa desta lista indica funcionalidade já implementada.

Testar o traço sépia e o grão em movimento. Preservar a leitura do rosto e dos ataques em 720p. Avaliar o resultado com e sem efeito de tela cheia.

## Registro de mudanças

| Data | Mudança e motivo | Documentos afetados | Evidência |
|---|---|---|---|
| 13/12/2026 | A aquarela sobre papel passa a ser o acabamento oficial. O criador pediu foco nesse estilo de pintura a partir da ficha de Ari em pose de T | README, 01, 03, 05, 07, 08, 10, 11, 12 | Oito materiais de chão em Texturas/Terreno/orla-aquarela, com prévia e registro de exportação. Ainda sem teste dentro do jogo |
| 13/12/2026 | O jogo passa a ser vista de cima, com câmera que se adapta ao cenário: desce para a altura de um RPG em terceira pessoa em zonas marcadas, fica parada em quadros fixos como numa escadaria e volta ao normal. O criador enviou três imagens de referência de ângulo | README, 01, 04, 07, 08, 11, 12 | Apenas documento. Ângulos e distâncias são hipóteses para o primeiro teste |
| 13/12/2026 | Primeira versão da interface em aquarela feita na forja: HUD de combate, onze telas, componentes de menu e mapa de Orla. O criador pediu a interface a partir das imagens da raiz e reprovou a primeira barra de técnicas e os primeiros ícones, que foram refeitos | 08, 12 | Imagens em Interface/ e prévias com texto em Interface/previas. Ainda sem teste no Godot |
| 13/12/2026 | A barra de técnicas e os 12 ícones de técnica refeitos na forja foram aprovados pelo criador como padrão da interface e aplicados no jogo. Ele disse que ficou ótimo e pediu para manter esse padrão | 08, 12 | Barra, despertar, eco e ícones desenhados pelo HUD do Godot a partir de game/art/ui/hud e game/art/ui/icones. Testes de interface e de integração passam. Retratos, barras, relógio, chefe e minimapa do HUD ainda usam o visual antigo |
| 13/12/2026 | O resto do HUD, menus, telas, 71 símbolos, 43 efeitos visuais em aquarela, 113 efeitos sonoros e 13 músicas foram refeitos na forja no padrão da barra e no clima de paz. O criador aprovou e pediu para aplicar tudo no jogo | 08, 12 | Testes passam: interface 39, animações 40, áudio 74, render 63 e integração 10. Ainda falta: a linha que instancia os efeitos visuais na cena principal, os sinais de técnica, golpe, coleta e nível no EventBus, e o pedido de troca de música. Até lá, sons e efeitos de técnica não tocam em partida |
| 13/12/2026 | Revisão de UX/UI da interface inteira, a pedido do criador. Ele mandou trancar a barra de técnicas, que não deve ser mexida em hipótese nenhuma | 08, 12 | Barra trancada pela regra 8 do CONTRATOS e pelo teste test_skillbar_lock. Menus, HUD, inventário, loja e passe refeitos. Fundo pintado dos menus, fundo da loja e retratos de Aria, Bram e Íris feitos na forja. Testes passam: interface 93, loja 46, áudio 80 e render 68 |
| 13/12/2026 | O criador aprovou a aparência e a afinidade dos personagens de teste: Aria (Duelista, Vendaval), Bram (Guardião, Maré) e Íris (Tecelã do tempo, Brasa) | 03, 08, 12 | Retratos da forja em uso nos menus e no HUD |
| 14/12/2026 | O jogo passa a ser uma campanha de história solo de 2 a 3 h, com começo, meio e fim. O multiplayer vira a DLC Ecos Compartilhados, vendida à parte. Novos capítulos de história, roteiro e diálogos, com dois finais, narrador Anil e protagonista escolhido entre Aria, Bram e Íris. O criador pediu o roteiro e o novo formato | README, 01, 02, 03, 05, 06, 09, 10, 12, 13, 14, 15 | Apenas documento. Mudanças no jogo listadas no fim do capítulo 14. Nenhum arquivo de `game/` ou `Producao/` foi alterado |
