# Arquitetura proposta • Godot 4 e serviços online

## Limites de responsabilidade

| Parte | Responsabilidade | Nunca decide |
|---|---|---|
| Cliente Godot | Entrada, câmera, previsão local, animação, UI | Saldo, acerto, vitória |
| Servidor Godot sem janela | Movimento, dano, ecos, IA, tempo, objetivos | Autorizar pagamento |
| API Laravel | Conta, perfil, grupo, sessão, inventário e loja | Física a cada quadro |
| PostgreSQL | Personagens, progresso e transações duráveis | Presença instantânea |
| Redis opcional | Fila, presença e reserva temporária | Fonte única de itens |

Primeiro protótipo com cliente e servidor locais e perfis descartáveis. Adotar serviços persistentes antes do teste com contas reais. Não depender de loja para executar uma aventura.

## Organização sugerida

- res://shared/data • Resources AbilityDef, EncounterDef, ItemDef e MissionDef, IDs estáveis e versão de balanceamento.
- res://client • PlayerView, CameraRig, HUD, AudioDirector e apresentação de ecos. CameraRig tem os modos Vista de cima, Passeio, Cena e Quadro fixo do capítulo 04 e lê volumes CameraZone, cada quadro fixo com uma Camera3D de referência posicionada à mão, colocados nas cenas de res://world. A câmera é só do cliente e não passa pelo servidor.
- res://server • Session, CharacterSim, EchoHistory, EncounterDirector, ObjectiveState e RewardOutbox.
- res://world • Port, Temple, Bridge, Lighthouse e componentes Plate, Gate, Bell. A simulação de objetivo é compartilhada pelo mapa, com escrita exclusiva no servidor.
- res://tests • ensaios determinísticos de combate, reconexão, sementes e pagamento simulado.
- res://art • modelos, texturas e efeitos em aquarela. Os materiais de chão entram em res://art/terrain com dois arquivos por material e o `materials.json` da exportação ao lado.

## Renderização da aquarela

Proposta a medir no primeiro cenário. Usar mapeamento de tons neutro, para as aguadas claras não estourarem nem perderem a cor do papel. Filtrar as texturas de chão com mipmaps e manter a rugosidade alta. Deixar o grão de papel em tela cheia e o contorno sépia como opções desligáveis, fora do servidor sem janela.

## Contrato de partida

Criar grupo → reservar instância → emitir ingresso temporário individual → conferir versão → enviar mapa, semente e relógio → aguardar prontos → executar salas → registrar etapas → devolver ao porto. Rejeitar versões incompatíveis antes do carregamento.

Simulação inicial a 30 passos/s. Estado a 15 atualizações/s. Cliente envia sequência, direção, mira e intenção. Servidor devolve último comando aceito, posição e estado. Prever apenas movimento local. Interpolar aliados e corrigir divergências. Eventos de sala e inventário exigem entrega confirmada. Posições antigas podem ser descartadas.

Amostras de eco em buffer de 120 passos por jogador. Ao usar V, publicar ID do eco, instante inicial e trajetória compactada com pontos de contato. Só a cópia do servidor pressiona a placa. Restaurar ecos ativos em reconexão. Simular latência de 50, 100 e 180 ms e perda de 2%.

## Registros mínimos

| Registro | Chave e campos relevantes |
|---|---|
| Character | character_id, account_id, nível, xp, aparência, versão |
| Loadout | character_id, escolas, quatro técnicas, passivas, equipamento |
| Run | run_id, seed, mapa, versão, etapa, fim previsto, estado |
| Participation | run_id + character_id, contribuição, reserva, final |
| Reward | run_id + etapa + character_id, conteúdo, estado de entrega |
| Ledger | event_id, proprietário, moeda, variação, motivo |
| Entitlement | account_id + cosmetic_id, origem, situação |
| Purchase | plataforma + transaction_id, account_id, sku, estado |
| Season | account_id + season_id, xp, premium, recompensas |
| Journal | account_id + final_id, primeira conclusão |

Gravar recompensa, saldo e progresso na mesma transação com chave única. Em falha de comunicação, repetir o evento original até confirmação. Exibir pendência enquanto aguarda. Se o servidor cair sem checkpoint durável, manter as etapas confirmadas e oferecer reentrada no início da etapa perdida. Nunca prometer recuperar uma sala sem registro.

## Observabilidade

Registrar versão, semente, duração, participantes pseudonimizados, falhas de objetivo e tempo por passo. Separar telemetria de mensagens privadas. Testar restauração de cópia de dados antes da beta. Implantar por versões, deixar instâncias em andamento terminarem e impedir mistura de versões no mesmo grupo.
