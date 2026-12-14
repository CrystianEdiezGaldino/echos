# Plano de produção e critérios de aprovação

## Fases por resultado

| Marco | Conteúdo | Condição para avançar |
|---|---|---|
| P0 • prova | Uma sala cinza, placa, grade, avatar provisório, eco e dois clientes | Um jogador resolve sozinho, dois cooperam e ambos veem a mesma grade |
| P1 • aventura curta | Treino, canais, ponte, Cervo, sino, Maré e resumo para 1–4 | Terminar em todas as formações sem intervenção do desenvolvedor |
| P2 • alfa | Porto, persistência, grupos, três escolas, dez adversários, duas expedições e Garça | Reconexão e recompensas passam nos testes de repetição |
| P3 • beta | Duas regiões, nível 30, catálogo de teste, passe, denúncias e telemetria | Medir retenção, custo por sessão e carga sem cobrança real |
| P4 • lançamento PC | Operação, suporte, pagamento validado, temporada completa | Testar entrega, estorno, atualização e restauração |
| Depois | Arena, guildas, novos capítulos, outros dispositivos | Priorizar pelo uso e capacidade de manutenção |

O lançamento inicial termina no primeiro sino. As duas expedições são Templo das Marés e Travessia do Farol. A Garça fica em um desvio opcional da segunda, com acesso pelas Falésias. A luta pode ser iniciada em repetição de exploração sem o cronômetro da campanha, sem crédito de sino nem XP de passe. Mobile, mundo contínuo massivo e guerra territorial ficam fora do primeiro orçamento.

## Primeira sequência de trabalho

1. Construir piso de 24 × 16 m, placa de 2 m, grade a 12 m, trava e câmera vista de cima, com uma zona de câmera Cena na entrada. Testar percurso e a volta da câmera antes da arte.
2. Rodar dois clientes e servidor local. Replicar contato com a placa. Confirmar que um cliente não abre a grade sozinho por evento visual.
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
| T05 | Desconectar o líder e retornar em 60 s | Novo líder, mesmo progresso |
| T06 | Derrubar todos duas vezes | Uma retomada e uma derrota |
| T07 | Completar sino no instante zero | Vitória apenas se conclusão anterior ao limite no servidor |
| T08 | Reenviar entrega da mesma etapa dez vezes | Um lançamento no saldo |
| T09 | Comprar passe após nível 20 e simular estorno | Recompensas premium revistas e gratuitas intactas |
| T10 | Cobrir o Cervo com quatro efeitos cosméticos | Faixa e áudio de perigo distinguíveis |
| T11 | Gerar 100 mapas e forçar uma semente inválida | Rotas válidas ou mapa reserva |
| T12 | Repetir sem salvar Nilo | Diário retém final anterior |
| T13 | Trocar a escola e terminar o templo solo | Nenhuma afinidade obrigatória |
| T14 | Jogar sem som e com UI a 150% | Objetivos, alertas e interações legíveis |

## Métricas e riscos

Medir conclusão do treino entre novos jogadores, uso de V com contato real em placa, retorno no dia seguinte, repetição após vitória e abandono por sala. Comparar solo e grupos. Desempenho inicial desejado de 60 quadros/s em 1080p em máquina de referência ainda a definir. No servidor, observar percentil 95 abaixo de 33 ms por passo com quatro pessoas. Não divulgar capacidade sem medição.

Risco principal • o eco parecer apenas um botão de fuga. Testar a placa primeiro. Risco artístico • detalhes caros para a câmera, e a aquarela virar só um filtro por cima de um 3D comum. Aprovar uma esquina antes da cidade, com personagem, chão e parede pintados na mesma regra, e compará-la com a ficha de Ari. Risco comercial • produzir 50 níveis de cosméticos antes de medir retorno. Testar uma trilha curta com conteúdo provisório.

## Decisões ainda abertas

Confirmar nome comercial, orçamento, máquina mínima, região de hospedagem, tamanho da equipe, calendário e público etário. Registrar mudanças com data, motivo, documento afetado e evidência do teste. Nenhuma tarefa desta lista indica funcionalidade já implementada.

Testar o traço sépia e o grão em movimento. Preservar a leitura do rosto e dos ataques em 720p. Avaliar o resultado com e sem efeito de tela cheia.

## Registro de mudanças

| Data | Mudança e motivo | Documentos afetados | Evidência |
|---|---|---|---|
| 13/12/2026 | A aquarela sobre papel passa a ser o acabamento oficial. O criador pediu foco nesse estilo de pintura a partir da ficha de Ari em pose de T | README, 01, 03, 05, 07, 08, 10, 11, 12 | Oito materiais de chão em Texturas/Terreno/orla-aquarela, com prévia e registro de exportação. Ainda sem teste dentro do jogo |
| 13/12/2026 | O jogo passa a ser vista de cima, com câmera que se adapta ao cenário: desce para a altura de um RPG em terceira pessoa em zonas marcadas, fica parada em quadros fixos como numa escadaria e volta ao normal. O criador enviou três imagens de referência de ângulo | README, 01, 04, 07, 08, 11, 12 | Apenas documento. Ângulos e distâncias são hipóteses para o primeiro teste |
| 13/12/2026 | Primeira versão da interface em aquarela feita na forja: HUD de combate, onze telas, componentes de menu e mapa de Orla. O criador pediu a interface a partir das imagens da raiz e reprovou a primeira barra de técnicas e os primeiros ícones, que foram refeitos | 08, 12 | Imagens em Interface/ e prévias com texto em Interface/previas. Ainda sem teste no Godot |
| 13/12/2026 | A barra de técnicas e os 12 ícones de técnica refeitos na forja foram aprovados pelo criador como padrão da interface e aplicados no jogo. Ele disse que ficou ótimo e pediu para manter esse padrão | 08, 12 | Barra, despertar, eco e ícones desenhados pelo HUD do Godot a partir de game/art/ui/hud e game/art/ui/icones. Testes de interface e de integração passam. Retratos, barras, relógio, chefe e minimapa do HUD ainda usam o visual antigo |
| 13/12/2026 | O resto do HUD, menus, telas, 71 símbolos, 43 efeitos visuais em aquarela, 113 efeitos sonoros e 13 músicas foram refeitos na forja no padrão da barra e no clima de paz. O criador aprovou e pediu para aplicar tudo no jogo | 08, 12 | Testes passam: interface 39, animações 40, áudio 74, render 63 e integração 10. Ainda falta: a linha que instancia os efeitos visuais na cena principal, os sinais de técnica, golpe, coleta e nível no EventBus, e o pedido de troca de música. Até lá, sons e efeitos de técnica não tocam em partida |
| 13/12/2026 | Revisão de UX/UI da interface inteira, a pedido do criador. Ele mandou trancar a barra de técnicas, que não deve ser mexida em hipótese nenhuma | 08, 12 | Barra trancada pela regra 8 do CONTRATOS e pelo teste test_skillbar_lock. Menus, HUD, inventário, loja e passe refeitos. Fundo pintado dos menus, fundo da loja e retratos de Aria, Bram e Íris feitos na forja. Testes passam: interface 93, loja 46, áudio 80 e render 68. A aparência dos três personagens ainda espera aprovação |
