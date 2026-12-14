# Enseada do Farol

A enseada é uma rota opcional do porto. O farolete de navegação é independente da lente de M06 e da conversa com Anil. A visita não altera os requisitos da campanha nem pausa o relógio de uma expedição em andamento.

## Como jogar

1. No porto, pressione G até localizar a Enseada do Farol. Vá ao círculo junto ao barco na amurada norte e use E.
2. Explore a ilha. Há três vestígios, em qualquer ordem. As trilhas desenhadas no chão e a guia G passam pelas margens das duas lagoas.
3. Examine com E a caixa de sal no oeste, o caderno no acampamento a noroeste e a lanterna na costa leste. O anel passa de dourado para verde-água.
4. Na torre ao norte, examine os prismas com E. A luz acende e três toques respondem.
5. Use E junto ao barco ao sul para voltar. P alterna as vistas aérea, de passeio e de cena. G desliga a guia depois do último destino.

A posição de chegada, os limites e as lagoas estão em `game/shared/enseada.gd`. O servidor guarda os três bits de descoberta e o quarto bit de acendimento por sessão. Voltar à ilha e retomar uma conexão preservam as descobertas. Criar uma nova partida reinicia a rota. A arte e os efeitos ficam em `game/world/ilhas/enseada_viva.gd`.

## Validação

- Teste da rota com comandos normais em chão neutro — `godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=farol`. A sequência esperada no console é 0, 1, 3, 7, 15, seguida da volta ao porto.
- Passeio visual de 15 segundos — `godot --path game res://world/ilhas/passeio_enseada.tscn`. Apenas a câmera e a apresentação mudam. Sem gravação de progresso.
- Testes de regras e navegação — `godot --headless --path game -s res://tests/run_tests.gd -- --filter=test_enseada`.
- Nas suítes de persistência, a variável opcional ECHO_TEST_DIR permite indicar um diretório absoluto e gravável para dados temporários. Sem ela, os testes mantêm o local padrão.
