# Combate, controles e tempo

Câmera vista de cima, com os modos descritos em [Câmera](#câmera). WASD relativo à tela, cursor projetado no chão. Clique esquerdo encadeia três pulsos de 0,8 / 0,9 / 1,3 vezes o poder a cada 0,4 s. Direito mantém guarda frontal de 120°, reduz 60% do dano e consome 20 de vigor por segundo. Espaço desloca 4 m em 0,3 s com 0,18 s de invulnerabilidade por 30 de vigor. Movimento de 5,5 m/s. E interage. Q, R, F e C usam técnicas. T desperta. V ativa o eco. Tab abre inventário sem pausar o grupo. Remapeamento disponível. Os atalhos das artes são ilustrativos.

Base de nível 1 • 300 PV, 50 de poder, 100 mana, 100 vigor. Mana recupera 6/s, vigor 18/s após 1 s de repouso. Dano final arredondado = poder × coeficiente × 100 / (100 + defesa). Defesa mínima zero. Exemplo com poder 50, coeficiente 2 e defesa 25 resulta em 80 PV. Sem crítico no primeiro teste.

## Câmera

O jogo é vista de cima. A referência de ângulo enviada pelo criador mostra a câmera alta e na diagonal, o grupo pequeno perto do centro e o chão ocupando a maior parte da tela. Em pontos marcados do cenário a câmera desce para a altura de um RPG em terceira pessoa, como na referência da vila com lago e ponte, ou fica parada num quadro fixo, como na referência da escadaria, e depois volta ao normal. A câmera se adapta ao cenário. Os números abaixo são hipóteses para o primeiro teste.

| Modo | Quando | Inclinação | Campo vertical | Distância ao avatar | Altura do avatar na tela |
|---|---|---:|---:|---:|---:|
| Vista de cima | Padrão em expedições, combate e quebra-cabeças | 55° | 40° | 16 m | 9–12% (7–9% no chefe) |
| Passeio | Porto público e trechos sem inimigos | 40° | 45° | 11 m | 13–16% |
| Cena | Zonas marcadas: chegada a uma área, mirante, ponte, praça, conversa e apresentação do chefe | 8–15° | 50° | 5–7 m, atrás e acima do ombro | 18–25% |
| Quadro fixo | Passagens como escadarias, pontes e becos do porto | 15–30°, definida no quadro | 35–45° | Fixa, a câmera não segue | 5–9% |

- Cada sala define a direção fixa da câmera, escolhida no level design para mostrar a saída e o objetivo. O jogador não gira a câmera nas expedições. WASD continua relativo à tela em todos os modos.
- A troca de modo vem de zonas de câmera colocadas no cenário. Entrar na zona leva a câmera ao modo dela em 1,2 s, com aceleração suave. Sair devolve a vista de cima no mesmo tempo.
- Quadro fixo segue a referência da escadaria enviada pelo criador. A câmera para num enquadramento composto como uma ilustração, com o cenário inteiro à vista, e o personagem percorre a passagem dentro do quadro. Ao chegar ao fim, por exemplo ao pé da escada, a zona seguinte assume e a câmera passa ao modo dela. Cada quadro guarda posição, ângulo e campo de visão próprios, ajustados à mão no cenário. Se o avatar sair da margem segura do quadro, a câmera acompanha só o necessário.
- Inimigo em alerta, aviso de perigo ou dano recebido devolve a vista de cima em 0,4 s. Passeio, Cena e Quadro fixo nunca aparecem em combate. Zonas de cena e quadros fixos só valem no porto e em salas sem inimigos.
- Cada jogador tem a própria câmera e segue o próprio avatar com suavização de 0,15 s. Aliados fora da tela aparecem como marcadores na borda.
- Na vista de cima, dissolver telhados, copas e paredes entre a câmera e os personagens. No modo Cena, mostrar fachadas, céu e horizonte pintados.
- A opção Reduzir movimento de câmera troca a viagem entre modos por um corte com fusão curta. Tremor zero continua disponível.

## Doze técnicas do lançamento

| Afinidade e técnica | Forma e resultado | Mana | Recarga |
|---|---|---:|---:|
| Maré • Arco | Cone de 6 m, 1,6× e molhado por 4 s | 12 | 4 s |
| Maré • Corrente | Linha de 10 m, 1,2× e puxa pequenos 2 m | 18 | 8 s |
| Maré • Lago | Área de raio 3 m, cura 0,4× por segundo durante 4 s | 28 | 16 s |
| Maré • Cúpula | Aliados em 4 m recebem escudo 2× por 5 s | 30 | 20 s |
| Brasa • Faísca | Projétil de 12 m, 1,5× | 10 | 3 s |
| Brasa • Rastro | Avanço de 5 m, deixa fogo 0,5×/s por 3 s | 18 | 9 s |
| Brasa • Fornalha | Círculo de 3 m, 2,6× após 0,8 s | 24 | 12 s |
| Brasa • Estopim | Marca alvo a 8 m, explode em 3 s por 3× | 30 | 18 s |
| Vendaval • Lâmina | Linha de 9 m, 1,4× perfurante | 10 | 4 s |
| Vendaval • Salto | Avanço de 6 m, próxima técnica em 3 s ganha 20% | 16 | 8 s |
| Vendaval • Vórtice | Raio 3 m, agrupa pequenos, 1,8× | 22 | 12 s |
| Vendaval • Monção | Cone de 8 m, três ondas de 1× | 30 | 18 s |

Uma técnica de Brasa em alvo molhado consome a marca e gera vapor de 0,6× em raio de 2 m uma vez por alvo a cada 4 s. Chefes resistem a deslocamento. Escudos iguais mantêm o maior valor. Cura usa poder sem defesa. Alvo inválido antes do lançamento não consome recurso. Esquiva cancela a recuperação do básico. O servidor confirma alcance, custos, recarga e colisão.

## Eco pessoal

1. O servidor guarda quatro segundos de posição, orientação e contato com placas em uma janela circular. O HUD acende V quando há histórico e uma posição segura.
2. Ao ativar, gastar uma das duas cargas da sala e reposicionar o usuário no início do trecho. Se o ponto está bloqueado, procurar o primeiro ponto válido no trecho com pelo menos 1 s restante. Se nenhum servir, negar sem custo.
3. A silhueta azul repete o trecho até o fim. Pode pressionar placas marcadas com espiral. Não ataca, revive, recolhe itens, aciona o sino ou gera outro eco. Só um eco ativo por pessoa.
4. Preservar vida, mana, vigor, recargas, inimigos, saque, relógio e aliados. Repor cargas ao entrar numa nova sala ou reiniciar um desafio. A placa de treino recarrega quando a grade fecha. Remover ecos ao trocar de sala.

**Exemplo de teste.** Segure a placa por 4 s, use V e corra os 12 m até a grade em cerca de 2,2 s. Ao cruzar, a trava abre para todos. Uma falha retorna o jogador à borda. A ponte se recompõe por animação de cenário acionada pela trava.
